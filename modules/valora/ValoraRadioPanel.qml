pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.valora.config
import "ValoraPanelPlacement.js" as Placement

PanelWindow {
    id: root

    readonly property var targetScreen: Quickshell.screens.find(
        output => output.name === ValoraState.radioPanelOutput)
        ?? Quickshell.screens.find(output => output.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]
    readonly property bool requested: ValoraState.radioPanelOpen && !ValoraState.screenLocked && !!targetScreen
    readonly property var placement: Placement.systemPanel(
        Math.max(1, targetScreen?.width ?? 1280), Math.max(1, targetScreen?.height ?? 720),
        ValoraConfig.barVertical, ValoraConfig.barRight, ValoraConfig.barBottom,
        ValoraConfig.barHeight, ValoraState.radioPanelBarInset)
    property bool heldVisible: false
    property bool entered: false

    screen: targetScreen
    visible: heldVisible && !ValoraState.screenLocked && !!targetScreen
    implicitWidth: Math.min(720, placement.width)
    implicitHeight: Math.min(implicitWidth < 420 ? 410 : 600, placement.height)
    exclusiveZone: 0
    color: "transparent"

    anchors {
        top: !root.placement.bottom
        bottom: root.placement.bottom
        left: !root.placement.right
        right: root.placement.right
    }
    margins {
        top: root.placement.topMargin
        bottom: root.placement.bottomMargin
        right: root.placement.rightMargin
        left: root.placement.leftMargin
    }

    mask: Region {
        width: root.requested ? root.width : 0
        height: root.requested ? root.height : 0
    }
    WlrLayershell.namespace: "quickshell:valora-radio-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.requested ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    function syncVisibility(): void {
        if (requested) {
            exitHold.stop()
            heldVisible = true
            ValoraFocusGrab.addDismissable(root)
            Qt.callLater(() => {
                if (root.requested) {
                    root.entered = true
                    scroller.forceActiveFocus()
                }
            })
        } else {
            entered = false
            ValoraFocusGrab.removeDismissable(root)
            if (heldVisible && !ValoraState.screenLocked)
                exitHold.restart()
            else
                heldVisible = false
        }
    }

    Timer {
        id: exitHold
        interval: ValoraMotion.panelHoldDuration
        onTriggered: root.heldVisible = false
    }

    onRequestedChanged: syncVisibility()
    Component.onCompleted: syncVisibility()
    Component.onDestruction: ValoraFocusGrab.removeDismissable(root)

    function closePanel(): void {
        if (ValoraState.radioPanelOpen)
            ValoraState.setPrimaryOpen("radioPanel", false)
    }

    Connections {
        target: ValoraFocusGrab
        function onDismissed(): void { root.closePanel() }
    }

    Connections {
        target: ValoraState
        function onScreenLockedChanged(): void {
            if (ValoraState.screenLocked)
                root.closePanel()
        }
        function onRadioPanelModeChanged(): void { scroller.contentY = 0 }
    }

    ValoraPanelChrome {
        id: chrome
        anchors.fill: parent
        focus: root.requested
        enabled: root.requested
        opacity: root.entered ? 1 : 0

        transform: Translate {
            x: root.entered || !ValoraMotion.panelTransformEnabled ? 0 : root.placement.enterX
            y: root.entered || !ValoraMotion.panelTransformEnabled ? 0 : root.placement.enterY
            Behavior on x {
                enabled: ValoraMotion.panelTransformEnabled
                NumberAnimation {
                    duration: root.entered ? ValoraMotion.panelEnterDuration : ValoraMotion.panelExitDuration
                    easing.type: root.entered ? ValoraMotion.easeEnter : ValoraMotion.easeExit
                }
            }
            Behavior on y {
                enabled: ValoraMotion.panelTransformEnabled
                NumberAnimation {
                    duration: root.entered ? ValoraMotion.panelEnterDuration : ValoraMotion.panelExitDuration
                    easing.type: root.entered ? ValoraMotion.easeEnter : ValoraMotion.easeExit
                }
            }
        }
        Behavior on opacity {
            enabled: ValoraMotion.panelMotionEnabled
            NumberAnimation {
                duration: root.entered ? ValoraMotion.panelEnterDuration : ValoraMotion.panelExitDuration
                easing.type: root.entered ? ValoraMotion.easeEnter : ValoraMotion.easeExit
            }
        }

        Keys.onEscapePressed: root.closePanel()

        Flickable {
            id: scroller
            anchors.fill: parent
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: picker.height

            Controls.ScrollBar.vertical: Controls.ScrollBar {
                policy: Controls.ScrollBar.AsNeeded
            }

            ValoraDevicePicker {
                id: picker
                width: scroller.width
                height: Math.max(implicitHeight, scroller.height)
                mode: root.visible ? ValoraState.radioPanelMode : ""
                standalone: true
                interactionActive: root.requested
                onCloseRequested: root.closePanel()
                onModeRequested: mode => ValoraState.setRadioPanelMode(mode)
                onRevealRequested: Qt.callLater(() => {
                    if (root.visible)
                        scroller.contentY = Math.max(0, Math.min(picker.entriesTop, scroller.contentHeight - scroller.height))
                })
                onPasswordRequested: Qt.callLater(() => {
                    if (root.visible && picker.wifiMode)
                        scroller.contentY = Math.max(0, scroller.contentHeight - scroller.height)
                })
            }
        }
    }
}
