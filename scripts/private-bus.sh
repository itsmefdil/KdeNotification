#!/usr/bin/env bash
# Run a command on a private D-Bus session (dbus-run-session), then stop every
# process still attached to that bus. Daemons it auto-starts (portals,
# kactivitymanagerd, ksecretd, …) would otherwise outlive it, hold its output open
# and pile up across test runs. Only processes whose DBUS_SESSION_BUS_ADDRESS is
# that private bus are touched: your real session's daemons never are.
#   scripts/private-bus.sh bash -c '…'
set -u
if [[ -z "${PRIVATE_BUS_INNER:-}" ]]; then
    exec env PRIVATE_BUS_INNER=1 dbus-run-session -- "$0" "$@"
fi
BUS="$DBUS_SESSION_BUS_ADDRESS"
cleanup() {
    for p in /proc/[0-9]*; do
        pid="${p#/proc/}"
        [ "$pid" = "$$" ] && continue
        [ -O "$p" ] || continue
        if tr '\0' '\n' < "$p/environ" 2>/dev/null | grep -qxF "DBUS_SESSION_BUS_ADDRESS=$BUS"; then
            kill "$pid" 2>/dev/null
        fi
    done
}
trap cleanup EXIT
"$@"
