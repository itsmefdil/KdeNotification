pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import "../theme"
import "../controls"
import "../service"
import "../service/Grouping.js" as Grouping

// The Notification Center sheet:
//
//   Notifications                 ☾   Clear all
//   ☾ Do Not Disturb · until 15:30            (only while on)
//   IN PROGRESS   jobs
//   TODAY         cards, collapsed groups (decks), expanded groups
//   YESTERDAY / EARLIER
//   [Cleared 7 notifications            Undo]  (for a few seconds after "Clear all")
Rectangle {
    id: sheet

    property var service
    signal closeRequested()
    // Called by the window after the close animation.
    function closed() {
        service.collapseAll();
        list.positionViewAtBeginning();
    }

    radius: Tokens.radiusSheet
    color: Tokens.sheetBg
    border.width: 1
    border.color: Tokens.sheetBorder
    clip: true

    // ── Text helpers ──────────────────────────────────────────────────────
    function timeText(ms) {
        if (!ms)
            return "";
        const t = Grouping.relativeTime(ms, service.now);
        switch (t.unit) {
        case "now": return i18nc("notification time", "now");
        case "minutes": return i18nc("notification time, minutes ago", "%1m", t.n);
        case "hours": return i18nc("notification time, hours ago", "%1h", t.n);
        case "time": return Qt.formatTime(new Date(t.ms), Qt.locale().timeFormat(Locale.ShortFormat));
        case "yesterday": return i18n("Yesterday");
        default: return Qt.formatDate(new Date(t.ms), Qt.locale().dateFormat(Locale.ShortFormat));
        }
    }
    function sectionTitle(s) {
        switch (s) {
        case "progress": return i18n("In Progress");
        case "today": return i18n("Today");
        case "yesterday": return i18n("Yesterday");
        default: return i18n("Earlier");
        }
    }
    function dndText() {
        if (service.dndByApplication && !(service.dndUntil > new Date()))
            return i18n("Do Not Disturb · turned on by an application");
        const until = service.dndUntil;
        if (until - Date.now() > 180 * 24 * 3600 * 1000)
            return i18n("Do Not Disturb · until turned off");
        const sameDay = until.toDateString() === new Date().toDateString();
        const time = Qt.formatTime(until, Qt.locale().timeFormat(Locale.ShortFormat));
        return sameDay ? i18n("Do Not Disturb · until %1", time)
                       : i18n("Do Not Disturb · until tomorrow, %1", time);
    }

    // ── Rows ──────────────────────────────────────────────────────────────
    RowModel {
        id: rowModel
        key: "key"
    }
    Connections {
        target: sheet.service
        function onRowsChanged() { rowModel.sync(sheet.service.rows) }
    }
    Component.onCompleted: rowModel.sync(service.rows)

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 1
        spacing: 0

        // ── Header ────────────────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Tokens.padding + 2
            Layout.rightMargin: Tokens.padding - 4
            Layout.topMargin: Tokens.padding
            spacing: Tokens.spacingSmall

            Text {
                Layout.fillWidth: true
                text: i18n("Notifications")
                color: Tokens.textColor
                font.pixelSize: Tokens.headerSize
                font.weight: Font.Bold
                elide: Text.ElideRight
            }
            IconButton {
                id: dndButton
                source: "moon-small"
                checked: sheet.service.dndActive
                color: Tokens.textColor
                toolTip: i18n("Do Not Disturb")
                onClicked: dndMenu.popup(dndButton, 0, dndButton.height + 4)
            }
            TextButton {
                visible: sheet.service.count > 0
                text: i18n("Clear All")
                onClicked: {
                    const n = sheet.service.clearAll();
                    if (n > 0) {
                        undoBar.cleared = n;
                        undoTimer.restart();
                    }
                }
            }
        }

        // Do Not Disturb status.
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Tokens.padding + 2
            Layout.rightMargin: Tokens.padding
            Layout.topMargin: 2
            visible: sheet.service.dndActive
            spacing: 6
            Glyph {
                width: 12; height: 12
                name: "moon-small"
                color: Tokens.readable(Tokens.dndColor)
            }
            Text {
                Layout.fillWidth: true
                text: (sheet.service.now, sheet.dndText())
                color: Tokens.readable(Tokens.dndColor)
                font.pixelSize: Tokens.smallSize + 1
                font.weight: Font.Medium
                elide: Text.ElideRight
            }
        }

        // ── List ──────────────────────────────────────────────────────────
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: Tokens.spacing
            clip: true
            model: rowModel
            spacing: Tokens.spacing
            topMargin: Tokens.spacing
            bottomMargin: Tokens.padding + (undoBar.visible ? undoBar.height + Tokens.spacing : 0)
            leftMargin: Tokens.padding - 4
            rightMargin: Tokens.padding - 4
            boundsBehavior: Flickable.StopAtBounds
            reuseItems: false
            QQC2.ScrollBar.vertical: QQC2.ScrollBar { policy: QQC2.ScrollBar.AsNeeded }

            section.property: "section"
            section.delegate: Text {
                required property string section
                width: ListView.view.width - ListView.view.leftMargin - ListView.view.rightMargin
                height: implicitHeight + Tokens.spacing + 4
                verticalAlignment: Text.AlignBottom
                bottomPadding: 2
                leftPadding: 6
                text: sheet.sectionTitle(section).toUpperCase()
                color: Tokens.textSecondary
                font.pixelSize: Tokens.sectionSize
                font.weight: Font.DemiBold
                font.letterSpacing: 0.6
            }

            add: Transition {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Tokens.normal; easing.type: Easing.OutCubic }
                NumberAnimation { property: "scale"; from: 0.96; to: 1; duration: Tokens.normal; easing.type: Easing.OutCubic }
            }
            remove: Transition {
                NumberAnimation { property: "opacity"; to: 0; duration: Tokens.fast; easing.type: Easing.OutCubic }
            }
            displaced: Transition {
                NumberAnimation { properties: "x,y"; duration: Tokens.expand; easing.type: Easing.OutQuint }
                NumberAnimation { property: "opacity"; to: 1; duration: Tokens.fast }
                NumberAnimation { property: "scale"; to: 1; duration: Tokens.fast }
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
                required property real time
                required property bool unread
                required property bool critical
                required property string actions
                required property bool hasDefault
                required property int groupCount
                required property string groupKey
                required property int percentage
                required property bool suspended
                required property bool suspendable
                required property bool killable
                required property bool hasReply
                required property string replyLabel
                required property string replyPlaceholder
                readonly property var row: rowItem
                width: ListView.view.width - ListView.view.leftMargin - ListView.view.rightMargin
                height: loader.item ? loader.item.implicitHeight : 0

                Loader {
                    id: loader
                    width: parent.width
                    sourceComponent: rowItem.row.kind === "job" ? jobComponent
                                   : rowItem.row.kind === "header" ? headerComponent
                                   : cardComponent
                }

                Component {
                    id: cardComponent
                    NotificationCard {
                        readonly property var r: rowItem.row
                        notificationId: r.nid
                        appName: r.appName
                        summary: r.summary
                        body: r.body
                        iconSource: r.iconSource
                        hasImage: r.hasImage
                        image: (sheet.service.revision, r.hasImage ? sheet.service.image(r.nid) : undefined)
                        timeText: (sheet.service.now, sheet.timeText(r.time))
                        unread: r.unread
                        critical: r.critical
                        actions: r.actions
                        hasDefault: r.hasDefault
                        hasReply: r.hasReply
                        replyLabel: r.replyLabel
                        replyPlaceholder: r.replyPlaceholder
                        onReplied: text => sheet.service.reply(r.nid, text)
                        deck: r.kind === "deck"
                        groupCount: r.groupCount
                        onActivated: {
                            if (deck) {
                                sheet.service.setExpanded(r.groupKey, true);
                            } else {
                                sheet.service.invokeDefault(r.nid);
                                sheet.closeRequested();
                            }
                        }
                        onActionInvoked: actionId => {
                            sheet.service.invokeAction(r.nid, actionId);
                            sheet.closeRequested();
                        }
                        onDismissed: sheet.service.closeMany(sheet.service.idsOf(
                            { kind: r.kind, id: r.nid, groupKey: r.groupKey }))
                    }
                }
                Component {
                    id: headerComponent
                    GroupHeader {
                        readonly property var r: rowItem.row
                        appName: r.appName
                        iconSource: r.iconSource
                        groupCount: r.groupCount
                        onCollapseRequested: sheet.service.setExpanded(r.groupKey, false)
                        onClearRequested: sheet.service.closeMany(sheet.service.idsOf(
                            { kind: "header", id: r.nid, groupKey: r.groupKey }))
                    }
                }
                Component {
                    id: jobComponent
                    JobCard {
                        readonly property var r: rowItem.row
                        appName: r.appName
                        summary: r.summary
                        body: r.body
                        iconSource: r.iconSource
                        percentage: r.percentage
                        suspended: r.suspended
                        suspendable: r.suspendable
                        killable: r.killable
                        onSuspendRequested: sheet.service.suspendJob(r.nid)
                        onResumeRequested: sheet.service.resumeJob(r.nid)
                        onKillRequested: sheet.service.killJob(r.nid)
                    }
                }
            }
        }
    }

    // ── Empty state ───────────────────────────────────────────────────────
    Column {
        anchors.centerIn: parent
        spacing: Tokens.spacing + 4
        visible: sheet.service.count === 0
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Tokens.normal } }

        Glyph {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 44; height: 44
            name: sheet.service.dndActive ? "moon" : "bell"
            color: Tokens.alpha(Tokens.textColor, 0.25)
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: i18n("No Notifications")
            color: Tokens.textSecondary
            font.pixelSize: Tokens.groupTitleSize
            font.weight: Font.DemiBold
        }
    }

    // ── Undo "Clear All" ──────────────────────────────────────────────────
    Timer {
        id: undoTimer
        interval: Tokens.undoDelay
        onTriggered: sheet.service.commitClear()
    }
    Rectangle {
        id: undoBar
        property int cleared: 0
        visible: undoTimer.running
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Tokens.padding - 4
        height: 40
        radius: Tokens.radiusCard - 4
        color: Tokens.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0.12, 0.12, 0.13, 0.92)

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Tokens.padding
            anchors.rightMargin: Tokens.spacing
            Text {
                Layout.fillWidth: true
                text: i18np("Cleared %1 notification", "Cleared %1 notifications", undoBar.cleared)
                color: "white"
                font.pixelSize: Tokens.titleSize
                elide: Text.ElideRight
            }
            TextButton {
                text: i18n("Undo")
                bold: true
                color: Tokens.accentColor
                onClicked: {
                    undoTimer.stop();
                    sheet.service.undoClear();
                }
            }
        }
    }

    // ── Do Not Disturb menu ───────────────────────────────────────────────
    QQC2.Menu {
        id: dndMenu
        QQC2.MenuItem {
            text: i18n("For 1 Hour")
            onTriggered: sheet.service.setDnd(new Date(Date.now() + 3600 * 1000))
        }
        QQC2.MenuItem {
            text: i18n("Until This Evening")
            visible: new Date().getHours() < 18
            height: visible ? implicitHeight : 0
            onTriggered: {
                const d = new Date();
                d.setHours(18, 0, 0, 0);
                sheet.service.setDnd(d);
            }
        }
        QQC2.MenuItem {
            text: i18n("Until Tomorrow Morning")
            onTriggered: {
                const d = new Date();
                d.setDate(d.getDate() + 1);
                d.setHours(8, 0, 0, 0);
                sheet.service.setDnd(d);
            }
        }
        QQC2.MenuItem {
            text: i18n("Until I Turn It Off")
            onTriggered: sheet.service.setDnd(null)
        }
        QQC2.MenuSeparator { visible: sheet.service.dndActive }
        QQC2.MenuItem {
            visible: sheet.service.dndActive
            height: visible ? implicitHeight : 0
            text: i18n("Turn Off Do Not Disturb")
            onTriggered: sheet.service.clearDnd()
        }
    }
}
