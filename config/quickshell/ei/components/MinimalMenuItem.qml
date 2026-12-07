import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property string text: ""
    property string secondaryText: ""
    property string icon: ""
    property string trailingText: ""
    property string fontFamily: "JetBrainsMono Nerd Font"
    property string iconFontFamily: "Symbols Nerd Font Mono"
    property int fontPixelSize: 13
    property int iconPixelSize: 13
    property int horizontalPadding: 22
    property int verticalPadding: 12

    property color baseColor: "transparent"
    property color elevatedColor: "#111114"
    property color pressedColor: "#18181C"
    property color textPrimaryColor: "#EAEAEA"
    property color textMutedColor: "#787880"
    property color accentColor: "#D9777F"
    property color dividerColor: Qt.rgba(1, 1, 1, 0.07)

    property bool active: false
    property bool interactive: true
    property bool showTopDivider: false
    property bool showBottomDivider: false
    property bool muted: false

    readonly property bool highlighted: active || mouseArea.containsMouse

    signal clicked()
    signal hovered()

    implicitWidth: Math.max(180, textRow.implicitWidth + horizontalPadding * 2)
    implicitHeight: Math.max(40, textColumn.implicitHeight + verticalPadding * 2)

    // Optional single-edge 1px hairline top divider
    Hairline {
        visible: root.showTopDivider
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        lineColor: root.dividerColor
    }

    // Optional single-edge 1px hairline bottom divider
    Hairline {
        visible: root.showBottomDivider
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        lineColor: root.dividerColor
    }

    // Highlight block inset from outer edges with flush 2px left accent bar (no 1px border edges)
    Rectangle {
        id: highlightBg
        anchors.fill: parent
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        anchors.topMargin: 2
        anchors.bottomMargin: 2
        topLeftRadius: 0
        bottomLeftRadius: 0
        topRightRadius: 2
        bottomRightRadius: 2

        color: {
            if (!root.interactive) return root.baseColor;
            if (mouseArea.pressed) return root.pressedColor;
            if (root.highlighted) return root.elevatedColor;
            return root.baseColor;
        }

        Behavior on color {
            ColorAnimation { duration: 115; easing.type: Easing.OutCubic }
        }

        // Full-height 2px vertical accent bar flush with the left edge of highlightBg
        Rectangle {
            id: leftIndicator
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: parent.height
            color: root.accentColor
            opacity: root.highlighted ? 1.0 : 0.0
            transform: Scale {
                origin.x: leftIndicator.width / 2
                origin.y: leftIndicator.height / 2
                yScale: root.highlighted ? 1.0 : 0.0
                Behavior on yScale {
                    NumberAnimation { duration: 140; easing.type: Easing.OutQuint }
                }
            }

            Behavior on opacity {
                NumberAnimation { duration: 130; easing.type: Easing.OutCubic }
            }
        }
    }

    // Foreground content container with subtle 3px horizontal nudge on hover/active
    Item {
        anchors.fill: parent
        anchors.leftMargin: root.horizontalPadding
        anchors.rightMargin: root.horizontalPadding
        anchors.topMargin: root.verticalPadding
        anchors.bottomMargin: root.verticalPadding

        RowLayout {
            id: textRow
            y: 0
            x: root.highlighted ? 3 : 0
            width: parent.width - 3
            height: parent.height
            spacing: 10

            Behavior on x {
                NumberAnimation { duration: 130; easing.type: Easing.OutCubic }
            }

            Text {
                visible: root.icon !== ""
                Layout.alignment: Qt.AlignVCenter
                text: root.icon
                font.family: root.iconFontFamily
                font.pixelSize: root.iconPixelSize
                color: root.highlighted ? root.textPrimaryColor : root.textMutedColor

                Behavior on color {
                    ColorAnimation { duration: 115; easing.type: Easing.OutCubic }
                }
            }

            Column {
                id: textColumn
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 2

                Text {
                    width: parent.width
                    text: root.text
                    font.family: root.fontFamily
                    font.pixelSize: root.fontPixelSize
                    font.weight: root.highlighted ? Font.DemiBold : Font.Medium
                    color: (root.muted && !root.highlighted) ? root.textMutedColor : root.textPrimaryColor
                    elide: Text.ElideRight

                    Behavior on color {
                        ColorAnimation { duration: 115; easing.type: Easing.OutCubic }
                    }
                }

                Text {
                    visible: root.secondaryText !== ""
                    width: parent.width
                    text: root.secondaryText
                    font.family: root.fontFamily
                    font.pixelSize: Math.max(10, root.fontPixelSize - 2)
                    color: root.textMutedColor
                    elide: Text.ElideRight
                }
            }

            Text {
                visible: root.trailingText !== ""
                Layout.alignment: Qt.AlignVCenter
                text: root.trailingText
                font.family: root.fontFamily
                font.pixelSize: Math.max(10, root.fontPixelSize - 2)
                color: root.highlighted ? root.accentColor : root.textMutedColor

                Behavior on color {
                    ColorAnimation { duration: 115; easing.type: Easing.OutCubic }
                }
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: root.interactive
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onEntered: root.hovered()
        onClicked: root.clicked()
    }
}
