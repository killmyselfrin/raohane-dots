pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import qs.modules.valora.config

Item {
    id: root
    property bool modulesOnly: false

    property string orientation: ValoraConfig.barVertical ? "vertical" : "horizontal"

    implicitHeight: studioColumn.implicitHeight

    ColumnLayout {
        id: studioColumn
        width: parent.width
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    text: qsTr("Bar Studio")
                    color: ValoraTheme.text
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                }

                Text {
                    Layout.fillWidth: true
                    text: qsTr("Configure appearance and drag modules into the layout. Changes apply live and are saved automatically.")
                    color: ValoraTheme.textMuted
                    font.pixelSize: 9
                    wrapMode: Text.WordWrap
                }
            }
        }

        ValoraSurface {
            Layout.fillWidth: true
            Layout.preferredHeight: 48
            surfaceRadius: ValoraTheme.radiusLarge
            raised: false
            showSheen: false
            showInnerRim: false
            idleColor: ValoraTheme.surfaceSubtle
            border.color: "transparent"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                spacing: 8

                Text {
                    Layout.leftMargin: 5
                    text: qsTr("Editing layout")
                    color: ValoraTheme.textFaint
                    font.pixelSize: 9
                    font.weight: Font.Medium
                }

                Item { Layout.fillWidth: true }

                Repeater {
                    model: [
                        { id: "horizontal", label: qsTr("Horizontal"), icon: "horizontal_rule" },
                        { id: "vertical", label: qsTr("Vertical"), icon: "more_vert" }
                    ]

                    delegate: ValoraSurface {
                        id: modeButton
                        required property var modelData

                        readonly property bool selected: root.orientation === String(modelData.id)

                        Layout.preferredWidth: modeRow.implicitWidth + 20
                        Layout.preferredHeight: 32
                        surfaceRadius: ValoraTheme.radius
                        raised: false
                        active: selected
                        transparentIdle: !selected
                        interactive: true
                        hovered: modeMouse.containsMouse
                        pressed: modeMouse.pressed
                        showSheen: false
                        showInnerRim: false
                        idleBorderColor: "transparent"
                        hoverBorderColor: "transparent"
                        activeBorderColor: "transparent"
                        activeColor: ValoraTheme.accentSoft

                        RowLayout {
                            id: modeRow
                            anchors.centerIn: parent
                            spacing: 6

                            ValoraIcon {
                                text: modeButton.modelData.icon
                                iconSize: 14
                                fill: modeButton.selected ? 1 : 0
                                color: modeButton.selected ? ValoraTheme.accent : ValoraTheme.textMuted
                            }

                            Text {
                                text: modeButton.modelData.label
                                color: modeButton.selected ? ValoraTheme.text : ValoraTheme.textMuted
                                font.pixelSize: 9
                                font.weight: modeButton.selected ? Font.DemiBold : Font.Medium
                            }
                        }

                        MouseArea {
                            id: modeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.orientation = String(modeButton.modelData.id)
                        }
                    }
                }
            }
        }

        ValoraBarAppearanceSettings {
            visible: !root.modulesOnly
            Layout.fillWidth: true
        }

        ValoraBarLayoutEditor {
            visible: root.modulesOnly
            Layout.fillWidth: true
            orientation: root.orientation
        }
    }
}
