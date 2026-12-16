#!/bin/bash
# Add the linux-surface pacman repo and trust its signing key, so packages.txt can install
# from it. Steps from https://github.com/linux-surface/linux-surface/wiki/Installation-and-Setup
set -euo pipefail

KEY=56C464BAAC421453

if ! sudo pacman-key --list-keys "$KEY" &>/dev/null; then
	echo ":: Importing the linux-surface signing key..."
	curl -fsSL https://raw.githubusercontent.com/linux-surface/linux-surface/master/pkg/keys/surface.asc |
		sudo pacman-key --add -
	sudo pacman-key --finger "$KEY"
	sudo pacman-key --lsign-key "$KEY"
fi

if ! grep -q '^\[linux-surface\]' /etc/pacman.conf; then
	echo ":: Adding the linux-surface repo to /etc/pacman.conf..."
	sudo tee -a /etc/pacman.conf >/dev/null <<'EOF'

[linux-surface]
Server = https://pkg.surfacelinux.com/arch/
EOF
fi
