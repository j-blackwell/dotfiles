# Setup & post-install

Sets up an Arch-based machine (Arch, EndeavourOS) from these dotfiles.

## Manual steps (before setup)

On EndeavourOS the installer covers 1–3; set up passwordless sudo if you want unattended runs.

### 1. Terminal tools

```bash
pacman -S vim man git
```

### 2. User management

Add your user and add them to the `wheel` group.

```bash
useradd -m james
passwd james
usermod -aG wheel james
```

### 3. Sudoers

Edit the sudoers file using `visudo` and uncomment: `%wheel ALL=(ALL:ALL) NOPASSWD: ALL`

```bash
EDITOR=vim visudo
```

### 4. GRUB

Change `GRUB_TIMEOUT_STYLE` to "hidden" in `/etc/default/grub`.

```bash
sudo grub-mkconfig -o /boot/grub/grub.cfg
```

### 5. 32-bit & Pacman

Uncomment `[multilib]` in `/etc/pacman.conf` and add `ILoveCandy`.

---

## Automation

Pick the profiles for this machine (`base` is always included):

```bash
./setup/bootstrap.sh dev work hyprland          # desktop
./setup/bootstrap.sh dev gnome surface family   # Surface Pro 8
```

| Profile    | What it adds                                                                   |
| ---------- | ------------------------------------------------------------------------------ |
| `base`     | CLI tools, Claude Code, nvim/tmux/zsh, apps, fonts, services; `system`, …      |
| `dev`      | Docker, Rust, pyenv, DuckDB                                                    |
| `work`     | Slack, Dropbox, Chrome, Zen, LibreOffice, gcloud, Helm, OpenTofu; `chrome`, …  |
| `family`   | Spotify, Waydroid (Android apps), Chromium; `chromium`                         |
| `hyprland` | Hyprland, kitty, waybar, rofi, yazi, …; `hypr`, `kitty`, `waybar`, `yazi`, …   |
| `gnome`    | GNOME, GDM, auto-rotation, shell extensions; loads `profiles/gnome/dconf.ini`  |
| `surface`  | linux-surface repo and kernel, `iptsd` (touch/pen), `libwacom-surface`         |

The run, in order:

1. Runs each profile's `pre-install.sh` (e.g. adding a pacman repo).
1. Upgrades the system and installs every selected profile's `packages.txt` (pacman),
   then `aur.txt` (paru, or yay).
1. Runs each profile's `pre-stow.sh`.
1. Stows every module listed in the profiles' `stow.txt` (with `--adopt`).
1. Runs each profile's `post-stow.sh` (installers that write next to stowed config).
1. Warns about any top-level module that no profile stows.

### Adding things

- **A package**: add a line to the right profile's `packages.txt` or `aur.txt`.
- **A GNOME extension**: add its UUID to `profiles/gnome/extensions.txt` (see below).
- **A stow module**: create the directory and list it in one profile's `stow.txt`.
- **A profile** (e.g. `kde`): create `profiles/kde/` with any of the files above.

### Surface Pro 8

- Install with **systemd-boot** (the EndeavourOS default): on the Pro 8, GRUB may need the UEFI
  firmware downgraded first. Secure Boot must be off in the Surface UEFI for this setup.
- systemd-boot gets a linux-surface entry automatically. After rebooting, `uname -r` should
  contain `surface`; if the stock kernel boots instead, set `default` in `loader/loader.conf`.
- Check support with linux-surface's
  [Surface Pro 8 page](https://github.com/linux-surface/linux-surface/wiki/Surface-Pro-8).
- The rear camera works through libcamera (`cam --list` shows it). The front camera needs a
  linux-surface kernel based on 7.4 or later, and the IR camera has no driver yet.
- Touch only works on the linux-surface kernel. Its sensitivity is set in
  `profiles/surface/post-stow.sh`, which writes `/etc/iptsd.d/90-touch.conf`: raise the
  thresholds in the script and re-run it if you get phantom touches.

### Firefox web apps

The `family` profile creates the web apps listed in `WEB_APPS` in `profiles/family/firefox/webapps.cfg`
(with their app-menu launchers) and opens web apps in full screen (F11 leaves it). That startup script
is copied into `/usr/lib/firefox/` by the profile's `post-stow.sh`, so re-run that and restart Firefox
after changing it. Each listed app goes in the Firefox profile named by its `profile` (Facebook
Marketplace in Anna), or else in the one named in `WEB_APPS_PROFILE` (James); the other profiles have
it uninstalled at startup, but keep web apps added there by hand, and a throwaway profile started with
`-profile <dir>` is left alone. A web app already there for the site that opens somewhere other than
the listed URL is replaced. Removing an app from the list
doesn't uninstall it, so also add its URL to `REMOVED_WEB_APPS`, which uninstalls it from every profile.

A site that works better on Chrome's engine gets a Chromium launcher in the `chromium` module instead:
a `.desktop` file running `chromium --app=<url> --start-fullscreen`, whose `StartupWMClass` is
`chrome-<host>_<path, with / as _>-Default`, plus its icon under `.local/share/icons/hicolor/`. BBC iPlayer is one:
as a Firefox web app, a GNOME three-finger gesture over it stopped taps from bringing up its controls.

### Waydroid (Android apps)

The `family` profile installs Waydroid with Google Play. The Play Store refuses sign-in until the
device is registered, once per machine:

1. Open Waydroid (`waydroid show-full-ui`) and leave it running.
1. Get the device's Android ID:

   ```bash
   sudo waydroid shell -- sh -c "sqlite3 /data/data/*/*/gservices.db 'select value from main where name = \"android_id\";'"
   ```

1. Register it at <https://www.google.com/android/uncertified>, wait 10-20 minutes, then run
   `waydroid session stop` and open Waydroid again.

### GNOME settings

Once the GNOME machine is set up how you like it, save the settings into the repo:

```bash
dconf dump /org/gnome/ > setup/profiles/gnome/dconf.ini
```

Trim it to the keys you care about (keybindings, touchpad, extensions, interface); the rest is
window state and caches. `post-stow.sh` loads it on the next run.

### GNOME extensions

`profiles/gnome/extensions.txt` lists the extensions by UUID, which is shown on the extension's
page at extensions.gnome.org. `post-stow.sh` installs and enables them with
[`gext`](https://github.com/essembeh/gnome-extensions-cli). They start at the next login.

Nothing updates them automatically, so after a GNOME upgrade, or now and then:

```bash
gext --filesystem update
```

Their settings live under `/org/gnome/shell/extensions/`, so the dconf dump above saves them.
