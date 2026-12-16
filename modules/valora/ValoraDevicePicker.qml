pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth

import qs.modules.valora.services

Item {
    id: root

    property string mode: ""
    property bool standalone: false
    property bool interactionActive: true
    property bool entriesExpanded: false
    property string selectedWifi: ""
    property string wifiPassword: ""
    property bool bluetoothScanStarted: false
    signal closeRequested()
    signal modeRequested(string mode)
    signal passwordRequested()
    signal revealRequested()
    readonly property real entriesTop: pickerContent.y + deviceList.y

    readonly property bool wifiMode: mode === "wifi"
    readonly property bool bluetoothMode: mode === "bluetooth"
    readonly property bool outputMode: mode === "output"
    readonly property bool inputMode: mode === "input"
    readonly property var visibleEntries: wifiMode
        ? ValoraNetwork.availableNetworks.slice(0, 6)
        : bluetoothMode
            ? ValoraBluetooth.devices.slice(0, 8)
            : outputMode
                ? ValoraAudio.outputDevices.slice(0, 6)
                : ValoraAudio.inputDevices.slice(0, 6)
    readonly property string title: wifiMode ? qsTr("Wi-Fi networks")
        : bluetoothMode ? qsTr("Bluetooth")
        : outputMode ? qsTr("Sound output")
        : qsTr("Microphone input")
    readonly property string subtitle: wifiMode
        ? (ValoraNetwork.wifiEnabled ? qsTr("Choose a network") : qsTr("Wi-Fi is turned off"))
        : bluetoothMode
            ? (ValoraBluetooth.available
                ? (ValoraBluetooth.blocked ? qsTr("Adapter blocked")
                    : ValoraBluetooth.enabled ? qsTr("Available device") : qsTr("Off"))
                : qsTr("No adapter"))
            : outputMode
                ? (ValoraAudio.sinkName || qsTr("Choose an output device"))
                : (ValoraAudio.sourceName || qsTr("Choose an input device"))
    readonly property string headerIcon: wifiMode ? ValoraNetwork.materialSymbol
        : bluetoothMode
            ? (ValoraBluetooth.connected ? "bluetooth_connected"
                : ValoraBluetooth.enabled ? "bluetooth" : "bluetooth_disabled")
            : outputMode ? (ValoraAudio.muted ? "volume_off" : "speaker")
            : (ValoraAudio.microphoneMuted ? "mic_off" : "mic")
    readonly property bool busy: wifiMode ? (ValoraNetwork.scanning || ValoraNetwork.connectingSsid.length > 0)
        : bluetoothMode ? ValoraBluetooth.discovering
        : ValoraAudio.devicesRefreshing
    readonly property bool statusError: wifiMode
        ? ValoraNetwork.lastActionError.length > 0
        : bluetoothMode ? ValoraBluetooth.lastError.length > 0 : false
    readonly property string statusMessage: statusError
        ? (wifiMode ? qsTr("Network action failed") : qsTr("Bluetooth action failed"))
        : busy
            ? wifiMode
                ? (ValoraNetwork.connectingSsid.length > 0 ? qsTr("Connecting…") : qsTr("Searching for networks…"))
                : bluetoothMode ? qsTr("Searching for devices…") : qsTr("Refreshing devices…")
            : wifiMode ? qsTr("No Wi-Fi networks found") : qsTr("No devices found")

    implicitHeight: mode.length > 0 ? pickerContent.implicitHeight + 26 : 0
    visible: mode.length > 0

    // Only the picker that started discovery may stop it. Deferred adapter
    // callbacks must recheck the current mode before starting a scan.
    function startBluetoothDiscovery(): void {
        if (root.mode !== "bluetooth" || !ValoraBluetooth.enabled || ValoraBluetooth.discovering)
            return
        if (!root.interactionActive)
            return

        root.bluetoothScanStarted = true
        ValoraBluetooth.startDiscovery()
    }

    function stopBluetoothDiscovery(): void {
        if (!root.bluetoothScanStarted)
            return

        root.bluetoothScanStarted = false
        ValoraBluetooth.stopDiscovery()
    }

    onInteractionActiveChanged: {
        if (!interactionActive)
            stopBluetoothDiscovery()
        else if (root.mode === "bluetooth")
            startBluetoothDiscovery()
    }

    onModeChanged: {
        root.entriesExpanded = false
        root.selectedWifi = ""
        root.wifiPassword = ""

        // The derived mode flags can still have their old values while
        // QML dispatches modeChanged. Route side effects using the new mode.
        const current = root.mode
        if (current !== "bluetooth")
            root.stopBluetoothDiscovery()

        if (!root.interactionActive)
            return

        if (current === "wifi") {
            ValoraNetwork.scanNetworks()
        } else if (current === "bluetooth") {
            root.startBluetoothDiscovery()
        } else if (current === "output" || current === "input") {
            ValoraAudio.refreshDevices(true)
        }
    }

    Component.onDestruction: root.stopBluetoothDiscovery()

    Connections {
        target: ValoraBluetooth

        function onEnabledChanged(): void {
            if (!ValoraBluetooth.enabled) {
                root.bluetoothScanStarted = false
                return
            }

            // Adapter transitions settle asynchronously. The deferred
            // callback rechecks both picker visibility and discovery ownership.
            if (root.bluetoothMode)
                Qt.callLater(() => root.startBluetoothDiscovery())
        }
    }

    function showEntries(): void {
        root.entriesExpanded = true
        root.revealRequested()
    }

    function setRadioPower(enable: bool): void {
        if (root.wifiMode) {
            ValoraNetwork.setWifiEnabled(enable)
        } else if (root.bluetoothMode) {
            if (!enable)
                root.stopBluetoothDiscovery()
            ValoraBluetooth.setEnabled(enable)
        }
    }

    function selectEntry(entry): void {
        if (root.wifiMode) {
            if (entry.active)
                return
            if (entry.secure && !entry.saved) {
                root.selectedWifi = String(entry.ssid ?? "")
                root.wifiPassword = ""
                passwordField.forceActiveFocus()
                root.passwordRequested()
                return
            }
            ValoraNetwork.connectNetwork(String(entry.ssid ?? ""), "")
            return
        }

        if (root.bluetoothMode) {
            ValoraBluetooth.toggleDevice(entry)
            return
        }

        if (root.outputMode)
            ValoraAudio.setDefaultSink(entry)
        else
            ValoraAudio.setDefaultSource(entry)
    }

    ValoraSurface {
        anchors.fill: parent
        surfaceRadius: root.standalone ? ValoraTheme.radiusHero : 14
        raised: false
        showSheen: false
        color: root.standalone ? "transparent" : ValoraTheme.surfaceDeep
        border.width: root.standalone ? 0 : 1
        border.color: ValoraTheme.borderStrong
        showInnerRim: !root.standalone
        clip: true

        Rectangle {
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                leftMargin: 14
                rightMargin: 14
            }
            visible: !root.standalone
            height: 2
            radius: 1
            color: ValoraTheme.accent
            opacity: 0.48
        }

        ColumnLayout {
            id: pickerContent
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                leftMargin: 13
                rightMargin: 13
                topMargin: 12
            }
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 9

                Rectangle {
                    Layout.preferredWidth: 3
                    Layout.preferredHeight: 32
                    radius: 2
                    color: ValoraTheme.accent
                }

                ValoraSurface {
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36
                    surfaceRadius: 11
                    raised: false
                    active: true
                    showSheen: false

                    ValoraIcon {
                        anchors.centerIn: parent
                        text: root.headerIcon
                        iconSize: 19
                        fill: 1
                        color: ValoraTheme.accent
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        Layout.fillWidth: true
                        text: root.title
                        color: ValoraTheme.text
                        font.pixelSize: root.standalone ? ValoraTheme.typeTitle : ValoraTheme.typeLabel
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.subtitle
                        color: ValoraTheme.textFaint
                        font.pixelSize: ValoraTheme.typeTiny
                        elide: Text.ElideRight
                    }
                }

                ValoraSwitch {
                    visible: !root.standalone && (root.wifiMode || root.bluetoothMode)
                    checked: root.wifiMode ? ValoraNetwork.wifiEnabled : ValoraBluetooth.enabled
                    enabled: root.wifiMode || ValoraBluetooth.available
                    onToggled: checked => root.setRadioPower(checked)
                }

                ValoraIconButton {
                    buttonSize: 30
                    iconSize: 14
                    icon: "refresh"
                    Accessible.role: Accessible.Button
                    Accessible.name: qsTr("Refresh")
                    Accessible.onPressAction: { if (enabled) clicked() }
                    transparentIdle: true
                    showSheen: false
                    hoverScale: 1
                    pressedScale: 1
                    enabled: root.wifiMode
                        ? ValoraNetwork.wifiEnabled && !root.busy
                        : root.bluetoothMode
                            ? ValoraBluetooth.available && ValoraBluetooth.enabled && !root.busy
                            : !root.busy
                    onClicked: {
                        if (root.standalone)
                            root.showEntries()
                        if (root.wifiMode) {
                            ValoraNetwork.scanNetworks()
                        } else if (root.bluetoothMode) {
                            root.startBluetoothDiscovery()
                        } else {
                            ValoraAudio.refreshDevices(true)
                        }
                    }

                    RotationAnimation on rotation {
                        running: root.busy && root.visible && ValoraMotion.panelMotionEnabled
                        loops: Animation.Infinite
                        from: 0
                        to: 360
                        duration: 900
                    }
                }

                ValoraIconButton {
                    buttonSize: 30
                    iconSize: 14
                    icon: "close"
                    transparentIdle: true
                    showSheen: false
                    hoverScale: 1
                    pressedScale: 1
                    onClicked: root.closeRequested()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: ValoraTheme.borderFaint
            }

            Loader {
                Layout.fillWidth: true
                active: root.wifiMode || root.bluetoothMode
                visible: active
                Layout.preferredHeight: active ? implicitHeight : 0
                sourceComponent: ValoraConnectionMap {
                    wifi: root.wifiMode
                    candidates: root.visibleEntries
                    scanning: root.wifiMode ? ValoraNetwork.scanning : ValoraBluetooth.discovering
                    onEntryRequested: entry => {
                        if (!root.interactionActive || !root.visibleEntries.includes(entry))
                            return
                        if (root.wifiMode && ValoraNetwork.connectingSsid.length > 0)
                            return
                        if (root.bluetoothMode && (entry.pairing || entry.state === BluetoothDeviceState.Connecting
                                || entry.state === BluetoothDeviceState.Disconnecting))
                            return
                        root.showEntries()
                        root.selectEntry(entry)
                    }
                    roomy: root.standalone
                    motionActive: root.interactionActive
                    showRadioPower: root.standalone
                    radioPowerOn: root.wifiMode ? ValoraNetwork.wifiEnabled : ValoraBluetooth.enabled
                    radioPowerAvailable: root.wifiMode ? !ValoraNetwork.wifiBusy
                        : ValoraBluetooth.available && !ValoraBluetooth.busy && !ValoraBluetooth.blocked
                    onPowerRequested: root.setRadioPower(!radioPowerOn)
                    onModeRequested: mode => root.modeRequested(mode)
                }
            }

            ValoraSurface {
                visible: root.outputMode || root.inputMode
                Layout.fillWidth: true
                Layout.preferredHeight: 52
                surfaceRadius: 11
                raised: false
                showSheen: false
                color: ValoraTheme.surfaceSubtle
                active: root.wifiMode ? ValoraNetwork.wifiConnected
                    : root.bluetoothMode ? ValoraBluetooth.connected
                    : root.outputMode ? ValoraAudio.ready
                    : ValoraAudio.microphoneReady

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 11
                    anchors.rightMargin: 11
                    spacing: 9

                    Rectangle {
                        width: 6
                        height: 6
                        radius: 3
                        color: parent.parent.active ? ValoraTheme.success : ValoraTheme.textFaint
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        Text {
                            Layout.fillWidth: true
                            text: root.wifiMode
                                ? (ValoraNetwork.networkName || qsTr("Not connected"))
                                : root.bluetoothMode
                                    ? (ValoraBluetooth.firstConnectedName || qsTr("No devices found"))
                                    : root.outputMode
                                        ? (ValoraAudio.sinkName || qsTr("No output device"))
                                        : (ValoraAudio.sourceName || qsTr("No input device"))
                            color: ValoraTheme.text
                            font.pixelSize: ValoraTheme.typeCaption
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.wifiMode
                                ? (ValoraNetwork.wifiConnected
                                    ? qsTr("Connected · %1% signal").arg(ValoraNetwork.networkStrength)
                                    : qsTr("Available networks nearby"))
                                : root.bluetoothMode
                                    ? (ValoraBluetooth.connected ? qsTr("Currently selected") : qsTr("Available device"))
                                    : root.outputMode
                                        ? qsTr("Default playback device")
                                        : qsTr("Default recording device")
                            color: ValoraTheme.textFaint
                            font.pixelSize: ValoraTheme.typeTiny
                            elide: Text.ElideRight
                        }
                    }

                    ValoraIcon {
                        text: "check_circle"
                        visible: parent.parent.active
                        iconSize: 15
                        fill: 1
                        color: ValoraTheme.success
                    }
                }
            }

            ActionButton {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 152
                visible: root.standalone
                icon: root.entriesExpanded ? "expand_less" : "expand_more"
                label: root.wifiMode ? qsTr("Wi-Fi networks") : qsTr("Devices")
                onTriggered: {
                    if (root.entriesExpanded) {
                        root.selectedWifi = ""
                        root.wifiPassword = ""
                        root.entriesExpanded = false
                    } else {
                        root.showEntries()
                    }
                }
            }

            ColumnLayout {
                id: deviceList
                Layout.fillWidth: true
                spacing: 5
                visible: (!root.standalone || root.entriesExpanded) && (root.wifiMode ? ValoraNetwork.wifiEnabled
                    : root.bluetoothMode ? ValoraBluetooth.enabled
                    : true)

                Repeater {
                    model: root.visibleEntries

                    DeviceRow {
                        required property var modelData
                        Layout.fillWidth: true
                        entry: modelData
                        onTriggered: root.selectEntry(entry)
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.busy || root.statusError || root.visibleEntries.length === 0
                    text: root.statusMessage
                    color: root.statusError ? ValoraTheme.critical : ValoraTheme.textFaint
                    font.pixelSize: ValoraTheme.typeCaption
                    horizontalAlignment: Text.AlignHCenter
                    Layout.topMargin: 9
                    Layout.bottomMargin: 9
                }
            }

            ValoraSurface {
                Layout.fillWidth: true
                Layout.preferredHeight: root.selectedWifi.length > 0 ? 96 : 0
                visible: root.wifiMode && root.selectedWifi.length > 0
                surfaceRadius: 11
                raised: false
                showSheen: false
                active: true
                color: ValoraTheme.surfaceSubtle
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 11
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 7
                        ValoraIcon { text: "lock"; iconSize: 14; color: ValoraTheme.accent }
                        Text {
                            Layout.fillWidth: true
                            text: qsTr("Password for %1").arg(root.selectedWifi)
                            color: ValoraTheme.text
                            font.pixelSize: ValoraTheme.typeMicro
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                        ValoraIconButton {
                            buttonSize: 26
                            iconSize: 12
                            icon: "close"
                            transparentIdle: true
                            showSheen: false
                            hoverScale: 1
                            pressedScale: 1
                            onClicked: {
                                root.selectedWifi = ""
                                root.wifiPassword = ""
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        ValoraSurface {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            surfaceRadius: 9
                            raised: false
                            showSheen: false
                            color: ValoraTheme.surfaceDeep
                            border.color: passwordField.activeFocus ? ValoraTheme.accentBorder : ValoraTheme.borderFaint

                            TextInput {
                                id: passwordField
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                verticalAlignment: TextInput.AlignVCenter
                                text: root.wifiPassword
                                echoMode: TextInput.Password
                                color: ValoraTheme.text
                                selectionColor: ValoraTheme.accentSoft
                                selectedTextColor: ValoraTheme.text
                                font.pixelSize: ValoraTheme.typeCaption
                                clip: true
                                onTextChanged: root.wifiPassword = text
                                Keys.onReturnPressed: connectButton.trigger()
                                Keys.onEnterPressed: connectButton.trigger()

                                Text {
                                    anchors.fill: parent
                                    verticalAlignment: Text.AlignVCenter
                                    visible: passwordField.text.length === 0 && !passwordField.activeFocus
                                    text: qsTr("Enter Wi-Fi password")
                                    color: ValoraTheme.textFaint
                                    font.pixelSize: ValoraTheme.typeTiny
                                }
                            }
                        }

                        ActionButton {
                            id: connectButton
                            icon: "arrow_forward"
                            label: qsTr("Connect")
                            enabled: root.wifiPassword.length > 0 && ValoraNetwork.connectingSsid.length === 0
                            onTriggered: {
                                ValoraNetwork.connectNetwork(root.selectedWifi, root.wifiPassword)
                                root.selectedWifi = ""
                                root.wifiPassword = ""
                            }
                        }
                    }
                }
            }

        }
    }

    component DeviceRow: ValoraSurface {
        id: row
        required property var entry
        signal triggered()

        Layout.preferredHeight: 46
        surfaceRadius: 10
        raised: false
        showSheen: false
        transparentIdle: !rowActive && !hovered
        active: rowActive
        hovered: rowMouse.containsMouse || activeFocus
        pressed: rowMouse.pressed
        interactive: true
        feedback: rowActive ? "tap" : "navigate"
        hoverScale: 1
        pressedScale: 1
        activeFocusOnTab: !row.waiting
        border.color: rowActive ? ValoraTheme.accentBorder
            : hovered ? ValoraTheme.borderStrong : ValoraTheme.borderFaint

        readonly property bool rowActive: root.wifiMode
            ? Boolean(entry.active)
            : root.bluetoothMode
                ? Boolean(entry.connected)
                : Boolean(entry.active)
        readonly property bool waiting: root.wifiMode
            ? ValoraNetwork.connectingSsid === String(entry.ssid ?? "")
            : root.bluetoothMode
                ? Boolean(entry.pairing)
                    || entry.state === BluetoothDeviceState.Connecting
                    || entry.state === BluetoothDeviceState.Disconnecting
                : false
        readonly property int bluetoothBattery: {
            if (!root.bluetoothMode || !Boolean(entry.batteryAvailable))
                return -1
            const raw = Number(entry.battery)
            if (!Number.isFinite(raw) || raw < 0)
                return -1
            return Math.round(raw <= 1 ? raw * 100 : raw)
        }

        Rectangle {
            anchors {
                left: parent.left
                top: parent.top
                bottom: parent.bottom
                leftMargin: 2
                topMargin: 8
                bottomMargin: 8
            }
            width: 3
            radius: 2
            color: ValoraTheme.accent
            opacity: row.rowActive ? 1 : row.hovered ? 0.46 : 0
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            ValoraIcon {
                text: root.wifiMode
                    ? ValoraNetwork.signalIcon(row.entry.strength)
                    : root.bluetoothMode
                        ? (row.entry.connected ? "bluetooth_connected" : "bluetooth")
                        : root.outputMode ? "speaker" : "mic"
                iconSize: 16
                fill: row.rowActive ? 1 : 0
                color: row.rowActive || row.hovered ? ValoraTheme.accent : ValoraTheme.textMuted
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: root.wifiMode
                        ? String(row.entry.ssid ?? "")
                        : root.bluetoothMode
                            ? ValoraBluetooth.deviceLabel(row.entry)
                            : String(row.entry.name ?? "")
                    color: ValoraTheme.text
                    font.pixelSize: ValoraTheme.typeCaption
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: root.wifiMode
                        ? (row.rowActive ? qsTr("Connected")
                            : row.entry.saved
                                ? (row.entry.secure ? qsTr("Saved · secured") : qsTr("Saved · open"))
                                : (row.entry.secure ? qsTr("Secured network") : qsTr("Open network")))
                        : root.bluetoothMode
                            ? (row.waiting
                                ? (row.entry.pairing ? qsTr("Pairing…")
                                    : row.entry.state === BluetoothDeviceState.Disconnecting
                                        ? qsTr("Disconnecting…") : qsTr("Connecting…"))
                                : row.rowActive ? qsTr("Connected")
                                    : (row.entry.paired || row.entry.bonded)
                                        ? qsTr("Paired · ready to connect")
                                        : qsTr("Not paired"))
                            : (row.rowActive ? qsTr("Currently selected") : qsTr("Available device"))
                    color: row.rowActive ? ValoraTheme.success : ValoraTheme.textFaint
                    font.pixelSize: ValoraTheme.typeTiny
                    elide: Text.ElideRight
                }
            }

            Text {
                visible: root.wifiMode
                text: String(Math.round(Number(row.entry.strength) || 0)) + "%"
                color: row.rowActive ? ValoraTheme.accent : ValoraTheme.textFaint
                font.pixelSize: ValoraTheme.typeTiny
                font.weight: Font.DemiBold
            }

            Text {
                visible: root.bluetoothMode && row.bluetoothBattery >= 0
                text: String(row.bluetoothBattery) + "%"
                color: row.rowActive ? ValoraTheme.accent : ValoraTheme.textFaint
                font.pixelSize: ValoraTheme.typeTiny
                font.weight: Font.DemiBold
            }

            ValoraIcon {
                text: row.waiting ? "sync"
                    : row.rowActive ? "check"
                    : (root.wifiMode && row.entry.secure ? "lock"
                        : root.bluetoothMode ? "link"
                        : "chevron_right")
                iconSize: 14
                fill: row.rowActive ? 1 : 0
                color: row.rowActive ? ValoraTheme.accent : ValoraTheme.textFaint

                RotationAnimation on rotation {
                    running: row.waiting && root.visible && ValoraMotion.panelMotionEnabled
                    loops: Animation.Infinite
                    from: 0
                    to: 360
                    duration: 850
                }
            }
        }

        MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: !row.waiting
            onPressed: row.forceActiveFocus()
            onClicked: row.triggered()
        }

        Keys.onPressed: event => {
            if (row.waiting)
                return
            if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                row.triggered()
                event.accepted = true
            }
        }
    }

    component ActionButton: FocusScope {
        id: action
        required property string icon
        required property string label
        signal triggered()

        Layout.preferredWidth: 96
        Layout.preferredHeight: 34
        activeFocusOnTab: true
        opacity: enabled ? 1 : 0.45

        ValoraSurface {
            anchors.fill: parent
            surfaceRadius: 9
            active: true
            showSheen: false
            hovered: actionMouse.containsMouse || action.activeFocus
            pressed: actionMouse.pressed
            interactive: true
            feedback: "confirm"
            hoverScale: 1
            pressedScale: 1

            RowLayout {
                anchors.centerIn: parent
                spacing: 6
                ValoraIcon { text: action.icon; iconSize: 13; color: ValoraTheme.accent }
                Text { text: action.label; color: ValoraTheme.text; font.pixelSize: ValoraTheme.typeMicro; font.weight: Font.DemiBold }
            }
        }

        function trigger(): void {
            if (action.enabled)
                action.triggered()
        }

        MouseArea {
            id: actionMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: action.enabled
            cursorShape: action.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onPressed: action.forceActiveFocus()
            onClicked: action.trigger()
        }

        Keys.onPressed: event => {
            if (!action.enabled)
                return
            if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                action.trigger()
                event.accepted = true
            }
        }
    }
}
