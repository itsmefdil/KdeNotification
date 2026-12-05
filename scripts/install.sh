#!/usr/bin/env bash
# Install (or upgrade) the plasmoid into ~/.local/share/plasma/plasmoids.
source "$(dirname "$0")/common.sh"
if kpackagetool6 -t Plasma/Applet --show "$PLUGIN_ID" >/dev/null 2>&1; then
    kpackagetool6 -t Plasma/Applet --upgrade "$PACKAGE_DIR"
else
    kpackagetool6 -t Plasma/Applet --install "$PACKAGE_DIR"
fi
echo "Installed $PLUGIN_ID $PLUGIN_VERSION"
