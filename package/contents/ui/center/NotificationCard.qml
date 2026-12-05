import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kquickcontrolsaddons as KQCA
import "../theme"
import "../controls"

// One notification, macOS style. With `deck` it stands for a collapsed group: the
// newest notification on top and two slivers peeking out below it.
//
//   ┌──────────────────────────────────┐
//   │ [icon]  Slack                2m •│
//   │         #design                  │
//   │         Ana: the new mock is up… │
//   │         ( Reply ) ( Mark read )  │
//   └──────────────────────────────────┘
//     ╰──────────────────────────────╯   ← slivers (deck only)
Item {
    id: card

    // Row data (see Grouping.js).
    property int notificationId
    property string appName
    property string summary
    property string body
    property string iconSource
    property bool hasImage
    property var image                 // QImage from the service, when hasImage
    property string timeText
    property bool unread
    property bool critical
    property string actions: "[]"      // JSON [{ id, label }]
    property bool hasDefault
    property bool deck: false
    property int groupCount: 0
    // Banner look: floating with a shadow, actions only on hover, always clickable.
    property bool banner: false
    // False until the pointer has really moved over the banner window (see
    // BannerWindowBase.pointerMoved); a stale hover must not hold a banner forever.
    property bool hoverAllowed: true
    property bool hasReply: false
    property string replyLabel
    property string replyPlaceholder
    // The reply field is open (the banner window then takes the keyboard).
    property bool replying: false

    signal activated()                 // click: default action, or expand a deck
    signal dismissed(bool bySwipe)     // ✕ or swipe: after the fly-out animation
    signal actionInvoked(string actionId)
    signal replied(string text)

    readonly property var actionList: {
        let list = [];
        try { list = JSON.parse(actions) } catch (e) {}
        // The reply pill comes first, like macOS.
        return hasReply ? [{ id: "@reply", label: replyLabel || i18n("Reply") }].concat(list) : list;
    }
    onReplyingChanged: if (replying) Qt.callLater(() => replyField.focusField())

    // Replaced in place (a chat or progress update): the text cross-fades and the card
    // height follows smoothly; the card does not enter again. `_ready` keeps the first
    // layout from animating.
    property bool _ready: false
    Component.onCompleted: Qt.callLater(() => _ready = true)
    onSummaryChanged: if (_ready) morph.restart()
    onBodyChanged: if (_ready) morph.restart()
    SequentialAnimation {
        id: morph
        NumberAnimation { target: content; property: "opacity"; to: 0.25; duration: Tokens.morph / 2; easing.type: Easing.OutCubic }
        NumberAnimation { target: content; property: "opacity"; to: 1; duration: Tokens.morph / 2; easing.type: Easing.InCubic }
    }
    readonly property int sliverCount: deck ? Math.min(2, groupCount - 1) : 0
    readonly property bool hovered: (hover.hovered || closeButton.containsMouse) && hoverAllowed

    implicitHeight: bg.height + sliverCount * Tokens.deckSliver

    // ── Slivers of a collapsed group ──────────────────────────────────────
    Repeater {
        model: card.sliverCount
        delegate: Rectangle {
            required property int index
            z: -1 - index
            x: bg.x + (index + 1) * 10
            width: card.width - (index + 1) * 20
            y: bg.height - height + (index + 1) * Tokens.deckSliver
            height: 30
            radius: Tokens.radiusCard
            color: card.banner ? Tokens.bannerSliverBg : Tokens.sliverBg
            border.width: 1
            border.color: Tokens.cardBorder
            opacity: (1 - index * 0.35) * bg.opacity
        }
    }

    // ── The card ──────────────────────────────────────────────────────────
    Kirigami.ShadowedRectangle {
        id: bg
        width: card.width
        height: content.implicitHeight + Tokens.cardPadding * 2
        radius: Tokens.radiusCard
        color: card.banner ? (card.hovered ? Tokens.bannerBgHover : Tokens.bannerBg)
                           : (card.hovered ? Tokens.cardBgHover : Tokens.cardBg)
        border.width: 1
        border.color: card.banner ? Tokens.bannerBorder : Tokens.cardBorder
        shadow.size: card.banner ? Tokens.bannerShadow : 0
        shadow.yOffset: card.banner ? 4 : 0
        shadow.color: Tokens.bannerShadowColor
        Behavior on height {
            enabled: card._ready
            NumberAnimation { duration: Tokens.morph; easing.type: Easing.OutCubic }
        }
        Behavior on color { ColorAnimation { duration: Tokens.fast } }

        // Critical: a thin rail on the leading edge.
        Rectangle {
            visible: card.critical
            x: 0; y: Tokens.radiusCard
            width: 3
            height: parent.height - Tokens.radiusCard * 2
            radius: 1.5
            color: Tokens.critical
        }

        RowLayout {
            id: content
            x: Tokens.cardPadding
            y: Tokens.cardPadding
            width: parent.width - Tokens.cardPadding * 2
            spacing: Tokens.cardPadding - 2

            // App icon, or the notification's picture with the app icon as a badge.
            Item {
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: Tokens.appIconSize
                Layout.preferredHeight: Tokens.appIconSize

                Kirigami.Icon {
                    anchors.fill: parent
                    visible: !card.hasImage
                    source: card.iconSource || "preferences-desktop-notification-bell"
                }
                KQCA.QImageItem {
                    id: picture
                    anchors.fill: parent
                    visible: false
                    image: card.image
                    fillMode: KQCA.QImageItem.PreserveAspectCrop
                    layer.enabled: card.hasImage
                }
                Kirigami.ShadowedTexture {
                    anchors.fill: parent
                    visible: card.hasImage
                    source: card.hasImage ? picture : null
                    radius: width / 2
                    color: "transparent"
                }
                Kirigami.Icon {
                    visible: card.hasImage && card.iconSource.length > 0
                    width: 14; height: 14
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: -2
                    source: card.iconSource
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacingSmall
                    Text {
                        Layout.fillWidth: true
                        text: card.appName
                        color: Tokens.textSecondary
                        font.pixelSize: Tokens.smallSize
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Text {
                        text: card.timeText
                        color: Tokens.textSecondary
                        font.pixelSize: Tokens.smallSize
                    }
                    Rectangle {
                        visible: card.unread
                        Layout.preferredWidth: 7
                        Layout.preferredHeight: 7
                        radius: 3.5
                        color: Tokens.unreadDot
                    }
                }
                Text {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: card.summary
                    color: Tokens.textColor
                    font.pixelSize: Tokens.titleSize
                    font.weight: Font.DemiBold
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }
                Text {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: card.body
                    color: Tokens.textColor
                    font.pixelSize: Tokens.titleSize
                    wrapMode: Text.Wrap
                    maximumLineCount: Tokens.bodyLines
                    elide: Text.ElideRight
                    textFormat: Text.StyledText
                    linkColor: Tokens.actionColor
                    onLinkActivated: link => Qt.openUrlExternally(link)
                }
                Text {
                    visible: card.deck
                    Layout.topMargin: 2
                    text: i18np("%1 more notification", "%1 more notifications", card.groupCount - 1)
                    color: Tokens.textSecondary
                    font.pixelSize: Tokens.smallSize
                }
                Flow {
                    Layout.fillWidth: true
                    Layout.topMargin: Tokens.spacingSmall + 2
                    visible: !card.deck && !card.replying && card.actionList.length > 0
                             && (!card.banner || card.hovered || card.critical)
                    spacing: Tokens.spacingSmall + 2
                    Repeater {
                        model: card.deck ? [] : card.actionList.slice(0, 3)
                        delegate: MouseArea {
                            id: pill
                            required property var modelData
                            implicitWidth: pillText.implicitWidth + 22
                            implicitHeight: 26
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: modelData.id === "@reply" ? (card.replying = true)
                                                                 : card.actionInvoked(modelData.id)
                            Accessible.role: Accessible.Button
                            Accessible.name: modelData.label
                            Rectangle {
                                anchors.fill: parent
                                radius: height / 2
                                color: pill.containsMouse ? Tokens.pillBgHover : Tokens.pillBg
                                Behavior on color { ColorAnimation { duration: Tokens.fast } }
                            }
                            Text {
                                id: pillText
                                anchors.centerIn: parent
                                text: pill.modelData.label
                                color: Tokens.textColor
                                font.pixelSize: Tokens.smallSize + 1
                                font.weight: Font.Medium
                            }
                        }
                    }
                }

                ReplyField {
                    id: replyField
                    Layout.fillWidth: true
                    Layout.topMargin: Tokens.spacingSmall + 2
                    visible: card.replying
                    placeholder: card.replyPlaceholder
                    onSent: text => {
                        card.replied(text);
                        card.replying = false;
                    }
                    onCancelled: card.replying = false
                }
            }
        }

        HoverHandler { id: hover }
        TapHandler {
            enabled: card.deck || card.hasDefault || card.banner
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onTapped: card.activated()
        }
        DragHandler {
            id: swipe
            target: null
            yAxis.enabled: false
            xAxis.minimum: 0
            property real startX: 0
            onActiveChanged: {
                if (active) {
                    flyBack.stop();
                    startX = bg.x;
                } else if (bg.x > card.width * Tokens.swipeThreshold) {
                    card.flyOut(true);
                } else {
                    flyBack.start();
                }
            }
            onTranslationChanged: if (active) bg.x = Math.max(0, startX + translation.x)
        }
    }

    // Following the pointer fades the card a little, like macOS.
    Binding { target: bg; property: "opacity"; value: 1 - Math.min(0.6, bg.x / Math.max(1, card.width)) }

    NumberAnimation {
        id: flyBack
        target: bg; property: "x"; to: 0
        duration: Tokens.springBack
        easing.type: Easing.OutBack; easing.overshoot: 1.2
    }
    SequentialAnimation {
        id: flyAway
        NumberAnimation {
            target: bg; property: "x"; to: card.width + Tokens.edgeGap * 2
            duration: Tokens.slideOut; easing.type: Easing.InCubic
        }
        ScriptAction { script: card.dismissed(card._bySwipe) }
    }
    property bool _bySwipe: false
    function flyOut(bySwipe) {
        _bySwipe = !!bySwipe;
        flyBack.stop();
        flyAway.start();
    }

    // ── ✕ on hover, top-left corner (macOS) ───────────────────────────────
    MouseArea {
        id: closeButton
        x: bg.x - width / 3
        y: -height / 3
        width: Tokens.closeButton
        height: width
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        opacity: card.hovered && !swipe.active ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Tokens.fast; easing.type: Easing.OutCubic } }
        onClicked: card.flyOut(false)
        Accessible.role: Accessible.Button
        Accessible.name: card.deck ? i18n("Clear these notifications") : i18n("Clear")

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: Tokens.closeBg
            border.width: 1
            border.color: Tokens.cardBorder
        }
        Glyph {
            anchors.centerIn: parent
            width: 12; height: 12
            name: "close"
            color: Tokens.textSecondary
        }
    }
}
