pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Window
import "../theme"
import "../service"
import "../center"

// The banners: a column of macOS-style cards in the top-right corner, newest on top.
//
// The window is only as large as its cards (QML can't set an input mask, so anything
// bigger would swallow clicks meant for the windows below). It grows *before* a card
// slides in and shrinks a moment *after* one has left, so every slide happens inside
// the window, on the render thread, like the Notification Center's.
Window {
    id: win

    property var service
    signal openCenterRequested()
    // Stack height the cards need right now, and the height the window keeps a little
    // longer so leaving cards can finish sliding out.
    readonly property real wantedHeight: rows.count > 0 && list.contentHeight > 0
                                         ? list.contentHeight + Tokens.bannerTopGap + Tokens.bannerMargin : 0
    property real keptHeight: 0
    // Qt gives a newly shown window the hover state of the last known cursor position,
    // which in plasmashell may come from the panel (same process) and never gets a
    // "leave". Hover counts only once the pointer has really moved inside this window.
    property bool pointerMoved: false
    // Id of the banner whose reply field is open: only then does the window take the
    // keyboard (the Wayland variant switches its layer-shell keyboard mode on this).
    property int replyingId: 0
    readonly property bool wantsKeyboard: replyingId !== 0
    function setReplying(id, on) {
        if (on) {
            replyingId = id;
            Qt.callLater(requestActivate);
        } else if (replyingId === id) {
            replyingId = 0;
        }
    }
    onVisibleChanged: if (!visible) pointerMoved = false

    title: i18n("Notifications")
    width: Tokens.bannerWidth + Tokens.bannerMargin + Tokens.bannerRightGap
    height: Math.max(1, keptHeight)
    color: "transparent"
    // Shown as soon as there is a row: a ListView only lays out (and so only knows its
    // contentHeight) in a window that is visible.
    visible: rows.count > 0 || keptHeight > 0
    flags: Qt.FramelessWindowHint | (wantsKeyboard ? 0 : Qt.WindowDoesNotAcceptFocus)

    onWantedHeightChanged: {
        if (wantedHeight >= keptHeight) {
            shrink.stop();
            keptHeight = wantedHeight;
        } else {
            shrink.restart();
        }
    }
    Timer {
        id: shrink
        interval: Tokens.bannerOut + Tokens.normal + 60
        onTriggered: win.keptHeight = win.wantedHeight
    }

    RowModel {
        id: rows
        key: "key"
        // First card: start with a typical height; contentHeight corrects it a frame later.
        onCountChanged: if (count > 0 && win.keptHeight === 0) win.keptHeight = Tokens.bannerTopGap + 110 + Tokens.bannerMargin
    }
    Connections {
        target: win.service
        function onBannerRowsChanged() { rows.sync(win.service.bannerRows) }
    }
    Component.onCompleted: rows.sync(service.bannerRows)

    Item {
        anchors.fill: parent
        HoverHandler {
            property point last: Qt.point(-1, -1)
            onPointChanged: {
                const p = point.position;
                if (last.x >= 0 && (p.x !== last.x || p.y !== last.y))
                    win.pointerMoved = true;
                last = p;
            }
            onHoveredChanged: if (!hovered) {
                win.pointerMoved = false;
                last = Qt.point(-1, -1);
            }
        }
    }

    ListView {
        id: list
        x: Tokens.bannerMargin
        y: Tokens.bannerTopGap
        width: Tokens.bannerWidth
        // Fixed and tall: a ListView only creates delegates inside its height, and the
        // window (which follows contentHeight) clips what is not needed.
        height: 2000
        interactive: false
        spacing: Tokens.spacing + 2
        model: rows

        add: Transition {
            NumberAnimation { property: "x"; from: Tokens.bannerWidth + Tokens.bannerRightGap; to: 0; duration: Tokens.bannerIn; easing.type: Easing.OutQuint }
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Tokens.bannerIn; easing.type: Easing.OutCubic }
        }
        remove: Transition {
            NumberAnimation { property: "x"; to: Tokens.bannerWidth + Tokens.bannerRightGap; duration: Tokens.bannerOut; easing.type: Easing.InCubic }
            NumberAnimation { property: "opacity"; to: 0; duration: Tokens.bannerOut; easing.type: Easing.InCubic }
        }
        displaced: Transition {
            NumberAnimation { property: "y"; duration: Tokens.normal; easing.type: Easing.OutCubic }
            NumberAnimation { properties: "x,opacity"; to: 0; duration: 0 }
            NumberAnimation { property: "opacity"; to: 1; duration: Tokens.fast }
        }

        delegate: Item {
            id: rowItem
            // Roles as required properties: they keep their last values while a removed
            // row plays its remove transition (a `model` reference would turn null).
            required property string kind
            required property int nid
            required property string appName
            required property string summary
            required property string body
            required property string iconSource
            required property bool hasImage
            required property bool critical
            required property string actions
            required property bool hasDefault
            required property int groupCount
            required property int percentage
            required property bool suspended
            required property bool suspendable
            required property bool killable
            required property int timeout
            required property string type
            required property bool jobRunning
            required property bool hasReply
            required property string replyLabel
            required property string replyPlaceholder
            readonly property var row: rowItem
            width: ListView.view.width
            height: loader.item ? loader.item.implicitHeight : 0

            // Hovering holds the banner; leaving restarts its time (see NotificationService).
            readonly property bool hovered: loader.item ? loader.item.hovered : false
            // Typing a reply holds the banner as well.
            readonly property bool replying: loader.item && loader.item.replying !== undefined ? loader.item.replying : false
            readonly property bool held: hovered || replying
            onHeldChanged: win.service.holdBanner(nid, held)
            onReplyingChanged: win.setReplying(nid, replying)
            Component.onDestruction: win.setReplying(nid, false)

            Loader {
                id: loader
                width: parent.width
                sourceComponent: rowItem.row.kind === "job" ? jobComponent : cardComponent
            }

            Component {
                id: cardComponent
                NotificationCard {
                    readonly property var r: rowItem.row
                    banner: true
                    hoverAllowed: win.pointerMoved || replying
                    notificationId: r.nid
                    appName: r.appName
                    summary: r.summary
                    body: r.body
                    iconSource: r.iconSource
                    hasImage: r.hasImage
                    image: (win.service.revision, r.hasImage ? win.service.image(r.nid) : undefined)
                    timeText: i18nc("notification time", "now")
                    critical: r.critical
                    actions: r.actions
                    hasDefault: r.hasDefault
                    hasReply: r.hasReply
                    replyLabel: r.replyLabel
                    replyPlaceholder: r.replyPlaceholder
                    onReplied: text => win.service.reply(r.nid, text)
                    deck: r.kind === "deck"
                    groupCount: r.groupCount
                    onActivated: {
                        if (deck || !hasDefault) {
                            win.openCenterRequested();
                        } else {
                            win.service.invokeDefault(r.nid);
                        }
                    }
                    onActionInvoked: actionId => win.service.invokeAction(r.nid, actionId)
                    // Swipe = "later": the banner goes, the notification stays in the center.
                    // ✕ = done with it: closed for good.
                    onDismissed: bySwipe => bySwipe ? win.service.expire(r.nid) : win.service.close(r.nid)
                }
            }
            Component {
                id: jobComponent
                JobCard {
                    readonly property var r: rowItem.row
                    readonly property bool hovered: false
                    banner: true
                    appName: r.appName
                    summary: r.summary
                    body: r.body
                    iconSource: r.iconSource
                    percentage: r.percentage
                    suspended: r.suspended
                    suspendable: r.suspendable
                    killable: r.killable
                    onSuspendRequested: win.service.suspendJob(r.nid)
                    onResumeRequested: win.service.resumeJob(r.nid)
                    onKillRequested: win.service.killJob(r.nid)
                }
            }
        }
    }
}
