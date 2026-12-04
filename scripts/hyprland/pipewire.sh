#!/bin/bash
# Pipewire and Pipewire Audio Stuff #

# source library
. <(curl -fsSL https://raw.githubusercontent.com/nhattVim/dotfiles/refs/heads/master/scripts/lib.sh)
declare -F ok >/dev/null || { echo "Failed to load lib.sh" >&2; exit 1; }

# start
install=(
    pipewire
    wireplumber
    pipewire-audio
    pipewire-alsa
    pipewire-pulse
)

uninstall=(
    pulseaudio
    pulseaudio-alsa
    pulseaudio-bluetooth
)

# Removal of pulseaudio
note "Removing pulseaudio stuff... if exist"
for PKG in "${uninstall[@]}"; do
    uninstall_arch_pkg "$PKG"
done

# Disabling pulseaudio to avoid conflicts
if [[ -n "$DBUS_SESSION_BUS_ADDRESS" ]]; then
    note "Disabling pulseaudio if exists"
    disable_service --user pulseaudio.socket
    disable_service --user pulseaudio.service
fi

# Pipewire
note "Installing pipewire packages..."
for PIPEWIRE in "${install[@]}"; do
    install_arch_pkg "$PIPEWIRE"
done

# Enable and start Pipewire services
# note "Enabling and starting Pipewire services..."
# enable_service --user pipewire.socket pipewire-pulse.socket wireplumber.service
# enable_service --user pipewire.socket pipewire.service
# note "Pipewire services have been activated"
