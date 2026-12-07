import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import "../../services"
import "../../config"
import "../../components"
import "../bar/groups"

PanelWindow {
    id: barWindow

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"

    exclusionMode: ExclusionMode.Ignore

    // Robust keyboard focus logic
    readonly property bool barShown: OverlayService.barVisible
    readonly property bool focusedScreen: MonitorService.isFocusedScreen(screen)
    readonly property string effectiveIslandState: (barShown && focusedScreen) ? OverlayService.islandState : "windowTitle"
    readonly property bool islandOverlayOpen: barShown && focusedScreen && OverlayService.islandOpen

    WlrLayershell.keyboardFocus: islandOverlayOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.layer: WlrLayer.Top

    Item {
        id: fullScreenHitbox
        anchors.fill: parent
    }

    Item {
        id: emptyMaskItem
        width: 0
        height: 0
        visible: false
    }

    // DYNAMIC MASK
    mask: Region {
        item: !barWindow.barShown ? emptyMaskItem : (islandOverlayOpen ? fullScreenHitbox : null)
        regions: [
            Region { item: barWindow.barShown ? leftGroup : null },
            Region { item: barWindow.barShown ? dynamicIsland : null },
            Region { item: barWindow.barShown ? rightGroup : null }
        ]
    }

    ClickOutsideArea {
        id: clickOutsideDetector
        anchors.fill: parent
        visible: barWindow.islandOverlayOpen
        z: -1
        onClicked: OverlayService.closeIsland()
    }

    Connections {
        target: OverlayService
        function onBarVisibleChanged() {
            if (!OverlayService.barVisible) {
                rightGroup.closePopups();
            }
        }
    }

    // --- VISIBLE UI LAYER ---
    Item {
        id: mainBarContent
        width: parent.width
        height: parent.height
        x: 0
        y: barWindow.barShown ? 0 : -(ThemeService.barTotalHeight + 20)
        visible: barWindow.barShown || barSlideAnim.running

        Behavior on y {
            NumberAnimation {
                id: barSlideAnim
                duration: ThemeService.animDuration
                easing.type: Easing.OutCubic
            }
        }

        LeftGroup {
            id: leftGroup
            anchors.left: parent.left
            anchors.leftMargin: ThemeService.barMargin
            anchors.top: parent.top
            anchors.topMargin: ThemeService.barTotalHeight - ThemeService.sideCapsuleHeight
            pillHeight: ThemeService.sideCapsuleHeight
        }

        CenterIsland {
            id: dynamicIsland
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 0
            baseHeight: ThemeService.barTotalHeight
            
            islandState: barWindow.effectiveIslandState
            activePlayer: barWindow.activePlayer
            triggerPower: barWindow.triggerPower
            triggerProfile: barWindow.triggerProfile
            
            onRequestIslandState: state => OverlayService.setIslandState(state)
        }

        RightGroup {
            id: rightGroup
            anchors.right: parent.right
            anchors.rightMargin: ThemeService.barMargin
            anchors.top: parent.top
            anchors.topMargin: ThemeService.barTotalHeight - ThemeService.sideCapsuleHeight
            pillHeight: ThemeService.sideCapsuleHeight
            
            islandState: barWindow.effectiveIslandState
            triggerProfile: barWindow.triggerProfile
            onRequestIslandState: state => OverlayService.setIslandState(state)
        }
    }

    readonly property var activePlayer: MprisService.activePlayer

    function triggerPower(action) {
        if (action === "close") { OverlayService.closeIsland(); return; }
        SystemActionService.runPowerAction(action);
        OverlayService.closeIsland();
    }

    function triggerProfile(profile) {
        if (profile === "close") { OverlayService.closeIsland(); return; }
        PowerProfileService.setProfile(profile);
        OverlayService.closeIsland();
    }
}
