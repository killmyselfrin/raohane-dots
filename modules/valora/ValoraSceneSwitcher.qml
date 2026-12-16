pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import qs.modules.valora.services

Item {
    id: root

    readonly property var scenes: [
        { id: "balanced", label: qsTr("Balanced"), icon: "tune" },
        { id: "gaming", label: qsTr("Gaming"), icon: "sports_esports" },
        { id: "focus", label: qsTr("Focus"), icon: "center_focus_strong" },
        { id: "work", label: qsTr("Work"), icon: "work" }
    ]

    implicitHeight: 58

    ValoraSurface {
        anchors.fill: parent
        surfaceRadius: ValoraTheme.radiusHero
        raised: false
        showSheen: false
        active: ValoraScenes.autoSceneActive
        activeColor: ValoraTheme.surface
        idleBorderColor: ValoraTheme.borderFaint
        activeBorderColor: ValoraTheme.accentBorder
        showStateRail: ValoraScenes.autoSceneActive
        stateRailWidth: 3
        stateRailLength: 24
        stateRailOpacity: 0.72

        RowLayout {
            anchors.fill: parent
            anchors.margins: ValoraTheme.spacingSmall
            spacing: Math.max(2, ValoraTheme.spacingSmall - 1)

            ColumnLayout {
                Layout.preferredWidth: 72
                Layout.leftMargin: ValoraTheme.spacingTiny + 1
                spacing: 0

                Text {
                    text: qsTr("Scene")
                    color: ValoraTheme.textMuted
                    font.pixelSize: 8
                    font.weight: Font.DemiBold
                }

                Text {
                    text: ValoraScenes.autoSceneActive ? qsTr("AUTO") : qsTr("MANUAL")
                    color: ValoraScenes.autoSceneActive ? ValoraTheme.accent : ValoraTheme.textFaint
                    font.pixelSize: 7
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.7
                }
            }

            Repeater {
                model: root.scenes

                delegate: ValoraSurface {
                    id: sceneButton
                    required property var modelData

                    readonly property bool selected: ValoraScenes.activeSceneId === modelData.id

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    surfaceRadius: ValoraTheme.radius
                    active: selected
                    raised: false
                    showSheen: false
                    showInnerRim: selected
                    transparentIdle: !selected && !hovered
                    interactive: true
                    hovered: sceneMouse.containsMouse || activeFocus
                    pressed: sceneMouse.pressed
                    hoverScale: 1
                    pressedScale: 1
                    activeFocusOnTab: true
                    idleBorderColor: ValoraTheme.borderFaint
                    hoverBorderColor: ValoraTheme.borderStrong
                    activeBorderColor: ValoraTheme.accentBorder

                    Column {
                        anchors.centerIn: parent
                        spacing: Math.max(1, ValoraTheme.spacingTiny - 1)

                        ValoraIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: sceneButton.modelData.icon
                            iconSize: 14
                            fill: sceneButton.selected ? 1 : 0
                            symbolWeight: sceneButton.selected ? 560 : 430
                            color: sceneButton.selected ? ValoraTheme.accent : ValoraTheme.textMuted
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: sceneButton.modelData.label
                            color: sceneButton.selected ? ValoraTheme.text : ValoraTheme.textMuted
                            font.pixelSize: 7
                            font.weight: sceneButton.selected ? Font.DemiBold : Font.Medium
                        }
                    }

                    MouseArea {
                        id: sceneMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPressed: sceneButton.forceActiveFocus()
                        onClicked: ValoraScenes.activate(sceneButton.modelData.id, "control-center")
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                            ValoraScenes.activate(sceneButton.modelData.id, "control-center")
                            event.accepted = true
                        }
                    }
                }
            }

            ValoraIconButton {
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                buttonSize: 34
                iconSize: 15
                icon: ValoraScenes.autoSwitchEnabled ? "auto_awesome" : "motion_photos_off"
                emphasized: ValoraScenes.autoSwitchEnabled
                transparentIdle: !ValoraScenes.autoSwitchEnabled
                showSheen: false
                hoverScale: 1
                pressedScale: 1
                onClicked: ValoraScenes.setAutoSwitch(!ValoraScenes.autoSwitchEnabled)
            }
        }
    }
}
