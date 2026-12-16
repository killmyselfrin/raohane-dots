import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.valora.config

Scope {
    id: root

    readonly property var focusedScreen: Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]
    function finish(): void {
        reveal.stop()
        ValoraStartupState.finishIntro()
    }

    PanelWindow {
        id: window
        visible: ValoraStartupState.introVisible && !ValoraState.screenLocked
        screen: root.focusedScreen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "quickshell:valora-intro"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        onVisibleChanged: {
            if (visible) {
                logoOpacity = 0
                wordmarkOpacity = 0
                window.contentItem.opacity = 1
                Qt.callLater(() => {
                    if (window.visible)
                        reveal.restart()
                })
            } else {
                reveal.stop()
            }
        }

        property real logoOpacity: 0
        property real wordmarkOpacity: 0

        FocusScope {
            id: introFocus
            anchors.fill: parent
            focus: window.visible

            Rectangle {
                anchors.fill: parent
                color: ValoraTheme.background
            }

        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height) * 0.74
            height: width
            radius: width / 2
            color: ValoraTheme.accent
            opacity: window.logoOpacity * 0.045
        }

        Column {
            anchors.centerIn: parent
            spacing: 12

            ValoraDesktopVelaWidget {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 154
                height: 138
                flutter: window.visible && ValoraMotion.panelTransformEnabled
                airborne: window.logoOpacity < 1
                opacity: window.logoOpacity
                scale: ValoraMotion.panelTransformEnabled ? 0.55 + window.logoOpacity * 0.45 : 1
                rotation: ValoraMotion.panelTransformEnabled ? 18 * (window.logoOpacity - 1) : 0
                transform: Translate {
                    x: ValoraMotion.panelTransformEnabled ? -160 * (1 - window.logoOpacity) : 0
                    y: ValoraMotion.panelTransformEnabled ? 45 * Math.sin(window.logoOpacity * 6.283) : 0
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "VALORA"
                color: ValoraTheme.text
                font.pixelSize: Math.min(44, Math.max(28, window.width * 0.035))
                font.weight: Font.DemiBold
                font.letterSpacing: 5
                opacity: window.wordmarkOpacity
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Welcome to Valora")
                color: ValoraTheme.textMuted
                font.pixelSize: 12
                opacity: window.wordmarkOpacity
            }
        }

        Text {
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottomMargin: 30
            text: qsTr("Click or press any key to continue")
            color: ValoraTheme.textFaint
            font.pixelSize: 12
            opacity: window.wordmarkOpacity
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.finish()
        }

            Keys.onPressed: event => {
                root.finish()
                event.accepted = true
            }
        }

        SequentialAnimation {
            id: reveal
            NumberAnimation { target: window; property: "logoOpacity"; from: 0; to: 1; duration: 1200; easing.type: Easing.InOutSine }
            NumberAnimation { target: window; property: "wordmarkOpacity"; from: 0; to: 1; duration: 580; easing.type: Easing.OutCubic }
            PauseAnimation { duration: 1350 }
            NumberAnimation { target: window.contentItem; property: "opacity"; from: 1; to: 0; duration: 360 }
            onFinished: root.finish()
        }

    }
}
