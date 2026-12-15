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

# Time sync
sudo systemctl enable --now systemd-timesyncd

# Chrome update-nag policy
# google-chrome-stable (AUR) has no GoogleUpdater service, so Chrome's built-in
# update checker perpetually fails and nags with a "Can't update" notification.
# Updates are handled by pacman instead; disabling the checker via managed
# policy replaces the nag with "Updates are disabled by your administrator"
# in chrome://settings/help.
sudo mkdir -p /etc/opt/chrome/policies/managed
sudo tee /etc/opt/chrome/policies/managed/policy.json >/dev/null <<'EOF'
{
    "UpdateDisabled": true
}
EOF

# Graphics portals
systemctl --user enable --now dbus.service

# OpenCode
if ! command -v opencode &>/dev/null; then
	echo ":: Installing OpenCode..."
	curl -fsSL https://opencode.ai/install | bash
fi

# Global npm packages, installed under ~/.local (bin/ is on PATH) rather than npm's
# default /usr prefix, which needs sudo and is pacman's territory.
NPM_GLOBAL_PKGS=(
	"@googleworkspace/cli" # gws: Google Tasks for the scratch call note (scratchnote_actions.py)
)
echo ":: Installing global npm packages..."
npm install -g --prefix "$HOME/.local" --allow-scripts="$(IFS=,; echo "${NPM_GLOBAL_PKGS[*]}")" "${NPM_GLOBAL_PKGS[@]}"
