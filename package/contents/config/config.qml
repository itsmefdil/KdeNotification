import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("General")
        icon: "preferences-desktop-notification-bell"
        source: "config/ConfigGeneral.qml"
    }
    ConfigCategory {
        name: i18n("Sound")
        icon: "audio-volume-high"
        source: "config/ConfigSound.qml"
    }
}
