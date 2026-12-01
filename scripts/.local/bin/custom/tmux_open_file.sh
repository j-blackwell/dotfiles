#!/usr/bin/env bash
# Pick a text file mentioned in a tmux pane's scrollback and open it in nvim in a split to the right.
# Catches bare paths, path:line[:col], @path:line (Claude Code), a/ b/ (git diff) and
# `File "x.py", line 12` (Python tracebacks). Relative paths resolve against the pane's directory,
# then the repo root. Only existing, non-binary files are offered, most recent first.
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
candidates=$(
    tmux capture-pane -J -p -S -1000 -t "$pane" |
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
        abs=$(resolve "$path") || continue
        is_text "$abs" || continue
        key="$abs:$line"
        [[ -n ${seen_file[$key]:-} ]] && continue
        seen_file[$key]=1
        printf '%s\t%s\t%s\n' "$tok" "$abs" "$line"
    done <<<"$candidates"
)

[[ -z $choices ]] && { tmux display-message "no files found in pane"; exit 0; }

pick=$(fzf-tmux -d20 --delimiter=$'\t' --with-nth=1 <<<"$choices") || exit 0
IFS=$'\t' read -r _ abs line <<<"$pick"

tmux split-window -h -t "$pane" -c "$cwd" nvim ${line:++"$line"} "$abs"
