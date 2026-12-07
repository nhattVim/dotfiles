import QtQuick

Rectangle {
    id: root

    property bool vertical: false
    property color lineColor: Qt.rgba(1, 1, 1, 0.07)
    property int thickness: 1

    implicitWidth: vertical ? thickness : 160
    implicitHeight: vertical ? 24 : thickness
    color: lineColor
}
