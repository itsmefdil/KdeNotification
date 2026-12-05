# KdeNotification — Design

A KDE Plasma 6 widget that **replaces the stock Notifications widget**: macOS-style
banners that slide in from the right edge, and a **Notification Center** sidebar that
slides in from the right like [KdeTodoSidebar](https://github.com/itsmefdil/KdeTodoSidebar).
It is the fourth sibling of KdeControlPanelTahoe, KdeTodoSidebar and KdeStatusBar and
follows the same rules: **smooth** (one motion vocabulary, no stutter) and **tidy** (all
sizes, colors and durations come from `Tokens.qml`).

- Target: Plasma 6.0+ (developed on 6.6.7, Wayland), Qt 6, KF6. Pure QML for v1 (see §9
  for the one optional compiled piece).
- Plugin ID: `io.github.itsmefdil.kdenotification`
- License: GPL-3.0-or-later

---

## 1. What it replaces, and how

Plasma's notification **server** (`org.freedesktop.Notifications`, history, jobs, Do Not
Disturb, per-app rules) lives in `libnotificationmanager`, inside plasmashell. The stock
widget (`org.kde.plasma.notifications`, compiled into a `.so`) is only a **client** of it:
it draws the popups and the history list.

KdeNotification is a second client of the same library, through its public QML module
`org.kde.notificationmanager`:

| Type | Used for |
|------|----------|
| `Notifications` (model) | two instances: *popup model* (banners) and *history model* (center) |
| `Settings` | DND, popup timeout, per-app rules, fullscreen/screen-sharing inhibition — the same settings as *System Settings → Notifications*, so nothing is duplicated |
| `Server` | `valid` / `currentOwner` to detect another daemon (dunst, mako, …) |
| `Job` | file transfer progress (Dolphin, KIO) |

Consequences:

- Apps, `notify-send`, KDE Connect, portals: unchanged; everything keeps working.
- Rules set in System Settings (per-app banners off, "show in history", DND whitelist)
  are honored automatically because the models read them.
- **The stock Notifications widget must be removed** from every panel (and from the
  KdeStatusBar setup, where it was only there for popup positioning). Two clients = two
  popups for each notification. The README states this; the widget shows a one-time hint
  in its settings if `Server.valid` is false or another owner holds the service.

## 2. Panel icon

```
… [🔔] …      normal
… [🔔•] …     unread notifications (dot, not a number — macOS keeps the bar calm)
… [☾] …      Do Not Disturb on (moon replaces the bell)
… [🔔◔] …     a job is running (thin progress ring around the bell)
```

Same pattern as KdeTodoSidebar: the icon is the full representation shown inline in the
panel; there is no Plasma popup. Left click toggles the Notification Center, middle click
toggles DND (same as the stock widget), and the widget's Plasma activation shortcut
(default suggestion `Meta+N`) toggles the center from the keyboard.

## 3. Banners (popups)

```
                                   ┌─────────────────────────────────┐ ← 8 px below panel
                                   │ [icon]  Slack            now  ✕ │    8 px from edge
                                   │         #design                  │
                                   │         Ana: the new mock is up… │ [thumb]
                                   └─────────────────────────────────┘
                                   ┌─────────────────────────────────┐ ← 8 px gap
                                   │ [icon]  Dolphin                  │
                                   │         Copying 3 files          │
                                   │         ▓▓▓▓▓▓▓▓▓▓░░░░░  62 %    │
                                   └─────────────────────────────────┘
                                    ╰───────────────────────────────╯ ← stack edge:
                                                                        "+2 more"
```

### Card anatomy (macOS Sonoma/Tahoe banner)

- 356 px wide, radius 18, padding 12/14, translucent surface (§7), 1 px inner hairline
  and a soft shadow (y 6, blur 24, 18 % black).
- Left: **app icon** 32 px (`applicationIconName`, else `iconName`). If the notification
  carries a person/avatar image (`image` with an app icon also present), the image is the
  main 32 px picture and the app icon becomes a 14 px badge on its corner — the macOS
  Messages look.
- Title row: app name in semibold 13 px, relative time ("now", "2m") right-aligned in
  secondary color. Summary semibold 13 px, body regular 13 px, max 4 lines, elided.
  Body is rich text limited to `b i u a`, the same subset Plasma allows.
