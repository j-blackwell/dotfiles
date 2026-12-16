#!/bin/bash
# Hyprland desktop: system fixes and tools that need the stowed config.

# The default Arch /etc/pam.d/hyprlock is missing the PAM header and account/session
# stanzas, which makes hyprlock SIGABRT in pam_end() (hyprwm/hyprlock#953).
echo ":: Writing /etc/pam.d/hyprlock..."
sudo tee /etc/pam.d/hyprlock >/dev/null <<'EOF'
#%PAM-1.0
auth       include      login
account    include      login
session    include      login
EOF

# ydotoold: replays short middle clicks swallowed by the dictation bind (see dictation.sh)
systemctl --user enable --now ydotool.service

# hyprwhspr (dictation) backend venv + model. Runs after stow so it writes into the
# stowed config rather than one stow would then --adopt.
if command -v hyprwhspr &>/dev/null; then
	echo ":: Setting up hyprwhspr..."
	hyprwhspr setup auto --backend onnx-asr --no-waybar --no-mic-osd --no-systemd --hypr-bindings
fi

# Yazi packages (from the stowed package.toml)
if command -v ya &>/dev/null; then
	echo ":: Installing Yazi packages..."
	ya pkg install
fi
