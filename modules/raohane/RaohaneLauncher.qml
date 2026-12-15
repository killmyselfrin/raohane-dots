import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.raohane.config
import qs.modules.raohane.models
import qs.modules.raohane.services

Scope {
    id: root

    readonly property var focusedScreen: Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]
    readonly property bool browsing: RaohaneSearch.query.trim().length === 0
    readonly property var results: {
        if (!browsing) return RaohaneSearch.results.slice(0, RaohaneConfig.launcherResults)
        const seen = new Set()
        const entries = []
        for (const app of [...pinnedApps, ...RaohaneSearch.applications]) {
            if (!app || seen.has(app.id)) continue
            seen.add(app.id)
            entries.push({name: app.name, iconName: app.icon || "application-x-executable",
                iconType: "system", comment: app.comment || app.genericName || "",
                execute: () => RaohaneSearch.executeApplication(app)})
            if (entries.length >= RaohaneConfig.launcherResults) break
        }
        return entries
    }
    readonly property var idleActions: RaohaneSearch.actionResults("").slice(0, 6)
    readonly property var pinnedApps: {
        if (!RaohaneConfig.launcherPinned) return []
        const pinnedIds = Array.from(RaohaneConfig.dockPinnedApps ?? []).slice(0, 6)
        const entries = pinnedIds
            .map(id => DesktopEntries.byId(String(id)) ?? DesktopEntries.heuristicLookup(String(id)))
            .filter(entry => !!entry)
        return entries.length > 0 ? entries : RaohaneSearch.applications.slice(0, 6)
    }
    readonly property string currentMode: {
        const value = String(RaohaneSearch.query ?? "").replace(/^\s+/, "")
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

    RaohaneSelectionModel {
        id: selection
        count: root.results.length
    }

    function close(): void {
        RaohaneState.setPrimaryOpen("launcher", false)
    }

    function reset(): void {
        selection.reset()
        RaohaneSearch.query = ""
    }

    function stripMode(value): string {
        const current = String(value ?? "").replace(/^\s+/, "")
        if (current.startsWith("/") || current.startsWith(">") || current.startsWith(":") || current.startsWith("="))
            return current.slice(1).replace(/^\s+/, "")
        return current
    }

    function setMode(prefix: string): void {
        const body = root.stripMode(RaohaneSearch.query)
        RaohaneSearch.query = prefix + body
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
        RaohaneSearch.executeApplication(entry)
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
        exclusiveZone: 0
        implicitWidth: RaohaneConfig.launcherWidth + 36
        readonly property int usableHeight: Math.min(690,
            Math.max(0, (root.focusedScreen?.height ?? 768) - margins.top - RaohaneTheme.panelPadding))
        implicitHeight: Math.max(1, Math.min(usableHeight, launcherSurface.implicitHeight + 22))
        color: "transparent"

        WlrLayershell.namespace: "quickshell:raohane-launcher"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: RaohaneState.launcherOpen
            ? WlrKeyboardFocus.Exclusive
            : WlrKeyboardFocus.None

        anchors {
            top: true
            left: true
            right: true
        }
        margins.top: RaohaneTheme.barHeight + RaohaneTheme.spacingSmall

        function present(): void {
            closeHold.stop()
            const firstPresentation = !heldVisible
            heldVisible = true
            if (firstPresentation) {
                root.reset()
                launcherSurface.entered = false
            }
            RaohaneFocusGrab.addDismissable(panelWindow)
            Qt.callLater(() => {
                if (!RaohaneState.launcherOpen)
                    return
                launcherSurface.entered = true
                searchBar.focusSearch()
            })
        }

        function dismissVisual(): void {
            launcherSurface.entered = false
            RaohaneFocusGrab.removeDismissable(panelWindow)
            closeHold.restart()
        }

        Component.onCompleted: {
            if (RaohaneState.launcherOpen)
                present()
        }

        Connections {
            target: RaohaneState
            function onLauncherOpenChanged(): void {
                if (RaohaneState.launcherOpen)
                    panelWindow.present()
                else if (panelWindow.heldVisible)
                    panelWindow.dismissVisual()
            }
        }

        Timer {
            id: closeHold
            interval: RaohaneMotion.panelHoldDuration
            repeat: false
            onTriggered: panelWindow.heldVisible = false
        }

        Component.onDestruction: RaohaneFocusGrab.removeDismissable(panelWindow)

        Connections {
            target: RaohaneFocusGrab
            function onDismissed(): void { root.close() }
        }

        RaohaneSurface {
            id: launcherSurface
            property bool entered: false

            anchors.horizontalCenter: parent.horizontalCenter
            readonly property int inset: RaohaneTheme.panelPadding + RaohaneTheme.spacingTiny
            readonly property int bodyBudget: Math.max(0, panelWindow.usableHeight - 22 - 2 * inset
                - searchBar.implicitHeight - modeBar.implicitHeight - footer.implicitHeight - 3 * content.spacing)

            width: Math.max(0, Math.min(RaohaneConfig.launcherWidth, parent.width - 2 * RaohaneTheme.panelPadding))
            implicitHeight: content.implicitHeight + 2 * inset
            surfaceRadius: RaohaneTheme.radiusLarge
            raised: true
            showSheen: false
            idleBorderColor: RaohaneTheme.borderStrong
            clip: true
            opacity: entered ? 1 : 0

            transform: Translate {
                y: launcherSurface.entered || !RaohaneMotion.panelTransformEnabled ? 0 : -8
                Behavior on y {
                    enabled: RaohaneMotion.panelTransformEnabled
                    NumberAnimation {
                        duration: launcherSurface.entered
                            ? RaohaneMotion.panelEnterDuration : RaohaneMotion.panelExitDuration
                        easing.type: launcherSurface.entered ? RaohaneMotion.easeEnter : RaohaneMotion.easeExit
                    }
                }
            }

            Behavior on opacity {
                enabled: RaohaneMotion.panelMotionEnabled
                NumberAnimation {
                    duration: launcherSurface.entered
                        ? RaohaneMotion.panelEnterDuration : RaohaneMotion.panelExitDuration
                    easing.type: launcherSurface.entered ? RaohaneMotion.easeEnter : RaohaneMotion.easeExit
                }
            }

            ColumnLayout {
                id: content

                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: launcherSurface.inset
                }
                spacing: RaohaneTheme.spacing + 1

                RaohaneLauncherSearchBar {
                    id: searchBar

                    Layout.fillWidth: true
                    Layout.preferredHeight: implicitHeight
                    queryText: RaohaneSearch.query

                    onQueryEdited: text => {
                        if (RaohaneSearch.query !== text)
                            RaohaneSearch.query = text
                        selection.reset()
                    }
                    onClearRequested: root.reset()
                    onSettingsRequested: {
                        root.close()
                        RaohaneState.setPrimaryOpen("settings", true)
                    }
                    onEscapeRequested: root.close()
                    onSelectionMoveRequested: delta => {
                        selection.move(delta)
                        resultsView.reveal(selection.currentIndex)
                    }
                    onSubmitRequested: root.executeSelected()
                }

                RaohaneLauncherModeBar {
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

                    RaohaneLauncherIdleContent {
                        id: idleContent
                        width: idleViewport.width
                        pinnedApps: root.pinnedApps
                        idleActions: root.idleActions
                        onPinnedRequested: entry => root.executePinned(entry)
                        onActionRequested: action => root.executeAction(action)
                        onFocusRevealRequested: item => idleViewport.reveal(item)
                    }
                }

                RaohaneLauncherResultsView {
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

                RaohaneLauncherFooter {
                    id: footer

                    Layout.fillWidth: true
                    Layout.preferredHeight: implicitHeight
                }
            }
        }
    }
}
