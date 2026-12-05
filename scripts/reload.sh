#!/usr/bin/env bash
# Install, then restart plasmashell so the panel picks up the new code.
source "$(dirname "$0")/common.sh"
"$PROJECT_DIR/scripts/install.sh"
if systemctl --user is-active --quiet plasma-plasmashell.service; then
    systemctl --user restart plasma-plasmashell.service
else
    kquitapp6 plasmashell || true
    (kstart plasmashell >/dev/null 2>&1 &)
fi
echo "plasmashell restarted"
