#!/usr/bin/env python3
"""WhatsApp unread badge for waybar, read from the WhatsApp Web tab in Zen.

WhatsApp Web titles its tab "(4) WhatsApp", where 4 is the number of unread chats.
Zen only puts the selected tab's title in the window title, so the count comes from:

- the Zen window title, when WhatsApp is the tab on show ("(4) WhatsApp — Zen
  Browser"), read on Hyprland title events, so it updates at once;
- otherwise Zen's session file (sessionstore-backups/recovery.jsonlz4), which
  holds every tab's title and is rewritten at most every 15 seconds.

Zen's desktop notifications from WhatsApp are also watched, so the bar shows
who sent the latest one and the tooltip lists the last few; as with Slack,
only notifications sent while this runs are seen. The list clears at 0.

    whatsapp_unread.py            continuous JSON output for waybar; SIGUSR1 re-reads short/long
    whatsapp_unread.py --short    the same, without the sender in the text (laptop bar)
    whatsapp_unread.py focus      focus the WhatsApp tab, or open it
"""

import configparser
import ctypes
import json
import os
import re
import signal
import socket
import subprocess
import sys
import threading
import time
from collections import deque
from html import escape

from waybar_short import is_short
from pathlib import Path

ZEN_DIR = Path.home() / ".zen"
WHATSAPP_URL = "https://web.whatsapp.com/"
WINDOW_TITLE_RE = re.compile(r"^(?:\((\d+)\) )?WhatsApp — Zen Browser$")
TAB_TITLE_RE = re.compile(r"^(?:\((\d+)\) )?WhatsApp$")
SITE_RE = re.compile(r"^[a-z0-9-]+(?:\.[a-z0-9-]+)+$")
SESSION_POLL_SECONDS = 5
RECENT_MAX = 5
NAME_MAX = 20
BODY_MAX = 80
ICON = "󰖣"


def clip(text, limit):
    return text if len(text) <= limit else text[: limit - 1] + "…"


def zen_windows():
    out = subprocess.run(["hyprctl", "clients", "-j"], capture_output=True, text=True).stdout
    try:
        return [c for c in json.loads(out) if c.get("class") == "zen"]
    except json.JSONDecodeError:
        return []


def title_count(windows):
    """Unread chats from a Zen window showing WhatsApp, or None if none is."""
    counts = [int(m.group(1) or 0) for w in windows if (m := WINDOW_TITLE_RE.match(w.get("title", "")))]
    return max(counts) if counts else None


# --- Zen's session file -------------------------------------------------------


def session_file():
    """recovery.jsonlz4 of the profile Zen opens by default."""
    installs = configparser.ConfigParser(interpolation=None)
    installs.read(ZEN_DIR / "installs.ini")
    for section in installs.sections():
        if path := installs[section].get("Default"):
            return ZEN_DIR / path / "sessionstore-backups/recovery.jsonlz4"
    found = sorted(ZEN_DIR.glob("*/sessionstore-backups/recovery.jsonlz4"), key=lambda p: p.stat().st_mtime)
    return found[-1] if found else None


