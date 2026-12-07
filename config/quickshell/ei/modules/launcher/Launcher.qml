import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../../services"
import "../../config"
import "../../components"

PanelWindow {
    id: launcherWindow

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-launcher"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0

    color: "transparent"
    visible: OverlayService.activeOverlay === "launcher"

    property string searchText: ""
    property var results: LauncherService.search(searchText)
    property int selectedIndex: 0
    property real openOpacity: 1.0
    property real openOffsetY: 0.0

    onVisibleChanged: {
        if (visible) {
            searchText = "";
            searchInputText.text = "";
            selectedIndex = 0;
            openOpacity = 0.0;
            openOffsetY = -6.0;
            Qt.callLater(() => {
                openOpacity = 1.0;
                openOffsetY = 0.0;
                searchInputText.forceInputFocus();
            });
        }
    }

    ClickOutsideArea {
        anchors.fill: parent
        fillColor: "transparent"
        onClicked: OverlayService.closeOverlay("launcher")
    }

    Behavior on openOpacity {
        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
    }
    Behavior on openOffsetY {
        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
    }

    SolidBlock {
        id: launcherCard
        width: 420
        height: 492
        anchors.centerIn: parent
        bgColor: ThemeService.background
        cornerRadius: 4
        allBorders: false
        opacity: launcherWindow.openOpacity

        transform: Translate {
            y: launcherWindow.openOffsetY
        }

        // Prevent clicks inside card from hitting ClickOutsideArea
        MouseArea {
            anchors.fill: parent
            onClicked: {}
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // Top Integrated Search Input Strip (no 4-sided box)
            SearchField {
                id: searchInputText
                Layout.fillWidth: true
                Layout.preferredHeight: 48
                Layout.minimumHeight: 48
                Layout.maximumHeight: 48
                Layout.fillHeight: false
                borderWidth: 0
                fieldColor: "transparent"
                fontFamily: "JetBrainsMono Nerd Font"
                inputPixelSize: 13
                inputTextColor: "#EAEAEA"
                placeholderColor: "#787880"
                icon: ""
                iconFont: ThemeService.iconFont
                iconPixelSize: 14
                focusedIconColor: ThemeService.primary
                idleIconColor: "#787880"
                horizontalPadding: 20
                fieldSpacing: 12
                placeholder: "Search applications..."

                onTextChanged: {
                    launcherWindow.searchText = text;
                    launcherWindow.selectedIndex = 0;
                }

                onKeyPressed: event => {
                    const resultsCount = resultsListView.count;
                    if (event.key === Qt.Key_Down || (event.key === Qt.Key_Tab && !(event.modifiers & Qt.ShiftModifier))) {
                        launcherWindow.selectedIndex = NavigationService.nextIndex(launcherWindow.selectedIndex, resultsCount);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || (event.key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier))) {
                        launcherWindow.selectedIndex = NavigationService.previousIndex(launcherWindow.selectedIndex, resultsCount);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
                        if (resultsCount > 0 && launcherWindow.selectedIndex >= 0 && launcherWindow.selectedIndex < resultsCount) {
                            LauncherService.launch(launcherWindow.results[launcherWindow.selectedIndex]);
                            OverlayService.closeOverlay("launcher");
                        }
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Escape) {
                        OverlayService.closeOverlay("launcher");
                        event.accepted = true;
                    }
                }
            }

            // Results List Container
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                ListView {
                    id: resultsListView
                    anchors.fill: parent
                    topMargin: 6
                    bottomMargin: 6
                    model: launcherWindow.results
                    clip: true
                    spacing: 0
                    boundsBehavior: Flickable.StopAtBounds
                    currentIndex: launcherWindow.selectedIndex
                    visible: launcherWindow.results.length > 0
                    onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

                    delegate: Item {
                        id: itemRect
                        required property int index
                        required property var modelData

                        readonly property bool highlighted: (index === launcherWindow.selectedIndex) || itemMouseArea.containsMouse

                        width: resultsListView.width
                        height: 54

                        // Inset highlight block with flush 2px left accent bar (no 1px border edges)
                        Rectangle {
                            id: itemHighlightBg
                            anchors.fill: parent
                            anchors.leftMargin: 6
                            anchors.rightMargin: 6
                            anchors.topMargin: 2
                            anchors.bottomMargin: 2
                            topLeftRadius: 0
                            bottomLeftRadius: 0
                            topRightRadius: 2
                            bottomRightRadius: 2
                            color: itemMouseArea.pressed
                                ? "#1C1C1C"
                                : (itemRect.highlighted ? "#151515" : "transparent")

                            Behavior on color {
                                ColorAnimation { duration: 115; easing.type: Easing.OutCubic }
                            }

                            // Full-height 2px Left Accent Bar flush with left edge of highlight block
                            Rectangle {
                                id: leftBar
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                width: 2
                                height: parent.height
                                color: ThemeService.primary
                                opacity: itemRect.highlighted ? 1.0 : 0.0
                                transform: Scale {
                                    origin.x: leftBar.width / 2
                                    origin.y: leftBar.height / 2
                                    yScale: itemRect.highlighted ? 1.0 : 0.0
                                    Behavior on yScale {
                                        NumberAnimation { duration: 140; easing.type: Easing.OutQuint }
                                    }
                                }

                                Behavior on opacity {
                                    NumberAnimation { duration: 130; easing.type: Easing.OutCubic }
                                }
                            }
                        }

                        // Foreground Content with 3px subtle horizontal nudge
                        Item {
                            anchors.fill: parent
                            anchors.leftMargin: 22
                            anchors.rightMargin: 22

                            RowLayout {
                                y: 0
                                x: itemRect.highlighted ? 3 : 0
                                width: parent.width - 3
                                height: parent.height
                                spacing: 12

                                Behavior on x {
                                    NumberAnimation { duration: 130; easing.type: Easing.OutCubic }
                                }

                                IconImage {
                                    Layout.preferredWidth: 18
                                    Layout.preferredHeight: 18
                                    Layout.alignment: Qt.AlignVCenter
                                    source: Quickshell.iconPath(modelData.icon) || ""
                                }

                                Column {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: 2

                                    Text {
                                        width: parent.width
                                        text: modelData.name
                                        color: "#EAEAEA"
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 13
                                        font.weight: itemRect.highlighted ? Font.DemiBold : Font.Medium
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        visible: (modelData.comment || "") !== ""
                                        width: parent.width
                                        text: modelData.comment || ""
                                        color: "#787880"
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                    }
                                }

                                Text {
                                    visible: itemRect.highlighted
                                    Layout.alignment: Qt.AlignVCenter
                                    text: "↵"
                                    color: ThemeService.primary
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 12
                                }
                            }
                        }

                        MouseArea {
                            id: itemMouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: launcherWindow.selectedIndex = index
                            onClicked: {
                                LauncherService.launch(modelData);
                                OverlayService.closeOverlay("launcher");
                            }
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: launcherWindow.results.length === 0
                    text: "No applications found"
                    color: "#787880"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                }
            }
        }
    }
}
