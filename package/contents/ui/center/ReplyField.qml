import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import "../theme"
import "../controls"

// Inline reply inside a card: a rounded field and a send button.
// Enter sends, Esc cancels (and gives the keyboard back).
RowLayout {
    id: reply

    property string placeholder
    signal sent(string text)
    signal cancelled()

    function focusField() { field.forceActiveFocus() }

    spacing: Tokens.spacingSmall + 2

    QQC2.TextField {
        id: field
        Layout.fillWidth: true
        placeholderText: reply.placeholder || i18n("Reply…")
        font.pixelSize: Tokens.titleSize
        color: Tokens.textColor
        leftPadding: 12
        rightPadding: 12
        background: Rectangle {
            radius: height / 2
            color: Tokens.pillBg
            border.width: field.activeFocus ? 1.5 : 0
            border.color: Tokens.accentColor
        }
        onAccepted: if (text.trim().length > 0) reply.sent(text)
        Keys.onEscapePressed: reply.cancelled()
    }
    MouseArea {
        id: send
        implicitWidth: 28
        implicitHeight: 28
        enabled: field.text.trim().length > 0
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: reply.sent(field.text)
        Accessible.role: Accessible.Button
        Accessible.name: i18n("Send")
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: send.enabled ? Tokens.accentColor : Tokens.pillBg
            Behavior on color { ColorAnimation { duration: Tokens.fast } }
        }
        Glyph {
            anchors.centerIn: parent
            width: 14; height: 14
            name: "send"
            color: send.enabled ? "white" : Tokens.textSecondary
        }
    }
}
