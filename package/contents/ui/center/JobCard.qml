import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "../theme"
import "../controls"

// A running job (file copy, download): progress bar, pause / resume, cancel.
Kirigami.ShadowedRectangle {
    id: job

    property string appName
    property string summary
    property string body
    property string iconSource
    property int percentage
    property bool suspended
    property bool suspendable
    property bool killable
    property bool banner: false

    signal suspendRequested()
    signal resumeRequested()
    signal killRequested()

    implicitHeight: content.implicitHeight + Tokens.cardPadding * 2
    radius: Tokens.radiusCard
    color: banner ? Tokens.bannerBg : Tokens.cardBg
    border.width: 1
    border.color: banner ? Tokens.bannerBorder : Tokens.cardBorder
    shadow.size: banner ? Tokens.bannerShadow : 0
    shadow.yOffset: banner ? 4 : 0
    shadow.color: Tokens.bannerShadowColor

    RowLayout {
        id: content
        x: Tokens.cardPadding
        y: Tokens.cardPadding
        width: parent.width - Tokens.cardPadding * 2
        spacing: Tokens.cardPadding - 2

        Kirigami.Icon {
            Layout.alignment: Qt.AlignTop
            Layout.preferredWidth: Tokens.appIconSize
            Layout.preferredHeight: Tokens.appIconSize
            source: job.iconSource || "dialog-information"
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3

            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: job.appName
                    color: Tokens.textSecondary
                    font.pixelSize: Tokens.smallSize
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Text {
                    text: job.suspended ? i18n("Paused") : i18n("%1 %", job.percentage)
                    color: Tokens.textSecondary
                    font.pixelSize: Tokens.smallSize
                    font.features: { "tnum": 1 }
                }
            }
            Text {
                Layout.fillWidth: true
                text: job.summary
                color: Tokens.textColor
                font.pixelSize: Tokens.titleSize
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: job.body
                color: Tokens.textSecondary
                font.pixelSize: Tokens.smallSize
                elide: Text.ElideMiddle
                textFormat: Text.StyledText
                linkColor: Tokens.actionColor
                onLinkActivated: link => Qt.openUrlExternally(link)
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 4
                Layout.preferredHeight: Tokens.progressHeight
                radius: height / 2
                color: Tokens.pillBg
                Rectangle {
                    width: parent.width * Math.max(0, Math.min(100, job.percentage)) / 100
                    height: parent.height
                    radius: height / 2
                    color: job.suspended ? Tokens.textSecondary : Tokens.accentColor
                    Behavior on width { NumberAnimation { duration: Tokens.normal; easing.type: Easing.OutCubic } }
                }
            }
        }

        IconButton {
            Layout.alignment: Qt.AlignVCenter
            visible: job.suspendable
            source: job.suspended ? "play" : "pause"
            iconSize: 12
            toolTip: job.suspended ? i18n("Resume") : i18n("Pause")
            onClicked: job.suspended ? job.resumeRequested() : job.suspendRequested()
        }
        IconButton {
            Layout.alignment: Qt.AlignVCenter
            visible: job.killable
            source: "close"
            iconSize: 14
            toolTip: i18n("Cancel")
            onClicked: job.killRequested()
        }
    }
}
