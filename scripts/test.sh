#!/usr/bin/env bash
# Unit tests for the pure logic (grouping, sections, relative time, sound rules), run headless with qmltestrunner.
# No D-Bus or notification server is touched.
source "$(dirname "$0")/common.sh"
RUNNER="$(command -v qmltestrunner || echo /usr/lib/qt6/bin/qmltestrunner)"
QT_QPA_PLATFORM=offscreen exec "$RUNNER" -input "$PROJECT_DIR/tests" "$@"