- Right: optional **thumbnail** 40 px, radius 8, for images and screenshot URLs.
- **Hover**: a round ✕ (20 px) fades in on the top-left corner, like macOS; the timeout
  pauses (`stopTimeout`) and resumes on leave (`startTimeout`).
- **Actions**: hidden until hover, then the card grows by one row of pill buttons
  (max 3; more go into an "Options ▾" menu). Critical notifications show the row always.
- **Inline reply** (`hasReplyAction`): a "Reply" pill turns into a text field inside the
  card; the window takes keyboard focus only while the field is open (§6).
- **Click** on the card = default action (or open the app via `desktopEntry`), then the
  banner leaves. **Drag right** dismisses (follows the pointer; past 35 % of the width or
  a fast flick it flies out, else it springs back). Drag works with touchpads and touch.

### Stack

- Newest on top; older banners move down with the displace animation.
- At most `maxBanners` (default 3) fully visible. Older ones collapse into a **deck**
  behind the last card: two slivers, scaled 0.95 / 0.90, offset 6 / 12 px, with a
  "+N more" label. Clicking the deck opens the Notification Center.
- A banner replaced by the app (`notificationReplaced`, e.g. a progress or a chat
  update) morphs in place: text cross-fades, height animates; it does not re-enter.
- Timeouts come from the server (per-app or the user's default); critical = no timeout;
  low urgency = no banner unless *Settings → low priority popups* is on.
- Jobs show one banner while running (if *jobs in notifications* is on) and leave on
  completion unless *permanent job popups* is set; the finished job stays in the center.

## 4. Notification Center (sidebar)

Same window, gap and motion as KdeTodoSidebar; width configurable (default 380).

```
┌────────────────────────────────────┐
│ Notifications          ☾   Clear all│  ← header: DND toggle (with "until…" menu)
├────────────────────────────────────┤
│ IN PROGRESS                         │
│ ┌────────────────────────────────┐ │
│ │ Dolphin  Copying 3 files  62 % ⏸✕│ │  ← jobs: pause / cancel, details on click
│ └────────────────────────────────┘ │
│ TODAY                               │
│ ┌────────────────────────────────┐ │
│ │ [Slack]  #design          2m   │ │  ← group of 4: deck look (2 slivers below)
│ │ Ana: the new mock is up…       │ │     click = expand
│ └────────────────────────────────┘ │
│  ╰──────────────────────────────╯  │
│ ┌────────────────────────────────┐ │
│ │ [Mail]   Invoice #1042    1h   │ │
│ └────────────────────────────────┘ │
│ YESTERDAY                           │
│ …                                   │
│                                     │
│          No more notifications      │
└────────────────────────────────────┘
```

- Sections: *In progress* (jobs), *Today*, *Yesterday*, *Earlier* (by `created`).
- Grouping: `groupMode: GroupApplicationsFlat`. A collapsed group shows its newest card
  plus the deck slivers; expanded, the cards spread with the displace animation and a
  group header appears ("Slack — Show less  ✕"). ✕ clears the group.
- Every card: hover ✕ (clear one), actions, reply, drag right to clear, click = default
  action (closes the center).
- Header: **DND** button with a menu: *For 1 hour*, *Until tomorrow morning*, *Until I
  turn it off* — writes `Settings.notificationsInhibitedUntil`, exactly like the stock
  widget, so KdeControlPanelTahoe and System Settings stay in sync. "Clear all" asks
  nothing, but shows a 4 s "Undo" bar (cleared items are hidden first and closed when the
  bar goes away).
- Opening the center marks everything read (`lastRead = now`), which clears the dot.
- While the center is open, new notifications appear at the top of the list instead of
  as banners (macOS does the same).
- Empty state: a large muted bell and "No Notifications".
- Closing: icon click, Esc, focus loss, or shortcut — the KdeTodoSidebar rules (incl.
  the 300 ms re-open guard).

## 5. Motion

| What | Duration | Curve |
|------|----------|-------|
| Banner in | 420 ms | OutQuint from `x = width + gap`, opacity 0 → 1, scale 0.98 → 1 |
| Banner out (timeout, ✕) | 260 ms | InCubic to the right, opacity → 0 |
| Banner flick out | from velocity | linear decel; spring back = 300 ms OutBack(1.2) |
| Stack displace / grow | 280 ms | OutCubic |
| Deck expand / collapse | 320 ms | OutQuint, slivers fan out to full cards |
| Hover ✕ and action row | 140 ms | OutCubic |
| Center in / out | 380 / 240 ms | OutQuint / InCubic (identical to KdeTodoSidebar) |
| Replace morph | 200 ms | cross-fade + height |

All durations become 0 when animations are off (widget setting or Plasma's global
animation speed). One `Tokens.motion` object holds them for both windows.

## 6. Windows

Two layer-shell surfaces (Wayland; X11 = frameless `Qt.Tool` windows, untested, as in
the siblings):

| Window | Anchors | Layer | Keyboard | Size |
|--------|---------|-------|----------|------|
| Banner window | top + right | Overlay | None (OnDemand while a reply field is open) | width fixed, **height = stack height** |
| Center window | top + bottom + right | Top | OnDemand | as KdeTodoSidebar |

- `exclusionZone: 0` on both: they stay below the top panel and never push windows.
- **Click-through**: QML cannot set an input mask, so the banner window is never larger
  than its cards. It grows *before* a card enters and shrinks *after* one leaves; the
  slide happens inside the window, so motion is still render-thread smooth (the
  KdeTodoSidebar technique). With no banners the window is hidden, not just empty.
- Banners appear on the screen of the panel holding the widget (option: the screen with
  the active window).
- Overlay layer so critical banners show over fullscreen apps; normal ones are already
  suppressed by the server when *inhibit when fullscreen* is set.
- `Settings.popupPosition` is ignored on purpose: banners are always top-right,
  matching the slide direction. (Bottom-right can be an option later.)

## 7. Look

- Surface: `Kirigami.Theme.backgroundColor` at 82 % opacity (light) / 78 % (dark), plus
  a 6 % white top highlight gradient — the macOS "material" without real blur. See §9.
- Text: primary / secondary from Kirigami; secondary at 60 % on the material.
- Colors come from the Plasma color scheme, accent from `Kirigami.Theme.highlightColor`;
  critical cards get a 3 px accent rail in `negativeTextColor`.
- Font: the system font at 13 px / semibold for titles, like the siblings.
- Icons: theme icons for apps; bundled `kn-*.svg` glyphs for bell, moon, ✕, chevrons,
  so they match KdeStatusBar's glyph weight.

## 8. Settings (Configure…)

| Page | Options |
|------|---------|
| General | Max visible banners (1–5, default 3), banner width (320–420), center width, open banners on: panel screen / active screen |
| Sound | See §8.1 |
| Appearance | Material opacity, show thumbnails, show relative time, animations on/off |
| Behavior | Group by app, expand newest group, hide banners while center is open |
| Applications | Button that opens *System Settings → Notifications* (per-app rules stay there) |

Stored in the widget's `main.xml`; DND and per-app rules are **not** duplicated.

### 8.1 Sound

```
┌ Sound ───────────────────────────────────────────────────────┐
│ Play notification sounds                              [ ●  ] │
│                                                              │
│ Play a sound for   (•) Only when the app asks for one        │
│                    ( ) Every notification (like macOS)       │
│                                                              │
│ Default sound      [ Message (Ocean)           ▾ ]   [ ▶ ]   │
│ Critical sound     [ Warning (Ocean)           ▾ ]   [ ▶ ]   │
│                    list: theme sounds + "Custom file…"       │
│                                                              │
│ Volume             🔈 ━━━━━●━━━━━━━━━━━━━━━  21 %   [mute]   │
│                    Shared with System Settings → Sound →     │
│                    "Notification Sounds".                    │
│                                                              │
│ ☐ Also play while the Notification Center is open           │
└──────────────────────────────────────────────────────────────┘
```

**Rules** (in `SoundPlayer.qml`, called by the service once per *new* notification —
never for a replace/update, a job, or a notification added while DND/inhibited):

1. Master switch off, `Settings.notificationSoundsInhibited`, or hint
   `suppress-sound` → silent.
2. The notification carries `sound-file` / `sound-name` → `playSoundHint(index)`
   (Plasma's own path, libcanberra). The app's choice always wins.
3. Else, mode *Every notification* and urgency ≥ normal → play the default sound
   (critical → the critical sound). Low urgency never plays.
4. At most one sound per 400 ms, so a burst of 6 notifications plays once.

**Playback of our own sounds**: `pw-play --media-role Notification <file>` through
Plasma5Support's `executable` engine (as KdeTodoSidebar's `FileIO`), with `paplay
--property=media.role=event` as fallback. Verified: both land on the same
`sink-input-by-media-role:event` stream as libcanberra, so **one volume slider controls
every notification sound**. (QtMultimedia `SoundEffect` was rejected: it can't set the
media role, so the system slider would not apply.)

**Sound names → files**: theme from `kdeglobals [Sounds] Theme` (default `ocean`), then
`freedesktop`; looked up as `/usr/share/sounds/<theme>/stereo/<name>.{oga,ogg,wav}`
and the same under `~/.local/share/sounds`. The default list: Message
(`message-new-instant`), Mail (`message-new-email`), Bell (`bell`), Complete
(`complete`), Information (`dialog-information`), Warning (`dialog-warning`). A custom
file is stored as an absolute path; if it disappears we fall back to the default.

**Volume**: `StreamRestoreModel` from `org.kde.plasma.private.volume` (plasma-pa), row
`sink-input-by-media-role:event` — the same object the stock Audio Volume widget and
KdeStatusBar's Sound menu change. The slider writes `PulseObject.volume` (0–65536 =
`PulseAudio.NormalVolume`) and `muted`; it is **not** a second, private volume. Checked
read-only on the dev machine: the row exists, volume = 13763 (21 %). If plasma-pa is
missing, the slider row is hidden and an "Open Sound settings" button is shown instead.

