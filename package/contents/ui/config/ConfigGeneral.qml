import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_centerWidth: widthSlider.value
    property alias cfg_animations: animationsBox.checked
    property alias cfg_groupByApp: groupBox.checked
    property alias cfg_showUnreadDot: dotBox.checked
    property alias cfg_maxBanners: maxSpin.value
    property string cfg_bannerScreen

    Kirigami.FormLayout {
        RowLayout {
            Kirigami.FormData.label: i18n("Notification Center width:")
            QQC2.Slider {
                id: widthSlider
                from: 320
                to: 560
                stepSize: 10
                snapMode: QQC2.Slider.SnapAlways
                Layout.preferredWidth: Kirigami.Units.gridUnit * 14
            }
            QQC2.Label { text: i18n("%1 px", widthSlider.value) }
        }
        QQC2.SpinBox {
            id: maxSpin
            Kirigami.FormData.label: i18n("Banners at once:")
            from: 1
            to: 5
        }
        QQC2.RadioButton {
            Kirigami.FormData.label: i18n("Show banners on:")
            text: i18n("The screen of this panel")
            checked: cfg_bannerScreen !== "active"
            onToggled: if (checked) cfg_bannerScreen = "panel"
        }
        QQC2.RadioButton {
            text: i18n("The screen with the active window")
            checked: cfg_bannerScreen === "active"
            onToggled: if (checked) cfg_bannerScreen = "active"
        }
        QQC2.CheckBox {
            id: groupBox
            Kirigami.FormData.label: i18n("List:")
            text: i18n("Stack notifications from the same application")
        }
        QQC2.CheckBox {
            id: animationsBox
            Kirigami.FormData.label: i18n("Motion:")
            text: i18n("Slide the Notification Center in and out")
        }
        QQC2.CheckBox {
            id: dotBox
            Kirigami.FormData.label: i18n("Panel icon:")
            text: i18n("Show a dot for unread notifications")
        }
        Item { Kirigami.FormData.isSection: true }
        QQC2.Button {
            Kirigami.FormData.label: i18n("Per-application rules:")
            text: i18n("Open Notification Settings…")
            icon.name: "configure"
            onClicked: Qt.openUrlExternally("systemsettings://kcm_notifications")
        }
    }
}
