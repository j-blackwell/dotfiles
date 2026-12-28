#!/bin/bash
# Installers that write next to stowed config, so they run after stow rather than leave
# files that `stow --adopt` would then pull into the repo.

# Oh My Zsh. KEEP_ZSHRC keeps the stowed ~/.zshrc instead of replacing it with a template.
if [ ! -d "$HOME/.oh-my-zsh" ]; then
	echo ":: Installing Oh My Zsh..."
	KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
fi

# ZSH plugins
ZSH_CUSTOM=${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}
if [ -d "$HOME/.oh-my-zsh" ]; then
	echo ":: Installing ZSH plugins..."
	[ ! -d "$ZSH_CUSTOM/plugins/zsh-autosuggestions" ] && git clone https://github.com/zsh-users/zsh-autosuggestions "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
	[ ! -d "$ZSH_CUSTOM/plugins/fast-syntax-highlighting" ] && git clone https://github.com/zdharma-continuum/fast-syntax-highlighting.git "$ZSH_CUSTOM/plugins/fast-syntax-highlighting"
fi

# tmux plugin manager, which tmux.conf runs on load; plugins then install with <prefix> I.
if [ ! -d "$HOME/.tmux/plugins/tpm" ]; then
	echo ":: Installing tmux plugin manager..."
	git clone https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
fi

# Default shell. Through sudo, as chsh on its own asks for the password again.
user=$(id -un)
if [[ $(getent passwd "$user" | cut -d: -f7) != */zsh ]]; then
	echo ":: Making zsh the default shell (applies from the next login)..."
	sudo chsh -s /usr/bin/zsh "$user"
fi

# Disconnect Surfshark when the session ends, so the next login can reconnect (the unit, stowed
# from system/, says why). Starts with the next graphical session.
echo ":: Enabling surfshark-logout.service..."
systemctl --user daemon-reload
systemctl --user enable surfshark-logout.service

echo ":: Refreshing font cache..."
fc-cache -f
