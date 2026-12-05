.pragma library
.import "Grouping.js" as Grouping

// Pure logic of the banners (popups): which notifications may pop up, for how long,
// and the rows of the banner stack. Tested in tests/tst_popups.qml.

// May notification `n` pop up now?
//   ctx: { inhibited (DND, fullscreen, mirrored screens), criticalInDnd,
//          whitelist: [desktop entries allowed during DND] }
function allowed(n, ctx) {
    if (!ctx.inhibited)
        return true;
    if (n.critical && ctx.criticalInDnd)
        return true;
    return (ctx.whitelist || []).indexOf(n.desktopEntry) >= 0;
}

// How long a banner stays, in ms; 0 = until the user acts.
//   n.timeout: the server's value (-1 = the user's default, 0 = never, > 0 = ms)
//   opts: { defaultTimeout (ms), permanentJobs (bool) }
function timeout(n, opts) {
    if (n.critical)
        return 0;
    if (n.type === "job")
        return (n.jobRunning || opts.permanentJobs) ? 0 : opts.defaultTimeout;
    if (n.timeout > 0)
        return Math.max(n.timeout, 3000);   // shorter than 3 s can't be read
    return n.timeout === 0 ? 0 : opts.defaultTimeout;
}

// Rows of the stack, newest first. At most `max` banners; when there are more, the
// last one is drawn as a deck (slivers + "N more notifications", groupCount = hidden + 1).
function rows(items, max) {
    const sorted = items.slice().sort((a, b) => (b.time - a.time) || (b.id - a.id));
    const shown = sorted.slice(0, Math.max(1, max));
    const overflow = sorted.length - shown.length;
    return shown.map((n, i) => {
        const isJob = n.type === "job" && n.jobRunning;
        const deck = !isJob && overflow > 0 && i === shown.length - 1;
        return Grouping.makeRow(Object.assign({}, n, {
            key: "b" + n.id,
            kind: isJob ? "job" : (deck ? "deck" : "card"),
            section: "banner",
            groupCount: deck ? overflow + 1 : 0
        }));
    });
}

// Which sound a new notification gets (DESIGN §8.1).
//   n: { suppressSound, hasSoundHint, critical, urgency (1 low, 2 normal, 4 critical) }
//   opts: { enabled, inhibited (system: notification sounds off),
//           mode: "app" | "all", defaultSound, criticalSound }
// → { kind: "none" } | { kind: "hint" } (the app's own, via Plasma)
//   | { kind: "file", sound } (ours, see SoundPlayer.qml)
function soundFor(n, opts) {
    if (!opts.enabled || opts.inhibited || n.suppressSound)
        return { kind: "none" };
    if (n.hasSoundHint)
        return { kind: "hint" };
    if (opts.mode !== "all" || n.urgency === 1)
        return { kind: "none" };
    return { kind: "file", sound: n.critical ? opts.criticalSound : opts.defaultSound };
}

// At most one sound per `gap` ms: a burst of notifications plays once.
function soundAllowedAt(now, lastPlayed, gap) {
    return now - lastPlayed >= gap;
}
