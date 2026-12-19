import QtQuick
import Quickshell

import qs.modules.valora
import qs.modules.valora.config
import qs.modules.valora.services

// Valora's Hyprland integration composition. The active family resolves only
// Valora-owned presentation and service types at shell startup. Stateful
// product surfaces bind to stable registry ids so state, lifecycle policy and
// future placement metadata have one shared identity.
Scope {
    readonly property bool desktopStyleReady: ValoraDesktopStyle.ready
    // Keep the updater singleton alive with the product runtime rather than
    // lazily creating it only after the About page is opened.
    readonly property bool updaterAutomatic: ValoraUpdater.automaticUpdates
    Binding { target: ValoraFocusTime; property: "locked"; value: ValoraState.screenLocked }

    Binding { target: ValoraNotifications; property: "focusActive"; value: ValoraState.focusDeadline > 0 }
    Timer {
        running: ValoraState.focusDeadline > 0
        repeat: true
        interval: 1000
        onTriggered: {
            if (Date.now() >= ValoraState.focusDeadline) {
                ValoraState.focusDeadline = 0
                ValoraState.focusRemaining = 1500
            }
        }
    }

    Component.onCompleted: ValoraAutostart.runOnce()

    ValoraPanelLoader { component: ValoraRuntimeProbe {} }
    ValoraPanelLoader { component: ValoraSurfaceRouter {} }
    ValoraPanelLoader { component: ValoraBackground {} }
    ValoraPanelLoader { component: ValoraDesktopCanvas {} }
    ValoraPanelLoader { extraCondition: !ValoraConfig.barVertical; component: ValoraBar {} }
    ValoraPanelLoader { extraCondition: ValoraConfig.barVertical; component: ValoraVerticalBar {} }
    ValoraPanelLoader { extraCondition: ValoraConfig.dockEnabled; component: ValoraDock {} }
    ValoraPanelLoader { component: ValoraLock {} }
    ValoraPanelLoader { component: ValoraNotificationPopup {} }
    ValoraPanelLoader { surfaceId: "osd"; component: ValoraOsd {} }
    ValoraPanelLoader { surfaceId: "osk"; component: ValoraOnScreenKeyboard {} }
    ValoraPanelLoader { surfaceId: "overlay"; component: ValoraOverlay {} }
    ValoraPanelLoader { surfaceId: "overview"; component: ValoraOverview {} }
    ValoraPanelLoader { component: ValoraPolkit {} }
    ValoraPanelLoader { surfaceId: "regionSelector"; component: ValoraRegionSelector {} }
    ValoraPanelLoader { component: ValoraScreenCorners {} }
    ValoraPanelLoader { surfaceId: "screenTranslator"; component: ValoraScreenTranslator {} }

    ValoraPanelLoader { surfaceId: "launcher"; component: ValoraLauncher {} }
    ValoraPanelLoader { surfaceId: "controlCenter"; component: ValoraControlCenter {} }
    ValoraPanelLoader { surfaceId: "radioPanel"; component: ValoraRadioPanel {} }
    ValoraPanelLoader { surfaceId: "settings"; component: ValoraSettings {} }
    ValoraPanelLoader { surfaceId: "displaySettings"; component: ValoraDisplaySettings {} }
    ValoraPanelLoader { component: ValoraIntro {} }
    ValoraPanelLoader { component: ValoraNewYearCelebration {} }
    ValoraPanelLoader { component: ValoraLanguageWelcome {} }
    ValoraPanelLoader { surfaceId: "mediaOverlay"; component: ValoraMediaOverlay {} }
    ValoraPanelLoader { surfaceId: "calendar"; component: ValoraDayPanel {} }
    ValoraPanelLoader { surfaceId: "wallpaper"; component: ValoraWallpaperSelector {} }
    ValoraPanelLoader { surfaceId: "desktopMenu"; component: ValoraDesktopMenu {} }
    ValoraPanelLoader { surfaceId: "session"; component: ValoraSessionScreen {} }
    ValoraPanelLoader { surfaceId: "taskManager"; component: ValoraTaskManager {} }

    ValoraPanelLoader { component: ValoraDropShelfPanel {} }
    ValoraPanelLoader { component: ValoraScreenFrame {} }
}
