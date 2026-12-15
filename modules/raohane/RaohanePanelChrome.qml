pragma ComponentBehavior: Bound

import QtQuick

import qs.modules.raohane.services

// The two system panels use one frame. It remains readable with compositor
// blur disabled: the tint and isolated top highlight do not sample windows.
RaohaneSurface {
    id: root

    readonly property bool opaqueFallback: RaohanePerformance.gameModeActive
    readonly property color pigment: RaohaneTheme.accent
    readonly property color matte: RaohaneTheme.background

    raised: true
    surfaceRadius: RaohaneTheme.radiusHero
    idleColor: opaqueFallback ? Qt.rgba(matte.r, matte.g, matte.b, 1) : RaohaneTheme.surface
    idleBorderColor: RaohaneTheme.borderFaint
    showSheen: true
    showInnerRim: true
    clip: true

    Rectangle {
        anchors.fill: parent
        radius: root.surfaceRadius
        visible: !RaohaneTheme.mattePreset && !root.opaqueFallback && RaohaneTheme.sheenEnabled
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
