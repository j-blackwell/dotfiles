#!/bin/bash
# System services and installers that don't write into stowed paths.

echo ":: Configuring system services..."

# Maintenance
sudo systemctl enable --now reflector.service
sudo systemctl enable fstrim.timer
sudo systemctl enable paccache.timer

# Network & Bluetooth
sudo systemctl enable --now bluetooth.service
sudo ufw enable
sudo systemctl enable --now ufw.service
sudo systemctl enable --now surfsharkd2.service # the Surfshark package leaves this to us
# Surfshark's OpenVPN fallback reads its keys from /etc/openvpn/client/surfshark/ as the logged-in
# user, but the openvpn package keeps /etc/openvpn/client to the openvpn user and network group.
# Without this, a fallback to OpenVPN fails ("static.key ... Permission denied") and leaves no VPN.
# Takes effect at the next login.
sudo usermod -aG network "$USER"

# Time sync
sudo systemctl enable --now systemd-timesyncd

# Graphics portals
systemctl --user enable --now dbus.service

# Claude Code CLI (updates itself, so not from the AUR). Installs to ~/.local/bin, which may
# not be on PATH yet here.
if ! command -v claude &>/dev/null && [[ ! -x $HOME/.local/bin/claude ]]; then
	echo ":: Installing Claude Code..."
	curl -fsSL https://claude.ai/install.sh | bash
fi

# Global npm packages, installed under ~/.local (bin/ is on PATH) rather than npm's
# default /usr prefix, which needs sudo and is pacman's territory.
NPM_GLOBAL_PKGS=(
	"@googleworkspace/cli" # gws: Google Tasks for the scratch call note (scratchnote_actions.py)
)
echo ":: Installing global npm packages..."
npm install -g --prefix "$HOME/.local" --allow-scripts="$(IFS=,; echo "${NPM_GLOBAL_PKGS[*]}")" "${NPM_GLOBAL_PKGS[@]}"