def lz4_block(src, size):
    """Decompress one raw LZ4 block (Python has no lz4 in the standard library)."""
    dst = bytearray()
    i = 0
    while i < len(src):
        token = src[i]
        i += 1
        length = token >> 4
        if length == 15:
            while True:
                length += src[i]
                i += 1
                if src[i - 1] != 255:
                    break
        dst += src[i : i + length]
        i += length
        if i >= len(src):
            break
        offset = src[i] | src[i + 1] << 8
        i += 2
        length = token & 15
        if length == 15:
            while True:
                length += src[i]
                i += 1
                if src[i - 1] != 255:
                    break
        length += 4
        start = len(dst) - offset
        if offset >= length:
            dst += dst[start : start + length]
        else:  # the match overlaps what it is copying: repeat the run
            run = dst[start:]
            dst += (run * (length // offset + 1))[:length]
    if len(dst) != size:
        raise ValueError("bad lz4 block")
    return bytes(dst)


def read_session(path):
    data = path.read_bytes()
    if data[:8] != b"mozLz40\0":
        raise ValueError("not a mozlz4 file")
    return json.loads(lz4_block(data[12:], int.from_bytes(data[8:12], "little")))


def current_entry(tab):
    entries = tab.get("entries") or []
    index = tab.get("index", len(entries))
    return entries[index - 1] if 0 < index <= len(entries) else {}


def find_whatsapp(session):
    """(window, tab number, unread chats) for the WhatsApp tab, or None."""
    for window in session.get("windows", []):
        for number, tab in enumerate(window.get("tabs", []), start=1):
            entry = current_entry(tab)
            if entry.get("url", "").startswith(WHATSAPP_URL):
                m = TAB_TITLE_RE.match(entry.get("title", ""))
                return window, number, int(m.group(1) or 0) if m else 0
    return None


# --- the badge ----------------------------------------------------------------


class Badge:
    def __init__(self, default_short=False):
        self.default_short = default_short
        self.short = is_short("whatsapp", default_short)  # count only in the bar text; the tooltip still lists senders
        self.lock = threading.Lock()
        self.zen_open = False
        self.title_count = None  # from a window showing WhatsApp; wins when known
        self.session_count = 0
        self.recent = deque(maxlen=RECENT_MAX)  # (HH:MM, summary, body), newest last
        self.last_line = None

    @property
    def count(self):
        if not self.zen_open:
            return 0  # the session file outlives Zen
        return self.title_count if self.title_count is not None else self.session_count

    def set_windows(self, windows):
        with self.lock:
            self.zen_open = bool(windows)
            self.title_count = title_count(windows)
            self._emit()

    def set_session_count(self, count):
        with self.lock:
            self.session_count = count
            self._emit()

    def refresh_short(self):
        """Re-read the right-click short/long choice (see waybar_short.py)."""
        with self.lock:
            self.short = is_short("whatsapp", self.default_short)
            self._emit()

    def add_notification(self, summary, body):
        with self.lock:
            self.recent.append((time.strftime("%H:%M"), summary, body))
            self._emit()

    def _render(self):
        count = self.count
        if count == 0:
            self.recent.clear()
            return {"text": "", "class": "idle"}
        text = f"{ICON} {count}"
        noun = "chat" if count == 1 else "chats"
        tooltip = [f"<b>WhatsApp: {count} unread {noun}</b> — click to open"]
        if self.recent:
            if not self.short:
                text += f" · {clip(self.recent[-1][1], NAME_MAX)}"
            tooltip.append("")
            for when, summary, body in reversed(self.recent):
                tooltip.append(f"{when}  <b>{escape(summary)}</b>")
                if body:
                    tooltip.append(f"       {escape(clip(body, BODY_MAX))}")
        return {"text": escape(text), "class": "unread", "tooltip": "\n".join(tooltip)}

    def _emit(self):
        line = json.dumps(self._render(), ensure_ascii=False)
        if line != self.last_line:
            print(line, flush=True)
            self.last_line = line


def relevant(event):
    name, _, data = event.partition(">>")
    if name == "windowtitlev2":
        return data.endswith(" — Zen Browser")
    if name == "openwindow":
        return ",zen," in data
    return name == "closewindow"


def watch_titles(badge):
    sock_path = os.path.join(
        os.environ.get("XDG_RUNTIME_DIR", "/tmp"),
        "hypr",
        os.environ["HYPRLAND_INSTANCE_SIGNATURE"],
        ".socket2.sock",
    )
    badge.set_windows(zen_windows())
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as sock:
        sock.connect(sock_path)
        for event in sock.makefile("r", encoding="utf-8", errors="replace"):
            if relevant(event.rstrip("\n")):
                badge.set_windows(zen_windows())


def watch_session(badge):
    last_mtime = None
    while True:
        path = session_file()
        try:
            mtime = path.stat().st_mtime if path else None
            if mtime != last_mtime:
                last_mtime = mtime
                found = find_whatsapp(read_session(path)) if path else None
                badge.set_session_count(found[2] if found else 0)
        except (OSError, ValueError, IndexError, KeyError, TypeError):
            pass  # caught mid-write, or the format moved on: try the next one
        time.sleep(SESSION_POLL_SECONDS)


def _die_with_parent():
    ctypes.CDLL("libc.so.6").prctl(1, signal.SIGTERM)  # PR_SET_PDEATHSIG


def whatsapp_notification(app, summary, body, hints):
    """(sender, message) if this is a WhatsApp notification from Zen, else None.

    Zen sends web notifications as app "Firefox" with the hint desktop-entry=zen,
    the sender as the summary and the message as the body, and nothing naming the
    site. So any Zen notification counts, unless its body leads with another site.
    """
    if (hints.get("desktop-entry") or {}).get("data") != "zen" and not app.lower().startswith("zen"):
        return None
    lines = [line.strip() for line in body.strip().splitlines()]
    if lines and SITE_RE.match(lines[0]):  # some builds lead the body with the site
        if lines[0] != "web.whatsapp.com":
            return None
        lines = [line for line in lines[1:] if line]
    return summary, lines[0] if lines else ""


def watch_notifications(badge):
    # Notify(app_name, replaces_id, app_icon, summary, body, actions, hints, timeout)
    proc = subprocess.Popen(
        [
            "busctl", "--user", "monitor", "--json=short", "--match",
            "type='method_call',interface='org.freedesktop.Notifications',member='Notify'",
        ],
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        text=True,
        preexec_fn=_die_with_parent,
    )
    for line in proc.stdout:
        try:
            data = json.loads(line)["payload"]["data"]
            app, _, _, summary, body, _, hints = data[:7]
        except (json.JSONDecodeError, KeyError, TypeError, ValueError):
            continue
        if found := whatsapp_notification(app, summary, body, hints):
            badge.add_notification(*found)


def watch(default_short=False):
    badge = Badge(default_short)
    # A thread, as the handler can run while the main thread holds the badge's lock.
    signal.signal(signal.SIGUSR1, lambda *_: threading.Thread(target=badge.refresh_short).start())
    threading.Thread(target=watch_notifications, args=(badge,), daemon=True).start()
    threading.Thread(target=watch_session, args=(badge,), daemon=True).start()
    watch_titles(badge)


# --- focus --------------------------------------------------------------------


def focus_window(window):
    subprocess.run(["hyprctl", "dispatch", f"hl.dsp.focus({{ window = 'address:{window['address']}' }})"])


def focus():
    windows = zen_windows()
    showing = next((w for w in windows if WINDOW_TITLE_RE.match(w.get("title", ""))), None)
    if showing:
        focus_window(showing)
        return
    path = session_file()
    try:
        found = find_whatsapp(read_session(path)) if path and windows else None
    except (OSError, ValueError, IndexError, KeyError, TypeError):
        found = None
    if not found:
        subprocess.Popen(["zen-browser", WHATSAPP_URL], start_new_session=True)
        return
    # The session's "selected" tab doesn't track Zen workspaces, so it can't say
    # which window holds WhatsApp: use the Zen window used last.
    _, number, _ = found
    window = min(windows, key=lambda w: w.get("focusHistoryID", 0))
    focus_window(window)
    if number <= 8:  # Alt+1..8 picks that tab on Linux (WhatsApp is usually an Essential, tab 1)
        subprocess.run([
            "hyprctl", "dispatch",
            f"hl.dsp.send_shortcut({{ mods = 'ALT', key = '{number}', window = 'address:{window['address']}' }})",
        ])


if __name__ == "__main__":
    if sys.argv[1:] == ["focus"]:
        focus()
    else:
        watch(default_short="--short" in sys.argv[1:])
