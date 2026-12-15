pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls

import qs.modules.raohane.config
import qs.modules.raohane.services

RaohaneSurface {
    id: root

    property bool iconOnly: false
    Controls.ToolTip.visible: root.iconOnly && root.hovered && root.visible
    Controls.ToolTip.delay: 300
    Controls.ToolTip.text: root.title + (root.subtitle ? " · " + root.subtitle : "")
    property string tileId: ""
    property string pickerMode: ""
    signal pickerRequested(string mode)

    readonly property var definition: RaohaneQuickControlRegistry.definition(root.tileId)
    // A known tile remains visible even when its backing device/service is
    // absent, so the user can distinguish "unavailable" from "not configured".
    readonly property bool available: root.definition !== null
    readonly property bool serviceAvailable: root.tileId === "bluetooth" ? RaohaneBluetooth.available
        : root.tileId === "easyEffects" ? RaohaneEasyEffects.available
        : true
    readonly property string tileState: !root.serviceAvailable ? "unavailable"
        : root.tileBusy ? "busy"
        : root.tileError ? "error"
        : root.tileActive ? "active" : "inactive"
    readonly property bool tileActive: root.tileId === "network" ? RaohaneNetwork.wifiEnabled
        : root.tileId === "bluetooth" ? RaohaneBluetooth.enabled
        : root.tileId === "nightLight" ? RaohaneDisplay.temperatureActive
        : root.tileId === "gameMode" ? RaohanePerformance.gameModeActive
        : root.tileId === "keepAwake" ? RaohaneIdle.inhibit
        : root.tileId === "easyEffects" ? RaohaneEasyEffects.active
        : false
    readonly property bool tileBusy: (root.tileId === "network" && RaohaneNetwork.wifiBusy)
        || (root.tileId === "gameMode" && RaohanePerformance.busy)
        || (root.tileId === "bluetooth" && RaohaneBluetooth.busy)
        || (root.tileId === "easyEffects" && RaohaneEasyEffects.busy)
    readonly property bool tileError: (root.tileId === "network" && RaohaneNetwork.wifiToggleError.length > 0)
        || (root.tileId === "gameMode" && RaohanePerformance.lastError.length > 0)
        || (root.tileId === "bluetooth" && RaohaneBluetooth.lastError.length > 0)
        || (root.tileId === "easyEffects" && RaohaneEasyEffects.lastError.length > 0)
    readonly property bool showMenu: root.tileId === "network" || root.tileId === "bluetooth"
    readonly property bool menuOpen: (root.tileId === "network" && root.pickerMode === "wifi")
        || (root.tileId === "bluetooth" && root.pickerMode === "bluetooth")
    readonly property string currentIcon: root.tileBusy ? "progress_activity"
        : root.tileId === "network" ? (!RaohaneNetwork.wifiEnabled ? "signal_wifi_off" : RaohaneNetwork.wifiConnected ? RaohaneNetwork.signalIcon(RaohaneNetwork.networkStrength) : "wifi_find")
        : root.tileId === "bluetooth" ? (RaohaneBluetooth.connected ? "bluetooth_connected" : RaohaneBluetooth.enabled ? "bluetooth" : "bluetooth_disabled")
        : root.tileId === "nightLight" ? (RaohaneConfig.nightLightAutomatic ? "night_sight_auto" : "bedtime")
        : root.definition?.icon ?? "tune"
    readonly property string subtitle: root.tileId === "network" ? (root.tileBusy
            ? qsTr("Applying…")
            : root.tileError
                ? qsTr("Wi-Fi action failed")
                : !RaohaneNetwork.wifiEnabled
                    ? qsTr("Wi-Fi off")
                    : RaohaneNetwork.wifiConnected && RaohaneNetwork.networkName.length > 0
                        ? RaohaneNetwork.networkName
                        : RaohaneNetwork.wifiStatus === "connecting"
                            ? qsTr("Connecting…")
                            : qsTr("Not connected"))
        : root.tileId === "bluetooth" ? (!RaohaneBluetooth.available
            ? qsTr("No adapter")
            : root.tileBusy
                ? qsTr("Applying…")
                : root.tileError
                    ? qsTr("Bluetooth action failed")
                    : RaohaneBluetooth.firstConnectedName.length > 0
                        ? RaohaneBluetooth.firstConnectedName
                        : (RaohaneBluetooth.enabled ? qsTr("On") : qsTr("Off")))
        : root.tileId === "nightLight" ? (RaohaneConfig.nightLightAutomatic ? qsTr("Automatic") : qsTr("Manual"))
        : root.tileId === "gameMode" ? (root.tileBusy
            ? qsTr("Applying…")
            : root.tileError
                ? qsTr("Hyprland rejected the change")
                : RaohanePerformance.gameModeActive ? qsTr("Low latency") : qsTr("Desktop effects"))
        : root.tileId === "keepAwake" ? (RaohaneIdle.inhibit ? qsTr("Sleep blocked") : qsTr("Normal idle"))
        : root.tileId === "easyEffects" ? (!root.serviceAvailable
            ? qsTr("Unavailable")
            : root.tileBusy
                ? qsTr("Applying…")
                : root.tileError
                    ? qsTr("EasyEffects action failed")
                    : RaohaneEasyEffects.active ? qsTr("Processing") : qsTr("Bypassed"))
        : ""

    // Connectivity uses a solid Material pair. Utilities keep a quieter tint.
    readonly property bool filled: root.showMenu && root.serviceAvailable && root.tileActive && !root.tileError
    readonly property color radioColor: root.tileId === "network" ? RaohaneTheme.accent : RaohaneTheme.accentSecondary
    readonly property color radioInk: root.tileId === "network" ? RaohaneTheme.onAccent : RaohaneTheme.onAccentSecondary
    readonly property color ink: root.tileError ? RaohaneTheme.critical : root.filled ? root.radioInk : RaohaneTheme.text
    readonly property string title: root.tileId === "network" ? qsTr("Wi-Fi") : (root.definition?.label ?? root.tileId)

    Accessible.role: Accessible.CheckBox
    Accessible.name: root.title
    Accessible.description: root.subtitle
    Accessible.checked: root.tileActive
    Accessible.onPressAction: root.triggerPrimary()

    visible: root.available
    enabled: root.available && root.serviceAvailable && !root.tileBusy
    Layout.preferredHeight: visible ? (root.iconOnly ? 62 : root.showMenu ? 64 : 56) : 0
    surfaceRadius: root.iconOnly ? RaohaneTheme.radiusSmall : root.showMenu ? Math.min(28, height / 2) : RaohaneTheme.radiusLarge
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
    idleColor: RaohaneTheme.surfaceSubtle
    pressedColor: root.filled ? root.radioColor : RaohaneTheme.surfacePressed
    idleBorderColor: root.tileError ? RaohaneTheme.critical : "transparent"
    hoverBorderColor: root.tileError ? RaohaneTheme.critical : activeFocus ? RaohaneTheme.accent : RaohaneTheme.borderStrong
    pressedBorderColor: root.tileError ? RaohaneTheme.critical : "transparent"
    activeBorderColor: root.tileError ? RaohaneTheme.critical : root.hovered ? root.ink : "transparent"
    activeColor: root.tileError
        ? Qt.rgba(RaohaneTheme.critical.r, RaohaneTheme.critical.g, RaohaneTheme.critical.b, 0.10)
        : root.filled ? root.radioColor : RaohaneTheme.accentSoft
    showStateRail: root.tileError
    stateRailColor: root.tileError ? RaohaneTheme.critical : RaohaneTheme.accent
    stateRailOpacity: root.tileError ? 0.92 : 0
    stateRailWidth: 3
    stateRailLength: 26
    opacity: root.serviceAvailable ? 1 : 0.62

    Behavior on opacity { enabled: root.transformMotionAllowed; NumberAnimation { duration: RaohaneMotion.micro } }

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
            RaohaneNetwork.toggleWifi()
            break
        case "bluetooth":
            RaohaneBluetooth.toggle()
            break
        case "nightLight":
            RaohaneDisplay.toggleTemperature()
            break
        case "gameMode":
            RaohanePerformance.toggleGameMode()
            break
        case "keepAwake":
            RaohaneIdle.toggleInhibit()
            break
        case "easyEffects":
            RaohaneEasyEffects.toggle()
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
            RaohaneBluetooth.openManager()
            break
        case "nightLight":
            RaohaneConfig.nightLightAutomatic = !RaohaneConfig.nightLightAutomatic
            break
        case "gameMode":
            RaohanePerformance.setGameMode(false)
            break
        case "easyEffects":
            RaohaneEasyEffects.launchUi()
            break
        }
    }

    RowLayout {
        anchors.centerIn: parent
        width: root.iconOnly ? 32 : parent.width - RaohaneTheme.spacing - (root.showMenu ? 48 : RaohaneTheme.spacing)
        height: parent.height
        anchors.horizontalCenterOffset: root.showMenu && !root.iconOnly ? (RaohaneTheme.spacing - 48) / 2 : 0
        spacing: RaohaneTheme.spacingSmall

        RaohaneSurface {
            Layout.preferredWidth: 32
            Layout.preferredHeight: 32
            Layout.alignment: Qt.AlignVCenter
            surfaceRadius: RaohaneTheme.radiusLarge
            showSheen: false
            showInnerRim: false
            active: root.tileActive || root.menuOpen || root.tileError
            idleColor: root.hovered ? RaohaneTheme.surfaceHover : RaohaneTheme.surfaceSubtle
            activeColor: root.tileError
                ? Qt.rgba(RaohaneTheme.critical.r, RaohaneTheme.critical.g, RaohaneTheme.critical.b, 0.10)
                : root.filled ? Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.10) : RaohaneTheme.accentSoft
            idleBorderColor: "transparent"
            activeBorderColor: "transparent"

            RaohaneIcon {
                id: busyIcon
                anchors.centerIn: parent
                text: root.currentIcon
                iconSize: root.iconOnly ? 21 : 16
                fill: root.tileActive || root.tileError ? 1 : root.hovered ? 0.4 : 0
                symbolWeight: root.tileActive || root.tileError ? 560 : root.hovered ? 500 : 430
                grade: root.tileActive ? 40 : 0
                color: root.tileError ? RaohaneTheme.critical
                    : root.filled ? root.ink : root.tileActive || root.hovered || root.menuOpen ? RaohaneTheme.accent : RaohaneTheme.textMuted

                Behavior on color { enabled: root.transformMotionAllowed; ColorAnimation { duration: RaohaneMotion.micro } }

                RotationAnimation on rotation {
                    // Busy feedback must respect reduced-motion, Gaming mode,
                    // and tiles that have been hidden by a surface transition.
                    running: root.tileBusy && RaohaneMotion.panelMotionEnabled && root.visible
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
            spacing: Math.max(1, RaohaneTheme.spacingTiny - 2)

            Text {
                Layout.fillWidth: true
                text: root.title
                color: root.ink
                font.pixelSize: RaohaneTheme.typeBody
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: root.subtitle
                color: root.tileError || root.filled ? root.ink
                    : root.tileActive ? RaohaneTheme.textMuted : RaohaneTheme.textFaint
                font.pixelSize: RaohaneTheme.typeLabel
                elide: Text.ElideRight
            }
        }

        Rectangle {
            visible: !root.showMenu && !root.iconOnly
            Layout.preferredWidth: 7
            Layout.preferredHeight: 7
            Layout.alignment: Qt.AlignVCenter
            radius: 4
            color: root.tileError ? RaohaneTheme.critical
                : root.tileActive ? RaohaneTheme.accent : RaohaneTheme.borderStrong
            opacity: root.tileActive || root.tileError ? 1 : 0.55

            Behavior on color { enabled: root.transformMotionAllowed; ColorAnimation { duration: RaohaneMotion.micro } }
        }
    }

    RaohaneIconButton {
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
        idleColor: root.filled ? RaohaneTheme.surfaceRaised : RaohaneTheme.surfaceContainerHigh
        idleBorderColor: "transparent"
        hoverBorderColor: RaohaneTheme.accent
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
