pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "."

Singleton {
    id: root

    property string activeOverlay: ""
    property string islandState: "windowTitle"
    property string dashboardPage: "dashboard"
    property string restoreWindowAddress: ""
    property bool barVisible: true

    readonly property bool overlayOpen: activeOverlay !== ""
    readonly property bool islandOpen: islandState !== "windowTitle"
    readonly property bool focusSurfaceOpen: overlayOpen || islandOpen

    function normalizeOverlay(name) {
        if (name === "launcher" || name === "clipboard" || name === "wallpaper" || name === "music" || name === "power") return name;
        return "";
    }

    function normalizeDashboardPage(page) {
        if (page === "weather" || page === "performance") return page;
        return "dashboard";
    }

    function rememberFocus() {
        if (focusSurfaceOpen && restoreWindowAddress !== "") return;
        if (WindowService.activeWindowAddress !== "") {
            restoreWindowAddress = WindowService.activeWindowAddress;
        }
    }

    function restoreFocus() {
        if (focusSurfaceOpen || restoreWindowAddress === "" || restoreFocusProcess.running) return;
        restoreFocusProcess.command = ["hyprctl", "dispatch", "focuswindow", "address:" + restoreWindowAddress];
        restoreFocusProcess.running = true;
    }

    function openOverlay(name) {
        const overlay = normalizeOverlay(name);
        if (overlay === "") return;
        if (activeOverlay === overlay && islandState === "windowTitle") return;

        rememberFocus();
        islandState = "windowTitle";
        activeOverlay = overlay;
    }

    function closeOverlay(name) {
        const overlay = normalizeOverlay(name);
        if (overlay !== "" && activeOverlay !== overlay) return;
        if (activeOverlay === "") return;

        activeOverlay = "";
        Qt.callLater(restoreFocus);
    }

    function toggleOverlay(name) {
        const overlay = normalizeOverlay(name);
        if (overlay === "") return;

        if (activeOverlay === overlay) {
            closeOverlay(overlay);
        } else {
            openOverlay(overlay);
        }
    }

    function openDashboard(page) {
        if (!barVisible) barVisible = true;
        rememberFocus();
        activeOverlay = "";
        dashboardPage = normalizeDashboardPage(page);
        islandState = "media";
    }

    function toggleDashboard() {
        if (islandState === "media") {
            closeIsland();
            return;
        }

        openDashboard(dashboardPage);
    }

    function toggleMusic() {
        toggleOverlay("music");
    }

    function setBarVisible(visible) {
        const next = Boolean(visible);
        if (barVisible === next) return;
        barVisible = next;
        if (!barVisible && islandState !== "windowTitle") {
            closeIsland();
        }
    }

    function toggleBar() {
        setBarVisible(!barVisible);
    }

    function openIsland(state) {
        if (state === "media") {
            openDashboard(dashboardPage);
            return;
        }
        if (state === "powerMenu") {
            openOverlay("power");
            return;
        }
        if (state !== "batteryMenu") return;

        if (!barVisible) barVisible = true;
        rememberFocus();
        activeOverlay = "";
        islandState = state;
    }

    function toggleIsland(state) {
        if (state === "powerMenu") {
            toggleOverlay("power");
            return;
        }
        if (islandState === state) {
            closeIsland();
        } else {
            openIsland(state);
        }
    }

    function setIslandState(state) {
        if (state === "windowTitle" || state === "") {
            closeIsland();
        } else if (state === "media") {
            openDashboard(dashboardPage);
        } else if (state === "powerMenu") {
            openOverlay("power");
        } else {
            openIsland(state);
        }
    }

    function togglePowerMenu() {
        toggleOverlay("power");
    }

    function closeIsland(restoreFocusAfter) {
        if (islandState === "windowTitle") return;
        islandState = "windowTitle";
        if (restoreFocusAfter !== false) Qt.callLater(restoreFocus);
    }

    function closeAll() {
        const hadFocusSurface = activeOverlay !== "" || islandState !== "windowTitle";
        activeOverlay = "";
        islandState = "windowTitle";
        if (hadFocusSurface) Qt.callLater(restoreFocus);
    }

    Process {
        id: restoreFocusProcess
        running: false
        onExited: root.restoreWindowAddress = ""
    }
}
