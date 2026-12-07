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

    signal popupOpened()

    height: pillHeight
    width: wifiRow.implicitWidth + ThemeService.radiusLarge
    onClicked: wifiPopup.toggle()

    Row {
        id: wifiRow
        anchors.centerIn: parent
        spacing: ThemeService.spacingSmall

        Text {
            text: NetworkService.wifiIcon
            font.family: ThemeService.iconFont
            font.pixelSize: 13
            color: NetworkService.wifiConnected ? ThemeService.secondary : ThemeService.textDim
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            text: NetworkService.wifiConnected ? NetworkService.wifiSignal + "%" : "Off"
            font.family: ThemeService.fontName
            font.pixelSize: 11
            font.weight: Font.DemiBold
            color: NetworkService.wifiConnected ? ThemeService.foreground : ThemeService.textDim
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    PopupSurface {
        id: wifiPopup

        property int popupWidth: 278
        property int popupMaxHeight: 360
        property bool passwordMode: false
        property var passwordNetwork: null
        property string passwordText: ""
        property string passwordError: ""

        anchor.item: root
        anchor.rect.x: root.width - implicitWidth
        anchor.rect.y: root.height + ThemeService.spacingMedium
        anchor.rect.width: 0
        anchor.rect.height: 0

        popupPadding: 0
        implicitWidth: popupWidth
        implicitHeight: Math.min(Math.max(90, wifiColumn.implicitHeight), popupMaxHeight)

        onOpening: {
            OverlayService.closeIsland(false);
            root.popupOpened();
            clearPasswordState();
            NetworkService.refresh();
            if (NetworkService.wifiEnabled) NetworkService.rescan();
        }

        onClosing: clearPasswordState()

        Flickable {
            anchors.fill: parent
            contentWidth: width
            contentHeight: wifiColumn.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: wifiColumn
                width: parent.width
                spacing: 0

                // Header Row
                Item {
                    width: parent.width
                    height: 44

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 18
                        anchors.rightMargin: 18
                        spacing: 10

                        Text {
                            text: "Wi-Fi"
                            color: "#EAEAEA"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }

                        Text {
                            visible: NetworkService.wifiConnected
                            Layout.fillWidth: true
                            text: NetworkService.wifiName
                            color: "#787880"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }

                        Item {
                            visible: !NetworkService.wifiConnected
                            Layout.fillWidth: true
                        }

                        // Minimal Square Mechanical Switch (No pill bubble)
                        Rectangle {
                            id: wifiToggle
                            width: 32
                            height: 16
                            radius: 2
                            color: "#111114"
                            border.width: 1
                            border.color: toggleMouse.containsMouse ? ThemeService.primary : Qt.rgba(1, 1, 1, 0.14)

                            Rectangle {
                                width: 10
                                height: 10
                                radius: 1
                                x: NetworkService.wifiEnabled ? parent.width - width - 3 : 3
                                anchors.verticalCenter: parent.verticalCenter
                                color: NetworkService.wifiEnabled ? ThemeService.primary : "#787880"
                                Behavior on x { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
                                Behavior on color { ColorAnimation { duration: 115; easing.type: Easing.OutCubic } }
                            }

                            MouseArea {
                                id: toggleMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: NetworkService.setWifiEnabled(!NetworkService.wifiEnabled)
                            }
                        }
                    }
                }

                // Connecting / Error Status Banner
                Item {
                    visible: NetworkService.connecting || (NetworkService.connectionError.length > 0 && !wifiPopup.passwordMode)
                    width: parent.width
                    height: 32

                    Hairline {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                    }

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 18
                        anchors.rightMargin: 18
                        verticalAlignment: Text.AlignVCenter
                        text: NetworkService.connecting
                            ? ("Connecting to " + NetworkService.connectingSsid + "...")
                            : NetworkService.connectionError
                        color: NetworkService.connecting ? "#787880" : ThemeService.danger
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }
                }

                // Password Entry Block (Solid Matte Single-Edge Style)
                Column {
                    visible: wifiPopup.passwordMode
                    width: parent.width
                    spacing: 0

                    Hairline { width: parent.width }

                    Item {
                        width: parent.width
                        height: 38

                        Text {
                            anchors.fill: parent
                            anchors.leftMargin: 18
                            anchors.rightMargin: 18
                            verticalAlignment: Text.AlignVCenter
                            text: "Password: " + (wifiPopup.passwordNetwork ? wifiPopup.passwordNetwork.ssid : "")
                            color: "#EAEAEA"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }
                    }

                    Hairline { width: parent.width }

                    Rectangle {
                        width: parent.width
                        height: 40
                        color: "#0C0C0E"

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: 2
                            color: ThemeService.primary
                            opacity: passwordInput.activeFocus ? 1.0 : 0.0
                        }

                        TextInput {
                            id: passwordInput
                            anchors.fill: parent
                            anchors.leftMargin: 18
                            anchors.rightMargin: 18
                            verticalAlignment: TextInput.AlignVCenter
                            color: "#EAEAEA"
                            selectionColor: Qt.rgba(ThemeService.primary.r, ThemeService.primary.g, ThemeService.primary.b, 0.35)
                            selectedTextColor: "#FFFFFF"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                            echoMode: TextInput.Password
                            clip: true
                            text: wifiPopup.passwordText
                            onTextChanged: {
                                wifiPopup.passwordText = text;
                                if (text.length > 0) wifiPopup.passwordError = "";
                            }
                            Keys.onPressed: event => {
                                if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
                                    wifiPopup.submitPassword();
                                    event.accepted = true;
                                } else if (event.key === Qt.Key_Escape) {
                                    wifiPopup.cancelPassword();
                                    event.accepted = true;
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Enter password..."
                                color: "#787880"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 12
                                visible: parent.text.length === 0
                            }
                        }
                    }

                    Item {
                        visible: wifiPopup.passwordError.length > 0
                        width: parent.width
                        height: 30

                        Hairline { width: parent.width }

                        Text {
                            anchors.fill: parent
                            anchors.leftMargin: 18
                            anchors.rightMargin: 18
                            verticalAlignment: Text.AlignVCenter
                            text: wifiPopup.passwordError
                            color: ThemeService.danger
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }
                    }

                    Hairline { width: parent.width }

                    Row {
                        width: parent.width
                        height: 40

                        MinimalMenuItem {
                            width: (parent.width - 1) / 2
                            height: parent.height
                            text: "Cancel"
                            muted: true
                            fontPixelSize: 12
                            horizontalPadding: 18
                            verticalPadding: 10
                            accentColor: "#787880"
                            onClicked: wifiPopup.cancelPassword()
                        }

                        Hairline {
                            vertical: true
                            height: parent.height
                        }

                        MinimalMenuItem {
                            width: (parent.width - 1) / 2
                            height: parent.height
                            text: NetworkService.connecting ? "Connecting" : "Connect"
                            interactive: !NetworkService.connecting
                            active: true
                            fontPixelSize: 12
                            horizontalPadding: 18
                            verticalPadding: 10
                            accentColor: ThemeService.primary
                            onClicked: wifiPopup.submitPassword()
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

                // Networks List (Seamless Solid Matte Menu Items)
                Repeater {
                    model: NetworkService.wifiEnabled && !wifiPopup.passwordMode ? NetworkService.wifiNetworks : []

                    MinimalMenuItem {
                        required property int index
                        required property var modelData

                        width: wifiColumn.width
                        text: modelData.ssid
                        icon: modelData.signal >= 75 ? "󰤨" : (modelData.signal >= 50 ? "󰤥" : (modelData.signal >= 25 ? "󰤢" : "󰤟"))
                        iconPixelSize: 12
                        trailingText: modelData.active
                            ? "●"
                            : (modelData.signal + "%" + (modelData.secured ? " *" : ""))
                        active: modelData.active
                        showTopDivider: false
                        accentColor: ThemeService.primary
                        fontPixelSize: 12
                        horizontalPadding: 20
                        verticalPadding: 10

                        onClicked: {
                            NetworkService.connectToNetwork(modelData);
                            if (!modelData.secured) wifiPopup.close();
                        }
                    }
                }

                Item {
                    width: parent.width
                    height: 4
                }

                // Empty State
                Item {
                    visible: !wifiPopup.passwordMode && (!NetworkService.wifiEnabled || NetworkService.wifiNetworks.length === 0)
                    width: parent.width
                    height: 52

                    Hairline {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                    }

                    Text {
                        anchors.centerIn: parent
                        text: !NetworkService.wifiEnabled
                            ? "Wi-Fi disabled"
                            : (NetworkService.scanning ? "Scanning..." : "No networks found")
                        color: "#787880"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                    }
                }
            }
        }

        function clearPasswordState() {
            passwordMode = false;
            passwordNetwork = null;
            passwordText = "";
            passwordError = "";
        }

        function requestPassword(network) {
            if (!visible) open();
            passwordNetwork = network;
            passwordText = "";
            passwordError = "";
            passwordMode = true;
            Qt.callLater(() => passwordInput.forceActiveFocus());
        }

        function cancelPassword() {
            clearPasswordState();
        }

        function submitPassword() {
            if (!passwordNetwork || passwordText.length === 0 || NetworkService.connecting) {
                passwordError = "Password is required";
                return;
            }
            NetworkService.connectToNetworkWithPassword(passwordNetwork, passwordText);
        }

        function closePasswordIfConnected(ssid) {
            if (passwordMode && passwordNetwork && ssid === passwordNetwork.ssid) {
                close();
            }
        }
    }

    Connections {
        target: NetworkService

        function onPasswordRequired(network) {
            wifiPopup.requestPassword(network);
        }

        function onWifiConnectedChanged() {
            if (NetworkService.wifiConnected) wifiPopup.closePasswordIfConnected(NetworkService.wifiName);
        }

        function onWifiNameChanged() {
            wifiPopup.closePasswordIfConnected(NetworkService.wifiName);
        }

        function onConnectionSucceeded(ssid) {
            wifiPopup.closePasswordIfConnected(ssid);
        }

        function onConnectionErrorChanged() {
            if (wifiPopup.passwordMode && NetworkService.connectionError.length > 0) {
                wifiPopup.passwordError = NetworkService.connectionError;
                wifiPopup.passwordText = "";
                Qt.callLater(() => passwordInput.forceActiveFocus());
            }
        }
    }

    onClosePopupsTokenChanged: wifiPopup.close()
}
