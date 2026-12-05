import QtQuick
import "../theme"

// Link-style button: optional icon plus text, in the accent (or given) color.
MouseArea {
    id: button

    property string text
    property string icon
    property color color: Tokens.accentColor   // base color; drawn through Tokens.readable()
    property bool bold: false

    implicitWidth: row.implicitWidth + 8
    implicitHeight: Tokens.headerBarHeight
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    Accessible.role: Accessible.Button
    Accessible.name: text

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        x: 4
        spacing: 6
        opacity: button.pressed ? 0.55 : (button.containsMouse ? 0.85 : 1)

        Glyph {
            visible: button.icon.length > 0
            anchors.verticalCenter: parent.verticalCenter
            width: Tokens.iconSize + 2
            height: width
            name: button.icon
            color: Tokens.readable(button.color)
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: button.text
            color: Tokens.readable(button.color)
            font.pixelSize: Tokens.titleSize
            font.weight: button.bold ? Font.DemiBold : Font.Normal
        }
    }
}
