import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.valora.config

Scope {
    id: root

    readonly property var targetScreen: Quickshell.screens.find(
        screen => screen.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]

    PanelWindow {
        id: window
        visible: ValoraSeasonalEvents.celebrationVisible && !ValoraState.screenLocked
        screen: root.targetScreen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "quickshell:valora-new-year"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: Math.min(480, parent.width - 40)
            height: Math.min(350, parent.height - 48)
            radius: 24
            color: ValoraTheme.surfaceRaised
            border.width: 1
            border.color: ValoraTheme.accentBorder
            opacity: window.visible ? 1 : 0
            scale: ValoraMotion.transformMotionEnabled ? (window.visible ? 1 : 0.97) : 1

            Behavior on opacity {
                enabled: ValoraMotion.enabled
                NumberAnimation { duration: ValoraMotion.standard; easing.type: Easing.OutCubic }
            }
            Behavior on scale {
                enabled: ValoraMotion.transformMotionEnabled
                NumberAnimation { duration: ValoraMotion.standard; easing.type: Easing.OutBack }
            }

            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: parent.radius - 1
                color: "transparent"
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.035)
            }

            Column {
                anchors.centerIn: parent
                width: parent.width - 64
                spacing: 14

                Item {
                    width: 116
                    height: 92
                    anchors.horizontalCenter: parent.horizontalCenter

                    Rectangle {
                        anchors.centerIn: parent
                        width: 74
                        height: 74
                        radius: 37
                        color: ValoraTheme.accentSoft
                        border.width: 1
                        border.color: ValoraTheme.accentBorder
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "✦"
                        color: "#E8C987"
                        font.pixelSize: 44
                    }

                    Repeater {
                        model: 8
                        delegate: Rectangle {
                            required property int index
                            width: 4
                            height: 4
                            radius: 2
                            color: index % 2 === 0 ? "#E8C987" : ValoraTheme.accent
                            x: 56 + Math.cos(index * Math.PI / 4) * 48
                            y: 44 + Math.sin(index * Math.PI / 4) * 40
                        }
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("Happy New Year!")
                    color: ValoraTheme.text
                    font.pixelSize: 30
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignHCenter
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: String(ValoraSeasonalEvents.activeYear)
                    color: "#E8C987"
                    font.pixelSize: 38
                    font.weight: Font.Light
                    font.letterSpacing: 4
                }

                Text {
                    width: parent.width
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("May the year ahead bring you new ideas, bright moments and beautiful things to create.")
                    color: ValoraTheme.textMuted
                    font.pixelSize: 14
                    lineHeight: 1.35
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 168
                    height: 44
                    radius: 22
                    color: ValoraTheme.accent
                    opacity: dismissArea.containsMouse ? 0.88 : 1

                    Text {
                        anchors.centerIn: parent
                        text: qsTr("Continue")
                        color: ValoraTheme.background
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: dismissArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ValoraSeasonalEvents.dismissCelebration()
                    }
                }
            }
        }
    }
}
