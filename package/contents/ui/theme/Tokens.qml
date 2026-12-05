pragma Singleton

import QtQuick
import org.kde.kirigami as Kirigami

// Single source of truth for sizes, colors and motion (same idea as the sibling widgets).
// Components must never hardcode a size/color/duration — add a token here instead.
QtObject {
    id: tk

    // ── Inputs (bound from main.qml) ──────────────────────────────────────
    property bool animationsEnabled: true
    property int centerWidth: 380

    readonly property color textColor: Kirigami.Theme.textColor
    readonly property color backgroundColor: Kirigami.Theme.backgroundColor
    readonly property color accentColor: "#0a84ff"
    readonly property color dndColor: "#5e5ce6"        // macOS Focus indigo

    // ── Helpers ───────────────────────────────────────────────────────────
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
    function luminance(c) { return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b }
    // A color used for small text or icons on the sheet: tinted toward white on dark sheets.
    function readable(c) { return dark ? Qt.tint(c, Qt.rgba(1, 1, 1, 0.35)) : Qt.darker(c, 1.15) }

    readonly property bool dark: luminance(backgroundColor) < 0.5

    // ── Size ──────────────────────────────────────────────────────────────
    readonly property int edgeGap: 8              // gap between the sheet and the screen edges
    readonly property int padding: 16
    readonly property int radiusSheet: 22
    readonly property int radiusCard: 16
    readonly property int cardPadding: 12
    readonly property int appIconSize: 32
    readonly property int closeButton: 20
    readonly property int spacing: 8
    readonly property int spacingSmall: 4
    readonly property int iconButton: 28
    readonly property int iconSize: 16
    readonly property int panelPadding: 6          // around the panel icon, like KdeStatusBar's items
    readonly property int headerBarHeight: 32
    readonly property int deckSliver: 7           // how far each sliver of a collapsed group peeks out
    readonly property int bodyLines: 4
    readonly property int progressHeight: 4
    readonly property int bannerWidth: 356
    readonly property int bannerShadow: 18
    readonly property int bannerMargin: 22        // room around the stack for the shadow
    readonly property int bannerTopGap: 6         // below the top panel
    readonly property int bannerRightGap: 8       // visible gap to the screen edge

    // ── Typography ────────────────────────────────────────────────────────
    readonly property int titleSize: 13
    readonly property int smallSize: 11
    readonly property int headerSize: 24
    readonly property int sectionSize: 11
    readonly property int groupTitleSize: 15

    // ── Color ─────────────────────────────────────────────────────────────
    readonly property color actionColor: readable(accentColor)
    readonly property color textSecondary: alpha(textColor, dark ? 0.6 : 0.55)
    readonly property color sheetBg: dark ? Qt.rgba(backgroundColor.r, backgroundColor.g, backgroundColor.b, 1)
                                          : Qt.tint(backgroundColor, Qt.rgba(0, 0, 0, 0.045))
    readonly property color sheetBorder: dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.08)
    // Cards are opaque (tinted from the sheet): a collapsed group's slivers sit behind them.
    readonly property color cardBg: Qt.tint(sheetBg, dark ? Qt.rgba(1, 1, 1, 0.075) : Qt.rgba(1, 1, 1, 0.92))
    readonly property color cardBgHover: Qt.tint(sheetBg, dark ? Qt.rgba(1, 1, 1, 0.11) : Qt.rgba(1, 1, 1, 1))
    readonly property color cardBorder: dark ? Qt.rgba(1, 1, 1, 0.06) : Qt.rgba(0, 0, 0, 0.06)
    // Slivers behind a collapsed group: the same material, a bit dimmer each step.
    readonly property color sliverBg: Qt.tint(sheetBg, dark ? Qt.rgba(1, 1, 1, 0.05) : Qt.rgba(1, 1, 1, 0.62))
    // Banners float over any window: nearly opaque material, hairline, soft shadow.
    readonly property color bannerBg: Qt.rgba(backgroundColor.r, backgroundColor.g, backgroundColor.b, 0.97)
    readonly property color bannerBgHover: Qt.tint(bannerBg, dark ? Qt.rgba(1, 1, 1, 0.04) : Qt.rgba(1, 1, 1, 0.5))
    readonly property color bannerBorder: dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.10)
    readonly property color bannerSliverBg: Qt.tint(backgroundColor, dark ? Qt.rgba(0, 0, 0, 0.15) : Qt.rgba(0, 0, 0, 0.06))
    readonly property color bannerShadowColor: Qt.rgba(0, 0, 0, dark ? 0.45 : 0.20)
    readonly property color pillBg: dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.06)
    readonly property color pillBgHover: dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.10)
    readonly property color closeBg: dark ? Qt.rgba(0.30, 0.30, 0.32, 1) : Qt.rgba(1, 1, 1, 1)
    readonly property color separator: alpha(textColor, 0.10)
    readonly property color critical: "#ff453a"
    readonly property color unreadDot: accentColor

    // ── Motion ────────────────────────────────────────────────────────────
    // Open: decelerate into place (OutQuint). Close: accelerate out (InCubic), a bit faster.
    readonly property bool motion: animationsEnabled && Kirigami.Units.longDuration > 0
    readonly property int fast: motion ? 140 : 0
    readonly property int slideIn: motion ? 380 : 0
    readonly property int slideOut: motion ? 240 : 0
    readonly property int normal: motion ? 280 : 0      // list add / remove / displace
    readonly property int expand: motion ? 320 : 0      // group deck expand / collapse
    readonly property int springBack: motion ? 300 : 0
    readonly property int bannerIn: motion ? 420 : 0
    readonly property int morph: motion ? 200 : 0       // a replaced notification's text and height
    readonly property int bannerOut: motion ? 260 : 0
    readonly property int undoDelay: 4000               // "Clear all" can be undone this long
    readonly property real swipeThreshold: 0.35         // of the card width
}
