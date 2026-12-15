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
./setup/bootstrap.sh dev hyprland   # desktop
./setup/bootstrap.sh dev gnome      # 2-in-1 laptop
```

| Profile    | What it adds                                                                  |
| ---------- | ----------------------------------------------------------------------------- |
| `base`     | CLI tools, nvim/tmux/zsh, apps, fonts, services; shared modules (`system`, …) |
| `dev`      | Docker, Rust, Helm, OpenTofu, DuckDB, …                                       |
| `hyprland` | Hyprland, waybar, rofi, swaync, …; `hypr`, `waybar`, `rofi`, `desktop-hypr`   |
| `gnome`    | GNOME, GDM, auto-rotation; loads `profiles/gnome/dconf.ini` if present        |

The run, in order:

1. Installs every selected profile's `packages.txt` (pacman), then `aur.txt` (paru, or yay).
2. Runs each profile's `pre-stow.sh`.
3. Stows every module listed in the profiles' `stow.txt` (with `--adopt`).
4. Runs each profile's `post-stow.sh` (installers that write next to stowed config).
5. Warns about any top-level module that no profile stows.

### Adding things

- **A package**: add a line to the right profile's `packages.txt` or `aur.txt`.
- **A stow module**: create the directory and list it in one profile's `stow.txt`.
- **A profile** (e.g. `kde`): create `profiles/kde/` with any of the files above.

### GNOME settings

Once the GNOME machine is set up how you like it, save the settings into the repo:

```bash
dconf dump /org/gnome/ > setup/profiles/gnome/dconf.ini
```

Trim it to the keys you care about (keybindings, touchpad, extensions, interface); the rest is
window state and caches. `post-stow.sh` loads it on the next run.
