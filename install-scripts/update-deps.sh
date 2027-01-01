#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# 💫 https://github.com/LinuxBeginnings 💫 #
# Update dependencies and summarize results

usage() {
  cat <<'EOF'
Usage: install-scripts/update-deps.sh [options]

Options:
  -d, --dry-run           Print scripts that would run, then exit.
  -p, --pre-cleanup       Run 0*-pre-cleanup.sh if present.
  -h, --help              Show this help and exit.

Env overrides:
  DEPENDENCIES_SCRIPT     Path to dependencies script
  PACKAGES_SCRIPT         Path to packages script
  YAZI_SCRIPT             Path to yazi script
  LUCIOLE_SCRIPT          Path to Noctalia Luciole script
  SWWW_SCRIPT             Path to swww/awww script
  NWG_DOCK_SCRIPT         Path to nwg-dock-hyprland script
  WAYBAR_SCRIPT           Path to waybar source-build script
  QUICKSHELL_SCRIPT       Path to quickshell source-build script
  WITTY_SCRIPT            Path to witty terminal script
  CHECK_SCRIPT            Path to final check script
EOF
}

DRY_RUN=0
INCLUDE_PRE_CLEANUP=0

while [ $# -gt 0 ]; do
  case "$1" in
  -d|--dry-run)
    DRY_RUN=1
    shift
    ;;
  -p|--pre-cleanup)
    INCLUDE_PRE_CLEANUP=1
    shift
    ;;
  -h|--help)
    usage
    exit 0
    ;;
  *)
    echo "Unknown option: $1"
    usage
    exit 1
    ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PARENT_DIR="$SCRIPT_DIR/.."
LOG_DIR="$PARENT_DIR/Install-Logs"

mkdir -p "$LOG_DIR"
cd "$PARENT_DIR" || {
  echo "Failed to change directory to $PARENT_DIR"
  exit 1
}

# Shared version contract (QS_MIN_VERSION, WAYBAR_MIN_VERSION, *helpers)
if ! source "$SCRIPT_DIR/Global_versions.sh"; then
  echo "Failed to source Global_versions.sh"
  exit 1
fi
# Shared helpers (ubuntu_codename, the Hyprland PPA and source record). This
# script handles its own errors and already created its log directory, so both
# strict mode and the directory setup are off.
if ! GF_STRICT=0 GF_SKIP_SETUP=1 source "$SCRIPT_DIR/Global_functions.sh"; then
  echo "Failed to source Global_functions.sh"
  exit 1
fi

# Where Hyprland came from and whether the PPA covers this release, from the
# shared helpers so the dry run and the summary cannot drift from the final
# check.
print_hyprland_state() {
  local hypr_src hypr_reason ppa_list ppa_codename
  hypr_src="$(hyprland_source_field 1)"
  hypr_reason="$(hyprland_source_field 2)"
  case "$hypr_src" in
  ppa)
    echo "Hyprland: installed from the community PPA"
    ;;
  ubuntu)
    if [ -n "$hypr_reason" ]; then
      echo "Hyprland: installed from the Ubuntu repositories (PPA path not used: $hypr_reason)"
    else
      echo "Hyprland: installed from the Ubuntu repositories"
    fi
    ;;
  ppa-failed)
    echo "Hyprland: PPA path failed (${hypr_reason:-unknown})"
    ;;
  esac

  ppa_list="$(ppa_suites | tr '\n' ' ' | sed 's/ $//')"
  ppa_codename="$(ubuntu_codename)"
  if [ -z "$ppa_list" ]; then
    echo "Hyprland PPA: not enabled"
  elif [ -z "$ppa_codename" ]; then
    echo "Hyprland PPA: enabled for ${ppa_list}"
  elif ppa_series_ok; then
    echo "Hyprland PPA: enabled for ${ppa_list} (covers ${ppa_codename})"
  else
    echo "Hyprland PPA: enabled for ${ppa_list}, does not cover ${ppa_codename}"
  fi
}

mapfile -t scripts < <(ls "$SCRIPT_DIR"/0*-*.sh 2>/dev/null | sort)