The ▶ buttons and moving the slider play the selected sound once (debounced 300 ms),
so the user hears the real level.

## 9. Blur (optional, decided after M0)

Real frosted glass needs `KWindowEffects::enableBlurBehind()` with a region per card,
which QML cannot call. Options:

1. **v1 without blur** (pure QML, `.plasmoid` installable from the KDE Store) — the
   translucent material in §7. **Chosen for v1.**
2. A tiny C++ QML module (one `BlurRegion` item, ~80 lines) built like KdeStatusBar's
   plugin. The QML falls back to option 1 when the module is missing, so the store
   package keeps working.

## 10. Files

```
package/contents/ui/
  main.qml                  PlasmoidItem, owns NotificationService + both windows
  CompactRepresentation.qml bell / moon / dot / job ring
  service/NotificationService.qml  popup + history models, Settings, actions
  service/SoundPlayer.qml   §8.1 rules, sound-name lookup, pw-play / paplay
  banner/BannerWindowBase.qml, BannerWindowWayland.qml, BannerWindowX11.qml
  banner/BannerStack.qml    layout, deck, grow-before / shrink-after window sizing
  center/CenterWindow*.qml  copied from KdeTodoSidebar's SidebarWindow*
  center/CenterContent.qml  header, sections, empty state
  center/GroupDeck.qml      collapsed / expanded app group
  cards/NotificationCard.qml  shared by banner and center (mode: banner | center)
  cards/JobCard.qml, ActionRow.qml, ReplyField.qml, SwipeDismiss.qml
  theme/Tokens.qml          sizes, colors, motion
  config/ConfigGeneral.qml, ConfigSound.qml, ConfigAppearance.qml, ConfigBehavior.qml
```

