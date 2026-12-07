import QtQuick
import "../config"

Rectangle {
    id: root

    default property alias content: contentLayer.data

    property color bgColor: ThemeService.background
    property int cornerRadius: 4
    property int edgeThickness: 1
    property color edgeColor: Qt.rgba(1, 1, 1, 0.08)

    property bool topBorder: false
    property bool bottomBorder: false
    property bool leftBorder: false
    property bool rightBorder: false
    property bool allBorders: false

    color: bgColor
    opacity: 1.0
    radius: cornerRadius
    border.width: allBorders ? edgeThickness : 0
    border.color: allBorders ? edgeColor : "transparent"
    clip: true

    Item {
        id: contentLayer
        anchors.fill: parent
        anchors.margins: root.allBorders ? root.edgeThickness : 0
    }

    // Individual 1px single-edge borders when selective edges are toggled
    Rectangle {
        visible: !root.allBorders && root.topBorder
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: root.edgeThickness
        color: root.edgeColor
        z: 10
    }

    Rectangle {
        visible: !root.allBorders && root.bottomBorder
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: root.edgeThickness
        color: root.edgeColor
        z: 10
    }

    Rectangle {
        visible: !root.allBorders && root.leftBorder
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: root.edgeThickness
        color: root.edgeColor
        z: 10
    }

    Rectangle {
        visible: !root.allBorders && root.rightBorder
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: root.edgeThickness
        color: root.edgeColor
        z: 10
    }
}
