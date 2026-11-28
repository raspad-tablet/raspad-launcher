#!/bin/sh
# Builds RasPad Launcher and installs it for the current user (in ~/.local, no root needed
# apart from the build dependencies). It does not touch the panel: it tells how to add the button.
#   ./install.sh            build and install
#   ./install.sh --deps     install the build and run time packages first (Debian 13 / Raspberry Pi OS Trixie)
set -eu
cd "$(dirname "$0")"
PREFIX="${PREFIX:-$HOME/.local}"

if [ "${1:-}" = "--deps" ]; then
    sudo apt-get install -y cmake g++ qt6-base-dev qt6-declarative-dev qt6-tools-dev qt6-l10n-tools \
        qt6-wayland qt6-svg-plugins qml6-module-qtquick qml6-module-qtquick-controls \
        qml6-module-qtquick-window qml6-module-qtquick-templates qml6-module-qtqml-workerscript
fi

cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$PREFIX"
cmake --build build -j"$(nproc)"
cmake --install build

CONF="${XDG_CONFIG_HOME:-$HOME/.config}/raspad-launcher/launcher.conf"
if [ ! -e "$CONF" ]; then
    mkdir -p "$(dirname "$CONF")"
    cp packaging/launcher.conf.example "$CONF"
fi
update-desktop-database "$PREFIX/share/applications" 2>/dev/null || true

cat <<MSG

Installed in $PREFIX (configuration: $CONF).
Try it:            $PREFIX/bin/raspad-launcher
Panel button:      add "raspad-launcher" to the launchers= line of
                   ~/.config/wf-panel-pi/wf-panel-pi.ini  (wf-panel-pi, Raspberry Pi OS with labwc)
The panel button uses absolute paths: $PREFIX/bin need not be in the PATH.
MSG
