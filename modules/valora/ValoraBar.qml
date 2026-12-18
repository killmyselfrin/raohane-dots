pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQml
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

import qs.modules.valora.config
import qs.modules.valora.services
import "ValoraPanelPlacement.js" as Placement

Scope {
    id: root

    readonly property var focusedScreen: Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]
    readonly property var activeLayout: ValoraBarModuleRegistry.sanitizeLayout(
        ValoraConfig.barModuleLayout,
        "horizontal"
    )
    readonly property bool showDateConfigured: ValoraConfig.barShowDate
    readonly property bool contextConfigured: root.activeLayout.left.includes("context")
        || root.activeLayout.center.includes("context")
        || root.activeLayout.right.includes("context")

    function styleValue(key: string, fallback): var {
        const style = ValoraConfig.style
        if (!style || !Object.prototype.hasOwnProperty.call(style, key))
            return fallback
        return style[key]
    }

    function togglePrimarySurface(surfaceId: string): void {
        if (surfaceId === "controlCenter") {
            ValoraState.togglePrimary("controlCenter")
            return
        }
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
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            implicitHeight: dockGeometry.baseHeight + (canDockLauncher ? dockGeometry.launcherStretch : 0)

            property bool superShow: false
            readonly property bool autoHide: ValoraConfig.barAutoHide
            readonly property bool contextAttention: root.contextConfigured
                && (ValoraContext.mode === "event"
                    || ValoraContext.mode === "recording"
                    || ValoraContext.mode === "privacy")
            readonly property bool normalReveal: !autoHide || hoverRegion.containsMouse || superShow || contextAttention
            readonly property bool mustShow: normalReveal || launcherDockActive
            readonly property var hyprMonitor: Hyprland.monitorFor(barWindow.screen)
            readonly property bool monitorHasFullscreen: hyprMonitor?.activeWorkspace?.hasFullscreen ?? false
            readonly property bool monitorHasSpecialOpen: (hyprMonitor?.lastIpcObject?.specialWorkspace?.name ?? "") !== ""
            readonly property bool effectiveFullscreen: monitorHasFullscreen && !monitorHasSpecialOpen
            readonly property bool fullscreenSuppressed: effectiveFullscreen && !superShow
            readonly property bool contentShown: !fullscreenSuppressed && mustShow
            readonly property real podScale: Number(root.styleValue("barScale", 1.0))
            readonly property var dockGeometry: Placement.horizontalBar(ValoraConfig.barHeight, podScale, surfaceStyle)
            readonly property int podHeight: dockGeometry.podHeight
            readonly property bool canDockLauncher: Placement.launcherCanDock(ValoraConfig.barVertical,
                ValoraConfig.barBottom, surfaceStyle, ValoraConfig.barStylePreset,
                ValoraConfig.barShowBackground, root.activeLayout.center)
            readonly property bool launcherDockActive: canDockLauncher && ValoraState.launcherOpen
                && barWindow.screen?.name === root.focusedScreen?.name && !effectiveFullscreen
            readonly property string surfaceStyle: ValoraConfig.barSurfaceStyle
            readonly property string groupStyle: ValoraConfig.barGroupStyle
            readonly property bool cinematicPreset: ValoraConfig.barStylePreset === "cinematic"
            readonly property bool haloPreset: ValoraConfig.barStylePreset === "halo" || ValoraConfig.barStylePreset === "orbit"
            readonly property bool compactPreset: ValoraConfig.barStylePreset === "compact"
            readonly property bool islandsPreset: ValoraConfig.barStylePreset === "islands"
            readonly property bool panelPreset: surfaceStyle === "panel"
            // Geometry is independent of the look: all presets use the same
            // collision-proof zones, while Halo/Cinematic/Float have their
            // own maximum content widths for an intentional silhouette.
            readonly property real contentWidthLimit: ValoraConfig.barStylePreset === "mosaic" ? barWindow.width
                : ValoraConfig.barStylePreset === "orbit" ? 1040 : haloPreset ? 1240
                : cinematicPreset ? 1360
                : compactPreset ? 1200
                : islandsPreset ? 1320
                : panelPreset || surfaceStyle === "hug" ? barWindow.width
                : 1400
            readonly property bool compactWidth: barContent.width < 960
            readonly property bool narrowWidth: barContent.width < 770
            readonly property bool ultraNarrow: barContent.width < 590
            readonly property string moduleDensity: ultraNarrow ? "icon"
                : (haloPreset || compactPreset || compactWidth) ? "compact" : "full"
            readonly property bool clockCompact: compactPreset || narrowWidth
            readonly property real centerWidthLimit: Math.max(48,
                Math.min(barContent.width * (ultraNarrow ? 0.36 : narrowWidth ? 0.38 : 0.39),
                    haloPreset ? 405 : compactPreset ? 320 : 460))
            readonly property int edgeMargin: Math.max(0, Math.round(ValoraConfig.barEdgeMargin * ValoraTheme.densityScale))
            readonly property int effectiveEdgeMargin: surfaceStyle === "hug" || surfaceStyle === "panel" ? 0 : edgeMargin
            readonly property int outerGap: dockGeometry.outerGap
            readonly property int podRadius: Math.max(0, Math.min(Math.round(ValoraConfig.barRadius), Math.floor(podHeight / 2)))
            readonly property int effectiveRadius: surfaceStyle === "hug" ? Math.min(10, podRadius) : podRadius
            readonly property int moduleSpacing: Math.max(0, Math.round(ValoraConfig.barModuleSpacing))
            readonly property int effectiveModuleSpacing: narrowWidth ? Math.min(3, moduleSpacing)
                : groupStyle === "segmented" && ValoraConfig.barStylePreset !== "mosaic" ? 1 : moduleSpacing
            readonly property int horizontalPadding: Math.max(2, Math.round(ValoraConfig.barHorizontalPadding))
            readonly property int effectivePadding: ultraNarrow ? 3
                : narrowWidth ? Math.min(6, horizontalPadding) : horizontalPadding
            readonly property int zoneDividerInset: Math.max(6, ValoraTheme.spacingSmall + 2)
            readonly property int zoneDividerHeight: Math.max(12, ValoraTheme.spacingLarge - 1)
            readonly property bool zoneBackgroundVisible: ValoraConfig.barShowBackground
                && !haloPreset
                && surfaceStyle !== "panel"
                && groupStyle === "pills"
            readonly property bool surfaceMotionAllowed: ValoraMotion.transformMotionEnabled
                && !ValoraPerformance.gameModeActive
            readonly property bool chromaticFlowEnabled: barFlow.enabled
            ValoraBarFlow {
                id: barFlow
                onScreen: barWindow.contentShown && barWindow.visible
            }

            // Keep the layer-shell surface alive across fullscreen transitions.
            // Hiding/recreating the window itself could leave the bar missing
            // after games changed fullscreen state. A zero-sized input mask makes
            // the resident transparent surface fully click-through while hidden.
            visible: ValoraState.barOpen && !ValoraState.screenLocked
            mask: Region {
                width: barWindow.fullscreenSuppressed ? 0 : barWindow.width
                height: barWindow.fullscreenSuppressed ? 0 : barWindow.dockGeometry.baseHeight
            }
            exclusiveZone: fullscreenSuppressed
                ? 0
                : (autoHide && (!normalReveal || !ValoraConfig.barAutoHidePushWindows))
                    ? 0
                    : dockGeometry.baseHeight

            WlrLayershell.namespace: "quickshell:valora-bar"
            WlrLayershell.layer: (monitorHasFullscreen && (monitorHasSpecialOpen || superShow))
                ? WlrLayer.Overlay
                : WlrLayer.Top

            anchors {
                top: !ValoraConfig.barBottom
                bottom: ValoraConfig.barBottom
                left: true
                right: true
            }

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
                width: parent.width
                height: barWindow.dockGeometry.baseHeight
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
            }

            Item {
                id: barContent
                readonly property bool radioActive: ValoraState.radioPanelOpen
                    && ValoraState.radioPanelOutput === barWindow.screen?.name
                property real radioShift: radioActive ? Math.min(42, width * 0.035) : 0
                Behavior on radioShift {
                    enabled: barWindow.surfaceMotionAllowed
                    NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
                }
                width: Math.min(parent.width, barWindow.contentWidthLimit)
                anchors.horizontalCenter: parent.horizontalCenter
                height: barWindow.dockGeometry.baseHeight
                // Side zones reserve the complete center footprint plus a
                // real gap. The footprint does not depend on either side's
                // implicit width, so custom layouts cannot create loops.
                readonly property real zoneGap: barWindow.ultraNarrow ? 3
                    : barWindow.narrowWidth ? 5 : barWindow.haloPreset ? 12 : 10
                readonly property real sideInset: barWindow.effectiveEdgeMargin
                    + (barWindow.haloPreset ? 10 : 0)
                readonly property real sideIslandLimit: Math.max(0,
                    (width - centerIsland.width) / 2
                    - sideInset - zoneGap)
                y: {
                    if (barWindow.contentShown)
                        return ValoraConfig.barBottom
                            ? barWindow.height - height - barWindow.outerGap
                            : barWindow.outerGap
                    return ValoraConfig.barBottom ? barWindow.height + 2 : -height - 4
                }

                Behavior on y {
                    enabled: barWindow.surfaceMotionAllowed
                    NumberAnimation {
                        duration: ValoraMotion.standard
                        easing.type: ValoraMotion.easeEmphasized
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    visible: ValoraConfig.barStylePreset === "mosaic" && ValoraConfig.barShowBackground
                        && barWindow.surfaceStyle === "hug" && !barWindow.chromaticFlowEnabled
                    color: ValoraTheme.background
                    opacity: ValoraConfig.barOpacity
                }

                ValoraSurface {
                    id: panelSurface
                    // Halo is one continuous glass surface. Keep the same
                    // native modules and their click targets in three zones;
                    // the previous island/panel presets remain unchanged.
                    visible: ValoraConfig.barShowBackground
                        && (barWindow.surfaceStyle === "panel" || barWindow.haloPreset)
                    anchors {
                        left: parent.left
                        right: parent.right
                        leftMargin: barWindow.haloPreset ? barWindow.effectiveEdgeMargin : 0
                        rightMargin: barWindow.haloPreset ? barWindow.effectiveEdgeMargin : 0
                        verticalCenter: parent.verticalCenter
                    }
                    height: barWindow.podHeight
                    surfaceRadius: barWindow.effectiveRadius
                    opacity: ValoraConfig.barOpacity
                    raised: ValoraConfig.barShadow
                    showSheen: barWindow.haloPreset && !barWindow.chromaticFlowEnabled
                    showInnerRim: barWindow.haloPreset && !barWindow.chromaticFlowEnabled
                    clip: true
                    // A dark muted glass base prevents a red wallpaper from
                    // turning the entire bar into an opaque saturated strip.
                    idleColor: barWindow.chromaticFlowEnabled
                        ? "transparent"
                        : barWindow.haloPreset
                            ? ValoraTheme.backgroundElevated
                            : (ValoraConfig.barShadow ? ValoraTheme.surfaceRaised : ValoraTheme.surface)
                    border.color: barWindow.haloPreset
                        ? ValoraTheme.borderStrong : ValoraTheme.border

                    ValoraBarChromaticWash {
                        visible: barWindow.chromaticFlowEnabled && parent.visible
                            && (!barWindow.panelPreset || parent === panelSurface)
                            && (!barWindow.haloPreset || parent === panelSurface)
                        flow: barFlow
                    }

                    Rectangle {
                        // One restrained highlight, not an animated GPU glow.
                        visible: barWindow.haloPreset && !barWindow.chromaticFlowEnabled
                        anchors.top: parent.top
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.topMargin: 1
                        width: parent.width * 0.32
                        height: 1
                        radius: 1
                        color: ValoraTheme.accent
                        opacity: 0.28
                    }
                }

                // Fine separators are painted only when the three zones
                // have comfortable spacing. No artificial icons, polling or
                // hit-target overlays are added.
                Rectangle {
                    visible: barWindow.haloPreset && barContent.width >= 1100
                        && centerIsland.visible && leftIsland.visible
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: centerIsland.left
                    anchors.rightMargin: barWindow.zoneDividerInset
                    width: 1
                    height: barWindow.zoneDividerHeight
                    radius: 1
                    color: ValoraTheme.borderStrong
                    opacity: 0.52
                }

                Rectangle {
                    visible: barWindow.haloPreset && barContent.width >= 1100
                        && centerIsland.visible && rightIsland.visible
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: centerIsland.right
                    anchors.leftMargin: barWindow.zoneDividerInset
                    width: 1
                    height: barWindow.zoneDividerHeight
                    radius: 1
                    color: ValoraTheme.borderStrong
                    opacity: 0.52
                }

                ValoraSurface {
                    id: leftIsland
                    visible: root.activeLayout.left.length > 0
                    anchors {
                        left: parent.left
                        leftMargin: barContent.sideInset
                        verticalCenter: parent.verticalCenter
                    }
                    width: visible
                        ? Math.min(barContent.sideIslandLimit, Math.max(0, leftRow.implicitWidth + barWindow.effectivePadding * 2))
                        : 0
                    height: visible ? barWindow.podHeight : 0
                    clip: true
                    surfaceRadius: barWindow.effectiveRadius
                    opacity: barWindow.haloPreset ? 1 : Math.max(0.90, ValoraConfig.barOpacity)
                    raised: !barWindow.chromaticFlowEnabled
                        && !barWindow.haloPreset && ValoraConfig.barShadow
                    transparentIdle: barWindow.chromaticFlowEnabled
                        || barWindow.haloPreset || !barWindow.zoneBackgroundVisible
                    showSheen: !barWindow.chromaticFlowEnabled
                        && barWindow.cinematicPreset && ValoraConfig.barShowBackground
                    showInnerRim: !barWindow.chromaticFlowEnabled
                    border.color: barWindow.zoneBackgroundVisible ? ValoraTheme.border : "transparent"

                    ValoraBarChromaticWash {
                        visible: barWindow.chromaticFlowEnabled && parent.visible
                            && (!barWindow.panelPreset || parent === panelSurface)
                            && (!barWindow.haloPreset || parent === panelSurface)
                        flow: barFlow
                    }

                    // One quiet accent line per floating pod, never an extra
                    // bar/process or an independently positioned widget.
                    Rectangle {
                        visible: barWindow.cinematicPreset && ValoraConfig.barShowBackground
                            && !barWindow.chromaticFlowEnabled
                        anchors.top: parent.top
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width * 0.22
                        height: 2
                        radius: 1
                        color: ValoraTheme.accent
                        opacity: 0.36
                    }

                    RowLayout {
                        id: leftRow
                        anchors {
                            fill: parent
                            leftMargin: barWindow.effectivePadding
                            rightMargin: barWindow.effectivePadding
                        }
                        spacing: barWindow.effectiveModuleSpacing

                        Repeater {
                            model: root.activeLayout.left

                            delegate: ValoraBarModule {
                                required property var modelData

                                moduleId: String(modelData)
                                screen: barWindow.screen
                                parentWindow: barWindow
                                hostActive: barWindow.visible && !barWindow.fullscreenSuppressed
                                showDate: root.showDateConfigured
                                densityMode: barWindow.moduleDensity
                                compactClock: barWindow.clockCompact
                                compactWorkspaces: barWindow.compactWidth
                                minimalWorkspaces: barWindow.ultraNarrow
                                canShow: !(barWindow.narrowWidth && moduleId === "tray")
                                    && !(barWindow.ultraNarrow
                                        && (moduleId === "launcher" || moduleId === "system"))
                                groupStyle: barWindow.groupStyle
                                showBackground: ValoraConfig.barShowBackground
                                zoneBackgroundVisible: barWindow.zoneBackgroundVisible
                                primaryAction: root.togglePrimarySurface
                                transientAction: root.toggleTransientSurface
                                Layout.alignment: Qt.AlignVCenter
                            }
                        }
                    }
                }

                ValoraSurface {
                    id: centerIsland
                    visible: root.activeLayout.center.length > 0
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: launcherExtension / 2
                    property real launcherExtension: barWindow.launcherDockActive ? barWindow.dockGeometry.launcherStretch : 0
                    readonly property bool ownsBackdrop: barWindow.zoneBackgroundVisible || launcherExtension > 0

                    Behavior on launcherExtension {
                        enabled: barWindow.surfaceMotionAllowed
                        NumberAnimation { duration: ValoraMotion.standard; easing.type: ValoraMotion.easeStandard }
                    }
                    width: visible
                        ? Math.min(barWindow.centerWidthLimit, Math.max(0, centerRow.implicitWidth + barWindow.effectivePadding * 2))
                        : 0
                    height: visible ? barWindow.podHeight + launcherExtension : 0
                    clip: true
                    surfaceRadius: barWindow.effectiveRadius
                    opacity: barWindow.haloPreset ? 1 : Math.max(0.90, ValoraConfig.barOpacity)
                    raised: !barWindow.chromaticFlowEnabled
                        && !barWindow.haloPreset && ValoraConfig.barShadow
                    transparentIdle: barWindow.chromaticFlowEnabled
                        || barWindow.haloPreset || !ownsBackdrop
                    showSheen: !barWindow.chromaticFlowEnabled
                        && barWindow.cinematicPreset && ValoraConfig.barShowBackground
                    showInnerRim: !barWindow.chromaticFlowEnabled
                    border.color: ownsBackdrop
                        ? (barWindow.cinematicPreset ? ValoraTheme.accentBorder : ValoraTheme.border)
                        : "transparent"

                    ValoraBarChromaticWash {
                        visible: barWindow.chromaticFlowEnabled && parent.visible
                            && (!barWindow.panelPreset || parent === panelSurface)
                            && (!barWindow.haloPreset || parent === panelSurface)
                        flow: barFlow
                    }

                    // One quiet accent line per floating pod, never an extra
                    // bar/process or an independently positioned widget.
                    Rectangle {
                        visible: barWindow.cinematicPreset && ValoraConfig.barShowBackground
                            && !barWindow.chromaticFlowEnabled
                        anchors.top: parent.top
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width * 0.38
                        height: 2
                        radius: 1
                        color: ValoraTheme.accent
                        opacity: 0.85
                    }

                    RowLayout {
                        id: centerRow
                        anchors {
                            fill: parent
                            leftMargin: barWindow.effectivePadding
                            rightMargin: barWindow.effectivePadding
                            bottomMargin: centerIsland.launcherExtension
                        }
                        spacing: barWindow.effectiveModuleSpacing

                        Repeater {
                            model: root.activeLayout.center

                            delegate: ValoraBarModule {
                                required property var modelData

                                moduleId: String(modelData)
                                screen: barWindow.screen
                                parentWindow: barWindow
                                hostActive: barWindow.visible && !barWindow.fullscreenSuppressed
                                showDate: root.showDateConfigured
                                densityMode: barWindow.moduleDensity
                                compactClock: barWindow.clockCompact
                                compactWorkspaces: barWindow.compactWidth
                                minimalWorkspaces: barWindow.ultraNarrow
                                canShow: !(barWindow.narrowWidth && moduleId === "tray")
                                    && !(barWindow.ultraNarrow
                                        && (moduleId === "launcher" || moduleId === "system"))
                                groupStyle: barWindow.groupStyle
                                showBackground: ValoraConfig.barShowBackground
                                zoneBackgroundVisible: centerIsland.ownsBackdrop
                                primaryAction: root.togglePrimarySurface
                                transientAction: root.toggleTransientSurface
                                Layout.alignment: Qt.AlignVCenter
                            }
                        }
                    }
                }

                ValoraSurface {
                    id: rightIsland
                    visible: root.activeLayout.right.length > 0
                    anchors {
                        right: parent.right
                        rightMargin: barContent.sideInset + Math.min(barContent.radioShift, Math.max(0, barContent.sideIslandLimit - rightIsland.width))
                        verticalCenter: parent.verticalCenter
                    }
                    width: visible
                        ? Math.min(barContent.sideIslandLimit, Math.max(0, rightRow.implicitWidth + barWindow.effectivePadding * 2))
                        : 0
                    height: visible ? barWindow.podHeight : 0
                    clip: true
                    surfaceRadius: barWindow.effectiveRadius
                    opacity: barWindow.haloPreset ? 1 : Math.max(0.90, ValoraConfig.barOpacity)
                    raised: !barWindow.chromaticFlowEnabled
                        && !barWindow.haloPreset && ValoraConfig.barShadow
                    transparentIdle: barWindow.chromaticFlowEnabled
                        || barWindow.haloPreset || !barWindow.zoneBackgroundVisible
                    showSheen: !barWindow.chromaticFlowEnabled
                        && barWindow.cinematicPreset && ValoraConfig.barShowBackground
                    showInnerRim: !barWindow.chromaticFlowEnabled
                    border.color: barWindow.zoneBackgroundVisible ? ValoraTheme.border : "transparent"

                    ValoraBarChromaticWash {
                        visible: barWindow.chromaticFlowEnabled && parent.visible
                            && (!barWindow.panelPreset || parent === panelSurface)
                            && (!barWindow.haloPreset || parent === panelSurface)
                        flow: barFlow
                    }

                    // One quiet accent line per floating pod, never an extra
                    // bar/process or an independently positioned widget.
                    Rectangle {
                        visible: barWindow.cinematicPreset && ValoraConfig.barShowBackground
                            && !barWindow.chromaticFlowEnabled
                        anchors.top: parent.top
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width * 0.22
                        height: 2
                        radius: 1
                        color: ValoraTheme.accent
                        opacity: 0.36
                    }

                    RowLayout {
                        id: rightRow
                        // Keep the outer controls inside the clip even with a
                        // long SSID, large fonts or a crowded custom tray.
                        anchors.right: parent.right
                        anchors.rightMargin: barWindow.effectivePadding
                        anchors.verticalCenter: parent.verticalCenter
                        height: parent.height
                        width: implicitWidth
                        transformOrigin: Item.Right
                        scale: Math.min(1, Math.max(0.76, (parent.width - 2 * barWindow.effectivePadding) / Math.max(1, implicitWidth)))
                        spacing: barWindow.effectiveModuleSpacing

                        Repeater {
                            model: root.activeLayout.right

                            delegate: ValoraBarModule {
                                required property var modelData

                                moduleId: String(modelData)
                                screen: barWindow.screen
                                parentWindow: barWindow
                                hostActive: barWindow.visible && !barWindow.fullscreenSuppressed
                                showDate: root.showDateConfigured
                                densityMode: barWindow.moduleDensity
                                compactClock: barWindow.clockCompact
                                compactWorkspaces: barWindow.compactWidth
                                minimalWorkspaces: barWindow.ultraNarrow
                                canShow: !(barWindow.narrowWidth && moduleId === "tray")
                                    && !(barWindow.ultraNarrow
                                        && (moduleId === "launcher" || moduleId === "system"))
                                groupStyle: barWindow.groupStyle
                                showBackground: ValoraConfig.barShowBackground
                                zoneBackgroundVisible: barWindow.zoneBackgroundVisible
                                primaryAction: root.togglePrimarySurface
                                transientAction: root.toggleTransientSurface
                                Layout.alignment: Qt.AlignVCenter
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
        function mode(): string { return "horizontal" }
    }

    CompositorGlobalShortcut {
        name: "barToggle"
        description: "Toggles the Valora bar"
        onPressed: ValoraState.barOpen = !ValoraState.barOpen
    }
}
