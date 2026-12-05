.pragma library

// Pure logic of the Notification Center list: no QML types, no D-Bus, so it runs in
// qmltestrunner with plain objects (tests/tst_grouping.qml).
//
// Input: notifications as plain objects (see NotificationService.read()):
//   { id, type: "notification" | "job", summary, body, appName, groupKey, iconSource,
//     time (ms), urgency, critical, actions (JSON string), hasDefault, closable,
//     percentage, jobRunning, suspended, suspendable, killable, unread }
//
// Output: the rows of the list, newest first, in sections:
//   "progress" (running jobs) → "today" → "yesterday" → "earlier".
// Row kinds:
//   "card"   one notification (alone, or a member of an expanded group)
//   "job"    a running job
//   "deck"   a collapsed group: its newest notification, drawn with slivers behind
//   "header" the title row above an expanded group ("Slack · Show less · ✕")
// Every row has every field (ListModel roles need one type each).

var SECTIONS = ["progress", "today", "yesterday", "earlier"];

function startOfDay(ms) {
    const d = new Date(ms);
    d.setHours(0, 0, 0, 0);
    return d.getTime();
}

// Which date section a notification from `ms` falls into, seen at `now`.
function sectionOf(ms, now) {
    const today = startOfDay(now);
    if (ms >= today)
        return "today";
    const yesterday = startOfDay(today - 12 * 3600 * 1000);   // DST-safe "one day back"
    return ms >= yesterday ? "yesterday" : "earlier";
}

// Relative time, as data; the view translates it.
//   { unit: "now" } | { unit: "minutes", n } | { unit: "hours", n } | { unit: "time", ms }
//   | { unit: "yesterday", ms } | { unit: "date", ms }
function relativeTime(ms, now) {
    const diff = Math.max(0, now - ms);
    if (diff < 60 * 1000)
        return { unit: "now" };
    if (diff < 60 * 60 * 1000)
        return { unit: "minutes", n: Math.floor(diff / 60000) };
    const section = sectionOf(ms, now);
    if (section === "today")
        return diff < 6 * 3600 * 1000 ? { unit: "hours", n: Math.floor(diff / 3600000) } : { unit: "time", ms: ms };
    return section === "yesterday" ? { unit: "yesterday", ms: ms } : { unit: "date", ms: ms };
}

var EMPTY_ROW = {
    key: "", kind: "card", section: "today", nid: 0,
    groupKey: "", groupCount: 0, inGroup: false, groupLast: false,
    id: 0, type: "notification", summary: "", body: "", appName: "", iconSource: "",
    hasImage: false, time: 0, urgency: 2, critical: false, timeout: -1, desktopEntry: "", hasReply: false, replyLabel: "", replyPlaceholder: "", actions: "[]", hasDefault: false, closable: true,
    percentage: 0, jobRunning: false, suspended: false, suspendable: false, killable: false,
    unread: false
};

function makeRow(fields) {
    const row = {};
    for (const k in EMPTY_ROW)
        row[k] = (fields[k] === undefined || fields[k] === null) ? EMPTY_ROW[k] : fields[k];
    row.nid = row.id;   // delegates read it as `nid`: a QML property can't be called "id"
    return row;
}

// opts: { now, groupByApp (bool), expanded: { "<section>|<groupKey>": true }, hidden: { id: true } }
function build(items, opts) {
    const now = opts.now;
    const expanded = opts.expanded || {};
    const hidden = opts.hidden || {};
    const groupByApp = opts.groupByApp !== false;

    const visible = items.filter(n => !hidden[n.id]).slice()
        .sort((a, b) => (b.time - a.time) || (b.id - a.id));

    const rows = [];
    // Running jobs first, never grouped.
    for (const n of visible) {
        if (n.type === "job" && n.jobRunning)
            rows.push(makeRow(Object.assign({}, n, { key: "j" + n.id, kind: "job", section: "progress" })));
    }

    for (const section of ["today", "yesterday", "earlier"]) {
        const inSection = visible.filter(n => !(n.type === "job" && n.jobRunning)
                                              && sectionOf(n.time, now) === section);
        // Groups keep the position of their newest member (macOS behaviour).
        const order = [];
        const groups = {};
        for (const n of inSection) {
            const g = groupByApp ? (n.groupKey || ("#" + n.id)) : ("#" + n.id);
            if (!groups[g]) {
                groups[g] = [];
                order.push(g);
            }
            groups[g].push(n);
        }
        for (const g of order) {
            const members = groups[g];
            const gkey = section + "|" + g;
            if (members.length === 1) {
                rows.push(makeRow(Object.assign({}, members[0], { key: "n" + members[0].id, section: section })));
                continue;
            }
            const common = { section: section, groupKey: gkey, groupCount: members.length };
            if (!expanded[gkey]) {
                rows.push(makeRow(Object.assign({}, members[0], common, {
                    key: "d" + gkey, kind: "deck",
                    unread: members.some(m => m.unread)
                })));
                continue;
            }
            rows.push(makeRow(Object.assign({}, common, {
                key: "h" + gkey, kind: "header",
                appName: members[0].appName, iconSource: members[0].iconSource,
                time: members[0].time, id: members[0].id
            })));
            members.forEach((m, i) => rows.push(makeRow(Object.assign({}, m, common, {
                key: "n" + m.id, inGroup: true, groupLast: i === members.length - 1
            }))));
        }
    }
    return rows;
}

// Ids of the notifications a row stands for (a deck or header = the whole group).
function idsOf(row, items, opts) {
    if (row.kind !== "deck" && row.kind !== "header")
        return [row.id];
    return build(items, Object.assign({}, opts, { expanded: { [row.groupKey]: true } }))
        .filter(r => r.groupKey === row.groupKey && r.kind === "card")
        .map(r => r.id);
}
