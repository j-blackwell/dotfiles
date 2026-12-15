#!/bin/bash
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