pick_script() {
  local pattern="$1"
  local s
  for s in "${scripts[@]}"; do
    case "$s" in
      *"$pattern"*) echo "$s"; return 0 ;;
    esac
  done
  return 1
}

DEPENDENCIES_SCRIPT="${DEPENDENCIES_SCRIPT:-$(pick_script "dependencies" || pick_script "base")}"
PACKAGES_SCRIPT="${PACKAGES_SCRIPT:-$(pick_script "hypr-pkgs" || pick_script "pkgs")}"
YAZI_SCRIPT="${YAZI_SCRIPT:-$SCRIPT_DIR/yazi.sh}"
LUCIOLE_SCRIPT="${LUCIOLE_SCRIPT:-$SCRIPT_DIR/luciole.sh}"
SWWW_SCRIPT="${SWWW_SCRIPT:-$SCRIPT_DIR/swww.sh}"
NWG_DOCK_SCRIPT="${NWG_DOCK_SCRIPT:-$SCRIPT_DIR/nwg-dock-hyprland.sh}"
WAYBAR_SCRIPT="${WAYBAR_SCRIPT:-$SCRIPT_DIR/waybar.sh}"
QUICKSHELL_SCRIPT="${QUICKSHELL_SCRIPT:-$SCRIPT_DIR/quickshell.sh}"
WITTY_SCRIPT="${WITTY_SCRIPT:-$SCRIPT_DIR/install-witty-terminal.sh}"
CHECK_SCRIPT="${CHECK_SCRIPT:-$(pick_script "Final-Check" || pick_script "Final")}"
PRE_CLEANUP_SCRIPT="$(pick_script "pre-cleanup" || true)"

if [ -n "$DEPENDENCIES_SCRIPT" ] && [ ! -f "$DEPENDENCIES_SCRIPT" ]; then
  echo "Script not found: $DEPENDENCIES_SCRIPT"
  exit 1
fi
if [ -n "$PACKAGES_SCRIPT" ] && [ ! -f "$PACKAGES_SCRIPT" ]; then
  echo "Script not found: $PACKAGES_SCRIPT"
  exit 1
fi
if [ -n "$YAZI_SCRIPT" ] && [ ! -f "$YAZI_SCRIPT" ]; then
  echo "Script not found: $YAZI_SCRIPT"
  exit 1
fi
if [ -n "$LUCIOLE_SCRIPT" ] && [ ! -f "$LUCIOLE_SCRIPT" ]; then
  echo "Script not found: $LUCIOLE_SCRIPT"
  exit 1
fi
if [ -n "$SWWW_SCRIPT" ] && [ ! -f "$SWWW_SCRIPT" ]; then
  echo "Script not found: $SWWW_SCRIPT"
  exit 1
fi
if [ -n "$NWG_DOCK_SCRIPT" ] && [ ! -f "$NWG_DOCK_SCRIPT" ]; then
  echo "Script not found: $NWG_DOCK_SCRIPT"
  exit 1
fi
if [ -n "$WAYBAR_SCRIPT" ] && [ ! -f "$WAYBAR_SCRIPT" ]; then
  echo "Script not found: $WAYBAR_SCRIPT"
  exit 1
fi
if [ -n "$QUICKSHELL_SCRIPT" ] && [ ! -f "$QUICKSHELL_SCRIPT" ]; then
  echo "Script not found: $QUICKSHELL_SCRIPT"
  exit 1
fi
if [ -n "$WITTY_SCRIPT" ] && [ ! -f "$WITTY_SCRIPT" ]; then
  echo "Script not found: $WITTY_SCRIPT"
  exit 1
fi
if [ -n "$CHECK_SCRIPT" ] && [ ! -f "$CHECK_SCRIPT" ]; then
  echo "Script not found: $CHECK_SCRIPT"
  exit 1
fi
if [ "$INCLUDE_PRE_CLEANUP" -eq 1 ] && [ -n "$PRE_CLEANUP_SCRIPT" ] && [ ! -f "$PRE_CLEANUP_SCRIPT" ]; then
  echo "Script not found: $PRE_CLEANUP_SCRIPT"
  exit 1
fi

