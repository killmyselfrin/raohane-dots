pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

import qs.modules.raohane.config
import qs.modules.raohane.services

Scope {
    id: root

    readonly property var activeLayout: RaohaneBarModuleRegistry.sanitizeLayout(
        RaohaneConfig.barVerticalModuleLayout,
        "vertical"
    )
    readonly property bool showDateConfigured: RaohaneConfig.barShowDate

    function togglePrimarySurface(surfaceId: string): void {
        RaohaneState.togglePrimary(surfaceId)
    }

    function toggleTransientSurface(surfaceId: string): void {
        RaohaneState.toggleSurface(surfaceId)
    }

    Variants {
        model: RaohaneBarModuleRegistry.selectBarScreens(
            Quickshell.screens,
            RaohaneConfig.barScreenList,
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
            readonly property bool autoHide: RaohaneConfig.barAutoHide
            readonly property bool mustShow: !autoHide || hoverRegion.containsMouse || superShow
            readonly property var hyprMonitor: Hyprland.monitorFor(barWindow.screen)
            readonly property bool monitorHasFullscreen: hyprMonitor?.activeWorkspace?.hasFullscreen ?? false
            readonly property bool monitorHasSpecialOpen: (hyprMonitor?.lastIpcObject?.specialWorkspace?.name ?? "") !== ""
            readonly property bool effectiveFullscreen: monitorHasFullscreen && !monitorHasSpecialOpen
            readonly property bool fullscreenSuppressed: effectiveFullscreen && !superShow
            readonly property bool contentShown: !fullscreenSuppressed && mustShow
            readonly property string surfaceStyle: RaohaneConfig.barSurfaceStyle
            readonly property string groupStyle: RaohaneConfig.barGroupStyle
            readonly property int barThickness: Math.max(48, Math.min(82, RaohaneConfig.barHeight + 18))
            readonly property int edgeOffset: surfaceStyle === "hug" || surfaceStyle === "panel"
                ? 0
                : Math.max(0, Math.min(16, Math.round(RaohaneConfig.barEdgeMargin / 3)))
            readonly property int outerGap: edgeOffset
            readonly property int surfaceRadius: surfaceStyle === "hug"
                ? Math.min(10, Math.max(0, Math.round(RaohaneConfig.barRadius)))
                : Math.max(0, Math.min(Math.round(RaohaneConfig.barRadius), Math.floor(barThickness / 2)))
            readonly property int moduleSpacing: Math.max(0, Math.round(RaohaneConfig.barModuleSpacing))
            readonly property int effectiveModuleSpacing: groupStyle === "segmented" ? 1 : moduleSpacing
            readonly property int contentPadding: Math.max(2, Math.round(RaohaneConfig.barHorizontalPadding))
            readonly property bool surfaceVisible: RaohaneConfig.barShowBackground
                && groupStyle === "pills"
            readonly property bool surfaceMotionAllowed: RaohaneMotion.transformMotionEnabled
                && !RaohanePerformance.gameModeActive

            RaohaneBarFlow {
                id: barFlow
                onScreen: barWindow.contentShown && barWindow.visible && barWindow.surfaceVisible
            }

            // Keep the layer-shell surface alive across fullscreen transitions,
            // matching the horizontal bar. The zero-sized input mask makes the
            // transparent resident surface click-through while a game is fullscreen.
            visible: RaohaneState.barOpen && !RaohaneState.screenLocked
            mask: Region {
                width: barWindow.fullscreenSuppressed ? 0 : barWindow.width
                height: barWindow.fullscreenSuppressed ? 0 : barWindow.height
            }
            exclusiveZone: fullscreenSuppressed
                ? 0
                : (autoHide && (!mustShow || !RaohaneConfig.barAutoHidePushWindows))
                    ? 0
                    : implicitWidth

            anchors {
                top: true
                bottom: true
                left: !RaohaneConfig.barRight
                right: RaohaneConfig.barRight
            }

            WlrLayershell.namespace: "quickshell:raohane-vertical-bar"
            WlrLayershell.layer: (monitorHasFullscreen && (monitorHasSpecialOpen || superShow))
                ? WlrLayer.Overlay
                : WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            Timer {
                id: superRevealTimer
                interval: RaohaneConfig.barShowOnSuperDelay
                repeat: false
                onTriggered: barWindow.superShow = true
            }

            Connections {
                target: RaohaneState

                function onSuperDownChanged(): void {
                    if (!RaohaneConfig.barShowOnSuper)
                        return
                    if (RaohaneState.superDown) {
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
                        return RaohaneConfig.barRight
                            ? parent.width - width - barWindow.edgeOffset
                            : barWindow.edgeOffset
                    return RaohaneConfig.barRight ? parent.width + 3 : -width - 3
                }

                Behavior on x {
                    enabled: barWindow.surfaceMotionAllowed
                    NumberAnimation {
                        duration: RaohaneMotion.standard
                        easing.type: RaohaneMotion.easeEmphasized
                    }
                }

                RaohaneSurface {
                    id: verticalSurface
                    anchors {
                        fill: parent
                        topMargin: 8
                        bottomMargin: 8
                    }
                    surfaceRadius: barWindow.surfaceRadius
                    opacity: RaohaneConfig.barOpacity
                    raised: RaohaneConfig.barShadow
                    transparentIdle: !barWindow.surfaceVisible || barFlow.enabled
                    showInnerRim: !barFlow.enabled
                    showSheen: false
                    border.color: barWindow.surfaceVisible ? RaohaneTheme.borderStrong : "transparent"

                    RaohaneBarChromaticWash {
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

                                delegate: RaohaneBarModule {
                                    required property var modelData

                                    moduleId: String(modelData)
                                    orientation: "vertical"
                                    screen: barWindow.screen
                                    parentWindow: barWindow
                                    hostActive: barWindow.visible && !barWindow.fullscreenSuppressed
                                    showDate: root.showDateConfigured
                                    groupStyle: barWindow.groupStyle
                                    showBackground: RaohaneConfig.barShowBackground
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

                                delegate: RaohaneBarModule {
                                    required property var modelData

                                    moduleId: String(modelData)
                                    orientation: "vertical"
                                    screen: barWindow.screen
                                    parentWindow: barWindow
                                    hostActive: barWindow.visible && !barWindow.fullscreenSuppressed
                                    showDate: root.showDateConfigured
                                    groupStyle: barWindow.groupStyle
                                    showBackground: RaohaneConfig.barShowBackground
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
                                y: RaohaneState.radioPanelOpen && RaohaneState.radioPanelOutput === barWindow.screen?.name
                                    ? -Math.min(36, lowerGap.height) : 0
                                Behavior on y {
                                    enabled: barWindow.surfaceMotionAllowed
                                    NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
                                }
                            }
                            spacing: barWindow.effectiveModuleSpacing

                            Repeater {
                                model: root.activeLayout.right

                                delegate: RaohaneBarModule {
                                    required property var modelData

                                    moduleId: String(modelData)
                                    orientation: "vertical"
                                    screen: barWindow.screen
                                    parentWindow: barWindow
                                    hostActive: barWindow.visible && !barWindow.fullscreenSuppressed
                                    showDate: root.showDateConfigured
                                    groupStyle: barWindow.groupStyle
                                    showBackground: RaohaneConfig.barShowBackground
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
        function toggle(): void { RaohaneState.barOpen = !RaohaneState.barOpen }
        function open(): void { RaohaneState.barOpen = true }
        function close(): void { RaohaneState.barOpen = false }
        function mode(): string { return "vertical" }
    }

    CompositorGlobalShortcut {
        name: "barToggle"
        description: "Toggles the Raohane bar"
        onPressed: RaohaneState.barOpen = !RaohaneState.barOpen
    }
}
