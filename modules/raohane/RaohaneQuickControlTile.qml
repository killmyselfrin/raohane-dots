pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import qs.modules.raohane.config
import qs.modules.raohane.services

RaohaneSurface {
    id: root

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
    readonly property bool tileActive: root.tileId === "network" ? RaohaneNetwork.wifiStatus !== "disabled"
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
        : root.tileId === "network" ? RaohaneNetwork.materialSymbol
        : root.tileId === "bluetooth" ? (RaohaneBluetooth.connected ? "bluetooth_connected" : RaohaneBluetooth.enabled ? "bluetooth" : "bluetooth_disabled")
        : root.tileId === "nightLight" ? (RaohaneConfig.nightLightAutomatic ? "night_sight_auto" : "bedtime")
        : root.definition?.icon ?? "tune"
    readonly property string subtitle: root.tileId === "network" ? (root.tileBusy
            ? qsTr("Applying…")
            : root.tileError
                ? qsTr("Wi-Fi action failed")
                : RaohaneNetwork.networkName.length > 0
                    ? RaohaneNetwork.networkName
                    : !RaohaneNetwork.wifiEnabled
                        ? qsTr("Wi-Fi off")
                        : RaohaneNetwork.ethernet
                            ? qsTr("Ethernet")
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

    visible: root.available
    enabled: root.available && root.serviceAvailable && !root.tileBusy
    Layout.preferredHeight: visible ? 58 : 0
    surfaceRadius: RaohaneTheme.radiusLarge
    active: root.tileActive
    showSheen: false
    transparentIdle: false
    hovered: pointer.containsMouse || activeFocus
    pressed: pointer.pressed
    interactive: true
    hoverScale: 1
    pressedScale: 1
    activeFocusOnTab: visible && enabled
    feedback: root.showMenu ? "navigate" : "tap"
    idleBorderColor: root.tileError ? RaohaneTheme.critical : "transparent"
    hoverBorderColor: root.tileError ? RaohaneTheme.critical : "transparent"
    pressedBorderColor: root.tileError ? RaohaneTheme.critical : "transparent"
    activeBorderColor: root.tileError ? RaohaneTheme.critical : "transparent"
    activeColor: root.tileError
        ? Qt.rgba(RaohaneTheme.critical.r, RaohaneTheme.critical.g, RaohaneTheme.critical.b, 0.10)
        : RaohaneTheme.accentSoft
    showStateRail: root.tileError
    stateRailColor: root.tileError ? RaohaneTheme.critical : RaohaneTheme.accent
    stateRailOpacity: root.tileError ? 0.92 : 0
    stateRailWidth: 3
    stateRailLength: 26
    opacity: root.serviceAvailable ? 1 : 0.62

    Behavior on opacity { NumberAnimation { duration: RaohaneMotion.micro } }

    function triggerPrimary(): void {
        if (root.tileBusy)
            return
        switch (root.tileId) {
        case "network":
            root.pickerRequested("wifi")
            break
        case "bluetooth":
            root.pickerRequested("bluetooth")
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

    function triggerSecondary(): void {
        if (root.tileBusy)
            return
        switch (root.tileId) {
        case "network":
            RaohaneNetwork.toggleWifi()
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
        anchors.fill: parent
        anchors.leftMargin: RaohaneTheme.spacing
        anchors.rightMargin: RaohaneTheme.spacing
        anchors.topMargin: RaohaneTheme.spacingSmall
        anchors.bottomMargin: RaohaneTheme.spacingSmall
        spacing: RaohaneTheme.spacing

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
                : RaohaneTheme.accentSoft
            idleBorderColor: "transparent"
            activeBorderColor: "transparent"

            RaohaneIcon {
                id: busyIcon
                anchors.centerIn: parent
                text: root.currentIcon
                iconSize: 16
                fill: root.tileActive || root.tileError ? 1 : root.hovered ? 0.4 : 0
                symbolWeight: root.tileActive || root.tileError ? 560 : root.hovered ? 500 : 430
                grade: root.tileActive ? 40 : 0
                color: root.tileError ? RaohaneTheme.critical
                    : root.tileActive || root.hovered || root.menuOpen ? RaohaneTheme.accent : RaohaneTheme.textMuted

                Behavior on color { ColorAnimation { duration: RaohaneMotion.micro } }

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
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: Math.max(1, RaohaneTheme.spacingTiny - 2)

            Text {
                Layout.fillWidth: true
                text: root.definition?.label ?? root.tileId
                color: root.tileError ? RaohaneTheme.critical : RaohaneTheme.text
                font.pixelSize: RaohaneTheme.typeCaption
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: root.subtitle
                color: root.tileError ? RaohaneTheme.critical
                    : root.tileActive ? RaohaneTheme.textMuted : RaohaneTheme.textFaint
                font.pixelSize: RaohaneTheme.typeTiny
                elide: Text.ElideRight
            }
        }

        Rectangle {
            Layout.preferredWidth: 7
            Layout.preferredHeight: 7
            Layout.alignment: Qt.AlignVCenter
            radius: 4
            color: root.tileError ? RaohaneTheme.critical
                : root.tileActive ? RaohaneTheme.accent : RaohaneTheme.borderStrong
            opacity: root.tileActive || root.tileError ? 1 : 0.55

            Behavior on color { ColorAnimation { duration: RaohaneMotion.micro } }
        }

        RaohaneIcon {
            visible: root.showMenu
            Layout.preferredWidth: root.showMenu ? 14 : 0
            Layout.alignment: Qt.AlignVCenter
            text: "expand_more"
            iconSize: 13
            color: root.menuOpen ? RaohaneTheme.accent : RaohaneTheme.textFaint
            rotation: root.transformMotionAllowed && root.menuOpen ? 180 : 0

            Behavior on rotation {
                enabled: root.transformMotionAllowed
                NumberAnimation { duration: RaohaneMotion.micro; easing.type: RaohaneMotion.easeStandard }
            }
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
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
