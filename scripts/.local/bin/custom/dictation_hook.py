#!/usr/bin/env python3
"""hyprwhspr post_transcription_hook: don't force a capital at the start.

The model capitalises every dictation as if it were a new sentence, which is
wrong when dictating into the middle of one. Lowercase the first letter unless
the first word should keep its capital: "I" and its contractions, acronyms or
camel case (any further capital, e.g. NASA, BigQuery), and the replacement
words from word_overrides in the hyprwhspr config (e.g. Hyprland).

Reads the transcription on stdin; prints the result on stdout.
"""

import json
import os
import re
import sys

CONFIG = os.path.join(
    os.environ.get("XDG_CONFIG_HOME", os.path.expanduser("~/.config")),
    "hyprwhspr",
    "config.json",
)


def protected_words():
    try:
        with open(CONFIG) as f:
            overrides = json.load(f).get("word_overrides", {})
        return {w for v in overrides.values() for w in v.split()}
    except (OSError, ValueError, AttributeError):
        return set()


def main():
    text = sys.stdin.read()
    m = re.match(r"(\W*)([^\W\d_])(\w*)", text)
    if not m:
        sys.stdout.write(text)
        return
    lead, first, rest = m.groups()
    word = first + rest
    keep = (
        not first.isupper()
        or word == "I"
        or re.match(r"I['’]", text[len(lead):])
        or any(c.isupper() for c in rest)
        or word in protected_words()
    )
    if not keep:
        text = lead + first.lower() + text[m.end(2):]
    sys.stdout.write(text)


if __name__ == "__main__":
    main()
