#!/bin/bash
# 💫 https://github.com/LinuxBeginnings 💫 #
# Hyprland-Dots Packages #
# edit your packages desired here.
# WARNING! If you remove packages here, dotfiles may not work properly.
# and also, ensure that packages are present in Debian Official Repo

# add packages wanted here
Extra=(

)

# packages neeeded
hypr_package=(
    cliphist
    grim
    gvfs
    gvfs-backends
    inxi
    imagemagick
    kitty
    foot
    foot-themes
    lua5.4
    nano
    pavucontrol
    pulseaudio-utils
    playerctl
    polkit-kde-agent-1
    python3-requests
    python3-pip
    qt5ct
    #qt-style-kvantum   # Invalid pkg
    #qt-style-kvantum-themes  # Invalid pkg
    libqt5quick5
    libqt5qml5
    qt6ct
    qt6-declarative-dev
    slurp
    sway-notification-center
    unzip # required later
    wget
    wl-clipboard
    wlogout
    xdg-user-dirs
    xdg-utils
    yad
    hypridle
    hyprlock
)

# the following packages can be deleted. however, dotfiles may not work properly
hypr_package_2=(
    brightnessctl
    btop
    cava
    loupe
    gnome-system-monitor
    mousepad
    mpv
    mpv-mpris
    nvtop
    pamixer
    qalculate-gtk
    hyprland-guiutils
)

# packages to force reinstall
force=(
    imagemagick
    wayland-protocols
)

# List of packages to uninstall as it conflicts with lots of things
uninstall=(
    cargo
    mako
)

## WARNING: DO NOT EDIT BEYOND THIS LINE IF YOU DON'T KNOW WHAT YOU ARE DOING! ##
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Change the working directory to the parent directory of the script
PARENT_DIR="$SCRIPT_DIR/.."
cd "$PARENT_DIR" || {
    echo "${ERROR} Failed to change directory to $PARENT_DIR"
    exit 1
}

# Source the global functions script
if ! source "$(dirname "$(readlink -f "$0")")/Global_functions.sh"; then
    echo "Failed to source Global_functions.sh"
    exit 1
fi

# Set the name of the log file to include the current date and time
LOG="Install-Logs/install-$(date +%d-%H%M%S)_hypr-pkgs.log"

# Check rofi presence/version (require v2.0+)
rofi_version_ok=false
rofi_version=""
if command -v rofi >/dev/null 2>&1; then
    rofi_version="$(rofi -version 2>/dev/null | awk 'NR==1{print $2}')"
    rofi_major="${rofi_version%%.*}"
    if [[ "$rofi_major" =~ ^[0-9]+$ ]] && [ "$rofi_major" -ge 2 ]; then
        rofi_version_ok=true
        echo "${INFO} rofi ${rofi_version} detected (v2.0+). Keeping existing install."
    else
        echo "${WARN} rofi ${rofi_version:-unknown} detected (< v2.0). It will be removed for upgrade."
        uninstall+=("rofi")
    fi
else
    echo "${WARN} rofi not found. It will be installed later if required."
fi

# conflicting packages removal
overall_failed=0
printf "\n%s - ${SKY_BLUE}Removing some packages${RESET} as it conflicts with KooL's Hyprland Dots \n" "${NOTE}"
for PKG in "${uninstall[@]}"; do
    uninstall_package "$PKG" 2>&1 | tee -a "$LOG"
    if [ $? -ne 0 ]; then
        overall_failed=1
    fi
done

if [ $overall_failed -ne 0 ]; then
    echo -e "${ERROR} Some packages failed to uninstall. Please check the log."
fi

printf "\n%.0s" {1..1}

# Installation of main components
printf "\n%s - Installing ${SKY_BLUE}KooL's hyprland necessary packages${RESET} .... \n" "${NOTE}"

for PKG1 in "${hypr_package[@]}" "${hypr_package_2[@]}" "${Extra[@]}"; do
    install_package "$PKG1" "$LOG"
done

printf "\n%.0s" {1..1}

for PKG2 in "${force[@]}"; do
    re_install_package "$PKG2" "$LOG"
done

printf "\n%.0s" {1..1}

# Install nwg-dock-hyprland via dedicated repo script when missing (no native Ubuntu package)
if ! command -v nwg-dock-hyprland >/dev/null 2>&1; then
    NWG_DOCK_INSTALLER="$PARENT_DIR/install-scripts/nwg-dock-hyprland.sh"
    echo "${INFO} ${YELLOW}nwg-dock-hyprland${RESET} not found. Running dedicated nwg-dock-hyprland installer..." | tee -a "$LOG"
    if [ -x "$NWG_DOCK_INSTALLER" ]; then
        "$NWG_DOCK_INSTALLER"
    elif [ -f "$NWG_DOCK_INSTALLER" ]; then
        bash "$NWG_DOCK_INSTALLER"
    else
        echo "${ERROR} Could not find ${YELLOW}nwg-dock-hyprland.sh${RESET} at $NWG_DOCK_INSTALLER" | tee -a "$LOG"
        exit 1
    fi
else
    echo "${INFO} ${YELLOW}nwg-dock-hyprland${RESET} is already installed. Skipping dedicated installer." | tee -a "$LOG"
fi

printf "\n%.0s" {1..1}

# Install up-to-date Rust
echo "${INFO} Installing most ${YELLOW}up to date Rust compiler${RESET} ..."
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y 2>&1 | tee -a "$LOG"
source "$HOME/.cargo/env"

## making brightnessctl work
sudo chmod +s $(which brightnessctl) 2>&1 | tee -a "$LOG" || true

printf "\n%.0s" {1..2}
