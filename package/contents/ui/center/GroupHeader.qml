import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "../theme"
import "../controls"

// Title row above an expanded group: app name, "Show less", clear the group.
Item {
    id: header

    property string appName
    property string iconSource
    property int groupCount

    signal collapseRequested()
    signal clearRequested()

    implicitHeight: Tokens.headerBarHeight

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 2
        spacing: Tokens.spacing

        Kirigami.Icon {
            Layout.preferredWidth: 18
            Layout.preferredHeight: 18
            source: header.iconSource || "preferences-desktop-notification-bell"
        }
        Text {
            Layout.fillWidth: true
            text: header.appName
            color: Tokens.textColor
            font.pixelSize: Tokens.groupTitleSize
            font.weight: Font.Bold
            elide: Text.ElideRight
        }
        MouseArea {
            id: less
            implicitWidth: lessRow.implicitWidth + 20
            implicitHeight: 24
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: header.collapseRequested()
            Accessible.role: Accessible.Button
            Accessible.name: i18n("Show less")
            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: less.containsMouse ? Tokens.pillBgHover : Tokens.pillBg
                Behavior on color { ColorAnimation { duration: Tokens.fast } }
            }
            Row {
                id: lessRow
                anchors.centerIn: parent
                spacing: 4
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: i18n("Show less")
                    color: Tokens.textColor
                    font.pixelSize: Tokens.smallSize + 1
                    font.weight: Font.Medium
                }
                Glyph {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 11; height: 11
                    name: "chevron-up"
                    color: Tokens.textColor
                }
            }
        }
        MouseArea {
            id: clear
            implicitWidth: 24
            implicitHeight: 24
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: header.clearRequested()
            Accessible.role: Accessible.Button
            Accessible.name: i18n("Clear %1 notifications from %2", header.groupCount, header.appName)
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: clear.containsMouse ? Tokens.pillBgHover : Tokens.pillBg
                Behavior on color { ColorAnimation { duration: Tokens.fast } }
            }
            Glyph {
                anchors.centerIn: parent
                width: 12; height: 12
                name: "close"
                color: Tokens.textColor
            }
        }
    }
}
