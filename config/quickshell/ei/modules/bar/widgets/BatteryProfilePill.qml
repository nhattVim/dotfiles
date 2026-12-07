import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../../services"
import "../../../config"
import "../../../components"

PillSurface {
    id: root

    property int pillHeight: ThemeService.sideCapsuleHeight
    property int closePopupsToken: 0
    property var triggerProfile: null
    property var profileActions: [
        { label: "Power Saver", action: "power-saver" },
        { label: "Balanced", action: "balanced" },
        { label: "Performance", action: "performance" }
    ]

    signal popupOpened()

    height: pillHeight
    width: batteryRow.implicitWidth + ThemeService.radiusLarge
    onClicked: batteryPopup.toggle()

    Row {
        id: batteryRow
        anchors.centerIn: parent
        spacing: ThemeService.spacingSmall

        Text {
            text: BatteryService.isCharging ? "󰂄" : ""
            font.family: ThemeService.iconFont
            font.pixelSize: 12
            color: BatteryService.isCharging ? ThemeService.success : ThemeService.secondary
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            text: BatteryService.available ? Math.round(BatteryService.percentage) + "%" : "AC"
            font.family: ThemeService.fontName
            font.pixelSize: 11
            font.weight: Font.DemiBold
            color: ThemeService.foreground
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    PopupSurface {
        id: batteryPopup

        property int popupWidth: 218

        anchor.item: root
        anchor.rect.x: root.width - implicitWidth
        anchor.rect.y: root.height + ThemeService.spacingMedium
        anchor.rect.width: 0
        anchor.rect.height: 0

        popupPadding: 0
        implicitWidth: popupWidth
        implicitHeight: batteryPopupCol.implicitHeight

        onOpening: {
            OverlayService.closeIsland(false);
            root.popupOpened();
            PowerProfileService.refresh();
        }

        Column {
            id: batteryPopupCol
            width: parent.width
            spacing: 0

            // Minimal Monospace Telemetry Header
            Item {
                width: parent.width
                height: 36

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 20
                    anchors.rightMargin: 20

                    Text {
                        text: "Profile"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: "#787880"
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: BatteryService.available
                            ? (Math.round(BatteryService.percentage) + "%" + (BatteryService.isCharging ? " ⚡" : ""))
                            : "AC"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: "#EAEAEA"
                    }
                }
            }

            Hairline {
                width: parent.width
            }

            Item {
                width: parent.width
                height: 4
            }

            Repeater {
                model: root.profileActions

                MinimalMenuItem {
                    required property int index
                    required property var modelData
                    readonly property bool isCur: PowerProfileService.activeProfile === modelData.action

                    width: batteryPopupCol.width
                    text: modelData.label
                    trailingText: isCur ? "●" : ""
                    active: isCur
                    showTopDivider: false
                    accentColor: ThemeService.primary
                    fontPixelSize: 12
                    horizontalPadding: 22
                    verticalPadding: 12

                    onClicked: {
                        if (root.triggerProfile) root.triggerProfile(modelData.action);
                        batteryPopup.close();
                    }
                }
            }

            Item {
                width: parent.width
                height: 4
            }
        }
    }

    onClosePopupsTokenChanged: batteryPopup.close()
}
