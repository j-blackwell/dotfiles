#!/usr/bin/env bash
# Pick a text file mentioned in a tmux pane's scrollback and open it in nvim in a split to the right.
# Catches bare paths, path:line[:col], @path:line (Claude Code), a/ b/ (git diff) and
# `File "x.py", line 12` (Python tracebacks), and file:// hyperlinks, which open their full hidden
# path whatever the label shows. Relative paths resolve against the pane's directory,
# then the repo root. Existing, non-binary files are offered, most recent first; absolute and ~/
# paths that no longer exist (say, a scratchpad wiped by a reboot) are listed greyed out.
#
# Usage: tmux_open_file.sh <pane_id> <pane_current_path>
set -uo pipefail

pane=$1
cwd=$2
root=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null)

resolve() {
    local p=$1 base
    case $p in
        "~/"*) p="$HOME/${p#\~/}" ;;
    esac
    if [[ $p == /* ]]; then
        [[ -f $p ]] && printf '%s' "$p" && return 0
        return 1
    fi
    for base in "$cwd" ${root:+"$root"}; do
        [[ -f $base/$p ]] && printf '%s' "$(realpath -s "$base/$p")" && return 0
        # git diff headers: a/path, b/path
        [[ $p == [ab]/* && -f $base/${p#?/} ]] && printf '%s' "$(realpath -s "$base/${p#?/}")" && return 0
    done
    return 1
}

is_text() { [[ ! -s $1 ]] || grep -Iq . "$1"; }

declare -A seen_tok seen_file
# -e keeps escape sequences, so file:// OSC 8 hyperlinks (Claude Code's file references) give up
# their full path: each such link is swapped for that path (as ~/... under $HOME) plus any :line
# in its label, then the remaining escape sequences are dropped.
candidates=$(
    tmux capture-pane -J -e -p -S -1000 -t "$pane" |
        HOME=$HOME perl -pe '
            my $st = qr/(?:\e\\|\a)/;
            s{\e\]8;[^;\e\a]*;file://[^/\e\a]*(/[^\e\a]*)$st(.*?)(?=\e\]8;[^;\e\a]*;$st|$)}{
                my ($p, $label) = ($1, $2);
                $p =~ s/%([0-9A-Fa-f]{2})/chr hex $1/ge;
                $p =~ s/^\Q$ENV{HOME}\E\//~\//;
                $label =~ s/\e\[[0-9;:?]*[A-Za-z]//g;
                $label =~ /(:\d+(?::\d+)?)\s*$/ ? "$p$1" : $p
            }ge;
            s/\e\][^\a\e]*$st//g;
            s/\e\[[0-9;:?]*[A-Za-z]//g;
        ' |
        sed -E 's/"([^"]+)", line ([0-9]+)/\1:\2/g' |
        grep -oP '[\w./~@%+-]+(?::\d+){0,2}' |
        tac
)

choices=$(
    while IFS= read -r tok; do
        tok=${tok#@}
        tok=${tok%%[.,;]}
        [[ $tok == */* || $tok == *.* ]] || continue
        [[ -n ${seen_tok[$tok]:-} ]] && continue
        seen_tok[$tok]=1

        path=$tok line=
        if [[ $tok =~ ^(.+):([0-9]+)(:[0-9]+)?$ ]]; then
            path=${BASH_REMATCH[1]} line=${BASH_REMATCH[2]}
        fi
        if abs=$(resolve "$path"); then
            is_text "$abs" || continue
            label=$tok missing=
        else
            # Missing: only absolute or ~/ paths with a directory part, not directories, URL
            # fragments (//host/...) or slash commands (/help).
            [[ $path =~ ^(/|~/)[^/]+/.*[^/]$ && $path != //* ]] || continue
            abs=${path/#\~\//$HOME/}
            [[ -d $abs ]] && continue
            label=$'\e[90m'"$tok (missing)"$'\e[0m' missing=1
        fi
        key="$abs:$line"
        [[ -n ${seen_file[$key]:-} ]] && continue
        seen_file[$key]=1
        printf '%s\t%s\t%s\t%s\n' "$label" "$abs" "$line" "$missing"
    done <<<"$candidates"
)

[[ -z $choices ]] && { tmux display-message "no files found in pane"; exit 0; }

pick=$(fzf-tmux -d20 --ansi --delimiter=$'\t' --with-nth=1 <<<"$choices") || exit 0
IFS=$'\t' read -r _ abs line missing <<<"$pick"
[[ -n $missing ]] && { tmux display-message "no longer exists: $abs"; exit 0; }

tmux split-window -h -t "$pane" -c "$cwd" nvim ${line:++"$line"} "$abs"
