pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.valora.config
import qs.modules.valora.services

Scope {
    id: root

    readonly property var focusedScreen: Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]
    readonly property var popupNotifications: ValoraNotifications.popupList.slice(-3).reverse()

    Loader {
        active: root.popupNotifications.length > 0 && !ValoraState.controlCenterOpen

        sourceComponent: PanelWindow {
            id: panelWindow
            screen: root.focusedScreen
            visible: true
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0
            implicitWidth: 382
            implicitHeight: Math.min(560, notificationStack.implicitHeight)

            WlrLayershell.namespace: "quickshell:valora-notification-popup"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            anchors {
                top: true
                right: true
            }

            margins {
                top: ValoraConfig.barBottom
                    ? ValoraTheme.panelPadding
                    : ValoraTheme.barHeight + 2 * ValoraTheme.panelPadding
                right: ValoraTheme.panelPadding
            }

            mask: Region { item: notificationStack }

            Column {
                id: notificationStack
                width: 356
                spacing: ValoraTheme.spacingSmall

                Repeater {
                    model: root.popupNotifications

                    delegate: Item {
                        id: popupEntry
                        required property var modelData
                        required property int index
                        property bool entered: false

                        width: notificationStack.width
                        height: card.implicitHeight
                        opacity: entered ? 1 : 0

                        Component.onCompleted: entered = true

                        Behavior on opacity {
                            NumberAnimation {
                                duration: ValoraMotion.micro
                                easing.type: ValoraMotion.easeStandard
                            }
                        }

                        ValoraNotificationCard {
                            id: card
                            width: parent.width
                            notification: popupEntry.modelData
                            compact: true
                        }
                    }
                }
            }
        }
    }
}
