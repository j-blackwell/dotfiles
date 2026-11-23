#!/usr/bin/env python3
"""hyprwhspr post_transcription_hook: British spelling, no forced capital.

The model writes American spellings, so swap them for British ones using the
VarCon-derived list in british_spellings.tsv next to the hyprwhspr config.

It also capitalises every dictation as if it were a new sentence, which is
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

CONFIG_DIR = os.path.join(
    os.environ.get("XDG_CONFIG_HOME", os.path.expanduser("~/.config")),
    "hyprwhspr",
)


def british_spellings():
    spellings = {}
    try:
        with open(os.path.join(CONFIG_DIR, "british_spellings.tsv")) as f:
            for line in f:
                if line.startswith("#") or "\t" not in line:
                    continue
                us, uk = line.rstrip("\n").split("\t", 1)
                spellings[us] = uk
    except OSError:
        pass
    return spellings


def to_british(text):
    spellings = british_spellings()

    def swap(m):
        word = m.group(0)
        uk = spellings.get(word.lower())
        if uk is None:
            return word
        if word.isupper() and len(word) > 1:
            return uk.upper()
        if word[0].isupper():
            return uk[0].upper() + uk[1:]
        return uk

    return re.sub(r"[^\W\d_]+", swap, text)


def protected_words():
    try:
        with open(os.path.join(CONFIG_DIR, "config.json")) as f:
            overrides = json.load(f).get("word_overrides", {})
        return {w for v in overrides.values() for w in v.split()}
    except (OSError, ValueError, AttributeError):
        return set()


def lowercase_start(text):
    m = re.match(r"(\W*)([^\W\d_])(\w*)", text)
    if not m:
        return text
    lead, first, rest = m.groups()
    word = first + rest
    keep = (
        not first.isupper()
        or word == "I"
        or re.match(r"I['’]", text[len(lead):])
        or any(c.isupper() for c in rest)
        or word in protected_words()
    )
    if keep:
        return text
    return lead + first.lower() + text[m.end(2):]


def main():
    sys.stdout.write(lowercase_start(to_british(sys.stdin.read())))


if __name__ == "__main__":
    main()
