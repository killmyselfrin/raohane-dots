pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.modules.raohane.config
import qs.modules.raohane.services

// Owns the ordering of shell intro and first-run setup. Welcome completion,
// language selection and the optional guided tour remain separate state.
Singleton {
    id: root

    property bool ready: false
    property bool introVisible: false
    property bool introSeen: false
    property bool introEnabled: true
    property bool started: false
    property bool stateFileMissing: false

    readonly property string statePath: RaohanePaths.join(RaohanePaths.stateDirectory, "startup-v1.state")

    function parseState(value: string): void {
        const lines = String(value ?? "").split("\n")
        root.introSeen = lines.includes("intro-seen")
        root.introEnabled = !lines.includes("intro-disabled")
    }

    function tryStart(): void {
        if (!root.ready || root.started || !RaohaneConfig.ready
                || !RaohaneI18n.ready || !RaohaneOnboardingState.ready)
            return
        if (root.stateFileMissing && RaohaneOnboardingState.completed) {
            root.introSeen = true
            root.persist()
        }
        root.started = true
        if (RaohaneState.screenLocked) {
            root.waitingForUnlock = true
            return
        }
        root.presentIntroOrContinue()
    }

    property bool waitingForUnlock: false

    function presentIntroOrContinue(): void {
        if (!root.ready || !root.started || RaohaneState.screenLocked)
            return
        if (root.introEnabled && !root.introSeen
                && RaohaneMotion.enabled && RaohaneMotion.transformMotionEnabled
                && !RaohanePerformance.gameModeActive) {
            root.introVisible = true
            return
        }
        root.finishIntro()
    }

    function finishIntro(): void {
        if (!root.started)
            return
        root.introVisible = false
        if (!root.introSeen) {
            root.introSeen = true
            root.persist()
        }
        root.allowWelcome()
    }

    function allowWelcome(): void {
        if (RaohaneState.screenLocked)
            return
        RaohaneOnboardingState.startupAllowed = true
        RaohaneOnboardingState.maybeShowWelcome()
    }

    function persist(): void {
        if (!root.stateDirectoryReady)
            return
        const lines = []
        if (root.introSeen)
            lines.push("intro-seen")
        if (!root.introEnabled)
            lines.push("intro-disabled")
        stateFile.setText(lines.join("\n") + "\n")
    }

    function replayIntro(): void {
        if (!root.started || RaohaneState.screenLocked)
            return
        RaohaneOnboardingState.startupAllowed = false
        RaohaneState.setPrimaryOpen("welcome", false)
        root.introSeen = false
        root.persist()
        root.introVisible = true
    }

    function setIntroEnabled(enabled: bool): void {
        root.introEnabled = enabled
        root.persist()
        if (!enabled && root.introVisible)
            root.finishIntro()
    }

    property bool stateDirectoryReady: false

    Process {
        id: ensureDirectory
        command: ["mkdir", "-p", RaohanePaths.stateDirectory]
        onExited: (exitCode, exitStatus) => {
            root.stateDirectoryReady = exitCode === 0
            if (!root.stateDirectoryReady) {
                console.warn("[RaohaneStartup] Could not prepare state directory; continuing without persistence")
                root.ready = true
                root.tryStart()
                return
            }
            stateFile.reload()
        }
    }

    FileView {
        id: stateFile
        path: root.statePath
        onLoaded: {
            if (!root.stateDirectoryReady)
                return
            root.stateFileMissing = false
            root.parseState(stateFile.text())
            root.ready = true
            root.tryStart()
        }
        onLoadFailed: error => {
            if (!root.stateDirectoryReady)
                return
            if (error === FileViewError.FileNotFound)
                root.stateFileMissing = true
            else
                console.warn("[RaohaneStartup] Could not read startup state:", error)
            root.parseState("")
            root.ready = true
            root.tryStart()
        }
    }

    Connections {
        target: RaohaneConfig
        function onReadyChanged(): void { root.tryStart() }
    }
    Connections {
        target: RaohaneI18n
        function onReadyChanged(): void { root.tryStart() }
    }
    Connections {
        target: RaohaneOnboardingState
        function onReadyChanged(): void { root.tryStart() }
    }
    Connections {
        target: RaohaneMotion
        function onEnabledChanged(): void {
            if (root.introVisible && !RaohaneMotion.enabled)
                root.finishIntro()
        }
        function onTransformMotionEnabledChanged(): void {
            if (root.introVisible && !RaohaneMotion.transformMotionEnabled)
                root.finishIntro()
        }
    }
    Connections {
        target: RaohanePerformance
        function onGameModeActiveChanged(): void {
            if (root.introVisible && RaohanePerformance.gameModeActive)
                root.finishIntro()
        }
    }
    Connections {
        target: RaohaneState
        function onScreenLockedChanged(): void {
            if (RaohaneState.screenLocked) {
                if (root.introVisible) {
                    root.introVisible = false
                    root.waitingForUnlock = true
                }
                return
            }
            if (root.waitingForUnlock) {
                root.waitingForUnlock = false
                if (!root.introSeen && root.introEnabled)
                    root.presentIntroOrContinue()
                else
                    root.allowWelcome()
            }
        }
    }

    Component.onCompleted: ensureDirectory.running = true
}
