#!/bin/bash
# Surface Pro 8: touchscreen sensitivity, the pen acting as a finger, and a bootloader entry for
# the linux-surface kernel.

# iptsd's built-in activation threshold (40) is above what a moving finger reaches on the Pro 8
# (about 13-34), so taps register but scrolling and swipes don't (linux-surface/iptsd#171).
# Going much lower merges neighbouring fingers, which breaks three-finger swipes.
echo ":: Writing /etc/iptsd.d/90-touch.conf..."
sudo mkdir -p /etc/iptsd.d
sudo tee /etc/iptsd.d/90-touch.conf >/dev/null <<'EOF'
[Contacts]
ActivationThreshold = 12
DeactivationThreshold = 11
EOF
# udev starts iptsd with the touch device, so there is nothing to enable; this only reloads
# the config if it is already running.
sudo systemctl try-restart 'iptsd@*'

# Make the pen act as a finger, so dragging it scrolls (hold its side button to switch back).
echo ":: Installing the pen-touch service..."
pen_touch_src="$(dirname "$(readlink -f "$0")")/pen-touch"
sudo install -Dm755 "$pen_touch_src/pen-touch.py" /usr/local/bin/pen-touch
sudo install -Dm644 "$pen_touch_src/pen-touch.service" /etc/systemd/system/pen-touch.service
sudo systemctl daemon-reload
sudo systemctl enable pen-touch.service
sudo systemctl restart pen-touch.service

# Make the bootloader offer the linux-surface kernel.
#
# systemd-boot (the EndeavourOS default) gets an entry automatically from kernel-install
# when the kernel package installs. GRUB needs its config regenerated; on the Pro 8 GRUB
# may also need an older UEFI firmware, so prefer systemd-boot there.

if [[ -f /boot/grub/grub.cfg ]]; then
	echo ":: Regenerating GRUB config for linux-surface..."
	sudo grub-mkconfig -o /boot/grub/grub.cfg
fi

if [[ $(uname -r) != *surface* ]]; then
	echo ":: Reboot into the linux-surface kernel, then check: uname -r  (should contain 'surface')"
fi
