#!/usr/bin/python3
"""Gmail unread badge for waybar, polled from the Gmail API.

Reuses gcalcli's own OAuth client (its client id/secret, read from gcalcli's stored
credentials) with a separate token limited to gmail.metadata: labels and headers,
never message bodies. The count is unread conversations in the inbox, as Gmail's
"Inbox (N)" shows; the tooltip lists the newest few. Empty text hides the module.

    gmail_unread.py auth       one-off browser sign-in, saves the token
    gmail_unread.py            continuous JSON output for waybar, polling every minute;
                               SIGUSR1 re-renders the last poll with the current
                               short/long choice, without polling
    gmail_unread.py --short    the same, without the sender in the text (laptop bar)
    gmail_unread.py focus      focus the Gmail app window, or open it
"""

import json
import pickle
import signal
import subprocess
import sys
import threading
import time
from datetime import datetime
from email.header import decode_header, make_header
from email.utils import parseaddr
from html import escape
from pathlib import Path

from waybar_short import is_short

GCALCLI_OAUTH = Path.home() / ".local/share/gcalcli/oauth"
TOKEN_FILE = Path.home() / ".local/share/gmail-unread/token.json"
SCOPES = ["https://www.googleapis.com/auth/gmail.metadata"]
API = "https://gmail.googleapis.com/gmail/v1/users/me"
GMAIL_APP_ID = "fmgjjmmmlfnkbppncabfkddbjimcfncm"  # the installed Gmail Chrome app
POLL_SECONDS = 60
RECENT_MAX = 5
NAME_MAX = 20
SUBJECT_MAX = 70
ICON = "󰊫"


def clip(text, limit):
    return text if len(text) <= limit else text[: limit - 1] + "…"


def decoded(value):
    try:
        return str(make_header(decode_header(value)))
    except Exception:
        return value


def auth():
    from google_auth_oauthlib.flow import InstalledAppFlow

    with GCALCLI_OAUTH.open("rb") as f:
        gcal = pickle.load(f)
    client = {
        "installed": {
            "client_id": gcal.client_id,
            "client_secret": gcal.client_secret,
            "auth_uri": "https://accounts.google.com/o/oauth2/auth",
            "token_uri": "https://oauth2.googleapis.com/token",
            "redirect_uris": ["http://localhost"],
        }
    }
    creds = InstalledAppFlow.from_client_config(client, SCOPES).run_local_server(port=0)
    TOKEN_FILE.parent.mkdir(parents=True, exist_ok=True)
    TOKEN_FILE.touch(mode=0o600)
    TOKEN_FILE.write_text(creds.to_json())
    print(f"Saved token to {TOKEN_FILE}")


def session():
    from google.auth.transport.requests import AuthorizedSession
    from google.oauth2.credentials import Credentials

    return AuthorizedSession(Credentials.from_authorized_user_file(str(TOKEN_FILE), SCOPES))


def fetch(s):
    """(unread inbox conversations, newest unread messages as (when, sender, subject))."""

    def get(path, **params):
        r = s.get(f"{API}/{path}", params=params, timeout=15)
        if not r.ok:
            try:
                detail = r.json()["error"]["message"]
            except (ValueError, KeyError, TypeError):
                detail = r.text[:300]
            raise RuntimeError(f"HTTP {r.status_code}: {detail}")
        return r.json()

    count = get("labels/INBOX").get("threadsUnread", 0)
    recent = []
    if count:
        ids = [m["id"] for m in get("messages", labelIds=["INBOX", "UNREAD"], maxResults=RECENT_MAX).get("messages", [])]
        for mid in ids:
            msg = get(f"messages/{mid}", format="metadata", metadataHeaders=["From", "Subject"])
            headers = {h["name"].lower(): decoded(h["value"]) for h in msg["payload"].get("headers", [])}
            name, addr = parseaddr(headers.get("from", ""))
            when = datetime.fromtimestamp(int(msg["internalDate"]) / 1000)
            recent.append((when, name or addr or "?", headers.get("subject", "") or "(no subject)"))
    return count, recent


def render(count, recent, short=False):
    """Bar JSON; `short` leaves the sender out of the text but keeps it in the tooltip."""
    if count == 0:
        return {"text": "", "class": "idle"}
    noun = "conversation" if count == 1 else "conversations"
    text = f"{ICON} {count}"
    tooltip = [f"<b>Gmail: {count} unread {noun}</b> — click to open"]
    if recent:
        if not short:
            text += f" · {clip(recent[0][1], NAME_MAX)}"
        tooltip.append("")
        today = datetime.now().date()
        for when, sender, subject in recent:
            stamp = when.strftime("%H:%M" if when.date() == today else "%a %d")
            tooltip.append(f"{stamp}  <b>{escape(sender)}</b>")
            tooltip.append(f"       {escape(clip(subject, SUBJECT_MAX))}")
    return {"text": escape(text), "class": "unread", "tooltip": "\n".join(tooltip)}


def watch(default_short=False):
    s = None
    data = None  # (count, recent) from the last good poll
    error = None  # output shown instead, when there is no good poll to fall back on
    due = 0.0  # time.monotonic() of the next poll
    last = None
    wake = threading.Event()  # set by a right-click short/long toggle (see waybar_short.py)
    signal.signal(signal.SIGUSR1, lambda *_: wake.set())
    while True:
        wake.clear()
        if time.monotonic() >= due:
            due = time.monotonic() + POLL_SECONDS
            if not TOKEN_FILE.exists():
                data, error = None, {
                    "text": f"{ICON} !",
                    "class": "error",
                    "tooltip": "Gmail badge isn't signed in.\nRun: ~/.local/bin/custom/gmail_unread.py auth",
                }
            else:
                try:
                    s = s or session()
                    data, error = fetch(s), None
                except Exception as e:  # blips keep the last good poll; auth failures surface
                    s = None
                    if data is None or "invalid_grant" in str(e):
                        data, error = None, {
                            "text": f"{ICON} !",
                            "class": "error",
                            "tooltip": escape(f"Gmail badge error:\n{e}"),
                        }
        # A toggle between polls re-renders the last poll, so it shows at once.
        out = error or render(*data, short=is_short("gmail", default_short))
        line = json.dumps(out, ensure_ascii=False)
        if line != last:
            print(line, flush=True)
            last = line
        wake.wait(max(0.0, due - time.monotonic()))


def focus():
    out = subprocess.run(["hyprctl", "clients", "-j"], capture_output=True, text=True).stdout
    try:
        clients = json.loads(out)
    except json.JSONDecodeError:
        clients = []
    for c in clients:
        if GMAIL_APP_ID in c.get("class", "") or "mail.google.com" in c.get("class", ""):
            subprocess.run(["hyprctl", "dispatch", f"hl.dsp.focus({{ window = 'address:{c['address']}' }})"])
            return
    subprocess.Popen(["gtk-launch", f"chrome-{GMAIL_APP_ID}-Default"])


if __name__ == "__main__":
    command = sys.argv[1:2]
    if command == ["auth"]:
        auth()
    elif command == ["focus"]:
        focus()
    else:
        watch(default_short="--short" in sys.argv[1:])
