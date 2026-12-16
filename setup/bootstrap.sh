#!/bin/bash
# Set up this machine from the dotfiles: install packages, stow modules, run hooks.
# Usage: setup/bootstrap.sh <profile>...   (see setup/README.md)
set -euo pipefail

source "$(dirname "$(readlink -f "$0")")/lib.sh"

usage() {
	echo "Usage: $0 <profile>...    (base is always included)"
	echo "Profiles: $(all_profiles | tr '\n' ' ')"
	echo "  e.g. $0 dev work hyprland          # desktop"
	echo "       $0 dev gnome surface family   # Surface Pro 8"
}

if (($# == 0)); then
	usage >&2
	exit 1
fi
if [[ $1 == -h || $1 == --help ]]; then
	usage
	exit 0
fi

. /etc/os-release
if [[ $ID != arch && " ${ID_LIKE:-} " != *" arch "* ]]; then
	echo ":: Error: only Arch-based distros are supported (this is $ID)." >&2
	exit 1
fi

profiles=(base)
for p in "$@"; do
	if [[ ! -d $PROFILES_DIR/$p ]]; then
		echo ":: Error: unknown profile '$p'." >&2
		usage >&2
		exit 1
	fi
	[[ " ${profiles[*]} " == *" $p "* ]] || profiles+=("$p")
done
log "Profiles: ${profiles[*]}"

mapfile -t pkgs < <(profile_list packages.txt "${profiles[@]}")
mapfile -t aur_pkgs < <(profile_list aur.txt "${profiles[@]}")
mapfile -t modules < <(profile_list stow.txt "${profiles[@]}")

run_hook pre-install.sh "${profiles[@]}"
log "Installing packages..."
install_pkgs "${pkgs[@]}"
log "Installing AUR packages..."
install_aur "${aur_pkgs[@]}"

run_hook pre-stow.sh "${profiles[@]}"
stow_modules "${modules[@]}"
run_hook post-stow.sh "${profiles[@]}"

check_modules_claimed
log "Setup complete! Please restart your session."
