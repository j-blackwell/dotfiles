#!/bin/bash
# Waydroid: download the Android image with Google Play, start its container service, and get it
# online through the VPN and firewalls.
# Firefox: create the web apps in firefox/webapps.cfg, and open them in full screen; set the default
# preferences in firefox/prefs.js.
set -euo pipefail

# init creates rootfs/ only once the images are in place, so an interrupted download is retried.
if [[ ! -d /var/lib/waydroid/rootfs ]]; then
	echo ":: Downloading the Waydroid Android image (with Google Play)..."
	sudo waydroid init -s GAPPS
fi

# Surfshark's tunnel has an MTU of 1280. At Waydroid's default of 1500, Android connects to sites
# but full-size replies never arrive, so pages hang and it asks to "sign in to network".
# waydroid init writes this file, so re-run this script after another init.
echo ":: Setting Android's MTU to fit the VPN..."
sudo sed -i 's/^lxc\.net\.0\.mtu = .*/lxc.net.0.mtu = 1280/' /var/lib/waydroid/lxc/waydroid/config

echo ":: Enabling the Waydroid container service..."
sudo systemctl enable --now waydroid-container.service

# Android gets its address (DHCP) and DNS from the host over waydroid0. Waydroid adds nftables rules
# accepting that, but a drop in another firewall's chain still wins, so each active one needs its
# own. ufw drops DHCP without logging it.
echo ":: Letting waydroid0 through ufw..."
sudo ufw allow in on waydroid0 to any port 67 proto udp
sudo ufw allow in on waydroid0 to any port 53
sudo ufw route allow in on waydroid0

# EndeavourOS also runs firewalld by default, where waydroid0 would land in the public zone.
if systemctl is-active --quiet firewalld.service &&
	! sudo firewall-cmd --permanent --zone=trusted --query-interface=waydroid0 &>/dev/null; then
	echo ":: Trusting waydroid0 in firewalld..."
	sudo firewall-cmd --permanent --zone=trusted --add-interface=waydroid0
	sudo firewall-cmd --reload
fi

echo ":: Installing the Firefox web apps startup script..."
firefox_src="$(dirname "$(readlink -f "$0")")/firefox"
sudo install -Dm644 "$firefox_src/autoconfig.js" /usr/lib/firefox/defaults/pref/autoconfig.js
sudo install -Dm644 "$firefox_src/webapps.cfg" /usr/lib/firefox/webapps.cfg
sudo install -Dm644 -t /usr/lib/firefox/webapp-icons "$firefox_src"/webapp-icons/*

echo ":: Installing the Firefox default preferences..."
sudo install -Dm644 "$firefox_src/prefs.js" /usr/lib/firefox/browser/defaults/preferences/family.js
