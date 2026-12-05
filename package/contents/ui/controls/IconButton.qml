import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import "../theme"

// Round, borderless icon button with a hover circle.
MouseArea {
    id: button

    property string source
    property color color: Tokens.textSecondary
    property bool checked: false          // draws a filled circle (e.g. Do Not Disturb on)
    property color checkedColor: Tokens.dndColor
    property string toolTip
    property int iconSize: Tokens.iconSize

    implicitWidth: Tokens.iconButton
    implicitHeight: Tokens.iconButton
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    Accessible.role: Accessible.Button
    Accessible.name: toolTip

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: button.checked ? button.checkedColor : (button.containsMouse ? Tokens.pillBgHover : "transparent")
        Behavior on color { ColorAnimation { duration: Tokens.fast } }
    }

    Glyph {
        anchors.centerIn: parent
        width: button.iconSize
        height: width
        name: button.source
        color: button.checked ? "white" : button.color
        scale: button.pressed ? 0.88 : 1
        Behavior on scale { NumberAnimation { duration: Tokens.fast; easing.type: Easing.OutCubic } }
    }

    QQC2.ToolTip.visible: containsMouse && toolTip.length > 0
    QQC2.ToolTip.text: toolTip
    QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
}
