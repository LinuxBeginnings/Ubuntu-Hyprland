## CHANGELOGS

## Jan 2027

- Added:
    - Foot terminal and foot-themes packages
        - added `foot` and `foot-themes` to `hypr_package` in `install-scripts/01-hypr-pkgs.sh`
        - added foot terminal and foot-themes verification and automatic installation to `install-scripts/update-deps.sh`

## Dec 2026

- Removed:
    - "ags", "rog", "gtk_themes", and "input_group" from install.sh menu and presets
        - Quickshell AppImage option replaces AGS
        - ROG laptops package configuration removed from the options checklist
        - GTK themes and input group configuration moved to default installation steps

- Changed:
    - `install.sh`:
        - SDDM and SDDM themes options are conditionally hidden from the options checklist when an active non-SDDM login manager (e.g. GDM) is running, presenting a dialog explaining that SDDM cannot be installed
        - Quickshell (`quickshell.sh`) is now built and installed by default as part of the desktop stack
        - Removed `quickshell` from the options checklist menu and `preset.sh`
        - GTK themes (`gtk_themes.sh`) now installs by default as part of the desktop stack
        - Input group configuration (`InputGroup.sh`) is now required and enabled by default for Waybar functionality
        - Updated input group whiptail dialog message to "Adding you to input group for waybar features"
        - Removed remaining option handling, defaults, and loop cases for "ags" and "rog"

- Fixed:
    - `swww.sh` clones with `--depth 1` and HTTP/1.1, retries up to 3 times from Codeberg, and falls back to the `LinuxBeginnings/awww` GitHub mirror if Codeberg is unavailable
    - `install-scripts/quickshell.sh`:
        - Fixed `sudo -v` ignoring NOPASSWD sudoers setting by trying `sudo -n` first before prompting

## Nov 2026

- Fixed:
    - The source-build scripts fail the step when the build fails: `ags.sh`, `hyprlock.sh`, `hypridle.sh` and `rog.sh` printed the error and then ended 0, so `install.sh` listed a broken build as installed
    - `ags.sh` names the log and exits when `npm install`, `meson setup` or `meson install` fails, and `cmd | tee` no longer hides the compile status in `ags.sh`, `hyprlock.sh`, `hypridle.sh`, `rog.sh`, `rofi-wayland.sh`, `sddm.sh`, `sddm_theme.sh` and `yazi.sh`
    - `ags.sh` and `00-dependencies.sh` no longer run `apt build-dep pam`/`wlroots`: that needs `deb-src` sources most systems lack, the packages each script lists already provide the headers the builds use, and nothing here builds wlroots from source
    - `build_dep` now waits for `apt build-dep` and reports a failed fetch instead of only starting it, so the failure is visible rather than silently ignored
    - `hypridle.sh` used `getconf NPROCESSORS_CONF`, which is not a valid name, so a missing `nproc` left `-j` with no argument
    - `has_apt_candidate` reported every package as unavailable on non-English systems; `apt-cache policy` output is now parsed in the C locale
    - Optional components no longer abort a nearly finished install; each failure warns and is recorded in `Install-Logs/optional-failures.txt`
    - `03-Final-Check.sh` lists the optional components that did not install, so the list is still visible after the screen clear
    - `dotfiles.sh` reported success even when `copy.sh` failed or copied nothing; the install is now verified against `~/.config/hypr`

