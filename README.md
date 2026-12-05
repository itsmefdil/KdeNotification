# KdeNotification

A KDE Plasma 6 panel widget that replaces the stock **Notifications** widget with
**macOS-style notifications**: banners that slide in from the top-right corner, and a
**Notification Center** that slides in from the right edge of the screen.

![Banners (left) and the Notification Center (right)](docs/screenshots/overview.png)

<sub>Screenshots use sample notifications (`scripts/send-samples.sh`, `scripts/screenshot.sh`).</sub>

## Features

- **Banners** in the top-right corner, below the panel: app icon (or the sender's
  picture with the app icon as a badge), title, text, time.
  - Newest on top, up to 3 at once (configurable); older ones stack behind the last
    card as a deck ("4 more notifications").
  - Hover holds a banner and shows ✕ and its actions. Click runs the default action,
    swipe right puts it away (it stays in the Notification Center), ✕ clears it.
  - Critical notifications stay until you act and get a red rail.
- **Notification Center**, a full-height sheet that slides in from the right edge
  (click the bell, press a global shortcut, Esc or click outside to close):
  - sections *In Progress* (file copies with progress, pause and cancel), *Today*,
    *Yesterday*, *Earlier*;
  - notifications from the same app stack into a deck; click to expand, "Show less"
    and ✕ to clear the group;
  - swipe or ✕ to clear one, **Clear All** with a few seconds to undo.
- **Inline reply** for apps that support it (Telegram, KDE Connect SMS, …), from a banner
  or from the center.
- **Do Not Disturb** for 1 hour, until this evening, until tomorrow morning or until
  turned off; middle-click the bell to toggle it.
- **Sounds**: the app's own sound, or (optional) a sound for every notification like
  macOS, with a default and a critical sound, and the system's "Notification Sounds"
  volume right in the settings.
- Updated notifications (progress, chats) change in place with a short cross-fade.
- Panel icon: bell, a dot for unread notifications, a moon in Do Not Disturb, a
  progress ring while a job runs.
- Smooth motion throughout; animations can be turned off.

It is a *client* of Plasma's own notification server (`libnotificationmanager`), like
the stock widget: apps, `notify-send`, KDE Connect and portals keep working, and the
per-application rules, Do Not Disturb and history settings in *System Settings →
Notifications* apply unchanged.

## Install

**From GitHub**: download the `.plasmoid` from the
[latest release](https://github.com/itsmefdil/KdeNotification/releases/latest) and install it:

```bash
kpackagetool6 -t Plasma/Applet -i KdeNotification-*.plasmoid
```

Or build it yourself:

```bash
scripts/package.sh                                   # → build/KdeNotification-<version>.plasmoid
kpackagetool6 -t Plasma/Applet -i build/KdeNotification-*.plasmoid
```

Or from a checkout: `scripts/install.sh`.

Then:

1. **Remove the stock Notifications widget** from your panels (and from the System Tray's
   entries, if it shows there). Otherwise both widgets show a popup for every notification.
2. Right-click the panel → *Add Widgets…* → search for **Notification Center** and drag it
   onto the panel (a top panel suits the top-right banners best).
3. Optional: *Configure… → Keyboard Shortcuts* → e.g. `Meta+N`.

Requirements: KDE Plasma 6.0+ (developed on 6.6, Wayland). Distribution packages, if your
distribution splits them: LayerShellQt QML module (`qml6-module-org-kde-layershell`),
Plasma5Support (custom sounds), plasma-pa (the volume slider; without it the page links to
the Sound settings instead), PipeWire's `pw-play` or PulseAudio's `paplay`. On X11 the
windows are plain always-on-top windows (untested).

## Settings

- **General** — Notification Center width (320–560 px), banners at once (1–5), banners
  on the panel's screen or on the screen with the active window, stack notifications by
  app, slide animation, unread dot, a button to the per-application rules in System
  Settings.
- **Sound** — on/off; a sound only for notifications that ask for one, or for every
  notification; default and critical sound (theme sounds or your own file, with a ▶
  preview); the system's "Notification Sounds" volume (shared with System Settings,
  applies at once); sounds while the center is open.

| | |
|---|---|
| ![An expanded group in the Notification Center](docs/screenshots/expanded.png) | ![Settings → Sound](docs/screenshots/sound.png) |

## Keyboard and mouse

| Input | Action |
|-------|--------|
| click the bell / global shortcut | open / close the Notification Center |
| middle-click the bell | Do Not Disturb on / off |
| Esc | close the center; in a reply field: cancel the reply |
| Enter (reply field) | send the reply |
| swipe a card right | banner: put it away · center: clear it |

## Development

```bash
scripts/install.sh               # install / upgrade into ~/.local/share/plasma/plasmoids
scripts/reload.sh                # install + restart plasmashell (to see changes in the panel)
scripts/preview.sh               # open in its own window
scripts/test.sh                  # unit tests: grouping, sections, banner and sound rules
scripts/lint.sh                  # run qmllint on every QML file
scripts/send-samples.sh          # send sample notifications to the current session
scripts/screenshot.sh [page]     # render center, expanded, empty, sound or banners into build/
scripts/private-bus.sh cmd …     # run cmd on a private D-Bus session and clean up after it
scripts/package.sh               # build build/KdeNotification-<version>.plasmoid
```

`scripts/screenshot.sh` runs the widget in `plasmawindowed` on a private session bus, where
it becomes the notification server, so your real notifications are never touched.
README images: `QT_SCALE_FACTOR=2 SHOT_HEIGHT=600 scripts/screenshot.sh <page>`.

Releasing: bump `Version` in `package/metadata.json`, commit, then push a tag `v<version>`.
GitHub Actions builds the `.plasmoid` and attaches it to a GitHub Release. The KDE Store has
no upload API, so upload that file to store.kde.org by hand.

Layout:

- `package/contents/ui/theme/Tokens.qml` — every size, color and animation duration.
- `package/contents/ui/service/NotificationService.qml` — the only file that talks to
  `org.kde.notificationmanager` (history and popup models, actions, DND, timeouts, sound).
- `package/contents/ui/service/Grouping.js`, `Popups.js` — pure list, banner and sound rules (tested).
- `package/contents/ui/service/SoundPlayer.qml` — plays sounds on the notification audio stream.
- `package/contents/ui/center/` — the Notification Center window and its cards.
- `package/contents/ui/banner/` — the banner window (layer-shell on Wayland).
- `tests/` — qmltestrunner tests.

See [docs/DESIGN.md](docs/DESIGN.md) for the design, motion rules and implementation notes.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
