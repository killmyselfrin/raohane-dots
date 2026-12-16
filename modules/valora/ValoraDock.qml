pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.valora.config
import qs.modules.valora.services

Scope {
    id: root

    property bool forcedOpen: false
    readonly property var dockPinnedApps: Array.from(ValoraConfig.dockPinnedApps ?? []).map(value => String(value))
    readonly property var dockPinnedKeys: root.dockPinnedApps.map(value => value.toLowerCase())
    // Scenes layer temporary behavior over the persisted dock configuration.
    // Gaming/Focus can keep the dock out of the way without rewriting the
    // user's auto-hide or pinned preferences, and hover/forced-open still win.
    readonly property bool sceneHidePolicy: String(ValoraScenes.activePolicy?.dockPolicy ?? "inherit") === "hide"

    function styleValue(key: string, fallback): var {
        const style = ValoraConfig.style
        if (!style || !Object.prototype.hasOwnProperty.call(style, key))
            return fallback
        return style[key]
    }

    function appEntry(appId: string): var {
        if (!appId || appId.length === 0)
            return null
        return DesktopEntries.byId(appId) ?? DesktopEntries.heuristicLookup(appId) ?? null
    }

    function iconName(appId: string, entry): string {
        if (entry?.icon && entry.icon.length > 0)
            return entry.icon
        return appId && appId.length > 0 ? appId : "application-x-executable"
    }

    function isPinned(appId: string): bool {
        return root.dockPinnedKeys.includes(String(appId ?? "").toLowerCase())
    }

    function togglePin(appId: string): void {
        if (!appId || appId.length === 0)
            return

        const current = Array.from(ValoraConfig.dockPinnedApps ?? [])
        const index = current.findIndex(id => String(id).toLowerCase() === appId.toLowerCase())
        if (index >= 0)
            current.splice(index, 1)
        else
            current.push(appId)
        ValoraConfig.dockPinnedApps = current
    }

    function activateApp(app): void {
        const windows = Array.from(app?.windows ?? [])
        if (windows.length > 0) {
            const activeIndex = windows.findIndex(window => window.activated)
            const nextIndex = activeIndex >= 0 && windows.length > 1
                ? (activeIndex + 1) % windows.length
                : 0
            windows[nextIndex].activate()
            return
        }

        if (app?.desktopEntry) {
            app.desktopEntry.execute()
            return
        }

        if (app?.id)
            Quickshell.execDetached([app.id])
    }

    function launchNew(app): void {
        if (app?.desktopEntry) {
            app.desktopEntry.execute()
            return
        }
        if (app?.id)
            Quickshell.execDetached([app.id])
    }

    function closeApp(app): void {
        for (const window of Array.from(app?.windows ?? []))
            window.close()
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: dockWindow

            required property var modelData

            property bool hoverLatched: false
            readonly property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)
            // Hyprland already tracks fullscreen state on the active workspace.
            // Avoid filtering every workspace and every toplevel whenever the
            // compositor model changes.
            readonly property bool fullscreenActive: dockWindow.monitor?.activeWorkspace?.hasFullscreen ?? false
            readonly property var liveToplevels: ToplevelManager.toplevels.values.filter(toplevel => {
                const title = String(toplevel.title ?? "")
                return !title.toLowerCase().startsWith("quickshell")
                    && String(toplevel.appId ?? "").length > 0
            })
            readonly property var runningApps: {
                const apps = new Map()
                for (const toplevel of dockWindow.liveToplevels) {
                    const appId = String(toplevel.appId ?? "")
                    if (!appId.length)
                        continue
                    const key = appId.toLowerCase()

                    if (!apps.has(key)) {
                        const entry = root.appEntry(appId)
                        apps.set(key, {
                            id: appId,
                            name: entry?.name ?? toplevel.title ?? appId,
                            icon: root.iconName(appId, entry),
                            desktopEntry: entry,
                            windows: [toplevel],
                            running: true,
                            pinned: root.dockPinnedKeys.includes(key)
                        })
                    } else {
                        apps.get(key).windows.push(toplevel)
                    }
                }
                return Array.from(apps.values())
            }
            readonly property var appModel: {
                const result = []
                const runningByKey = new Map()
                for (const running of dockWindow.runningApps)
                    runningByKey.set(String(running.id ?? "").toLowerCase(), running)
                const pinnedKeySet = new Set(root.dockPinnedKeys)

                for (let index = 0; index < root.dockPinnedApps.length; index += 1) {
                    const pinnedId = root.dockPinnedApps[index]
                    const pinnedKey = root.dockPinnedKeys[index]
                    const running = runningByKey.get(pinnedKey)
                    if (running) {
                        result.push({
                            id: running.id,
                            name: running.name,
                            icon: running.icon,
                            desktopEntry: running.desktopEntry,
                            windows: running.windows,
                            running: true,
                            pinned: true
                        })
                        continue
                    }

                    const entry = root.appEntry(pinnedId)
                    result.push({
                        id: pinnedId,
                        name: entry?.name ?? pinnedId,
                        icon: root.iconName(pinnedId, entry),
                        desktopEntry: entry,
                        windows: [],
                        running: false,
                        pinned: true
                    })
                }

                for (const running of dockWindow.runningApps) {
                    if (pinnedKeySet.has(String(running.id ?? "").toLowerCase()))
                        continue
                    result.push({
                        id: running.id,
                        name: running.name,
                        icon: running.icon,
                        desktopEntry: running.desktopEntry,
                        windows: running.windows,
                        running: true,
                        pinned: false
                    })
                }

                return result
            }
            readonly property bool revealed: {
                if (dockWindow.fullscreenActive || root.sceneHidePolicy)
                    return dockWindow.hoverLatched || root.forcedOpen
                return !ValoraConfig.dockAutoHide
                    || ValoraConfig.dockPinned
                    || dockWindow.hoverLatched
                    || root.forcedOpen
            }
            // Keep the system controls fixed; only the app strip may overflow.
            readonly property real rowGap: 5
            readonly property real dockPadding: 24
            readonly property int fixedControlCount: ValoraMedia.available ? 3 : 2
            readonly property int separatorCount: ValoraMedia.available ? 2 : 1
            readonly property real appViewportBudget: Math.max(0,
                dockWindow.width - dockPadding - 12
                - fixedControlCount * (ValoraConfig.dockIconSize + 10)
                - separatorCount - (fixedControlCount + separatorCount) * rowGap)
            readonly property int hiddenHoverHeight: 5
            readonly property real appHoverScale: Number(root.styleValue("dockHoverScale", 1.04))

            screen: modelData
            visible: ValoraConfig.dockEnabled
            color: "transparent"
            exclusionMode: ExclusionMode.Auto
            exclusiveZone: ValoraConfig.dockExclusiveZone
                && ValoraConfig.dockPinned
                && !dockWindow.fullscreenActive
                && !root.sceneHidePolicy
                ? ValoraConfig.dockHeight + ValoraConfig.dockBottomMargin
                : 0
            implicitHeight: dockWindow.revealed
                ? ValoraConfig.dockHeight + ValoraConfig.dockBottomMargin + 20
                : dockWindow.hiddenHoverHeight
            WlrLayershell.namespace: "quickshell:valora-dock"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            anchors {
                bottom: true
                left: true
                right: true
            }

            mask: Region {
                item: hoverArea
            }

            Timer {
                id: hideTimer
                interval: 460
                repeat: false
                onTriggered: dockWindow.hoverLatched = false
            }

            MouseArea {
                id: hoverArea

                anchors {
                    bottom: parent.bottom
                    horizontalCenter: parent.horizontalCenter
                }
                width: Math.min(parent.width, Math.max(280, dockSurface.implicitWidth + 44))
                height: parent.height
                hoverEnabled: true
                acceptedButtons: Qt.NoButton

                onEntered: {
                    hideTimer.stop()
                    dockWindow.hoverLatched = true
                }
                onExited: hideTimer.restart()

                ValoraSurface {
                    id: dockSurface

                    anchors {
                        bottom: parent.bottom
                        bottomMargin: ValoraConfig.dockBottomMargin
                        horizontalCenter: parent.horizontalCenter
                    }
                    implicitWidth: dockRow.implicitWidth + dockWindow.dockPadding
                    width: implicitWidth
                    height: ValoraConfig.dockHeight
                    surfaceRadius: Math.min(ValoraTheme.radiusHero, height / 2)
                    raised: true
                    showSheen: false
                    border.color: ValoraTheme.borderStrong
                    opacity: dockWindow.revealed ? 1 : 0

                    Behavior on opacity {
                        enabled: dockSurface.transformMotionAllowed
                        NumberAnimation { duration: ValoraMotion.micro; easing.type: ValoraMotion.easeStandard }
                    }

                    RowLayout {
                        id: dockRow

                        anchors {
                            top: parent.top
                            bottom: parent.bottom
                            horizontalCenter: parent.horizontalCenter
                            margins: 7
                        }
                        spacing: dockWindow.rowGap

                        DockControlButton {
                            icon: "space_dashboard"
                            active: ValoraState.overviewOpen
                            tooltip: qsTr("Spaces")
                            onTriggered: ValoraState.togglePrimary("overview")
                        }

                        DockControlButton {
                            icon: ValoraConfig.dockPinned ? "keep" : "keep_off"
                            active: ValoraConfig.dockPinned
                            tooltip: qsTr("Pin dock")
                            onTriggered: ValoraConfig.dockPinned = !ValoraConfig.dockPinned
                        }

                        Rectangle {
                            Layout.preferredWidth: 1
                            Layout.preferredHeight: Math.max(22, ValoraConfig.dockIconSize - 7)
                            color: ValoraTheme.borderFaint
                            visible: dockWindow.appModel.length > 0
                        }

                        Flickable {
                            id: appViewport
                            visible: dockWindow.appModel.length > 0
                            Layout.preferredWidth: Math.min(appRow.implicitWidth, dockWindow.appViewportBudget)
                            Layout.fillHeight: true
                            clip: true
                            contentWidth: appRow.implicitWidth
                            contentHeight: height
                            boundsBehavior: Flickable.StopAtBounds
                            flickableDirection: Flickable.HorizontalFlick
                            interactive: contentWidth > width

                            function scrollBy(delta: real): void {
                                contentX = Math.max(0, Math.min(contentWidth - width, contentX + delta))
                            }

                            onWidthChanged: scrollBy(0)
                            onContentWidthChanged: scrollBy(0)

                            WheelHandler {
                                enabled: appViewport.interactive
                                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                onWheel: event => {
                                    const delta = event.pixelDelta.y || event.angleDelta.y / 120 * 52
                                    appViewport.scrollBy(-delta)
                                    event.accepted = delta !== 0
                                }
                            }

                            Row {
                                id: appRow
                                height: appViewport.height
                                spacing: dockWindow.rowGap

                                Repeater {
                                    model: dockWindow.appModel

                                    delegate: ValoraSurface {
                                        id: appButton

                                        required property var modelData
                                        required property int index

                                        readonly property bool anyActivated: Array.from(modelData.windows ?? []).some(window => window.activated)

                                        width: ValoraConfig.dockIconSize + 14
                                        height: width
                                        y: (appRow.height - height) / 2
                                        surfaceRadius: Math.min(ValoraTheme.radiusLarge, height / 2)
                                        showSheen: false
                                        transparentIdle: true
                                        active: anyActivated
                                        hovered: appMouse.containsMouse
                                        pressed: appMouse.pressed
                                        interactive: true
                                        hoverScale: dockWindow.appHoverScale
                                        pressedScale: ValoraMotion.pressScale

                                        ValoraAdaptiveIcon {
                                            anchors.centerIn: parent
                                            iconSource: String(appButton.modelData.icon ?? "")
                                            iconSize: ValoraConfig.dockIconSize
                                            fallbackColor: appButton.anyActivated ? ValoraTheme.accent : ValoraTheme.textMuted
                                            imageScale: appButton.transformMotionAllowed && appMouse.pressed ? 0.93 : 1

                                            Behavior on imageScale {
                                                enabled: appButton.transformMotionAllowed
                                                NumberAnimation { duration: ValoraMotion.micro; easing.type: ValoraMotion.easeStandard }
                                            }
                                        }

                                        Rectangle {
                                            // Focus is distinguishable even with a monochrome palette.
                                            width: appButton.anyActivated ? 22 : appButton.modelData.windows?.length > 1 ? 12 : 5
                                            height: 3
                                            radius: height / 2
                                            anchors {
                                                horizontalCenter: parent.horizontalCenter
                                                bottom: parent.bottom
                                                bottomMargin: 2
                                            }
                                            color: appButton.anyActivated ? ValoraTheme.accent : ValoraTheme.textMuted
                                            opacity: appButton.modelData.running ? (appButton.anyActivated ? 1 : 0.75) : 0

                                            Behavior on width {
                                                enabled: appButton.transformMotionAllowed && dockWindow.revealed
                                                NumberAnimation { duration: ValoraMotion.shortDuration; easing.type: ValoraMotion.easeEmphasized }
                                            }
                                            Behavior on opacity {
                                                enabled: appButton.transformMotionAllowed && dockWindow.revealed
                                                NumberAnimation { duration: ValoraMotion.micro }
                                            }
                                        }

                                        Rectangle {
                                            visible: appButton.modelData.pinned && !appButton.modelData.running
                                            width: 4
                                            height: 4
                                            radius: 2
                                            anchors {
                                                right: parent.right
                                                top: parent.top
                                                rightMargin: 4
                                                topMargin: 4
                                            }
                                            color: ValoraTheme.textFaint
                                        }

                                        MouseArea {
                                            id: appMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                                            cursorShape: Qt.PointingHandCursor

                                            onClicked: mouse => {
                                                if (mouse.button === Qt.LeftButton)
                                                    root.activateApp(appButton.modelData)
                                                else if (mouse.button === Qt.MiddleButton)
                                                    root.launchNew(appButton.modelData)
                                                else if (mouse.button === Qt.RightButton)
                                                    root.togglePin(appButton.modelData.id)
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 1
                            Layout.preferredHeight: Math.max(22, ValoraConfig.dockIconSize - 7)
                            color: ValoraTheme.borderFaint
                            visible: ValoraMedia.available && dockWindow.appModel.length > 0
                        }

                        DockControlButton {
                            visible: ValoraMedia.available
                            icon: ValoraMedia.isPlaying ? "music_note" : "music_off"
                            active: ValoraMedia.isPlaying
                            tooltip: ValoraMedia.title.length > 0 ? ValoraMedia.title : qsTr("Media")
                            onTriggered: ValoraState.mediaOverlayOpen = !ValoraState.mediaOverlayOpen
                        }
                    }

                    Rectangle {
                        visible: dockWindow.fullscreenActive || root.sceneHidePolicy
                        anchors {
                            horizontalCenter: parent.horizontalCenter
                            bottom: parent.bottom
                        }
                        width: 18
                        height: 2
                        radius: 1
                        color: root.sceneHidePolicy ? ValoraTheme.accentSecondary : ValoraTheme.accent
                        opacity: 0.75
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "valoraDock"

        function togglePin(): void {
            ValoraConfig.dockPinned = !ValoraConfig.dockPinned
        }
        function toggleAutoHide(): void {
            ValoraConfig.dockAutoHide = !ValoraConfig.dockAutoHide
        }
        function toggle(): void {
            root.forcedOpen = !root.forcedOpen
        }
    }

    component DockControlButton: ValoraSurface {
        id: control

        required property string icon
        property string tooltip: ""
        signal triggered()

        Layout.preferredWidth: ValoraConfig.dockIconSize + 10
        Layout.preferredHeight: ValoraConfig.dockIconSize + 10
        surfaceRadius: Math.min(ValoraTheme.radiusLarge, height / 2)
        showSheen: false
        transparentIdle: true
        hovered: controlMouse.containsMouse || activeFocus
        pressed: controlMouse.pressed
        interactive: true
        hoverScale: Number(root.styleValue("dockHoverScale", 1.04))
        pressedScale: ValoraMotion.pressScale
        activeFocusOnTab: true

        ValoraIcon {
            anchors.centerIn: parent
            text: control.icon
            iconSize: Math.max(17, ValoraConfig.dockIconSize * 0.44)
            fill: control.active ? 1 : control.hovered ? 0.26 : 0
            symbolWeight: control.active ? 560 : control.hovered ? 500 : 430
            grade: control.active ? 40 : control.hovered ? 20 : 0
            color: control.active || control.hovered ? ValoraTheme.accent : ValoraTheme.textMuted
            scale: control.transformMotionAllowed && controlMouse.pressed ? 0.92 : 1

            Behavior on color { enabled: control.transformMotionAllowed; ColorAnimation { duration: ValoraMotion.micro } }
            Behavior on scale {
                enabled: control.transformMotionAllowed
                NumberAnimation { duration: ValoraMotion.micro; easing.type: ValoraMotion.easeStandard }
            }
        }

        MouseArea {
            id: controlMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: control.forceActiveFocus()
            onClicked: control.triggered()
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                control.triggered()
                event.accepted = true
            }
        }
    }
}
