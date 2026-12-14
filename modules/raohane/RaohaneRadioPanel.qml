pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.raohane.config

PanelWindow {
    id: root

    readonly property var targetScreen: Quickshell.screens.find(
        output => output.name === RaohaneState.radioPanelOutput)
        ?? Quickshell.screens.find(output => output.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]
    readonly property bool verticalBar: RaohaneConfig.barVertical
    readonly property bool rightEdge: !verticalBar || RaohaneConfig.barRight
    readonly property bool bottomEdge: !verticalBar && RaohaneConfig.barBottom
    readonly property int gap: 12
    readonly property int inset: Math.min(RaohaneState.radioPanelBarInset,
        Math.max(0, (verticalBar ? screenWidth : screenHeight) - 260))
    readonly property int screenWidth: Math.max(1, targetScreen?.width ?? 1280)
    readonly property int screenHeight: Math.max(1, targetScreen?.height ?? 720)
    readonly property int barReserve: verticalBar ? Math.max(inset, Math.min(82, RaohaneConfig.barHeight + 18))
        : Math.max(inset, RaohaneConfig.barHeight + 12)

    screen: targetScreen
    visible: RaohaneState.radioPanelOpen && !RaohaneState.screenLocked && !!targetScreen
    implicitWidth: Math.max(1, Math.min(720, screenWidth - 2 * gap - (verticalBar ? barReserve : 0)))
    implicitHeight: Math.max(1, Math.min(implicitWidth < 420 ? 410 : 600,
        screenHeight - 2 * gap - (!verticalBar ? barReserve : 0)))
    exclusiveZone: 0
    color: "transparent"

    anchors {
        top: !root.bottomEdge
        bottom: root.bottomEdge
        left: !root.rightEdge
        right: root.rightEdge
    }
    margins {
        top: root.gap + (!root.verticalBar && !root.bottomEdge ? root.inset : 0)
        bottom: root.gap + (root.bottomEdge ? root.inset : 0)
        right: root.gap + (root.verticalBar && root.rightEdge ? root.inset : 0)
        left: root.gap + (root.verticalBar && !root.rightEdge ? root.inset : 0)
    }

    WlrLayershell.namespace: "quickshell:raohane-radio-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    function closePanel(): void {
        if (RaohaneState.radioPanelOpen)
            RaohaneState.setPrimaryOpen("radioPanel", false)
    }

    onVisibleChanged: {
        if (visible) {
            RaohaneFocusGrab.addDismissable(root)
            Qt.callLater(() => {
                if (root.visible)
                    scroller.forceActiveFocus()
            })
        } else {
            RaohaneFocusGrab.removeDismissable(root)
        }
    }

    Component.onCompleted: {
        if (visible)
            RaohaneFocusGrab.addDismissable(root)
    }
    Component.onDestruction: RaohaneFocusGrab.removeDismissable(root)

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

    FocusScope {
        anchors.fill: parent
        focus: true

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
