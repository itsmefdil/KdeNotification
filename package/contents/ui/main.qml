import QtQuick
import QtQuick.Window
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kwindowsystem
import org.kde.taskmanager as TaskManager
import "theme"
import "service"

// The widget has no Plasma popup. The panel icon toggles `centerOpen`, and a
// separate window (center/CenterWindow*.qml) slides in from the right screen edge.
// The notification server itself stays Plasma's (libnotificationmanager); this widget
// is a client of it, like the stock Notifications widget.
PlasmoidItem {
    id: root

    property bool centerOpen: false
    // Set when the center closes because it lost focus. A click on the panel icon
    // first deactivates the center and then arrives as a "toggle"; without this
    // guard that click would reopen the center it just closed.
    property double closedByFocusAt: 0

    function toggleCenter() {
        if (!centerOpen && Date.now() - closedByFocusAt < 300)
            return;
        if (!centerOpen) {
            service.now = Date.now();
            const s = panelScreen();
            if (s && centerLoader.item && centerLoader.item.screen !== s)
                centerLoader.item.screen = s;
        }
        centerOpen = !centerOpen;
        // Opening the center reads everything.
        if (centerOpen)
            markRead();
    }

    function markRead() {
        const now = new Date();
        Plasmoid.configuration.lastRead = now.toISOString();
        service.lastRead = now;
    }

    function toggleDnd() {
        if (service.dndActive)
            service.clearDnd();
        else
            service.setDnd(null);
    }

    NotificationService {
        id: service
        groupByApp: Plasmoid.configuration.groupByApp
        centerOpen: root.centerOpen
        maxBanners: Plasmoid.configuration.maxBanners
        sounds: Plasmoid.configuration.sounds
        soundMode: Plasmoid.configuration.soundMode
        defaultSound: Plasmoid.configuration.defaultSound
        criticalSound: Plasmoid.configuration.criticalSound
        soundWhileCenterOpen: Plasmoid.configuration.soundWhileCenterOpen
        lastRead: {
            const d = new Date(Plasmoid.configuration.lastRead);
            return isNaN(d.getTime()) ? new Date(0) : d;
        }
    }

    // Relative times ("2m"), Do Not Disturb expiry and the Today/Yesterday split.
    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: service.now = Date.now()
    }

    Binding { target: Tokens; property: "animationsEnabled"; value: Plasmoid.configuration.animations }
    Binding { target: Tokens; property: "centerWidth"; value: Plasmoid.configuration.centerWidth }

    readonly property bool hasUnread: Plasmoid.configuration.showUnreadDot && service.unreadCount > 0

    Plasmoid.icon: "preferences-desktop-notification-bell"   // only Plasma's own UI shows this
    Plasmoid.status: service.runningJobs > 0 || hasUnread ? PlasmaCore.Types.ActiveStatus
                                                          : PlasmaCore.Types.PassiveStatus
    toolTipMainText: i18n("Notifications")
    toolTipSubText: {
        if (service.dndActive)
            return i18n("Do Not Disturb is on");
        if (service.runningJobs > 0)
            return i18np("%1 running job", "%1 running jobs", service.runningJobs);
        if (service.unreadCount > 0)
            return i18np("%1 unread notification", "%1 unread notifications", service.unreadCount);
        return i18n("No unread notifications");
    }

    // Plasma never creates a compact representation for a widget without a full
    // one, so the panel icon *is* the full representation, shown inline in the
    // panel. There is no Plasma popup; the center is our own window below.
    preferredRepresentation: fullRepresentation
    fullRepresentation: CompactRepresentation {
        open: root.centerOpen
        unread: root.hasUnread
        dnd: service.dndActive
        jobRunning: service.runningJobs > 0
        jobPercentage: service.jobsPercentage
        onToggled: root.toggleCenter()
        onDndToggled: root.toggleDnd()
    }

    // Global shortcut (set in the widget's settings → Keyboard Shortcuts; Meta+N suggested).
    Connections {
        target: Plasmoid
        function onActivated() { root.toggleCenter() }
    }

    Loader {
        id: centerLoader
        Component.onCompleted: setSource(
            KWindowSystem.isPlatformWayland ? "center/CenterWindowWayland.qml" : "center/CenterWindowX11.qml",
            { service: service })
        onLoaded: item.open = Qt.binding(() => root.centerOpen)
    }

    // Banners (popups), top-right. Bound to the panel's screen before each first card.
    Loader {
        id: bannerLoader
        Component.onCompleted: setSource(
            KWindowSystem.isPlatformWayland ? "banner/BannerWindowWayland.qml" : "banner/BannerWindowX11.qml",
            { service: service })
    }
    Connections {
        target: service
        function onBannerRowsChanged() {
            const w = bannerLoader.item;
            if (w && !w.visible && service.bannerRows.length > 0) {
                const s = root.bannerScreen();
                if (s && w.screen !== s)
                    w.screen = s;
            }
        }
    }
    Connections {
        target: bannerLoader.item
        function onOpenCenterRequested() {
            if (!root.centerOpen)
                root.toggleCenter();
        }
    }

    // Only for "active window" banners: Plasma's task model knows the active window
    // and its screen.
    Loader {
        id: activeTaskLoader
        active: Plasmoid.configuration.bannerScreen === "active"
        sourceComponent: TaskManager.TasksModel {
            filterByScreen: false
            filterByVirtualDesktop: false
            filterByActivity: false
            groupMode: TaskManager.TasksModel.GroupDisabled
        }
    }

    // The screen for the next banners: the panel's, or the active window's.
    function bannerScreen() {
        const tasks = activeTaskLoader.item;
        if (tasks && tasks.activeTask && tasks.activeTask.valid) {
            const g = tasks.data(tasks.activeTask, TaskManager.AbstractTasksModel.ScreenGeometry);
            const screens = Qt.application.screens;
            for (let i = 0; g && i < screens.length; ++i) {
                const s = screens[i];
                if (g.x + g.width / 2 >= s.virtualX && g.x + g.width / 2 < s.virtualX + s.width
                        && g.y + g.height / 2 >= s.virtualY && g.y + g.height / 2 < s.virtualY + s.height)
                    return s;
            }
        }
        return panelScreen();
    }

    // The Qt screen that holds this widget's panel. Layer-shell surfaces are bound
    // to an output when first shown, so this must be set before the center opens.
    function panelScreen() {
        const g = root.screenGeometry;
        if (g.width <= 0)   // not in a containment (e.g. plasmawindowed): let the compositor pick
            return null;
        const screens = Qt.application.screens;
        for (let i = 0; i < screens.length; ++i) {
            if (screens[i].virtualX === g.x && screens[i].virtualY === g.y)
                return screens[i];
        }
        return null;
    }

    Connections {
        target: centerLoader.item
        function onCloseRequested(byFocusLoss) {
            if (byFocusLoss)
                root.closedByFocusAt = Date.now();
            root.centerOpen = false;
        }
    }
}
