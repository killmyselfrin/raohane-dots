pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth

import qs.modules.raohane.services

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
        ? RaohaneNetwork.availableNetworks.slice(0, 6)
        : bluetoothMode
            ? RaohaneBluetooth.devices.slice(0, 8)
            : outputMode
                ? RaohaneAudio.outputDevices.slice(0, 6)
                : RaohaneAudio.inputDevices.slice(0, 6)
    readonly property string title: wifiMode ? qsTr("Wi-Fi networks")
        : bluetoothMode ? qsTr("Bluetooth")
        : outputMode ? qsTr("Sound output")
        : qsTr("Microphone input")
    readonly property string subtitle: wifiMode
        ? (RaohaneNetwork.wifiEnabled ? qsTr("Choose a network") : qsTr("Wi-Fi is turned off"))
        : bluetoothMode
            ? (RaohaneBluetooth.available
                ? (RaohaneBluetooth.blocked ? qsTr("Adapter blocked")
                    : RaohaneBluetooth.enabled ? qsTr("Available device") : qsTr("Off"))
                : qsTr("No adapter"))
            : outputMode
                ? (RaohaneAudio.sinkName || qsTr("Choose an output device"))
                : (RaohaneAudio.sourceName || qsTr("Choose an input device"))
    readonly property string headerIcon: wifiMode ? RaohaneNetwork.materialSymbol
        : bluetoothMode
            ? (RaohaneBluetooth.connected ? "bluetooth_connected"
                : RaohaneBluetooth.enabled ? "bluetooth" : "bluetooth_disabled")
            : outputMode ? (RaohaneAudio.muted ? "volume_off" : "speaker")
            : (RaohaneAudio.microphoneMuted ? "mic_off" : "mic")
    readonly property bool busy: wifiMode ? (RaohaneNetwork.scanning || RaohaneNetwork.connectingSsid.length > 0)
        : bluetoothMode ? RaohaneBluetooth.discovering
        : RaohaneAudio.devicesRefreshing
    readonly property bool statusError: wifiMode
        ? RaohaneNetwork.lastActionError.length > 0
        : bluetoothMode ? RaohaneBluetooth.lastError.length > 0 : false
    readonly property string statusMessage: statusError
        ? (wifiMode ? qsTr("Network action failed") : qsTr("Bluetooth action failed"))
        : busy
            ? wifiMode
                ? (RaohaneNetwork.connectingSsid.length > 0 ? qsTr("Connecting…") : qsTr("Searching for networks…"))
                : bluetoothMode ? qsTr("Searching for devices…") : qsTr("Refreshing devices…")
            : wifiMode ? qsTr("No Wi-Fi networks found") : qsTr("No devices found")

    implicitHeight: mode.length > 0 ? pickerContent.implicitHeight + 26 : 0
    visible: mode.length > 0

    // Only the picker that started discovery may stop it. Deferred adapter
    // callbacks must recheck the current mode before starting a scan.
    function startBluetoothDiscovery(): void {
        if (root.mode !== "bluetooth" || !RaohaneBluetooth.enabled || RaohaneBluetooth.discovering)
            return
        if (!root.interactionActive)
            return

        root.bluetoothScanStarted = true
        RaohaneBluetooth.startDiscovery()
    }

    function stopBluetoothDiscovery(): void {
        if (!root.bluetoothScanStarted)
            return

        root.bluetoothScanStarted = false
        RaohaneBluetooth.stopDiscovery()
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
            RaohaneNetwork.scanNetworks()
        } else if (current === "bluetooth") {
            root.startBluetoothDiscovery()
        } else if (current === "output" || current === "input") {
            RaohaneAudio.refreshDevices(true)
        }
    }

    Component.onDestruction: root.stopBluetoothDiscovery()

    Connections {
        target: RaohaneBluetooth

        function onEnabledChanged(): void {
            if (!RaohaneBluetooth.enabled) {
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
            RaohaneNetwork.setWifiEnabled(enable)
        } else if (root.bluetoothMode) {
            if (!enable)
                root.stopBluetoothDiscovery()
            RaohaneBluetooth.setEnabled(enable)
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
            RaohaneNetwork.connectNetwork(String(entry.ssid ?? ""), "")
            return
        }

        if (root.bluetoothMode) {
            RaohaneBluetooth.toggleDevice(entry)
            return
        }

        if (root.outputMode)
            RaohaneAudio.setDefaultSink(entry)
        else
            RaohaneAudio.setDefaultSource(entry)
    }

    RaohaneSurface {
        anchors.fill: parent
        surfaceRadius: root.standalone ? RaohaneTheme.radiusHero : 14
        raised: false
        showSheen: false
        color: root.standalone ? "transparent" : RaohaneTheme.surfaceDeep
        border.width: root.standalone ? 0 : 1
        border.color: RaohaneTheme.borderStrong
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
            color: RaohaneTheme.accent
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
                    color: RaohaneTheme.accent
                }

                RaohaneSurface {
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36
                    surfaceRadius: 11
                    raised: false
                    active: true
                    showSheen: false

                    RaohaneIcon {
                        anchors.centerIn: parent
                        text: root.headerIcon
                        iconSize: 19
                        fill: 1
                        color: RaohaneTheme.accent
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        Layout.fillWidth: true
                        text: root.title
                        color: RaohaneTheme.text
                        font.pixelSize: root.standalone ? RaohaneTheme.typeTitle : RaohaneTheme.typeLabel
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.subtitle
                        color: RaohaneTheme.textFaint
                        font.pixelSize: RaohaneTheme.typeTiny
                        elide: Text.ElideRight
                    }
                }

                RaohaneSwitch {
                    visible: !root.standalone && (root.wifiMode || root.bluetoothMode)
                    checked: root.wifiMode ? RaohaneNetwork.wifiEnabled : RaohaneBluetooth.enabled
                    enabled: root.wifiMode || RaohaneBluetooth.available
                    onToggled: checked => root.setRadioPower(checked)
                }

                RaohaneIconButton {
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
                        ? RaohaneNetwork.wifiEnabled && !root.busy
                        : root.bluetoothMode
                            ? RaohaneBluetooth.available && RaohaneBluetooth.enabled && !root.busy
                            : !root.busy
                    onClicked: {
                        if (root.standalone)
                            root.showEntries()
                        if (root.wifiMode) {
                            RaohaneNetwork.scanNetworks()
                        } else if (root.bluetoothMode) {
                            root.startBluetoothDiscovery()
                        } else {
                            RaohaneAudio.refreshDevices(true)
                        }
                    }

                    RotationAnimation on rotation {
                        running: root.busy && root.visible && RaohaneMotion.panelMotionEnabled
                        loops: Animation.Infinite
                        from: 0
                        to: 360
                        duration: 900
                    }
                }

                RaohaneIconButton {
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
                color: RaohaneTheme.borderFaint
            }

            Loader {
                Layout.fillWidth: true
                active: root.wifiMode || root.bluetoothMode
                visible: active
                Layout.preferredHeight: active ? implicitHeight : 0
                sourceComponent: RaohaneConnectionMap {
                    wifi: root.wifiMode
                    candidates: root.visibleEntries
                    scanning: root.wifiMode ? RaohaneNetwork.scanning : RaohaneBluetooth.discovering
                    onEntryRequested: entry => {
                        if (!root.interactionActive || !root.visibleEntries.includes(entry))
                            return
                        if (root.wifiMode && RaohaneNetwork.connectingSsid.length > 0)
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
                    radioPowerOn: root.wifiMode ? RaohaneNetwork.wifiEnabled : RaohaneBluetooth.enabled
                    radioPowerAvailable: root.wifiMode ? !RaohaneNetwork.wifiBusy
                        : RaohaneBluetooth.available && !RaohaneBluetooth.busy && !RaohaneBluetooth.blocked
                    onPowerRequested: root.setRadioPower(!radioPowerOn)
                    onModeRequested: mode => root.modeRequested(mode)
                }
            }

            RaohaneSurface {
                visible: root.outputMode || root.inputMode
                Layout.fillWidth: true
                Layout.preferredHeight: 52
                surfaceRadius: 11
                raised: false
                showSheen: false
                color: RaohaneTheme.surfaceSubtle
                active: root.wifiMode ? RaohaneNetwork.wifiConnected
                    : root.bluetoothMode ? RaohaneBluetooth.connected
                    : root.outputMode ? RaohaneAudio.ready
                    : RaohaneAudio.microphoneReady

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 11
                    anchors.rightMargin: 11
                    spacing: 9

                    Rectangle {
                        width: 6
                        height: 6
                        radius: 3
                        color: parent.parent.active ? RaohaneTheme.success : RaohaneTheme.textFaint
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        Text {
                            Layout.fillWidth: true
                            text: root.wifiMode
                                ? (RaohaneNetwork.networkName || qsTr("Not connected"))
                                : root.bluetoothMode
                                    ? (RaohaneBluetooth.firstConnectedName || qsTr("No devices found"))
                                    : root.outputMode
                                        ? (RaohaneAudio.sinkName || qsTr("No output device"))
                                        : (RaohaneAudio.sourceName || qsTr("No input device"))
                            color: RaohaneTheme.text
                            font.pixelSize: RaohaneTheme.typeCaption
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.wifiMode
                                ? (RaohaneNetwork.wifiConnected
                                    ? qsTr("Connected · %1% signal").arg(RaohaneNetwork.networkStrength)
                                    : qsTr("Available networks nearby"))
                                : root.bluetoothMode
                                    ? (RaohaneBluetooth.connected ? qsTr("Currently selected") : qsTr("Available device"))
                                    : root.outputMode
                                        ? qsTr("Default playback device")
                                        : qsTr("Default recording device")
                            color: RaohaneTheme.textFaint
                            font.pixelSize: RaohaneTheme.typeTiny
                            elide: Text.ElideRight
                        }
                    }

                    RaohaneIcon {
                        text: "check_circle"
                        visible: parent.parent.active
                        iconSize: 15
                        fill: 1
                        color: RaohaneTheme.success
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
                visible: (!root.standalone || root.entriesExpanded) && (root.wifiMode ? RaohaneNetwork.wifiEnabled
                    : root.bluetoothMode ? RaohaneBluetooth.enabled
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
                    color: root.statusError ? RaohaneTheme.critical : RaohaneTheme.textFaint
                    font.pixelSize: RaohaneTheme.typeCaption
                    horizontalAlignment: Text.AlignHCenter
                    Layout.topMargin: 9
                    Layout.bottomMargin: 9
                }
            }

            RaohaneSurface {
                Layout.fillWidth: true
                Layout.preferredHeight: root.selectedWifi.length > 0 ? 96 : 0
                visible: root.wifiMode && root.selectedWifi.length > 0
                surfaceRadius: 11
                raised: false
                showSheen: false
                active: true
                color: RaohaneTheme.surfaceSubtle
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 11
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 7
                        RaohaneIcon { text: "lock"; iconSize: 14; color: RaohaneTheme.accent }
                        Text {
                            Layout.fillWidth: true
                            text: qsTr("Password for %1").arg(root.selectedWifi)
                            color: RaohaneTheme.text
                            font.pixelSize: RaohaneTheme.typeMicro
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                        RaohaneIconButton {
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

                        RaohaneSurface {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            surfaceRadius: 9
                            raised: false
                            showSheen: false
                            color: RaohaneTheme.surfaceDeep
                            border.color: passwordField.activeFocus ? RaohaneTheme.accentBorder : RaohaneTheme.borderFaint

                            TextInput {
                                id: passwordField
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                verticalAlignment: TextInput.AlignVCenter
                                text: root.wifiPassword
                                echoMode: TextInput.Password
                                color: RaohaneTheme.text
                                selectionColor: RaohaneTheme.accentSoft
                                selectedTextColor: RaohaneTheme.text
                                font.pixelSize: RaohaneTheme.typeCaption
                                clip: true
                                onTextChanged: root.wifiPassword = text
                                Keys.onReturnPressed: connectButton.trigger()
                                Keys.onEnterPressed: connectButton.trigger()

                                Text {
                                    anchors.fill: parent
                                    verticalAlignment: Text.AlignVCenter
                                    visible: passwordField.text.length === 0 && !passwordField.activeFocus
                                    text: qsTr("Enter Wi-Fi password")
                                    color: RaohaneTheme.textFaint
                                    font.pixelSize: RaohaneTheme.typeTiny
                                }
                            }
                        }

                        ActionButton {
                            id: connectButton
                            icon: "arrow_forward"
                            label: qsTr("Connect")
                            enabled: root.wifiPassword.length > 0 && RaohaneNetwork.connectingSsid.length === 0
                            onTriggered: {
                                RaohaneNetwork.connectNetwork(root.selectedWifi, root.wifiPassword)
                                root.selectedWifi = ""
                                root.wifiPassword = ""
                            }
                        }
                    }
                }
            }

        }
    }

    component DeviceRow: RaohaneSurface {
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
        border.color: rowActive ? RaohaneTheme.accentBorder
            : hovered ? RaohaneTheme.borderStrong : RaohaneTheme.borderFaint

        readonly property bool rowActive: root.wifiMode
            ? Boolean(entry.active)
            : root.bluetoothMode
                ? Boolean(entry.connected)
                : Boolean(entry.active)
        readonly property bool waiting: root.wifiMode
            ? RaohaneNetwork.connectingSsid === String(entry.ssid ?? "")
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
            color: RaohaneTheme.accent
            opacity: row.rowActive ? 1 : row.hovered ? 0.46 : 0
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            RaohaneIcon {
                text: root.wifiMode
                    ? RaohaneNetwork.signalIcon(row.entry.strength)
                    : root.bluetoothMode
                        ? (row.entry.connected ? "bluetooth_connected" : "bluetooth")
                        : root.outputMode ? "speaker" : "mic"
                iconSize: 16
                fill: row.rowActive ? 1 : 0
                color: row.rowActive || row.hovered ? RaohaneTheme.accent : RaohaneTheme.textMuted
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: root.wifiMode
                        ? String(row.entry.ssid ?? "")
                        : root.bluetoothMode
                            ? RaohaneBluetooth.deviceLabel(row.entry)
                            : String(row.entry.name ?? "")
                    color: RaohaneTheme.text
                    font.pixelSize: RaohaneTheme.typeCaption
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
                    color: row.rowActive ? RaohaneTheme.success : RaohaneTheme.textFaint
                    font.pixelSize: RaohaneTheme.typeTiny
                    elide: Text.ElideRight
                }
            }

            Text {
                visible: root.wifiMode
                text: String(Math.round(Number(row.entry.strength) || 0)) + "%"
                color: row.rowActive ? RaohaneTheme.accent : RaohaneTheme.textFaint
                font.pixelSize: RaohaneTheme.typeTiny
                font.weight: Font.DemiBold
            }

            Text {
                visible: root.bluetoothMode && row.bluetoothBattery >= 0
                text: String(row.bluetoothBattery) + "%"
                color: row.rowActive ? RaohaneTheme.accent : RaohaneTheme.textFaint
                font.pixelSize: RaohaneTheme.typeTiny
                font.weight: Font.DemiBold
            }

            RaohaneIcon {
                text: row.waiting ? "sync"
                    : row.rowActive ? "check"
                    : (root.wifiMode && row.entry.secure ? "lock"
                        : root.bluetoothMode ? "link"
                        : "chevron_right")
                iconSize: 14
                fill: row.rowActive ? 1 : 0
                color: row.rowActive ? RaohaneTheme.accent : RaohaneTheme.textFaint

                RotationAnimation on rotation {
                    running: row.waiting && root.visible && RaohaneMotion.panelMotionEnabled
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

        RaohaneSurface {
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
                RaohaneIcon { text: action.icon; iconSize: 13; color: RaohaneTheme.accent }
                Text { text: action.label; color: RaohaneTheme.text; font.pixelSize: RaohaneTheme.typeMicro; font.weight: Font.DemiBold }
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
