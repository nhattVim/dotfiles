import QtQuick
import "../../../services"
import "../../../config"

Rectangle {
    id: root
    default property alias content: contentLayer.data

    radius: 16
    color: ThemeService.surface
    border.width: 1
    border.color: ThemeService.border
    clip: true

    Item {
        id: contentLayer
        anchors.fill: parent
    }
}
