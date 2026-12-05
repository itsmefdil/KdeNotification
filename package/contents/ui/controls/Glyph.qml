import QtQuick
import "../theme"
import "../theme/Icons.js" as Icons

// One of our own icons (theme/Icons.js), drawn in `color`. Use this, never
// Kirigami.Icon: see Icons.js for why.
Image {
    property string name
    property color color: Tokens.textColor

    width: Tokens.iconSize
    height: width
    source: name.length > 0 ? Icons.url(name, color) : ""
    sourceSize: Qt.size(width, height)
    fillMode: Image.PreserveAspectFit
    smooth: true
}
