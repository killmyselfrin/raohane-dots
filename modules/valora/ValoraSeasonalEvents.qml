pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.modules.valora.config
import qs.modules.valora.services
import "ValoraSeasonalCalendar.js" as SeasonalCalendar

// Calendar/event policy only. Existing shell services remain authoritative.
Singleton {
    id: root

    property bool ready: false
    property bool stateDirectoryReady: false
    property bool celebrationVisible: false
    property string lastPresentedKey: ""
    property string activeEventKey: ""
    property int activeYear: 0
    property string currentSeason: ""
    property int currentSeasonYear: 0

    signal seasonChanged(string season, int year)

    onCelebrationVisibleChanged: {
        if (root.celebrationVisible && root.activeEventKey.length > 0
                && root.activeEventKey !== "preview"
                && root.lastPresentedKey !== root.activeEventKey) {
            root.lastPresentedKey = root.activeEventKey
            root.persist()
        }
    }

    readonly property int newYearGraceHours: 6
    readonly property bool presentationBlocked: ValoraState.screenLocked
        || ValoraContext.recording
        || ValoraContext.camera
        || ValoraContext.microphone
        || ValoraPerformance.gameModeActive

    readonly property string statePath: ValoraPaths.join(
        ValoraPaths.stateDirectory, "seasonal-v1.state")

    function parseState(contents: string): void {
        const lines = String(contents ?? "").split("\n")
        const entry = lines.find(line => line.startsWith("last-presented=")) ?? ""
        root.lastPresentedKey = entry.substring("last-presented=".length).trim()
    }

    function persist(): void {
        if (!root.stateDirectoryReady)
            return
        stateFile.setText("last-presented=" + root.lastPresentedKey + "\n")
    }

    function updateSeason(now: var): void {
        const season = SeasonalCalendar.seasonForMonth(now.getMonth(), "north")
        const year = now.getFullYear()
        if (season.length === 0 || (season === root.currentSeason && year === root.currentSeasonYear))
            return
        const changed = root.currentSeason.length > 0
        root.currentSeason = season
        root.currentSeasonYear = year
        if (changed)
            root.seasonChanged(season, year)
    }

    function checkNow(): void {
        if (!root.ready || !ValoraConfig.ready || !ValoraI18n.ready)
            return

        const now = new Date()
        root.updateSeason(now)
        if (root.celebrationVisible || root.presentationBlocked)
            return
        const key = SeasonalCalendar.newYearGreetingKey(
            now.getFullYear(), now.getMonth(), now.getDate(),
            now.getHours(), now.getMinutes(),
            root.lastPresentedKey, root.newYearGraceHours
        )
        if (key.length === 0)
            return

        root.activeEventKey = key
        root.activeYear = now.getFullYear()
        // The presentation handler records the key only after the surface
        // becomes visible; calendar eligibility alone must not consume it.
        root.celebrationVisible = true
    }

    function dismissCelebration(): void {
        root.celebrationVisible = false
        root.activeEventKey = ""
    }

    function applyRuntimeGates(): void {
        if (root.presentationBlocked) {
            root.dismissCelebration()
            return
        }
        root.checkNow()
    }

    function previewCelebration(): void {
        if (root.presentationBlocked || root.celebrationVisible)
            return
        root.activeYear = new Date().getFullYear() + 1
        root.activeEventKey = "preview"
        root.celebrationVisible = true
    }

    Process {
        id: ensureDirectory
        command: ["mkdir", "-p", ValoraPaths.stateDirectory]
        onExited: (exitCode, exitStatus) => {
            root.stateDirectoryReady = exitCode === 0
            if (!root.stateDirectoryReady) {
                console.warn("[ValoraSeasonal] Could not prepare state directory; seasonal events remain disabled")
                root.ready = true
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
            root.checkNow()
        }
        onLoadFailed: error => {
            if (!root.stateDirectoryReady)
                return
            if (error !== FileViewError.FileNotFound)
                console.warn("[ValoraSeasonal] Could not read seasonal state:", error)
            root.parseState("")
            root.ready = true
            root.checkNow()
        }
    }

    Timer {
        interval: 30000
        repeat: true
        running: root.ready
        triggeredOnStart: true
        onTriggered: root.checkNow()
    }

    Connections {
        target: ValoraState
        function onScreenLockedChanged(): void {
            if (!ValoraState.screenLocked)
                root.checkNow()
            else
                root.dismissCelebration()
        }
    }
    Connections {
        target: ValoraContext
        function onRecordingChanged(): void { root.applyRuntimeGates() }
        function onCameraChanged(): void { root.applyRuntimeGates() }
        function onMicrophoneChanged(): void { root.applyRuntimeGates() }
    }
    Connections {
        target: ValoraPerformance
        function onGameModeActiveChanged(): void { root.applyRuntimeGates() }
    }
    Connections {
        target: ValoraConfig
        function onReadyChanged(): void { root.checkNow() }
    }
    Connections {
        target: ValoraI18n
        function onReadyChanged(): void { root.checkNow() }
    }

    Component.onCompleted: ensureDirectory.running = true
}
