#!/bin/bash
# Asus ROG Laptops #

# Source library
. <(curl -fsSL https://raw.githubusercontent.com/nhattVim/dotfiles/refs/heads/master/scripts/lib.sh)
declare -F ok >/dev/null || { echo "Failed to load lib.sh" >&2; exit 1; }

# Packages
pacman=(power-profiles-daemon switcheroo-control)
aur=(asusctl supergfxctl)

# Install ASUS ROG packages
note "Installing ASUS ROG packages ..."

for pkg in "${pacman[@]}"; do
    install_arch_pkg "$pkg"
done

for pkg in "${aur[@]}"; do
    install_arch_pkg "$pkg"
done

# Enable ROG services
note "Activating ROG services..."
enable_service "supergfxd.service"
enable_service "switcheroo-control.service"
enable_service "power-profiles-daemon.service"

# Start asusd
sudo mkdir -p /etc/asusd
sudo systemctl daemon-reload
sudo systemctl reset-failed asusd.service
sudo systemctl start asusd.service

# Set battery charging limit
ask_confirm "Do you want to set battery charging limit (only for laptop)?" battery

if [ "$battery" == "Y" ]; then
    act "Setting up battery charge limit."
    while true; do
        number=$(gum input --prompt="-> " --width 80 --placeholder "Enter the battery charge limit (20 - 100):")
        if [[ "$number" =~ ^[0-9]+$ && "$number" -ge 20 && "$number" -le 100 ]]; then
            asusctl battery limit "$number" && ok "Battery limit set to ${number}%" || err "Failed to set battery limit"
            break
        else
            err "Invalid input. Please enter a number between 20 and 100."
        fi
    done
fi
