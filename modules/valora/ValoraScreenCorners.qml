pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.valora.config
import qs.modules.valora.services

// Native fake-screen rounding and hot-corner interaction surface.
Scope {
    id: root

    function actionForCorner(corner: int): string {
        if (corner === ValoraRoundCorner.Corner.TopLeft)
            return "none"
        if (corner === ValoraRoundCorner.Corner.TopRight)
            return "controlCenter"
        if (corner === ValoraRoundCorner.Corner.BottomLeft)
            return ValoraConfig.hotCornerBottomLeftAction
        return ValoraConfig.hotCornerBottomRightAction
    }

    function triggerCorner(corner: int, targetScreen): void {
        ValoraActionRegistry.trigger(root.actionForCorner(corner), targetScreen)
    }

    component CornerWindow: PanelWindow {
        id: cornerWindow

        required property var targetScreen
        required property int corner

        readonly property bool isTopLeft: corner === ValoraRoundCorner.Corner.TopLeft
        readonly property bool isTopRight: corner === ValoraRoundCorner.Corner.TopRight
        readonly property bool isBottomLeft: corner === ValoraRoundCorner.Corner.BottomLeft
        readonly property bool isBottomRight: corner === ValoraRoundCorner.Corner.BottomRight
        readonly property bool isTop: isTopLeft || isTopRight
        readonly property bool isBottom: isBottomLeft || isBottomRight
        readonly property bool isLeft: isTopLeft || isBottomLeft
        readonly property bool isRight: isTopRight || isBottomRight

        readonly property var monitor: Hyprland.monitorFor(screen)
        readonly property bool fullscreen: monitor?.activeWorkspace?.hasFullscreen ?? false
        readonly property bool specialOpen: (monitor?.lastIpcObject?.specialWorkspace?.name ?? "") !== ""
        readonly property bool effectiveFullscreen: fullscreen && !specialOpen
        readonly property bool roundingVisible: ValoraConfig.screenRoundingMode === 1
            || (ValoraConfig.screenRoundingMode === 2 && !effectiveFullscreen)
        readonly property bool interactionActive: ValoraConfig.hotCornersEnabled
            && !effectiveFullscreen
            && !ValoraState.screenLocked

        screen: targetScreen
        visible: roundingVisible || interactionActive
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"

        WlrLayershell.namespace: "quickshell:valora-screen-corners"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            top: cornerWindow.isTop
            bottom: cornerWindow.isBottom
            left: cornerWindow.isLeft
            right: cornerWindow.isRight
        }

        margins {
            right: ValoraConfig.deadPixelWorkaround && cornerWindow.isRight ? -1 : 0
            bottom: ValoraConfig.deadPixelWorkaround && cornerWindow.isBottom ? -1 : 0
        }

        implicitWidth: Math.max(ValoraConfig.screenCornerRadius, ValoraConfig.hotCornerRegionWidth)
        implicitHeight: Math.max(ValoraConfig.screenCornerRadius, ValoraConfig.hotCornerRegionHeight)

        mask: Region {
            item: cornerWindow.interactionActive ? interactionArea : null
        }

        ValoraRoundCorner {
            anchors {
                top: cornerWindow.isTop ? parent.top : undefined
                bottom: cornerWindow.isBottom ? parent.bottom : undefined
                left: cornerWindow.isLeft ? parent.left : undefined
                right: cornerWindow.isRight ? parent.right : undefined
            }
            visible: cornerWindow.roundingVisible
            corner: cornerWindow.corner
            implicitSize: ValoraConfig.screenCornerRadius
            color: "#000000"
        }

        MouseArea {
            id: interactionArea

            width: ValoraConfig.hotCornerRegionWidth
            height: ValoraConfig.hotCornerRegionHeight
            visible: cornerWindow.interactionActive
            enabled: visible
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

            anchors {
                top: cornerWindow.isTop ? parent.top : undefined
                bottom: cornerWindow.isBottom ? parent.bottom : undefined
                left: cornerWindow.isLeft ? parent.left : undefined
                right: cornerWindow.isRight ? parent.right : undefined
            }

            onEntered: {
                if (!cornerWindow.isTop || !ValoraConfig.hotCornerClickless)
                    return
                root.triggerCorner(cornerWindow.corner, cornerWindow.targetScreen)
            }

            onPositionChanged: mouse => {
                if (!cornerWindow.isTop || !ValoraConfig.hotCornerClicklessEnd)
                    return

                const correctX = cornerWindow.isRight
                    ? mouse.x >= interactionArea.width - 2
                    : mouse.x <= 2
                const correctY = mouse.y > ValoraConfig.hotCornerVerticalOffset
                if (correctX && correctY)
                    root.triggerCorner(cornerWindow.corner, cornerWindow.targetScreen)
            }

            onPressed: root.triggerCorner(cornerWindow.corner, cornerWindow.targetScreen)

            onWheel: wheel => {
                if (!ValoraConfig.hotCornerValueScroll)
                    return

                const direction = wheel.angleDelta.y >= 0 ? 1 : -1
                if (cornerWindow.isLeft) {
                    const current = ValoraDisplay.compositeValue(cornerWindow.screen)
                    ValoraDisplay.setComposite(cornerWindow.screen, current + direction * 0.03)
                } else {
                    const current = ValoraAudio.volume
                    const step = current < 0.1 ? 0.01 : 0.02
                    ValoraAudio.setVolume(current + direction * step)
                }
            }

            Rectangle {
                anchors.fill: parent
                visible: ValoraConfig.hotCornerVisualize
                color: ValoraTheme.accentSoft
            }
        }
    }

    Variants {
        model: Quickshell.screens

        Item {
            id: monitorCorners
            required property var modelData

            CornerWindow {
                targetScreen: monitorCorners.modelData
                corner: ValoraRoundCorner.Corner.TopLeft
            }
            CornerWindow {
                targetScreen: monitorCorners.modelData
                corner: ValoraRoundCorner.Corner.TopRight
            }
            CornerWindow {
                targetScreen: monitorCorners.modelData
                corner: ValoraRoundCorner.Corner.BottomLeft
            }
            CornerWindow {
                targetScreen: monitorCorners.modelData
                corner: ValoraRoundCorner.Corner.BottomRight
            }
        }
    }
}
