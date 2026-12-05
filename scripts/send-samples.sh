#!/usr/bin/env bash
# Send sample notifications to whoever owns org.freedesktop.Notifications on the
# current session bus. Notifications with actions are closed by the server when
# the sender exits, so those senders stay alive (notify-send --wait, in the background).
#   scripts/send-samples.sh            # the full set
#   scripts/send-samples.sh burst      # 6 at once
set -u
DIR="$(cd "$(dirname "$0")" && pwd)"
AVATAR="$DIR/../tests/data/avatar.png"
case "${1:-all}" in
burst)
    for i in 1 2 3 4 5 6; do notify-send -a "Burst" "Burst $i" "Body $i"; sleep 0.1; done
    ;;
*)
    # Desktop entries matter: Plasma's "Other applications" rule (apps without one)
    # may keep notifications out of the history. These are common, already-known apps.
    E() { echo "string:desktop-entry:$1"; }
    notify-send -a "Todoist" -i todoist -h "$(E todoist_todoist)" "Review PR #42" "Due today at 15:00"
    sleep 0.3
    notify-send -a "Discord" -i discord -h "$(E discord)" "Budi mentioned you" "@ana the build is green again"
    sleep 0.3
    notify-send -a "Slack" -i slack -h "$(E slack)" "#design" "Ana: the first mock is up"
    sleep 0.3
    notify-send -a "Slack" -i slack -h "$(E slack)" "#design" "Budi: love the stacked cards"
    sleep 0.3
    notify-send -a "Firefox" -i firefox -h "$(E firefox_firefox)" -A default=Open -A folder="Show in Folder" -t 0 --wait \
        "Download complete" "report-q4.pdf — 2.4 MB" >/dev/null &
    sleep 0.3
    notify-send -a "Telegram" -i telegram -h "$(E org.telegram.desktop._7eab5b99b66694ef59f966665ef6c0f9)" \
        -h "string:image-path:$AVATAR" -A inline-reply=Reply -A default=Open \
        -t 0 --wait "Ana" "Can you send me the file before the meeting?" >/dev/null &
    sleep 0.3
    notify-send -a "Slack" -i slack -h "$(E slack)" -u critical "#incidents" "API latency above 2 s for 5 minutes"
    ;;
esac