- Added:
    - `tests/source-install-failure-test.sh` pins the exit status of `ags.sh`, `hyprlock.sh`, `hypridle.sh` and `rog.sh` in a throwaway copy of the repo with git/npm/meson/cmake/make/curl/sudo stubbed, so no build or sudo runs
    - `--install-ppa` / `--install-ubuntu` (and `--preset FILE`, `--preset=FILE`, `--help`) to `install.sh`
    - `install-scripts/hyprland-ubuntu.sh`, the Ubuntu-repository path used when the community PPA cannot provide Hyprland
    - `install-scripts/quickshell.sh`: builds quickshell 0.3.2 against the official Qt 6.8.3 binaries and packages it as a self-contained AppImage, since 24.04's Qt 6.4.2 is below quickshell's 6.6 minimum and lacks the private headers it needs, and no quickshell package exists for noble
    - `quickshell` option in the `install.sh` checklist and in `preset.sh`: installs the AppImage to `/usr/local/bin/quickshell.AppImage` with a `/usr/local/bin/quickshell` wrapper
    - LGPLv3 notices for quickshell and the bundled Qt inside the AppImage (`usr/share/doc/quickshell`): license texts, exact versions, source URLs and repack instructions
    - `tests/` covering the locale parse, the dots copy verification, the optional-component summary, the PPA series check and the install-issue prompt
    - `tests/run-all.sh`, which runs the tests and lints the scripts changed by this work

- Changed:
    - `hyprland-ppa.sh` checks the series the PPA is enabled for before running `apt update`, and skips packages the PPA does not carry for this release instead of failing the step
    - Package install failures are recorded in `Install-Logs/failed-packages.txt`; `install.sh` lists them with the failed optional components and offers retry, continue or abort before the screen is cleared
    - `03-Final-Check.sh` reports whether Hyprland came from the PPA or the Ubuntu repositories
    - A preset file now pre-selects the matching options in the checklist (Y/N and ON/OFF are both accepted)

## Oct 2026

- Added:
    - `lua5.4` (provides `luac`) and `hyprland-guiutils` to default packages
    - `lua5.4` and `hyprland-guiutils` to package checks, and `luac` / `hyprland-dialog` to PATH checks in `03-Final-Check.sh`

## Aug 2026

- Added:
    - `nwg-dock-hyprland.sh`

- Fixed:
    - `nwg-dock-hyprland.sh` failed to build on 24.04
    - waybar build fails, missing dependencies
    - Yazi install fails, swithced to GH repo directly
    - Changed `swww` with `awww`
        - Fixed build issue with `awww` ;)
    - Build issue with Hyprland

## Jul 2026

- Restored orignal sddm-simple theme
    - It's a QT5 theme
- Fixed `install-scripts/sddm_theme.sh`

## Aug 2026

- Added:
    - `install-scripts/waybar.sh` to build waybar from source (matches Debian)
        - Ubuntu APT waybar package is old and breaks Hyprland Lua workspace buttons
- Changed:
    - `waybar` removed from APT package list (`01-hypr-pkgs.sh`); now purges any APT
      package and builds from source only — prevents apt upgrades from silently
      overriding the source-built binary

## May 2026

- Fixed:
    - LinuxMint OS ID breaks `yazi.sh` script
        - It will now check for `UBUNTU_CODENAME` as backup
    - Some scripts not executable
    - `libdisplay-info3` for 26.04
    - Link in `README.md`
    - Set dark theme for whiptail fixes colors washed out on some terminals
        - Removed some duplicate colors
        - Fixed hight on OK/Cancel button
    - `auto-install.sh`
        - The script would got a git pull if Distro-Hyprland directory exsited
        - If user started with JakooLit installer it would not get updated code
        - Changed to remove `Distro-Hyprland` and do fresh git clone

- Added:
    - `yazi.sh` script added
    - Installs current `yazi` file mgr
    - Checks for `/usr/local/bin/ya*`
        - Removes them if found
    - `update-deps.sh` Install new dependencies since last install
        - You don't have to re-install everything, verifies you have all new deps
        - If not it will install them
    - `ddcutil` to support external monitor brightness
    - `socat` to fix `Tak0` scripts
    - `stylua` COPR for LUA support
- Removed hyprland-qtutils not used anymore

## Apr 2026

- Fixed: Stopped `install.sh` from overwritting fastfetch config
- Added: Version Check for `rofi`
    - It was being removed, and re-installed needlessly
    - This was a left over from when `rofi` only supported X11
    - `rofi` v2.x supports both X11 and Wayland
