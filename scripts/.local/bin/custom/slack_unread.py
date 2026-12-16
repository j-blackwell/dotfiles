#!/usr/bin/env python3
"""Slack unread badge for waybar, read from the Slack desktop window title.

The main Slack window is titled like "Antoine (DM) - Ember - 8 new items - Slack",
where the count is Slack's badge (mentions, DMs, followed threads), not every
unread channel message. This listens on Hyprland's event socket and prints one
JSON line per change; empty text hides the module.

Slack's desktop notifications are also watched (busctl monitor on the session
bus), so the bar shows who sent the latest one and the tooltip lists the last
few. swaync keeps no readable history, so only notifications sent while this
runs are seen. The list clears once the badge drops to 0.

    slack_unread.py            continuous JSON output for waybar; SIGUSR1 re-reads short/long
    slack_unread.py --short    the same, without the sender in the text (laptop bar)
    slack_unread.py focus      focus the main Slack window
"""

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

COUNT_RE = re.compile(r" - (\d+) new items? - Slack$")
# Guessed from Slack's usual wording; anything else is shown as sent.
SUMMARY_PREFIXES = ("New message from ", "New message in ")
# Slack tags notifications from this workspace with its name, then "from" before the
# sender ("[ember-headquarters] from Nic"); neither adds anything here.
WORKSPACE_PREFIX = "[ember-headquarters] "
FROM_PREFIX_RE = re.compile(r"^from ", re.IGNORECASE)
RECENT_MAX = 5
NAME_MAX = 20
BODY_MAX = 80


def slack_windows():
    out = subprocess.run(["hyprctl", "clients", "-j"], capture_output=True, text=True).stdout
    try:
        return [c for c in json.loads(out) if c.get("class") == "slack"]
    except json.JSONDecodeError:
        return []


def unread_count():
    counts = [int(m.group(1)) for w in slack_windows() if (m := COUNT_RE.search(w.get("title", "")))]
    return max(counts, default=0)


def clip(text, limit):
    return text if len(text) <= limit else text[: limit - 1] + "…"


def drop_workspace(text):
    return text.removeprefix(WORKSPACE_PREFIX)


def clean_summary(summary):
    return FROM_PREFIX_RE.sub("", drop_workspace(summary))


def short_name(summary):
    for prefix in SUMMARY_PREFIXES:
        if summary.startswith(prefix):
            return summary[len(prefix):]
    return summary


class Badge:
    def __init__(self, default_short=False):
        self.default_short = default_short
        self.short = is_short("slack", default_short)  # count only in the bar text; the tooltip still lists senders
        self.lock = threading.Lock()
        self.count = 0
        self.recent = deque(maxlen=RECENT_MAX)  # (HH:MM, summary, body), newest last
        self.last_line = None

    def set_count(self, count):
        with self.lock:
            self.count = count
            if count == 0:
                self.recent.clear()
            self._emit()

    def refresh_short(self):
        """Re-read the right-click short/long choice (see waybar_short.py)."""
        with self.lock:
            self.short = is_short("slack", self.default_short)
            self._emit()

    def add_notification(self, summary, body):
        with self.lock:
            self.recent.append((time.strftime("%H:%M"), clean_summary(summary), drop_workspace(body)))
            self._emit()

    def _render(self):
        if self.count == 0:
            return {"text": "", "class": "idle"}
        text = f"󰒱 {self.count}"
        noun = "item" if self.count == 1 else "items"
        tooltip = [f"<b>Slack: {self.count} new {noun}</b> — click to open"]
        if self.recent:
            if not self.short:
                text += f" · {clip(short_name(self.recent[-1][1]), NAME_MAX)}"
            tooltip.append("")
            for when, summary, body in reversed(self.recent):
                tooltip.append(f"{when}  <b>{escape(summary)}</b>")
                first_line = body.strip().splitlines()[0] if body.strip() else ""
                if first_line:
                    tooltip.append(f"       {escape(clip(first_line, BODY_MAX))}")
        return {"text": escape(text), "class": "unread", "tooltip": "\n".join(tooltip)}

    def _emit(self):
        line = json.dumps(self._render(), ensure_ascii=False)
        if line != self.last_line:
            print(line, flush=True)
            self.last_line = line


def relevant(event):
    name, _, data = event.partition(">>")
    if name == "windowtitlev2":
        return data.endswith(" - Slack")
    if name == "openwindow":
        return ",slack," in data
    return name == "closewindow"


def watch_titles(badge):
    sock_path = os.path.join(
        os.environ.get("XDG_RUNTIME_DIR", "/tmp"),
        "hypr",
        os.environ["HYPRLAND_INSTANCE_SIGNATURE"],
        ".socket2.sock",
    )
    badge.set_count(unread_count())
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as sock:
        sock.connect(sock_path)
        for event in sock.makefile("r", encoding="utf-8", errors="replace"):
            if relevant(event.rstrip("\n")):
                badge.set_count(unread_count())


def _die_with_parent():
    ctypes.CDLL("libc.so.6").prctl(1, signal.SIGTERM)  # PR_SET_PDEATHSIG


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
            msg = json.loads(line)
            app, _, _, summary, body = msg["payload"]["data"][:5]
        except (json.JSONDecodeError, KeyError, TypeError, ValueError):
            continue
        if app.lower() == "slack":
            badge.add_notification(summary, body)


def watch(default_short=False):
    badge = Badge(default_short)
    # A thread, as the handler can run while the main thread holds the badge's lock.
    signal.signal(signal.SIGUSR1, lambda *_: threading.Thread(target=badge.refresh_short).start())
    threading.Thread(target=watch_notifications, args=(badge,), daemon=True).start()
    watch_titles(badge)


def focus():
    windows = slack_windows()
    if not windows:
        subprocess.Popen(["gtk-launch", "slack"])
        return
    main = next((w for w in windows if COUNT_RE.search(w.get("title", ""))), windows[0])
    subprocess.run(["hyprctl", "dispatch", f"hl.dsp.focus({{ window = 'address:{main['address']}' }})"])


if __name__ == "__main__":
    if sys.argv[1:] == ["focus"]:
        focus()
    else:
        watch(default_short="--short" in sys.argv[1:])
