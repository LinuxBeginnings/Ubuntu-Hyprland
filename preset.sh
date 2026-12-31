# shellcheck shell=bash
# Values are read by install.sh when this file is sourced, so "unused" is expected.
# shellcheck disable=SC2034
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# 💫 https://github.com/LinuxBeginnings 💫 #

## -- Make sure you use the right answer or install script will fail ###
# Y, N, ON and OFF are accepted; anything else is treated as "no".

###-Would you like script to Configure NVIDIA for you?
nvidia="N"

###-Do you want to configure Bluetooth?
bluetooth="Y"

###-Do you want to install Thunar file manager?
thunar="Y"
### Do you want to set Thunar as the default file manager? 
thunar_choice="Y"

###-Install witty terminal?
witty="N"


###-Install & configure SDDM log-in Manager
sddm="Y"
### install and download SDDM themes
sddm_theme="Y"

### Shell extension. Bash alternative
###-Install zsh, oh-my-zsh
zsh="Y"

### add Pokemon color scripts to terminal
pokemon_choice="Y"

###-Do you want to add pre-configured KooL's Hyprland dotfiles?
dots="Y"
