pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.valora.config
import qs.modules.valora.services

Scope {
    id: root

    readonly property var focusedScreen: Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]
    readonly property bool pinned: ValoraConfig.oskPinned
    readonly property string layoutName: ValoraConfig.oskLayout

    function close(): void { ValoraState.oskOpen = false }

    Connections {
        target: ValoraState
        function onScreenLockedChanged(): void {
            if (!ValoraState.screenLocked)
                return
            ValoraYdotool.releaseAllKeys()
            root.close()
        }
    }

    Loader {
        id: oskLoader
        active: ValoraState.oskOpen

        onActiveChanged: {
            if (!active)
                ValoraYdotool.releaseAllKeys()
        }

        sourceComponent: PanelWindow {
            id: oskWindow

            visible: oskLoader.active && !ValoraState.screenLocked
            screen: root.focusedScreen
            color: "transparent"
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: root.pinned ? implicitHeight : 0
            implicitHeight: keyboardPanel.implicitHeight + 16

            anchors {
                bottom: true
                left: true
                right: true
            }

            WlrLayershell.namespace: "quickshell:valora-osk"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            mask: Region { item: keyboardPanel }

            ValoraSurface {
                id: keyboardPanel
                property bool entered: false

                anchors {
                    horizontalCenter: parent.horizontalCenter
                    bottom: parent.bottom
                    bottomMargin: 8
                }
                width: Math.min(oskWindow.width - 24, keyboardRow.implicitWidth + 24)
                implicitHeight: keyboardRow.implicitHeight + 20
                surfaceRadius: 13
                raised: true
                showSheen: false
                border.color: ValoraTheme.borderStrong
                clip: true
                opacity: entered ? 1 : 0

                Behavior on opacity {
                    NumberAnimation { duration: ValoraMotion.standard; easing.type: ValoraMotion.easeStandard }
                }

                Component.onCompleted: Qt.callLater(() => entered = true)

                Rectangle {
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        leftMargin: 13
                        rightMargin: 13
                    }
                    height: 1
                    color: ValoraTheme.accent
                    opacity: 0.36
                }

                RowLayout {
                    id: keyboardRow
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    ValoraSurface {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredWidth: 42
                        Layout.fillHeight: true
                        surfaceRadius: 9
                        raised: false
                        showSheen: false
                        color: ValoraTheme.surfaceDeep
                        border.color: ValoraTheme.borderFaint

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 4

                            ControlButton {
                                icon: "keep"
                                toggled: root.pinned
                                onTriggered: ValoraConfig.oskPinned = !ValoraConfig.oskPinned
                            }

                            ValoraSurface {
                                id: layoutButton
                                width: 34
                                height: 34
                                surfaceRadius: 8
                                active: true
                                showSheen: false
                                interactive: true
                                hovered: layoutMouse.containsMouse || activeFocus
                                pressed: layoutMouse.pressed
                                hoverScale: 1
                                pressedScale: 1
                                activeFocusOnTab: true
                                border.color: layoutButton.hovered ? ValoraTheme.accentBorder : ValoraTheme.borderFaint

                                Text {
                                    anchors.centerIn: parent
                                    text: oskContent.currentLayout?.name_short ?? "KB"
                                    color: layoutButton.hovered ? ValoraTheme.accent : ValoraTheme.text
                                    font.pixelSize: 8
                                    font.weight: Font.DemiBold

                                    Behavior on color { ColorAnimation { duration: ValoraMotion.micro } }
                                }

                                MouseArea {
                                    id: layoutMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onPressed: layoutButton.forceActiveFocus()
                                    onClicked: {
                                        oskContent.cycleLayout()
                                        ValoraConfig.oskLayout = oskContent.layoutName
                                    }
                                }

                                Keys.onPressed: event => {
                                    if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                        oskContent.cycleLayout()
                                        ValoraConfig.oskLayout = oskContent.layoutName
                                        event.accepted = true
                                    }
                                }
                            }

                            ControlButton {
                                icon: "keyboard_hide"
                                onTriggered: root.close()
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        color: ValoraTheme.borderFaint
                    }

                    ValoraOskContent {
                        id: oskContent
                        Layout.alignment: Qt.AlignVCenter
                        layoutName: root.layoutName
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "osk"
        function toggle(): void { ValoraState.oskOpen = !ValoraState.oskOpen }
        function open(): void { ValoraState.oskOpen = true }
        function close(): void { ValoraState.oskOpen = false }
    }

    CompositorGlobalShortcut {
        name: "oskToggle"
        description: "Toggle Valora on-screen keyboard"
        onPressed: ValoraState.oskOpen = !ValoraState.oskOpen
    }
    CompositorGlobalShortcut {
        name: "oskOpen"
        description: "Open Valora on-screen keyboard"
        onPressed: ValoraState.oskOpen = true
    }
    CompositorGlobalShortcut {
        name: "oskClose"
        description: "Close Valora on-screen keyboard"
        onPressed: ValoraState.oskOpen = false
    }

    component ControlButton: ValoraIconButton {
        id: control
        property bool toggled: false
        signal triggered()

        buttonSize: 34
        iconSize: 15
        emphasized: toggled
        transparentIdle: !toggled
        showSheen: false
        hoverScale: 1
        pressedScale: 1
        onClicked: control.triggered()
    }
}
