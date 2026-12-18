pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls

import qs.modules.valora.config
import qs.modules.valora.services

Item {
    id: root

    property var screen
    property string pickerMode: ""
    property int tileColumns: 2
    property bool drawer: false
    property bool showTileLabels: true
    signal passwordRequested()
    readonly property bool pickerOpen: root.pickerMode.length > 0
    readonly property var brightnessMonitor: ValoraDisplay.getMonitorForScreen(screen)
    readonly property real brightnessValue: ValoraDisplay.compositeValue(screen)
    readonly property var tileLayout: ValoraQuickControlRegistry.sanitizeLayout(
        ValoraConfig.quickControlTiles
    )

    implicitHeight: content.implicitHeight

    function togglePicker(mode: string): void {
        if (mode === "wifi" || mode === "bluetooth") {
            root.pickerMode = ""
            ValoraState.showRadioPicker(mode, root.screen?.name ?? "", ValoraConfig.barHeight)
            return
        }
        root.pickerMode = root.pickerMode === mode ? "" : mode
    }

    Component.onCompleted: ValoraPerformance.refreshGameMode()

    ColumnLayout {
        id: content
        anchors {
            left: parent.left
            right: parent.right
        }
        spacing: ValoraTheme.spacingSmall

        ValoraSceneSwitcher {
            visible: !root.pickerOpen && !root.drawer
            Layout.fillWidth: true
            Layout.preferredHeight: visible ? implicitHeight : 0
        }

        ValoraSurface {
            visible: !root.pickerOpen && (ValoraConfig.quickSliderBrightness || ValoraConfig.quickSliderVolume || ValoraConfig.quickSliderMic)
            Layout.fillWidth: true
            Layout.preferredHeight: visible ? sliderStack.implicitHeight + 2 * ValoraTheme.spacingSmall : 0
            surfaceRadius: ValoraTheme.radiusLarge
            raised: false
            showSheen: false
            showInnerRim: false
            idleColor: ValoraTheme.surfaceContainerLow
            idleBorderColor: ValoraTheme.borderFaint
            clip: true
            showStateRail: false

            ColumnLayout {
                id: sliderStack
                anchors {
                    left: parent.left
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                    leftMargin: ValoraTheme.spacingSmall
                    rightMargin: ValoraTheme.spacingSmall
                }
                spacing: Math.max(1, ValoraTheme.spacingTiny - 1)

                ControlSlider {
                    Layout.fillWidth: true
                    visible: ValoraConfig.quickSliderBrightness
                    icon: ValoraDisplay.gamma === 100 ? "brightness_medium" : "wb_twilight"
                    title: ValoraDisplay.gamma === 100 ? qsTr("Brightness") : qsTr("Gamma")
                    displayText: ValoraDisplay.gamma === 100
                        ? Math.round((root.brightnessMonitor?.brightness ?? 0.5) * 100) + "%"
                        : Math.round(ValoraDisplay.gamma) + "%"
                    contextText: root.brightnessMonitor?.name ?? ""
                    liveValue: root.brightnessValue
                    onValueChangedByUser: value => ValoraDisplay.setComposite(root.screen, value)
                }

                ControlSlider {
                    Layout.fillWidth: true
                    visible: ValoraConfig.quickSliderVolume
                    icon: ValoraAudio.muted ? "volume_off" : "volume_up"
                    iconEnabled: true
                    title: qsTr("Volume")
                    displayText: Math.round(ValoraAudio.volume * 100) + "%"
                    contextText: ValoraAudio.sinkName
                    liveValue: ValoraAudio.volume
                    pickerEnabled: true
                    pickerActive: root.pickerMode === "output"
                    onValueChangedByUser: value => ValoraAudio.setVolume(value)
                    onIconTriggered: ValoraAudio.toggleMute()
                    onPickerTriggered: root.togglePicker("output")
                }

                ControlSlider {
                    Layout.fillWidth: true
                    visible: ValoraConfig.quickSliderMic
                    icon: ValoraAudio.microphoneMuted ? "mic_off" : "mic"
                    iconEnabled: true
                    title: qsTr("Microphone")
                    displayText: Math.round(ValoraAudio.microphoneVolume * 100) + "%"
                    contextText: ValoraAudio.sourceName
                    liveValue: ValoraAudio.microphoneVolume
                    pickerEnabled: true
                    pickerActive: root.pickerMode === "input"
                    onValueChangedByUser: value => ValoraAudio.setMicrophoneVolume(value)
                    onIconTriggered: ValoraAudio.toggleMicrophoneMute()
                    onPickerTriggered: root.togglePicker("input")
                }
            }
        }

        GridLayout {
            id: toggleGrid
            visible: !root.pickerOpen
            Layout.fillWidth: true
            readonly property bool detailedDrawer: root.drawer && root.showTileLabels && root.width >= 368
            columns: root.drawer ? (detailedDrawer ? 2 : Math.max(1, Math.min(root.tileLayout.length, Math.floor((root.width + columnSpacing) / (58 + columnSpacing))))) : Math.min(Math.max(1, root.tileColumns), Math.max(1, Math.floor((root.width + columnSpacing) / (184 + columnSpacing))))
            columnSpacing: ValoraTheme.spacingSmall
            rowSpacing: ValoraTheme.spacingSmall

            Repeater {
                model: root.tileLayout

                delegate: ValoraQuickControlTile {
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.minimumWidth: 0
                    iconOnly: root.drawer && !toggleGrid.detailedDrawer
                    tileId: String(modelData)
                    pickerMode: root.pickerMode
                    onPickerRequested: mode => root.togglePicker(mode)
                }
            }
        }

        ValoraDevicePicker {
            Layout.fillWidth: true
            Layout.preferredHeight: implicitHeight
            mode: root.pickerMode
            onPasswordRequested: root.passwordRequested()
            onModeRequested: mode => root.pickerMode = mode
            onCloseRequested: root.pickerMode = ""
        }
    }

    component ControlSlider: ValoraSurface {
        id: control

        required property string icon
        required property string title
        property string displayText: ""
        property string contextText: ""
        property real liveValue: 0
        property bool iconEnabled: false
        property bool pickerEnabled: false
        property bool pickerActive: false
        signal valueChangedByUser(real value)
        signal iconTriggered()
        signal pickerTriggered()

        readonly property real clampedLiveValue: Math.max(0, Math.min(1, Number(liveValue) || 0))
        readonly property bool rowHovered: valueSlider.hovered
            || (control.iconEnabled && (iconButton.hovered || iconButton.activeFocus))
            || (control.pickerEnabled && pickerButton.hovered)

        Controls.ToolTip.visible: root.drawer && (control.rowHovered || valueSlider.activeFocus)
        Controls.ToolTip.text: control.title + " · " + control.displayText
        implicitHeight: root.drawer ? 32 : 42
        surfaceRadius: ValoraTheme.radius
        transparentIdle: true
        showSheen: false
        showInnerRim: false
        hovered: control.rowHovered && !control.pickerActive
        active: control.pickerActive
        hoverColor: ValoraTheme.surfaceHover
        activeColor: ValoraTheme.accentSoft
        hoverBorderColor: "transparent"
        activeBorderColor: "transparent"
        showStateRail: false
        stateRailWidth: 2
        stateRailLength: 22
        stateRailOpacity: 0.82

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: ValoraTheme.spacingSmall
            anchors.rightMargin: ValoraTheme.spacingSmall
            spacing: ValoraTheme.spacingSmall + 1

            Item {
                Layout.preferredWidth: 30
                Layout.preferredHeight: 30
                Layout.alignment: Qt.AlignVCenter

                ValoraIcon {
                    visible: !control.iconEnabled
                    anchors.centerIn: parent
                    text: control.icon
                    iconSize: 16
                    color: ValoraTheme.textMuted
                }

                ValoraIconButton {
                    id: iconButton
                    visible: control.iconEnabled
                    anchors.centerIn: parent
                    buttonSize: 30
                    iconSize: 15
                    icon: control.icon
                    emphasized: control.rowHovered && !control.pickerActive
                    transparentIdle: true
                    showSheen: false
                    hoverScale: 1
                    pressedScale: 1
                    onClicked: control.iconTriggered()
                }
            }

            ColumnLayout {
                visible: !root.drawer
                Layout.preferredWidth: control.width < 340 ? 100 : 128
                Layout.alignment: Qt.AlignVCenter
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    spacing: ValoraTheme.spacingSmall

                    Text {
                        Layout.fillWidth: true
                        text: control.title
                        color: control.pickerActive ? ValoraTheme.accent : ValoraTheme.textMuted
                        font.pixelSize: ValoraTheme.typeMicro
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }

                    Text {
                        text: control.displayText
                        color: control.rowHovered || control.pickerActive ? ValoraTheme.text : ValoraTheme.textFaint
                        font.pixelSize: ValoraTheme.typeCaption
                        font.weight: Font.DemiBold
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: control.contextText.length > 0
                    text: control.contextText
                    color: ValoraTheme.textFaint
                    font.pixelSize: ValoraTheme.typeCaption
                    elide: Text.ElideRight
                }
            }

            ValoraSlider {
                id: valueSlider
                Layout.fillWidth: true
                Layout.minimumWidth: Math.min(118, Math.max(48, control.width - 236))
                Layout.preferredHeight: 24
                from: 0
                to: 1
                stepSize: 0.01
                trackHeight: root.drawer ? 16 : 7
                value: control.clampedLiveValue
                showHandle: control.rowHovered || activeFocus || control.pickerActive
                onMoved: value => control.valueChangedByUser(value)
            }

            ValoraIconButton {
                id: pickerButton
                visible: control.pickerEnabled
                Layout.preferredWidth: control.pickerEnabled ? 28 : 0
                Layout.preferredHeight: 28
                buttonSize: 28
                iconSize: 12
                icon: "expand_more"
                emphasized: control.pickerActive
                transparentIdle: true
                showSheen: false
                rotation: pickerButton.transformMotionAllowed && control.pickerActive ? 180 : 0
                onClicked: control.pickerTriggered()

                Behavior on rotation {
                    enabled: pickerButton.transformMotionAllowed
                    NumberAnimation { duration: ValoraMotion.micro; easing.type: ValoraMotion.easeStandard }
                }
            }
        }
    }
}
