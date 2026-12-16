import QtQuick
import qs.modules.valora.config
import qs.modules.valora.services

// One clock for all visible glass zones on an output. Hidden bars and
// reduced motion keep a static material without an active animation.
QtObject {
    id: root

    required property bool onScreen
    readonly property bool enabled: ValoraConfig.barChromaticFlow && ValoraConfig.barShowBackground
    readonly property bool animating: enabled && onScreen && ValoraMotion.enabled
        && !ValoraPerformance.gameModeActive
    readonly property color primary: (ValoraTheme.wallpaperAdaptiveThemeActive || ValoraTheme.hasMaterialOverride("primary"))
        ? ValoraTheme.accent : ValoraConfig.wallpaperFlowColorA
    readonly property color secondary: (ValoraTheme.wallpaperAdaptiveThemeActive || ValoraTheme.hasMaterialOverride("secondary"))
        ? ValoraTheme.accentSecondary : ValoraConfig.wallpaperFlowColorB

    property real phase: 0
    NumberAnimation on phase {
        running: root.animating
        loops: Animation.Infinite
        from: 0
        to: 1
        duration: ValoraConfig.barChromaticSeconds * 1000
        easing.type: Easing.Linear
    }
}
