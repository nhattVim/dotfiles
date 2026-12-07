pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

Singleton {
    id: root

    readonly property bool locked: lockProcess.running || syncProcess.running
    property string message: ""
    readonly property string configPath: Qt.resolvedUrl("../config/hyprlock.conf").toString().replace("file://", "")
    readonly property string syncScriptPath: Qt.resolvedUrl("../scripts/sync_hyprlock.py").toString().replace("file://", "")

    function colorHex(c) {
        const s = String(c || "");
        return s.startsWith("#") ? s.slice(0, 7) : "#050505";
    }

    function buildSyncCommand() {
        return [
            "python3",
            root.syncScriptPath,
            colorHex(ThemeService.background),
            colorHex(ThemeService.surface),
            colorHex(ThemeService.surfaceContainer),
            colorHex(ThemeService.surfaceBright),
            colorHex(ThemeService.primary),
            colorHex(ThemeService.secondary),
            colorHex(ThemeService.foreground),
            colorHex(ThemeService.textDim),
            colorHex(ThemeService.border)
        ];
    }

    function syncColorsOnly() {
        if (syncOnlyProcess.running) return;
        syncOnlyProcess.command = buildSyncCommand();
        syncOnlyProcess.running = true;
    }

    function lock() {
        if (lockProcess.running || syncProcess.running) return;
        message = "";
        syncProcess.command = buildSyncCommand();
        syncProcess.running = true;
    }

    function unlock() {
        if (lockProcess.running) {
            stopProcess.running = true;
        }
    }

    function toggle() {
        if (locked) unlock();
        else lock();
    }

    Process {
        id: syncOnlyProcess
        running: false
    }

    Process {
        id: syncProcess
        running: false
        onExited: lockProcess.running = true
    }

    Process {
        id: lockProcess
        command: ["hyprlock", "-c", root.configPath]

        stderr: StdioCollector {
            id: lockError
            waitForEnd: true
        }

        onExited: exitCode => {
            if (exitCode !== 0) {
                root.message = lockError.text.trim() || "hyprlock failed. Is hyprlock installed?";
                notifyError.command = ["notify-send", "-u", "critical", "Lockscreen", root.message];
                notifyError.running = true;
            } else {
                root.message = "";
            }
        }
    }

    Process {
        id: stopProcess
        command: ["pkill", "-f", "hyprlock"]
    }

    Process {
        id: notifyError
    }
}