- Fixed: Polkit issues take two.
    - Added missing QT kvantum pkgs
    - This prevented some applications from being escalated
    ```bash
      sudo apt install libqt5quick5 libqt5qml5 qt6-declarative-dev
    ```
- Improved: Error handling in the `install.sh` script
    - Thank you `@moukhtar22` for finding this and filing an issue
- Removed incorrect `qt` packages
    - Thank you `@moukhtar22` for finding this and filing an issue

## March 2026

- Fixed policy kit issues preventing permission escalation
- Added `rsync` to dependencies
- Added missing pulseaudio-utils
- Removed `JakooLit` ko-fi, etc
- Updated package names
- Script now does better checking for installed pkgs
    - Prevents needless re-installation
- Updated discord link

## December 2025

- Ubuntu 24.04 supports Hyprland v0.53.1

## October 2025

- Moved to PPA to install current Hyprland version
- https://github.com/cppiber/hyprland-ppa
- Current Hyprland Dotfiles are now supported
- Updated SWWW to v0.11.2

## 20 March 2025

- added findutils as dependencies

## 11 March 2025

- Added uninstall script
- forked AGS v1 into JakooLit repo. This is just incase Aylur decide to take down v1

## 06 March 2025

- Switched to whiptail version for Y & N questions
- switched eza to lsd

## 23 Feb 2025

- added Victor Mono Font for proper hyprlock font rendering for Dots v2.3.12
- added Fantasque Sans Mono Nerd for Kitty
- added nwg-displays to install

## 22 Feb 2025

- replaced eog with loupe
- changed url for installing oh-my-zsh to get wider coverage. Some countries are blocking github raw url's

## 18 Feb 2025

- Change default zsh theme to adnosterzak
- pokemon coloscript integrated with fastfetch when opted with pokemon to add some bling
- additional external oh-my-zsh theme## 18 Feb 2025

## 06 Feb 2025

- added semi-unattended function.
- move all the initial questions at the beginning

## 04 Feb 2025

- Re-coded for better visibility
- script will automatically detect if you have nvidia but script still offer if you want to set up for use

## 30 Jan 2025

- AGS v1 installation is now optional.
- switched to a specific branch on KooL's Hyprland-Dots to make it easier to update

## 12 Jan 2025

- switch to final version of aylurs-gtk-shell-v1

## 07 Jan 2025

- added fastfetch for Ubuntu
- default oh-my-zsh theme was changed to `funky`

## 26 Dec 2024

- Removal of Bibata Ice cursor on assets since its integrated in the GTK Themes and Icons extract from a separate repo

## 17 Dec 2024

- updated link for swww.sh

## 10 Dec 2024

- updated swww.sh to download from version v0.9.5

## 20 Nov 2024

- switched to download rofi-wayland from releases instead from upstream

## 20 Sep 2024

- User will be ask if they want to set Thunar as default file manager if they decided to install it

## 14 Sep 2024

- Added Essential Packages final check in lieu of errors from Install log files in Install-Logs directory

## 10 Sep 2024

- added background check of known login managers if they are active if user chose to install sddm

## 08 Sep 2024

- Added final error checks on install-logs

## 07 Sep 2024

- disabled imagemagick compilation from source
- dotfiles adjusted so it will be compatible for imagemagick v6

## 25 Aug 2024

- a bit of refactored tailored into "newer" Hyprland dots
- wallust will be installed using cargo
- code clean up

## 11 June 2024

- adjusted script to install only Hyprland-Dots v2.2.14

## 10 June 2024

- changed behaviour of rofi-wayland.sh. To redownload a new rofi-wayland from repo instead of pulling changes. (It proves giving issue)

## 04 June 2024

- switched over to source install for imagemagick
- removal of fzf for Debian and Ubuntu (headache)

