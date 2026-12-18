pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.modules.valora.config
import qs.modules.valora.services

Singleton {
    id: root

    property bool ready: false
    property bool introVisible: false
    property bool introSeen: false
    property bool introEnabled: true
    property bool started: false

    readonly property string statePath: ValoraPaths.join(ValoraPaths.stateDirectory, "startup-v1.state")

    function parseState(value: string): void {
        const lines = String(value ?? "").split("\n")
        root.introSeen = lines.includes("intro-seen")
        root.introEnabled = !lines.includes("intro-disabled")
    }

    function tryStart(): void {
        if (!root.ready || root.started || !ValoraConfig.ready
                || !ValoraI18n.ready)
            return
        root.started = true
        if (ValoraState.screenLocked) {
            root.waitingForUnlock = true
            return
        }
        root.presentIntroOrContinue()
    }

    property bool waitingForUnlock: false

    function presentIntroOrContinue(): void {
        if (!root.ready || !root.started || ValoraState.screenLocked)
            return
        if (root.introEnabled && !root.introSeen
                && ValoraMotion.enabled && ValoraMotion.transformMotionEnabled
                && !ValoraPerformance.gameModeActive) {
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
        if (!root.started || ValoraState.screenLocked)
            return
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
        command: ["mkdir", "-p", ValoraPaths.stateDirectory]
        onExited: (exitCode, exitStatus) => {
            root.stateDirectoryReady = exitCode === 0
            if (!root.stateDirectoryReady) {
                console.warn("[ValoraStartup] Could not prepare state directory; continuing without persistence")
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
            root.parseState(stateFile.text())
            root.ready = true
            root.tryStart()
        }
        onLoadFailed: error => {
            if (!root.stateDirectoryReady)
                return
            if (error !== FileViewError.FileNotFound)
                console.warn("[ValoraStartup] Could not read startup state:", error)
            root.parseState("")
            root.ready = true
            root.tryStart()
        }
    }

    Connections {
        target: ValoraConfig
        function onReadyChanged(): void { root.tryStart() }
    }
    Connections {
        target: ValoraI18n
        function onReadyChanged(): void { root.tryStart() }
    }
    Connections {
        target: ValoraMotion
        function onEnabledChanged(): void {
            if (root.introVisible && !ValoraMotion.enabled)
                root.finishIntro()
        }
        function onTransformMotionEnabledChanged(): void {
            if (root.introVisible && !ValoraMotion.transformMotionEnabled)
                root.finishIntro()
        }
    }
    Connections {
        target: ValoraPerformance
        function onGameModeActiveChanged(): void {
            if (root.introVisible && ValoraPerformance.gameModeActive)
                root.finishIntro()
        }
    }
    Connections {
        target: ValoraState
        function onScreenLockedChanged(): void {
            if (ValoraState.screenLocked) {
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
            }
        }
    }

    Component.onCompleted: ensureDirectory.running = true
}
