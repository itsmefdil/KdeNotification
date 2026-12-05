import QtQuick
import org.kde.plasma.plasma5support as P5Support

// Plays a notification sound that the app did not ask for (DESIGN §8.1): a sound
// name from the sound theme, or an absolute file path.
//
// It runs `pw-play --media-role Notification` (fallback: `paplay` with media.role
// event) through Plasma's "executable" engine. Both land on the same
// "sink-input-by-media-role:event" stream as Plasma's own libcanberra sounds, so the
// system's "Notification Sounds" volume controls every notification sound.
// (QtMultimedia's SoundEffect can't set the media role.)
P5Support.DataSource {
    id: player

    engine: "executable"

    // The choices offered in the settings: [name, label]. Labels are translated there.
    readonly property var themeSounds: [
        ["message-new-instant", "Message"],
        ["message-highlight", "Highlight"],
        ["bell", "Bell"],
        ["dialog-information", "Information"],
        ["outcome-success", "Success"],
        ["dialog-warning", "Warning"],
        ["dialog-error", "Error"]
    ]

    property int _serial: 0

    function _quote(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }

    // Shell that finds the file for `sound` and plays it. A name is looked up in the
    // theme from kdeglobals [Sounds] Theme (default ocean), then freedesktop, in
    // ~/.local/share/sounds and /usr/share/sounds; a missing custom file falls back
    // to `fallback`.
    function command(sound, fallback) {
        const s = String(sound || "");
        const fb = String(fallback || "message-new-instant");
        const nameOk = n => /^[A-Za-z0-9._-]+$/.test(n);
        const lookup = 'for t in "$(kreadconfig6 --file kdeglobals --group Sounds --key Theme 2>/dev/null)" ocean freedesktop; do '
            + 'for d in "$HOME/.local/share/sounds" /usr/share/sounds; do '
            + 'for e in oga ogg wav; do [ -n "$t" ] && [ -f "$d/$t/stereo/$n.$e" ] && { f="$d/$t/stereo/$n.$e"; break 3; }; '
            + 'done; done; done; ';
        let cmd = "f=; ";
        if (s.startsWith("/"))
            cmd += "[ -f " + _quote(s) + " ] && f=" + _quote(s) + "; ";
        else if (nameOk(s))
            cmd += "n=" + s + "; " + lookup;
        if (nameOk(fb))
            cmd += '[ -z "$f" ] && { n=' + fb + "; " + lookup + "}; ";
        cmd += '[ -n "$f" ] || exit 1; '
            + 'if command -v pw-play >/dev/null; then pw-play --media-role Notification "$f"; '
            + 'else paplay --property=media.role=event "$f"; fi';
        return cmd;
    }

    function play(sound, fallback) {
        // The engine runs each distinct command once at a time: a serial keeps two
        // quick sounds apart.
        connectSource(command(sound, fallback) + " # " + (++_serial));
    }

    onNewData: (source, data) => {
        disconnectSource(source);
        if (data["exit code"] !== 0)
            console.warn("KdeNotification: could not play sound:", (data["stderr"] || "").trim() || "no file");
    }
}
