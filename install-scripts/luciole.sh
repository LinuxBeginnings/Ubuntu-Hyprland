#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# 💫 https://github.com/LinuxBeginnings 💫 #
# Noctalia Luciole file manager install
# Docs: https://docs.noctalia.dev/luciole/installation/

NOCTALIA_KEYRING_DEB_URL="https://pkg.noctalia.dev/deb/nickh-archive-keyring.deb"
NOCTALIA_KEYRING_FILE="/usr/share/keyrings/nickh-archive-keyring.gpg"

## WARNING: DO NOT EDIT BEYOND THIS LINE IF YOU DON'T KNOW WHAT YOU ARE DOING! ##

# Source the global functions script
if ! source "$(dirname "$(readlink -f "$0")")/Global_functions.sh"; then
    echo "Failed to source Global_functions.sh"
    exit 1
fi

# Surface failures from `cmd | tee` instead of tee's exit status
set -o pipefail

# Repo root as cwd + absolute, collision-free log path
init_script "luciole"

# Pick the Noctalia channel that matches the Ubuntu release.
# The repository publishes resolute (26.04) and stonking (26.10) sources.
noctalia_repo_channel() {
    local codename="$1"
    case "$codename" in
    resolute | stonking)
        printf '%s' "$codename"
        return 0
        ;;
    esac

    local version_id=""
    if [ -r /etc/os-release ]; then
        version_id="$( . /etc/os-release 2>/dev/null && printf '%s' "${VERSION_ID:-}" )"
    fi
    case "$version_id" in
    26.10) printf '%s' "stonking" ;;
    *) printf '%s' "resolute" ;;
    esac
}

ensure_noctalia_luciole_repo() {
    local channel sources_url sources_file other_file f
    local codename=""
    codename="$(ubuntu_codename)"
    channel="$(noctalia_repo_channel "$codename")"
    sources_url="https://pkg.noctalia.dev/deb/noctalia-${channel}.sources"
    sources_file="$APT_SOURCES_DIR/noctalia-${channel}.sources"

    case "$codename" in
    resolute | stonking) ;;
    "")
        echo "${WARN} Could not detect the Ubuntu codename. Using the Noctalia ${channel} repository." | tee -a "$LOG"
        ;;
    *)
        echo "${WARN} Ubuntu ${codename} is not a documented Noctalia channel. Trying the ${channel} repository." | tee -a "$LOG"
        ;;
    esac

    local repo_ready=0
    if [ -f "$NOCTALIA_KEYRING_FILE" ] && sudo test -f "$sources_file"; then
        repo_ready=1
    fi

    if [ "$repo_ready" -eq 1 ]; then
        echo "${INFO} Noctalia Luciole APT repository is already configured (${sources_file})." | tee -a "$LOG"
    else
        if [ "${DRY_RUN:-0}" = "1" ]; then
            echo "[DRY-RUN] sudo dpkg -i nickh-archive-keyring.deb (${NOCTALIA_KEYRING_DEB_URL})" | tee -a "$LOG"
            echo "[DRY-RUN] sudo curl -o ${sources_file} ${sources_url}" | tee -a "$LOG"
            echo "[DRY-RUN] set Architectures: amd64 arm64 in ${sources_file}" | tee -a "$LOG"
        else
            echo "${INFO} Configuring ${YELLOW}Noctalia Luciole${RESET} APT repository (${channel})..." | tee -a "$LOG"
            local tmp_dir="" keyring_deb=""
            tmp_dir="$(mktemp -d)" || return 1
            keyring_deb="$tmp_dir/nickh-archive-keyring.deb"

            if [ ! -f "$NOCTALIA_KEYRING_FILE" ]; then
                if ! curl -fsSL --retry 3 --retry-delay 1 "$NOCTALIA_KEYRING_DEB_URL" -o "$keyring_deb" 2>&1 | tee -a "$LOG"; then
                    echo "${ERROR} Failed to download the Noctalia keyring from $NOCTALIA_KEYRING_DEB_URL" | tee -a "$LOG"
                    rm -rf "$tmp_dir"
                    return 1
                fi
                if ! sudo dpkg -i "$keyring_deb" 2>&1 | tee -a "$LOG"; then
                    echo "${ERROR} Failed to install the Noctalia keyring package." | tee -a "$LOG"
                    rm -rf "$tmp_dir"
                    return 1
                fi
            fi

            if ! sudo curl -fsSL --retry 3 --retry-delay 1 "$sources_url" -o "$sources_file" 2>&1 | tee -a "$LOG"; then
                echo "${ERROR} Failed to download the Noctalia sources file from $sources_url" | tee -a "$LOG"
                rm -rf "$tmp_dir"
                return 1
            fi
            # The published file lists amd64 only; the repository also ships arm64 packages.
            sudo sed -i -E 's/^Architectures:.*/Architectures: amd64 arm64/' "$sources_file" || true
            rm -rf "$tmp_dir"
        fi
    fi

    # Remove other Noctalia channel files so only one suite is enabled.
    for f in "$APT_SOURCES_DIR"/noctalia-*.sources; do
        [ -e "$f" ] || continue
        [ "$f" = "$sources_file" ] && continue
        other_file="$f"
        if [ "${DRY_RUN:-0}" = "1" ]; then
            echo "[DRY-RUN] sudo rm -f ${other_file} (conflicting Noctalia channel)" | tee -a "$LOG"
        else
            echo "${NOTE} Removing conflicting Noctalia repository file ${other_file}." | tee -a "$LOG"
            sudo rm -f "$other_file" || true
        fi
    done

    if [ "${DRY_RUN:-0}" = "1" ]; then
        echo "[DRY-RUN] sudo apt-get update" | tee -a "$LOG"
        return 0
    fi

    if [ "$repo_ready" -eq 0 ]; then
        sudo apt-get update 2>&1 | tee -a "$LOG" || true
        echo "${OK} Noctalia Luciole APT repository configured (${sources_file})." | tee -a "$LOG"
    fi

    if ! has_apt_candidate luciole; then
        echo "${WARN} luciole is not available from the Noctalia ${channel} repository after apt update." | tee -a "$LOG"
        apt_candidate_report luciole 2>&1 | tee -a "$LOG"
        return 1
    fi
    return 0
}

