import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.valora.config
import qs.modules.valora.models
import qs.modules.valora.services
import "ValoraPanelPlacement.js" as Placement

Scope {
    id: root

    readonly property var focusedScreen: Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]
    readonly property var monitor: focusedScreen ? Hyprland.monitorFor(focusedScreen) : null
    readonly property bool dockedToIsland: {
        if (!focusedScreen || !ValoraState.barOpen || ValoraState.screenLocked)
            return false
        if (monitor?.activeWorkspace?.hasFullscreen && !monitor?.lastIpcObject?.specialWorkspace?.name)
            return false
        const screens = ValoraBarModuleRegistry.selectBarScreens(
            Quickshell.screens, ValoraConfig.barScreenList, Hyprland.focusedMonitor?.name ?? "")
        const center = ValoraBarModuleRegistry.sanitizeLayout(ValoraConfig.barModuleLayout, "horizontal").center
        return screens.some(screen => screen.name === focusedScreen.name)
            && Placement.launcherCanDock(ValoraConfig.barVertical, ValoraConfig.barBottom,
                ValoraConfig.barSurfaceStyle, ValoraConfig.barStylePreset, ValoraConfig.barShowBackground, center)
    }
    readonly property real barScale: Number(ValoraConfig.style?.barScale ?? 1)
    readonly property var dockGeometry: Placement.horizontalBar(ValoraConfig.barHeight,
        barScale, ValoraConfig.barSurfaceStyle)
    readonly property bool browsing: ValoraSearch.query.trim().length === 0
    readonly property var results: {
        if (!browsing) return ValoraSearch.results.slice(0, ValoraConfig.launcherResults)
        const seen = new Set()
        const entries = []
        for (const app of [...pinnedApps, ...ValoraSearch.applications]) {
            if (!app || seen.has(app.id)) continue
            seen.add(app.id)
            entries.push({name: app.name, iconName: app.icon || "application-x-executable",
                iconType: "system", comment: app.comment || app.genericName || "",
                execute: () => ValoraSearch.executeApplication(app)})
            if (entries.length >= ValoraConfig.launcherResults) break
        }
        return entries
    }
    readonly property var idleActions: ValoraSearch.actionResults("").slice(0, 6)
    readonly property var pinnedApps: {
        if (!ValoraConfig.launcherPinned) return []
        const pinnedIds = Array.from(ValoraConfig.dockPinnedApps ?? []).slice(0, 6)
        const entries = pinnedIds
            .map(id => DesktopEntries.byId(String(id)) ?? DesktopEntries.heuristicLookup(String(id)))
            .filter(entry => !!entry)
        return entries.length > 0 ? entries : ValoraSearch.applications.slice(0, 6)
    }
    readonly property string currentMode: {
        const value = String(ValoraSearch.query ?? "").replace(/^\s+/, "")
        if (value.startsWith("/"))
            return "action"
        if (value.startsWith(">"))
            return "command"
        if (value.startsWith(":"))
            return "clipboard"
        if (value.startsWith("="))
            return "calculator"
        return "app"
    }

    ValoraSelectionModel {
        id: selection
        count: root.results.length
    }

    function close(): void {
        ValoraState.setPrimaryOpen("launcher", false)
    }

    function reset(): void {
        selection.reset()
        ValoraSearch.query = ""
    }

    function stripMode(value): string {
        const current = String(value ?? "").replace(/^\s+/, "")
        if (current.startsWith("/") || current.startsWith(">") || current.startsWith(":") || current.startsWith("="))
            return current.slice(1).replace(/^\s+/, "")
        return current
    }

    function setMode(prefix: string): void {
        const body = root.stripMode(ValoraSearch.query)
        ValoraSearch.query = prefix + body
        selection.reset()
        searchBar.focusSearch()
    }

    function executeSelected(): void {
        if (!selection.hasItems)
            return
        const result = root.results[selection.currentIndex]
        if (!result || !result.execute)
            return
        root.close()
        result.execute()
    }

    function executePinned(entry): void {
        if (!entry)
            return
        root.close()
        ValoraSearch.executeApplication(entry)
    }

    function executeAction(action): void {
        if (!action || !action.execute)
            return
        root.close()
        action.execute()
    }

    PanelWindow {
        id: panelWindow

        // Remain mapped while the visual exit plays; the registry defers
        // destroying this on-demand Scope until after the hold has elapsed.
        property bool heldVisible: false

        visible: heldVisible
        screen: root.focusedScreen
        exclusionMode: root.dockedToIsland ? ExclusionMode.Ignore : ExclusionMode.Normal
        exclusiveZone: 0
        // Compositor blur follows the layer window, not the card's QML
        // bounds. Keep those bounds identical so no blur spills onto the desktop.
        implicitWidth: Math.max(1, Math.min(ValoraConfig.launcherWidth,
            (root.focusedScreen?.width ?? 1024) - 2 * ValoraTheme.panelPadding))
        readonly property int usableHeight: Math.min(690,
            Math.max(0, (root.focusedScreen?.height ?? 768) - margins.top - ValoraTheme.panelPadding))
        implicitHeight: Math.max(1, Math.min(usableHeight, launcherSurface.implicitHeight))
        color: "transparent"

        WlrLayershell.namespace: "quickshell:valora-launcher"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: ValoraState.launcherOpen
            ? WlrKeyboardFocus.Exclusive
            : WlrKeyboardFocus.None

        // With only the top edge anchored, layer-shell centers horizontally.
        anchors.top: true
        margins.top: root.dockedToIsland ? root.dockGeometry.launcherTop
            : ValoraTheme.barHeight + ValoraTheme.spacingSmall

        function present(): void {
            closeHold.stop()
            const firstPresentation = !heldVisible
            heldVisible = true
            if (firstPresentation) {
                root.reset()
                launcherSurface.entered = false
            }
            ValoraFocusGrab.addDismissable(panelWindow)
            Qt.callLater(() => {
                if (!ValoraState.launcherOpen)
                    return
                launcherSurface.entered = true
                searchBar.focusSearch()
            })
        }

        function dismissVisual(): void {
            if (ValoraSearch.query.trim().startsWith(":"))
                ValoraSearch.query = ""
            launcherSurface.entered = false
            ValoraFocusGrab.removeDismissable(panelWindow)
            closeHold.restart()
        }

        Component.onCompleted: {
            if (ValoraState.launcherOpen)
                present()
        }

        Connections {
            target: ValoraState
            function onLauncherOpenChanged(): void {
                if (ValoraState.launcherOpen)
                    panelWindow.present()
                else if (panelWindow.heldVisible)
                    panelWindow.dismissVisual()
            }
        }

        Timer {
            id: closeHold
            interval: ValoraMotion.panelHoldDuration
            repeat: false
            onTriggered: panelWindow.heldVisible = false
        }

        Component.onDestruction: ValoraFocusGrab.removeDismissable(panelWindow)

        Connections {
            target: ValoraFocusGrab
            function onDismissed(): void { root.close() }
        }

        ValoraSurface {
            id: launcherSurface
            property bool entered: false

            anchors.fill: parent
            readonly property int inset: ValoraTheme.panelPadding + ValoraTheme.spacingTiny
            readonly property int bodyBudget: Math.max(0, panelWindow.usableHeight - 2 * inset
                - searchBar.implicitHeight - modeBar.implicitHeight - footer.implicitHeight - 3 * content.spacing)

            implicitHeight: content.implicitHeight + 2 * inset
            surfaceRadius: ValoraTheme.radiusLarge
            raised: true
            showSheen: false
            idleBorderColor: ValoraTheme.borderStrong
            clip: true
            opacity: entered ? 1 : 0

            // Animate inside the tight layer bounds instead of translating
            // the card outside the compositor's blur area.
            transformOrigin: Item.Top
            scale: entered || !ValoraMotion.panelTransformEnabled ? 1 : 0.965
            Behavior on scale {
                enabled: ValoraMotion.panelTransformEnabled
                NumberAnimation {
                    duration: launcherSurface.entered
                        ? ValoraMotion.panelEnterDuration : ValoraMotion.panelExitDuration
                    easing.type: launcherSurface.entered ? ValoraMotion.easeEnter : ValoraMotion.easeExit
                }
            }

            Behavior on opacity {
                enabled: ValoraMotion.panelMotionEnabled
                NumberAnimation {
                    duration: launcherSurface.entered
                        ? ValoraMotion.panelEnterDuration : ValoraMotion.panelExitDuration
                    easing.type: launcherSurface.entered ? ValoraMotion.easeEnter : ValoraMotion.easeExit
                }
            }

            ColumnLayout {
                id: content
                transform: Translate {
                    y: launcherSurface.entered || !ValoraMotion.panelTransformEnabled ? 0 : -10
                    Behavior on y {
                        enabled: ValoraMotion.panelTransformEnabled
                        NumberAnimation { duration: ValoraMotion.panelEnterDuration; easing.type: Easing.OutCubic }
                    }
                }

                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: launcherSurface.inset
                }
                spacing: ValoraTheme.spacing + 1

                ValoraLauncherSearchBar {
                    id: searchBar

                    Layout.fillWidth: true
                    Layout.preferredHeight: implicitHeight
                    queryText: ValoraSearch.query

                    onQueryEdited: text => {
                        if (ValoraSearch.query !== text)
                            ValoraSearch.query = text
                        selection.reset()
                    }
                    onClearRequested: root.reset()
                    onSettingsRequested: {
                        root.close()
                        ValoraState.setPrimaryOpen("settings", true)
                    }
                    onEscapeRequested: root.close()
                    onSelectionMoveRequested: delta => {
                        selection.move(delta)
                        resultsView.reveal(selection.currentIndex)
                    }
                    onSubmitRequested: root.executeSelected()
                }

                ValoraLauncherModeBar {
                    id: modeBar

                    Layout.fillWidth: true
                    currentMode: root.currentMode
                    onModeRequested: prefix => root.setMode(prefix)
                }

                Flickable {
                    id: idleViewport

                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(idleContent.implicitHeight, launcherSurface.bodyBudget)
                    visible: root.browsing && !root.results.length
                    clip: true
                    contentWidth: width
                    contentHeight: idleContent.implicitHeight
                    flickableDirection: Flickable.VerticalFlick
                    boundsBehavior: Flickable.StopAtBounds

                    onVisibleChanged: if (visible) contentY = 0

                    function reveal(item: Item): void {
                        if (height <= 0)
                            return
                        const top = item.mapToItem(contentItem, 0, 0).y
                        const bottom = top + item.height
                        if (top < contentY || item.height > height)
                            contentY = Math.max(0, Math.min(top, contentHeight - height))
                        else if (bottom > contentY + height)
                            contentY = Math.max(0, Math.min(bottom - height, contentHeight - height))
                    }

                    ValoraLauncherIdleContent {
                        id: idleContent
                        width: idleViewport.width
                        pinnedApps: root.pinnedApps
                        idleActions: root.idleActions
                        onPinnedRequested: entry => root.executePinned(entry)
                        onActionRequested: action => root.executeAction(action)
                        onFocusRevealRequested: item => idleViewport.reveal(item)
                    }
                }

                ValoraLauncherResultsView {
                    id: resultsView

                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(implicitHeight, launcherSurface.bodyBudget)
                    visible: !root.browsing || root.results.length > 0
                    results: root.results
                    selectedIndex: selection.currentIndex
                    onSelectionHovered: index => selection.select(index)
                    onActivateRequested: index => {
                        selection.select(index)
                        root.executeSelected()
                    }
                }

                ValoraLauncherFooter {
                    id: footer

                    Layout.fillWidth: true
                    Layout.preferredHeight: implicitHeight
                }
            }
        }
    }
}
