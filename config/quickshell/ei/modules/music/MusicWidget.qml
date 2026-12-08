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
    WlrLayershell.namespace: "ei:music"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0

    color: "transparent"
    visible: OverlayService.activeOverlay === "music"

    property string searchText: ""
    property int selectedIndex: 0
    readonly property var displayedTracks: MusicMenuService.filterTracks(searchText)
    readonly property int volumePercent: Math.round(MusicMenuService.volume * 100)
    readonly property string activeSectionTitle: {
        if (MusicMenuService.activeCategory === "youtube" && MusicMenuService.lastOnlineQuery !== "") {
            return "YOUTUBE: " + String(MusicMenuService.lastOnlineQuery).toUpperCase();
        }
        const cat = MusicMenuService.categories.find(c => c.id === MusicMenuService.activeCategory);
        return cat ? String(cat.label || "").toUpperCase() : "TOP MUSIC";
    }

    function focusSearch() {
        if (typeof searchInput !== "undefined" && searchInput) {
            searchInput.forceInputFocus();
        }
    }

    onVisibleChanged: {
        if (visible) {
            MusicMenuService.ensureLoaded();
            selectedIndex = 0;
            Qt.callLater(() => root.focusSearch());
        }
    }

    onDisplayedTracksChanged: {
        if (displayedTracks.length === 0) {
            selectedIndex = 0;
        } else if (selectedIndex >= displayedTracks.length) {
            selectedIndex = displayedTracks.length - 1;
        }
    }

    function switchCategoryStep(delta) {
        const oldCat = MusicMenuService.activeCategory;
        const trimmed = String(searchText || "").trim();
        selectedIndex = 0;
        MusicMenuService.cycleCategory(delta);
        if (oldCat === "youtube" && MusicMenuService.activeCategory !== "youtube" && trimmed !== "" && trimmed === MusicMenuService.lastOnlineQuery) {
            searchText = "";
            searchInput.text = "";
        }
        searchInput.forceInputFocus();
    }

    function chooseCategory(catId) {
        const oldCat = MusicMenuService.activeCategory;
        const trimmed = String(searchText || "").trim();
        selectedIndex = 0;
        MusicMenuService.selectCategory(catId);
        if (oldCat === "youtube" && catId !== "youtube" && trimmed !== "" && trimmed === MusicMenuService.lastOnlineQuery) {
            searchText = "";
            searchInput.text = "";
        }
        searchInput.forceInputFocus();
    }

    function activateSelectedOrSearch(forceOnlineSearch) {
        const trimmed = String(searchText || "").trim();
        const isYtTab = MusicMenuService.activeCategory === "youtube";

        if (forceOnlineSearch && trimmed !== "") {
            selectedIndex = 0;
            MusicMenuService.searchOnline(trimmed);
            return;
        }

        if (isYtTab && trimmed !== "" && (trimmed !== MusicMenuService.lastOnlineQuery || displayedTracks.length === 0)) {
            selectedIndex = 0;
            MusicMenuService.searchOnline(trimmed);
            return;
        }

        if (displayedTracks.length > 0 && selectedIndex >= 0 && selectedIndex < displayedTracks.length) {
            MusicMenuService.playTrackFromList(displayedTracks[selectedIndex], displayedTracks);
            return;
        }

        if (trimmed !== "") {
            selectedIndex = 0;
            MusicMenuService.searchOnline(trimmed);
        }
    }

    ClickOutsideArea {
        anchors.fill: parent
        fillColor: ThemeService.scrimColor
        onClicked: OverlayService.closeOverlay("music")
    }

    OverlayCard {
        id: menuCard
        width: Math.min(520, root.width - 64)
        height: Math.min(584, root.height - 64)
        anchors.centerIn: parent
        radius: 4
        rectColor: ThemeService.background
        rectOpacity: 1.0
        borderColor: ThemeService.border
        borderOpacityValue: 1.0

        MouseArea {
            anchors.fill: parent
            onPressed: searchInput.forceInputFocus()
            onClicked: {}
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 0

            // 1. Top Search & Auto Next Row (borderless, solid background without shaded strip)
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                Layout.minimumHeight: 40
                Layout.maximumHeight: 40
                Layout.fillHeight: false
                spacing: 0

                SearchField {
                    id: searchInput
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 0
                    borderWidth: 0
                    fieldColor: "transparent"
                    horizontalPadding: 14
                    fieldSpacing: 10
                    inputPixelSize: 12
                    placeholder: MusicMenuService.activeCategory === "youtube"
                        ? "Search YouTube song + Enter..."
                        : "Filter chart or type song..."

                    Component.onCompleted: {
                        if (root.visible) Qt.callLater(() => forceInputFocus());
                    }

                    onTextChanged: {
                        root.searchText = text;
                        root.selectedIndex = 0;
                    }

                    onKeyPressed: event => {
                        const count = trackListView.count;
                        const ctrl = Boolean(event.modifiers & Qt.ControlModifier);
                        const shift = Boolean(event.modifiers & Qt.ShiftModifier);
                        const isTab = event.key === Qt.Key_Tab;
                        const isBacktab = event.key === Qt.Key_Backtab;

                        if (event.key === Qt.Key_Escape) {
                            OverlayService.closeOverlay("music");
                            event.accepted = true;
                        } else if (ctrl && (isBacktab || (isTab && shift))) {
                            root.switchCategoryStep(-1);
                            event.accepted = true;
                        } else if (ctrl && isTab) {
                            root.switchCategoryStep(1);
                            event.accepted = true;
                        } else if (isBacktab || (isTab && shift)) {
                            root.selectedIndex = NavigationService.previousIndex(root.selectedIndex, count);
                            event.accepted = true;
                        } else if (isTab) {
                            root.selectedIndex = NavigationService.nextIndex(root.selectedIndex, count);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Down) {
                            root.selectedIndex = NavigationService.nextIndex(root.selectedIndex, count);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up) {
                            root.selectedIndex = NavigationService.previousIndex(root.selectedIndex, count);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
                            root.activateSelectedOrSearch(ctrl);
                            event.accepted = true;
                        } else if (ctrl && event.key === Qt.Key_Space) {
                            MusicMenuService.togglePause();
                            event.accepted = true;
                        } else if (ctrl && event.key === Qt.Key_Right) {
                            MusicMenuService.playNext();
                            event.accepted = true;
                        } else if (ctrl && event.key === Qt.Key_Left) {
                            MusicMenuService.playPrevious();
                            event.accepted = true;
                        } else if (ctrl && event.key === Qt.Key_R) {
                            MusicMenuService.refreshCurrent();
                            event.accepted = true;
                        }
                    }
                }

                // Auto Next Text Action
                Rectangle {
                    Layout.preferredWidth: autoTxt.implicitWidth + 16
                    Layout.fillHeight: true
                    radius: 2
                    color: autoMouse.containsMouse ? ThemeService.surface : "transparent"
                    border.width: 0

                    Text {
                        id: autoTxt
                        anchors.centerIn: parent
                        text: MusicMenuService.autoNext ? "AUTO: ON" : "AUTO: OFF"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        color: MusicMenuService.autoNext ? ThemeService.success : ThemeService.textDim
                    }

                    MouseArea {
                        id: autoMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            MusicMenuService.autoNext = !MusicMenuService.autoNext;
                            searchInput.forceInputFocus();
                        }
                    }
                }
            }

            // 2. Text-only Category Tabs Bar (evenly distributed across card width)
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 38
                Layout.minimumHeight: 38
                Layout.maximumHeight: 38
                Layout.fillHeight: false

                Row {
                    id: tabsRow
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter

                    function updateTabSpacing() {
                        const n = tabsRepeater.count;
                        if (n <= 1) {
                            spacing = 0;
                            return;
                        }
                        let sum = 0;
                        for (let i = 0; i < n; i++) {
                            const item = tabsRepeater.itemAt(i);
                            if (item) sum += item.tabLabelWidth;
                        }
                        spacing = Math.max(18, (width - sum) / (n - 1));
                    }

                    onWidthChanged: updateTabSpacing()
                    Component.onCompleted: Qt.callLater(updateTabSpacing)

                    Repeater {
                        id: tabsRepeater
                        model: MusicMenuService.categories
                        onItemAdded: Qt.callLater(tabsRow.updateTabSpacing)
                        onItemRemoved: Qt.callLater(tabsRow.updateTabSpacing)

                        delegate: Item {
                            required property var modelData
                            readonly property bool activeTab: MusicMenuService.activeCategory === modelData.id
                            readonly property real tabLabelWidth: tabText.implicitWidth

                            width: tabLabelWidth
                            height: 36
                            onTabLabelWidthChanged: Qt.callLater(tabsRow.updateTabSpacing)

                            Text {
                                id: tabText
                                anchors.centerIn: parent
                                text: String(modelData.label || "").toUpperCase()
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                font.weight: activeTab ? Font.ExtraBold : Font.DemiBold
                                color: activeTab
                                    ? ThemeService.primary
                                    : (tabTextMouse.containsMouse ? ThemeService.textBright : ThemeService.textDim)

                                Behavior on color { ColorAnimation { duration: 120 } }
                            }

                            // Thin bottom underline indicator for active text tab
                            Rectangle {
                                visible: activeTab
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                height: 2
                                color: ThemeService.primary
                            }

                            MouseArea {
                                id: tabTextMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.chooseCategory(modelData.id)
                            }
                        }
                    }
                }
            }

            // 3. Section Header Line (matching screenshot: "TOP VN  25 TRACKS  ──────────")
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 24
                Layout.minimumHeight: 24
                Layout.maximumHeight: 24
                Layout.fillHeight: false
                spacing: 8

                Text {
                    text: root.activeSectionTitle
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    font.letterSpacing: 1.1
                    color: ThemeService.textDim
                }

                Text {
                    text: String(root.displayedTracks.length).padStart(2, "0") + " TRACKS"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    font.letterSpacing: 1.0
                    color: ThemeService.primary
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    Layout.alignment: Qt.AlignVCenter
                    color: ThemeService.border
                }
            }

            // 4. Large Flush Rectangular Track List with Left Highlight Bar
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 140
                clip: true

                ListView {
                    id: trackListView
                    anchors.fill: parent
                    anchors.topMargin: 4
                    anchors.bottomMargin: 8
                    spacing: 0
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.displayedTracks
                    currentIndex: root.selectedIndex
                    visible: !MusicMenuService.loadingList && root.displayedTracks.length > 0

                    onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

                    delegate: Rectangle {
                        id: rowCard
                        required property int index
                        required property var modelData

                        readonly property bool isSelected: index === root.selectedIndex
                        readonly property bool isCurrentTrack: MusicMenuService.currentTrack !== null && MusicMenuService.currentTrack.id === modelData.id
                        readonly property bool isActivelyPlaying: isCurrentTrack && MusicMenuService.isPlaying
                        readonly property bool isTrackBuffering: isCurrentTrack && MusicMenuService.isBuffering
                        readonly property bool isHighlighted: isSelected || rowMouse.containsMouse

                        width: trackListView.width
                        height: 66
                        radius: 0
                        color: isHighlighted
                            ? ThemeService.solidTint(isCurrentTrack ? ThemeService.success : ThemeService.primary, ThemeService.background, 0.19)
                            : (isCurrentTrack
                                ? ThemeService.solidTint(ThemeService.success, ThemeService.background, 0.10)
                                : ThemeService.background)

                        // Left vertical highlight bar (like VOLUME row in screenshot)
                        Rectangle {
                            id: leftHighlightBar
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: 4
                            visible: rowCard.isHighlighted || rowCard.isCurrentTrack
                            color: rowCard.isCurrentTrack
                                ? (rowCard.isTrackBuffering ? ThemeService.warning : ThemeService.success)
                                : ThemeService.primary
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 16
                            anchors.rightMargin: 14
                            spacing: 14

                            // Left status / rank slot (green speaker-note style icon when active)
                            Item {
                                Layout.preferredWidth: 28
                                Layout.preferredHeight: 28

                                Row {
                                    anchors.centerIn: parent
                                    spacing: 2
                                    visible: rowCard.isActivelyPlaying

                                    Repeater {
                                        model: 3

                                        Rectangle {
                                            required property int index
                                            width: 3
                                            readonly property real lvl: CavaService.bars[index * 4] || 0.25
                                            height: Math.max(5, Math.min(18, 5 + lvl * 13))
                                            radius: 0
                                            anchors.verticalCenter: parent.verticalCenter
                                            color: ThemeService.success
                                            Behavior on height { NumberAnimation { duration: 75 } }
                                        }
                                    }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: !rowCard.isActivelyPlaying
                                    text: rowCard.isCurrentTrack
                                        ? (rowCard.isTrackBuffering ? "󰔟" : "󰎆")
                                        : String(modelData.rank || (index + 1)).padStart(2, "0")
                                    font.family: rowCard.isCurrentTrack ? ThemeService.iconFont : "JetBrainsMono Nerd Font"
                                    font.pixelSize: rowCard.isCurrentTrack ? 17 : 12
                                    font.weight: Font.Bold
                                    color: rowCard.isCurrentTrack
                                        ? (rowCard.isTrackBuffering ? ThemeService.warning : ThemeService.success)
                                        : (rowCard.isHighlighted ? ThemeService.primary : ThemeService.textDim)
                                }
                            }

                            // Sharp rectangular artwork (border only shown when artwork is unavailable)
                            Rectangle {
                                readonly property bool hasArtwork: (modelData.artwork || "") !== "" && artThumb.status === Image.Ready

                                Layout.preferredWidth: 44
                                Layout.preferredHeight: 44
                                radius: 0
                                color: hasArtwork ? "transparent" : ThemeService.surface
                                border.width: hasArtwork ? 0 : 1
                                border.color: rowCard.isCurrentTrack
                                    ? ThemeService.success
                                    : (rowCard.isHighlighted ? ThemeService.primary : ThemeService.border)
                                clip: true

                                Image {
                                    id: artThumb
                                    anchors.fill: parent
                                    source: modelData.artwork || ""
                                    fillMode: Image.PreserveAspectCrop
                                    sourceSize.width: 120
                                    sourceSize.height: 120
                                    asynchronous: true
                                    cache: true
                                    visible: (modelData.artwork || "") !== "" && status === Image.Ready
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: !parent.hasArtwork
                                    text: "󰎆"
                                    font.family: ThemeService.iconFont
                                    font.pixelSize: 16
                                    color: ThemeService.primary
                                }
                            }

                            // Track Title + Subtitle (exact clean 2-line hierarchy from screenshot)
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 3

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.title || "Untitled"
                                    color: rowCard.isHighlighted || rowCard.isCurrentTrack ? ThemeService.textBright : ThemeService.foreground
                                    font.family: ThemeService.fontName
                                    font.pixelSize: 14
                                    font.weight: Font.Bold
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.artist || "Unknown Artist"
                                    color: rowCard.isCurrentTrack
                                        ? (rowCard.isTrackBuffering ? ThemeService.warning : ThemeService.success)
                                        : ThemeService.textDim
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                }
                            }

                            // Right flat status text (no button pill box)
                            Text {
                                visible: rowCard.isCurrentTrack || rowCard.isHighlighted
                                text: {
                                    if (rowCard.isTrackBuffering) return "LOADING...";
                                    if (rowCard.isActivelyPlaying) return "PLAYING";
                                    if (rowCard.isCurrentTrack) return "PAUSED";
                                    return "ENTER ↵";
                                }
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                font.letterSpacing: 0.8
                                color: {
                                    if (rowCard.isTrackBuffering) return ThemeService.warning;
                                    if (rowCard.isActivelyPlaying) return ThemeService.success;
                                    if (rowCard.isCurrentTrack) return ThemeService.foreground;
                                    return ThemeService.primary;
                                }
                            }
                        }

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: root.selectedIndex = index
                            onClicked: {
                                root.selectedIndex = index;
                                searchInput.forceInputFocus();
                                if (rowCard.isCurrentTrack) {
                                    MusicMenuService.togglePause();
                                } else {
                                    MusicMenuService.playTrackFromList(modelData, root.displayedTracks);
                                }
                            }
                        }
                    }
                }

                // Loading / Empty State
                Column {
                    anchors.centerIn: parent
                    width: Math.max(120, parent.width - 32)
                    spacing: 10
                    visible: MusicMenuService.loadingList || root.displayedTracks.length === 0

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: MusicMenuService.loadingList ? "󰔟" : "󰎆"
                        font.family: ThemeService.iconFont
                        font.pixelSize: 30
                        color: MusicMenuService.loadingList ? ThemeService.primary : ThemeService.textDim
                    }

                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: {
                            if (MusicMenuService.loadingList) return "LOADING MUSIC LIST...";
                            if (MusicMenuService.listError !== "") return MusicMenuService.listError;
                            if (MusicMenuService.activeCategory === "youtube") {
                                if (String(root.searchText || "").trim() !== "") return "Press Enter to search \"" + root.searchText + "\" on YouTube";
                                return "Type a song name + Enter to search YouTube";
                            }
                            if (String(root.searchText || "").trim() !== "") return "No match in list • Press Enter to search \"" + root.searchText + "\" on YouTube";
                            return "No tracks found";
                        }
                        color: ThemeService.foreground
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }
            }

            // 5. Bottom Background Player & Thick Sharp Volume Bar (matching image bar style)
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 62
                Layout.minimumHeight: 62
                Layout.maximumHeight: 62
                Layout.fillHeight: false
                radius: 0
                color: ThemeService.surface
                border.width: 1
                border.color: MusicMenuService.hasActiveTrack ? ThemeService.primary : ThemeService.border

                // Left accent stripe when active
                Rectangle {
                    visible: MusicMenuService.hasActiveTrack
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: 4
                    color: MusicMenuService.isBuffering ? ThemeService.warning : ThemeService.success
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 10
                    spacing: 8

                    Rectangle {
                        readonly property bool hasActiveArt: (MusicMenuService.currentTrack?.artwork || "") !== "" && activeArt.status === Image.Ready

                        Layout.preferredWidth: 36
                        Layout.preferredHeight: 36
                        radius: 0
                        color: hasActiveArt ? "transparent" : ThemeService.background
                        border.width: hasActiveArt ? 0 : 1
                        border.color: ThemeService.border
                        clip: true

                        Image {
                            id: activeArt
                            anchors.fill: parent
                            source: MusicMenuService.currentTrack?.artwork || ""
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 120
                            sourceSize.height: 120
                            asynchronous: true
                            visible: (MusicMenuService.currentTrack?.artwork || "") !== "" && status === Image.Ready
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: !parent.hasActiveArt
                            text: MusicMenuService.isBuffering ? "󰔟" : "󰎆"
                            font.family: ThemeService.iconFont
                            font.pixelSize: 15
                            color: ThemeService.primary
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            Layout.fillWidth: true
                            text: MusicMenuService.currentTrack
                                ? MusicMenuService.currentTrack.title
                                : "NO TRACK PLAYING"
                            color: ThemeService.textBright
                            font.family: ThemeService.fontName
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: {
                                if (!MusicMenuService.currentTrack) return "Select track to play";
                                const st = MusicMenuService.isBuffering
                                    ? "BUFFERING"
                                    : (MusicMenuService.isPaused ? "PAUSED" : "PLAYING");
                                return (MusicMenuService.currentTrack.artist || "") + "  •  " + st;
                            }
                            color: MusicMenuService.isBuffering
                                ? ThemeService.warning
                                : (MusicMenuService.isPlaying ? ThemeService.success : ThemeService.textDim)
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                            elide: Text.ElideRight
                        }
                    }

                    // Sharp thick Volume Bar (balanced for 520px card)
                    RowLayout {
                        Layout.preferredWidth: 118
                        Layout.preferredHeight: 28
                        spacing: 6

                        Text {
                            text: MusicMenuService.muted || MusicMenuService.volume <= 0 ? "󰝟" : "󰕾"
                            font.family: ThemeService.iconFont
                            font.pixelSize: 14
                            color: MusicMenuService.muted ? ThemeService.danger : ThemeService.foreground

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    MusicMenuService.toggleMute();
                                    root.focusSearch();
                                }
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 24

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: 7
                                radius: 0
                                color: ThemeService.surfaceBright

                                Rectangle {
                                    width: Math.max(0, Math.min(parent.width, parent.width * (MusicMenuService.muted ? 0 : MusicMenuService.volume)))
                                    height: parent.height
                                    radius: 0
                                    color: MusicMenuService.muted ? ThemeService.textDim : ThemeService.primary
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onPressed: event => {
                                    MusicMenuService.setVolume(event.x / width);
                                    root.focusSearch();
                                }
                                onPositionChanged: event => {
                                    if (pressed) MusicMenuService.setVolume(event.x / width);
                                }
                                onWheel: event => MusicMenuService.changeVolume(event.angleDelta.y > 0 ? 0.04 : -0.04)
                            }
                        }

                        Text {
                            Layout.preferredWidth: 28
                            horizontalAlignment: Text.AlignRight
                            text: MusicMenuService.muted ? "MUTE" : (root.volumePercent + "%")
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            color: ThemeService.foreground
                        }
                    }

                    // Flat sharp transport buttons
                    Row {
                        spacing: 0

                        Repeater {
                            model: [
                                { id: "prev", icon: "󰒮", primary: false, danger: false, w: 32 },
                                { id: "play", icon: (MusicMenuService.isPlaying || MusicMenuService.isBuffering) && !MusicMenuService.isPaused ? "󰏤" : "󰐊", primary: true, danger: false, w: 38 },
                                { id: "next", icon: "󰒭", primary: false, danger: false, w: 32 },
                                { id: "stop", icon: "󰓛", primary: false, danger: true, w: 32 }
                            ]

                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool enabledState: modelData.id === "stop"
                                    ? (MusicMenuService.currentTrack !== null)
                                    : (MusicMenuService.currentTrack !== null || root.displayedTracks.length > 0)

                                width: modelData.w
                                height: 34
                                radius: 0
                                color: !enabledState
                                    ? ThemeService.background
                                    : (modelData.primary
                                        ? (ctrlMouse.containsMouse ? ThemeService.secondary : ThemeService.primary)
                                        : (ctrlMouse.containsMouse ? ThemeService.surfaceBright : ThemeService.background))
                                border.width: 0

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.icon
                                    font.family: ThemeService.iconFont
                                    font.pixelSize: modelData.primary ? 16 : 13
                                    color: !parent.enabledState
                                        ? ThemeService.textDim
                                        : (modelData.primary
                                            ? ThemeService.background
                                            : (ctrlMouse.containsMouse && modelData.danger ? ThemeService.danger : ThemeService.textBright))
                                }

                                MouseArea {
                                    id: ctrlMouse
                                    anchors.fill: parent
                                    enabled: parent.enabledState
                                    hoverEnabled: true
                                    cursorShape: parent.enabledState ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: {
                                        if (modelData.id === "prev") MusicMenuService.playPrevious();
                                        else if (modelData.id === "play") MusicMenuService.togglePause();
                                        else if (modelData.id === "next") MusicMenuService.playNext();
                                        else if (modelData.id === "stop") MusicMenuService.stopPlayback();
                                        root.focusSearch();
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
