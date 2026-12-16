#!/bin/bash
# Helpers for setup/bootstrap.sh. Sourced, not run.

DOTFILES_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
PROFILES_DIR="$DOTFILES_DIR/setup/profiles"
export DOTFILES_DIR

log() { echo ":: $*"; }

all_profiles() {
	local p
	for p in "$PROFILES_DIR"/*/; do basename "$p"; done
}

# Print one list file (packages.txt, aur.txt, stow.txt) merged across the given profiles:
# one entry per line, with comments and blank lines dropped. Missing files are skipped.
profile_list() {
	local name=$1 p
	shift
	for p in "$@"; do
		if [[ -f $PROFILES_DIR/$p/$name ]]; then
			sed -e 's/#.*//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e '/^$/d' \
				"$PROFILES_DIR/$p/$name"
		fi
	done
}

install_pkgs() {
	(($#)) || return 0
	# -Syu, not -S: a profile's pre-install.sh may have just added a repo, and refreshing it
	# without upgrading would be a partial upgrade.
	sudo pacman -Syu --needed --noconfirm "$@"
}

install_aur() {
	(($#)) || return 0
	if ! command -v paru &>/dev/null && ! command -v yay &>/dev/null; then
		log "Installing paru..."
		local tmp
		tmp=$(mktemp -d)
		git clone https://aur.archlinux.org/paru-bin.git "$tmp/paru-bin"
		(cd "$tmp/paru-bin" && makepkg -si --noconfirm)
		rm -rf "$tmp"
	fi
	# --useask: let a package replace one it conflicts with (libwacom-surface, libwacom);
	# --noconfirm alone answers "no" to that and the install fails.
	"$(command -v paru || command -v yay)" -S --needed --noconfirm --useask "$@"
}

stow_modules() {
	local m
	for m in "$@"; do
		log "Stowing $m..."
		stow --adopt -d "$DOTFILES_DIR" -t "$HOME" "$m"
	done
}

# Run the given hook (pre-install.sh, pre-stow.sh, post-stow.sh) of each profile that has one.
run_hook() {
	local hook=$1 p
	shift
	for p in "$@"; do
		if [[ -f $PROFILES_DIR/$p/$hook ]]; then
			log "Running $p/$hook..."
			bash "$PROFILES_DIR/$p/$hook"
		fi
	done
}

# Every top-level module should be listed in exactly one profile's stow.txt; a new module
# that isn't would silently never be stowed.
check_modules_claimed() {
	local claimed d
	mapfile -t profiles < <(all_profiles)
	claimed=$(profile_list stow.txt "${profiles[@]}")
	for d in "$DOTFILES_DIR"/*/; do
		d=$(basename "$d")
		[[ $d == setup || $d == archive ]] && continue
		grep -qxF "$d" <<<"$claimed" ||
			log "Warning: $d/ is in no profile's stow.txt, so it is never stowed."
	done
	return 0
}
