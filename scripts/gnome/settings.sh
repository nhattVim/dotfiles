#!/bin/bash
# Install packages

# Source library
. <(curl -fsSL https://raw.githubusercontent.com/nhattVim/dotfiles/refs/heads/master/scripts/lib.sh)
declare -F ok >/dev/null || { echo "Failed to load lib.sh" >&2; exit 1; }

note "Setting up Gnome."
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
gsettings set org.gnome.desktop.interface cursor-theme "M200"
gsettings set org.gnome.desktop.interface icon-theme "Candy-icons"
gsettings set org.gnome.desktop.interface gtk-theme "(Modded) Catppuccin-Macchiato-Standard-Lavender-dark"

gsettings set org.gnome.desktop.background picture-uri "file://$HOME/Pictures/Wallpapers/lady-light.png"
gsettings set org.gnome.desktop.background picture-uri-dark "file://$HOME/Pictures/Wallpapers/anime-night.jpg"

gsettings set org.gnome.mutter dynamic-workspaces false
gsettings set org.gnome.desktop.wm.preferences num-workspaces 5
gsettings set org.gnome.desktop.wm.preferences resize-with-right-button true
gsettings set org.gnome.desktop.wm.preferences button-layout "menu:minimize,maximize,close"
gsettings set org.gnome.shell favorite-apps "@as []"

gsettings set org.gnome.desktop.default-applications.terminal exec 'kitty'
gsettings set org.gnome.desktop.default-applications.terminal exec-arg ''

gsettings set org.gnome.desktop.input-sources sources "[('xkb', 'us'), ('ibus', 'Unikey')]"

gsettings set org.gnome.login-screen banner-message-enable true 2>/dev/null || true
gsettings set org.gnome.login-screen banner-message-text "Welcome to nhattVim's Linux Setup" 2>/dev/null || true
