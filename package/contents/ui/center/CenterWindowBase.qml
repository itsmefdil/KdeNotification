import QtQuick
import QtQuick.Window
import "../theme"

// Platform-neutral part of the Notification Center window: show/hide state and the slide.
//
// The window itself never moves. It is placed at its final spot (by layer-shell on
// Wayland, by x/y on X11) and the sheet *inside* it slides from off-window right to
// its resting place. The window is transparent and clips, so the sheet appears to
// come in from the screen edge. This keeps the motion on the render thread at full
// frame rate, independent of how fast the compositor moves windows.
// (Same technique as KdeTodoSidebar's SidebarWindowBase.)
Window {
    id: win

    property bool open: false
    property var service
    // 0 = fully hidden to the right, 1 = at rest.
    property real progress: 0
    signal closeRequested(bool byFocusLoss)
    readonly property alias content: content

    title: i18n("Notification Center")
    width: Tokens.centerWidth + Tokens.edgeGap * 2
    color: "transparent"
    visible: false
    flags: Qt.FramelessWindowHint

    onOpenChanged: {
        if (open) {
            visible = true;
            requestActivate();
        }
        slide.stop();
        slide.to = open ? 1 : 0;
        slide.duration = open ? Tokens.slideIn : Tokens.slideOut;
        slide.easing.type = open ? Easing.OutQuint : Easing.InCubic;
        slide.start();
    }

    // Click outside the sheet (or switch to another window) closes it.
    onActiveChanged: if (!active && open) closeRequested(true)

    NumberAnimation {
        id: slide
        target: win
        property: "progress"
        onFinished: if (!win.open) {
            win.visible = false;
            content.closed();
        }
    }

    Item {
        anchors.fill: parent
        clip: true
        focus: true
        Keys.onEscapePressed: win.closeRequested(false)

        CenterContent {
            id: content
            service: win.service
            x: Tokens.edgeGap + (1 - win.progress) * win.width
            y: Tokens.edgeGap
            width: Tokens.centerWidth
            height: win.height - Tokens.edgeGap * 2
            opacity: 0.3 + 0.7 * win.progress
            onCloseRequested: win.closeRequested(false)
        }
    }
}
