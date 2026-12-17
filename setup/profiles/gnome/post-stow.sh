#!/bin/bash
# GNOME desktop: login manager, settings from dconf.ini if one has been dumped, and the shell
# extensions in extensions.txt.

here="$(dirname "$(readlink -f "$0")")"
source "$here/../../lib.sh"

# gsettings and dconf write through the session bus, so outside a GNOME session (e.g. a TTY)
# rerun this script inside a temporary one.
if [[ -z ${DBUS_SESSION_BUS_ADDRESS:-} ]]; then
	exec dbus-run-session -- bash "$0" "$@"
fi

# Leave an already-enabled display manager (e.g. from the EndeavourOS installer) alone.
if [[ ! -e /etc/systemd/system/display-manager.service ]]; then
	echo ":: Enabling GDM..."
	sudo systemctl enable gdm.service
fi

# Made with: dconf dump /org/gnome/ > setup/profiles/gnome/dconf.ini (then trimmed).
# Loaded before the extensions, so they add to any enabled-extensions list it sets.
if [[ -f $here/dconf.ini ]]; then
	echo ":: Loading GNOME settings..."
	dconf load /org/gnome/ <"$here/dconf.ini"
fi

mapfile -t extensions < <(profile_list extensions.txt gnome)
if ((${#extensions[@]})); then
	# --filesystem: unpack into ~/.local/share/gnome-shell/extensions and enable through
	# gsettings. The default D-Bus backend asks to confirm each install in a dialog. It also
	# tries to restart the shell, which GNOME refuses, so ignore its warning about that.
	echo ":: Installing GNOME extensions..."
	gsettings set org.gnome.shell disable-user-extensions false
	gext --filesystem install "${extensions[@]}"
	echo ":: GNOME extensions take effect at the next login."
fi
