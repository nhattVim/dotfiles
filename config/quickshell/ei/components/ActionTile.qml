import QtQuick
import "../config"

StyledRect {
    id: root

    property string icon: ""
    property string label: ""
    property color iconColor: ThemeService.foreground
    property color labelColor: ThemeService.textBright
    property color activeLabelColor: ThemeService.textBright
    property int iconPixelSize: 24
    property int labelPixelSize: 10
    property int labelWeight: Font.Bold
    property real labelHorizontalPadding: 12

    property bool active: false
    property bool selected: false
    readonly property bool hovered: tileMouse.containsMouse

    property color idleColor: ThemeService.surfaceContainer
    property color hoverColor: ThemeService.surfaceBright
    property color activeColor: ThemeService.primary
    property color idleBorderColor: ThemeService.border
    property color activeBorderColor: ThemeService.primary
    property real idleOpacity: 1.0
    property real hoverOpacity: 1.0
    property real selectedOpacity: 1.0
    property real activeOpacity: 1.0
    property real idleBorderOpacity: 1.0
    property real hoverBorderOpacity: 1.0
    property real selectedBorderOpacity: 1.0
    property real activeBorderOpacity: 1.0

    signal clicked()
    signal entered()

    rectColor: active
        ? ThemeService.solidTint(activeColor, ThemeService.surface, 0.24)
        : (selected || hovered ? hoverColor : idleColor)
    rectOpacity: 1.0
    borderColor: active
        ? activeBorderColor
        : (selected || hovered ? ThemeService.primary : idleBorderColor)
    borderOpacityValue: 1.0

    Column {
        anchors.centerIn: parent
        spacing: ThemeService.spacingSmall

        Text {
            text: root.icon
            font.family: ThemeService.iconFont
            font.pixelSize: root.iconPixelSize
            color: root.iconColor
            anchors.horizontalCenter: parent.horizontalCenter
        }

        Text {
            width: Math.max(0, root.width - root.labelHorizontalPadding)
            text: root.label
            font.family: ThemeService.fontName
            font.pixelSize: root.labelPixelSize
            font.weight: root.labelWeight
            color: root.active ? root.activeLabelColor : root.labelColor
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
        }
    }

    MouseArea {
        id: tileMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
        onEntered: root.entered()
    }
}
