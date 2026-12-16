pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.modules.valora.config

Singleton {
    id: root

    property bool ready: false
    property bool startupAllowed: false
    property bool stateDirectoryReady: false
    property bool completed: false
    property bool active: false
    property int step: 0
    readonly property int totalSteps: 10

    signal finished()

    function maybeShowWelcome(): void {
        if (!root.ready || root.completed || root.active || !root.startupAllowed || ValoraState.screenLocked)
            return
        // Recheck when the callback runs: the user might start/finish the
        // tour, lock the session or explicitly dismiss Welcome meanwhile.
        Qt.callLater(() => {
            if (!root.ready || root.completed || root.active || !root.startupAllowed || ValoraState.screenLocked)
                return
            ValoraState.setPrimaryOpen("welcome", true)
        })
    }

    function writeState(value: string): void {
        if (root.stateDirectoryReady)
            stateFile.setText(value)
    }

    function markCompleted(): void {
        root.completed = true
        root.writeState("completed\n")
    }

    function closeTourSurfaces(): void {
        ValoraState.closePrimarySurfaces("")
        ValoraState.mediaOverlayOpen = false
    }

    function applyStep(): void {
        if (!root.active)
            return

        root.closeTourSurfaces()

        switch (root.step) {
        case 0: // Bar
        case 1: // Dock
            break
        case 2: // Launcher
            ValoraState.setPrimaryOpen("launcher", true)
            break
        case 3: // Control Center
            ValoraState.setPrimaryOpen("controlCenter", true)
            break
        case 4: // Overview
            ValoraState.setPrimaryOpen("overview", true)
            break
        case 5: // Wallpaper selector
            ValoraState.wallpaperSelectorTarget = "wallpaper"
            ValoraState.setPrimaryOpen("wallpaper", true)
            break
        case 6: // Settings
            ValoraSettingsRouter.request("themes", "")
            break
        case 7: // Context Island
            break
        case 8: // Session screen
            ValoraState.setPrimaryOpen("session", true)
            break
        case 9: // Finish
            break
        default:
            console.warn("[ValoraOnboarding] Unknown step:", root.step)
            break
        }
    }

    function start(): void {
        if (root.active)
            return
        // Publish tour state before closing Welcome: on-demand unloading
        // may destroy the calling button as soon as welcomeOpen flips false.
        root.active = true
        root.step = 0
        root.applyStep()
    }

    function replay(): void {
        root.start()
    }

    function next(): void {
        if (!root.active)
            return
        if (root.step >= root.totalSteps - 1) {
            root.complete()
            return
        }
        root.step += 1
        root.applyStep()
    }

    function previous(): void {
        if (!root.active || root.step <= 0)
            return
        root.step -= 1
        root.applyStep()
    }

    function complete(): void {
        // Skipping an explicitly reopened Welcome must still close it, even
        // when the initial onboarding was already completed previously.
        // Persist completion before closing the on-demand Welcome scope.
        root.active = false
        root.markCompleted()
        root.closeTourSurfaces()
        root.finished()
    }

    function skip(): void {
        root.complete()
    }

    function reset(): void {
        root.active = false
        root.step = 0
        root.completed = false
        root.closeTourSurfaces()
        root.writeState("")
        ValoraState.setPrimaryOpen("welcome", true)
    }

    Process {
        id: ensureStateDirectory
        command: ["mkdir", "-p", ValoraPaths.stateDirectory]

        onExited: (exitCode, exitStatus) => {
            root.stateDirectoryReady = exitCode === 0
            if (!root.stateDirectoryReady) {
                console.warn("[ValoraOnboarding] Could not prepare state directory")
                root.ready = true
                root.completed = false
                root.maybeShowWelcome()
                return
            }
            stateFile.reload()
        }
    }

    FileView {
        id: stateFile
        path: ValoraPaths.welcomeStateFile

        onLoaded: {
            if (!root.stateDirectoryReady)
                return
            root.completed = stateFile.text().trim() === "completed"
            root.ready = true
            root.maybeShowWelcome()
        }

        onLoadFailed: error => {
            if (!root.stateDirectoryReady)
                return
            if (error !== FileViewError.FileNotFound)
                console.warn("[ValoraOnboarding] Could not read onboarding state:", error)
            root.completed = false
            root.ready = true
            root.maybeShowWelcome()
        }
    }

    Connections {
        target: ValoraState

        function onScreenLockedChanged(): void {
            if (ValoraState.screenLocked) {
                if (root.active)
                    root.closeTourSurfaces()
                return
            }

            if (root.active)
                root.applyStep()
            else
                root.maybeShowWelcome()
        }
    }

    Component.onCompleted: ensureStateDirectory.running = true
}