is_foot_installed() {
  command -v foot >/dev/null 2>&1 && \
    dpkg-query -W -f='${Status}' "foot-themes" 2>/dev/null | grep -q "ok installed"
}

is_witty_installed() {
  command -v witty >/dev/null 2>&1 || [ -x /usr/local/bin/witty ]
}

get_witty_installed_version() {
  local bin="witty"
  if ! command -v witty >/dev/null 2>&1 && [ -x /usr/local/bin/witty ]; then
    bin="/usr/local/bin/witty"
  fi
  "$bin" --version 2>/dev/null | sed -nE 's/^[Ww]itty[[:space:]]+v?([0-9]+(\.[0-9]+)+).*/\1/p' | head -n1
}

get_witty_latest_version() {
  local tag=""
  local release_json=""
  release_json="$(curl -fsSL --connect-timeout 5 -m 10 "https://api.github.com/repos/witty-terminal/witty/releases/latest" 2>/dev/null)" || true
  if [ -n "$release_json" ]; then
    if command -v jq >/dev/null 2>&1; then
      tag="$(printf '%s' "$release_json" | jq -r '.tag_name // empty' 2>/dev/null)"
    elif command -v python3 >/dev/null 2>&1; then
      tag="$(printf '%s' "$release_json" | python3 -c 'import json, sys; data = json.load(sys.stdin); print(data.get("tag_name", ""))' 2>/dev/null)"
    fi
    if [ -z "$tag" ]; then
      tag="$(printf '%s' "$release_json" | sed -nE 's/.*"tag_name":[[:space:]]*"([^"]+)".*/\1/p' | head -n1)"
    fi
  fi
  if [ -z "$tag" ]; then
    local eff_url
    eff_url="$(curl -fsSLI --connect-timeout 5 -m 10 -o /dev/null -w "%{url_effective}" "https://github.com/witty-terminal/witty/releases/latest" 2>/dev/null)" || true
    if [ -n "$eff_url" ] && [ "$eff_url" != "https://github.com/witty-terminal/witty/releases/latest" ]; then
      tag="$(basename "$eff_url")"
    fi
  fi
  tag="${tag#v}"
  printf '%s' "$tag"
}

witty_needs_update() {
  if ! is_witty_installed; then
    return 1
  fi
  local installed_ver latest_ver
  installed_ver="$(get_witty_installed_version)"
  if [ -z "$installed_ver" ]; then
    return 0
  fi
  latest_ver="$(get_witty_latest_version)"
  if [ -z "$latest_ver" ]; then
    return 1
  fi
  if command -v dpkg >/dev/null 2>&1; then
    if dpkg --compare-versions "$installed_ver" lt "$latest_ver"; then
      return 0
    else
      return 1
    fi
  fi
  if [ "$installed_ver" != "$latest_ver" ] && [ "$(printf '%s\n%s\n' "$installed_ver" "$latest_ver" | sort -V | head -n1)" = "$installed_ver" ]; then
    return 0
  fi
  return 1
}

if [ "$DRY_RUN" -eq 1 ]; then
  echo "Dry run. Scripts that would execute:"
  [ -n "$DEPENDENCIES_SCRIPT" ] && echo "  dependencies: $DEPENDENCIES_SCRIPT"
  [ -n "$PACKAGES_SCRIPT" ] && echo "  packages: $PACKAGES_SCRIPT"
  if ! is_foot_installed; then
    echo "  foot terminal / themes: not installed (will install foot foot-themes)"
  else
    echo "  foot terminal / themes: skipped (already installed at $(command -v foot))"
  fi
  [ -n "$YAZI_SCRIPT" ] && echo "  yazi: $YAZI_SCRIPT"
  if ! command -v luciole >/dev/null 2>&1; then
    [ -n "$LUCIOLE_SCRIPT" ] && echo "  luciole: $LUCIOLE_SCRIPT (adds the Noctalia repo and installs luciole)"
  else
    echo "  luciole: skipped (luciole already installed at $(command -v luciole))"
  fi
  if ! command -v hyprlauncher >/dev/null 2>&1; then
    if has_apt_candidate hyprlauncher; then
      echo "  hyprlauncher: install from APT (not installed)"
    else
      echo "  hyprlauncher: skipped (not installed, no APT candidate)"
    fi
  else
    echo "  hyprlauncher: skipped (hyprlauncher already installed at $(command -v hyprlauncher))"
  fi
  if ! command -v awww >/dev/null 2>&1; then
    [ -n "$SWWW_SCRIPT" ] && echo "  swww/awww: $SWWW_SCRIPT (awww not installed)"
  else
    echo "  swww/awww: skipped (awww already installed at $(command -v awww))"
  fi
  if ! command -v nwg-dock-hyprland >/dev/null 2>&1; then
    [ -n "$NWG_DOCK_SCRIPT" ] && echo "  nwg-dock-hyprland: $NWG_DOCK_SCRIPT (nwg-dock-hyprland not installed)"
  else
    echo "  nwg-dock-hyprland: skipped (nwg-dock-hyprland already installed at $(command -v nwg-dock-hyprland))"
  fi
  wb_ver="$(waybar_version)"
  if waybar_ok; then
    echo "  waybar: skipped ($wb_ver >= $WAYBAR_MIN_VERSION)"
  else
    [ -n "$WAYBAR_SCRIPT" ] && echo "  waybar: $WAYBAR_SCRIPT (installed version ${wb_ver:-unknown} is below $WAYBAR_MIN_VERSION)"
  fi
  qs_ver="$(quickshell_version)"
  if ! quickshell_present; then
    [ -n "$QUICKSHELL_SCRIPT" ] && echo "  quickshell: $QUICKSHELL_SCRIPT (not installed; required)"
  elif quickshell_ok; then
    echo "  quickshell: skipped ($qs_ver >= $QS_MIN_VERSION)"
  else
    [ -n "$QUICKSHELL_SCRIPT" ] && echo "  quickshell: $QUICKSHELL_SCRIPT (installed version ${qs_ver:-unknown} is below $QS_MIN_VERSION)"
  fi
  if is_witty_installed; then
    local_witty_ver="$(get_witty_installed_version)"
    latest_witty_ver="$(get_witty_latest_version)"
    if witty_needs_update; then
      [ -n "$WITTY_SCRIPT" ] && echo "  witty terminal: $WITTY_SCRIPT (update available: ${local_witty_ver:-unknown} -> ${latest_witty_ver:-latest})"
    else
      echo "  witty terminal: skipped (already up-to-date at ${local_witty_ver:-unknown})"
    fi
  fi
  [ "$INCLUDE_PRE_CLEANUP" -eq 1 ] && [ -n "$PRE_CLEANUP_SCRIPT" ] && echo "  pre-cleanup: $PRE_CLEANUP_SCRIPT"
  [ -n "$CHECK_SCRIPT" ] && echo "  final check: $CHECK_SCRIPT"
  echo
  print_hyprland_state | sed 's/^/  /'
  exit 0
fi

RUN_STAMP="$(date +%d-%H%M%S)"
DEPENDENCIES_LOG="$LOG_DIR/update-deps-${RUN_STAMP}_dependencies.log"
PACKAGES_LOG="$LOG_DIR/update-deps-${RUN_STAMP}_packages.log"
YAZI_LOG="$LOG_DIR/update-deps-${RUN_STAMP}_yazi.log"
LUCIOLE_LOG="$LOG_DIR/update-deps-${RUN_STAMP}_luciole.log"
HYPRLAUNCHER_LOG="$LOG_DIR/update-deps-${RUN_STAMP}_hyprlauncher.log"
SWWW_LOG="$LOG_DIR/update-deps-${RUN_STAMP}_swww.log"
NWG_DOCK_LOG="$LOG_DIR/update-deps-${RUN_STAMP}_nwg_dock.log"
WAYBAR_LOG="$LOG_DIR/update-deps-${RUN_STAMP}_waybar.log"
QUICKSHELL_LOG="$LOG_DIR/update-deps-${RUN_STAMP}_quickshell.log"
WITTY_LOG="$LOG_DIR/update-deps-${RUN_STAMP}_witty.log"
PRE_CLEANUP_LOG="$LOG_DIR/update-deps-${RUN_STAMP}_pre-cleanup.log"
CHECK_LOG="$LOG_DIR/update-deps-${RUN_STAMP}_check.log"

strip_ansi() {
  sed -r 's/\x1B\[[0-9;]*[mK]//g'
}

dependencies_status=0
packages_status=0
yazi_status=0
luciole_status=0
hyprlauncher_status=0
swww_status=0
nwg_dock_status=0
waybar_status=0
quickshell_status=0
witty_status=0
witty_ran=0
pre_cleanup_status=0
check_status=0

if [ -n "$DEPENDENCIES_SCRIPT" ]; then
  echo "Running dependencies script: $(basename "$DEPENDENCIES_SCRIPT")"
  bash "$DEPENDENCIES_SCRIPT" 2>&1 | tee "$DEPENDENCIES_LOG"
  dependencies_status=${PIPESTATUS[0]}
fi

if [ -n "$PACKAGES_SCRIPT" ]; then
  echo
  echo "Running packages script: $(basename "$PACKAGES_SCRIPT")"
  bash "$PACKAGES_SCRIPT" 2>&1 | tee "$PACKAGES_LOG"
  packages_status=${PIPESTATUS[0]}
fi

# Ensure foot terminal and foot-themes are installed
if ! is_foot_installed; then
  echo
  echo "foot or foot-themes not found. Installing foot and foot-themes..."
  if ! sudo apt-get install -y foot foot-themes 2>&1 | tee -a "$PACKAGES_LOG"; then
    echo "foot / foot-themes install failed."
  fi
fi

if [ -n "$YAZI_SCRIPT" ]; then
  echo
  echo "Running yazi script: $(basename "$YAZI_SCRIPT")"
  bash "$YAZI_SCRIPT" 2>&1 | tee "$YAZI_LOG"
  yazi_status=${PIPESTATUS[0]}
fi

if ! command -v luciole >/dev/null 2>&1; then
  if [ -n "$LUCIOLE_SCRIPT" ]; then
    echo
    echo "luciole not found. Running Luciole script (adds the Noctalia repo): $(basename "$LUCIOLE_SCRIPT")"
    bash "$LUCIOLE_SCRIPT" 2>&1 | tee "$LUCIOLE_LOG"
    luciole_status=${PIPESTATUS[0]}
  fi
else
  echo
  echo "luciole already installed ($(command -v luciole)). Skipping Luciole script."
fi

if ! command -v hyprlauncher >/dev/null 2>&1; then
  echo
  if has_apt_candidate hyprlauncher; then
    echo "hyprlauncher not found. Installing hyprlauncher from APT."
    (
      LOG="$HYPRLAUNCHER_LOG"
      install_package hyprlauncher "$LOG"
    ) 2>&1 | tee -a "$HYPRLAUNCHER_LOG"
    hyprlauncher_status=${PIPESTATUS[0]}
  else
    echo "${WARN} hyprlauncher is not installed and APT has no candidate. Skipping." | tee -a "$HYPRLAUNCHER_LOG"
    apt_candidate_report hyprlauncher 2>&1 | tee -a "$HYPRLAUNCHER_LOG"
  fi
else
  echo
  echo "hyprlauncher already installed ($(command -v hyprlauncher)). Skipping."
fi

if ! command -v awww >/dev/null 2>&1; then
  if [ -n "$SWWW_SCRIPT" ]; then
    echo
    echo "awww not found. Running swww/awww script: $(basename "$SWWW_SCRIPT")"
    bash "$SWWW_SCRIPT" 2>&1 | tee "$SWWW_LOG"
    swww_status=${PIPESTATUS[0]}
  fi
else
  echo
  echo "awww already installed ($(command -v awww)). Skipping swww/awww script."
fi

if ! command -v nwg-dock-hyprland >/dev/null 2>&1; then
  if [ -n "$NWG_DOCK_SCRIPT" ]; then
    echo
    echo "nwg-dock-hyprland not found. Running nwg-dock-hyprland script: $(basename "$NWG_DOCK_SCRIPT")"
    bash "$NWG_DOCK_SCRIPT" 2>&1 | tee "$NWG_DOCK_LOG"
    nwg_dock_status=${PIPESTATUS[0]}
  fi
else
  echo
  echo "nwg-dock-hyprland already installed ($(command -v nwg-dock-hyprland)). Skipping nwg-dock-hyprland script."
fi

wb_ver="$(waybar_version)"
if waybar_ok; then
  echo
  echo "waybar ${wb_ver} at $(bin_path waybar) meets the minimum ${WAYBAR_MIN_VERSION}. Skipping waybar script."
else
  if [ -n "$WAYBAR_SCRIPT" ]; then
    echo
    echo "waybar ${wb_ver:-unknown} is below ${WAYBAR_MIN_VERSION}. Running waybar script: $(basename "$WAYBAR_SCRIPT")"
    bash "$WAYBAR_SCRIPT" 2>&1 | tee "$WAYBAR_LOG"
    waybar_status=${PIPESTATUS[0]}
  fi
fi

if quickshell_ok; then
  echo
  echo "quickshell $(quickshell_version) already installed (>= ${QS_MIN_VERSION}). Skipping quickshell script."
elif [ -n "$QUICKSHELL_SCRIPT" ]; then
  echo
  if quickshell_present; then
    echo "quickshell $(quickshell_version) is below ${QS_MIN_VERSION}. Running quickshell script: $(basename "$QUICKSHELL_SCRIPT")"
  else
    echo "quickshell not installed (required on Ubuntu 26.04+). Running quickshell script: $(basename "$QUICKSHELL_SCRIPT")"
  fi
  bash "$QUICKSHELL_SCRIPT" 2>&1 | tee "$QUICKSHELL_LOG"
  quickshell_status=${PIPESTATUS[0]}
fi

if is_witty_installed; then
  installed_witty="$(get_witty_installed_version)"
  latest_witty="$(get_witty_latest_version)"
  if witty_needs_update; then
    if [ -n "$WITTY_SCRIPT" ]; then
      echo
      echo "Witty terminal update available (${installed_witty:-unknown} -> ${latest_witty:-latest}). Running witty terminal script: $(basename "$WITTY_SCRIPT")"
      bash "$WITTY_SCRIPT" --update 2>&1 | tee "$WITTY_LOG"
      witty_status=${PIPESTATUS[0]}
      witty_ran=1
    fi
  else
    echo
    echo "Witty terminal already up-to-date (${installed_witty:-unknown}). Skipping witty terminal script."
  fi
fi

if [ "$INCLUDE_PRE_CLEANUP" -eq 1 ] && [ -n "$PRE_CLEANUP_SCRIPT" ]; then
  echo
  echo "Running pre-cleanup script: $(basename "$PRE_CLEANUP_SCRIPT")"
  bash "$PRE_CLEANUP_SCRIPT" 2>&1 | tee "$PRE_CLEANUP_LOG"
  pre_cleanup_status=${PIPESTATUS[0]}
fi

if [ -n "$CHECK_SCRIPT" ]; then
  echo
  echo "Running final check: $(basename "$CHECK_SCRIPT")"
  bash "$CHECK_SCRIPT" 2>&1 | tee "$CHECK_LOG"
  check_status=${PIPESTATUS[0]}
fi

clean_dependencies_log="$(mktemp)"
clean_packages_log="$(mktemp)"
clean_yazi_log="$(mktemp)"
clean_luciole_log="$(mktemp)"
clean_hyprlauncher_log="$(mktemp)"
clean_swww_log="$(mktemp)"
clean_nwg_dock_log="$(mktemp)"
clean_waybar_log="$(mktemp)"
clean_quickshell_log="$(mktemp)"
clean_witty_log="$(mktemp)"
clean_check_log="$(mktemp)"
if [ -f "$DEPENDENCIES_LOG" ]; then
  strip_ansi < "$DEPENDENCIES_LOG" > "$clean_dependencies_log"
fi
if [ -f "$PACKAGES_LOG" ]; then
  strip_ansi < "$PACKAGES_LOG" > "$clean_packages_log"
fi
if [ -f "$YAZI_LOG" ]; then
  strip_ansi < "$YAZI_LOG" > "$clean_yazi_log"
fi
if [ -f "$LUCIOLE_LOG" ]; then
  strip_ansi < "$LUCIOLE_LOG" > "$clean_luciole_log"
fi
if [ -f "$HYPRLAUNCHER_LOG" ]; then
  strip_ansi < "$HYPRLAUNCHER_LOG" > "$clean_hyprlauncher_log"
fi
if [ -f "$SWWW_LOG" ]; then
  strip_ansi < "$SWWW_LOG" > "$clean_swww_log"
fi
if [ -f "$NWG_DOCK_LOG" ]; then
  strip_ansi < "$NWG_DOCK_LOG" > "$clean_nwg_dock_log"
fi
if [ -f "$WAYBAR_LOG" ]; then
  strip_ansi < "$WAYBAR_LOG" > "$clean_waybar_log"
fi
if [ -f "$QUICKSHELL_LOG" ]; then
  strip_ansi < "$QUICKSHELL_LOG" > "$clean_quickshell_log"
fi
if [ -f "$WITTY_LOG" ]; then
  strip_ansi < "$WITTY_LOG" > "$clean_witty_log"
fi
if [ -f "$CHECK_LOG" ]; then
  strip_ansi < "$CHECK_LOG" > "$clean_check_log"
fi

mapfile -t installed_pkgs < <(cat "$clean_packages_log" "$clean_yazi_log" "$clean_luciole_log" "$clean_hyprlauncher_log" "$clean_swww_log" "$clean_nwg_dock_log" "$clean_witty_log" 2>/dev/null | awk '/\[OK\] (Package |.*nwg-dock-hyprland)/{print $3}' | sort -u)
mapfile -t failed_pkgs < <(cat "$clean_packages_log" "$clean_yazi_log" "$clean_luciole_log" "$clean_hyprlauncher_log" "$clean_swww_log" "$clean_nwg_dock_log" "$clean_witty_log" 2>/dev/null | awk '/failed to install|Installation failed for/{print $2}' | sort -u)

latest_final_log="$(ls -t "$LOG_DIR"/00_CHECK-*_installed.log 2>/dev/null | head -n 1)"
missing_pkgs=()
if [ -n "$latest_final_log" ] && [ -f "$latest_final_log" ]; then
  # The log holds one missing package per line followed by a '[NOTE] Missing
  # packages logged at ...' trailer. Keep whole lines so multi-word entries such
  # as "waybar (source build)" are reported instead of being silently dropped.
  # Status lines the check also prints (the Hyprland source summary, the
  # Quickshell version note) are not package names.
  mapfile -t missing_pkgs < <(strip_ansi < "$latest_final_log" \
    | grep -vE '^\[(OK|NOTE|INFO|WARN|ERROR)\]' \
    | grep -v '^[[:space:]]*$')
fi

rm -f "$clean_dependencies_log" "$clean_packages_log" "$clean_yazi_log" "$clean_luciole_log" "$clean_hyprlauncher_log" "$clean_swww_log" "$clean_nwg_dock_log" "$clean_waybar_log" "$clean_quickshell_log" "$clean_witty_log" "$clean_check_log"

echo
echo "Summary"
echo "-------"
echo "Dependencies script: ${DEPENDENCIES_SCRIPT:-none}"
echo "Packages script: ${PACKAGES_SCRIPT:-none}"
if is_foot_installed; then
  echo "Foot terminal & themes: present"
else
  echo "Foot terminal & themes: missing"
fi
echo "Yazi script: ${YAZI_SCRIPT:-none}"
if ! command -v luciole >/dev/null 2>&1; then
  echo "Luciole script: ${LUCIOLE_SCRIPT:-none}"
else
  echo "Luciole script: ${LUCIOLE_SCRIPT:-none} (luciole present)"
fi
if ! command -v hyprlauncher >/dev/null 2>&1; then
  echo "hyprlauncher: missing (APT candidate check logged)"
else
  echo "hyprlauncher: present"
fi
if ! command -v awww >/dev/null 2>&1; then
  echo "SWWW/AWWW script: ${SWWW_SCRIPT:-none}"
else
  echo "SWWW/AWWW script: ${SWWW_SCRIPT:-none} (awww present)"
fi
if ! command -v nwg-dock-hyprland >/dev/null 2>&1; then
  echo "nwg-dock-hyprland script: ${NWG_DOCK_SCRIPT:-none}"
else
  echo "nwg-dock-hyprland script: ${NWG_DOCK_SCRIPT:-none} (nwg-dock-hyprland present)"
fi
if waybar_ok; then
  echo "Waybar script: ${WAYBAR_SCRIPT:-none} (installed version $(waybar_version) >= $WAYBAR_MIN_VERSION)"
else
  echo "Waybar script: ${WAYBAR_SCRIPT:-none}"
fi
if quickshell_ok; then
  echo "Quickshell script: ${QUICKSHELL_SCRIPT:-none} (installed version $(quickshell_version) >= $QS_MIN_VERSION)"
else
  echo "Quickshell script: ${QUICKSHELL_SCRIPT:-none}"
fi
if is_witty_installed; then
  local_witty_ver="$(get_witty_installed_version)"
  if [ "$witty_ran" -eq 1 ]; then
    echo "Witty terminal script: ${WITTY_SCRIPT:-none} (updated from ${local_witty_ver:-unknown} to ${latest_witty:-latest})"
    echo "Witty terminal exit status: $witty_status"
  else
    echo "Witty terminal: present and up-to-date (${local_witty_ver:-unknown})"
  fi
fi
if [ "$INCLUDE_PRE_CLEANUP" -eq 1 ]; then
  echo "Pre-cleanup script: ${PRE_CLEANUP_SCRIPT:-none}"
fi
echo "Final check script: ${CHECK_SCRIPT:-none}"
echo "Dependencies exit status: $dependencies_status"
echo "Packages exit status: $packages_status"
echo "Yazi exit status: $yazi_status"
echo "Luciole exit status: $luciole_status"
echo "hyprlauncher exit status: $hyprlauncher_status"
echo "SWWW/AWWW exit status: $swww_status"
echo "nwg-dock-hyprland exit status: $nwg_dock_status"
echo "Waybar exit status: $waybar_status"
echo "Quickshell exit status: $quickshell_status"
if is_witty_installed && [ "$witty_ran" -eq 1 ]; then
  echo "Witty terminal exit status: $witty_status"
fi
if [ "$INCLUDE_PRE_CLEANUP" -eq 1 ]; then
  echo "Pre-cleanup exit status: $pre_cleanup_status"
fi
echo "Check exit status: $check_status"
echo

if [ ${#installed_pkgs[@]} -gt 0 ]; then
  echo "Installed packages (${#installed_pkgs[@]}): ${installed_pkgs[*]}"
else
  echo "Installed packages: none detected"
fi

if [ ${#failed_pkgs[@]} -gt 0 ]; then
  echo "Failed installs (${#failed_pkgs[@]}): ${failed_pkgs[*]}"
else
  echo "Failed installs: none detected"
fi

# Where Hyprland came from, and whether the PPA covers this release. Both come
# from the shared helpers, so this summary cannot drift from the final check.
print_hyprland_state

if [ ${#missing_pkgs[@]} -gt 0 ]; then
  echo "Missing packages from final check (${#missing_pkgs[@]}): ${missing_pkgs[*]}"
else
  echo "Missing packages from final check: none detected"
fi

echo
overall_status=0
for st in "$dependencies_status" "$packages_status" "$yazi_status" "$luciole_status" \
  "$hyprlauncher_status" "$swww_status" "$nwg_dock_status" "$waybar_status" \
  "$quickshell_status" "$witty_status" "$pre_cleanup_status" "$check_status"; do
  [ "${st:-0}" -ne 0 ] && overall_status=1
done

if [ "$overall_status" -ne 0 ]; then
  echo "One or more steps failed. See the logs in $LOG_DIR and Install-Logs/failed-packages.txt."
else
  echo "All steps completed successfully."
fi

# Propagate the failure so callers/automation can detect a broken update
exit "$overall_status"
