#!/usr/bin/env bash
# Open the plasmoid in its own window, without touching the panel.
# Uses plasmoidviewer (package: plasma-sdk) when available, else plasmawindowed.
source "$(dirname "$0")/common.sh"
if command -v plasmoidviewer >/dev/null; then
    exec plasmoidviewer -a "$PACKAGE_DIR" "$@"
fi
"$PROJECT_DIR/scripts/install.sh" >/dev/null
exec plasmawindowed "$PLUGIN_ID" "$@"
