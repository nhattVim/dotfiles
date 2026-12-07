import QtQuick
import "../config"

StyledRect {
    id: root

    default property alias content: contentLayer.data

    property color idleColor: ThemeService.background
    property color hoverColor: ThemeService.surfaceContainer
    property real idleOpacity: 1.0
    property real hoverOpacity: 1.0
    property bool hoverEnabled: true
    property int cursorShape: Qt.PointingHandCursor

    signal clicked(var event)
    signal pressed(var event)

    radius: height / 2
    rectColor: pillMouse.containsMouse ? hoverColor : idleColor
    rectOpacity: 1.0
    borderColor: pillMouse.containsMouse ? ThemeService.border : "transparent"
    borderOpacityValue: 1.0

    Item {
        id: contentLayer
        anchors.fill: parent
    }

    MouseArea {
        id: pillMouse
        anchors.fill: parent
        hoverEnabled: root.hoverEnabled
        cursorShape: root.cursorShape
        onClicked: event => root.clicked(event)
        onPressed: event => root.pressed(event)
    }
}
