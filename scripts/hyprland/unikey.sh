#!/bin/bash
# Script to install and setup Fcitx5 with Lotus (Vietnamese non-preedit IME)

# source library
. <(curl -fsSL https://raw.githubusercontent.com/nhattVim/dotfiles/refs/heads/master/scripts/lib.sh)
declare -F ok >/dev/null || { echo "Failed to load lib.sh" >&2; exit 1; }

pkgs=(
    fcitx5
    fcitx5-gtk
    fcitx5-qt
    fcitx5-lotus
    fcitx5-configtool
)

# Install packages
note "Installing Fcitx5 and Lotus..."
for PKG in "${pkgs[@]}"; do
    install_arch_pkg "$PKG"
done

# Enable uinput kernel module & Lotus server for non-preedit typing
act "Enabling Lotus uinput server for $(whoami)..."
sudo modprobe uinput 2>/dev/null || true
if command -v udevadm &>/dev/null; then
    sudo udevadm control --reload-rules 2>/dev/null || true
    sudo udevadm trigger --subsystem-match=misc --sysname-match=uinput 2>/dev/null || true
fi
if systemctl list-unit-files "fcitx5-lotus-server@.service" &>/dev/null; then
    sudo systemctl enable --now "fcitx5-lotus-server@$(whoami).service" ||
        note "Could not enable fcitx5-lotus-server@$(whoami).service automatically."
fi

# Fcitx5 config directory
CONFIG_DIR="$HOME/.config/fcitx5"
LOTUS_CONF="$CONFIG_DIR/conf/lotus.conf"

# Setup Lotus
note "Setup Lotus (Vietnamese keyboard, non-preedit mode)..."
mkdir -p "$CONFIG_DIR/conf"

cat <<EOF | tee "$CONFIG_DIR/profile" >/dev/null
[Groups/0]
# Group Name
Name=Default
# Layout
Default Layout=us
# Default Input Method
DefaultIM=lotus

[Groups/0/Items/0]
# Name
Name=keyboard-us
# Layout
Layout=

[Groups/0/Items/1]
# Name
Name=lotus
# Layout
Layout=

[GroupOrder]
0=Default
EOF

if [[ ! -f "$LOTUS_CONF" ]]; then
    cat <<EOF >"$LOTUS_CONF"
Mode=Uinput (Smooth)
InputMethod=Telex
OutputCharset=Unicode
EOF
elif grep -q '^Mode=' "$LOTUS_CONF"; then
    sed -i 's/^Mode=.*/Mode=Uinput (Smooth)/' "$LOTUS_CONF"
else
    printf '\nMode=Uinput (Smooth)\n' >>"$LOTUS_CONF"
fi

# Update Hotkey/TriggerKeys in Fcitx5 config
act "Updating Fcitx5 Hotkey/TriggerKeys to Control + Left Shift"
touch "$CONFIG_DIR/config"
if grep -q '^\[Hotkey/TriggerKeys\]' "$CONFIG_DIR/config"; then
    note "[Hotkey/TriggerKeys] already present in $CONFIG_DIR/config"
else
    {
        echo "[Hotkey/TriggerKeys]"
        echo "0=Control+Shift+Shift_L"
    } | tee -a "$CONFIG_DIR/config" >/dev/null
fi

# Start/restart Fcitx5 only when a display session is active
if [[ -n "$WAYLAND_DISPLAY" || -n "$DISPLAY" ]]; then
    if pgrep -x "fcitx5" >/dev/null; then
        note "Fcitx5 is running. Stopping it first..."
        pkill fcitx5
        while pgrep -x "fcitx5" >/dev/null; do sleep 0.5; done
    fi

    note "Starting Fcitx5..."
    fcitx5 -d >/dev/null 2>&1 &
    disown

    sleep 2
    if ! pgrep -x "fcitx5" >/dev/null; then
        err "Failed to start Fcitx5! Try running 'fcitx5 -d' manually."
        exit 1
    fi

    ok "Fcitx5 with Lotus is now running!"
else
    note "No display session active; Fcitx5 will start automatically with Hyprland."
fi
