#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# 💫 https://github.com/LinuxBeginnings 💫 #
# Hyprland-Dots to download from main #

#specific branch or release

## WARNING: DO NOT EDIT BEYOND THIS LINE IF YOU DON'T KNOW WHAT YOU ARE DOING! ##
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

# Change the working directory to the parent directory of the script
PARENT_DIR="$SCRIPT_DIR/.."
cd "$PARENT_DIR" || { echo "${ERROR} Failed to change directory to $PARENT_DIR"; exit 1; }

# Source the global functions script
if ! source "$(dirname "$(readlink -f "$0")")/Global_functions.sh"; then
  echo "Failed to source Global_functions.sh"
  exit 1
fi

# The dots' initial-boot.sh starts awww-daemon directly on first login, while
# startup.lua runs WallpaperDaemon.sh at the same time. Both spawn a daemon, the
# second one aborts with "instance already running on this socket", and the
# crash reporter shows an awww-daemon notification. Route the first-boot
# wallpaper apply through the locked helper in WallpaperCmd.sh instead.
patch_initial_boot_race() {
  local file="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/initial-boot.sh"
  local old='$WWW query || $DAEMON && $swww $wallpaper $effect'
  local tmp rc=0

  [ -f "$file" ] || return 0
  grep -qF -- "$old" "$file" || return 0

  tmp="$(mktemp)" || return 1
  awk -v old="$old" '
    index($0, old) {
      match($0, /^[ \t]*/)
      indent = substr($0, RSTART, RLENGTH)
      print indent "if [ -f \"$scriptsDir/WallpaperCmd.sh\" ]; then"
      print indent "    . \"$scriptsDir/WallpaperCmd.sh\""
      print indent "    wallpaper_ensure_daemon && $swww \"$wallpaper\" $effect"
      print indent "fi"
      next
    }
    { print }
  ' "$file" >"$tmp" || rc=$?
  if [ "$rc" -ne 0 ]; then
    rm -f "$tmp"
    return 1
  fi
  mv "$tmp" "$file" || {
    rm -f "$tmp"
    return 1
  }
  echo "${INFO} Patched initial-boot.sh to use the locked wallpaper daemon helper."
}

# Runs copy.sh and proves it installed something. Without this the script always
# exited 0, so install.sh reported the dots as installed even when the copy
# failed or wrote nothing, and the final check had no idea.
install_dots() {
  if ! chmod +x copy.sh; then
    echo "${ERROR} Could not make copy.sh executable in $PWD" >&2
    return 1
  fi
  if ! ./copy.sh; then
    echo "${ERROR} copy.sh failed in $PWD" >&2
    return 1
  fi
  if [ ! -d "$HOME/.config/hypr" ]; then
    echo "${ERROR} copy.sh finished but $HOME/.config/hypr is missing" >&2
    return 1
  fi
  if ! patch_initial_boot_race; then
    echo "${WARN} Could not patch initial-boot.sh; first login may show an awww-daemon crash notification." >&2
  fi
  return 0
}

printf "${NOTE} Cloning and Installing ${SKY_BLUE}KooL's Hyprland Dots for Ubuntu${RESET}....\n"

# Check if Hyprland-Dots exists
if [ -d Hyprland-Dots-Ubuntu ]; then
  cd Hyprland-Dots-Ubuntu || exit 1
  git stash || true
  if ! git pull; then
    echo "${WARN} Could not update the existing Hyprland-Dots checkout; using it as-is." >&2
  fi
  install_dots || exit 1
else
  if git clone --depth=1 https://github.com/LinuxBeginnings/Hyprland-Dots Hyprland-Dots-Ubuntu; then
    cd Hyprland-Dots-Ubuntu || exit 1
    install_dots || exit 1
  else
    echo -e "$ERROR Can't download ${YELLOW}KooL's Hyprland-Dots-Ubuntu${RESET}" >&2
    exit 1
  fi
fi

printf "\n%.0s" {1..2}
