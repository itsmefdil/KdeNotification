import QtQuick
import QtTest
import "../package/contents/ui/service/Popups.js" as P

TestCase {
    name: "Popups"

    function n(id, extra) {
        return Object.assign({ id: id, type: "notification", time: 1000 + id, timeout: -1,
                               critical: false, desktopEntry: "app" + id }, extra || {});
    }
    readonly property var opts: ({ defaultTimeout: 5000, permanentJobs: false })

    function test_allowed() {
        verify(P.allowed(n(1), { inhibited: false }));
        verify(!P.allowed(n(1), { inhibited: true, criticalInDnd: true }));
        verify(P.allowed(n(1, { critical: true }), { inhibited: true, criticalInDnd: true }));
        verify(!P.allowed(n(1, { critical: true }), { inhibited: true, criticalInDnd: false }));
        verify(P.allowed(n(1), { inhibited: true, whitelist: ["app1"] }));
    }

    function test_timeout() {
        compare(P.timeout(n(1), opts), 5000);
        compare(P.timeout(n(1, { timeout: 0 }), opts), 0);
        compare(P.timeout(n(1, { timeout: 8000 }), opts), 8000);
        compare(P.timeout(n(1, { timeout: 500 }), opts), 3000);
        compare(P.timeout(n(1, { critical: true, timeout: 8000 }), opts), 0);
        compare(P.timeout(n(1, { type: "job", jobRunning: true }), opts), 0);
        compare(P.timeout(n(1, { type: "job", jobRunning: false }), opts), 5000);
        compare(P.timeout(n(1, { type: "job", jobRunning: false }), { defaultTimeout: 5000, permanentJobs: true }), 0);
    }

    function test_rowsNewestFirst() {
        const r = P.rows([n(1), n(3), n(2)], 3);
        compare(r.map(x => x.id), [3, 2, 1]);
        compare(r.map(x => x.kind), ["card", "card", "card"]);
        compare(r[0].key, "b3");
    }

    function test_rowsOverflowBecomesDeck() {
        const r = P.rows([n(1), n(2), n(3), n(4), n(5)], 3);
        compare(r.map(x => x.id), [5, 4, 3]);
        compare(r[2].kind, "deck");
        compare(r[2].groupCount, 3, "itself + the 2 hidden ones");
    }

    function test_runningJobIsNeverADeck() {
        const r = P.rows([n(1), n(2), n(3, { type: "job", jobRunning: true, time: 0 })], 2);
        compare(r.map(x => x.kind), ["card", "deck"]);
        const j = P.rows([n(1, { time: 0 }), n(2, { type: "job", jobRunning: true, time: 9999 }), n(3, { time: 9998 })], 2);
        compare(j.map(x => x.kind), ["job", "deck"]);
    }

    readonly property var sOpts: ({ enabled: true, inhibited: false, mode: "all",
                                    defaultSound: "bell", criticalSound: "dialog-warning" })

    function test_soundFor() {
        const plain = { urgency: 2 };
        compare(P.soundFor(plain, sOpts), { kind: "file", sound: "bell" });
        compare(P.soundFor({ urgency: 4, critical: true }, sOpts), { kind: "file", sound: "dialog-warning" });
        compare(P.soundFor({ urgency: 2, hasSoundHint: true }, sOpts).kind, "hint", "the app's sound wins");
        compare(P.soundFor({ urgency: 2, hasSoundHint: true }, Object.assign({}, sOpts, { mode: "app" })).kind, "hint");
        compare(P.soundFor(plain, Object.assign({}, sOpts, { mode: "app" })).kind, "none");
        compare(P.soundFor({ urgency: 1 }, sOpts).kind, "none", "low urgency never plays");
        compare(P.soundFor({ urgency: 2, hasSoundHint: true, suppressSound: true }, sOpts).kind, "none");
        compare(P.soundFor(plain, Object.assign({}, sOpts, { enabled: false })).kind, "none");
        compare(P.soundFor({ urgency: 2, hasSoundHint: true }, Object.assign({}, sOpts, { inhibited: true })).kind, "none");
    }

    function test_soundBurstLimit() {
        verify(P.soundAllowedAt(1000, 0, 400));
        verify(!P.soundAllowedAt(1300, 1000, 400));
        verify(P.soundAllowedAt(1400, 1000, 400));
    }
}
