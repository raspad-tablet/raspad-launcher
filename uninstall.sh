#!/bin/sh
# Removes what install.sh installed. The configuration in ~/.config/raspad-launcher is kept.
set -eu
PREFIX="${PREFIX:-$HOME/.local}"
rm -f "$PREFIX/bin/raspad-launcher" "$PREFIX/bin/raspad-launcher-helper" \
      "$PREFIX/share/applications/raspad-launcher.desktop" \
      "$PREFIX/share/icons/hicolor/48x48/apps/raspad-launcher.png"
echo "Removed from $PREFIX. Remember to take \"raspad-launcher\" out of the panel's launchers= line."
