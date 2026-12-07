import QtQuick
import Quickshell
import Quickshell.Widgets
import "../../../services"
import "../../../config"
import "../../../components"

Item {
    id: root

    property string textStr: ""
    property string iconSource: ""
    property bool isSeparator: false
    property bool hasSubmenu: false
    property bool expanded: false
    property int depth: 0
    property int buttonType: 0
    property int checkState: 0

    readonly property string cleanText: {
        let text = String(textStr || "");
        if (text.startsWith(":/// ")) text = text.substring(5);
        return text.trim();
    }

    signal clicked()

    implicitWidth: 236
    implicitHeight: isSeparator ? 1 : 38

    Rectangle {
        visible: !root.isSeparator
        anchors.fill: parent
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        anchors.topMargin: 2
        anchors.bottomMargin: 2
        topLeftRadius: 0
        bottomLeftRadius: 0
        topRightRadius: 2
        bottomRightRadius: 2
        color: menuMouse.pressed ? "#18181C" : (menuMouse.containsMouse ? "#111114" : "transparent")

        Behavior on color {
            ColorAnimation { duration: 115; easing.type: Easing.OutCubic }
        }

        // Full-height 2px Left Accent Bar flush with left edge of highlight block
        Rectangle {
            id: leftAccentBar
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: parent.height
            color: ThemeService.primary
            opacity: menuMouse.containsMouse ? 1.0 : 0.0
            transform: Scale {
                origin.x: leftAccentBar.width / 2
                origin.y: leftAccentBar.height / 2
                yScale: menuMouse.containsMouse ? 1.0 : 0.0
                Behavior on yScale {
                    NumberAnimation { duration: 140; easing.type: Easing.OutQuint }
                }
            }

            Behavior on opacity {
                NumberAnimation { duration: 130; easing.type: Easing.OutCubic }
            }
        }
    }

    // 1px Hairline separator when item is separator
    Hairline {
        visible: root.isSeparator
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
    }

    // Row content with 3px subtle horizontal nudge on hover
    Item {
        visible: !root.isSeparator
        anchors.fill: parent
        anchors.leftMargin: 20 + root.depth * 14
        anchors.rightMargin: 16

        Row {
            y: 0
            x: menuMouse.containsMouse ? 3 : 0
            width: parent.width - 3
            height: parent.height
            spacing: 10

            Behavior on x {
                NumberAnimation { duration: 130; easing.type: Easing.OutCubic }
            }

            Item {
                width: root.buttonType > 0 ? 14 : 0
                height: parent.height
                visible: root.buttonType > 0

                Rectangle {
                    visible: root.buttonType === 1
                    anchors.centerIn: parent
                    width: 12
                    height: 12
                    radius: 2
                    color: root.checkState === Qt.Unchecked ? "transparent" : ThemeService.primary
                    border.width: 1
                    border.color: root.checkState === Qt.Unchecked ? "#787880" : ThemeService.primary

                    Text {
                        anchors.centerIn: parent
                        visible: root.checkState !== Qt.Unchecked
                        text: root.checkState === Qt.PartiallyChecked ? "-" : "✓"
                        color: ThemeService.background
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 9
                        font.bold: true
                    }
                }

                Rectangle {
                    visible: root.buttonType === 2
                    anchors.centerIn: parent
                    width: 12
                    height: 12
                    radius: 6
                    color: "transparent"
                    border.width: 1
                    border.color: root.checkState === Qt.Checked ? ThemeService.primary : "#787880"

                    Rectangle {
                        visible: root.checkState === Qt.Checked
                        anchors.centerIn: parent
                        width: 6
                        height: 6
                        radius: 3
                        color: ThemeService.primary
                    }
                }
            }

            IconImage {
                visible: root.iconSource !== "" && root.buttonType === 0
                anchors.verticalCenter: parent.verticalCenter
                width: visible ? 14 : 0
                height: 14
                smooth: true
                source: {
                    if (root.iconSource === "") return "";
                    if (root.iconSource.includes("/") || root.iconSource.includes(".")) return root.iconSource;
                    return Quickshell.iconPath(root.iconSource, "image-missing");
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - x - chevron.width
                text: root.cleanText
                color: menuMouse.containsMouse ? "#EAEAEA" : (root.expanded ? "#EAEAEA" : "#C8C8D0")
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 12
                font.weight: menuMouse.containsMouse ? Font.DemiBold : Font.Medium
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter

                Behavior on color {
                    ColorAnimation { duration: 115; easing.type: Easing.OutCubic }
                }
            }

            Text {
                id: chevron
                visible: root.hasSubmenu
                anchors.verticalCenter: parent.verticalCenter
                width: visible ? 14 : 0
                text: root.expanded ? "▾" : "▸"
                color: menuMouse.containsMouse ? ThemeService.primary : "#787880"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
                horizontalAlignment: Text.AlignRight
            }
        }
    }

    MouseArea {
        id: menuMouse
        anchors.fill: parent
        enabled: !root.isSeparator
        hoverEnabled: true
        cursorShape: root.isSeparator ? Qt.ArrowCursor : Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
