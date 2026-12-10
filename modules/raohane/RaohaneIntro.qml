import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.raohane.config

Scope {
    id: root

    readonly property var focusedScreen: Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]
    readonly property string logoUrl: RaohanePaths.fileUrl(
        RaohanePaths.join(RaohanePaths.assetsPath, "icons/raohane-emblem.png"))

    function finish(): void {
        reveal.stop()
        RaohaneStartupState.finishIntro()
    }

    PanelWindow {
        id: window
        visible: RaohaneStartupState.introVisible && !RaohaneState.screenLocked
        screen: root.focusedScreen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "quickshell:raohane-intro"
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
                curtainOpacity = 1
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
        property real curtainOpacity: 1

        Rectangle {
            anchors.fill: parent
            color: RaohaneTheme.background
        }

        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width * 0.62, 560) * (0.82 + window.logoOpacity * 0.18)
            height: width
            radius: width / 2
            color: "transparent"
            border.width: 1
            border.color: RaohaneTheme.accentBorder
            opacity: window.logoOpacity * 0.42
        }

        Column {
            anchors.centerIn: parent
            spacing: 22

            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(148, window.width * 0.22)
                height: width
                source: root.logoUrl
                sourceSize: Qt.size(320, 320)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                opacity: window.logoOpacity
                scale: 0.94 + window.logoOpacity * 0.06
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "RAOHANE"
                color: RaohaneTheme.text
                font.pixelSize: Math.min(44, Math.max(28, window.width * 0.035))
                font.weight: Font.Light
                font.letterSpacing: 12
                opacity: window.wordmarkOpacity
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Your desktop, your atmosphere")
                color: RaohaneTheme.textMuted
                font.pixelSize: 12
                opacity: window.wordmarkOpacity
            }
        }

        Text {
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottomMargin: 30
            text: qsTr("Press any key or click to continue")
            color: RaohaneTheme.textFaint
            font.pixelSize: 10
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

        SequentialAnimation {
            id: reveal
            NumberAnimation { target: window; property: "logoOpacity"; from: 0; to: 1; duration: 720; easing.type: Easing.OutCubic }
            NumberAnimation { target: window; property: "wordmarkOpacity"; from: 0; to: 1; duration: 580; easing.type: Easing.OutCubic }
            PauseAnimation { duration: 1900 }
            NumberAnimation { target: window; property: "curtainOpacity"; from: 1; to: 0; duration: 360 }
            onFinished: root.finish()
        }

        Rectangle {
            anchors.fill: parent
            color: RaohaneTheme.background
            opacity: 1 - window.curtainOpacity
            visible: false
        }
    }
}
