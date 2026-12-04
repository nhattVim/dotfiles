#!/bin/bash

# ============================================================
# Prevent running as root
# ============================================================
if [[ $EUID -eq 0 ]]; then
    echo "This script should not be executed as root! Exiting ..."
    exit 1
fi

# ============================================================
# Colors & Logging
# ============================================================
RED="$(tput setaf 1 2>/dev/null || printf '\033[31m')"
GREEN="$(tput setaf 2 2>/dev/null || printf '\033[32m')"
YELLOW="$(tput setaf 3 2>/dev/null || printf '\033[33m')"
CYAN="$(tput setaf 6 2>/dev/null || printf '\033[36m')"
PINK="$(tput setaf 5 2>/dev/null || printf '\033[35m')"
RESET="$(tput sgr0 2>/dev/null || printf '\033[0m')"

ok() { echo -e "\n${GREEN}[OK]${RESET} - $1\n"; }
err() { echo -e "\n${RED}[ERROR]${RESET} - $1\n"; }
act() { echo -e "\n${CYAN}[ACTION]${RESET} - $1\n"; }
note() { echo -e "\n${YELLOW}[NOTE]${RESET} - $1\n"; }

ask_confirm() { gum confirm "${CYAN}$1${RESET}" && printf -v "$2" "Y" || printf -v "$2" "N"; }
ask_choice() {
    if [[ $# -eq 4 ]]; then
        gum confirm "${CYAN}$1${RESET}" --affirmative "$2" --negative "$3" &&
            printf -v "$4" "%s" "$2" ||
            printf -v "$4" "%s" "$3"
    else
        gum choose "$@"
    fi
}

# ============================================================
# Globals
# ============================================================
LOG_FILE="$HOME/install.log"
ISAUR=""
PKGMN=""

detect_aur_helper() {
    if command -v paru &>/dev/null; then
        ISAUR="paru"
    elif command -v yay &>/dev/null; then
        ISAUR="yay"
    else
        ISAUR=""
    fi
}

detect_deb_pkgmn() {
    if command -v nala &>/dev/null; then
        PKGMN="nala"
    elif command -v apt &>/dev/null; then
        PKGMN="apt"
    else
        PKGMN=""
    fi
}

detect_aur_helper
detect_deb_pkgmn

# ============================================================
# Install functions
# ============================================================
install_arch_pkg() {
    [[ -z "$ISAUR" ]] && detect_aur_helper
    if [[ -z "$ISAUR" ]]; then
        err "No AUR helper (paru/yay) found."
        echo "[aur] $1 failed" >>"$LOG_FILE"
        return 1
    fi

    if $ISAUR -Q "$1" &>/dev/null; then
        ok "$1 is already installed. Skipping ..."
        return 0
    fi

    act "Installing $1 with $ISAUR ..."
    $ISAUR -S --noconfirm --needed "$1"

    if $ISAUR -Q "$1" &>/dev/null; then
        ok "$1 was installed"
        return 0
    else
        err "$1 failed to install."
        echo "[aur] $1 failed" >>"$LOG_FILE"
        return 1
    fi
}

install_deb_pkg() {
    [[ -z "$PKGMN" ]] && detect_deb_pkgmn
    if [[ -z "$PKGMN" ]]; then
        err "No Debian package manager (nala/apt) found."
        echo "[deb] $1 failed" >>"$LOG_FILE"
        return 1
    fi

    if dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q " installed"; then
        ok "$1 is already installed. Skipping ..."
        return 0
    fi

    act "Installing $1 with $PKGMN ..."
    sudo "$PKGMN" install -y "$1"

    if dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q " installed"; then
        ok "$1 was installed"
        return 0
    else
        err "$1 failed to install."
        echo "[deb] $1 failed" >>"$LOG_FILE"
        return 1
    fi
}

uninstall_arch_pkg() {
    if pacman -Qi "$1" &>/dev/null; then
        act "Uninstalling $1 ..."
        sudo pacman -Rns --noconfirm "$1"
    fi
}

# ============================================================
# Clean up backup folders in ~/.config
# ============================================================
cleanup_backups() {
    local CONFIG_DIR="$HOME/.config"
    local BACKUP_PREFIX="-backup"
    local had_nullglob=0
    local DIR BACKUP latest_backup
    local -a BACKUP_DIRS

    act "Performing clean up backup folders"

    if [[ -n "$BASH_VERSION" ]]; then
        shopt -q nullglob && had_nullglob=1
        shopt -s nullglob
    fi
    [[ -n "$ZSH_VERSION" ]] && setopt +o nomatch

    for DIR in "$CONFIG_DIR"/*; do
        [[ ! -d "$DIR" || "$DIR" == *"$BACKUP_PREFIX"* ]] && continue

        BACKUP_DIRS=()
        for BACKUP in "$DIR"$BACKUP_PREFIX*; do
            [[ -d "$BACKUP" ]] && BACKUP_DIRS+=("$BACKUP")
        done

        if [[ ${#BACKUP_DIRS[@]} -gt 0 ]]; then
            mapfile -t BACKUP_DIRS < <(printf "%s\n" "${BACKUP_DIRS[@]}" | sort -r)
            latest_backup="${BACKUP_DIRS[0]}"

            if gum confirm "${CYAN}Found backups for: ${DIR##*/}. Keep only the latest backup?${RESET}" \
                --affirmative "Yes" --negative "Delete all"; then
                for ((i = 1; i < ${#BACKUP_DIRS[@]}; i++)); do
                    rm -rf "${BACKUP_DIRS[i]}"
                done
                ok "Keeping: ${latest_backup##*/}"
            else
                for BACKUP in "${BACKUP_DIRS[@]}"; do
                    rm -rf "$BACKUP"
                done
                ok "All backups deleted for: ${DIR##*/}"
            fi
        fi
    done

    if [[ -n "$BASH_VERSION" && $had_nullglob -eq 0 ]]; then
        shopt -u nullglob
    fi
}

# ============================================================
# Retry failed installs
# ============================================================
retry_failed_installs() {
    act "Retrying failed installations from install.log ..."

    [[ ! -f "$LOG_FILE" ]] && return 0

    detect_aur_helper
    detect_deb_pkgmn

    # aur pkgs
    while read -r pkg; do
        [[ -z "$pkg" ]] && continue
        if install_arch_pkg "$pkg"; then
            grep -vxF "[aur] $pkg failed" "$LOG_FILE" >"${LOG_FILE}.tmp" || true
            mv "${LOG_FILE}.tmp" "$LOG_FILE"
        fi
    done < <(grep "^\[aur\]" "$LOG_FILE" | awk '{print $2}' | sort -u)

    # deb pkgs
    while read -r pkg; do
        [[ -z "$pkg" ]] && continue
        if install_deb_pkg "$pkg"; then
            grep -vxF "[deb] $pkg failed" "$LOG_FILE" >"${LOG_FILE}.tmp" || true
            mv "${LOG_FILE}.tmp" "$LOG_FILE"
        fi
    done < <(grep "^\[deb\]" "$LOG_FILE" | awk '{print $2}' | sort -u)

    # clean up log if empty
    [[ -s "$LOG_FILE" ]] || rm -f "$LOG_FILE"
}

# ============================================================
# Enable / disable services
# ============================================================
enable_service() {
    local svc_list=()
    local scope="system"
    local with_now=true

    # Parse flags
    while [[ $# -gt 0 ]]; do
        case "$1" in
        --now) with_now=true ;;
        --not-now) with_now=false ;;
        --user) scope="user" ;;
        --system) scope="system" ;;
        *) svc_list+=("$1") ;;
        esac
        shift
    done

    # Check if service list is empty
    if [[ ${#svc_list[@]} -eq 0 ]]; then
        err "No service specified"
        return 1
    fi

    # Choose systemctl command
    local cmd=("systemctl")
    [[ "$scope" == "system" && $EUID -ne 0 ]] && cmd=("sudo" "systemctl")
    [[ "$scope" == "user" ]] && cmd=("systemctl" "--user")

    # Loop through services
    for svc in "${svc_list[@]}"; do
        note "Checking $svc ($scope)..."

        # Check if service exists
        if ! "${cmd[@]}" list-unit-files "$svc" &>/dev/null; then
            err "$svc not found"
            continue
        fi

        # Check if service is already enabled
        if "${cmd[@]}" is-enabled "$svc" &>/dev/null; then
            if [[ "$with_now" == true ]] && "${cmd[@]}" is-active "$svc" &>/dev/null; then
                ok "$svc is already enabled and running"
                continue
            elif [[ "$with_now" == false ]]; then
                ok "$svc is already enabled"
                continue
            fi
        fi

        # Enable/start service
        if [[ "$with_now" == true ]]; then
            act "Enabling and starting $svc..."
            if "${cmd[@]}" enable --now "$svc"; then
                ok "$svc enabled and started"
            else
                err "Failed to enable/start $svc"
                return 1
            fi
        else
            act "Enabling $svc (will start on next boot)..."
            if "${cmd[@]}" enable "$svc"; then
                ok "$svc enabled (not started now)"
            else
                err "Failed to enable $svc"
                return 1
            fi
        fi
    done
}

disable_service() {
    local svc_list=()
    local scope="system"
    local with_now=true

    # Parse flags
    while [[ $# -gt 0 ]]; do
        case "$1" in
        --now) with_now=true ;;
        --not-now) with_now=false ;;
        --user) scope="user" ;;
        --system) scope="system" ;;
        *) svc_list+=("$1") ;;
        esac
        shift
    done

    # Check if any service provided
    if [[ ${#svc_list[@]} -eq 0 ]]; then
        err "No service specified"
        return 1
    fi

    # Choose systemctl command
    local cmd=("systemctl")
    [[ "$scope" == "system" && $EUID -ne 0 ]] && cmd=("sudo" "systemctl")
    [[ "$scope" == "user" ]] && cmd=("systemctl" "--user")

    # Loop through services
    for svc in "${svc_list[@]}"; do
        act "Checking $svc ($scope)..."

        # Check if service exists
        if ! "${cmd[@]}" list-unit-files "$svc" &>/dev/null; then
            note "$svc not found"
            continue
        fi

        # Check if service is already disabled
        if ! "${cmd[@]}" is-enabled "$svc" &>/dev/null; then
            ok "$svc is already disabled"
            continue
        fi

        # Disable / stop service
        if [[ "$with_now" == true ]]; then
            act "Disabling and stopping $svc..."
            if "${cmd[@]}" disable --now "$svc"; then
                ok "$svc disabled and stopped"
            else
                err "Failed to disable/stop $svc"
                return 1
            fi
        else
            act "Disabling $svc (will not stop now)..."
            if "${cmd[@]}" disable "$svc"; then
                ok "$svc disabled (not stopped)"
            else
                err "Failed to disable $svc"
                return 1
            fi
        fi
    done
}

# ============================================================
# Github ssh keys
# ============================================================
setup_github_ssh() {
    note "Enter your GitHub token: "
    read -rs TOKEN
    echo

    # Check if token is empty
    if [[ -z "$TOKEN" ]]; then
        err "GitHub token is empty. Exiting."
        return 1
    fi

    # Define variables
    local TEMP_DIR SSH_DIR REPO_URL
    TEMP_DIR=$(mktemp -d)
    REPO_URL="https://$TOKEN@github.com/nhattVim/sshKey"

    # Clone repository
    act "Cloning .env repository..."
    if git -c credential.helper= clone "$REPO_URL" "$TEMP_DIR" &>/dev/null; then
        ok "Repository cloned successfully"
    else
        rm -rf "$TEMP_DIR"
        err "Failed to clone repo. Check token or access rights."
        return 1
    fi

    # Prepare SSH directory
    SSH_DIR="$HOME/.ssh"
    mkdir -p "$SSH_DIR"
    chmod 700 "$SSH_DIR"

    # Copy SSH keys
    act "Copying SSH keys from repo..."
    if cp "$TEMP_DIR/linux/id_ed25519" "$SSH_DIR/id_ed25519" 2>/dev/null &&
        cp "$TEMP_DIR/linux/id_ed25519.pub" "$SSH_DIR/id_ed25519.pub" 2>/dev/null; then
        chmod 600 "$SSH_DIR/id_ed25519"
        chmod 644 "$SSH_DIR/id_ed25519.pub"
        ok "SSH keys copied"
    else
        rm -rf "$TEMP_DIR"
        err "Failed to copy SSH keys"
        return 1
    fi

    # Configure SSH
    cat >"$SSH_DIR/config" <<EOF
Host github.com
    StrictHostKeyChecking accept-new
EOF
    chmod 600 "$SSH_DIR/config"
    ok "SSH config applied"

    # Configure Git safely
    act "Configuring Git..."
    git config --global user.name "nhattvim"
    git config --global user.email "nhattruong13112000@gmail.com"
    git config --global core.autocrlf false
    ok "Git configuration applied"

    # Cleanup temporary folder
    rm -rf "$TEMP_DIR"
    ok "GitHub setup completed"
}

# ============================================================
# External installers
# ============================================================
run_remote_script() {
    local url="$1"
    shift
    local tmp_script status
    tmp_script=$(mktemp) || return 1

    if ! curl -fsSL "$url" -o "$tmp_script"; then
        rm -f "$tmp_script"
        err "Failed to download script: $url"
        return 1
    fi

    bash "$tmp_script" "$@"
    status=$?
    rm -f "$tmp_script"
    return $status
}

run_hypr_script() { run_remote_script "https://raw.githubusercontent.com/nhattVim/dotfiles/master/scripts/hyprland/$1"; }
run_gnome_script() { run_remote_script "https://raw.githubusercontent.com/nhattVim/dotfiles/master/scripts/gnome/$1"; }
run_wsl_script() { run_remote_script "https://raw.githubusercontent.com/nhattVim/dotfiles/master/scripts/wsl/$1"; }

# ============================================================
# Network optimization
# ============================================================
optimize_network() {
    local nm_conf_dir="/etc/NetworkManager/conf.d"
    local resolved_stub="/run/systemd/resolve/stub-resolv.conf"
    local wifi_iface

    note "Optimizing network settings..."

    if ! command -v NetworkManager &>/dev/null; then
        err "NetworkManager is not installed. Skipping network optimization."
        return 1
    fi

    enable_service --now NetworkManager.service || return 1

    sudo mkdir -p "$nm_conf_dir"

    act "Disabling Wi-Fi power saving..."
    if printf "[connection]\nwifi.powersave = 2\n" | sudo tee "$nm_conf_dir/wifi-powersave-off.conf" >/dev/null; then
        ok "Wi-Fi power save disabled ($nm_conf_dir/wifi-powersave-off.conf)"
    else
        err "Failed to write $nm_conf_dir/wifi-powersave-off.conf"
        return 1
    fi

    act "Enabling systemd-resolved DNS cache..."
    if enable_service --now systemd-resolved.service && [[ -e "$resolved_stub" ]]; then
        if sudo ln -sf "$resolved_stub" /etc/resolv.conf; then
            ok "Linked /etc/resolv.conf to $resolved_stub"
        else
            err "Failed to symlink /etc/resolv.conf"
            return 1
        fi
    else
        err "systemd-resolved is unavailable or did not generate $resolved_stub"
        return 1
    fi

    # act "Configuring NetworkManager global DNS (1.1.1.1, 8.8.8.8)..."
    # if printf "[global-dns-domain-*]\nservers=1.1.1.1,8.8.8.8\n" | sudo tee "$nm_conf_dir/dns-servers.conf" >/dev/null; then
    #     ok "Configured global DNS servers ($nm_conf_dir/dns-servers.conf)"
    # else
    #     err "Failed to write $nm_conf_dir/dns-servers.conf"
    #     return 1
    # fi

    act "Restarting NetworkManager..."
    if sudo systemctl restart NetworkManager.service; then
        if command -v nm-online &>/dev/null; then
            nm-online -q --timeout=15 || true
        fi
        ok "Network optimization applied"
    else
        err "Failed to restart NetworkManager"
        return 1
    fi

    if command -v iw &>/dev/null; then
        wifi_iface=$(iw dev 2>/dev/null | awk '$1=="Interface"{print $2; exit}')
        if [[ -n "$wifi_iface" ]]; then
            note "Wi-Fi ($wifi_iface): $(iw dev "$wifi_iface" get power_save 2>/dev/null || echo "status unavailable")"
        fi
    fi

    if command -v resolvectl &>/dev/null; then
        note "Active DNS ($(resolvectl dns 2>/dev/null | head -n 1 || echo "unavailable"))"
    fi
}
