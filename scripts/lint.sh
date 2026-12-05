#!/usr/bin/env bash
# Static check of all QML files with qmllint.
source "$(dirname "$0")/common.sh"
QMLLINT="$(command -v qmllint || echo /usr/lib/qt6/bin/qmllint)"
find "$PACKAGE_DIR" -name '*.qml' -print0 | xargs -0 "$QMLLINT" "$@"
