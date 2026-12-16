#!/usr/bin/env python3
"""Short or long text for waybar badges, swapped by right-click, per module and per bar.

Each badge has a default form: long on the ultrawide bar, short on the laptop bar,
whose modules run with --short. A right-click flips one module on one bar by
creating or removing a flag file named for the module and its default form; the
bars have different defaults, so each bar's flag is its own. Flags live in
$XDG_RUNTIME_DIR, so a reboot brings back the defaults.

    waybar_short.py toggle <module> <short|long>   flip <module> on the bar whose default is given

Module scripts call is_short() whenever they render. After flipping, the toggle
pokes the running module so it re-renders at once: SIGUSR1 to the badge scripts,
which run continuously, or waybar's signal for calendar, which waybar re-runs.
Waybar can't tell calendar a re-run is a toggle, so the toggle also stamps a
marker that just_toggled() reads, letting calendar render its cache, not fetch.
"""

import os
import subprocess
import sys
import time
from pathlib import Path

STATE_DIR = Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp")) / "waybar-short"
CALENDAR_SIGNAL = 8  # "signal" of custom/calendar in modules.json

POKE = {
    "slack": ["pkill", "-USR1", "-f", r"slack_unread\.py( --short)?$"],
    "whatsapp": ["pkill", "-USR1", "-f", r"whatsapp_unread\.py( --short)?$"],
    "gmail": ["pkill", "-USR1", "-f", r"gmail_unread\.py( --short)?$"],
    "calendar": ["pkill", f"-RTMIN+{CALENDAR_SIGNAL}", "-x", "waybar"],
}


def _flag(module, default_short):
    return STATE_DIR / f"{module}.{'short' if default_short else 'long'}"


def is_short(module, default_short):
    """Whether this module, on the bar whose default is `default_short`, shows short text."""
    return default_short != _flag(module, default_short).exists()


def just_toggled(module, within=5.0):
    """Whether `module` was toggled in the last `within` seconds."""
    try:
        return time.time() - (STATE_DIR / f"{module}.toggled").stat().st_mtime < within
    except OSError:
        return False


def toggle(module, default):
    flag = _flag(module, default == "short")
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    if flag.exists():
        flag.unlink()
    else:
        flag.touch()
    (STATE_DIR / f"{module}.toggled").touch()
    subprocess.run(POKE[module])


if __name__ == "__main__":
    args = sys.argv[1:]
    if len(args) == 3 and args[0] == "toggle" and args[1] in POKE and args[2] in ("short", "long"):
        toggle(args[1], args[2])
    else:
        sys.exit(f"usage: waybar_short.py toggle <{'|'.join(POKE)}> <short|long>")
