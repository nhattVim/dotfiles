#!/bin/bash
# Setup firefox

# Source library
. <(curl -fsSL https://raw.githubusercontent.com/nhattVim/dotfiles/refs/heads/master/scripts/lib.sh)
declare -F ok >/dev/null || { echo "Failed to load lib.sh" >&2; exit 1; }

note "Customizing Firefox..."

if ! command -v firefox &>/dev/null; then
    install_deb_pkg "firefox" || exit 1
fi

get_profile_ini() {
    local paths=(
        "$HOME/snap/firefox/common/.mozilla/firefox/profiles.ini"
        "$HOME/.mozilla/firefox/profiles.ini"
        "$HOME/.config/mozilla/firefox/profiles.ini"
    )

    for p in "${paths[@]}"; do
        [[ -f "$p" || -d "$(dirname "$p")" ]] && {
            echo "$p"
            return
        }
    done

    echo "$HOME/.mozilla/firefox/profiles.ini"
}

PROFILE_INI="$(get_profile_ini)"

# Generate Firefox profile if not exists
if [ ! -f "$PROFILE_INI" ]; then
    note "Generating Firefox profile..."
    firefox --headless >/dev/null 2>&1 &

    # Get Firefox PID
    FIREFOX_PID=$!

    # Wait for profiles.ini to be created
    timeout=15
    while [ ! -f "$PROFILE_INI" ] && [ $timeout -gt 0 ]; do
        sleep 1
        ((timeout--))
    done

    # Kill Firefox if still running
    if kill -0 "$FIREFOX_PID" 2>/dev/null; then
        kill "$FIREFOX_PID" 2>/dev/null || true
        wait "$FIREFOX_PID" 2>/dev/null || true
    fi

    PROFILE_INI="$(get_profile_ini)"
    if [ ! -f "$PROFILE_INI" ]; then
        err "Failed to generate Firefox profile!"
        exit 1
    fi

    ok "Firefox profile generated!"
fi

# Get the profile path after ensuring it exists
PROFILE_DIR="$(dirname "$PROFILE_INI")"
PROFILE_PATH="$PROFILE_DIR/$(awk -F= '/^Default=/{print $2; exit}' "$PROFILE_INI")"

# Validate PROFILE_PATH
if [ ! -d "$PROFILE_PATH" ]; then
    err "Firefox profile path is invalid: $PROFILE_PATH"
    exit 1
fi

# Clone custom CSS and apply
temp_dir=$(mktemp -d)
note "Cloning firefox customcss"
if git clone https://github.com/nhattVim/firefox.git "$temp_dir"; then

    # Delete existing chrome folder
    if [ -d "$PROFILE_PATH/chrome" ]; then
        rm -rf "$PROFILE_PATH/chrome"
        ok "Removed existing chrome folder"
    fi

    # Delete existing user.js
    if [ -f "$PROFILE_PATH/user.js" ]; then
        rm "$PROFILE_PATH/user.js"
        ok "Removed existing user.js"
    fi

    # Copy custom CSS
    cp -r "$temp_dir/chrome" "$PROFILE_PATH/"
    cp "$temp_dir/user.js" "$PROFILE_PATH/"

    note "Custom CSS applied successfully!"
else
    err "Failed to clone firefox customcss"
fi

# Cleanup
rm -rf "$temp_dir"
