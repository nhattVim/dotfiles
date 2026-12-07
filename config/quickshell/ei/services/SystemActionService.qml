pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "."

Singleton {
    id: root

    readonly property string userName: Quickshell.env("USER") || "user"
    property string hostName: "arch"
    property string uptimeText: "up --"

    function formatUptime(rawText) {
        const seconds = parseFloat(String(rawText || "").trim().split(/\s+/)[0]);
        if (isNaN(seconds) || seconds < 0) return "up --";

        const totalMinutes = Math.floor(seconds / 60);
        const days = Math.floor(totalMinutes / (60 * 24));
        const hours = Math.floor((totalMinutes % (60 * 24)) / 60);
        const minutes = totalMinutes % 60;

        if (days > 0) return "up " + days + "d " + hours + "h";
        if (hours > 0) return "up " + hours + "h " + minutes + "m";
        return "up " + Math.max(1, minutes) + "m";
    }

    function refreshSystemInfo() {
        uptimeFile.reload();
        const rawUptime = uptimeFile.text();
        if (rawUptime) {
            uptimeText = formatUptime(rawUptime);
        }

        const rawHost = String(hostnameFile.text() || "").trim();
        if (rawHost !== "") {
            hostName = rawHost;
        }
    }

    function commandForPowerAction(action) {
        if (action === "shutdown") return ["systemctl", "poweroff"];
        if (action === "reboot") return ["systemctl", "reboot"];
        if (action === "suspend") return ["systemctl", "suspend"];
        if (action === "logout") return ["hyprshutdown"];
        return [];
    }

    function runPowerAction(action) {
        if (action === "lock") {
            LockscreenService.lock();
            return true;
        }

        const command = commandForPowerAction(action);
        if (command.length === 0) return false;

        Quickshell.execDetached(command);
        return true;
    }

    FileView {
        id: uptimeFile
        path: "/proc/uptime"
    }

    FileView {
        id: hostnameFile
        path: "/etc/hostname"
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshSystemInfo()
    }

    Component.onCompleted: Qt.callLater(root.refreshSystemInfo)
}