## 26 May 2024

- Added fzf for zsh (CTRL R to invoke FZF history)

## 23 May 2024

- added qalculate-gtk to work with rofi-calc. Default keybinds (SUPER ALT C)
- added power-profiles-daemon for ROG laptops. Note, I cant add to all since it conflicts with TLP, CPU-Auto-frequency etc.
- Note: Fastfetch configs will be added from Hyprland-Dots v2.2.12. However, you need to install from Fastfetch github page

## 22 May 2024

- change the sddm theme destination to /etc/sddm.conf.d/10-theme.conf to theme.conf.user

## 19 May 2024

- Disabled the auto-login in .zprofile as it causes auto-login to Hyprland if any wayland was chosen. Can enabled if only using hyprland

## 10 May 2024

- added wallust-git and remove python-pywal for migration to wallust on Hyprland-Dots v2.2.11

## 07 May 2024

- added ags.sh for upcoming ags overview for next Hyprland-Dots release. Will be installed form source

## 03 May 2024

- Bump swww to v0.9.5
- added python3-pyquery for new weather-waybar python based on Hyprland-Dots

## 03 May 2024

- Bump swww to v0.9.5
- added python3-pyquery for new weather-waybar python based on Hyprland-Dots

## 02 May 2024

- Added pyprland (hyprland plugin) - warning, I cant make it to properly run. Drop Down terminal not working, zoom is hit and miss

## 30 Apr 2024

- Updated hyprland.sh to install v0.39.1 Hyprland
- adding hypridle and hyprlock
- dropping swaylock-effects and swayidle
- adjusted to work with current Hyprland-Dots

## 22 Apr 2024

- Change dotfiles to specific version only as Debian and Ubuntu cant keep up with Hyprland development

## 20 Apr 2024

- Change default Oh-my-zsh theme to xiong-chiamiov-plus

## 11 Jan 2024

- dropped wlsunset
- added hyprlang build and install

## 02 Jan 2024

- Readme updated for cliphist instruction for ubuntu 23.10 users
- Created cliphist.sh for ubuntu 23.10 users (disabled by default and needs to be enabled on install.sh if desired)

## 30 December 2023

- Code Cleaned up.
- Pokemon Color Scripts now offered as optional

## 29 December 2023

- Remove dunst in favor of swaync. NOTE: Part of the script is to also uninstall mako and dunst (if installed) as on my experience, dunst is sometimes taking over the notification even if it is not set to start

## 16 Dec 2023

- zsh theme switched to `agnoster` theme by default
- pywal tty color change disabled by default

## 13 Dec 2023

- Added a script / function to force install packages. Some users reported that it is not installed.

## 11 Dec 2023

- Changing over to zsh automatically if user opted
- If chose to install zsh and have no login manager, zsh auto login will auto start Hyprland
- added as optional, with zsh, pokemon colorscripts
- improved zsh install scripts, so even the existing zsh users of can still opt for zsh and oh-my-zsh installation :)

## 03 Dec 2023

- Added kvantum for qt apps theming
- return of wlogout due to theming issues of rofi-power

## 1 Dec 2023

- replace the Hyprland to specific branch/version as newest needed some new libraries and debian dont have those yet

## 26 Nov 2023

- nvidia - Move to normal hyprland package as nvidia patches are doing nothing see [`commit`](https://github.com/hyprwm/Hyprland/commit/cd96ceecc551c25631783499bd92c6662c5d3616)

## 25 Nov 2023

- drop wlogout since Hyprland-Dots v2.1.9 uses rofi-power

## 23-Nov-2023

- Added Bibata cursor to install if opted for GTK Themes. However, it is not pre-applied. Use nwg-look utility to apply

## 19-Nov-2023

- Adjust dotfiles script to download from releases instead of from upstream

## 14-Oct-2023

- initial release. Added swappy for screenshots

## 12-Oct-2023

- BETA release
