pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import qs.modules.valora.config

ValoraSurface {
    id: root

    readonly property var pinnedApps: Array.from(ValoraConfig.dockPinnedApps ?? []).slice(0, 6)
    readonly property int previewIconSize: Math.max(22, Math.min(32, Math.round(ValoraConfig.dockIconSize * 0.66)))

    implicitHeight: 104
    surfaceRadius: ValoraTheme.radiusLarge
    raised: false
    transparentIdle: true
    showSheen: false
    showInnerRim: false
    border.color: "transparent"
    clip: true

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        spacing: 14

        ColumnLayout {
            Layout.preferredWidth: 154
            spacing: 3

            RowLayout {
                spacing: 8

                ValoraIcon {
                    text: "dock_to_bottom"
                    iconSize: 17
                    fill: ValoraConfig.dockEnabled ? 1 : 0
                    color: ValoraConfig.dockEnabled ? ValoraTheme.accent : ValoraTheme.textMuted
                }

                Text {
                    text: qsTr("Dock")
                    color: ValoraTheme.text
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                }
            }

            Text {
                Layout.fillWidth: true
                text: ValoraConfig.dockAutoHide
                    ? qsTr("Auto-hide dock")
                    : qsTr("Pin dock")
                color: ValoraTheme.textFaint
                font.pixelSize: 8
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: ValoraConfig.dockIconSize + " px"
                color: ValoraTheme.textMuted
                font.pixelSize: 8
                elide: Text.ElideRight
            }
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 54
            color: ValoraTheme.borderFaint
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ValoraSurface {
                anchors {
                    horizontalCenter: parent.horizontalCenter
                    verticalCenter: parent.verticalCenter
                }
                implicitWidth: previewRow.implicitWidth + 20
                width: implicitWidth
                height: Math.max(46, root.previewIconSize + 18)
                surfaceRadius: height / 2
                raised: false
                showSheen: false
                border.color: "transparent"
                opacity: ValoraConfig.dockEnabled ? 1 : 0.38

                RowLayout {
                    id: previewRow
                    anchors {
                        top: parent.top
                        bottom: parent.bottom
                        horizontalCenter: parent.horizontalCenter
                        margins: 7
                    }
                    spacing: 5

                    PreviewControl {
                        icon: "space_dashboard"
                        active: false
                    }

                    PreviewControl {
                        icon: ValoraConfig.dockPinned ? "keep" : "keep_off"
                        active: ValoraConfig.dockPinned
                    }

                    Rectangle {
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: Math.max(22, root.previewIconSize - 3)
                        color: ValoraTheme.borderFaint
                        visible: root.pinnedApps.length > 0
                    }

                    Repeater {
                        model: root.pinnedApps

                        delegate: ValoraSurface {
                            required property var modelData

                            Layout.preferredWidth: root.previewIconSize + 8
                            Layout.preferredHeight: root.previewIconSize + 8
                            surfaceRadius: 10
                            transparentIdle: true
                            showSheen: false

                            ValoraAdaptiveIcon {
                                anchors.centerIn: parent
                                iconSource: String(modelData)
                                iconSize: root.previewIconSize
                                fallbackColor: ValoraTheme.textMuted
                            }

                            Rectangle {
                                anchors {
                                    horizontalCenter: parent.horizontalCenter
                                    bottom: parent.bottom
                                    bottomMargin: 1
                                }
                                width: 7
                                height: 2
                                radius: 1
                                color: ValoraTheme.accent
                                opacity: 0.42
                            }
                        }
                    }

                    PreviewControl {
                        visible: root.pinnedApps.length === 0
                        icon: "terminal"
                        active: true
                    }

                    PreviewControl {
                        visible: root.pinnedApps.length === 0
                        icon: "folder"
                        active: false
                    }

                    PreviewControl {
                        visible: root.pinnedApps.length === 0
                        icon: "language"
                        active: false
                    }
                }
            }
        }
    }

    component PreviewControl: ValoraSurface {
        required property string icon

        Layout.preferredWidth: root.previewIconSize + 8
        Layout.preferredHeight: root.previewIconSize + 8
        surfaceRadius: 10
        transparentIdle: !active
        showSheen: false

        ValoraIcon {
            anchors.centerIn: parent
            text: icon
            iconSize: Math.max(14, root.previewIconSize * 0.58)
            fill: parent.active ? 1 : 0
            symbolWeight: parent.active ? 540 : 430
            color: parent.active ? ValoraTheme.accent : ValoraTheme.textMuted
        }
    }
}
