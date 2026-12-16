pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

import qs.modules.valora.config
import qs.modules.valora.services

Scope {
    id: root

    readonly property var activeLayout: ValoraBarModuleRegistry.sanitizeLayout(
        ValoraConfig.barVerticalModuleLayout,
        "vertical"
    )
    readonly property bool showDateConfigured: ValoraConfig.barShowDate

    function togglePrimarySurface(surfaceId: string): void {
        ValoraState.togglePrimary(surfaceId)
    }

    function toggleTransientSurface(surfaceId: string): void {
        ValoraState.toggleSurface(surfaceId)
    }

    Variants {
        model: ValoraBarModuleRegistry.selectBarScreens(
            Quickshell.screens,
            ValoraConfig.barScreenList,
            Hyprland.focusedMonitor?.name ?? ""
        )

        PanelWindow {
            id: barWindow
            required property ShellScreen modelData

            screen: modelData
            implicitWidth: barWindow.barThickness + barWindow.outerGap
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore

            property bool superShow: false
            readonly property bool autoHide: ValoraConfig.barAutoHide
            readonly property bool mustShow: !autoHide || hoverRegion.containsMouse || superShow
            readonly property var hyprMonitor: Hyprland.monitorFor(barWindow.screen)
            readonly property bool monitorHasFullscreen: hyprMonitor?.activeWorkspace?.hasFullscreen ?? false
            readonly property bool monitorHasSpecialOpen: (hyprMonitor?.lastIpcObject?.specialWorkspace?.name ?? "") !== ""
            readonly property bool effectiveFullscreen: monitorHasFullscreen && !monitorHasSpecialOpen
            readonly property bool fullscreenSuppressed: effectiveFullscreen && !superShow
            readonly property bool contentShown: !fullscreenSuppressed && mustShow
            readonly property string surfaceStyle: ValoraConfig.barSurfaceStyle
            readonly property string groupStyle: ValoraConfig.barGroupStyle
            readonly property int barThickness: Math.max(48, Math.min(82, ValoraConfig.barHeight + 18))
            readonly property int edgeOffset: surfaceStyle === "hug" || surfaceStyle === "panel"
                ? 0
                : Math.max(0, Math.min(16, Math.round(ValoraConfig.barEdgeMargin / 3)))
            readonly property int outerGap: edgeOffset
            readonly property int surfaceRadius: surfaceStyle === "hug"
                ? Math.min(10, Math.max(0, Math.round(ValoraConfig.barRadius)))
                : Math.max(0, Math.min(Math.round(ValoraConfig.barRadius), Math.floor(barThickness / 2)))
            readonly property int moduleSpacing: Math.max(0, Math.round(ValoraConfig.barModuleSpacing))
            readonly property int effectiveModuleSpacing: groupStyle === "segmented" ? 1 : moduleSpacing
            readonly property int contentPadding: Math.max(2, Math.round(ValoraConfig.barHorizontalPadding))
            readonly property bool surfaceVisible: ValoraConfig.barShowBackground
                && groupStyle === "pills"
            readonly property bool surfaceMotionAllowed: ValoraMotion.transformMotionEnabled
                && !ValoraPerformance.gameModeActive

            ValoraBarFlow {
                id: barFlow
                onScreen: barWindow.contentShown && barWindow.visible && barWindow.surfaceVisible
            }

            // Keep the layer-shell surface alive across fullscreen transitions,
            // matching the horizontal bar. The zero-sized input mask makes the
            // transparent resident surface click-through while a game is fullscreen.
            visible: ValoraState.barOpen && !ValoraState.screenLocked
            mask: Region {
                width: barWindow.fullscreenSuppressed ? 0 : barWindow.width
                height: barWindow.fullscreenSuppressed ? 0 : barWindow.height
            }
            exclusiveZone: fullscreenSuppressed
                ? 0
                : (autoHide && (!mustShow || !ValoraConfig.barAutoHidePushWindows))
                    ? 0
                    : implicitWidth

            anchors {
                top: true
                bottom: true
                left: !ValoraConfig.barRight
                right: ValoraConfig.barRight
            }

            WlrLayershell.namespace: "quickshell:valora-vertical-bar"
            WlrLayershell.layer: (monitorHasFullscreen && (monitorHasSpecialOpen || superShow))
                ? WlrLayer.Overlay
                : WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            Timer {
                id: superRevealTimer
                interval: ValoraConfig.barShowOnSuperDelay
                repeat: false
                onTriggered: barWindow.superShow = true
            }

            Connections {
                target: ValoraState

                function onSuperDownChanged(): void {
                    if (!ValoraConfig.barShowOnSuper)
                        return
                    if (ValoraState.superDown) {
                        superRevealTimer.restart()
                    } else {
                        superRevealTimer.stop()
                        barWindow.superShow = false
                    }
                }
            }

            MouseArea {
                id: hoverRegion
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
            }

            Item {
                id: barContent
                width: barWindow.barThickness
                height: parent.height
                x: {
                    if (barWindow.contentShown)
                        return ValoraConfig.barRight
                            ? parent.width - width - barWindow.edgeOffset
                            : barWindow.edgeOffset
                    return ValoraConfig.barRight ? parent.width + 3 : -width - 3
                }

                Behavior on x {
                    enabled: barWindow.surfaceMotionAllowed
                    NumberAnimation {
                        duration: ValoraMotion.standard
                        easing.type: ValoraMotion.easeEmphasized
                    }
                }

                ValoraSurface {
                    id: verticalSurface
                    anchors {
                        fill: parent
                        topMargin: 8
                        bottomMargin: 8
                    }
                    surfaceRadius: barWindow.surfaceRadius
                    opacity: ValoraConfig.barOpacity
                    raised: ValoraConfig.barShadow
                    transparentIdle: !barWindow.surfaceVisible || barFlow.enabled
                    showInnerRim: !barFlow.enabled
                    showSheen: false
                    border.color: barWindow.surfaceVisible ? ValoraTheme.borderStrong : "transparent"

                    ValoraBarChromaticWash {
                        visible: barWindow.surfaceVisible && barFlow.enabled
                        vertical: true
                        flow: barFlow
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: barWindow.contentPadding
                        spacing: barWindow.effectiveModuleSpacing

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: barWindow.effectiveModuleSpacing

                            Repeater {
                                model: root.activeLayout.left

                                delegate: ValoraBarModule {
                                    required property var modelData

                                    moduleId: String(modelData)
                                    orientation: "vertical"
                                    screen: barWindow.screen
                                    parentWindow: barWindow
                                    hostActive: barWindow.visible && !barWindow.fullscreenSuppressed
                                    showDate: root.showDateConfigured
                                    groupStyle: barWindow.groupStyle
                                    showBackground: ValoraConfig.barShowBackground
                                    primaryAction: root.togglePrimarySurface
                                    transientAction: root.toggleTransientSurface
                                    Layout.alignment: Qt.AlignHCenter
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: barWindow.effectiveModuleSpacing

                            Repeater {
                                model: root.activeLayout.center

                                delegate: ValoraBarModule {
                                    required property var modelData

                                    moduleId: String(modelData)
                                    orientation: "vertical"
                                    screen: barWindow.screen
                                    parentWindow: barWindow
                                    hostActive: barWindow.visible && !barWindow.fullscreenSuppressed
                                    showDate: root.showDateConfigured
                                    groupStyle: barWindow.groupStyle
                                    showBackground: ValoraConfig.barShowBackground
                                    primaryAction: root.togglePrimarySurface
                                    transientAction: root.toggleTransientSurface
                                    Layout.alignment: Qt.AlignHCenter
                                }
                            }
                        }

                        Item { id: lowerGap; Layout.fillHeight: true }

                        ColumnLayout {
                            Layout.fillWidth: true
                            transform: Translate {
                                y: ValoraState.radioPanelOpen && ValoraState.radioPanelOutput === barWindow.screen?.name
                                    ? -Math.min(36, lowerGap.height) : 0
                                Behavior on y {
                                    enabled: barWindow.surfaceMotionAllowed
                                    NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
                                }
                            }
                            spacing: barWindow.effectiveModuleSpacing

                            Repeater {
                                model: root.activeLayout.right

                                delegate: ValoraBarModule {
                                    required property var modelData

                                    moduleId: String(modelData)
                                    orientation: "vertical"
                                    screen: barWindow.screen
                                    parentWindow: barWindow
                                    hostActive: barWindow.visible && !barWindow.fullscreenSuppressed
                                    showDate: root.showDateConfigured
                                    groupStyle: barWindow.groupStyle
                                    showBackground: ValoraConfig.barShowBackground
                                    primaryAction: root.togglePrimarySurface
                                    transientAction: root.toggleTransientSurface
                                    Layout.alignment: Qt.AlignHCenter
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "bar"
        function toggle(): void { ValoraState.barOpen = !ValoraState.barOpen }
        function open(): void { ValoraState.barOpen = true }
        function close(): void { ValoraState.barOpen = false }
        function mode(): string { return "vertical" }
    }

    CompositorGlobalShortcut {
        name: "barToggle"
        description: "Toggles the Valora bar"
        onPressed: ValoraState.barOpen = !ValoraState.barOpen
    }
}
