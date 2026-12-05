import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Dialogs as Dialogs
import "../service"

// A sound choice: theme sounds, the current custom file (if any), "Custom file…",
// and a ▶ button that plays the choice through the same path as real notifications.
RowLayout {
    id: picker

    property string value                  // theme sound name or absolute path
    property string fallback: "message-new-instant"
    property SoundPlayer player
    signal edited(string value)

    readonly property var labels: ({
        "message-new-instant": i18n("Message"),
        "message-highlight": i18n("Highlight"),
        "bell": i18n("Bell"),
        "dialog-information": i18n("Information"),
        "outcome-success": i18n("Success"),
        "dialog-warning": i18n("Warning"),
        "dialog-error": i18n("Error")
    })
    readonly property bool isFile: value.startsWith("/")
    readonly property var entries: {
        const out = player.themeSounds.map(s => ({ text: labels[s[0]] || s[1], value: s[0] }));
        if (isFile)
            out.push({ text: value.split("/").pop(), value: value });
        out.push({ text: i18n("Custom File…"), value: "" });
        return out;
    }

    spacing: 6

    QQC2.ComboBox {
        id: combo
        Layout.preferredWidth: 220
        model: picker.entries
        textRole: "text"
        valueRole: "value"
        currentIndex: Math.max(0, picker.entries.findIndex(e => e.value === picker.value))
        onActivated: index => {
            const v = picker.entries[index].value;
            if (v === "") {
                fileDialog.open();
                currentIndex = Qt.binding(() => Math.max(0, picker.entries.findIndex(e => e.value === picker.value)));
            } else {
                picker.edited(v);
                picker.player.play(v, picker.fallback);
            }
        }
    }
    QQC2.Button {
        icon.name: "media-playback-start"
        display: QQC2.AbstractButton.IconOnly
        text: i18n("Play")
        QQC2.ToolTip.text: text
        QQC2.ToolTip.visible: hovered
        onClicked: picker.player.play(picker.value, picker.fallback)
    }

    Dialogs.FileDialog {
        id: fileDialog
        title: i18n("Choose a Sound")
        nameFilters: [i18n("Sound files (*.oga *.ogg *.wav *.flac *.mp3)")]
        onAccepted: {
            const url = String(selectedFile);
            const path = url.startsWith("file://") ? decodeURIComponent(url.slice(7)) : url;
            picker.edited(path);
            picker.player.play(path, picker.fallback);
        }
    }
}
