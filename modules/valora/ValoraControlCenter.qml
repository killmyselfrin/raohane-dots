pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.valora.config
import qs.modules.valora.services
import "ValoraPanelPlacement.js" as Placement

Scope {
    id: root

    readonly property var focusedScreen: Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]
    readonly property string profileDisplayName: String(ValoraConfig.profileDisplayName ?? "").trim()
    readonly property string systemIdentity: {
        const user = String(ValoraSystemInfo.username ?? "").trim()
        const host = String(ValoraSystemInfo.hostname ?? "").trim()
        if (user.length > 0 && host.length > 0)
            return user + " @ " + host
        return host.length > 0 ? host : user
    }
    readonly property bool privacyActive: ValoraPrivacy.recordingActive
        || ValoraPrivacy.cameraActive
        || ValoraPrivacy.microphoneActive
    // All dimensions are logical Wayland pixels. Never size a floating layer
    // beyond the currently focused output (including fractional scaling).
    readonly property int screenWidth: Math.max(1, Math.round(root.focusedScreen?.width ?? 1600))
    readonly property int screenHeight: Math.max(1, Math.round(root.focusedScreen?.height ?? 900))
    readonly property var placement: Placement.systemPanel(screenWidth, screenHeight,
        ValoraConfig.barVertical, ValoraConfig.barRight, ValoraConfig.barBottom, ValoraConfig.barHeight, 0)
    property bool expanded: false
    readonly property int panelWidth: Math.max(1, Math.min(root.placement.width,
        !root.expanded ? 496 : Math.min(1240, Math.max(820, Math.round(root.screenWidth * 0.74)))))
    readonly property int panelHeight: Math.max(1, Math.min(root.placement.height,
        !root.expanded ? root.placement.height : 760))
    readonly property int dashboardColumns: root.panelWidth < 1080 ? 1 : root.panelWidth < 1220 ? 2 : 3
    readonly property bool compactPanel: root.dashboardColumns === 1
    readonly property int inset: expanded ? ValoraTheme.spacingLarge : 8
    readonly property int gap: expanded ? ValoraTheme.spacing : 6
    property date now: new Date()

    Timer {
        interval: 1000
        repeat: true
        running: ValoraState.controlCenterOpen
        onTriggered: root.now = new Date()
    }

    Connections {
        target: ValoraState

        function onFocusPowerActions(): void { Qt.callLater(() => powerStrip.focusActions()) }

        function onControlCenterOpenChanged(): void {
            if (ValoraState.controlCenterOpen) {
                closeHold.stop()
                openRefresh.stop()
                panelScroll.contentY = 0
                const firstPresentation = !panelWindow.heldVisible
                panelWindow.heldVisible = true
                if (firstPresentation)
                    panelSurface.entered = false
                root.now = new Date()
                ValoraFocusGrab.addDismissable(panelWindow)
                Qt.callLater(() => {
                    if (!ValoraState.controlCenterOpen)
                        return
                    panelSurface.entered = true
                    panelSurface.forceActiveFocus()
                    openRefresh.restart()
                })
            } else if (panelWindow.heldVisible) {
                openRefresh.stop()
                quickControls.pickerMode = ""
                panelSurface.entered = false
                ValoraFocusGrab.removeDismissable(panelWindow)
                closeHold.restart()
            }
        }
    }

    Component.onDestruction: ValoraFocusGrab.removeDismissable(panelWindow)

    PanelWindow {
        id: panelWindow

        property bool heldVisible: false

        visible: heldVisible
        screen: root.focusedScreen
        exclusiveZone: 0
        implicitWidth: root.panelWidth
        implicitHeight: root.panelHeight
        mask: Region {
            width: ValoraState.controlCenterOpen ? panelWindow.width : 0
            height: ValoraState.controlCenterOpen ? panelWindow.height : 0
        }
        color: "transparent"

        WlrLayershell.namespace: "quickshell:valora-control-center"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: ValoraState.controlCenterOpen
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
            if (ValoraState.controlCenterOpen)
                ValoraState.setPrimaryOpen("controlCenter", false)
        }

        function openSurface(surfaceId: string): void {
            ValoraState.setPrimaryOpen(surfaceId, true)
        }

        function openTransient(surfaceId: string): void {
            panelWindow.hide()
            Qt.callLater(() => ValoraState.setSurfaceOpen(surfaceId, true))
        }

        Component.onCompleted: {
            if (ValoraState.controlCenterOpen) {
                heldVisible = true
                ValoraFocusGrab.addDismissable(panelWindow)
                Qt.callLater(() => {
                    if (!ValoraState.controlCenterOpen)
                        return
                    panelSurface.entered = true
                    panelSurface.forceActiveFocus()
                    openRefresh.restart()
                })
            }
        }

        Connections {
            target: ValoraFocusGrab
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
                if (!ValoraState.controlCenterOpen)
                    return
                ValoraSessionWarnings.refresh()
                ValoraAudio.refresh()
                ValoraNetwork.refresh()
                ValoraBluetooth.refresh()
                ValoraEasyEffects.refresh()
                ValoraPerformance.refreshGameMode()
            }
        }

        Timer {
            id: closeHold
            interval: ValoraMotion.panelHoldDuration
            repeat: false
            onTriggered: panelWindow.heldVisible = false
        }

        ValoraPanelChrome {
            id: panelSurface
            idleColor: opaqueFallback ? Qt.alpha(matte, 1) : Qt.alpha(ValoraTheme.surface, 0.98)
            property bool entered: false

            anchors.fill: parent
            opacity: entered ? 1 : 0
            focus: ValoraState.controlCenterOpen

            transform: Translate {
                x: panelSurface.entered || !ValoraMotion.panelTransformEnabled ? 0 : root.placement.enterX
                y: panelSurface.entered || !ValoraMotion.panelTransformEnabled ? 0 : root.placement.enterY
                Behavior on y {
                    enabled: ValoraMotion.panelTransformEnabled
                    NumberAnimation {
                        duration: panelSurface.entered
                            ? ValoraMotion.panelEnterDuration : ValoraMotion.panelExitDuration
                        easing.type: panelSurface.entered ? ValoraMotion.easeEnter : ValoraMotion.easeExit
                    }
                }
                Behavior on x {
                    enabled: ValoraMotion.panelTransformEnabled
                    NumberAnimation {
                        duration: panelSurface.entered
                            ? ValoraMotion.panelEnterDuration : ValoraMotion.panelExitDuration
                        easing.type: panelSurface.entered ? ValoraMotion.easeEnter : ValoraMotion.easeExit
                    }
                }
            }

            Behavior on opacity {
                enabled: ValoraMotion.panelMotionEnabled
                NumberAnimation {
                    duration: panelSurface.entered
                        ? ValoraMotion.panelEnterDuration : ValoraMotion.panelExitDuration
                    easing.type: panelSurface.entered ? ValoraMotion.easeEnter : ValoraMotion.easeExit
                }
            }

            // A single content tree adapts to output changes without cloning
            // controls or leaving off-screen, unreachable actions.
            ValoraSceneSwitcher {
                id: sceneDock
                visible: !root.expanded && !quickControls.pickerOpen && root.panelHeight >= 480
                enabled: powerStrip.pending < 0
                anchors.bottom: parent.bottom
                anchors.bottomMargin: root.inset
                anchors.horizontalCenter: parent.horizontalCenter
                width: powerStrip.width
            }

            ValoraPowerStrip {
                id: powerStrip
                anchors {
                    bottom: parent.bottom
                    horizontalCenter: parent.horizontalCenter
                    bottomMargin: sceneDock.visible ? sceneDock.height + root.gap + root.inset : root.inset
                }
                width: Math.min(540, Math.max(1, parent.width - 2 * root.inset))
                enabled: ValoraState.controlCenterOpen && !ValoraState.screenLocked
                warning: ValoraSessionWarnings.packageManagerRunning || ValoraSessionWarnings.downloadRunning
                onExecute: key => {
                    if (!enabled) return
                    panelWindow.hide()
                    switch (key) {
                    case "lock": ValoraSession.lock(); break
                    case "sleep": ValoraSession.suspend(); break
                    case "hibernate": ValoraSession.hibernate(); break
                    case "logout": ValoraSession.logout(); break
                    case "reboot": ValoraSession.reboot(); break
                    case "shutdown": ValoraSession.poweroff(); break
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

                    ValoraControlCenterHeader {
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
                        dateText: root.now.toLocaleDateString(Qt.locale(ValoraI18n.language), "ddd, d MMM") + (ValoraWeather.available ? " · " + ValoraWeather.temperature : "")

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
                        columnSpacing: ValoraTheme.spacing

                        ValoraSurface {
                            readonly property int padding: root.expanded ? ValoraTheme.spacing : 0
                            transparentIdle: !root.expanded
                            Layout.preferredWidth: root.compactPanel ? -1 : 380
                            Layout.fillWidth: true
                            // A Bluetooth/Wi-Fi picker needs the whole row;
                            // there is still only one live Quick Controls tree.
                            Layout.columnSpan: quickControls.pickerOpen && !root.compactPanel ? root.dashboardColumns : 1
                            Layout.fillHeight: !root.compactPanel
                            Layout.maximumHeight: !root.expanded ? quickControls.implicitHeight + 2 * padding : Infinity
                            Layout.preferredHeight: !root.expanded ? quickControls.implicitHeight + 2 * padding : Math.max(520, quickControls.implicitHeight + 68)
                            surfaceRadius: ValoraTheme.radiusHero
                            raised: root.expanded
                            showSheen: root.expanded
                            showInnerRim: root.expanded
                            idleColor: ValoraTheme.surfaceRaised
                            idleBorderColor: ValoraTheme.borderFaint

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: parent.padding
                                spacing: ValoraTheme.spacingSmall

                                RowLayout {
                                    visible: root.expanded && !quickControls.pickerOpen
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: visible ? 30 : 0

                                    Text {
                                        text: qsTr("Quick Controls")
                                        color: ValoraTheme.text
                                        font.pixelSize: ValoraTheme.typeClock
                                        font.weight: Font.DemiBold
                                    }

                                    Item { Layout.fillWidth: true }

                                    Text {
                                        text: ValoraScenes.autoSceneActive ? qsTr("Automatic") : qsTr("Manual")
                                        color: ValoraScenes.autoSceneActive ? ValoraTheme.accent : ValoraTheme.textFaint
                                        font.pixelSize: ValoraTheme.typeTiny
                                        font.weight: Font.Medium
                                    }
                                }

                                ValoraQuickControls {
                                    id: quickControls
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: implicitHeight
                                    screen: panelWindow.screen
                                    tileColumns: 2
                                    drawer: !root.expanded
                                    showTileLabels: root.panelHeight >= 610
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
                            spacing: ValoraTheme.spacing

                            ValoraControlCenterMediaCard {
                                Layout.fillWidth: true
                                Layout.preferredHeight: implicitHeight

                                mediaAvailable: ValoraMedia.available
                                playing: ValoraMedia.isPlaying
                                canGoPrevious: ValoraMedia.canGoPrevious
                                canTogglePlaying: ValoraMedia.canTogglePlaying
                                canGoNext: ValoraMedia.canGoNext
                                progress: ValoraMedia.progress
                                artUrl: ValoraMedia.artUrl
                                playerName: ValoraMedia.available ? ValoraMedia.playerName : ""
                                title: ValoraMedia.available && ValoraMedia.title.length > 0
                                    ? ValoraMedia.title : qsTr("Nothing playing")
                                subtitle: ValoraMedia.available
                                    ? (ValoraMedia.artist.length > 0 ? ValoraMedia.artist : ValoraMedia.playerName)
                                    : qsTr("Media controls")
                                elapsedText: ValoraMedia.length > 0
                                    ? ValoraMedia.formatTime(ValoraMedia.position)
                                    : "--:--"
                                totalText: ValoraMedia.length > 0
                                    ? ValoraMedia.formatTime(ValoraMedia.length)
                                    : "—"

                                onOpenRequested: ValoraState.toggleSurface("mediaOverlay")
                                onPreviousRequested: ValoraMedia.previous()
                                onTogglePlayingRequested: ValoraMedia.togglePlaying()
                                onNextRequested: ValoraMedia.next()
                            }

                            ValoraControlCenterActionDock {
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

                        ValoraNotificationCenter {
                            visible: !quickControls.pickerOpen
                            Layout.fillWidth: true
                            Layout.columnSpan: root.dashboardColumns === 2 ? 2 : 1
                            Layout.preferredWidth: root.compactPanel ? -1 : 280
                            Layout.fillHeight: !root.compactPanel || !root.expanded
                            Layout.preferredHeight: !root.expanded ? (root.panelHeight < 610 ? 86 : 156) : root.compactPanel ? 260 : 520
                            Layout.minimumWidth: 0
                        }
                    }

                    ValoraSceneSwitcher {
                        visible: !root.expanded && !quickControls.pickerOpen && !sceneDock.visible
                        Layout.fillWidth: true
                        Layout.preferredHeight: visible ? implicitHeight : 0
                    }

                    ValoraControlCenterFooter {
                        visible: root.expanded || root.privacyActive
                        Layout.fillWidth: true
                        Layout.preferredHeight: implicitHeight
                        privacyActive: root.privacyActive
                        systemIdentity: root.systemIdentity

                        onReloadRequested: ValoraSession.reloadDesktop()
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
            spacing: ValoraTheme.spacingSmall

            ValoraIcon { text: sectionLabel.icon; iconSize: 12; color: ValoraTheme.textFaint }
            Text {
                text: sectionLabel.label.toUpperCase()
                color: ValoraTheme.textFaint
                font.pixelSize: ValoraTheme.typeTiny
                font.weight: Font.DemiBold
                font.letterSpacing: 0.7
            }
            Item { Layout.fillWidth: true }
            Rectangle { Layout.preferredWidth: 44; Layout.preferredHeight: 1; color: ValoraTheme.borderFaint }
        }
    }
}
