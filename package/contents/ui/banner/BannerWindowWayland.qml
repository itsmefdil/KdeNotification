import QtQuick
import org.kde.layershell as LayerShell

// Wayland: a layer-shell surface in the top-right corner, below the top panel
// (exclusionZone 0 keeps it clear of panels), on the Overlay layer so critical
// banners show over fullscreen windows. It takes the keyboard only while a reply
// field is open.
BannerWindowBase {
    LayerShell.Window.scope: "kdenotification-banners"
    LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorRight
    LayerShell.Window.layer: LayerShell.Window.LayerOverlay
    LayerShell.Window.exclusionZone: 0
    LayerShell.Window.keyboardInteractivity: wantsKeyboard ? LayerShell.Window.KeyboardInteractivityOnDemand
                                                           : LayerShell.Window.KeyboardInteractivityNone
}
