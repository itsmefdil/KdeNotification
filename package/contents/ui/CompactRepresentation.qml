import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import "theme"
import "controls"

// Panel icon:  bell · bell with a dot (unread) · moon (Do Not Disturb)
//              · a thin progress ring around it while a job runs.
// Left click toggles the Notification Center, middle click toggles Do Not Disturb.
MouseArea {
    id: compact

    property bool open: false
    property bool unread: false
    property bool dnd: false
    property bool jobRunning: false
    property int jobPercentage: 0
    signal toggled()
    signal dndToggled()

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    // Same rule as KdeStatusBar: 90 % of the panel's thickness, even, 14–28 px
    // (20 px on a 30 px panel), so the bell matches the status icons next to it.
    readonly property int glyph: Math.max(14, Math.min(28, 2 * Math.round((vertical ? width : height) * 0.9 / 2)))

    Layout.minimumWidth: vertical ? -1 : glyph + 2 * Tokens.panelPadding
    Layout.minimumHeight: vertical ? glyph + 2 * Tokens.panelPadding : -1

    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
    onClicked: mouse => mouse.button === Qt.MiddleButton ? dndToggled() : toggled()

    Accessible.role: Accessible.Button
    Accessible.name: open ? i18n("Close the Notification Center") : i18n("Open the Notification Center")

    Item {
        anchors.centerIn: parent
        width: compact.glyph
        height: width
        scale: compact.pressed ? 0.9 : 1
        Behavior on scale { NumberAnimation { duration: Tokens.fast; easing.type: Easing.OutCubic } }

        Glyph {
            anchors.fill: parent
            // Room for the progress ring: the bell gives up only a little.
            anchors.margins: compact.jobRunning ? Math.round(parent.width * 0.12) : 0
            name: compact.dnd ? "moon" : "bell"
            color: Kirigami.Theme.textColor
            Behavior on anchors.margins { NumberAnimation { duration: Tokens.normal; easing.type: Easing.OutCubic } }
        }

        // Unread dot (bell only: in Do Not Disturb the moon stays calm).
        Rectangle {
            visible: compact.unread && !compact.dnd && !compact.jobRunning
            width: Math.max(5, Math.round(compact.glyph * 0.32))
            height: width
            radius: width / 2
            x: parent.width - width * 0.8
            y: -height * 0.1
            color: Tokens.unreadDot
            border.width: 1.5
            border.color: Kirigami.Theme.backgroundColor
        }

        // Job progress ring.
        Shape {
            anchors.fill: parent
            visible: compact.jobRunning
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: "transparent"
                strokeColor: Tokens.alpha(Kirigami.Theme.textColor, 0.25)
                strokeWidth: 2
                PathAngleArc {
                    centerX: compact.glyph / 2; centerY: compact.glyph / 2
                    radiusX: compact.glyph / 2 - 1.5; radiusY: radiusX
                    startAngle: 0; sweepAngle: 360
                }
            }
            ShapePath {
                fillColor: "transparent"
                strokeColor: Kirigami.Theme.textColor
                strokeWidth: 2
                capStyle: ShapePath.RoundCap
                PathAngleArc {
                    centerX: compact.glyph / 2; centerY: compact.glyph / 2
                    radiusX: compact.glyph / 2 - 1.5; radiusY: radiusX
                    startAngle: -90
                    sweepAngle: 360 * Math.max(0.02, compact.jobPercentage / 100)
                    Behavior on sweepAngle { NumberAnimation { duration: Tokens.normal } }
                }
            }
        }
    }
}