`NotificationService.qml` is the only file that talks to `org.kde.notificationmanager`;
cards get plain properties and call service functions (`dismiss(id)`, `invoke(id,
action)`, `reply(id, text)`), which keeps them testable with fake data.

## 11. Testing

- `scripts/test.sh` — qmltestrunner: stack layout math (visible / deck / window height),
  section bucketing by date, relative time text, swipe threshold, sound rules (§8.1:
  which notifications play, hint vs default, 400 ms burst limit) with a fake player,
  with a fake service.
- `scripts/send-samples.sh` — `notify-send` / `gdbus` presets: plain, long body, image,
  actions, reply (KDE Connect style), critical, replace-in-place, burst of 6, a fake job.
- `scripts/screenshot.sh banner|stack|center|group|empty` — `plasmawindowed` +
  `grabToImage`, as in the siblings.
- Manual: Dolphin copy (job), Firefox / Telegram (actions, images), DND on/off from
  KdeControlPanelTahoe, fullscreen video.

## 12. Risks and milestones

| ID | Risk | Check in M0 |
|----|------|-------------|
| R1 | Our `Notifications` model must make the in-process server register `org.freedesktop.Notifications` when the stock widget is gone | remove stock widget, add ours, `notify-send`, `busctl --user status org.freedesktop.Notifications` |
| R2 | Resizing a layer-shell window per banner without flicker | burst of 6 notifications |
| R3 | `image` role is a `QImage`; render via `QImageItem` (`org.kde.kquickcontrolsaddons`, present) | avatar notification |
| R4 | Sounds: the stock widget triggers them; we must call `playSoundHint` ourselves | Telegram / KDE Connect |
| R5 | Keyboard focus for inline reply on a None→OnDemand switch | KDE Connect SMS reply |

