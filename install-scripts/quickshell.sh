#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# 💫 https://github.com/LinuxBeginnings 💫 #
# Quickshell (QtQuick-based shell toolkit) - Ubuntu 26.04 builder

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Source the global functions script (provides REPO_ROOT/BUILD_SRC)
if ! source "$(dirname "$(readlink -f "$0")")/Global_functions.sh"; then
    echo "Failed to source Global_functions.sh"
    exit 1
fi
# Shared version contract (QS_MIN_VERSION, quickshell_* helpers)
if ! source "$SCRIPT_DIR/Global_versions.sh"; then
    echo "Failed to source Global_versions.sh"
    exit 1
fi
# Operate from repo root for apt/logging; sources will clone under $BUILD_SRC
cd "$REPO_ROOT" || {
    echo "${ERROR} Failed to change directory to $REPO_ROOT"
    exit 1
}

# Prefer /usr/local for pkg-config and CMake (for locally built libs like Breakpad)
export PKG_CONFIG_PATH="/usr/local/lib/pkgconfig:/usr/local/share/pkgconfig:${PKG_CONFIG_PATH:-}"
export CMAKE_PREFIX_PATH="/usr/local:${CMAKE_PREFIX_PATH:-}"

# Ensure logs dir exists at repo root (provided by Global_functions)
mkdir -p "$REPO_ROOT/Install-Logs"

LOG="$REPO_ROOT/Install-Logs/install-$(date +%d-%H%M%S)_quickshell.log"
MLOG="$REPO_ROOT/Install-Logs/install-$(date +%d-%H%M%S)_quickshell_build.log"

note() { echo -e "${NOTE} $*" | tee -a "$LOG"; }
info() { echo -e "${INFO} $*" | tee -a "$LOG"; }

# Skip the (long) build when a working install already satisfies the minimum.
# A binary that fails to report its version is rebuilt, since a Qt upgrade can
# break a source build even when its version string looks fine.
QS_BIN="$(quickshell_bin || true)"
QS_INSTALLED_VERSION="$(quickshell_version)"

if [ -n "$QS_INSTALLED_VERSION" ] && version_ge "$QS_INSTALLED_VERSION" "$QS_MIN_VERSION"; then
    echo "${OK} Quickshell ${QS_INSTALLED_VERSION} already installed at $QS_BIN (>= ${QS_MIN_VERSION}). Skipping build." | tee -a "$LOG"
    exit 0
fi

if [ -n "$QS_INSTALLED_VERSION" ]; then
    note "Quickshell ${QS_INSTALLED_VERSION} found at $QS_BIN; rebuilding to meet >= ${QS_MIN_VERSION}."
elif [ -n "$QS_BIN" ]; then
    note "Quickshell at $QS_BIN did not report a version (broken install?); rebuilding."
fi

# Refresh sudo credentials only when a password is really needed. `sudo -v`
# prompts for a password unless every rule for the user is NOPASSWD (the
# default %sudo rule is not), even when the commands below are NOPASSWD.
# Try sudo non-interactively first so NOPASSWD setups never stop for a prompt.
if command -v sudo >/dev/null 2>&1; then
    if ! sudo -n true 2>/dev/null && ! sudo -n apt-get --version >/dev/null 2>&1; then
        if [ -t 0 ] || [ -r /dev/tty ]; then
            sudo -v 2>/dev/null || true
        fi
    fi
fi

# Build-time and runtime deps per upstream BUILD.md (Qt 6.6+)
# Some may already be present from 00-dependencies.sh
DEPS=(
    build-essential
    git
    autoconf
    automake
    libtool
    zlib1g-dev
    libcurl4-openssl-dev
    cmake
    ninja-build
    pkg-config
    spirv-tools
    qt6-base-dev
    qt6-declarative-dev
    qt6-shadertools-dev
    qt6-tools-dev
    qt6-tools-dev-tools
    qt6-declarative-private-dev
    # Wayland + protocols
    libwayland-dev
    wayland-protocols
    # Screencopy/GBM/DRM
    libdrm-dev
    libgbm-dev
    # Optional integrations enabled by default
    libpipewire-0.3-dev
    libpam0g-dev
    libglib2.0-dev
    libpolkit-gobject-1-dev
    libpolkit-agent-1-dev
    libjemalloc-dev
    libunwind-dev
    # X11 (optional but harmless)
    libxcb1-dev
    # SVG support (package name differs across releases; try both)
    qt6-svg-dev
    libqt6svg6-dev
    # Third-party libs used by Quickshell
    libcli11-dev
    # Qt Quick runtime QML modules required at runtime (RectangularShadow, etc.)
    qml6-module-qtquick-effects
    qml6-module-qtquick-shapes
    qml6-module-qtquick-controls
    qml6-module-qtquick-layouts
    qml6-module-qt5compat-graphicaleffects
)

