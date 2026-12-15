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
        RaohanePaths.join(RaohanePaths.assetsPath, "icons/velora.svg"))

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
                color: RaohaneTheme.background
            }

        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 36, 580)
            scale: 0.96 + window.logoOpacity * 0.04
            height: Math.min(parent.height - 60, 364)
            radius: RaohaneTheme.radiusHero
            color: RaohaneTheme.surfaceDeep
            opacity: window.logoOpacity
        }

        Column {
            anchors.centerIn: parent
            spacing: 22

            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(110, window.width * 0.22, window.height * 0.2)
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
                text: "VELORA"
                color: RaohaneTheme.text
                font.pixelSize: Math.min(44, Math.max(28, window.width * 0.035))
                font.weight: Font.DemiBold
                font.letterSpacing: 5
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
            text: qsTr("Click or press any key to continue")
            color: RaohaneTheme.textFaint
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
            NumberAnimation { target: window; property: "logoOpacity"; from: 0; to: 1; duration: 720; easing.type: Easing.OutCubic }
            NumberAnimation { target: window; property: "wordmarkOpacity"; from: 0; to: 1; duration: 580; easing.type: Easing.OutCubic }
            PauseAnimation { duration: 1900 }
            NumberAnimation { target: window.contentItem; property: "opacity"; from: 1; to: 0; duration: 360 }
            onFinished: root.finish()
        }

    }
}