- **M0** spike: R1–R5 in a throwaway plasmoid (done, see §13).
- **M1** Notification Center (built first: it shows no popups of its own, so it can
  run next to the stock widget): sections, groups, jobs, DND menu, clear + undo,
  unread dot. *Status 2026-12-05: done (v0.1.0) except a manual check of job cards.*
- **M2** banners: card, stack, deck, swipe, timeout/hover, actions, click. Only from
  here on must the stock widget be removed. *Status 2026-12-05: done (v0.2.0), incl.
  the app's own sound hints (`playSoundHint`) and DND / fullscreen / mirrored-screen
  holds; the §8.1 sound page comes with M3.*
- **M3** reply, replace morph, sound (§8.1: rules, default/critical sound, volume
  slider), multi-screen, settings pages.
  *Status 2026-12-05: done — sound page (v0.3.0), inline reply (v0.4.0), replace
  morph and banner screen choice (v0.5.0).*
- **M4** tests, screenshots, README, v1.0.0 release (same CI as KdeTodoSidebar).

## 13. M0 results (2026-12-05)

Decisions: v1 without blur, bell icon + `Meta+N`, banners top-right only.

The spike (deleted after M0) ran in `plasmawindowed` on a private session bus
(`dbus-run-session`), so the panel's real notification widget is never touched.

