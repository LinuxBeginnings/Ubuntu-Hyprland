# shellcheck shell=bash
# Values are read by install.sh when this file is sourced, so "unused" is expected.
# shellcheck disable=SC2034
# 💫 https://github.com/LinuxBeginnings 💫 #

## -- Make sure you use the right answer or install script will fail ###
# Use only Y for Yes and N for No . If you put other letter, the script will fail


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

### Install nwg-look? (a GTK Theming app - lxappearance-like) 
nwg="Y"

###-Do you want to add pre-configured KooL's Hyprland dotfiles?
dots="Y"
