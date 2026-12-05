import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "../service"

// Settings → Sound (DESIGN §8.1).
KCM.SimpleKCM {
    id: page

    property alias cfg_sounds: enabledBox.checked
    property string cfg_soundMode
    property string cfg_defaultSound
    property string cfg_criticalSound
    property alias cfg_soundWhileCenterOpen: centerBox.checked

    SoundPlayer { id: player }

    Kirigami.FormLayout {
        QQC2.Switch {
            id: enabledBox
            Kirigami.FormData.label: i18n("Notification sounds:")
            text: checked ? i18n("On") : i18n("Off")
        }

        QQC2.RadioButton {
            Kirigami.FormData.label: i18n("Play a sound for:")
            enabled: enabledBox.checked
            text: i18n("Only notifications that ask for one")
            checked: page.cfg_soundMode !== "all"
            onToggled: if (checked) page.cfg_soundMode = "app"
        }
        QQC2.RadioButton {
            enabled: enabledBox.checked
            text: i18n("Every notification (like macOS)")
            checked: page.cfg_soundMode === "all"
            onToggled: if (checked) page.cfg_soundMode = "all"
        }

        SoundPicker {
            Kirigami.FormData.label: i18n("Default sound:")
            enabled: enabledBox.checked && page.cfg_soundMode === "all"
            player: player
            value: page.cfg_defaultSound
            onEdited: v => page.cfg_defaultSound = v
        }
        SoundPicker {
            Kirigami.FormData.label: i18n("Critical sound:")
            enabled: enabledBox.checked && page.cfg_soundMode === "all"
            player: player
            fallback: "dialog-warning"
            value: page.cfg_criticalSound
            onEdited: v => page.cfg_criticalSound = v
        }
        QQC2.Label {
            visible: page.cfg_soundMode === "all"
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
            opacity: 0.7
            text: i18n("Used when a notification brings no sound of its own. An application's own sound always wins.")
        }

        Item { Kirigami.FormData.isSection: true }

        Loader {
            id: volumeLoader
            Kirigami.FormData.label: i18n("Volume:")
            source: "SoundVolume.qml"
            onLoaded: item.previewFn = () => player.play(page.cfg_defaultSound, "message-new-instant")
        }
        QQC2.Button {
            Kirigami.FormData.label: volumeLoader.status === Loader.Error ? i18n("Volume:") : ""
            visible: volumeLoader.status === Loader.Error
            text: i18n("Open Sound Settings…")
            icon.name: "audio-volume-high"
            onClicked: Qt.openUrlExternally("systemsettings://kcm_pulseaudio")
        }
        QQC2.Label {
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
            opacity: 0.7
            text: i18n("Shared with System Settings → Sound → “Notification Sounds”. Changes apply at once.")
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox {
            id: centerBox
            Kirigami.FormData.label: i18n("While open:")
            enabled: enabledBox.checked
            text: i18n("Also play sounds while the Notification Center is open")
        }
    }
}
