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
    WlrLayershell.namespace: "ei:wallpaper-picker"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0

    color: "transparent"
    visible: OverlayService.activeOverlay === "wallpaper"

    property bool previewFull: false
    property string searchText: ""
    property int selectedIndex: 0
    property real animatedIndex: 0

    Behavior on animatedIndex {
        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
    }

    onSelectedIndexChanged: {
        animatedIndex = selectedIndex;
    }

    readonly property var roleNames: ["PRIMARY", "SECONDARY", "TERTIARY", "CONTAINER", "SURFACE"]
    readonly property var displayedItems: buildDisplayedItems()
    readonly property var selectedItem: (selectedIndex >= 0 && selectedIndex < displayedItems.length) ? displayedItems[selectedIndex] : null

    function contrastTextColor(hex) {
        const cleaned = String(hex || "").replace("#", "");
        if (cleaned.length !== 6) return "#FFFFFF";
        const r = parseInt(cleaned.slice(0, 2), 16) / 255;
        const g = parseInt(cleaned.slice(2, 4), 16) / 255;
        const b = parseInt(cleaned.slice(4, 6), 16) / 255;
        const lum = 0.2126 * r + 0.7152 * g + 0.0722 * b;
        return lum > 0.44 ? "#0E1017" : "#FFFFFF";
    }

    function fileBaseName(path) {
        const parts = String(path || "").split("/");
        const file = parts.length > 0 ? parts[parts.length - 1] : String(path || "");
        const dot = file.lastIndexOf(".");
        return dot > 0 ? file.slice(0, dot) : file;
    }

    function fileName(path) {
        const parts = String(path || "").split("/");
        return parts.length > 0 ? parts[parts.length - 1] : String(path || "");
    }

    function buildDisplayedItems() {
        const metaMap = WallpaperService.metadataMap;
        const rawPaths = WallpaperService.wallpaperPaths || [];
        const needle = String(searchText || "").trim().toLowerCase();
        const paths = needle === ""
            ? rawPaths
            : rawPaths.filter(p => fileName(p).toLowerCase().indexOf(needle) !== -1 || p.toLowerCase().indexOf(needle) !== -1);

        const items = paths.map(p => {
            const m = metaMap[p] || WallpaperService.getMeta(p);
            return {
                id: p,
                path: p,
                title: fileBaseName(p),
                file: fileName(p),
                ext: m.ext || "IMG",
                resolution: m.resolution || "-- x --",
                sizeText: m.sizeText || "--",
                palette: (m.palette && m.palette.length === 5) ? m.palette : ["#BB9AF7", "#7AA2F7", "#E0AF68", "#22273A", "#161925"],
                thumb: "file://" + p,
                preview: "file://" + p,
                current: p === WallpaperService.currentWallpaper
            };
        });

        items.sort((a, b) => a.title.localeCompare(b.title));
        return items;
    }

    function syncSelectedToCurrent() {
        const items = displayedItems;
        if (items.length === 0) {
            selectedIndex = 0;
            return;
        }
        const curIdx = items.findIndex(it => it.current);
        selectedIndex = curIdx >= 0 ? curIdx : 0;
    }

    function stepSelection(delta, wrap) {
        const len = displayedItems.length;
        if (len === 0) return;
        if (wrap) {
            selectedIndex = (selectedIndex + delta + len) % len;
        } else {
            selectedIndex = Math.max(0, Math.min(len - 1, selectedIndex + delta));
        }
    }

    function jumpRandom() {
        const len = displayedItems.length;
        if (len <= 1) return;
        let idx = Math.floor(Math.random() * (len - 1));
        if (idx >= selectedIndex) idx += 1;
        selectedIndex = idx;
    }

    function applySelected(closeAfter) {
        if (!selectedItem) return;
        WallpaperService.setWallpaperByPath(selectedItem.path);
        if (closeAfter) {
            OverlayService.closeOverlay("wallpaper");
        }
    }

    onVisibleChanged: {
        if (visible) {
            previewFull = false;
            searchText = "";
            searchInput.text = "";
            WallpaperService.refresh();
            syncSelectedToCurrent();
            animatedIndex = selectedIndex;
            Qt.callLater(() => keyFocusScope.forceActiveFocus());
        }
    }

    onDisplayedItemsChanged: {
        if (displayedItems.length === 0) {
            selectedIndex = 0;
        } else if (selectedIndex >= displayedItems.length) {
            selectedIndex = displayedItems.length - 1;
        }
    }

    // Double-buffered full-screen preview ONLY when Space is toggled (zero flash on switch)
    Item {
        id: fullPreviewLayer
        anchors.fill: parent
        visible: root.previewFull && root.selectedItem !== null

        readonly property string targetSource: (root.previewFull && root.selectedItem) ? root.selectedItem.preview : ""

        Rectangle {
            anchors.fill: parent
            color: ThemeService.background
        }

        Image {
            id: previewBackImg
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: root.width > 0 ? root.width : 1920
            sourceSize.height: root.height > 0 ? root.height : 1080
            asynchronous: false
            cache: true
            mipmap: true
        }

        Image {
            id: previewFrontImg
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: root.width > 0 ? root.width : 1920
            sourceSize.height: root.height > 0 ? root.height : 1080
            asynchronous: true
            cache: true
            mipmap: true
            opacity: status === Image.Ready ? 1.0 : 0.0

            onStatusChanged: {
                if (status === Image.Ready && String(source) !== "") {
                    previewBackImg.source = source;
                }
            }
        }

        onTargetSourceChanged: {
            if (targetSource === "") return;
            if (String(previewBackImg.source) === "") {
                previewBackImg.source = targetSource;
            }
            previewFrontImg.source = targetSource;
        }
    }

    // Transparent click-outside closes picker without dimming current screen
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        onClicked: {
            if (searchInput.inputItem.activeFocus) {
                keyFocusScope.forceActiveFocus();
            } else {
                OverlayService.closeOverlay("wallpaper");
            }
        }
        onWheel: event => {
            const step = event.angleDelta.y > 0 ? -1 : 1;
            root.stepSelection(step, false);
        }
    }

    // Keyboard navigation
    Item {
        id: keyFocusScope
        focus: root.visible && !searchInput.inputItem.activeFocus

        Keys.onTabPressed: event => {
            root.stepSelection(1, true);
            event.accepted = true;
        }

        Keys.onBacktabPressed: event => {
            root.stepSelection(-1, true);
            event.accepted = true;
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                OverlayService.closeOverlay("wallpaper");
                event.accepted = true;
            } else if (event.key === Qt.Key_Left || event.key === Qt.Key_H) {
                root.stepSelection(-1, false);
                event.accepted = true;
            } else if (event.key === Qt.Key_Right || event.key === Qt.Key_L) {
                root.stepSelection(1, false);
                event.accepted = true;
            } else if (event.key === Qt.Key_Space) {
                root.previewFull = !root.previewFull;
                event.accepted = true;
            } else if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
                root.applySelected(true);
                event.accepted = true;
            } else if (event.key === Qt.Key_R) {
                root.jumpRandom();
                event.accepted = true;
            } else if (event.key === Qt.Key_Slash) {
                searchInput.forceInputFocus();
                event.accepted = true;
            } else if (event.key === Qt.Key_Home) {
                root.selectedIndex = 0;
                event.accepted = true;
            } else if (event.key === Qt.Key_End) {
                if (root.displayedItems.length > 0) root.selectedIndex = root.displayedItems.length - 1;
                event.accepted = true;
            }
        }
    }

    // Empty state fallback at bottom center
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 120
        visible: root.displayedItems.length === 0
        width: emptyTxt.implicitWidth + 40
        height: 44
        radius: 0
        color: ThemeService.background
        border.width: 1
        border.color: ThemeService.border

        Text {
            id: emptyTxt
            anchors.centerIn: parent
            text: root.searchText !== "" ? ("No wallpapers matching \"" + root.searchText + "\"") : ("No local wallpapers found in " + WallpaperService.wallpaperDir)
            color: ThemeService.textBright
            font.family: ThemeService.fontName
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
    }

    // Compact action + search + Space preview strip right above center card
    Row {
        id: centerActionRow
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 348
        spacing: 0
        z: 150

        // Compact Search Field
        SearchField {
            id: searchInput
            width: 172
            height: 32
            radius: 0
            fieldColor: ThemeService.background
            focusedBorderColor: ThemeService.primary
            idleBorderColor: ThemeService.border
            horizontalPadding: 9
            fieldSpacing: 6
            iconPixelSize: 12
            inputPixelSize: 11
            placeholder: "Search ( / )"

            onTextChanged: {
                root.searchText = text;
                root.selectedIndex = 0;
            }

            onKeyPressed: event => {
                if (event.key === Qt.Key_Tab && !(event.modifiers & Qt.ShiftModifier)) {
                    root.stepSelection(1, true);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Backtab || (event.key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier))) {
                    root.stepSelection(-1, true);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Right) {
                    root.stepSelection(1, false);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Left) {
                    root.stepSelection(-1, false);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
                    root.applySelected(true);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Escape) {
                    if (searchInput.text !== "") {
                        searchInput.text = "";
                        root.searchText = "";
                    }
                    keyFocusScope.forceActiveFocus();
                    event.accepted = true;
                }
            }
        }

        // Index indicator block
        Rectangle {
            height: 32
            width: idxTxt.implicitWidth + 18
            radius: 0
            color: ThemeService.background
            border.width: 1
            border.color: ThemeService.border

            Text {
                id: idxTxt
                anchors.centerIn: parent
                text: (root.displayedItems.length > 0 ? (root.selectedIndex + 1) : 0) + " / " + root.displayedItems.length
                color: ThemeService.foreground
                font.family: ThemeService.fontName
                font.pixelSize: 10
                font.weight: Font.Bold
            }
        }

        // Apply / Current button
        Rectangle {
            visible: root.selectedItem !== null
            height: 32
            width: actionBtnRow.implicitWidth + 22
            radius: 0
            readonly property bool isCurrent: root.selectedItem ? root.selectedItem.current : false
            color: isCurrent
                ? ThemeService.surface
                : (actionBtnMouse.containsMouse ? ThemeService.secondary : ThemeService.primary)
            border.width: 1
            border.color: isCurrent ? ThemeService.border : ThemeService.primary

            Row {
                id: actionBtnRow
                anchors.centerIn: parent
                spacing: 6

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: parent.parent.isCurrent ? "󰄬" : "󰸉"
                    font.family: ThemeService.iconFont
                    font.pixelSize: 13
                    color: parent.parent.isCurrent ? ThemeService.primary : ThemeService.background
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: parent.parent.isCurrent ? "On your desktop" : "Set wallpaper ↵"
                    font.family: ThemeService.fontName
                    font.pixelSize: 11
                    font.weight: Font.Bold
                    color: parent.parent.isCurrent ? ThemeService.textBright : ThemeService.background
                }
            }

            MouseArea {
                id: actionBtnMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.applySelected(true)
            }
        }

        // Space full-screen preview toggle button
        Rectangle {
            visible: root.selectedItem !== null
            height: 32
            width: previewToggleRow.implicitWidth + 18
            radius: 0
            color: root.previewFull
                ? ThemeService.secondary
                : (previewBtnMouse.containsMouse ? ThemeService.surfaceBright : ThemeService.background)
            border.width: 1
            border.color: root.previewFull ? ThemeService.secondary : ThemeService.border

            Row {
                id: previewToggleRow
                anchors.centerIn: parent
                spacing: 5

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.previewFull ? "󰈉" : "󰈈"
                    font.family: ThemeService.iconFont
                    font.pixelSize: 12
                    color: root.previewFull ? ThemeService.background : ThemeService.primary
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.previewFull ? "Space: Preview ON" : "Space: Preview"
                    font.family: ThemeService.fontName
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    color: root.previewFull ? ThemeService.background : ThemeService.foreground
                }
            }

            MouseArea {
                id: previewBtnMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.previewFull = !root.previewFull
            }
        }
    }

    // Bottom curved arc fan-deck carousel floating on current screen
    Item {
        id: carouselArea
        anchors.fill: parent
        visible: root.displayedItems.length > 0
        z: 80

        readonly property int cardWidth: 225
        readonly property int cardHeight: 302
        readonly property int stepX: 206

        Repeater {
            model: root.displayedItems

            delegate: Item {
                id: cardSlot
                required property int index
                required property var modelData

                readonly property real delta: index - root.animatedIndex
                readonly property bool isCenter: index === root.selectedIndex
                readonly property bool inView: Math.abs(delta) <= 5.5

                visible: inView
                width: carouselArea.cardWidth
                height: carouselArea.cardHeight
                x: carouselArea.width / 2 + delta * carouselArea.stepX - width / 2
                y: carouselArea.height - height - 18 + Math.pow(Math.abs(delta), 1.6) * 16
                rotation: delta * 5.0
                scale: Math.abs(delta) < 0.6 ? (1.06 - Math.abs(delta) * 0.14) : 0.96
                z: 100 - Math.round(Math.abs(delta) * 10)
                transformOrigin: Item.Bottom

                readonly property color cardAccent: (modelData.palette && modelData.palette.length > 0) ? modelData.palette[0] : ThemeService.primary

                Rectangle {
                    id: cardFrame
                    anchors.fill: parent
                    radius: 0
                    color: ThemeService.surface
                    border.width: cardSlot.isCenter ? 2 : 1
                    border.color: cardSlot.isCenter ? cardSlot.cardAccent : ThemeService.border
                    clip: true

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: cardFrame.border.width
                        spacing: 0

                        // Top tag header on centered card
                        Rectangle {
                            visible: cardSlot.isCenter
                            Layout.fillWidth: true
                            Layout.preferredHeight: 20
                            Layout.minimumHeight: 20
                            Layout.maximumHeight: 20
                            radius: 0
                            color: ThemeService.background

                            Rectangle {
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: Math.min(parent.width - 12, tagTxt.implicitWidth + 14)
                                radius: 0
                                color: cardSlot.cardAccent

                                Text {
                                    id: tagTxt
                                    anchors.centerIn: parent
                                    text: "// " + String(modelData.title || "").toUpperCase()
                                    color: root.contrastTextColor(cardSlot.cardAccent)
                                    font.family: ThemeService.fontName
                                    font.pixelSize: 9
                                    font.weight: Font.Black
                                    elide: Text.ElideRight
                                    width: parent.width - 8
                                    horizontalAlignment: Text.AlignHCenter
                                }
                            }
                        }

                        // Thumbnail block
                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true

                            Image {
                                anchors.fill: parent
                                source: modelData.thumb || ""
                                fillMode: Image.PreserveAspectCrop
                                sourceSize.width: 320
                                sourceSize.height: 220
                                asynchronous: true
                                cache: true
                            }

                            Rectangle {
                                visible: Boolean(modelData.current)
                                anchors.left: parent.left
                                anchors.bottom: parent.bottom
                                anchors.margins: 6
                                width: curBadgeTxt.implicitWidth + 12
                                height: 18
                                radius: 0
                                color: ThemeService.primary

                                Text {
                                    id: curBadgeTxt
                                    anchors.centerIn: parent
                                    text: "✓ current"
                                    font.family: ThemeService.fontName
                                    font.pixelSize: 9
                                    font.weight: Font.Black
                                    color: ThemeService.background
                                }
                            }
                        }

                        // 5 Solid Color Palette Strips
                        Repeater {
                            model: 5

                            delegate: Rectangle {
                                required property int index
                                readonly property string swatchHex: (modelData.palette && modelData.palette[index]) ? modelData.palette[index] : "#161925"
                                readonly property color txtColor: root.contrastTextColor(swatchHex)

                                Layout.fillWidth: true
                                Layout.preferredHeight: 20
                                Layout.minimumHeight: 20
                                Layout.maximumHeight: 20
                                radius: 0
                                color: swatchHex

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8

                                    Text {
                                        text: root.roleNames[index]
                                        color: txtColor
                                        font.family: ThemeService.fontName
                                        font.pixelSize: 8
                                        font.weight: Font.Black
                                    }

                                    Item { Layout.fillWidth: true }

                                    Text {
                                        text: swatchHex
                                        color: txtColor
                                        font.family: ThemeService.fontName
                                        font.pixelSize: 8
                                        font.weight: Font.Bold
                                    }
                                }
                            }
                        }

                        // Bottom Metadata Footer
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 42
                            Layout.minimumHeight: 42
                            Layout.maximumHeight: 42
                            radius: 0
                            color: ThemeService.background

                            Column {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                anchors.topMargin: 6
                                spacing: 2

                                Text {
                                    width: parent.width
                                    text: modelData.title || ""
                                    color: ThemeService.textBright
                                    font.family: ThemeService.fontName
                                    font.pixelSize: 11
                                    font.weight: Font.Bold
                                    elide: Text.ElideRight
                                }

                                Text {
                                    width: parent.width
                                    text: (modelData.ext || "IMG") + "  •  " + (modelData.resolution || "-- x --") + "  •  " + (modelData.sizeText || "--")
                                    color: ThemeService.textDim
                                    font.family: ThemeService.fontName
                                    font.pixelSize: 9
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (cardSlot.isCenter) {
                                root.applySelected(true);
                            } else {
                                root.selectedIndex = cardSlot.index;
                            }
                        }
                        onWheel: event => {
                            const step = event.angleDelta.y > 0 ? -1 : 1;
                            root.stepSelection(step, false);
                        }
                    }
                }
            }
        }
    }
}
