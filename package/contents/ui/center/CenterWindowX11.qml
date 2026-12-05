import QtQuick

// X11 fallback (untested): a frameless, always-on-top tool window on the right edge.
// It covers the full screen height, panels included.
CenterWindowBase {
    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    x: screen ? screen.virtualX + screen.width - width : 0
    y: screen ? screen.virtualY : 0
    height: screen ? screen.height : 600
}
