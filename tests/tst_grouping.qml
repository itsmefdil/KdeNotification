import QtQuick
import QtTest
import "../package/contents/ui/service/Grouping.js" as G

TestCase {
    name: "Grouping"

    // Fixed "now": 2026-12-05 14:00 local time.
    readonly property double now: new Date(2026, 11, 5, 14, 0, 0).getTime()
    readonly property double min: 60 * 1000
    readonly property double hour: 60 * min

    function n(id, app, ago, extra) {
        return Object.assign({ id: id, type: "notification", summary: "s" + id, appName: app,
                               groupKey: app, time: now - ago }, extra || {});
    }
    function kinds(rows) { return rows.map(r => r.kind + ":" + (r.kind === "header" || r.kind === "deck" ? r.groupCount : r.id)).join(" ") }

    function test_sections() {
        compare(G.sectionOf(now - 5 * min, now), "today");
        compare(G.sectionOf(new Date(2026, 11, 5, 0, 0, 1).getTime(), now), "today");
        compare(G.sectionOf(new Date(2026, 11, 4, 23, 59).getTime(), now), "yesterday");
        compare(G.sectionOf(new Date(2026, 11, 4, 0, 0, 1).getTime(), now), "yesterday");
        compare(G.sectionOf(new Date(2026, 11, 3, 23, 0).getTime(), now), "earlier");
    }

    function test_relativeTime() {
        compare(G.relativeTime(now - 20 * 1000, now).unit, "now");
        compare(G.relativeTime(now + 5000, now).unit, "now");          // clock skew: never negative
        compare(G.relativeTime(now - 5 * min, now), { unit: "minutes", n: 5 });
        compare(G.relativeTime(now - 2 * hour - 10 * min, now), { unit: "hours", n: 2 });
        compare(G.relativeTime(now - 7 * hour, now).unit, "time");
        compare(G.relativeTime(now - 20 * hour, now).unit, "yesterday");
        compare(G.relativeTime(now - 60 * hour, now).unit, "date");
    }

    function test_singleNotificationsStayCards() {
        const rows = G.build([n(1, "Mail", 1 * min), n(2, "Slack", 2 * min)], { now: now });
        compare(kinds(rows), "card:1 card:2");
        compare(rows[0].key, "n1");
    }

    function test_groupCollapsesToDeckAtNewestPosition() {
        const items = [n(1, "Slack", 30 * min), n(2, "Mail", 10 * min), n(3, "Slack", 1 * min)];
        const rows = G.build(items, { now: now });
        compare(kinds(rows), "deck:2 card:2");
        compare(rows[0].id, 3, "the deck shows the newest member");
        compare(rows[0].groupKey, "today|Slack");
    }

    function test_expandedGroup() {
        const items = [n(1, "Slack", 30 * min), n(2, "Mail", 10 * min), n(3, "Slack", 1 * min)];
        const rows = G.build(items, { now: now, expanded: { "today|Slack": true } });
        compare(kinds(rows), "header:2 card:3 card:1 card:2");
        verify(rows[1].inGroup && !rows[1].groupLast);
        verify(rows[2].inGroup && rows[2].groupLast);
        verify(!rows[3].inGroup);
    }

    function test_groupsAreSplitBySection() {
        const items = [n(1, "Slack", 2 * min), n(2, "Slack", 3 * min), n(3, "Slack", 24 * hour)];
        const rows = G.build(items, { now: now });
        compare(kinds(rows), "deck:2 card:3");
        compare(rows[1].section, "yesterday");
    }

    function test_groupingOff() {
        const items = [n(1, "Slack", 2 * min), n(2, "Slack", 3 * min)];
        compare(kinds(G.build(items, { now: now, groupByApp: false })), "card:1 card:2");
    }

    function test_runningJobsComeFirst() {
        const items = [n(1, "Mail", 1 * min),
                       n(2, "Dolphin", 5 * min, { type: "job", jobRunning: true, percentage: 40 }),
                       n(3, "Dolphin", 9 * min, { type: "job", jobRunning: false })];
        const rows = G.build(items, { now: now });
        compare(kinds(rows), "job:2 card:1 card:3");
        compare(rows[0].section, "progress");
        compare(rows[0].percentage, 40);
    }

    function test_hiddenIdsAreLeftOut() {
        const items = [n(1, "Mail", 1 * min), n(2, "Slack", 2 * min)];
        compare(kinds(G.build(items, { now: now, hidden: { 1: true } })), "card:2");
    }

    function test_deckIsUnreadIfAnyMemberIs() {
        const items = [n(1, "Slack", 30 * min, { unread: true }), n(2, "Slack", 1 * min, { unread: false })];
        verify(G.build(items, { now: now })[0].unread);
    }

    function test_everyRowHasEveryField() {
        const rows = G.build([n(1, "Slack", 1 * min), n(2, "Slack", 2 * min)],
                             { now: now, expanded: { "today|Slack": true } });
        for (const r of rows) {
            for (const k in G.EMPTY_ROW)
                verify(r[k] !== undefined && r[k] !== null, r.key + " lacks " + k);
        }
    }

    function test_idsOfGroup() {
        const items = [n(1, "Slack", 30 * min), n(2, "Mail", 10 * min), n(3, "Slack", 1 * min)];
        const opts = { now: now };
        const deck = G.build(items, opts)[0];
        compare(G.idsOf(deck, items, opts).sort(), [1, 3]);
        compare(G.idsOf({ kind: "card", id: 2 }, items, opts), [2]);
    }
}
