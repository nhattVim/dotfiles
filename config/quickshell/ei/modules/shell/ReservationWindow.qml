import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../services"
import "../../config"

PanelWindow {
    id: reservationWindow

    anchors {
        top: true
        left: true
        right: true
    }

    visible: OverlayService.barVisible
    implicitHeight: Math.max(1, ThemeService.barTotalHeight)
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    exclusiveZone: OverlayService.barVisible ? ThemeService.barTotalHeight : 0
    exclusionMode: ExclusionMode.Normal

    Item {
        id: noInputRegion
        width: 0
        height: 0
        visible: false
    }

    mask: Region {
        item: noInputRegion
    }
}
