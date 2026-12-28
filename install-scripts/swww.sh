#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# 💫 https://github.com/LinuxBeginnings 💫 #
# AWWW - Wallpaper Utility (swww successor) #
set -euo pipefail

# Resolve locations and load globals early (defines ${OK}, ${INFO}, etc.)
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
if ! source "$(dirname "$(readlink -f "$0")")/Global_functions.sh"; then
  echo "Failed to source Global_functions.sh"
  exit 1
fi

REPO_ROOT="${REPO_ROOT:-"$(readlink -f "$SCRIPT_DIR/..")"}"
BUILD_ROOT="${BUILD_ROOT:-"$REPO_ROOT/build"}"
BUILD_SRC="${BUILD_SRC:-"$BUILD_ROOT/src"}"
export REPO_ROOT BUILD_ROOT BUILD_SRC
mkdir -p "$REPO_ROOT/Install-Logs" "$BUILD_SRC"

awww_deps=(
  liblz4-dev
  libwayland-dev
  wayland-protocols
)

## WARNING: DO NOT EDIT BEYOND THIS LINE IF YOU DON'T KNOW WHAT YOU ARE DOING! ##

# Work in build/src to keep repo root clean
cd "$BUILD_SRC" || { echo "${ERROR} Failed to change directory to $BUILD_SRC"; exit 1; }

# Source paths now that Global_functions defines SRC_ROOT/REPO_ROOT
awww_repo="https://codeberg.org/LGFae/awww"
awww_fallback_repo="https://github.com/LinuxBeginnings/awww.git"
awww_src_dir="$BUILD_SRC/awww"

# Set the name of the log file to include the current date and time (under repo root)
LOG="$REPO_ROOT/Install-Logs/install-$(date +%d-%H%M%S)_awww.log"
MLOG="$REPO_ROOT/Install-Logs/install-$(date +%d-%H%M%S)_awww2.log"

# Installation of awww compilation needed
printf "\n%s - Installing ${SKY_BLUE}awww and dependencies${RESET} .... \n" "${NOTE}"
for PKG1 in "${awww_deps[@]}"; do
  install_package "$PKG1" "$LOG"
done

# Ensure wayland.xml is available for build scripts
if [ ! -f /usr/share/wayland-protocols/wayland.xml ] && [ ! -f /usr/local/share/wayland-protocols/wayland.xml ]; then
  echo -e "${WARN} wayland.xml not found; attempting to install wayland-protocols."
  install_package "wayland-protocols" "$LOG"
fi
if [ ! -f /usr/share/wayland-protocols/wayland.xml ] && [ ! -f /usr/local/share/wayland-protocols/wayland.xml ]; then
  echo -e "${WARN} wayland.xml still missing; building wayland-protocols from source."
  if [ -x "$REPO_ROOT/install-scripts/wayland-protocols-src.sh" ]; then
    "$REPO_ROOT/install-scripts/wayland-protocols-src.sh"
  fi
fi

# Export wayland-protocols path so waybackend-scanner can locate wayland.xml
if [ -f /usr/local/share/wayland-protocols/wayland.xml ]; then
  export WAYLAND_PROTOCOLS_DIR=/usr/local/share/wayland-protocols
elif [ -f /usr/share/wayland-protocols/wayland.xml ]; then
  export WAYLAND_PROTOCOLS_DIR=/usr/share/wayland-protocols
fi
if [ -n "${WAYLAND_PROTOCOLS_DIR:-}" ]; then
  export WAYLAND_PROTOCOLS_PATH="${WAYLAND_PROTOCOLS_DIR}"
fi

printf "\n%.0s" {1..2}

# Clone with retries and a shallow history. Codeberg can time out or return
# 5xx errors on full clones; a shallow clone needs less work on the server
# (see Codeberg/Community issue 3394). Remove a partial directory before each
# attempt so a failed clone does not block the next one.
clone_awww() {
  local attempt
  rm -rf "$awww_src_dir"
  for attempt in 1 2 3; do
    if git -c http.version=HTTP/1.1 clone --depth 1 --recursive "$awww_repo" "$awww_src_dir" 2>&1 | tee -a "$MLOG"; then
      return 0
    fi
    echo -e "${WARN} Clone attempt ${attempt}/3 failed for ${YELLOW}awww${RESET}; retrying..." | tee -a "$LOG"
    rm -rf "$awww_src_dir"
    if [ "$attempt" -lt 3 ]; then sleep 5; fi
  done

  echo -e "${WARN} Codeberg clone failed after 3 attempts; falling back to GitHub mirror (${awww_fallback_repo})..." | tee -a "$LOG"
  if git -c http.version=HTTP/1.1 clone --depth 1 --recursive "$awww_fallback_repo" "$awww_src_dir" 2>&1 | tee -a "$MLOG"; then
    echo -e "${OK} Successfully cloned ${YELLOW}awww${RESET} from GitHub mirror." | tee -a "$LOG"
    return 0
  fi
  return 1
}

# Check if awww directory exists (under build/src)
if [ -d "$awww_src_dir" ]; then
  cd "$awww_src_dir" || exit 1
  git pull 2>&1 | tee -a "$MLOG"
else
  if clone_awww; then
    cd "$awww_src_dir" || exit 1
  else
    echo -e "${ERROR} Download failed for ${YELLOW}awww${RESET} (both Codeberg and GitHub mirror failed)" 2>&1 | tee -a "$LOG"
    exit 1
  fi
fi

# Build
source "$HOME/.cargo/env" || true
cargo build --release 2>&1 | tee -a "$MLOG"

# Remove old swww/awww binaries before copying
remove_bins=(
  /usr/bin/swww
  /usr/bin/swww-daemon
  /usr/local/bin/swww
  /usr/local/bin/swww-daemon
  /usr/bin/awww
  /usr/bin/awww-daemon
  /usr/local/bin/awww
  /usr/local/bin/awww-daemon
)
for bin in "${remove_bins[@]}"; do
  if [ -e "$bin" ]; then
    sudo rm -f "$bin"
  fi
done

# Install locally built binaries under /usr/local/bin
sudo install -m 0755 target/release/awww /usr/local/bin/awww 2>&1 | tee -a "$MLOG"
sudo install -m 0755 target/release/awww-daemon /usr/local/bin/awww-daemon 2>&1 | tee -a "$MLOG"

# Logs already saved into $REPO_ROOT/Install-Logs
cd "$REPO_ROOT" || exit 1

printf "\n%.0s" {1..2}
