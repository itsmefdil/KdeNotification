import QtQuick
import org.kde.layershell as LayerShell

// Wayland: a layer-shell surface anchored to the right, top and bottom edges.
// The compositor gives it the full height of the screen minus any panels
// (exclusionZone 0 = keep clear of other surfaces' exclusive zones), so the
// sheet never covers a panel and never pushes windows aside.
CenterWindowBase {
    height: 600   // ignored: the compositor sets the height from the anchors

    LayerShell.Window.scope: "kdenotification"
    LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorBottom | LayerShell.Window.AnchorRight
    LayerShell.Window.layer: LayerShell.Window.LayerTop
    LayerShell.Window.exclusionZone: 0
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityOnDemand
    LayerShell.Window.activateOnShow: true
}
