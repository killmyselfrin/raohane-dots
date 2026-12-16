pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls

import qs.modules.valora.config
import qs.modules.valora.services

ValoraSurface {
    id: root

    property bool iconOnly: false
    Controls.ToolTip.visible: root.iconOnly && root.hovered && root.visible
    Controls.ToolTip.delay: 300
    Controls.ToolTip.text: root.title + (root.subtitle ? " · " + root.subtitle : "")
    property string tileId: ""
    property string pickerMode: ""
    signal pickerRequested(string mode)

    readonly property var definition: ValoraQuickControlRegistry.definition(root.tileId)
    // A known tile remains visible even when its backing device/service is
    // absent, so the user can distinguish "unavailable" from "not configured".
    readonly property bool available: root.definition !== null
    readonly property bool serviceAvailable: root.tileId === "bluetooth" ? ValoraBluetooth.available
        : root.tileId === "easyEffects" ? ValoraEasyEffects.available
        : true
    readonly property string tileState: !root.serviceAvailable ? "unavailable"
        : root.tileBusy ? "busy"
        : root.tileError ? "error"
        : root.tileActive ? "active" : "inactive"
    readonly property bool tileActive: root.tileId === "network" ? ValoraNetwork.wifiEnabled
        : root.tileId === "bluetooth" ? ValoraBluetooth.enabled
        : root.tileId === "nightLight" ? ValoraDisplay.temperatureActive
        : root.tileId === "gameMode" ? ValoraPerformance.gameModeActive
        : root.tileId === "keepAwake" ? ValoraIdle.inhibit
        : root.tileId === "easyEffects" ? ValoraEasyEffects.active
        : false
    readonly property bool tileBusy: (root.tileId === "network" && ValoraNetwork.wifiBusy)
        || (root.tileId === "gameMode" && ValoraPerformance.busy)
        || (root.tileId === "bluetooth" && ValoraBluetooth.busy)
        || (root.tileId === "easyEffects" && ValoraEasyEffects.busy)
    readonly property bool tileError: (root.tileId === "network" && ValoraNetwork.wifiToggleError.length > 0)
        || (root.tileId === "gameMode" && ValoraPerformance.lastError.length > 0)
        || (root.tileId === "bluetooth" && ValoraBluetooth.lastError.length > 0)
        || (root.tileId === "easyEffects" && ValoraEasyEffects.lastError.length > 0)
    readonly property bool showMenu: root.tileId === "network" || root.tileId === "bluetooth"
    readonly property bool menuOpen: (root.tileId === "network" && root.pickerMode === "wifi")
        || (root.tileId === "bluetooth" && root.pickerMode === "bluetooth")
    readonly property string currentIcon: root.tileBusy ? "progress_activity"
        : root.tileId === "network" ? (!ValoraNetwork.wifiEnabled ? "signal_wifi_off" : ValoraNetwork.wifiConnected ? ValoraNetwork.signalIcon(ValoraNetwork.networkStrength) : "wifi_find")
        : root.tileId === "bluetooth" ? (ValoraBluetooth.connected ? "bluetooth_connected" : ValoraBluetooth.enabled ? "bluetooth" : "bluetooth_disabled")
        : root.tileId === "nightLight" ? (ValoraConfig.nightLightAutomatic ? "night_sight_auto" : "bedtime")
        : root.definition?.icon ?? "tune"
    readonly property string subtitle: root.tileId === "network" ? (root.tileBusy
            ? qsTr("Applying…")
            : root.tileError
                ? qsTr("Wi-Fi action failed")
                : !ValoraNetwork.wifiEnabled
                    ? qsTr("Wi-Fi off")
                    : ValoraNetwork.wifiConnected && ValoraNetwork.networkName.length > 0
                        ? ValoraNetwork.networkName
                        : ValoraNetwork.wifiStatus === "connecting"
                            ? qsTr("Connecting…")
                            : qsTr("Not connected"))
        : root.tileId === "bluetooth" ? (!ValoraBluetooth.available
            ? qsTr("No adapter")
            : root.tileBusy
                ? qsTr("Applying…")
                : root.tileError
                    ? qsTr("Bluetooth action failed")
                    : ValoraBluetooth.firstConnectedName.length > 0
                        ? ValoraBluetooth.firstConnectedName
                        : (ValoraBluetooth.enabled ? qsTr("On") : qsTr("Off")))
        : root.tileId === "nightLight" ? (ValoraConfig.nightLightAutomatic ? qsTr("Automatic") : qsTr("Manual"))
        : root.tileId === "gameMode" ? (root.tileBusy
            ? qsTr("Applying…")
            : root.tileError
                ? qsTr("Hyprland rejected the change")
                : ValoraPerformance.gameModeActive ? qsTr("Low latency") : qsTr("Desktop effects"))
        : root.tileId === "keepAwake" ? (ValoraIdle.inhibit ? qsTr("Sleep blocked") : qsTr("Normal idle"))
        : root.tileId === "easyEffects" ? (!root.serviceAvailable
            ? qsTr("Unavailable")
            : root.tileBusy
                ? qsTr("Applying…")
                : root.tileError
                    ? qsTr("EasyEffects action failed")
                    : ValoraEasyEffects.active ? qsTr("Processing") : qsTr("Bypassed"))
        : ""

    // Connectivity uses a solid Material pair. Utilities keep a quieter tint.
    readonly property bool filled: root.showMenu && root.serviceAvailable && root.tileActive && !root.tileError
    readonly property color radioColor: root.tileId === "network" ? ValoraTheme.accent : ValoraTheme.accentSecondary
    readonly property color radioInk: root.tileId === "network" ? ValoraTheme.onAccent : ValoraTheme.onAccentSecondary
    readonly property color ink: root.tileError ? ValoraTheme.critical : root.filled ? root.radioInk : ValoraTheme.text
    readonly property string title: root.tileId === "network" ? qsTr("Wi-Fi") : (root.definition?.label ?? root.tileId)

    Accessible.role: Accessible.CheckBox
    Accessible.name: root.title
    Accessible.description: root.subtitle
    Accessible.checked: root.tileActive
    Accessible.onPressAction: root.triggerPrimary()

    visible: root.available
    enabled: root.available && root.serviceAvailable && !root.tileBusy
    Layout.preferredHeight: visible ? (root.iconOnly ? 62 : root.showMenu ? 64 : 56) : 0
    surfaceRadius: root.iconOnly ? ValoraTheme.radiusSmall : root.showMenu ? Math.min(28, height / 2) : ValoraTheme.radiusLarge
    active: root.tileActive
    showSheen: false
    transparentIdle: false
    hovered: pointer.containsMouse || activeFocus
    pressed: pointer.pressed
    interactive: true
    hoverScale: 1
    pressedScale: 0.98
    activeFocusOnTab: visible && enabled
    feedback: "tap"
    idleColor: ValoraTheme.surfaceSubtle
    pressedColor: root.filled ? root.radioColor : ValoraTheme.surfacePressed
    idleBorderColor: root.tileError ? ValoraTheme.critical : "transparent"
    hoverBorderColor: root.tileError ? ValoraTheme.critical : activeFocus ? ValoraTheme.accent : ValoraTheme.borderStrong
    pressedBorderColor: root.tileError ? ValoraTheme.critical : "transparent"
    activeBorderColor: root.tileError ? ValoraTheme.critical : root.hovered ? root.ink : "transparent"
    activeColor: root.tileError
        ? Qt.rgba(ValoraTheme.critical.r, ValoraTheme.critical.g, ValoraTheme.critical.b, 0.10)
        : root.filled ? root.radioColor : ValoraTheme.accentSoft
    showStateRail: root.tileError
    stateRailColor: root.tileError ? ValoraTheme.critical : ValoraTheme.accent
    stateRailOpacity: root.tileError ? 0.92 : 0
    stateRailWidth: 3
    stateRailLength: 26
    opacity: root.serviceAvailable ? 1 : 0.62

    Behavior on opacity { enabled: root.transformMotionAllowed; NumberAnimation { duration: ValoraMotion.micro } }

    function triggerPrimary(): void {
        if (!root.enabled || root.tileBusy)
            return
        if (root.iconOnly && root.showMenu) {
            root.openPicker()
            return
        }
        root.toggleState()
    }

    function toggleState(): void {
        switch (root.tileId) {
        case "network":
            ValoraNetwork.toggleWifi()
            break
        case "bluetooth":
            ValoraBluetooth.toggle()
            break
        case "nightLight":
            ValoraDisplay.toggleTemperature()
            break
        case "gameMode":
            ValoraPerformance.toggleGameMode()
            break
        case "keepAwake":
            ValoraIdle.toggleInhibit()
            break
        case "easyEffects":
            ValoraEasyEffects.toggle()
            break
        }
    }

    function openPicker(): void {
        if (!root.enabled || !root.showMenu)
            return
        if (root.tileId === "network")
            root.pickerRequested("wifi")
        else if (root.tileId === "bluetooth")
            root.pickerRequested("bluetooth")
    }

    function triggerSecondary(): void {
        if (!root.enabled || root.tileBusy)
            return
        if (root.iconOnly && root.showMenu) {
            root.toggleState()
            return
        }
        switch (root.tileId) {
        case "network":
            root.openPicker()
            break
        case "bluetooth":
            ValoraBluetooth.openManager()
            break
        case "nightLight":
            ValoraConfig.nightLightAutomatic = !ValoraConfig.nightLightAutomatic
            break
        case "gameMode":
            ValoraPerformance.setGameMode(false)
            break
        case "easyEffects":
            ValoraEasyEffects.launchUi()
            break
        }
    }

    RowLayout {
        anchors.centerIn: parent
        width: root.iconOnly ? 32 : parent.width - ValoraTheme.spacing - (root.showMenu ? 48 : ValoraTheme.spacing)
        height: parent.height
        anchors.horizontalCenterOffset: root.showMenu && !root.iconOnly ? (ValoraTheme.spacing - 48) / 2 : 0
        spacing: ValoraTheme.spacingSmall

        ValoraSurface {
            Layout.preferredWidth: 32
            Layout.preferredHeight: 32
            Layout.alignment: Qt.AlignVCenter
            surfaceRadius: ValoraTheme.radiusLarge
            showSheen: false
            showInnerRim: false
            active: root.tileActive || root.menuOpen || root.tileError
            idleColor: root.hovered ? ValoraTheme.surfaceHover : ValoraTheme.surfaceSubtle
            activeColor: root.tileError
                ? Qt.rgba(ValoraTheme.critical.r, ValoraTheme.critical.g, ValoraTheme.critical.b, 0.10)
                : root.filled ? Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.10) : ValoraTheme.accentSoft
            idleBorderColor: "transparent"
            activeBorderColor: "transparent"

            ValoraIcon {
                id: busyIcon
                anchors.centerIn: parent
                text: root.currentIcon
                iconSize: root.iconOnly ? 21 : 16
                fill: root.tileActive || root.tileError ? 1 : root.hovered ? 0.4 : 0
                symbolWeight: root.tileActive || root.tileError ? 560 : root.hovered ? 500 : 430
                grade: root.tileActive ? 40 : 0
                color: root.tileError ? ValoraTheme.critical
                    : root.filled ? root.ink : root.tileActive || root.hovered || root.menuOpen ? ValoraTheme.accent : ValoraTheme.textMuted

                Behavior on color { enabled: root.transformMotionAllowed; ColorAnimation { duration: ValoraMotion.micro } }

                RotationAnimation on rotation {
                    // Busy feedback must respect reduced-motion, Gaming mode,
                    // and tiles that have been hidden by a surface transition.
                    running: root.tileBusy && ValoraMotion.panelMotionEnabled && root.visible
                    loops: Animation.Infinite
                    from: 0
                    to: 360
                    duration: 850
                    // A stopped spinner must not leave the next icon rotated.
                    onStopped: busyIcon.rotation = 0
                }
            }
        }

        ColumnLayout {
            visible: !root.iconOnly
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
            spacing: Math.max(1, ValoraTheme.spacingTiny - 2)

            Text {
                Layout.fillWidth: true
                text: root.title
                color: root.ink
                font.pixelSize: ValoraTheme.typeBody
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: root.subtitle
                color: root.tileError || root.filled ? root.ink
                    : root.tileActive ? ValoraTheme.textMuted : ValoraTheme.textFaint
                font.pixelSize: ValoraTheme.typeLabel
                elide: Text.ElideRight
            }
        }

        Rectangle {
            visible: !root.showMenu && !root.iconOnly
            Layout.preferredWidth: 7
            Layout.preferredHeight: 7
            Layout.alignment: Qt.AlignVCenter
            radius: 4
            color: root.tileError ? ValoraTheme.critical
                : root.tileActive ? ValoraTheme.accent : ValoraTheme.borderStrong
            opacity: root.tileActive || root.tileError ? 1 : 0.55

            Behavior on color { enabled: root.transformMotionAllowed; ColorAnimation { duration: ValoraMotion.micro } }
        }
    }

    ValoraIconButton {
        id: details
        visible: root.showMenu && !root.iconOnly
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        buttonSize: 38
        surfaceRadius: 19
        icon: "chevron_right"
        iconSize: 19
        feedback: "navigate"
        showSheen: false
        showInnerRim: false
        idleColor: root.filled ? ValoraTheme.surfaceRaised : ValoraTheme.surfaceContainerHigh
        idleBorderColor: "transparent"
        hoverBorderColor: ValoraTheme.accent
        Accessible.role: Accessible.Button
        Accessible.name: root.tileId === "network" ? qsTr("Wi-Fi networks") : qsTr("Bluetooth devices")
        Accessible.onPressAction: root.openPicker()
        onClicked: root.openPicker()
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        anchors.rightMargin: details.visible ? details.width + details.anchors.rightMargin : 0
        enabled: root.enabled
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPressed: root.forceActiveFocus()
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                root.triggerSecondary()
            else
                root.triggerPrimary()
        }
    }

    Keys.onPressed: event => {
        if (!root.enabled)
            return
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.triggerPrimary()
            event.accepted = true
        }
    }
}
