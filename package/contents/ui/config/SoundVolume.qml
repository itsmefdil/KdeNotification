import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.volume as PA

// The system's "Notification Sounds" volume (plasma-pa's stream-restore entry
// "sink-input-by-media-role:event"): the same setting as System Settings → Sound and
// the volume widgets. Not a private volume; changes apply at once. Loaded through a
// Loader so the page still works where plasma-pa is missing.
RowLayout {
    id: row

    property var previewFn: null            // function(): plays the default sound
    readonly property var stream: {
        for (let i = 0; i < inst.count; ++i) {
            const o = inst.objectAt(i);
            if (o && o.model.Name === "sink-input-by-media-role:event")
                return o.model.PulseObject;
        }
        return null;
    }
    readonly property bool available: stream !== null

    spacing: 6

    PA.StreamRestoreModel { id: restore }
    Instantiator {
        id: inst
        model: restore
        delegate: QtObject { required property var model }
    }

    QQC2.ToolButton {
        icon.name: row.stream && row.stream.muted ? "audio-volume-muted" : "audio-volume-high"
        text: row.stream && row.stream.muted ? i18n("Unmute") : i18n("Mute")
        display: QQC2.AbstractButton.IconOnly
        enabled: row.available
        QQC2.ToolTip.text: text
        QQC2.ToolTip.visible: hovered
        onClicked: row.stream.muted = !row.stream.muted
    }
    QQC2.Slider {
        id: slider
        Layout.preferredWidth: Kirigami.Units.gridUnit * 12
        enabled: row.available && !row.stream.muted
        from: 0
        to: 100
        value: row.stream ? Math.round(row.stream.volume / PA.PulseAudio.NormalVolume * 100) : 0
        onMoved: {
            row.stream.volume = Math.round(Math.round(value) / 100 * PA.PulseAudio.NormalVolume);
            preview.restart();
        }
    }
    QQC2.Label {
        Layout.minimumWidth: Kirigami.Units.gridUnit * 2.5
        text: i18n("%1 %", Math.round(slider.value))
        font.features: { "tnum": 1 }
    }
    // Hear the new level once the slider rests.
    Timer {
        id: preview
        interval: 300
        onTriggered: if (row.previewFn) row.previewFn()
    }
}
