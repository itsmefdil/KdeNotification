#!/usr/bin/env bash
# Dev helper: render the Notification Center into a PNG and print QML warnings.
#   scripts/screenshot.sh            # center with sample notifications
#   scripts/screenshot.sh expanded   # the first stacked group expanded
#   scripts/screenshot.sh empty      # no notifications
#   scripts/screenshot.sh sound      # Settings → Sound, hosted in the sheet
#   scripts/screenshot.sh banners    # the banner stack (transparent PNG; see README for the backdrop)
#
# Runs the widget in plasmawindowed on a private session bus (scripts/private-bus.sh), so
# it becomes the notification server there and your real notifications are never
# touched. The sheet renders itself with grabToImage, so the image can never contain
# other windows. Hooks go into the *installed* copy only; a clean install is restored.
source "$(dirname "$0")/common.sh"
PAGE="${1:-center}"
mkdir -p "$PROJECT_DIR/build"
OUT="$PROJECT_DIR/build/shot-$PAGE.png"
LOG="$PROJECT_DIR/build/shot-$PAGE.log"
rm -f "$OUT"

"$PROJECT_DIR/scripts/install.sh" >/dev/null 2>&1
UI="$HOME/.local/share/plasma/plasmoids/$PLUGIN_ID/contents/ui"

PAGE="$PAGE" OUT="$OUT" SHOT_HEIGHT="${SHOT_HEIGHT:-0}" python3 - "$UI/main.qml" <<'PY'
import os, sys
path = sys.argv[1]
src = open(path).read()
page, out, h = os.environ["PAGE"], os.environ["OUT"], os.environ["SHOT_HEIGHT"]
timers = f'''
    Timer {{
        interval: 5000
        running: "{page}" === "banners"
        onTriggered: bannerLoader.item.contentItem.grabToImage(r => {{ r.saveToFile("{out}"); console.log("SHOT saved"); }})
    }}
    Timer {{
        interval: 5500
        running: "{page}" !== "banners"
        onTriggered: {{
            root.toggleCenter();
            const c = centerLoader.item.content;
            if ({h} > 0) c.height = {h};
            if ("{page}" === "sound") {{
                // The settings page, hosted inside the sheet just for the picture.
                const cmp = Qt.createComponent(Qt.resolvedUrl("config/ConfigSound.qml"));
                if (cmp.status === Component.Error) console.log(cmp.errorString());
                const pg = cmp.createObject(c, {{ width: c.width, height: c.height,
                    cfg_sounds: true, cfg_soundMode: "all", cfg_defaultSound: "message-new-instant",
                    cfg_criticalSound: "dialog-warning", cfg_soundWhileCenterOpen: false }});
                pg.z = 100;
            }}
            if ("{page}" === "expanded") {{
                const deck = service.rows.find(r => r.kind === "deck");
                if (deck) service.setExpanded(deck.groupKey, true);
            }}
            shotGrab.start();
        }}
    }}
    Timer {{
        id: shotGrab
        interval: 1200
        onTriggered: centerLoader.item.content.grabToImage(r => {{ r.saveToFile("{out}"); console.log("SHOT saved"); }})
    }}
'''
end = src.rstrip().rfind("}")
open(path, "w").write(src[:end] + timers + "}\n")
PY

SAMPLES=1
[ "$PAGE" = "empty" ] || [ "$PAGE" = "sound" ] && SAMPLES=0
"$PROJECT_DIR/scripts/private-bus.sh" bash -c "
    plasmawindowed '$PLUGIN_ID' >'$LOG' 2>&1 &
    PW=\$!
    sleep 3
    [ $SAMPLES = 1 ] && '$PROJECT_DIR/scripts/send-samples.sh'
    sleep 6
    kill \$PW; wait \$PW 2>/dev/null
    pkill -P \$\$ notify-send 2>/dev/null
" >/dev/null 2>&1 || true
"$PROJECT_DIR/scripts/install.sh" >/dev/null 2>&1   # restore clean install
grep -E "qml|rror|arning" "$LOG" | grep -vE "KPackageStructure|SHOT saved|portal|kactivities|globalaccel" || true
if [ ! -f "$OUT" ]; then
    echo "no screenshot produced, see $LOG" >&2
    exit 1
fi
echo "$OUT"
