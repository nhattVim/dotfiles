#!/bin/bash

# source library
. <(curl -fsSL https://raw.githubusercontent.com/nhattVim/dotfiles/refs/heads/master/scripts/lib.sh) && clear
declare -F ok >/dev/null || { echo "Failed to load lib.sh" >&2; exit 1; }

DOTFILES_DIR=$(mktemp -d)
trap 'rm -rf "$DOTFILES_DIR"' EXIT
HYPR_FOLDER="$HOME/.config/hypr/configs"
ENV_FILE="$HYPR_FOLDER/envs.lua"
MONITOR_FILE="$HYPR_FOLDER/monitors.lua"
SETTINGS_FILE="$HYPR_FOLDER/settings.lua"
STARTUP_FILE="$HYPR_FOLDER/startup.lua"
KEYBINDS_DIR="$HYPR_FOLDER/keybinds.lua"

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

# Clone dotfiles
note "Cloning dotfiles..."
if git clone -b hyprland https://github.com/nhattVim/dotfiles.git --depth 1 "$DOTFILES_DIR"; then
    ok "Cloned dotfiles successfully"
else
    err "Failed to clone dotfiles" && exit 1
fi

note "Copying config files"

for DIR in "$DOTFILES_DIR"/config/*; do
    BASENAME=$(basename "$DIR")
    DIRPATH="$HOME/.config/$BASENAME"

    if [ -d "$DIRPATH" ]; then
        note "Config for $BASENAME found, attempting to back up."
        BACKUP_DIR="$DIRPATH-backup-$(date +%m%d_%H%M)"
        mv "$DIRPATH" "$BACKUP_DIR"
        note "Backup $DIRPATH to $BACKUP_DIR"
    fi
done

# Copying config files
mkdir -p $HOME/.config
cp -r "$DOTFILES_DIR/config/." "$HOME/.config/" && { ok "Copy config files completed"; } || {
    err "Failed to copy config files"
}

# Copying wallpapers
mkdir -p "$HOME/Pictures/Wallpapers"
cp -r "$DOTFILES_DIR/Wallpapers/." "$HOME/Pictures/Wallpapers/" && { ok "Copy wallpapers completed"; } || {
    err "Failed to copy wallpapers"
}

# Copying assets files
cp "$DOTFILES_DIR/assets/.ideavimrc" "$HOME" &&
    cp "$DOTFILES_DIR/assets/.zshrc" "$HOME" &&
    { ok "Copy assets files completed"; } || {
    err "Failed to copy assets files"
}

# Copy GTK themes file
note "Copying gtk themes file"
for dir in .icons .fonts .themes; do
    mkdir -p "$HOME/$dir"
    if cp -r "$DOTFILES_DIR/assets/$dir/." "$HOME/$dir/"; then
        ok "Copied $dir successfully"
        [[ "$dir" == ".fonts" ]] && fc-cache -fv
    else
        err "Failed to copy $dir"
    fi
done

# performing clean up backup folders
cleanup_backups

# Set some files as executable
chmod +x "$HOME/.config/hypr/scripts/"*

# Add apps to startup
declare -A startup_apps=(
    # ["asusctl"]="rog-control-center"
    ["fcitx5"]="fcitx5 -d"
)

# Check if each app is installed and enable it in Startup
for app in "${!startup_apps[@]}"; do
    CMD="${startup_apps[$app]}"

    if command -v "$app" >/dev/null 2>&1; then
        sed -i "s|^[[:space:]]*--[[:space:]]*exec(\"$CMD\")|    exec(\"$CMD\")|" "$STARTUP_FILE"
        note "Enabled startup app: $CMD"
    fi
done

# Setup Fcitx5
if command -v fcitx5 >/dev/null 2>&1; then
    act "Setting up Fcitx5..."
    for flags_file in "$HOME/.config/electron-flags.conf" "$HOME/.config/code-flags.conf"; do
        touch "$flags_file"
        grep -Fxq -- "--ozone-platform-hint=x11" "$flags_file" ||
            echo "--ozone-platform-hint=x11" >>"$flags_file"
    done
fi

# uncommenting if nvidia is detected
if lspci -k | grep -A 2 -E "(VGA|3D)" | grep -iq nvidia; then
    note "Nvidia GPU detected. Setting up proper env's and configs"
    sed -i 's/^[[:space:]]*--[[:space:]]*\(env(\"LIBVA_DRIVER_NAME\", \"nvidia\")\)/\1/' "$ENV_FILE"
    sed -i 's/^[[:space:]]*--[[:space:]]*\(env(\"__GLX_VENDOR_LIBRARY_NAME\", \"nvidia\")\)/\1/' "$ENV_FILE"
fi

# if running in a VM is detected
if hostnamectl | grep -q 'Chassis: vm'; then
    note "VM detected: installing foot and changing default terminal from kitty to foot"
    install_arch_pkg "foot"
    sed -i 's/kitty/foot/g' "$KEYBINDS_DIR"
fi

# Function to detect keyboard layout using localectl or setxkbmap
detect_layout() {
    if command -v localectl >/dev/null 2>&1; then
        layout=$(localectl status --no-pager | awk '/X11 Layout/ {print $3}')
        if [ -n "$layout" ]; then
            echo "$layout"
        fi
    elif command -v setxkbmap >/dev/null 2>&1; then
        layout=$(setxkbmap -query | awk '/layout/ {print $2}')
        if [ -n "$layout" ]; then
            echo "$layout"
        fi
    fi
}

update_kb_layout() {
    local target_layout="$1"
    local tmp_file
    tmp_file=$(mktemp)
    awk -v layout="$target_layout" '/kb_layout/ {$0 = "        kb_layout = \"" layout "\","} 1' "$SETTINGS_FILE" >"$tmp_file"
    mv "$tmp_file" "$SETTINGS_FILE"
    note "kb_layout $target_layout configured in settings."
}

# Detect the current keyboard layout
layout=$(detect_layout)

if [[ -z "$layout" || "$layout" == "(unset)" ]]; then
    gum style \
        --border-foreground 212 --border rounded \
        --align left --width 80 --margin "1 2" --padding "2 4" \
        "${RED}IMPORTANT WARNING${RESET}" \
        "   - The Default Keyboard Layout could not be detected" \
        "   - You need to set it Manually" \
        "${YELLOW}WARNING${RESET}" \
        "   - Setting a wrong Keyboard Layout will cause Hyprland to crash" \
        "   - If you are not sure, just type us" \
        "${YELLOW}NOTE:${RESET}" \
        "   - You can also set more than 2 keyboard layouts" \
        "   - For example us, vn, kr, gb"

    act "Please enter a keyboard layout"
    while true; do
        new_layout=$(gum input --prompt="-> " --placeholder "Keyboard layout")
        if [ -n "$new_layout" ]; then
            layout="$new_layout"
            break
        fi
    done
fi

note "Detecting keyboard layout to update settings.lua"

# Prompt the user to confirm whether the detected layout is correct
if gum confirm "${CYAN}Detected current keyboard layout is: ${YELLOW}'$layout'${RESET}${CYAN}. Is this correct?"; then
    update_kb_layout "$layout"
else
    gum style \
        --border-foreground 212 --border rounded \
        --align left --width 80 --margin "1 2" --padding "2 4" \
        "${RED}IMPORTANT WARNING${RESET}" \
        "   - The Default Keyboard Layout could not be detected" \
        "   - You need to set it Manually" \
        "${YELLOW}WARNING${RESET}" \
        "   - Setting a wrong Keyboard Layout will cause Hyprland to crash" \
        "   - If you are not sure, just type us" \
        "${YELLOW}NOTE:${RESET}" \
        "   - You can also set more than 2 keyboard layouts" \
        "   - For example us, vn, kr, gb"

    act "Please enter a keyboard layout"
    while true; do
        new_layout=$(gum input --prompt="-> " --placeholder "Keyboard layout")
        if [ -n "$new_layout" ]; then
            break
        fi
    done

    update_kb_layout "$new_layout"
fi

# additional wallpapers
note "By default only a few wallpapers are copied..." && cd "$HOME"
while true; do
    if gum confirm "${CYAN} Would you like to download additional wallpapers?"; then
        note "Downloading additional wallpapers..."
        WALLPAPERS_DIR=$(mktemp -d)
        if git clone https://github.com/nhattVim/wallpapers --depth 1 "$WALLPAPERS_DIR"; then
            note "Wallpapers downloaded successfully."

            if cp -R "$WALLPAPERS_DIR/wallpapers/"* "$HOME/Pictures/Wallpapers/"; then
                note "Wallpapers copied successfully."
                rm -rf "$WALLPAPERS_DIR"
                break
            else
                rm -rf "$WALLPAPERS_DIR"
                err "Copying wallpapers failed."
            fi
        else
            rm -rf "$WALLPAPERS_DIR"
            err "Downloading additional wallpapers failed"
        fi
    else
        note "You chose not to download additional wallpapers."
        break
    fi
done

# Change shell to zsh
note "Changing default shell to zsh..."

if chsh -s "$(command -v zsh)"; then
    note "Shell changed successfully to zsh."
else
    err "Failed to change shell"
fi
