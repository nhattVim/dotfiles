#!/bin/bash

# source library
. <(curl -fsSL https://raw.githubusercontent.com/nhattVim/dotfiles/refs/heads/master/scripts/lib.sh) && clear
declare -F ok >/dev/null || { echo "Failed to load lib.sh" >&2; exit 1; }

# start script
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

# dotfiles directory
DOTFILES_DIR=$(mktemp -d)
trap 'rm -rf "$DOTFILES_DIR"' EXIT

# check dotfiles
note "Cloning dotfiles..."
if git clone -b gnome https://github.com/nhattVim/dotfiles.git --depth 1 "$DOTFILES_DIR"; then
    ok "Cloned dotfiles successfully"
else
    err "Failed to clone dotfiles" && exit 1
fi

note "Copying config files"

# list folders to backup
folders=(
    alacritty
    kitty
    neofetch
    ranger
    rofi
    tmux
    gtk-4.0
)

# backup folders
for DIR in "${folders[@]}"; do
    DIRPATH=$HOME/.config/"$DIR"
    if [ -d "$DIRPATH" ]; then
        note "Config for $DIR found, attempting to back up."
        BACKUP_DIR="$DIRPATH-backup-$(date +%m%d_%H%M)"
        mv "$DIRPATH" "$BACKUP_DIR"
        note "Backup $DIRPATH to $BACKUP_DIR"
    fi
done

# copy config folder
mkdir -p "$HOME/.config"
cp -r "$DOTFILES_DIR/config/." "$HOME/.config/" && { ok "Copy config files completed"; } || {
    err "Failed to copy config files"
}

# copying assets folder
cp -r "$DOTFILES_DIR/assets/." "$HOME/" && { ok "Copy assets completed"; } || {
    err "Failed to copy assets"
}

# Reload fonts && cleanup backups folders
fc-cache -fv && cleanup_backups

# Download additional wallpapers
note "Downloading additional wallpapers..."
WALLPAPERS_DIR=$(mktemp -d)
if git clone https://github.com/nhattVim/wallpapers --depth 1 "$WALLPAPERS_DIR"; then
    note "Wallpapers downloaded successfully."

    mkdir -p "$HOME/Pictures/Wallpapers"
    if cp -R "$WALLPAPERS_DIR/wallpapers/"* "$HOME/Pictures/Wallpapers/"; then
        note "Wallpapers copied successfully."
    else
        err "Copying wallpapers failed."
    fi
else
    err "Downloading additional wallpapers failed"
fi
rm -rf "$WALLPAPERS_DIR"

# Change shell to zsh
note "Changing default shell to zsh..."

if chsh -s "$(command -v zsh)"; then
    note "Shell changed successfully to zsh."
else
    err "Failed to change shell"
fi