printf "\n%s - Installing ${SKY_BLUE}Quickshell build dependencies${RESET}....\n" "${NOTE}"
# Single apt transaction for speed and robustness
sudo apt update 2>&1 | tee -a "$LOG"
if ! sudo apt install -y "${DEPS[@]}" 2>&1 | tee -a "$LOG"; then
    echo "${ERROR} apt failed when installing Quickshell build dependencies." | tee -a "$LOG"
    exit 1
fi

# Validate critical tools
for bin in cmake ninja pkg-config; do
    if ! command -v "$bin" >/dev/null 2>&1; then
        echo "${ERROR} Required tool '$bin' not found after apt install." | tee -a "$LOG"
        exit 1
    fi
done

# Build Google Breakpad from source if pkg-config 'breakpad' is missing
if ! pkg-config --exists breakpad; then
  note "Building Google Breakpad from source..."
  BP_DIR="$BUILD_SRC/.thirdparty/breakpad"
  rm -rf "$BP_DIR"
  mkdir -p "$BP_DIR"
  (
    set -Eeuo pipefail
    cd "$BP_DIR"
    # Clone Breakpad into the root of BP_DIR (expected layout: ./src)
    git clone --depth=1 https://chromium.googlesource.com/breakpad/breakpad . 2>&1 | tee -a "$MLOG"
    # lss must live at src/third_party/lss relative to Breakpad root
    git clone --depth=1 https://chromium.googlesource.com/linux-syscall-support src/third_party/lss 2>&1 | tee -a "$MLOG" || true
    # Autotools bootstrap if needed (at Breakpad root)
    if [ ! -x ./configure ]; then
      autoreconf -fi 2>&1 | tee -a "$MLOG"
    fi
    ./configure --prefix=/usr/local 2>&1 | tee -a "$MLOG"
    make -j "$(nproc 2>/dev/null || getconf _NPROCESSORS_ONLN)" 2>&1 | tee -a "$MLOG"
    sudo make install 2>&1 | tee -a "$MLOG"
  ) || { echo "${ERROR} Breakpad build failed." | tee -a "$LOG"; exit 1; }

    # Provide pkg-config file if upstream didn't install one under the name 'breakpad'
    if ! pkg-config --exists breakpad; then
        if pkg-config --exists breakpad-client; then
            sudo mkdir -p /usr/local/lib/pkgconfig
            sudo ln -sf /usr/local/lib/pkgconfig/breakpad-client.pc /usr/local/lib/pkgconfig/breakpad.pc
        elif [ -f /usr/local/lib/libbreakpad_client.a ] || [ -f /usr/local/lib/libbreakpad_client.so ]; then
            TMP_PC="/tmp/breakpad.pc.$$"
            cat >"$TMP_PC" <<'PCEOF'
prefix=/usr/local
exec_prefix=${prefix}
includedir=${prefix}/include
libdir=${exec_prefix}/lib
Name: breakpad
Description: Google Breakpad client library
Version: 0
Libs: -L${libdir} -lbreakpad_client
Cflags: -I${includedir}
PCEOF
            sudo mkdir -p /usr/local/lib/pkgconfig
            sudo mv "$TMP_PC" /usr/local/lib/pkgconfig/breakpad.pc
        fi
    fi

    if ! pkg-config --exists breakpad; then
        echo "${ERROR} breakpad pkg-config entry not found after installation." | tee -a "$LOG"
        exit 1
    fi
fi

