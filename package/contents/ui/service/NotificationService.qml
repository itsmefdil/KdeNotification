import QtQuick
import org.kde.notificationmanager as NM
import "Grouping.js" as Grouping
import "Popups.js" as Popups

// The only file that talks to org.kde.notificationmanager (Plasma's notification
// server, in-process). Views get plain rows (`rows`, see Grouping.js) and call the
// functions below with notification ids; they never touch a QModelIndex.
QtObject {
    id: service

    // ── Inputs ────────────────────────────────────────────────────────────
    property bool groupByApp: true
    property date lastRead: new Date(0)
    property double now: Date.now()
    // While the center is open, new notifications go there instead of popping up.
    property bool centerOpen: false
    property int maxBanners: 3
    // Sound (DESIGN §8.1).
    property bool sounds: true
    property string soundMode: "app"            // "app": only the app's own; "all": every notification
    property string defaultSound: "message-new-instant"
    property string criticalSound: "dialog-warning"
    property bool soundWhileCenterOpen: false
    property double _lastSound: 0
    property SoundPlayer player: SoundPlayer {}

    // ── Outputs ───────────────────────────────────────────────────────────
    // Plain notification objects, read from the model (see read()).
    property var items: []
    // The list rows (Grouping.build of items, expanded groups, hidden ids).
    readonly property var rows: Grouping.build(items, { now: now, groupByApp: groupByApp,
                                                        expanded: expanded, hidden: hidden })
    readonly property int count: items.length - Object.keys(hidden).length
    readonly property int unreadCount: items.filter(n => n.unread && !hidden[n.id]).length
    readonly property int runningJobs: items.filter(n => n.type === "job" && n.jobRunning).length
    // Average progress of running jobs, 0–100 (the panel icon's ring).
    readonly property int jobsPercentage: {
        const jobs = items.filter(n => n.type === "job" && n.jobRunning);
        return jobs.length ? Math.round(jobs.reduce((s, j) => s + j.percentage, 0) / jobs.length) : 0;
    }
    // Banners: notifications currently allowed to pop up (plain objects, like items).
    property var popupItems: []
    // While the center is open the banners step aside (their time keeps running).
    readonly property var bannerRows: centerOpen ? [] : Popups.rows(popupItems, maxBanners)
    // Popups are held back by Do Not Disturb, a fullscreen window or mirrored screens
    // (each only when enabled in System Settings → Notifications).
    readonly property bool popupsInhibited: dndActive
        || (settings.inhibitNotificationsWhenFullscreen && settings.fullscreenFocused)
        || (settings.inhibitNotificationsWhenScreensMirrored && settings.screensMirrored)

    // Bumped on every model change: bindings that read images call image(id) with it.
    property int revision: 0

    // Do Not Disturb (shared with System Settings and the stock widget).
    readonly property bool dndActive: (now, settings.notificationsInhibitedByApplication
                                       || (settings.notificationsInhibitedUntil > new Date()))
    readonly property date dndUntil: settings.notificationsInhibitedUntil
    readonly property bool dndByApplication: settings.notificationsInhibitedByApplication

    // ── Group / hide state (view state, not stored) ───────────────────────
    property var expanded: ({})
    property var hidden: ({})

    function setExpanded(groupKey, on) {
        const e = Object.assign({}, expanded);
        if (on)
            e[groupKey] = true;
        else
            delete e[groupKey];
        expanded = e;
    }
    function collapseAll() { expanded = {} }

    // ── Model ─────────────────────────────────────────────────────────────
    property NM.Settings settings: NM.Settings {
        live: true
    }

    property NM.Notifications model: NM.Notifications {
        showExpired: true
        showDismissed: true
        showAddedDuringInhibition: true
        showJobs: service.settings.jobsInNotifications
        sortMode: NM.Notifications.SortByDate
        groupMode: NM.Notifications.GroupDisabled
        blacklistedDesktopEntries: service.settings.historyBlacklistedApplications
        blacklistedNotifyRcNames: service.settings.historyBlacklistedServices
        urgencies: service.settings.lowPriorityHistory
                   ? (NM.Notifications.LowUrgency | NM.Notifications.NormalUrgency | NM.Notifications.CriticalUrgency)
                   : (NM.Notifications.NormalUrgency | NM.Notifications.CriticalUrgency)

        onRowsInserted: service.scheduleRead()
        onRowsRemoved: service.scheduleRead()
        onDataChanged: service.scheduleRead()
        onModelReset: service.scheduleRead()
        onLayoutChanged: service.scheduleRead()
    }

    // Notifications that may still pop up: not expired, not dismissed.
    property NM.Notifications popupModel: NM.Notifications {
        showExpired: false
        showDismissed: false
        showAddedDuringInhibition: false
        showJobs: service.settings.jobsInNotifications
        sortMode: NM.Notifications.SortByDate
        groupMode: NM.Notifications.GroupDisabled
        blacklistedDesktopEntries: service.settings.popupBlacklistedApplications
        blacklistedNotifyRcNames: service.settings.popupBlacklistedServices
        urgencies: service.settings.lowPriorityPopups
                   ? (NM.Notifications.LowUrgency | NM.Notifications.NormalUrgency | NM.Notifications.CriticalUrgency)
                   : (NM.Notifications.NormalUrgency | NM.Notifications.CriticalUrgency)

        onRowsInserted: service.scheduleRead()
        onRowsRemoved: service.scheduleRead()
        onDataChanged: service.scheduleRead()
        onModelReset: service.scheduleRead()
        onLayoutChanged: service.scheduleRead()
    }

    onLastReadChanged: scheduleRead()
    onPopupsInhibitedChanged: scheduleRead()
    Component.onCompleted: read()

    property bool _readPending: false
    function scheduleRead() {
        if (_readPending)
            return;
        _readPending = true;
        Qt.callLater(read);
    }

    function _ms(d) {
        const t = d ? new Date(d).getTime() : NaN;
        return isNaN(t) ? 0 : t;
    }

    function read() {
        _readPending = false;
        items = readModel(model);
        readPopups();
        // Forget hidden / expanded entries that no longer exist.
        const ids = {};
        items.forEach(n => ids[n.id] = true);
        const h = {};
        for (const id in hidden) {
            if (ids[id])
                h[id] = true;
        }
        if (Object.keys(h).length !== Object.keys(hidden).length)
            hidden = h;
        revision++;
    }

    // Ids the banners have already handled (popped up, expired or held back), so a
    // notification never pops up twice and its sound plays once.
    property var _seen: ({})
    // Ids that never get a banner (arrived during DND, while the center was open, or
    // before the widget started). They are *not* expired: expiring tells the app the
    // notification is closed, and its actions and reply would vanish from the center.
    property var _quiet: ({})
    property bool _seeded: false

    function readPopups() {
        const all = readModel(popupModel);
        const ctx = { inhibited: popupsInhibited, criticalInDnd: settings.criticalPopupsInDoNotDisturbMode,
                      whitelist: settings.doNotDisturbPopupWhitelistedApplications };
        const seen = _seen;
        const shown = [];
        for (const n of all) {
            const isNew = !seen[n.id];
            seen[n.id] = true;
            if (!_seeded)             // already there when the widget started: no banner
                _quiet[n.id] = true;
            if (_quiet[n.id])
                continue;
            if (isNew) {
                const allowed = Popups.allowed(n, ctx);
                if (allowed && (!centerOpen || soundWhileCenterOpen))
                    soundForNew(n);
                if (centerOpen || !allowed) {
                    _quiet[n.id] = true;   // straight to the center, actions intact
                    continue;
                }
            }
            shown.push(n);
            // Time on screen (also for banners waiting in the deck). A running job has
            // none; when it finishes, its time starts.
            // An update (replace) restarts the time, like macOS.
            const t = bannerTimeout(n);
            const updated = _shownTime[n.id] !== undefined && _shownTime[n.id] !== n.time;
            _shownTime[n.id] = n.time;
            if (t <= 0)
                delete _deadlines[n.id];
            else if (!_deadlines[n.id] || (updated && !_held[n.id]))
                _deadlines[n.id] = Date.now() + t;
        }
        _seeded = true;
        // Forget ids the server no longer knows.
        const live = {};
        items.forEach(n => live[n.id] = true);
        all.forEach(n => live[n.id] = true);
        for (const id in seen) {
            if (!live[id]) {
                delete seen[id];
                delete _shownTime[id];
                delete _quiet[id];
            }
        }
        popupItems = shown;
    }

    function soundForNew(n) {
        const s = Popups.soundFor(n, { enabled: sounds, inhibited: settings.notificationSoundsInhibited,
                                       mode: soundMode, defaultSound: defaultSound, criticalSound: criticalSound });
        if (s.kind === "none" || !Popups.soundAllowedAt(Date.now(), _lastSound, 400))
            return;
        _lastSound = Date.now();
        if (s.kind === "hint")
            playSound(n.id);
        else
            player.play(s.sound, n.critical ? "dialog-warning" : "message-new-instant");
    }

    // ── Banner timeouts ───────────────────────────────────────────────────
    property var _deadlines: ({})      // id → ms when the banner expires
    property var _held: ({})           // ids under the pointer: they wait
    property var _shownTime: ({})      // id → time (created/updated) when last read
    function holdBanner(id, on) {
        if (on) {
            _held[id] = true;
            return;
        }
        delete _held[id];
        const n = popupItems.find(p => p.id === id);
        const t = n ? bannerTimeout(n) : 0;
        if (t > 0)
            _deadlines[id] = Date.now() + t;   // leaving restarts the full time
    }
    property Timer _expiry: Timer {
        interval: 250
        repeat: true
        running: service.popupItems.length > 0
        onTriggered: {
            const now = Date.now();
            for (const id in service._deadlines) {
                if (!service._held[id] && now >= service._deadlines[id]) {
                    delete service._deadlines[id];
                    service.expire(Number(id));
                }
            }
        }
    }

    function readModel(m) {
        const R = NM.Notifications;
        const lastReadMs = _ms(lastRead);
        const out = [];
        for (let r = 0; r < m.rowCount(); ++r) {
            const idx = m.index(r, 0);
            const d = role => m.data(idx, role);
            const type = d(R.TypeRole);
            if (type !== R.NotificationType && type !== R.JobType)
                continue;
            const created = _ms(d(R.CreatedRole));
            const time = Math.max(created, _ms(d(R.UpdatedRole)));
            const names = d(R.ActionNamesRole) || [];
            const labels = d(R.ActionLabelsRole) || [];
            const actions = [];
            for (let i = 0; i < names.length; ++i)
                actions.push({ id: names[i], label: labels[i] || names[i] });
            const jobState = d(R.JobStateRole);
            const appName = d(R.ApplicationNameRole) || "";
            const desktopEntry = d(R.DesktopEntryRole) || "";
            const hints = d(R.HintsRole) || {};
            out.push({
                id: d(R.IdRole),
                type: type === R.JobType ? "job" : "notification",
                summary: d(R.SummaryRole) || "",
                body: d(R.BodyRole) || "",
                appName: appName,
                groupKey: desktopEntry || appName,
                iconSource: d(R.ApplicationIconNameRole) || d(R.IconNameRole) || "",
                hasImage: !!d(R.ImageRole),
                time: time,
                urgency: d(R.UrgencyRole) || 0,
                critical: d(R.UrgencyRole) === R.CriticalUrgency,
                actions: JSON.stringify(actions),
                hasDefault: !!d(R.HasDefaultActionRole),
                closable: d(R.ClosableRole) !== false,
                percentage: d(R.PercentageRole) || 0,
                jobRunning: type === R.JobType && jobState !== R.JobStateStopped,
                suspended: jobState === R.JobStateSuspended,
                suspendable: !!d(R.SuspendableRole),
                killable: !!d(R.KillableRole),
                unread: created > lastReadMs,
                desktopEntry: desktopEntry,
                hasReply: !!d(R.HasReplyActionRole),
                replyLabel: d(R.ReplyActionLabelRole) || "",
                replyPlaceholder: d(R.ReplyPlaceholderTextRole) || "",
                hasSoundHint: !!(hints["sound-name"] || hints["sound-file"]),
                suppressSound: hints["suppress-sound"] === true,
                timeout: d(R.TimeoutRole) === undefined ? -1 : d(R.TimeoutRole)
            });
        }
        return out;
    }

    // ── Lookup ────────────────────────────────────────────────────────────
    // { m: model, idx: QModelIndex } of notification `id`. The popup model is searched
    // too: an app kept out of the history still has banners.
    function locate(id) {
        for (const m of [model, popupModel]) {
            for (let r = 0; r < m.rowCount(); ++r) {
                const idx = m.index(r, 0);
                if (m.data(idx, NM.Notifications.IdRole) === id)
                    return { m: m, idx: idx };
            }
        }
        return null;
    }

    // The notification's image (a QImage, for QImageItem), or undefined.
    function image(id) {
        const l = locate(id);
        return l ? l.m.data(l.idx, NM.Notifications.ImageRole) : undefined;
    }

    function idsOf(row) {
        return Grouping.idsOf(row, items, { now: now, groupByApp: groupByApp, hidden: hidden });
    }

    // ── Actions ───────────────────────────────────────────────────────────
    function _with(id, fn) {
        const l = locate(id);
        if (l)
            fn(l.m, l.idx);
    }
    function close(id) { _with(id, (m, i) => m.close(i)) }
    function closeMany(ids) { ids.forEach(close) }
    // Banner gone, notification kept in the center.
    function expire(id) {
        for (let r = 0; r < popupModel.rowCount(); ++r) {
            const idx = popupModel.index(r, 0);
            if (popupModel.data(idx, NM.Notifications.IdRole) === id) {
                popupModel.expire(idx);
                return;
            }
        }
    }
    function invokeDefault(id) { _with(id, (m, i) => m.invokeDefaultAction(i, NM.Notifications.Close)) }
    function invokeAction(id, actionId) { _with(id, (m, i) => m.invokeAction(i, actionId, NM.Notifications.Close)) }
    function reply(id, text) { _with(id, (m, i) => m.reply(i, text, NM.Notifications.Close)) }
    function configure(id) { _with(id, (m, i) => m.configure(i)) }
    function suspendJob(id) { _with(id, (m, i) => m.suspendJob(i)) }
    function resumeJob(id) { _with(id, (m, i) => m.resumeJob(i)) }
    function killJob(id) { _with(id, (m, i) => m.killJob(i)) }
    // The app's own sound hint (sound-name / sound-file), through Plasma (libcanberra).
    function playSound(id) { _with(id, (m, i) => m.playSoundHint(i)) }
    function bannerTimeout(row) {
        return Popups.timeout(row, { defaultTimeout: settings.popupTimeout, permanentJobs: settings.permanentJobPopups });
    }

    // "Clear all", undoable: everything but running jobs is hidden now and closed
    // when commitClear() runs (after Tokens.undoDelay), unless undoClear() came first.
    property var pendingClear: []
    function clearAll() {
        commitClear();
        const ids = items.filter(n => !(n.type === "job" && n.jobRunning) && n.closable && !hidden[n.id])
                         .map(n => n.id);
        const h = Object.assign({}, hidden);
        ids.forEach(id => h[id] = true);
        hidden = h;
        pendingClear = ids;
        return ids.length;
    }
    function undoClear() {
        const h = Object.assign({}, hidden);
        pendingClear.forEach(id => delete h[id]);
        hidden = h;
        pendingClear = [];
    }
    function commitClear() {
        const ids = pendingClear;
        pendingClear = [];
        closeMany(ids);
    }

    // ── Do Not Disturb ────────────────────────────────────────────────────
    // `until`: a Date, or null for "until I turn it off" (one year, like the stock widget).
    function setDnd(until) {
        let d = until;
        if (!d) {
            d = new Date();
            d.setFullYear(d.getFullYear() + 1);
        }
        settings.notificationsInhibitedUntil = d;
        settings.save();
        now = Date.now();
    }
    function clearDnd() {
        settings.notificationsInhibitedUntil = undefined;
        settings.revokeApplicationInhibitions();
        settings.save();
        now = Date.now();
    }
}
