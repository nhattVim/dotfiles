#!/bin/bash
# Paru AUR Helper Installer

# Source library
. <(curl -fsSL https://raw.githubusercontent.com/nhattVim/dotfiles/refs/heads/master/scripts/lib.sh)
declare -F ok >/dev/null || { echo "Failed to load lib.sh" >&2; exit 1; }

ISAUR=$(command -v paru || command -v yay)

if [ -n "$ISAUR" ]; then
    ok "AUR helper already installed: $ISAUR"
else
    note "AUR helper NOT found, installing paru from AUR..."

    MAX_RETRIES=3
    attempt=1

    while [ $attempt -le $MAX_RETRIES ]; do
        temp_dir=$(mktemp -d)
        note "Attempt $attempt: Cloning paru..."
        if git clone https://aur.archlinux.org/paru.git "$temp_dir"; then
            if (cd "$temp_dir" && makepkg -si --noconfirm); then
                ok "Successfully installed paru!"
                rm -rf "$temp_dir"
                break
            else
                err "Failed to build/install paru (Attempt $attempt)"
            fi
        else
            err "Failed to clone paru (Attempt $attempt)"
        fi

        rm -rf "$temp_dir"
        ((attempt++))
    done

    if [ $attempt -gt $MAX_RETRIES ]; then
        err "Exceeded maximum retries. Exiting..."
        exit 1
    fi

    ISAUR=$(command -v paru || command -v yay)
fi

# Update system before proceeding
note "Performing a full system update to avoid issues..."

# Update system
$ISAUR -Syu --noconfirm || {
    err "Failed to update system"
    exit 1
}

# Configure paru.conf options to minimize interactive prompts
configure_paru() {
    local paru_dir="${XDG_CONFIG_HOME:-$HOME/.config}/paru"
    local paru_cfg="$paru_dir/paru.conf"
    local opt

    note "Generating package database for paru..."
    "$ISAUR" --gendb || err "Could not generate database"

    mkdir -p "$paru_dir"
    if [[ ! -f "$paru_cfg" ]]; then
        if [[ -f /etc/paru.conf ]]; then
            cp /etc/paru.conf "$paru_cfg"
        else
            printf '[options]\n' > "$paru_cfg"
        fi
    fi

    note "Configuring paru defaults in $paru_cfg..."
    for opt in Devel SkipReview SudoLoop RemoveMake CombinedUpgrade; do
        if grep -qE "^[[:space:]]*#?[[:space:]]*${opt}([[:space:]]*=.*)?[[:space:]]*$" "$paru_cfg"; then
            sed -i -E "s|^[[:space:]]*#?[[:space:]]*${opt}([[:space:]]*=.*)?[[:space:]]*$|${opt}|" "$paru_cfg"
        elif grep -q "^\[options\]" "$paru_cfg"; then
            sed -i "/^\[options\]/a ${opt}" "$paru_cfg"
        else
            printf '\n[options]\n%s\n' "$opt" >> "$paru_cfg"
        fi
    done
    ok "Saved paru configuration in $paru_cfg"
}

# Configure AUR helper
if [[ "$(basename "$ISAUR")" == "yay" ]]; then
    note "Generating package database for yay..."
    "$ISAUR" -Y --gendb || err "Could not generate database"

    note "Enabling devel package tracking..."
    "$ISAUR" -Y --devel --save || err "Could not enable devel tracking"
else
    configure_paru
fi

ok "AUR helper setup completed."
