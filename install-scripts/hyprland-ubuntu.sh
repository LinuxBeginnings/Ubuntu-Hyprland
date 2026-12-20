#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# 💫 https://github.com/LinuxBeginnings 💫 #
# Install Hyprland and related packages from Ubuntu repositories (remove PPA if present)

set -e
# Surface failures from `cmd | tee` instead of tee's exit status
set -o pipefail


# shellcheck source=install-scripts/Global_functions.sh
source "$(dirname "$(readlink -f "$0")")/Global_functions.sh"

# Repo root as cwd + absolute, collision-free log path
init_script "hyprland-ubuntu"

note() { echo -e "${NOTE} $*" | tee -a "$LOG"; }
info() { echo -e "${INFO} $*" | tee -a "$LOG"; }

# Ensure helper for PPA removal is available
install_package software-properties-common 2>&1 | tee -a "$LOG" || true

# Remove the outdated Hyprland PPA if present to prevent Release file errors on 26.04
if grep -R "cppiber.*hyprland" /etc/apt/sources.list /etc/apt/sources.list.d 2>/dev/null | grep -q .; then
    note "Removing PPA: ppa:cppiber/hyprland"
    sudo add-apt-repository -r -y ppa:cppiber/hyprland 2>&1 | tee -a "$LOG" || true
    sudo rm -f /etc/apt/sources.list.d/*cppiber*hyprland* 2>/dev/null || true
    sudo sed -i '/cppiber.*hyprland/d' /etc/apt/sources.list 2>/dev/null || true
fi

# Clean up any stale preferences that could pin PPA packages (best effort)
sudo rm -f /etc/apt/preferences.d/*hyprland* /etc/apt/preferences.d/*cppiber* 2>/dev/null || true

info "Running apt update"
sudo apt update 2>&1 | tee -a "$LOG"

# Ensure APT is not in a broken state before proceeding
sudo dpkg --configure -a 2>/dev/null | tee -a "$LOG" || true
sudo apt --fix-broken install -y 2>&1 | tee -a "$LOG" || true

# Attempt to replace any PPA-only packages with Ubuntu repo equivalents or purge if none exist
PPA_ONLY=(hyprutils hyprgraphics hyprcursor aquamarine hyprsunset)
for p in "${PPA_ONLY[@]}"; do
    if dpkg -l | grep -q "^ii  ${p} "; then
        if ! has_apt_candidate "$p"; then
            note "Purging stale PPA package with no Ubuntu candidate: $p"
            apt_candidate_report "$p" >>"$LOG" 2>&1
            sudo apt -y purge "$p" 2>&1 | tee -a "$LOG" || true
        fi
    fi
done

# Install hyprland first to satisfy dependencies cleanly (Ubuntu 26.04 provides 0.52.x)
if has_apt_candidate hyprland; then
    info "Installing/Upgrading hyprland from Ubuntu repositories"
    sudo apt install -y hyprland 2>&1 | tee -a "$LOG"
else
    note "hyprland not found in APT archives; skipping"
    apt_candidate_report hyprland >>"$LOG" 2>&1
fi

# Install remaining components available in Ubuntu repositories
# waybar is deliberately absent: the APT package cannot run the Hyprland Lua
# workflow, and waybar.sh purges it and builds from source right afterwards.
PKGS=(
    hypridle
    hyprlock
    hyprlauncher
    hyprpaper
    hyprpicker
    hyprwayland-scanner
    xdg-desktop-portal-hyprland
)

for p in "${PKGS[@]}"; do
    if has_apt_candidate "$p"; then
        info "Installing/Upgrading $p from Ubuntu repositories"
        sudo apt install -y "$p" 2>&1 | tee -a "$LOG"
    else
        note "$p not available in Ubuntu repositories; skipping"
        apt_candidate_report "$p" >>"$LOG" 2>&1
    fi
done

# Record which path provided Hyprland for the 03-Final-Check.sh summary, keeping
# the reason the PPA path was abandoned when it ran before this script.
if [ "$(hyprland_source_field 1)" = "ppa-failed" ]; then
    record_hyprland_source ubuntu "$(hyprland_source_field 2)"
else
    record_hyprland_source ubuntu
fi

note "Repository-based Hyprland installation completed."
