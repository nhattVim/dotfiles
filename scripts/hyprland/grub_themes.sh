#!/bin/bash
# Custom grub theme

# source library
. <(curl -fsSL https://raw.githubusercontent.com/nhattVim/dotfiles/refs/heads/master/scripts/lib.sh)
declare -F ok >/dev/null || { echo "Failed to load lib.sh" >&2; exit 1; }

# Variables
theme="Rappa"
grub="/etc/default/grub"
grub_dir="/boot/grub/themes"
grub_theme="$grub_dir/$theme/theme.txt"
temp_dir=$(mktemp -d)
trap 'rm -rf "$temp_dir"' EXIT

# Update an existing GRUB option (active or commented) or append it if missing
set_grub_option() {
    local key="$1"
    local value="$2"

    if grep -q "^[[:space:]]*#*[[:space:]]*${key}=" "$grub"; then
        sudo sed -i "s|^[[:space:]]*#*[[:space:]]*${key}=.*|${key}=${value}|" "$grub"
        ok "Updated $key in $grub"
    else
        if [[ -s "$grub" && -n "$(tail -c1 "$grub")" ]]; then
            echo "" | sudo tee -a "$grub" >/dev/null
        fi
        echo "${key}=${value}" | sudo tee -a "$grub" >/dev/null
        ok "Added $key to $grub"
    fi
}

# start script
note "Setting up grub theme."

# Check file
if [[ ! -f "$grub" ]]; then
    err "$grub does not exist. Skipping"
    exit 1
fi

# Install os-prober
for PKG in os-prober fuse3; do
    install_arch_pkg "$PKG"
done

# Check folder
if [[ ! -d "$grub_dir" ]]; then
    sudo mkdir -p "$grub_dir"
fi

# Ask user
if gum confirm "${CYAN}Do you want to install grub custom theme?${RESET}"; then

    if git clone https://github.com/voidlhf/StarRailGrubThemes.git --depth 1 "$temp_dir"; then
        ok "Cloned grub themes successfully"
    else
        err "Failed to clone grub themes directory"
        exit 1
    fi

    # Update GRUB options
    set_grub_option "GRUB_TIMEOUT" '"-1"'
    set_grub_option "GRUB_TIMEOUT_STYLE" '"menu"'
    set_grub_option "GRUB_THEME" "\"$grub_theme\""
    set_grub_option "GRUB_DISABLE_OS_PROBER" "false"
    set_grub_option "GRUB_DISABLE_BOOTNEXT" "true"

    # Extract and copy theme
    sudo rm -rf "$grub_dir/$theme"
    sudo cp -r "$temp_dir/assets/themes/$theme" "$grub_dir/"

    # Detect OS
    sudo os-prober

    # Regenerate grub config
    sudo grub-mkconfig -o /boot/grub/grub.cfg
else
    note "You chose not install grub theme. Skipping..."
fi
