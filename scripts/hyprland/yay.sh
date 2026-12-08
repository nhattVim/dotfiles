#!/bin/bash
# Yay AUR Helper Installer

# Source library
. <(curl -fsSL https://raw.githubusercontent.com/nhattVim/dotfiles/refs/heads/master/scripts/lib.sh)
declare -F ok >/dev/null || { echo "Failed to load lib.sh" >&2; exit 1; }

ISAUR=$(command -v yay || command -v paru)

if [ -n "$ISAUR" ]; then
    ok "AUR helper already installed: $ISAUR"
else
    note "AUR helper NOT found, installing yay from AUR..."

    MAX_RETRIES=3
    attempt=1

    while [ $attempt -le $MAX_RETRIES ]; do
        temp_dir=$(mktemp -d)
        note "Attempt $attempt: Cloning yay..."
        if git clone https://aur.archlinux.org/yay.git "$temp_dir"; then
            if (cd "$temp_dir" && makepkg -si --noconfirm); then
                ok "Successfully installed yay!"
                rm -rf "$temp_dir"
                break
            else
                err "Failed to build/install yay (Attempt $attempt)"
            fi
        else
            err "Failed to clone yay (Attempt $attempt)"
        fi

        rm -rf "$temp_dir"
        ((attempt++))
    done

    if [ $attempt -gt $MAX_RETRIES ]; then
        err "Exceeded maximum retries. Exiting..."
        exit 1
    fi

    ISAUR=$(command -v yay || command -v paru)
fi

# Update system before proceeding
note "Performing a full system update to avoid issues..."

# Update system
$ISAUR -Syu --noconfirm || {
    err "Failed to update system"
    exit 1
}

# Configure yay options to minimize interactive prompts
configure_yay() {
    local yay_cfg="${XDG_CONFIG_HOME:-$HOME/.config}/yay/config.json"

    note "Generating package database for yay..."
    "$ISAUR" -Y --gendb || err "Could not generate database"

    note "Configuring yay defaults (devel tracking, no clean/diff menus, auto-remove makedeps, sudoloop)..."
    if "$ISAUR" -Y --devel --answerclean None --answerdiff None --removemake --sudoloop --save; then
        ok "Saved yay configuration"
    else
        err "Could not save yay configuration"
    fi

    if [[ -f "$yay_cfg" ]]; then
        sed -i 's/"doubleconfirm"[[:space:]]*:[[:space:]]*true/"doubleconfirm": false/' "$yay_cfg"
        ok "Disabled doubleconfirm in $yay_cfg"
    fi
}

# Configure AUR helper
if [[ "$(basename "$ISAUR")" == "yay" ]]; then
    configure_yay
else
    note "Generating package database for AUR helper..."
    "$ISAUR" --gendb || err "Could not generate database"
fi

ok "AUR helper setup completed."
