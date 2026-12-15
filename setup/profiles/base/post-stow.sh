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

# Yazi packages (from the stowed package.toml)
if command -v ya &>/dev/null; then
	echo ":: Installing Yazi packages..."
	ya pkg install
fi

echo ":: Refreshing font cache..."
fc-cache -f