install_luciole() {
    if dpkg-query -W -f='${Status}' luciole 2>/dev/null | grep -q "ok installed"; then
        echo "${OK} ${YELLOW}Luciole${RESET} is already installed." | tee -a "$LOG"
        return 0
    fi

    if [ "${DRY_RUN:-0}" = "1" ]; then
        echo "[DRY-RUN] sudo apt-get install -y luciole" | tee -a "$LOG"
        return 0
    fi

    if ! install_package luciole "$LOG"; then
        echo "${ERROR} Failed to install ${YELLOW}luciole${RESET}. See ${SKY_BLUE}$LOG${RESET}" | tee -a "$LOG"
        return 1
    fi

    if command -v luciole >/dev/null 2>&1; then
        local installed_ver=""
        installed_ver="$(luciole --version 2>/dev/null | head -n 1 || echo "installed")"
        echo "${OK} ${YELLOW}Luciole${RESET} is ready: ${GREEN}${installed_ver:-installed}${RESET}" | tee -a "$LOG"
    else
        echo "${WARN} Luciole was installed but is not found in PATH." | tee -a "$LOG"
    fi
    return 0
}

printf "\n%s - Installing ${SKY_BLUE}Noctalia Luciole file manager${RESET}...\n" "${NOTE}"

arch="$(dpkg --print-architecture 2>/dev/null || echo amd64)"
case "$arch" in
amd64 | arm64) ;;
*)
    echo "${WARN} Noctalia Luciole packages exist only for amd64 and arm64 (host: ${arch}). Skipping Luciole." | tee -a "$LOG"
    exit 0
    ;;
esac

if ! ensure_noctalia_luciole_repo; then
    echo "${ERROR} Failed to configure the Noctalia repository for Luciole." | tee -a "$LOG"
    exit 1
fi

if ! install_luciole; then
    echo "${ERROR} Failed to install Luciole." | tee -a "$LOG"
    exit 1
fi

printf "\n%.0s" {1..1}
