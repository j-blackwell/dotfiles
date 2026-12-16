#!/bin/bash
# Work apps: system config that doesn't write into stowed paths.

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
