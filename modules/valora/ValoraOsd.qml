import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

import qs.modules.valora.config
import qs.modules.valora.services

Scope {
    id: root

    property string currentIndicator: "volume"
    readonly property var focusedScreen: Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]
    readonly property var focusedHyprMonitor: Hyprland.monitorFor(root.focusedScreen)
    readonly property bool focusedFullscreen: focusedHyprMonitor?.activeWorkspace?.hasFullscreen ?? false
    readonly property bool focusedSpecialOpen: (focusedHyprMonitor?.lastIpcObject?.specialWorkspace?.name ?? "") !== ""
    readonly property bool barSuppressedByFullscreen: root.focusedFullscreen && !root.focusedSpecialOpen
    readonly property var horizontalBarLayout: ValoraBarModuleRegistry.sanitizeLayout(
        ValoraConfig.barModuleLayout,
        "horizontal"
    )
    readonly property bool contextModuleConfigured: root.horizontalBarLayout.left.includes("context")
        || root.horizontalBarLayout.center.includes("context")
        || root.horizontalBarLayout.right.includes("context")
    readonly property var brightnessMonitor: ValoraDisplay.getMonitorForScreen(focusedScreen)
    readonly property bool contextFeedbackAvailable: ValoraConfig.contextIslandEnabled
        && root.contextModuleConfigured
        && ValoraState.barOpen
        && !ValoraConfig.barVertical
        && !ValoraState.screenLocked
        && !root.barSuppressedByFullscreen

    readonly property real value: {
        if (currentIndicator === "brightness")
            return Math.max(0, Math.min(1, brightnessMonitor?.brightness ?? 0.5))
        if (currentIndicator === "gamma") {
            const lower = ValoraDisplay.gammaLowerLimit / 100
            const current = ValoraDisplay.gamma / 100
            if (lower >= 1)
                return current
            return Math.max(0, Math.min(1, (current - lower) / (1 - lower)))
        }
        return Math.max(0, Math.min(1, ValoraAudio.volume))
    }

    readonly property string icon: currentIndicator === "brightness"
        ? (ValoraDisplay.temperatureActive ? "routine" : "light_mode")
        : currentIndicator === "gamma"
            ? "wb_twilight"
            : (ValoraAudio.muted ? "volume_off" : "volume_up")

    readonly property string label: currentIndicator === "brightness"
        ? qsTr("Brightness")
        : currentIndicator === "gamma"
            ? qsTr("Gamma")
            : qsTr("Volume")

    readonly property int percent: currentIndicator === "gamma"
        ? Math.round(ValoraDisplay.gamma)
        : Math.round(value * 100)

    function trigger(indicator: string): void {
        if (indicator === "volume" && root.contextFeedbackAvailable) {
            ValoraState.osdOpen = false
            hideTimer.stop()
            return
        }
        currentIndicator = indicator
        ValoraState.osdOpen = true
        hideTimer.restart()
    }

    Timer {
        id: hideTimer
        interval: ValoraConfig.osdTimeout
        repeat: false
        onTriggered: ValoraState.osdOpen = false
    }

    Connections {
        target: ValoraDisplay
        function onBrightnessChanged(): void { root.trigger("brightness") }
        function onGammaChanged(): void { root.trigger("gamma") }
    }

    Connections {
        target: ValoraAudio
        function onVolumeChanged(): void {
            if (ValoraAudio.ready)
                root.trigger("volume")
        }
        function onMutedChanged(): void {
            if (ValoraAudio.ready)
                root.trigger("volume")
        }
    }

    Loader {
        active: ValoraState.osdOpen

        sourceComponent: PanelWindow {
            id: panelWindow

            screen: root.focusedScreen
            visible: true
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0
            implicitWidth: 304
            implicitHeight: 66

            WlrLayershell.namespace: "quickshell:valora-osd"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            anchors {
                top: !ValoraConfig.barBottom
                bottom: ValoraConfig.barBottom
            }

            margins {
                top: ValoraTheme.barHeight + 2 * ValoraTheme.panelPadding
                bottom: ValoraTheme.barHeight + 2 * ValoraTheme.panelPadding
            }

            mask: Region { item: card }

            ValoraSurface {
                id: card
                property bool entered: false

                width: 276
                height: 54
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: !ValoraConfig.barBottom ? parent.top : undefined
                anchors.bottom: ValoraConfig.barBottom ? parent.bottom : undefined
                surfaceRadius: ValoraTheme.radiusLarge
                raised: true
                showSheen: false
                idleBorderColor: ValoraTheme.borderStrong
                showStateRail: true
                stateRailColor: ValoraTheme.accent
                stateRailOpacity: 0.90
                stateRailWidth: 3
                stateRailLength: 36
                opacity: entered ? 1 : 0

                transform: Translate {
                    id: cardTranslate
                    y: card.entered ? 0 : (ValoraConfig.barBottom ? 5 : -5)

                    Behavior on y {
                        NumberAnimation {
                            duration: ValoraMotion.standard
                            easing.type: ValoraMotion.easeEmphasized
                        }
                    }
                }

                Component.onCompleted: entered = true

                Behavior on opacity {
                    NumberAnimation {
                        duration: ValoraMotion.standard
                        easing.type: ValoraMotion.easeStandard
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton
                    onEntered: ValoraState.osdOpen = false
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: ValoraTheme.panelPadding + 1
                    anchors.rightMargin: ValoraTheme.panelPadding + 1
                    spacing: ValoraTheme.spacing + 1

                    ValoraSurface {
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        surfaceRadius: ValoraTheme.radius
                        raised: false
                        active: true
                        showSheen: false
                        showInnerRim: false

                        ValoraIcon {
                            anchors.centerIn: parent
                            text: root.icon
                            iconSize: 18
                            fill: 1
                            symbolWeight: 540
                            color: root.currentIndicator === "volume" && ValoraAudio.muted
                                ? ValoraTheme.textFaint
                                : ValoraTheme.accent
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: ValoraTheme.spacingTiny + 1

                        RowLayout {
                            Layout.fillWidth: true

                            Text {
                                text: root.label
                                color: ValoraTheme.text
                                font.pixelSize: 8
                                font.weight: Font.DemiBold
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                text: root.percent + "%"
                                color: ValoraTheme.textMuted
                                font.pixelSize: 8
                                font.weight: Font.DemiBold
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 4
                            radius: 2
                            color: ValoraTheme.surfaceDeep
                            border.width: 1
                            border.color: ValoraTheme.borderFaint

                            Rectangle {
                                width: parent.width * root.value
                                height: parent.height
                                radius: parent.radius
                                color: ValoraTheme.accent

                                Behavior on width {
                                    NumberAnimation {
                                        duration: ValoraMotion.micro
                                        easing.type: ValoraMotion.easeStandard
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "osdVolume"
        function trigger(): void { root.trigger("volume") }
        function hide(): void { ValoraState.osdOpen = false }
        function toggle(): void { ValoraState.osdOpen = !ValoraState.osdOpen }
    }

    GlobalShortcut {
        name: "osdVolumeTrigger"
        description: "Triggers Valora volume OSD"
        onPressed: root.trigger("volume")
    }

    GlobalShortcut {
        name: "osdVolumeHide"
        description: "Hides Valora OSD"
        onPressed: ValoraState.osdOpen = false
    }
}
