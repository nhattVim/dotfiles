import QtQuick
import "../../../services"
import "../../../config"
import "../../../components"

PillSurface {
    id: root

    property int pillHeight: ThemeService.sideCapsuleHeight
    property string islandState: ""

    signal requestIslandState(string state)

    height: pillHeight
    width: height
    idleColor: OverlayService.activeOverlay === "power"
        ? ThemeService.solidTint(ThemeService.danger, ThemeService.surface, 0.24)
        : ThemeService.background
    onPressed: OverlayService.togglePowerMenu()

    Text {
        anchors.centerIn: parent
        text: ""
        font.pixelSize: 14
        color: ThemeService.danger
    }
}
