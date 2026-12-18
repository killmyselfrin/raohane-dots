pragma Singleton

import QtQuick
import Quickshell.Services.UPower
import qs.modules.valora.services

QtObject {
    id: root

    // One motion language for the entire shell. The persisted Style Studio
    // scale stays authoritative; Scenes only apply a temporary cadence factor
    // and never rewrite the user's motion preference.
    readonly property real motionScale: ValoraTheme.motionScale
    readonly property string sceneMotionHint: String(ValoraScenes.activePolicy?.motionHint ?? "balanced")
    readonly property real sceneDurationFactor: sceneMotionHint === "fast" ? 0.72
        : sceneMotionHint === "quiet" ? 0.82
        : 1.0
    readonly property bool enabled: motionScale > 0.001

    // Transform motion is intentionally stricter than color/opacity motion.
    // Scale and translation force more scene-graph work on translucent shell
    // surfaces, so the reduced-motion end of Style Studio disables those
    // transforms while still allowing cheap visual feedback to remain useful.
    // Scene cadence does not alter this threshold; Gaming's Game Mode remains
    // responsible for disabling expensive transforms where appropriate.
    readonly property bool conserving: UPower.onBattery && UPower.displayDevice.ready
        && UPower.displayDevice.percentage <= 0.20
    readonly property bool transformMotionEnabled: motionScale > 0.05 && !conserving && !ValoraPerformance.gameModeActive

    readonly property int micro: Math.max(0, Math.round(ValoraTheme.animationFast * sceneDurationFactor))
    readonly property int standard: Math.max(0, Math.round(ValoraTheme.animationDuration * sceneDurationFactor))
    readonly property int relaxed: Math.max(0, Math.round(ValoraTheme.animationSlow * sceneDurationFactor))
    readonly property int enter: Math.max(0, Math.round(ValoraTheme.animationSlow * 1.08 * sceneDurationFactor))

    // Small cadence used by Settings and other dense surfaces. Keep the delay
    // short enough that staggered content still feels immediate rather than
    // theatrical. It scales with the user's persisted motion preference and
    // the temporary Scene cadence.
    // Primary shell panels share one open/close cadence and hold lifetime.
    // Animation is opt-out for low-motion preferences and active Game Mode.
    // Only opacity is animated by default; small translations stay disabled
    // when reducing motion so translucent full-screen surfaces remain cheap.
    readonly property bool panelMotionEnabled: enabled && !ValoraPerformance.gameModeActive
    readonly property bool panelTransformEnabled: transformMotionEnabled && !ValoraPerformance.gameModeActive
    readonly property int panelEnterDuration: panelMotionEnabled ? standard : 0
    readonly property int panelExitDuration: panelMotionEnabled
        ? Math.max(0, Math.round(standard * 0.70))
        : 0
    readonly property int panelHoldDuration: panelExitDuration > 0 ? panelExitDuration + 24 : 1

    readonly property int staggerStep: Math.max(0, Math.round(22 * motionScale * sceneDurationFactor))
    readonly property int selectionTravel: Math.max(1, Math.round(standard * 1.08))

    // Compatibility aliases used by larger surfaces. Keeping these aliases here
    // prevents individual components from inventing their own timing language.
    readonly property int shortDuration: micro
    readonly property int mediumDuration: standard
    readonly property int longDuration: relaxed

    readonly property int easeStandard: Easing.OutCubic
    readonly property int easeEmphasized: Easing.OutQuart
    readonly property int easeEnter: Easing.OutQuart
    readonly property int easeExit: Easing.InCubic

    readonly property real pressScale: 0.968
    readonly property real softPressScale: 0.984
    readonly property real hoverScale: 1.01
    readonly property real subtleHoverScale: 1.004
    readonly property real disabledOpacity: 0.42
}
