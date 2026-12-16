pragma ComponentBehavior: Bound

import QtQuick

import qs.modules.valora.services

// The two system panels use one frame. It remains readable with compositor
// blur disabled: the tint and isolated top highlight do not sample windows.
ValoraSurface {
    id: root

    readonly property bool opaqueFallback: ValoraPerformance.gameModeActive
    readonly property color pigment: ValoraTheme.accent
    readonly property color matte: ValoraTheme.background

    raised: true
    surfaceRadius: ValoraTheme.radiusHero
    idleColor: opaqueFallback ? Qt.rgba(matte.r, matte.g, matte.b, 1) : ValoraTheme.surface
    idleBorderColor: ValoraTheme.borderFaint
    showSheen: true
    showInnerRim: true
    clip: true

    Rectangle {
        anchors.fill: parent
        radius: root.surfaceRadius
        visible: !ValoraTheme.mattePreset && !root.opaqueFallback && ValoraTheme.sheenEnabled
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.rgba(root.pigment.r, root.pigment.g, root.pigment.b, 0.085)
            }
            GradientStop {
                position: 0.38
                color: Qt.rgba(root.pigment.r, root.pigment.g, root.pigment.b, 0)
            }
            GradientStop {
                position: 1
                color: Qt.rgba(root.pigment.r, root.pigment.g, root.pigment.b, 0)
            }
        }
    }
}
