import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../services"
import "../../config"
import "../../components"

PanelWindow {
    id: root

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "ei:clipboard"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0

    color: "transparent"
    visible: OverlayService.activeOverlay === "clipboard"

    property string searchText: ""
    property var results: ClipboardService.search(searchText)
    property int selectedIndex: 0
    property real openOpacity: 1.0
    property real openOffsetY: 0.0

    onVisibleChanged: {
        if (visible) {
            searchText = "";
            searchInput.text = "";
            selectedIndex = 0;
            ClipboardService.refresh();
            openOpacity = 0.0;
            openOffsetY = -6.0;
            Qt.callLater(() => {
                openOpacity = 1.0;
                openOffsetY = 0.0;
                searchInput.forceInputFocus();
            });
        }
    }

    function copySelected() {
        if (selectedIndex >= 0 && selectedIndex < results.length) {
            ClipboardService.copyEntry(results[selectedIndex].line);
            OverlayService.closeOverlay("clipboard");
        }
    }

    function deleteSelected() {
        if (selectedIndex >= 0 && selectedIndex < results.length) {
            ClipboardService.deleteEntry(results[selectedIndex].line);
            selectedIndex = Math.max(0, Math.min(selectedIndex, results.length - 2));
        }
    }

    ClickOutsideArea {
        anchors.fill: parent
        fillColor: "transparent"
        onClicked: OverlayService.closeOverlay("clipboard")
    }

    Behavior on openOpacity {
        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
    }
    Behavior on openOffsetY {
        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
    }

    SolidBlock {
        id: clipboardCard
        width: 580
        height: 452
        anchors.centerIn: parent
        bgColor: ThemeService.background
        cornerRadius: 4
        allBorders: false
        opacity: root.openOpacity

        transform: Translate {
            y: root.openOffsetY
        }

        MouseArea {
            anchors.fill: parent
            onClicked: {}
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // Top Integrated Search Input Strip (no 4-sided box)
            SearchField {
                id: searchInput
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
                iconFont: ThemeService.iconFont
                iconPixelSize: 14
                focusedIconColor: ThemeService.primary
                idleIconColor: "#787880"
                horizontalPadding: 20
                fieldSpacing: 12
                placeholder: "Search clipboard history..."

                onTextChanged: {
                    root.searchText = text;
                    root.selectedIndex = 0;
                }

                onKeyPressed: event => {
                    const count = clipboardList.count;
                    if (event.key === Qt.Key_Down || (event.key === Qt.Key_Tab && !(event.modifiers & Qt.ShiftModifier))) {
                        root.selectedIndex = NavigationService.nextIndex(root.selectedIndex, count);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || (event.key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier))) {
                        root.selectedIndex = NavigationService.previousIndex(root.selectedIndex, count);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
                        root.copySelected();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Delete) {
                        if (event.modifiers & Qt.ShiftModifier) {
                            ClipboardService.clearAll();
                        } else {
                            root.deleteSelected();
                        }
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Escape) {
                        OverlayService.closeOverlay("clipboard");
                        event.accepted = true;
                    }
                }
            }

            // Clipboard Entries List
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                ListView {
                    id: clipboardList
                    anchors.fill: parent
                    topMargin: 6
                    bottomMargin: 6
                    clip: true
                    spacing: 0
                    model: root.results
                    currentIndex: root.selectedIndex
                    boundsBehavior: Flickable.StopAtBounds
                    visible: root.results.length > 0
                    onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

                    delegate: MinimalMenuItem {
                        required property int index
                        required property var modelData

                        width: clipboardList.width
                        text: modelData.preview
                        trailingText: String(index + 1).padStart(2, "0")
                        active: index === root.selectedIndex
                        showTopDivider: false
                        elevatedColor: "#151515"
                        pressedColor: "#1C1C1C"
                        accentColor: ThemeService.primary
                        fontPixelSize: 13
                        horizontalPadding: 22
                        verticalPadding: 16

                        onHovered: root.selectedIndex = index
                        onClicked: {
                            ClipboardService.copyEntry(modelData.line);
                            OverlayService.closeOverlay("clipboard");
                        }
                    }
                }

                Column {
                    anchors.centerIn: parent
                    spacing: 8
                    visible: !ClipboardService.loading && root.results.length === 0

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: ClipboardService.error !== "" ? ClipboardService.error : "Clipboard history is empty"
                        color: ClipboardService.error !== "" ? ThemeService.danger : "#787880"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                    }
                }
            }
        }
    }
}
