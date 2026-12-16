#!/bin/bash
# GNOME desktop: login manager, and settings from dconf.ini if one has been dumped.

# Leave an already-enabled display manager (e.g. from the EndeavourOS installer) alone.
if [[ ! -e /etc/systemd/system/display-manager.service ]]; then
	echo ":: Enabling GDM..."
	sudo systemctl enable gdm.service
fi

# Made with: dconf dump /org/gnome/ > setup/profiles/gnome/dconf.ini (then trimmed).
dconf_file="$(dirname "$(readlink -f "$0")")/dconf.ini"
if [[ -f $dconf_file ]]; then
	echo ":: Loading GNOME settings..."
	if [[ -n ${DBUS_SESSION_BUS_ADDRESS:-} ]]; then
		dconf load /org/gnome/ <"$dconf_file"
	else
		dbus-run-session -- dconf load /org/gnome/ <"$dconf_file"
	fi
fi
