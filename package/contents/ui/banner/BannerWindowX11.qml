import QtQuick

// X11 fallback (untested): a frameless, always-on-top tool window in the top-right corner.
BannerWindowBase {
    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | (wantsKeyboard ? 0 : Qt.WindowDoesNotAcceptFocus)
    x: screen ? screen.virtualX + screen.width - width : 0
    y: screen ? screen.virtualY : 0
}
