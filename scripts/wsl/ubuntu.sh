#!/bin/bash
# config wsl

# Source library
. <(curl -fsSL https://raw.githubusercontent.com/nhattVim/dotfiles/refs/heads/master/scripts/lib.sh) && clear
declare -F ok >/dev/null || { echo "Failed to load lib.sh" >&2; exit 1; }

# Require boot script
run_gnome_script "boot.sh" || exit 1

# Start script
gum style \
    --foreground 213 --border-foreground 213 --border rounded \
    --align center --width 90 --margin "1 2" --padding "2 4" \
    "  ____   __ __   ____  ______      ______  ____   __ __   ___   ____    ____  " \
    " |    \ |  |  | /    ||      |    |      ||    \ |  |  | /   \ |    \  /    | " \
    " |  _  ||  |  ||  o  ||      |    |      ||  D  )|  |  ||     ||  _  ||   __| " \
    " |  |  ||  _  ||     ||_|  |_|    |_|  |_||    / |  |  ||  O  ||  |  ||  |  | " \
    " |  |  ||  |  ||  _  |  |  |        |  |  |    \ |  :  ||     ||  |  ||  |_ | " \
    " |  |  ||  |  ||  |  |  |  |        |  |  |  .  \|     ||     ||  |  ||     | " \
    " |__|__||__|__||__|__|  |__|        |__|  |__|\_| \__,_| \___/ |__|__||___,_| " \
    "                                                                              " \
    " ---------------------- Script developed by nhattVim ------------------------ " \
    "                                                                              " \
    "  ----------------- Github: https://github.com/nhattVim --------------------  " \
    "                                                                              "

gum style \
    --border-foreground 6 --border rounded \
    --align left --width 90 --margin "1 2" --padding "2 4" \
    "${YELLOW}WARN:${PINK} Ensure that you have a stable internet connection ${YELLOW}(Highly Recommended)  ${RESET}" \
    "                                                                                                       ${RESET}" \
    "${YELLOW}WARN:${PINK} You will be required to answer some questions during the installation            ${RESET}"

# Install package
run_gnome_script "pkgs.sh"

# Install win32yank clipboard
if ! command -v win32yank.exe &>/dev/null; then
    act "Installing win32yank..."
    tmp_win32yank=$(mktemp -d)
    if curl -fsSL -o "$tmp_win32yank/win32yank-x64.zip" https://github.com/equalsraf/win32yank/releases/download/v0.1.1/win32yank-x64.zip &&
        unzip -q "$tmp_win32yank/win32yank-x64.zip" -d "$tmp_win32yank" &&
        chmod +x "$tmp_win32yank/win32yank.exe" &&
        sudo mv "$tmp_win32yank/win32yank.exe" /usr/local/bin/; then
        ok "win32yank installed successfully"
    else
        err "Failed to install win32yank"
    fi
    rm -rf "$tmp_win32yank"
fi

# Config MYnvim
note "Setting up MYnvim..."
if [ -d $HOME/.config/nvim ]; then
    rm -rf $HOME/.config/nvim &&
        ok "Del old neovim folder completed" || err "Failed to del neovim folder"
fi

if [ -d $HOME/.local/share/nvim ]; then
    rm -rf $HOME/.local/share/nvim &&
        ok "Del old neovim data folder completed" || err "Failed to del neovim data folder"
fi

git clone https://github.com/nhattVim/MYnvim.git ~/.config/nvim --depth 1 &&
    ok "Setup MYnvim successfully" || err "Failed to setup MYnvim"

# Clone dotfiles
DOTFILES_DIR=$(mktemp -d)
trap 'rm -rf "$DOTFILES_DIR"' EXIT
note "Cloning dotfiles..."
if git clone -b gnome https://github.com/nhattVim/dotfiles.git --depth 1 "$DOTFILES_DIR"; then
    ok "Cloned dotfiles successfully"
else
    err "Failed to clone dotfiles"
    exit 1
fi

note "Starting configuration..."

folder=(
    fastfetch
    ranger
    tmux
)

# Back up configuration files
for DIR in "${folder[@]}"; do
    DIRPATH="$HOME/.config/$DIR"
    if [ -d "$DIRPATH" ]; then
        note "Config for $DIR found, attempting to back up."
        BACKUP_DIR="$DIRPATH-backup-$(date +%m%d_%H%M)"
        mv "$DIRPATH" "$BACKUP_DIR"
        note "Backup $DIRPATH to $BACKUP_DIR"
    fi
done

# Copy configuration files
mkdir -p "$HOME/.config"
for ITEM in "${folder[@]}"; do
    if [[ -d "$DOTFILES_DIR/config/$ITEM" ]]; then
        cp -r "$DOTFILES_DIR/config/$ITEM" "$HOME/.config/"
        ok "Copied $ITEM successfully"
    elif [[ -f "$DOTFILES_DIR/config/$ITEM" ]]; then
        cp "$DOTFILES_DIR/config/$ITEM" "$HOME/.config/"
        ok "Copied $ITEM successfully"
    fi
done

# Copy other files
cp "$DOTFILES_DIR/assets/.zshrc" "$HOME" && { ok "Copy completed"; } || {
    err "Failed to copy .zshrc"
}

# Check installation log
if [ -f "$HOME/install.log" ]; then
    gum confirm "${CYAN} Do you want to check log?" && gum pager <"$HOME/install.log"
    gum confirm "${CYAN} Do you want to reinstall failed packages?" && retry_failed_installs
fi

# Change shell to zsh
note "Changing shell to zsh..."
chsh -s "$(command -v zsh)" || err "Failed to change shell"
cd "$HOME"

ok "Setup completed successfully!"
zsh
