import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.valora.config

Scope {
    id: root

    readonly property var focusedScreen: Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]
    function dismiss(): void {
        if (!window.visible || fade.running)
            return
        reveal.stop()
        if (window.animate)
            fade.start()
        else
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

        readonly property bool animate: ValoraMotion.panelTransformEnabled
        property real flight: 1
        property real titleProgress: 1
        property real spread: 1

        function present(): void {
            if (!visible || fade.running)
                return
            introFocus.forceActiveFocus()
            contentItem.opacity = 1
            if (animate)
                reveal.restart()
            else
                settle()
        }

        function settle(): void {
            reveal.stop()
            flight = titleProgress = spread = 1
        }

        onAnimateChanged: if (visible && !animate) settle()
        onVisibleChanged: {
            if (visible) {
                if (animate)
                    flight = titleProgress = spread = 0
                Qt.callLater(window.present)
            } else {
                reveal.stop()
                fade.stop()
            }
        }

        FocusScope {
            id: introFocus
            anchors.fill: parent
            focus: true

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0; color: ValoraTheme.background }
                    GradientStop { position: 0.46; color: ValoraTheme.backgroundElevated }
                    GradientStop { position: 1; color: ValoraTheme.background }
                }
            }

            // Draw the wing contours only when the size or palette changes.
            // Animate the cached texture as a whole, then let the scene rest.
            Loader {
                active: window.visible
                anchors.fill: parent
                sourceComponent: Canvas {
                    canvasSize: Qt.size(Math.min(1600, width), Math.min(1000, height))
                    readonly property color ink: ValoraTheme.accent
                    readonly property color edge: ValoraTheme.accentBlue
                    onInkChanged: requestPaint()
                    onEdgeChanged: requestPaint()
                    onCanvasSizeChanged: requestPaint()
                    opacity: window.spread
                    scale: 1.16 - window.spread * 0.16
                    onPaint: {
                        const ctx = getContext("2d")
                        const w = canvasSize.width, h = canvasSize.height
                        ctx.reset()
                        ctx.translate(w / 2, h * 0.43)
                        const halo = ctx.createRadialGradient(0, 0, 0, 0, 0, h * 0.55)
                        halo.addColorStop(0, ink)
                        halo.addColorStop(1, "transparent")
                        ctx.globalAlpha = 0.23
                        ctx.fillStyle = halo
                        ctx.fillRect(-w / 2, -h / 2, w, h * 1.1)
                        for (let side = 0; side < 2; ++side) {
                            ctx.scale(-1, 1)
                            for (let i = 0; i < 44; ++i) {
                                const f = i / 43
                                ctx.strokeStyle = i < 28 ? ink : edge
                                ctx.globalAlpha = 0.035 + 0.13 * Math.sin(Math.PI * f)
                                ctx.lineWidth = i % 8 === 0 ? 1.3 : 0.65
                                ctx.beginPath()
                                ctx.moveTo(w * 0.055, 0)
                                ctx.bezierCurveTo(w * 0.21, -h * (0.03 + f * 0.72),
                                    w * (0.32 + f * 0.26), h * (0.47 - f * 0.46),
                                    w * 0.57, -h * (0.24 + f * 0.25))
                                ctx.stroke()
                                ctx.beginPath()
                                ctx.moveTo(w * 0.087, h * 0.07)
                                ctx.bezierCurveTo(w * 0.29, h * (0.12 + f * 0.47),
                                    w * (0.4 - f * 0.24), h * (0.24 - f * 0.38),
                                    w * 0.54, h * (0.06 + f * 0.5))
                                ctx.stroke()
                            }
                        }
                        ctx.fillStyle = ink
                        for (let i = 1; i <= 420; ++i) {
                            ctx.globalAlpha = 0.07 + (i % 7) * 0.045
                            const size = i % 17 === 0 ? 2 : 1
                            ctx.fillRect(w * (Math.sin(i * 19) * 0.5), h * (Math.cos(i * 7.3) * 0.5 + 0.07), size, size)
                        }
                    }
                }
            }

            Column {
                anchors.centerIn: parent
                spacing: 12
                scale: Math.min(1, parent.height / 390, parent.width / 350)

                ValoraDesktopVelaWidget {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 154
                    height: 138
                    flutter: reveal.running && window.animate
                    airborne: window.flight < 0.96
                    opacity: Math.min(1, window.flight * 3)
                    scale: 0.45 + window.flight * 0.55
                    rotation: -22 * Math.sin(window.flight * Math.PI)
                    transform: Translate {
                        x: -window.width * 0.36 * (1 - window.flight)
                        y: window.height * 0.105 * Math.sin(window.flight * 6.283)
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "VALORA"
                    color: ValoraTheme.text
                    font.family: ValoraTheme.interfaceFont
                    font.pixelSize: Math.min(48, Math.max(32, window.width * 0.035))
                    font.weight: Font.DemiBold
                    font.letterSpacing: 8 + 14 * (1 - window.titleProgress)
                    opacity: window.titleProgress
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 56 * window.titleProgress
                    height: 1
                    color: ValoraTheme.accent
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("Welcome to Valora")
                    color: ValoraTheme.textMuted
                    font.family: ValoraTheme.interfaceFont
                    font.pixelSize: 15
                    opacity: window.titleProgress
                }
            }

            Text {
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottomMargin: Math.min(42, parent.height * 0.08)
                text: qsTr("Click or press any key to continue")
                color: ValoraTheme.textMuted
                font.family: ValoraTheme.interfaceFont
                font.pixelSize: 13
                opacity: window.titleProgress
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onClicked: root.dismiss()
            }
            Keys.onPressed: event => {
                event.accepted = true
                root.dismiss()
            }
        }

        ParallelAnimation {
            id: reveal
            NumberAnimation { target: window; property: "flight"; from: 0; to: 1; duration: 1500; easing.type: Easing.InOutCubic }
            NumberAnimation { target: window; property: "spread"; from: 0; to: 1; duration: 2400; easing.type: Easing.OutCubic }
            SequentialAnimation {
                PauseAnimation { duration: 850 }
                NumberAnimation { target: window; property: "titleProgress"; from: 0; to: 1; duration: 1050; easing.type: Easing.OutCubic }
            }
        }

        NumberAnimation {
            id: fade
            target: window.contentItem
            property: "opacity"
            to: 0
            duration: 230
            easing.type: Easing.InOutQuad
            onFinished: ValoraStartupState.finishIntro()
        }
    }
}
