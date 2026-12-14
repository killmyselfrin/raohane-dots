import QtQuick
import qs.modules.raohane.config
import qs.modules.raohane.services

// One clock for all visible glass zones on an output. Hidden bars and
// reduced motion keep a static material without an active animation.
QtObject {
    id: root

    required property bool onScreen
    readonly property bool enabled: RaohaneConfig.barChromaticFlow && RaohaneConfig.barShowBackground
    readonly property bool animating: enabled && onScreen && RaohaneMotion.enabled
        && !RaohanePerformance.gameModeActive
    readonly property color primary: (RaohaneTheme.wallpaperAdaptiveThemeActive || RaohaneTheme.hasMaterialOverride("primary"))
        ? RaohaneTheme.accent : RaohaneConfig.wallpaperFlowColorA
    readonly property color secondary: (RaohaneTheme.wallpaperAdaptiveThemeActive || RaohaneTheme.hasMaterialOverride("secondary"))
        ? RaohaneTheme.accentSecondary : RaohaneConfig.wallpaperFlowColorB

    property real phase: 0
    NumberAnimation on phase {
        running: root.animating
        loops: Animation.Infinite
        from: 0
        to: 1
        duration: RaohaneConfig.barChromaticSeconds * 1000
        easing.type: Easing.Linear
    }
}
