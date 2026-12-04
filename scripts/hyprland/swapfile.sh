#!/bin/bash
# set swapfile

# source library
. <(curl -fsSL https://raw.githubusercontent.com/nhattVim/dotfiles/refs/heads/master/scripts/lib.sh)
declare -F ok >/dev/null || { echo "Failed to load lib.sh" >&2; exit 1; }

# Detect existing swap
if [[ -n $(swapon --noheadings --show=NAME) ]]; then
    exit 0
fi

# start script
if ! gum confirm "${YELLOW} Do you want to set up swapfile? ${RESET}"; then
    note "Skipping swapfile setup."
    exit 0
fi

note "Setting up swapfile."

total_ram=$(awk '/MemTotal/ {print $2}' /proc/meminfo)
recommended_size=$((((total_ram / 1024 / 1024) + 1) / 2))

if [[ -f "/swapfile" ]]; then
    if gum confirm "${PINK} Swap file already exists. Do you want to delete old swapfile? ${RESET}"; then
        sudo swapoff /swapfile
        sudo rm -f /swapfile
        ok "Old swapfile deleted."

        if grep -q "/swapfile" /etc/fstab; then
            sudo sed -i '/swapfile/d' /etc/fstab
            ok "Old swapfile deleted and removed from /etc/fstab."
        fi
    else
        note "Keeping existing swapfile."
        exit 0
    fi
fi

root_fstype=$(stat -f -c %T / 2>/dev/null)

while true; do
    number=$(gum input --prompt="-> " --value "$recommended_size" --placeholder "Enter the size of swapfile (GB), recommended ${recommended_size}GB:")
    if [[ "$number" =~ ^[1-9][0-9]*$ && "$number" -le 100 ]]; then

        if [[ "$root_fstype" == "btrfs" ]]; then
            act "Creating Btrfs swapfile of ${number}GB..."
            if sudo btrfs filesystem mkswapfile --size "${number}g" --uuid clear /swapfile &&
                sudo swapon /swapfile; then
                ok "Created, formatted, and activated Btrfs swapfile successfully."
            else
                err "Failed to create or activate Btrfs swapfile."
                exit 1
            fi
        else
            act "Creating swapfile of ${number}GB..."
            if sudo dd if=/dev/zero of=/swapfile bs=1G count="$number" status=progress >/dev/null &&
                sudo chmod 600 /swapfile >/dev/null; then
                ok "Created and permissioned swapfile successfully."
            else
                err "Failed to create swapfile or set permissions."
                exit 1
            fi

            act "Formatting and activating swapfile..."
            if sudo mkswap -U clear /swapfile >/dev/null && sudo swapon /swapfile >/dev/null; then
                ok "Formatted and activated swapfile successfully."
            else
                err "Failed to format and activate swapfile."
                exit 1
            fi
        fi

        if [[ ! -f "/etc/fstab" ]]; then
            printf "\n%.0s" {1..2}
            err "/etc/fstab not found."
            exit 1
        fi

        act "Configuring /etc/fstab..."
        if grep -qE '^[[:space:]]*/swapfile[[:space:]]+none[[:space:]]+swap[[:space:]]' /etc/fstab; then
            ok "/swapfile already exists in /etc/fstab"
        elif echo "/swapfile none swap defaults 0 0" | sudo tee -a /etc/fstab >/dev/null; then
            ok "Done"
        else
            err "Failed to configure /etc/fstab."
            exit 1
        fi

        break
    else
        err "Invalid input. Please enter a valid number between 1 and 100."
    fi
done
