#!/usr/bin/env bash
# tmux_project.sh: open the tmux session for a project directory, creating it with an nvim
# window and a claude window if it doesn't exist yet. Shared by SUPER+C / SUPER+D
# (rofi/code_project.py, rofi/specific_code_project.py) and wt.
#
# usage: tmux_project.sh [-w] <session> <dir>
#   -w  open it in a new terminal window (settings/terminal.sh) instead of taking over this
#       terminal or tmux client
set -euo pipefail

usage="usage: tmux_project.sh [-w] <session> <dir>"
window=0
if [[ ${1:-} == -w ]]; then
	window=1
	shift
fi
name=${1:?$usage}
dir=${2:?$usage}
name=${name//[.:]/_} # tmux session names can't contain "." or ":"

if ((window)); then
	# Hyprland's terminal setting, or GNOME Terminal where Hyprland isn't set up (not Console,
	# which keeps the window open after tmux exits).
	term=(gnome-terminal --)
	term_file="$HOME/.config/hypr/settings/terminal.sh"
	if [[ -f $term_file ]]; then term=("$(<"$term_file")"); fi
	# Unset TMUX so the new terminal attaches instead of refusing to nest, and detach it
	# so it outlives the caller (a tmux popup or a rofi launcher). All three fds go to
	# /dev/null: a tmux popup stays open until nothing holds its pty, stdin included.
	env -u TMUX -u TMUX_PANE setsid -f "${term[@]}" "$(realpath "$0")" "$name" "$dir" \
		</dev/null >/dev/null 2>&1
	exit 0
fi

nvim_cmd="zsh -ic 'nvim .; exec zsh'"
claude_cmd="zsh -ic 'claude; exec zsh'"

if ! tmux has-session -t "=$name" 2>/dev/null; then
	if [[ -z ${TMUX:-} ]]; then
		# Create it from inside the terminal, so nvim starts at the terminal's real size rather
		# than tmux's 80x24 default (which wraps startup messages into a hit-enter prompt).
		exec tmux new-session -s "$name" -c "$dir" "$nvim_cmd" \; \
			new-window -d -t "=$name:" -c "$dir" "$claude_cmd"
	fi
	# Inside tmux it has to start detached, so give it this client's size for the same reason.
	size=()
	read -r w h < <(tmux display-message -p '#{client_width} #{client_height}')
	if [[ -n ${w:-} && -n ${h:-} ]]; then size=(-x "$w" -y "$h"); fi
	tmux new-session -d -s "$name" -c "$dir" "${size[@]}" "$nvim_cmd"
	tmux new-window -d -t "=$name:" -c "$dir" "$claude_cmd"
fi

if [[ -n ${TMUX:-} ]]; then
	exec tmux switch-client -t "=$name"
fi
exec tmux attach-session -t "=$name"