# Build cpptrace from source if CMake package is missing
if ! cmake --find-package -DNAME=cpptrace -DCOMPILER_ID=GNU -DLANGUAGE=CXX -DMODE=EXIST >/dev/null 2>&1; then
  note "Building cpptrace from source..."
  CP_DIR="$BUILD_SRC/.thirdparty/cpptrace"
  rm -rf "$CP_DIR"
  mkdir -p "$CP_DIR"
  (
    set -Eeuo pipefail
    git clone --depth=1 https://github.com/jeremy-rifkin/cpptrace.git "$CP_DIR" 2>&1 | tee -a "$MLOG"
    cmake -S "$CP_DIR" -B "$CP_DIR/build" \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DCPPTRACE_UNWIND_WITH_LIBUNWIND=ON \
      -DCPPTRACE_BUILD_TESTING=OFF \
      -DCPPTRACE_BUILD_EXAMPLES=OFF \
      -DCPPTRACE_BUILD_BENCHMARKS=OFF 2>&1 | tee -a "$MLOG"
    cmake --build "$CP_DIR/build" 2>&1 | tee -a "$MLOG"
    sudo cmake --install "$CP_DIR/build" 2>&1 | tee -a "$MLOG"
  ) || { echo "${ERROR} cpptrace build failed." | tee -a "$LOG"; exit 1; }
fi

# Clone source (prefer upstream forgejo; mirror available at github:quickshell-mirror/quickshell)
SRC_DIR="$BUILD_SRC/quickshell-src"
if [ -d "$SRC_DIR" ]; then
    note "Removing existing $SRC_DIR"
    rm -rf "$SRC_DIR"
fi

note "Cloning Quickshell source..."
if git clone --depth=1 https://git.outfoxxed.me/quickshell/quickshell "$SRC_DIR" 2>&1 | tee -a "$LOG"; then
    cd "$SRC_DIR"
else
    echo "${ERROR} Failed to clone Quickshell repo" | tee -a "$LOG"
    exit 1
fi

# Configure with Ninja; enable RelWithDebInfo, leave features ON (deps installed above)
CMAKE_FLAGS=(
    -GNinja
    -B build
    -DCMAKE_BUILD_TYPE=RelWithDebInfo
    -DDISTRIBUTOR="Ubuntu-Hyprland installer"
    -DVENDOR_CPPTRACE=ON
)

note "Configuring Quickshell (CMake)..."
# Use explicit source/build dirs and preserve cmake exit code with pipefail
if ! cmake -S . -B build "${CMAKE_FLAGS[@]}" 2>&1 | tee -a "$MLOG"; then
    echo "${ERROR} CMake configure failed. See log: $MLOG" | tee -a "$LOG"
    exit 1
fi

# Ensure build files exist before invoking ninja
if [ ! -f build/build.ninja ]; then
    echo "${ERROR} build/build.ninja not generated; aborting build." | tee -a "$LOG"
    exit 1
fi

note "Building Quickshell (Ninja)..."
if ! cmake --build build 2>&1 | tee -a "$MLOG"; then
    echo "${ERROR} Build failed. See log: $MLOG" | tee -a "$LOG"
    exit 1
fi

note "Installing Quickshell..."
if ! sudo cmake --install build 2>&1 | tee -a "$MLOG"; then
    echo "${ERROR} Installation failed. See log: $MLOG" | tee -a "$LOG"
    exit 1
fi

# Confirm the installed build satisfies the required minimum version
QS_BIN="$(quickshell_bin || true)"
QS_INSTALLED_VERSION="$(quickshell_version)"
if [ -z "$QS_INSTALLED_VERSION" ]; then
    echo "${ERROR} Quickshell installed but 'quickshell -V' reported no version (${QS_BIN:-not found})." | tee -a "$LOG"
    exit 1
fi
if ! version_ge "$QS_INSTALLED_VERSION" "$QS_MIN_VERSION"; then
    echo "${ERROR} Quickshell ${QS_INSTALLED_VERSION} is older than the required ${QS_MIN_VERSION}." | tee -a "$LOG"
    exit 1
fi
echo "${OK} Quickshell ${QS_INSTALLED_VERSION} installed successfully (>= ${QS_MIN_VERSION})." | tee -a "$MLOG"

# Build logs already written to $PARENT_DIR/Install-Logs
# Keep source directory for reference in case user wants to rebuild later

printf "\n%.0s" {1..1}
