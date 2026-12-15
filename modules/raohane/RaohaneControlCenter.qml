pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.raohane.config
import qs.modules.raohane.services
import "RaohanePanelPlacement.js" as Placement

Scope {
    id: root

    readonly property var focusedScreen: Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]
    readonly property string profileDisplayName: String(RaohaneConfig.profileDisplayName ?? "").trim()
    readonly property string systemIdentity: {
        const user = String(RaohaneSystemInfo.username ?? "").trim()
        const host = String(RaohaneSystemInfo.hostname ?? "").trim()
        if (user.length > 0 && host.length > 0)
            return user + " @ " + host
        return host.length > 0 ? host : user
    }
    readonly property bool privacyActive: RaohanePrivacy.recordingActive
        || RaohanePrivacy.cameraActive
        || RaohanePrivacy.microphoneActive
    // All dimensions are logical Wayland pixels. Never size a floating layer
    // beyond the currently focused output (including fractional scaling).
    readonly property int screenWidth: Math.max(1, Math.round(root.focusedScreen?.width ?? 1600))
    readonly property int screenHeight: Math.max(1, Math.round(root.focusedScreen?.height ?? 900))
    readonly property var placement: Placement.systemPanel(screenWidth, screenHeight,
        RaohaneConfig.barVertical, RaohaneConfig.barRight, RaohaneConfig.barBottom, RaohaneConfig.barHeight, 0)
    property bool expanded: false
    readonly property int panelWidth: Math.max(1, Math.min(root.placement.width,
        !root.expanded ? 496 : Math.min(1240, Math.max(820, Math.round(root.screenWidth * 0.74)))))
    readonly property int panelHeight: Math.max(1, Math.min(root.placement.height,
        !root.expanded ? root.placement.height : 760))
    readonly property int dashboardColumns: root.panelWidth < 1080 ? 1 : root.panelWidth < 1220 ? 2 : 3
    readonly property bool compactPanel: root.dashboardColumns === 1
    readonly property int inset: expanded ? RaohaneTheme.spacingLarge : 8
    readonly property int gap: expanded ? RaohaneTheme.spacing : 6
    property date now: new Date()

    Timer {
        interval: 1000
        repeat: true
        running: RaohaneState.controlCenterOpen
        onTriggered: root.now = new Date()
    }

    Connections {
        target: RaohaneState

        function onFocusPowerActions(): void { Qt.callLater(() => powerStrip.focusActions()) }

        function onControlCenterOpenChanged(): void {
            if (RaohaneState.controlCenterOpen) {
                closeHold.stop()
                openRefresh.stop()
                panelScroll.contentY = 0
                const firstPresentation = !panelWindow.heldVisible
                panelWindow.heldVisible = true
                if (firstPresentation)
                    panelSurface.entered = false
                root.now = new Date()
                RaohaneFocusGrab.addDismissable(panelWindow)
                Qt.callLater(() => {
                    if (!RaohaneState.controlCenterOpen)
                        return
                    panelSurface.entered = true
                    panelSurface.forceActiveFocus()
                    openRefresh.restart()
                })
            } else if (panelWindow.heldVisible) {
                openRefresh.stop()
                quickControls.pickerMode = ""
                panelSurface.entered = false
                RaohaneFocusGrab.removeDismissable(panelWindow)
                closeHold.restart()
            }
        }
    }

    Component.onDestruction: RaohaneFocusGrab.removeDismissable(panelWindow)

    PanelWindow {
        id: panelWindow

        property bool heldVisible: false

        visible: heldVisible
        screen: root.focusedScreen
        exclusiveZone: 0
        implicitWidth: root.panelWidth
        implicitHeight: root.panelHeight
        mask: Region {
            width: RaohaneState.controlCenterOpen ? panelWindow.width : 0
            height: RaohaneState.controlCenterOpen ? panelWindow.height : 0
        }
        color: "transparent"

        WlrLayershell.namespace: "quickshell:raohane-control-center"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: RaohaneState.controlCenterOpen
            ? WlrKeyboardFocus.OnDemand
            : WlrKeyboardFocus.None

        anchors {
            top: !root.placement.bottom
            bottom: root.placement.bottom
            right: root.placement.right
            left: !root.placement.right
        }
        margins {
            top: root.placement.topMargin
            bottom: root.placement.bottomMargin
            right: root.placement.rightMargin
            left: root.placement.leftMargin
        }

        function hide(): void {
            if (RaohaneState.controlCenterOpen)
                RaohaneState.setPrimaryOpen("controlCenter", false)
        }

        function openSurface(surfaceId: string): void {
            RaohaneState.setPrimaryOpen(surfaceId, true)
        }

        function openTransient(surfaceId: string): void {
            panelWindow.hide()
            Qt.callLater(() => RaohaneState.setSurfaceOpen(surfaceId, true))
        }

        Component.onCompleted: {
            if (RaohaneState.controlCenterOpen) {
                heldVisible = true
                RaohaneFocusGrab.addDismissable(panelWindow)
                Qt.callLater(() => {
                    if (!RaohaneState.controlCenterOpen)
                        return
                    panelSurface.entered = true
                    panelSurface.forceActiveFocus()
                    openRefresh.restart()
                })
            }
        }

        Connections {
            target: RaohaneFocusGrab
            function onDismissed(): void { panelWindow.hide() }
        }

        // Keep command/process work off the interaction-to-first-frame path.
        // Services already maintain cached state through their native monitors;
        // this delayed pass only repairs anything that changed while hidden.
        Timer {
            id: openRefresh
            interval: 90
            repeat: false
            onTriggered: {
                if (!RaohaneState.controlCenterOpen)
                    return
                RaohaneSessionWarnings.refresh()
                RaohaneAudio.refresh()
                RaohaneNetwork.refresh()
                RaohaneBluetooth.refresh()
                RaohaneEasyEffects.refresh()
                RaohanePerformance.refreshGameMode()
            }
        }

        Timer {
            id: closeHold
            interval: RaohaneMotion.panelHoldDuration
            repeat: false
            onTriggered: panelWindow.heldVisible = false
        }

        RaohanePanelChrome {
            id: panelSurface
            idleColor: opaqueFallback ? Qt.alpha(matte, 1) : Qt.alpha(RaohaneTheme.surface, 0.98)
            property bool entered: false

            anchors.fill: parent
            opacity: entered ? 1 : 0
            focus: RaohaneState.controlCenterOpen

            transform: Translate {
                x: panelSurface.entered || !RaohaneMotion.panelTransformEnabled ? 0 : root.placement.enterX
                y: panelSurface.entered || !RaohaneMotion.panelTransformEnabled ? 0 : root.placement.enterY
                Behavior on y {
                    enabled: RaohaneMotion.panelTransformEnabled
                    NumberAnimation {
                        duration: panelSurface.entered
                            ? RaohaneMotion.panelEnterDuration : RaohaneMotion.panelExitDuration
                        easing.type: panelSurface.entered ? RaohaneMotion.easeEnter : RaohaneMotion.easeExit
                    }
                }
                Behavior on x {
                    enabled: RaohaneMotion.panelTransformEnabled
                    NumberAnimation {
                        duration: panelSurface.entered
                            ? RaohaneMotion.panelEnterDuration : RaohaneMotion.panelExitDuration
                        easing.type: panelSurface.entered ? RaohaneMotion.easeEnter : RaohaneMotion.easeExit
                    }
                }
            }

            Behavior on opacity {
                enabled: RaohaneMotion.panelMotionEnabled
                NumberAnimation {
                    duration: panelSurface.entered
                        ? RaohaneMotion.panelEnterDuration : RaohaneMotion.panelExitDuration
                    easing.type: panelSurface.entered ? RaohaneMotion.easeEnter : RaohaneMotion.easeExit
                }
            }

            // A single content tree adapts to output changes without cloning
            // controls or leaving off-screen, unreachable actions.
            RaohaneSceneSwitcher {
                id: sceneDock
                visible: !root.expanded && !quickControls.pickerOpen && root.panelHeight >= 480
                enabled: powerStrip.pending < 0
                anchors.bottom: parent.bottom
                anchors.bottomMargin: root.inset
                anchors.horizontalCenter: parent.horizontalCenter
                width: powerStrip.width
            }

            RaohanePowerStrip {
                id: powerStrip
                anchors {
                    bottom: parent.bottom
                    horizontalCenter: parent.horizontalCenter
                    bottomMargin: sceneDock.visible ? sceneDock.height + root.gap + root.inset : root.inset
                }
                width: Math.min(540, Math.max(1, parent.width - 2 * root.inset))
                enabled: RaohaneState.controlCenterOpen && !RaohaneState.screenLocked
                warning: RaohaneSessionWarnings.packageManagerRunning || RaohaneSessionWarnings.downloadRunning
                onExecute: key => {
                    if (!enabled) return
                    panelWindow.hide()
                    switch (key) {
                    case "lock": RaohaneSession.lock(); break
                    case "sleep": RaohaneSession.suspend(); break
                    case "hibernate": RaohaneSession.hibernate(); break
                    case "logout": RaohaneSession.logout(); break
                    case "reboot": RaohaneSession.reboot(); break
                    case "shutdown": RaohaneSession.poweroff(); break
                    }
                }
            }

            Flickable {
                id: panelScroll
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: powerStrip.top
                enabled: powerStrip.pending < 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                contentWidth: width
                contentHeight: contentLayout.y + contentLayout.height + root.inset

                Controls.ScrollBar.vertical: Controls.ScrollBar {
                    policy: panelScroll.contentHeight > panelScroll.height
                        ? Controls.ScrollBar.AsNeeded : Controls.ScrollBar.AlwaysOff
                }

                ColumnLayout {
                    id: contentLayout
                    x: root.inset
                    y: root.inset
                    width: Math.max(1, panelScroll.width - 2 * root.inset)
                    height: Math.max(implicitHeight, panelScroll.height - 2 * root.inset)
                    spacing: root.gap

                    RaohaneControlCenterHeader {
                        Layout.fillWidth: true
                        Layout.preferredHeight: implicitHeight

                        drawer: !root.expanded
                        expanded: root.expanded
                        onLayoutRequested: {
                            root.expanded = !root.expanded
                            panelScroll.contentY = 0
                        }
                        identityText: root.profileDisplayName.length > 0
                            ? root.profileDisplayName : root.systemIdentity
                        timeText: Qt.formatTime(root.now, "HH:mm")
                        dateText: Qt.formatDate(root.now, "ddd, d MMM") + (RaohaneWeather.available ? " · " + RaohaneWeather.temperature : "")

                        onLauncherRequested: panelWindow.openSurface("launcher")
                        onSettingsRequested: panelWindow.openSurface("settings")
                        onPowerRequested: powerStrip.focusActions()
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: !root.compactPanel || !root.expanded
                        // One column on compact outputs, two balanced lanes on
                        // medium displays, and a dedicated activity lane when
                        // the output can support three cards without squeezing.
                        columns: root.dashboardColumns
                        rowSpacing: root.gap
                        columnSpacing: RaohaneTheme.spacing

                        RaohaneSurface {
                            readonly property int padding: root.expanded ? RaohaneTheme.spacing : 0
                            transparentIdle: !root.expanded
                            Layout.preferredWidth: root.compactPanel ? -1 : 380
                            Layout.fillWidth: true
                            // A Bluetooth/Wi-Fi picker needs the whole row;
                            // there is still only one live Quick Controls tree.
                            Layout.columnSpan: quickControls.pickerOpen && !root.compactPanel ? root.dashboardColumns : 1
                            Layout.fillHeight: !root.compactPanel
                            Layout.maximumHeight: !root.expanded ? quickControls.implicitHeight + 2 * padding : Infinity
                            Layout.preferredHeight: !root.expanded ? quickControls.implicitHeight + 2 * padding : Math.max(520, quickControls.implicitHeight + 68)
                            surfaceRadius: RaohaneTheme.radiusHero
                            raised: root.expanded
                            showSheen: root.expanded
                            showInnerRim: root.expanded
                            idleColor: RaohaneTheme.surfaceRaised
                            idleBorderColor: RaohaneTheme.borderFaint

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: parent.padding
                                spacing: RaohaneTheme.spacingSmall

                                RowLayout {
                                    visible: root.expanded && !quickControls.pickerOpen
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: visible ? 30 : 0

                                    Text {
                                        text: qsTr("Quick Controls")
                                        color: RaohaneTheme.text
                                        font.pixelSize: RaohaneTheme.typeClock
                                        font.weight: Font.DemiBold
                                    }

                                    Item { Layout.fillWidth: true }

                                    Text {
                                        text: RaohaneScenes.autoSceneActive ? qsTr("Automatic") : qsTr("Manual")
                                        color: RaohaneScenes.autoSceneActive ? RaohaneTheme.accent : RaohaneTheme.textFaint
                                        font.pixelSize: RaohaneTheme.typeTiny
                                        font.weight: Font.Medium
                                    }
                                }

                                RaohaneQuickControls {
                                    id: quickControls
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: implicitHeight
                                    screen: panelWindow.screen
                                    tileColumns: 2
                                    drawer: !root.expanded
                                    onPickerModeChanged: panelScroll.contentY = 0
                                    onPasswordRequested: Qt.callLater(() => {
                                        if (quickControls.pickerMode === "wifi")
                                            panelScroll.contentY = Math.max(0, panelScroll.contentHeight - panelScroll.height)
                                    })
                                }

                                Item { Layout.fillHeight: true }
                            }
                        }

                        ColumnLayout {
                            visible: root.expanded && !quickControls.pickerOpen
                            Layout.preferredWidth: root.compactPanel ? -1 : (visible ? 300 : 0)
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.fillHeight: !root.compactPanel
                            spacing: RaohaneTheme.spacing

                            RaohaneControlCenterMediaCard {
                                Layout.fillWidth: true
                                Layout.preferredHeight: implicitHeight

                                mediaAvailable: RaohaneMedia.available
                                playing: RaohaneMedia.isPlaying
                                canGoPrevious: RaohaneMedia.canGoPrevious
                                canTogglePlaying: RaohaneMedia.canTogglePlaying
                                canGoNext: RaohaneMedia.canGoNext
                                progress: RaohaneMedia.progress
                                artUrl: RaohaneMedia.artUrl
                                playerName: RaohaneMedia.available ? RaohaneMedia.playerName : ""
                                title: RaohaneMedia.available && RaohaneMedia.title.length > 0
                                    ? RaohaneMedia.title : qsTr("Nothing playing")
                                subtitle: RaohaneMedia.available
                                    ? (RaohaneMedia.artist.length > 0 ? RaohaneMedia.artist : RaohaneMedia.playerName)
                                    : qsTr("Media controls")
                                elapsedText: RaohaneMedia.length > 0
                                    ? RaohaneMedia.formatTime(RaohaneMedia.position)
                                    : "--:--"
                                totalText: RaohaneMedia.length > 0
                                    ? RaohaneMedia.formatTime(RaohaneMedia.length)
                                    : "—"

                                onOpenRequested: RaohaneState.toggleSurface("mediaOverlay")
                                onPreviousRequested: RaohaneMedia.previous()
                                onTogglePlayingRequested: RaohaneMedia.togglePlaying()
                                onNextRequested: RaohaneMedia.next()
                            }

                            RaohaneControlCenterActionDock {
                                Layout.fillWidth: true
                                Layout.preferredHeight: implicitHeight

                                onScreenshotRequested: panelWindow.openTransient("regionSelector")
                                onTranslatorRequested: panelWindow.openSurface("screenTranslator")
                                onOskRequested: panelWindow.openTransient("osk")
                                onWallpaperRequested: panelWindow.openSurface("wallpaper")
                                onPowerRequested: powerStrip.focusActions()
                            }

                            Item { Layout.fillHeight: !root.compactPanel }
                        }

                        RaohaneNotificationCenter {
                            visible: !quickControls.pickerOpen
                            Layout.fillWidth: true
                            Layout.columnSpan: root.dashboardColumns === 2 ? 2 : 1
                            Layout.preferredWidth: root.compactPanel ? -1 : 280
                            Layout.fillHeight: !root.compactPanel || !root.expanded
                            Layout.preferredHeight: !root.expanded ? 172 : root.compactPanel ? 260 : 520
                            Layout.minimumWidth: 0
                        }
                    }

                    RaohaneSceneSwitcher {
                        visible: !root.expanded && !quickControls.pickerOpen && !sceneDock.visible
                        Layout.fillWidth: true
                        Layout.preferredHeight: visible ? implicitHeight : 0
                    }

                    RaohaneControlCenterFooter {
                        visible: root.expanded || root.privacyActive
                        Layout.fillWidth: true
                        Layout.preferredHeight: implicitHeight
                        privacyActive: root.privacyActive
                        systemIdentity: root.systemIdentity

                        onReloadRequested: RaohaneSession.reloadDesktop()
                        onCloseRequested: panelWindow.hide()
                    }
                }
            }

            Keys.onPressed: event => {
                if (event.key !== Qt.Key_Escape)
                    return
                if (powerStrip.pending >= 0) {
                    powerStrip.cancel()
                    event.accepted = true
                    return
                }
                if (quickControls.pickerOpen) {
                    quickControls.pickerMode = ""
                    event.accepted = true
                    return
                }
                panelWindow.hide()
                event.accepted = true
            }
        }
    }

    component SectionLabel: Item {
        id: sectionLabel
        required property string label
        required property string icon

        Layout.fillWidth: true
        Layout.preferredHeight: 18

        RowLayout {
            anchors.fill: parent
            spacing: RaohaneTheme.spacingSmall

            RaohaneIcon { text: sectionLabel.icon; iconSize: 12; color: RaohaneTheme.textFaint }
            Text {
                text: sectionLabel.label.toUpperCase()
                color: RaohaneTheme.textFaint
                font.pixelSize: RaohaneTheme.typeTiny
                font.weight: Font.DemiBold
                font.letterSpacing: 0.7
            }
            Item { Layout.fillWidth: true }
            Rectangle { Layout.preferredWidth: 44; Layout.preferredHeight: 1; color: RaohaneTheme.borderFaint }
        }
    }
}
