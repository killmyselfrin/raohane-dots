pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.raohane.config
import "RaohanePanelPlacement.js" as Placement

PanelWindow {
    id: root

    readonly property var targetScreen: Quickshell.screens.find(
        output => output.name === RaohaneState.radioPanelOutput)
        ?? Quickshell.screens.find(output => output.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]
    readonly property bool requested: RaohaneState.radioPanelOpen && !RaohaneState.screenLocked && !!targetScreen
    readonly property var placement: Placement.systemPanel(
        Math.max(1, targetScreen?.width ?? 1280), Math.max(1, targetScreen?.height ?? 720),
        RaohaneConfig.barVertical, RaohaneConfig.barRight, RaohaneConfig.barBottom,
        RaohaneConfig.barHeight, RaohaneState.radioPanelBarInset)
    property bool heldVisible: false
    property bool entered: false

    screen: targetScreen
    visible: heldVisible && !RaohaneState.screenLocked && !!targetScreen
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
    WlrLayershell.namespace: "quickshell:raohane-radio-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.requested ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    function syncVisibility(): void {
        if (requested) {
            exitHold.stop()
            heldVisible = true
            RaohaneFocusGrab.addDismissable(root)
            Qt.callLater(() => {
                if (root.requested) {
                    root.entered = true
                    scroller.forceActiveFocus()
                }
            })
        } else {
            entered = false
            RaohaneFocusGrab.removeDismissable(root)
            if (heldVisible && !RaohaneState.screenLocked)
                exitHold.restart()
            else
                heldVisible = false
        }
    }

    Timer {
        id: exitHold
        interval: RaohaneMotion.panelHoldDuration
        onTriggered: root.heldVisible = false
    }

    onRequestedChanged: syncVisibility()
    Component.onCompleted: syncVisibility()
    Component.onDestruction: RaohaneFocusGrab.removeDismissable(root)

    function closePanel(): void {
        if (RaohaneState.radioPanelOpen)
            RaohaneState.setPrimaryOpen("radioPanel", false)
    }

    Connections {
        target: RaohaneFocusGrab
        function onDismissed(): void { root.closePanel() }
    }

    Connections {
        target: RaohaneState
        function onScreenLockedChanged(): void {
            if (RaohaneState.screenLocked)
                root.closePanel()
        }
        function onRadioPanelModeChanged(): void { scroller.contentY = 0 }
    }

    RaohanePanelChrome {
        id: chrome
        anchors.fill: parent
        focus: root.requested
        enabled: root.requested
        opacity: root.entered ? 1 : 0

        transform: Translate {
            x: root.entered || !RaohaneMotion.panelTransformEnabled ? 0 : root.placement.enterX
            y: root.entered || !RaohaneMotion.panelTransformEnabled ? 0 : root.placement.enterY
            Behavior on x {
                enabled: RaohaneMotion.panelTransformEnabled
                NumberAnimation {
                    duration: root.entered ? RaohaneMotion.panelEnterDuration : RaohaneMotion.panelExitDuration
                    easing.type: root.entered ? RaohaneMotion.easeEnter : RaohaneMotion.easeExit
                }
            }
            Behavior on y {
                enabled: RaohaneMotion.panelTransformEnabled
                NumberAnimation {
                    duration: root.entered ? RaohaneMotion.panelEnterDuration : RaohaneMotion.panelExitDuration
                    easing.type: root.entered ? RaohaneMotion.easeEnter : RaohaneMotion.easeExit
                }
            }
        }
        Behavior on opacity {
            enabled: RaohaneMotion.panelMotionEnabled
            NumberAnimation {
                duration: root.entered ? RaohaneMotion.panelEnterDuration : RaohaneMotion.panelExitDuration
                easing.type: root.entered ? RaohaneMotion.easeEnter : RaohaneMotion.easeExit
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

            RaohaneDevicePicker {
                id: picker
                width: scroller.width
                height: Math.max(implicitHeight, scroller.height)
                mode: root.visible ? RaohaneState.radioPanelMode : ""
                standalone: true
                interactionActive: root.requested
                onCloseRequested: root.closePanel()
                onModeRequested: mode => RaohaneState.setRadioPanelMode(mode)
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
