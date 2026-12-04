#!/bin/bash
# required

. <(curl -fsSL https://raw.githubusercontent.com/nhattVim/dotfiles/refs/heads/master/scripts/lib.sh) && clear
declare -F ok >/dev/null || { echo "Failed to load lib.sh" >&2; exit 1; }

# start script
echo "$CYAN"
echo "  ____   __ __   ____  ______      ______  ____   __ __   ___   ____    ____"
echo " |    \ |  |  | /    ||      |    |      ||    \ |  |  | /   \ |    \  /    |      "
echo " |  _  ||  |  ||  o  ||      |    |      ||  D  )|  |  ||     ||  _  ||   __|      "
echo " |  |  ||  _  ||     ||_|  |_|    |_|  |_||    / |  |  ||  O  ||  |  ||  |  |      "
echo " |  |  ||  |  ||  _  |  |  |        |  |  |    \ |  :  ||     ||  |  ||  |_ |      "
echo " |  |  ||  |  ||  |  |  |  |        |  |  |  .  \|     ||     ||  |  ||     |      "
echo " |__|__||__|__||__|__|  |__|        |__|  |__|\_| \__,_| \___/ |__|__||___,_|      "
echo "                                                                                   "
echo " ---------------------- Script developed by nhattVim -----------------------       "
echo "  ----------------- Github: https://github.com/nhattVim ------------------         "
echo "$RESET"

GUM_VERSION="2.0.2"
GUM_LINKDOWNLOADS="https://github.com/charmbracelet/gum/releases/download/v${GUM_VERSION}/gum_${GUM_VERSION}_amd64.deb"

# update system
note "Updating system..."
if sudo apt update && sudo apt upgrade -y; then
    ok "System updated successfully."
else
    err "Failed to update the system."
fi

# install nala
note "Checking nala..."
if ! command -v nala &>/dev/null; then
    note "Installing nala..."
    if sudo apt install nala -y && sudo nala update && sudo nala upgrade -y; then
        ok "Nala installed successfully."
        note "Fetching package lists..."
        sudo nala fetch
    else
        err "Failed to install nala."
    fi
else
    ok "Nala is already installed."
fi

# reload package manager
detect_deb_pkgmn

# package list
pkgs=(
    curl
    wget
    git
    unzip
    zip
)

# install some required packages
note "Installing required packages..."
for PKG in "${pkgs[@]}"; do
    install_deb_pkg "$PKG"
done

# install gum (requirement)
note "Download gum"
if dpkg-query -W -f='${Status}' "gum" 2>/dev/null | grep -q " installed"; then
    ok "gum is already installed. Skipping ..."
else
    if wget -O /tmp/gum.deb "$GUM_LINKDOWNLOADS"; then
        ok "gum.deb downloaded successfully."
        note "Installing gum..."
        if sudo "$PKGMN" install -y /tmp/gum.deb; then
            ok "Installing gum successfully."
            rm -f /tmp/gum.deb
        else
            err "Failed to install gum."
            rm -f /tmp/gum.deb
            exit 1
        fi
    else
        err "Failed to download gum."
        exit 1
    fi
fi

clear