| ID | Result |
|----|--------|
| R1 | ✅ Instantiating `NM.Notifications` makes the in-process server take `org.freedesktop.Notifications` (`busctl` owner = the spike's process); `Server.valid` = true. |
| R2 | ✅ Layer surface anchored top + right on the Overlay layer sits right below the top panel; height follows the stack (16 → 91 → 174 … 506 for a burst of 6). Flicker: none seen in screenshots; to be re-checked with the real slide-in. |
| R3 | ✅ `image-path` (and `image-data`) arrive as the `image` role; `QImageItem` paints it (96×96). The JS value of `model.image` is `undefined` — test `QImageItem["null"]`, not the role. |
| R4 | ✅ `playSoundHint(index)` plays through libcanberra: a sink input `media.role = event` (`sink-input-by-media-role:event`) appears for the sound. Its volume is the system's *Notification Sounds* level, not ours — on the dev machine it was 21 % (−40 dB), which is why nothing was heard. |
| R5 | ✅ Tapping the reply field switches `keyboardInteractivity` None → OnDemand, `requestActivate()` makes the banner window active and the field gets `activeFocus`. Switch back to None after send / Esc / leaving the card. |

Learned on the way:

- The server **closes notifications with actions when the sending process exits**
  (`gdbus call` → gone in <0.5 s). Test tools must keep the sender alive
  (`notify-send --wait`).
- `notify-send` without a desktop entry gives an empty `applicationIconName`; fall back
  to `iconName`, then a generic glyph.
- Model methods take a `QModelIndex` (`model.index(row, 0)`), except
  `startTimeout(uint id)`. The newest notification is row 0 with `SortByDate`.
- All roles from §3 exist with these names: `notificationId, summary, body, image,
  iconName, applicationName, applicationIconName, desktopEntry, actionNames,
  actionLabels, hasDefaultAction, hasReplyAction, replyPlaceholderText, urgency,
  timeout, created, updated, type, percentage, jobState, isGroup, groupChildrenCount,
  closable, resident, transient, urls, read, expired, dismissed`.

## 14. M1 notes (Notification Center)

- The history honors *System Settings → Notifications → Applications*: on the dev
  machine "Other applications" (`@other`, no desktop entry) is kept out of the history,
  so a plain `notify-send` never shows up. `scripts/send-samples.sh` therefore sends
  with the `desktop-entry` hint of already-known apps.
- `UrgencyRole` is a flag value (Low 1, Normal 2, Critical 4): compare with
  `Notifications.CriticalUrgency`, never a literal.
- Cards are opaque (tinted from the sheet) because a collapsed group's slivers sit
  behind them.
- Verified against the real server on a private bus: Clear All hides, Undo restores,
  commit closes (`NotificationClosed`); actions reach the app (`ActionInvoked`);
  opening the center clears the unread dot.
- Job cards: `org.kde.JobViewServer` / `org.kde.kuiserver` are owned by the widget's
  process, but `kioclient` from a script produced no job view; check with a large
  Dolphin copy.

## 15. M2 notes (banners)

- A ListView lays out only in a *visible* window: the banner window is shown as soon
  as there is a row (with a typical first height) and then follows `contentHeight`.
  The ListView itself is fixed-tall (2000 px) so it creates its delegates; the window
  clips.
- Delegates take their roles as `required property` (`nid` for the id, since a QML
  property can't be named `id`): removed rows keep their values during the remove
  transition, where a `model` reference turns null.
- Timeouts live in the service (`_deadlines`), not in delegates: banners waiting in
  the deck expire too. Hover holds a banner; leaving restarts its full time.
- Swipe = expire (stays in the center); ✕ = close (gone). Click = default action, or
  open the center when there is none or on the deck.
- Popup decisions happen once per notification id (`_seen`): held back by DND or while
  the center is open → expired silently; notifications already present when the
  widget starts never pop up.
- **Stale hover**: a newly shown banner window got the hover state of the last cursor
  position known to plasmashell (from the panel, same process) and never received a
  "leave", so the first banner showed its ✕ and was held forever. Hover now counts
  only after the pointer has really moved inside the banner window
  (`BannerWindowBase.pointerMoved` → `NotificationCard.hoverAllowed`).

## 16. M3 notes (sound)

- `Popups.soundFor()` holds the §8.1 rules (tested); `SoundPlayer.qml` plays our
  sounds with `pw-play --media-role Notification` (fallback `paplay`), name lookup in
  the shell (kdeglobals theme → ocean → freedesktop), unsafe names rejected, a missing
  custom file falls back. Verified: a plain notification in "every notification" mode
  plays `message-new-instant`, a critical one `dialog-warning`, a burst of 4 plays once.
- The Sound page's volume row writes plasma-pa's `PulseObject.volume` of the
  `sink-input-by-media-role:event` stream-restore entry (writable, checked with a
  same-value write). It is loaded through a Loader: without plasma-pa the page shows
  "Open Sound Settings…" instead.
- Test hygiene: `dbus-run-session` leaves the daemons it auto-starts (portals,
  kactivitymanagerd, ksecretd) running on the dead bus; they piled up across runs and
  held pipes open. `scripts/private-bus.sh` runs a command on a private bus and then
  stops every process still attached to *that* bus only.

## 17. M3 notes (inline reply)

- Rows carry `hasReply`, `replyLabel`, `replyPlaceholder`; the card puts a "Reply" pill
  first among its actions and swaps the pills for `ReplyField` (Enter sends, Esc
  cancels). `service.reply()` → `Notifications.reply(index, text, Close)`. Verified on
  a private bus: the sender gets `NotificationReplied(id, "On my way!")`, then the
  notification closes.
- Banner window: `replyingId` → `wantsKeyboard` → layer-shell keyboard OnDemand +
  `requestActivate()` (X11: drops `WindowDoesNotAcceptFocus`); back to None when the
  field closes or the banner goes. A banner with an open field is held (no timeout)
  and shows its hover controls even before the pointer moved.

## 18. M3 notes (replace, screens)

- Replace in place: the card cross-fades its text (`Tokens.morph`) and animates its
  height (`Behavior` on the card, off for the first layout). The service remembers each
  banner's last `time`; when an update changes it, the banner's time restarts (unless
  held). Verified: replaced at t=5 s, gone at t=10 s, one banner throughout.
- Banner screen: *Settings → General → Show banners on*: the panel's screen (default)
  or the active window's. The latter loads a `TaskManager.TasksModel` only when chosen
  and maps `activeTask`'s `ScreenGeometry` centre to a Qt screen; the screen is set
  when the banner window is about to appear (layer surfaces bind to an output on map).

## 19. Expire vs hide (found before 1.0.0)

Expiring a notification tells the app it is closed (`NotificationClosed`, reason
expired), and Plasma drops its actions and reply from the history. So banners only
expire on their own timeout or a swipe. Notifications that never get a banner (during
DND, while the center is open, or present when the widget starts) are kept *quiet*
(`_quiet`) instead, and while the center is open the banners just step aside
(`bannerRows` is empty, their time keeps running). Their Reply and other actions stay
usable from the center.
