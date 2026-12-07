import QtQuick
import Quickshell
import "../config"

PopupWindow {
    id: root

    default property alias content: contentLayer.data

    property int popupPadding: 0
    property int surfaceRadius: 4
    property color surfaceColor: ThemeService.background
    property real surfaceOpacity: 1.0
    property color surfaceBorderColor: Qt.rgba(1, 1, 1, 0.08)
    property real surfaceBorderOpacity: 1.0
    property real popupOpacity: 1.0
    property real popupOffsetY: 0.0
    property real popupScale: 1.0
    property int closeDelay: 150
    property int surfaceTransformOrigin: Item.TopRight

    signal opening()
    signal closing()

    color: "transparent"
    grabFocus: true
    visible: false

    Behavior on popupOpacity {
        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
    }
    Behavior on popupOffsetY {
        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.surfaceRadius
        color: root.surfaceColor
        opacity: root.popupOpacity
        border.width: 1
        border.color: root.surfaceBorderColor
        clip: true

        transform: Translate {
            y: root.popupOffsetY
        }

        Item {
            id: contentLayer
            anchors.fill: parent
            anchors.margins: root.popupPadding
        }
    }

    Timer {
        id: closeTimer
        interval: root.closeDelay
        onTriggered: root.visible = false
    }

    function open() {
        if (visible && !closeTimer.running) return;
        closeTimer.stop();
        opening();
        if (!visible) {
            popupOpacity = 0.0;
            popupOffsetY = -6.0;
            visible = true;
        }
        Qt.callLater(() => {
            popupOpacity = 1.0;
            popupOffsetY = 0.0;
        });
    }

    function close() {
        if (!visible || closeTimer.running) return;
        closing();
        popupOpacity = 0.0;
        popupOffsetY = -6.0;
        closeTimer.restart();
    }

    function toggle() {
        if (visible && !closeTimer.running) close();
        else open();
    }
}
