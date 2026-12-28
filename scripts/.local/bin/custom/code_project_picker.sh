#!/usr/bin/env bash
# code_project_picker.sh: pick a code project with fzf and open its tmux session (nvim + claude
# windows) in this terminal, through tmux_project.sh. The terminal counterpart of
# rofi/code_project.py, for GNOME, where SUPER+C runs it in a GNOME Terminal window (gnome
# profile's dconf.ini). Esc, or quitting tmux, closes that window.
set -euo pipefail

bases=(~/code ~/code-personal)

projects() {
	local base dir
	for base in "${bases[@]}"; do
		[[ -d $base ]] || continue
		for dir in "$base"/*/; do
			dir=${dir%/}
			printf '%s\t%s\n' "${dir##*/}" "$dir"
		done
	done
}

pick=$(projects | fzf --delimiter='\t' --with-nth=1 --prompt='code project> ' \
	--height=100% --reverse) || exit 0
name=${pick%%$'\t'*}
dir=${pick#*$'\t'}

exec "$(dirname "$(realpath "$0")")/tmux_project.sh" "$name" "$dir"
