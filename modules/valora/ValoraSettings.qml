import QtQuick
import QtQuick.Effects
import qs.modules.valora.services
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.valora.config

Scope {
    id: root

    readonly property var focusedScreen: Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]

    Component.onDestruction: ValoraFocusGrab.removeDismissable(panelWindow)

    PanelWindow {
        id: panelWindow

        property bool presented: false

        visible: presented
        screen: root.focusedScreen
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "quickshell:valora-settings"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: ValoraState.settingsOpen
            ? WlrKeyboardFocus.OnDemand
            : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        function present(): void {
            closeTimer.stop()
            const firstPresentation = !panelWindow.presented
            panelWindow.presented = true
            if (firstPresentation)
                workspace.entered = false
            Qt.callLater(() => {
                if (ValoraState.settingsOpen)
                    workspace.entered = true
            })
        }

        function dismissVisual(): void {
            workspace.entered = false
            closeTimer.restart()
        }

        function hide(): void {
            settingsSearch.clear()
            if (ValoraState.settingsOpen)
                ValoraState.setPrimaryOpen("settings", false)
            else
                panelWindow.dismissVisual()
        }

        Component.onCompleted: {
            if (ValoraState.settingsOpen)
                panelWindow.present()
        }

        Connections {
            target: ValoraState

            function onSettingsOpenChanged(): void {
                if (ValoraState.settingsOpen) {
                    panelWindow.present()
                } else if (panelWindow.presented) {
                    settingsSearch.clear()
                    panelWindow.dismissVisual()
                }
            }
        }

        Timer {
            id: closeTimer
            interval: ValoraMotion.panelHoldDuration
            repeat: false
            onTriggered: panelWindow.presented = false
        }

        onVisibleChanged: {
            if (visible)
                ValoraFocusGrab.addDismissable(panelWindow)
            else
                ValoraFocusGrab.removeDismissable(panelWindow)
        }

        Connections {
            target: ValoraFocusGrab
            function onDismissed(): void { panelWindow.hide() }
        }

        Rectangle {
            anchors.fill: parent
            color: "transparent"

            MouseArea {
                anchors.fill: parent
                onClicked: panelWindow.hide()
            }
        }

        ValoraSurface {
            id: workspace
            property bool entered: false

            width: Math.min(parent.width - 64, 1130)
            height: Math.min(parent.height - 96, 790)
            property real dx: 0
            property real dy: 0
            readonly property real roomX: (parent.width - width) / 2
            readonly property real roomY: (parent.height - height) / 2
            x: roomX + Math.max(-roomX, Math.min(roomX, dx))
            y: roomY + Math.max(-roomY, Math.min(roomY, dy))
            surfaceRadius: ValoraTheme.radiusLarge
            raised: true
            showSheen: false
            showInnerRim: false
            idleColor: Qt.rgba(
                ValoraTheme.backgroundElevated.r,
                ValoraTheme.backgroundElevated.g,
                ValoraTheme.backgroundElevated.b,
                1
            )
            border.color: ValoraTheme.borderFaint
            clip: true
            opacity: entered ? 1 : 0
            focus: ValoraState.settingsOpen

            Loader {
                id: wallpaperBackdrop
                anchors.fill: parent
                anchors.margins: 1
                active: ValoraConfig.style.frostedWallpaper === true
                    && !ValoraPerformance.gameModeActive && GraphicsInfo.api !== GraphicsInfo.Software
                sourceComponent: Image {
                    readonly property string path: ValoraConfig.wallpaperPath || ValoraPaths.defaultWallpaperPath
                    source: ValoraWallpapers.isVideo(path)
                        ? ValoraWallpapers.generatedVideoPosterUrl(path) : ValoraPaths.fileUrl(path)
                    sourceSize.width: 640
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    opacity: 0.32
                    layer.enabled: true
                    layer.effect: ValoraConfig.style.liquidGlass ? liquid : frost
                }
                Component {
                    id: liquid
                    ShaderEffect {
                        property real aspect: width / Math.max(1, height)
                        property variant source
                        fragmentShader: Qt.resolvedUrl("shaders/liquid.frag.qsb")
                    }
                }
                Component {
                    id: frost
                    MultiEffect {
                        blurEnabled: true
                        blur: 1
                        blurMax: 48
                        autoPaddingEnabled: false
                    }
                }
            }

            transform: Translate {
                y: workspace.entered || !ValoraMotion.panelTransformEnabled ? 0 : 10
                Behavior on y {
                    enabled: ValoraMotion.panelTransformEnabled
                    NumberAnimation {
                        duration: workspace.entered
                            ? ValoraMotion.panelEnterDuration : ValoraMotion.panelExitDuration
                        easing.type: workspace.entered ? ValoraMotion.easeEnter : ValoraMotion.easeExit
                    }
                }
            }

            Behavior on opacity {
                enabled: ValoraMotion.panelMotionEnabled
                NumberAnimation {
                    duration: workspace.entered
                        ? ValoraMotion.panelEnterDuration : ValoraMotion.panelExitDuration
                    easing.type: workspace.entered ? ValoraMotion.easeEnter : ValoraMotion.easeExit
                }
            }

            ValoraSettingsContentV3 {
                id: settingsContent
                wallpaperVisible: wallpaperBackdrop.active && wallpaperBackdrop.item?.status === Image.Ready
                anchors.fill: parent
                anchors.topMargin: 52
            }

            Text {
                font.family: ValoraTheme.interfaceFont
                x: 22
                y: 18
                width: Math.max(0, workspace.width - settingsSearch.width - 110)
                height: 24
                text: qsTr("Settings")
                color: ValoraTheme.text
                font.pixelSize: 13
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            MouseArea {
                id: titleDrag
                width: Math.max(0, settingsSearch.x - 6)
                height: 56
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                property point start
                onPressed: mouse => start = Qt.point(mouse.x, mouse.y)
                onPositionChanged: mouse => {
                    if (!pressed) return
                    workspace.dx = Math.max(-workspace.roomX, Math.min(workspace.roomX, workspace.x - workspace.roomX + mouse.x - start.x))
                    workspace.dy = Math.max(-workspace.roomY, Math.min(workspace.roomY, workspace.y - workspace.roomY + mouse.y - start.y))
                }
                onDoubleClicked: { workspace.dx = 0; workspace.dy = 0 }
            }

            ValoraIconButton {
                z: 50
                anchors { top: parent.top; right: parent.right; topMargin: 17; rightMargin: 52 }
                buttonSize: 28
                iconSize: 16
                icon: "undo"
                Accessible.name: qsTr("Undo last control change")
                transparentIdle: true
                enabled: ValoraConfig.lastControlEdit !== null
                onClicked: ValoraConfig.undoControlEdit()
            }

            ValoraSettingsSearch {
                id: settingsSearch
                visible: true
                z: 50
                width: Math.min(690, Math.max(160, workspace.width - 275))
                maximumResultsHeight: Math.max(120, workspace.height - 110)
                height: 34
                anchors {
                    top: parent.top
                    right: parent.right
                    topMargin: 15
                    rightMargin: 92
                }
                opacity: workspace.entered ? 1 : 0

                transform: Translate {
                    y: workspace.entered || !ValoraMotion.transformMotionEnabled ? 0 : -5
                    Behavior on y {
                        NumberAnimation {
                            duration: ValoraMotion.standard
                            easing.type: ValoraMotion.easeEmphasized
                        }
                    }
                }

                Behavior on opacity {
                    NumberAnimation { duration: ValoraMotion.standard }
                }
            }

            ValoraIconButton {
                z: 50
                anchors {
                    top: parent.top
                    right: parent.right
                    topMargin: 17
                    rightMargin: 18
                }
                buttonSize: 28
                iconSize: 13
                icon: "close"
                transparentIdle: true
                showSheen: false
                opacity: workspace.entered ? 1 : 0
                onClicked: panelWindow.hide()

                Behavior on opacity {
                    NumberAnimation { duration: ValoraMotion.standard }
                }
            }

            Keys.onPressed: event => {
                if (settingsSearch.visible && (event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_F) {
                    settingsSearch.focusSearch()
                    event.accepted = true
                } else if (event.key === Qt.Key_Escape) {
                    if (settingsSearch.visible && settingsSearch.query.length > 0) {
                        settingsSearch.clear()
                        workspace.forceActiveFocus()
                    } else {
                        panelWindow.hide()
                    }
                    event.accepted = true
                }
            }
        }
    }
}
