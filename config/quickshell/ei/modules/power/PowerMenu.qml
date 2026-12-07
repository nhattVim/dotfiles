import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../services"
import "../../config"
import "../../components"

PanelWindow {
    id: root

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "ei:powerMenu"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0

    color: "transparent"
    visible: OverlayService.activeOverlay === "power"

    property int selectedIndex: 0
    property string pendingAction: ""
    property real sealScale: 0.92

    readonly property string monoFont: "JetBrainsMono Nerd Font"
    readonly property int cardRadius: 3

    function glass(col, alpha) {
        const c = col || ThemeService.background;
        return Qt.rgba(c.r, c.g, c.b, alpha);
    }

    function glassTint(accent, base, amount, alpha) {
        const t = Math.max(0, Math.min(1, amount));
        const bg = base || ThemeService.background;
        return Qt.rgba(
            bg.r + (accent.r - bg.r) * t,
            bg.g + (accent.g - bg.g) * t,
            bg.b + (accent.b - bg.b) * t,
            alpha
        );
    }

    readonly property var actions: [
        {
            action: "lock",
            label: "LOCK",
            subtitle: "Seal Session",
            icon: "󰌾",
            shortcut: "L",
            accent: ThemeService.primary,
            confirm: false
        },
        {
            action: "suspend",
            label: "SUSPEND",
            subtitle: "Sleep to RAM",
            icon: "󰤄",
            shortcut: "Z",
            accent: ThemeService.secondary,
            confirm: false
        },
        {
            action: "reboot",
            label: "REBOOT",
            subtitle: "Restart System",
            icon: "󰑓",
            shortcut: "R",
            accent: ThemeService.warning,
            confirm: true
        },
        {
            action: "shutdown",
            label: "SHUTDOWN",
            subtitle: "Power Off",
            icon: "󰐥",
            shortcut: "S",
            accent: ThemeService.danger,
            confirm: true
        },
        {
            action: "logout",
            label: "LOGOUT",
            subtitle: "Exit Hyprland",
            icon: "󰍃",
            shortcut: "O",
            accent: ThemeService.success,
            confirm: true
        }
    ]

    readonly property var currentAction: (selectedIndex >= 0 && selectedIndex < actions.length) ? actions[selectedIndex] : actions[0]
    readonly property color activeAccent: currentAction ? currentAction.accent : ThemeService.primary

    onActiveAccentChanged: sealRingCanvas.requestPaint()

    onVisibleChanged: {
        if (visible) {
            selectedIndex = 0;
            pendingAction = "";
            openAnim.restart();
            sealRingCanvas.requestPaint();
            Qt.callLater(() => keyCatcher.forceActiveFocus());
        }
    }

    NumberAnimation {
        id: openAnim
        target: root
        property: "sealScale"
        from: 0.88
        to: 1.0
        duration: 240
        easing.type: Easing.OutBack
    }

    function stepRing(delta) {
        pendingAction = "";
        selectedIndex = (selectedIndex + delta + actions.length) % actions.length;
    }

    Timer {
        id: lockDelayTimer
        interval: 60
        repeat: false
        onTriggered: SystemActionService.runPowerAction("lock")
    }

    function triggerByIndex(idx) {
        if (idx < 0 || idx >= actions.length) return;
        selectedIndex = idx;
        const item = actions[idx];
        if (item.confirm && pendingAction !== item.action) {
            pendingAction = item.action;
            return;
        }
        const act = item.action;
        pendingAction = "";
        OverlayService.closeOverlay("power");
        if (act === "lock") {
            lockDelayTimer.restart();
        } else {
            SystemActionService.runPowerAction(act);
        }
    }

    function triggerByShortcut(ch) {
        const target = String(ch || "").toUpperCase();
        for (let i = 0; i < actions.length; i++) {
            if (actions[i].shortcut === target) {
                triggerByIndex(i);
                return true;
            }
        }
        return false;
    }

    function triggerByKey(key) {
        if (key === Qt.Key_L) return triggerByShortcut("L");
        if (key === Qt.Key_Z) return triggerByShortcut("Z");
        if (key === Qt.Key_S) return triggerByShortcut("S");
        if (key === Qt.Key_R) return triggerByShortcut("R");
        if (key === Qt.Key_O) return triggerByShortcut("O");
        return false;
    }

    Item {
        id: keyCatcher
        focus: root.visible

        Keys.onTabPressed: event => {
            root.stepRing(1);
            event.accepted = true;
        }

        Keys.onBacktabPressed: event => {
            root.stepRing(-1);
            event.accepted = true;
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                if (root.pendingAction !== "") {
                    root.pendingAction = "";
                } else {
                    OverlayService.closeOverlay("power");
                }
                event.accepted = true;
            } else if (event.key === Qt.Key_Backtab || (event.key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier))) {
                root.stepRing(-1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Tab) {
                root.stepRing(1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down) {
                root.stepRing(1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up) {
                root.stepRing(-1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return || event.key === Qt.Key_Space) {
                root.triggerByIndex(root.selectedIndex);
                event.accepted = true;
            } else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_5) {
                root.triggerByIndex(event.key - Qt.Key_1);
                event.accepted = true;
            } else if (!(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
                    && (root.triggerByKey(event.key) || (event.text && root.triggerByShortcut(event.text)))) {
                event.accepted = true;
            }
        }
    }

    ClickOutsideArea {
        anchors.fill: parent
        fillColor: Qt.rgba(0.02, 0.03, 0.06, 0.48)
        onClicked: OverlayService.closeOverlay("power")
    }

    // Minimalist Centered Circular Light Seal Arena
    Item {
        id: sealArena
        width: 470
        height: 470
        anchors.centerIn: parent
        scale: root.sealScale

        readonly property real orbitRadius: 174

        // Rotating Minimalist Luminous Seal Ring
        Canvas {
            id: sealRingCanvas
            anchors.fill: parent
            antialiasing: true

            NumberAnimation on rotation {
                from: 0
                to: 360
                duration: 36000
                loops: Animation.Infinite
                running: root.visible
            }

            onPaint: {
                const ctx = getContext("2d");
                const w = width;
                const h = height;
                if (w <= 0 || h <= 0) return;

                ctx.clearRect(0, 0, w, h);
                const cx = w / 2;
                const cy = h / 2;
                const col = root.activeAccent;
                const bright = Qt.rgba(col.r, col.g, col.b, 0.78).toString();
                const mid = Qt.rgba(col.r, col.g, col.b, 0.35).toString();
                const faint = Qt.rgba(col.r, col.g, col.b, 0.16).toString();

                ctx.strokeStyle = mid;
                ctx.lineWidth = 1.4;
                ctx.beginPath();
                ctx.arc(cx, cy, sealArena.orbitRadius, 0, Math.PI * 2);
                ctx.stroke();

                ctx.strokeStyle = bright;
                ctx.lineWidth = 1.8;
                for (let s = 0; s < 5; s++) {
                    const a0 = (s / 5) * Math.PI * 2 - Math.PI / 2 + 0.24;
                    const a1 = ((s + 1) / 5) * Math.PI * 2 - Math.PI / 2 - 0.24;
                    ctx.beginPath();
                    ctx.arc(cx, cy, sealArena.orbitRadius, a0, a1);
                    ctx.stroke();
                }

                ctx.strokeStyle = faint;
                ctx.lineWidth = 1.0;
                ctx.beginPath();
                ctx.arc(cx, cy, 108, 0, Math.PI * 2);
                ctx.stroke();

                for (let t = 0; t < 20; t++) {
                    const a = (t / 20) * Math.PI * 2;
                    ctx.strokeStyle = (t % 4 === 0) ? bright : faint;
                    ctx.lineWidth = 1.1;
                    ctx.beginPath();
                    ctx.moveTo(cx + Math.cos(a) * 102, cy + Math.sin(a) * 102);
                    ctx.lineTo(cx + Math.cos(a) * 112, cy + Math.sin(a) * 112);
                    ctx.stroke();
                }
            }
        }

        // Static Radial Light Spokes pointing to the 5 Action Nodes
        Canvas {
            id: spokesCanvas
            anchors.fill: parent
            antialiasing: true
            property int trackedSel: root.selectedIndex
            onTrackedSelChanged: requestPaint()
            Component.onCompleted: requestPaint()

            onPaint: {
                const ctx = getContext("2d");
                const cx = width / 2;
                const cy = height / 2;
                ctx.clearRect(0, 0, width, height);

                for (let i = 0; i < 5; i++) {
                    const ang = -Math.PI / 2 + i * ((Math.PI * 2) / 5);
                    const isSel = (i === root.selectedIndex);
                    const c = root.actions[i].accent;
                    ctx.strokeStyle = isSel
                        ? Qt.rgba(c.r, c.g, c.b, 0.85).toString()
                        : Qt.rgba(0.5, 0.58, 0.78, 0.18).toString();
                    ctx.lineWidth = isSel ? 2.0 : 1.0;
                    ctx.beginPath();
                    ctx.moveTo(cx + Math.cos(ang) * 80, cy + Math.sin(ang) * 80);
                    ctx.lineTo(cx + Math.cos(ang) * 136, cy + Math.sin(ang) * 136);
                    ctx.stroke();
                }
            }
        }

        // Center Core Hub
        Rectangle {
            id: centerCore
            width: 152
            height: 152
            radius: 76
            anchors.centerIn: parent
            color: root.pendingAction !== ""
                ? root.glassTint(root.activeAccent, ThemeService.background, 0.22, 0.92)
                : root.glass(ThemeService.background, 0.86)
            border.width: root.pendingAction !== "" ? 2 : 1.5
            border.color: root.activeAccent

            Rectangle {
                anchors.fill: parent
                anchors.margins: 6
                radius: width / 2
                color: "transparent"
                border.width: 1
                border.color: Qt.rgba(root.activeAccent.r, root.activeAccent.g, root.activeAccent.b, 0.32)
            }

            Column {
                anchors.centerIn: parent
                spacing: 4

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.pendingAction !== "" ? "CONFIRM?" : "// POWER"
                    font.family: root.monoFont
                    font.pixelSize: 9
                    font.weight: Font.Black
                    font.letterSpacing: 1.2
                    color: root.activeAccent
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.currentAction.icon
                    font.family: ThemeService.iconFont
                    font.pixelSize: 28
                    color: ThemeService.textBright
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.currentAction.label
                    font.family: root.monoFont
                    font.pixelSize: 13
                    font.weight: Font.Black
                    color: ThemeService.textBright
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.pendingAction !== ""
                        ? "PRESS ENTER / CLICK"
                        : root.currentAction.subtitle
                    font.family: root.monoFont
                    font.pixelSize: 8
                    font.weight: Font.Bold
                    color: root.pendingAction !== "" ? root.activeAccent : ThemeService.textDim
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.triggerByIndex(root.selectedIndex)
                onWheel: event => {
                    const step = event.angleDelta.y > 0 ? -1 : 1;
                    root.stepRing(step);
                }
            }
        }

        // 5 Orbital Action Nodes around the Light Ring
        Repeater {
            model: root.actions

            delegate: Rectangle {
                id: orbNode
                required property int index
                required property var modelData

                readonly property real angleRad: -Math.PI / 2 + index * ((Math.PI * 2) / 5)
                readonly property bool isSelected: index === root.selectedIndex
                readonly property bool isConfirming: isSelected && root.pendingAction === modelData.action

                width: 98
                height: 62
                radius: root.cardRadius
                x: sealArena.width / 2 + Math.cos(angleRad) * sealArena.orbitRadius - width / 2
                y: sealArena.height / 2 + Math.sin(angleRad) * sealArena.orbitRadius - height / 2
                scale: isSelected ? 1.07 : 1.0

                color: isSelected
                    ? root.glassTint(modelData.accent, ThemeService.surfaceBright, 0.26, 0.92)
                    : root.glass(ThemeService.background, 0.84)
                border.width: isSelected ? 1.5 : 1
                border.color: isSelected
                    ? modelData.accent
                    : Qt.rgba(ThemeService.border.r, ThemeService.border.g, ThemeService.border.b, 0.72)

                Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: 150 } }

                Column {
                    anchors.centerIn: parent
                    spacing: 3

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 6

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.icon
                            font.family: ThemeService.iconFont
                            font.pixelSize: 16
                            color: orbNode.isSelected ? modelData.accent : ThemeService.foreground
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "[" + modelData.shortcut + "]"
                            font.family: root.monoFont
                            font.pixelSize: 8
                            font.weight: Font.Black
                            color: orbNode.isSelected ? ThemeService.textBright : ThemeService.textDim
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: orbNode.isConfirming ? "ENTER ↵" : modelData.label
                        font.family: root.monoFont
                        font.pixelSize: 9
                        font.weight: Font.Black
                        color: orbNode.isSelected ? ThemeService.textBright : ThemeService.textDim
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: {
                        if (root.selectedIndex !== orbNode.index) {
                            root.pendingAction = "";
                            root.selectedIndex = orbNode.index;
                        }
                    }
                    onClicked: root.triggerByIndex(orbNode.index)
                }
            }
        }
    }
}
