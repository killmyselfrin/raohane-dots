pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string query: ""
    property string mathResult: ""
    property list<string> clipboardEntries: []

    // DesktopEntries can contain duplicate ids through aliases. Build one stable
    // application list when the source changes instead of running findIndex for
    // every entry. The normalized search index below is then reused for each
    // keystroke so launcher typing does not repeatedly lowercase comments and
    // keyword arrays for every installed application.
    readonly property var applications: {
        const values = Array.from(DesktopEntries.applications.values)
        const seen = new Set()
        const entries = []
        for (const entry of values) {
            if (!entry)
                continue
            const id = String(entry.id ?? "")
            if (id.length === 0 || seen.has(id))
                continue
            seen.add(id)
            entries.push(entry)
        }
        return entries
    }

    readonly property var indexedApplications: root.applications.map(entry => ({
        entry: entry,
        name: root.normalized(entry.name),
        haystack: root.applicationText(entry)
    }))

    readonly property var builtInActions: [
        { name: qsTr("Open Settings"), icon: "settings", command: ["valora", "settings"], keywords: "preferences config settings" },
        { name: qsTr("Open Control Center"), icon: "tune", command: ["valora", "control"], keywords: "quick settings wifi audio bluetooth" },
        { name: qsTr("Open Task Manager"), icon: "browse_activity", command: ["qs", "-c", "valora", "ipc", "call", "taskManager", "open"], keywords: "processes cpu ram memory system monitor tasks" },
        { name: qsTr("Choose Wallpaper"), icon: "wallpaper", command: ["valora", "wallpaper"], keywords: "background wallpaper image" },
        { name: qsTr("Random Wallpaper"), icon: "casino", command: ["valora", "wallpaper", "random"], keywords: "background random wallpaper" },
        { name: qsTr("Session / Power"), icon: "power_settings_new", command: ["valora", "session"], keywords: "logout reboot shutdown power" },
        { name: qsTr("Lock Session"), icon: "lock", command: ["qs", "-c", "valora", "ipc", "call", "lock", "activate"], keywords: "lock screen security" },
        { name: qsTr("Restart Valora"), icon: "restart_alt", command: ["valora", "restart"], keywords: "reload restart shell" },
        {
            name: qsTr("Balanced Scene"),
            icon: "tune",
            keywords: "scene profile balanced normal default",
            active: ValoraScenes.activeSceneId === "balanced",
            execute: () => ValoraScenes.activate("balanced", "launcher")
        },
        {
            name: qsTr("Gaming Scene"),
            icon: "sports_esports",
            keywords: "scene profile gaming game performance dnd",
            active: ValoraScenes.activeSceneId === "gaming",
            execute: () => ValoraScenes.activate("gaming", "launcher")
        },
        {
            name: qsTr("Focus Scene"),
            icon: "center_focus_strong",
            keywords: "scene profile focus quiet dnd concentration",
            active: ValoraScenes.activeSceneId === "focus",
            execute: () => ValoraScenes.activate("focus", "launcher")
        },
        {
            name: qsTr("Work Scene"),
            icon: "work",
            keywords: "scene profile work productivity office development",
            active: ValoraScenes.activeSceneId === "work",
            execute: () => ValoraScenes.activate("work", "launcher")
        }
    ]

    readonly property var results: root.buildResults()

    onQueryChanged: {
        const trimmed = root.query.trim()
        if (trimmed.startsWith("="))
            calculatorDelay.restart()
        else
            root.mathResult = ""

        if (trimmed.startsWith(":"))
            clipboardDelay.restart()
        else {
            clipboardDelay.stop()
            clipboardReader.running = false
            root.clipboardEntries = []
        }
    }

    function shellQuote(value): string {
        return "'" + String(value).replace(/'/g, "'\\''") + "'"
    }

    function normalized(value): string {
        return String(value ?? "").toLowerCase().trim()
    }

    function sceneDisplayName(sceneId): string {
        switch (String(sceneId ?? "")) {
        case "gaming": return qsTr("Gaming")
        case "focus": return qsTr("Focus")
        case "work": return qsTr("Work")
        default: return qsTr("Balanced")
        }
    }

    function applicationText(entry): string {
        return root.normalized([
            entry.name,
            entry.genericName,
            entry.comment,
            ...(entry.keywords ?? [])
        ].join(" "))
    }

    function scoreIndexedApplication(candidate, needle: string): int {
        const name = candidate.name
        const haystack = candidate.haystack
        if (name === needle)
            return 1000
        if (name.startsWith(needle))
            return 850
        if (name.split(/\s+/).some(word => word.startsWith(needle)))
            return 700
        if (name.includes(needle))
            return 600
        if (haystack.includes(needle))
            return 350

        const tokens = needle.split(/\s+/).filter(token => token.length > 0)
        if (tokens.length > 1 && tokens.every(token => haystack.includes(token)))
            return 250
        return 0
    }

    function executeApplication(entry): void {
        if (!entry)
            return
        if (!entry.runInTerminal) {
            entry.execute()
            return
        }

        const command = (entry.command ?? []).map(root.shellQuote).join(" ")
        Quickshell.execDetached([
            "bash", "-lc",
            `if command -v xdg-terminal-exec >/dev/null 2>&1; then xdg-terminal-exec ${command}; elif [ -n \"${"$"}{TERMINAL:-}\" ]; then \"${"$"}TERMINAL\" -e ${command}; elif command -v kitty >/dev/null 2>&1; then kitty -e ${command}; else foot -e ${command}; fi`
        ])
    }

    function appResults(needle: string): var {
        if (needle.length === 0)
            return []

        const matches = []
        for (const candidate of root.indexedApplications) {
            const score = root.scoreIndexedApplication(candidate, needle)
            if (score > 0)
                matches.push({ candidate: candidate, score: score })
        }

        matches.sort((left, right) => right.score - left.score
            || left.candidate.name.localeCompare(right.candidate.name))

        return matches.slice(0, 12).map(match => {
            const entry = match.candidate.entry
            return {
                id: entry.id,
                name: entry.name,
                iconName: entry.icon || "application-x-executable",
                iconType: "system",
                verb: qsTr("OPEN"),
                type: qsTr("App"),
                comment: entry.comment || entry.genericName || "",
                execute: () => root.executeApplication(entry)
            }
        })
    }

    function gamingActionResults(): var {
        if (ValoraScenes.activeSceneId !== "gaming")
            return []

        const nextOutput = ValoraAudio.nextOutputName()
        const outputDetail = nextOutput.length > 0 && nextOutput !== ValoraAudio.sinkName
            ? qsTr("%1 → %2").arg(ValoraAudio.sinkName || qsTr("Current output")).arg(nextOutput)
            : (ValoraAudio.sinkName || qsTr("Audio output"))

        return [
            {
                name: qsTr("Microphone"),
                iconName: ValoraAudio.microphoneMuted ? "mic_off" : "mic",
                iconType: "material",
                verb: ValoraAudio.microphoneMuted ? qsTr("UNMUTE") : qsTr("MUTE"),
                type: qsTr("Gaming action"),
                comment: ValoraAudio.sourceName || qsTr("Microphone input"),
                execute: () => ValoraAudio.toggleMicrophoneMute()
            },
            {
                name: qsTr("Audio output"),
                iconName: "speaker",
                iconType: "material",
                verb: qsTr("SWITCH"),
                type: qsTr("Gaming action"),
                comment: outputDetail,
                execute: () => ValoraAudio.cycleDefaultSink()
            },
            {
                name: ValoraRecorder.recording ? qsTr("Stop recording") : qsTr("Record gameplay"),
                iconName: ValoraRecorder.recording ? "stop_circle" : "fiber_manual_record",
                iconType: "material",
                verb: ValoraRecorder.recording ? qsTr("STOP") : qsTr("RECORD"),
                type: qsTr("Gaming action"),
                comment: ValoraRecorder.recording
                    ? qsTr("Recording · %1").arg(ValoraRecorder.ownedRecording ? ValoraRecorder.elapsedText : qsTr("active"))
                    : (ValoraRecorder.available ? qsTr("Focused monitor with audio") : qsTr("wf-recorder unavailable")),
                execute: () => ValoraRecorder.toggleFullscreen(true)
            },
            {
                name: qsTr("Game Mode"),
                iconName: "speed",
                iconType: "material",
                verb: ValoraPerformance.gameModeActive ? qsTr("DISABLE") : qsTr("ENABLE"),
                type: qsTr("Gaming action"),
                comment: qsTr("Performance profile"),
                execute: () => ValoraPerformance.toggleGameMode()
            },
            {
                name: qsTr("Do Not Disturb"),
                iconName: ValoraNotifications.silent ? "notifications_off" : "notifications_active",
                iconType: "material",
                verb: ValoraNotifications.silent ? qsTr("DISABLE") : qsTr("ENABLE"),
                type: qsTr("Gaming action"),
                comment: qsTr("Notification popups"),
                execute: () => ValoraNotifications.silent = !ValoraNotifications.silent
            },
            {
                name: qsTr("Media"),
                iconName: ValoraMedia.isPlaying ? "pause" : "play_arrow",
                iconType: "material",
                verb: ValoraMedia.available
                    ? (ValoraMedia.isPlaying ? qsTr("PAUSE") : qsTr("PLAY"))
                    : qsTr("OPEN"),
                type: qsTr("Gaming action"),
                comment: ValoraMedia.available && ValoraMedia.title.length > 0
                    ? ValoraMedia.title
                    : qsTr("Media overlay"),
                execute: () => {
                    if (ValoraMedia.available)
                        ValoraMedia.togglePlaying()
                    else
                        Quickshell.execDetached(["valora", "media"])
                }
            }
        ]
    }

    function sceneManagementResults(needle: string): var {
        if (needle.length === 0)
            return []

        const actions = []
        actions.push({
            name: ValoraScenes.autoSwitchEnabled ? qsTr("Disable automatic Scenes") : qsTr("Enable automatic Scenes"),
            iconName: ValoraScenes.autoSwitchEnabled ? "auto_awesome" : "auto_awesome_motion",
            iconType: "material",
            verb: ValoraScenes.autoSwitchEnabled ? qsTr("DISABLE") : qsTr("ENABLE"),
            type: qsTr("Scene control"),
            comment: ValoraScenes.autoSwitchEnabled ? qsTr("Automatic app rules enabled") : qsTr("Manual Scene switching only"),
            keywords: "scene auto automatic profile rule switching",
            execute: () => ValoraScenes.setAutoSwitch(!ValoraScenes.autoSwitchEnabled)
        })

        if (ValoraScenes.manualOverride) {
            actions.push({
                name: qsTr("Resume automatic Scene switching"),
                iconName: "resume",
                iconType: "material",
                verb: qsTr("ENABLE"),
                type: qsTr("Scene control"),
                comment: ValoraScenes.activeAppId || qsTr("Clear manual override"),
                keywords: "scene auto resume override rule",
                execute: () => ValoraScenes.clearManualOverride()
            })
        }

        const appId = ValoraScenes.activeAppId
        if (appId.length > 0) {
            for (const sceneId of ValoraScenes.sceneIds) {
                actions.push({
                    name: qsTr("Assign %1 to %2").arg(appId).arg(root.sceneDisplayName(sceneId)),
                    iconName: sceneId === "gaming" ? "sports_esports"
                        : sceneId === "focus" ? "center_focus_strong"
                        : sceneId === "work" ? "work" : "tune",
                    iconType: "material",
                    verb: qsTr("APPLY"),
                    type: qsTr("Scene rule"),
                    comment: qsTr("Exact appId rule"),
                    keywords: `scene assign app rule ${sceneId} ${appId}`,
                    execute: () => ValoraScenes.setRule(appId, "exact", sceneId)
                })
            }
        }

        const activeRule = ValoraScenes.matchingRuleFor(appId)
        if (activeRule && !activeRule.builtin) {
            actions.push({
                name: qsTr("Remove active Scene rule"),
                iconName: "link_off",
                iconType: "material",
                verb: qsTr("REMOVE"),
                type: qsTr("Scene rule"),
                comment: qsTr("%1 match · %2").arg(activeRule.match).arg(activeRule.pattern),
                keywords: `scene remove app rule ${activeRule.match} ${activeRule.pattern}`,
                execute: () => ValoraScenes.removeRule(activeRule.pattern, activeRule.match)
            })
        }

        return actions.filter(action => {
            const haystack = root.normalized(`${action.name} ${action.type} ${action.comment} ${action.keywords}`)
            return haystack.includes(needle)
        })
    }

    function actionResults(needle: string): var {
        if (needle.length === 0) {
            const contextual = root.gamingActionResults()
            if (contextual.length > 0)
                return contextual
        }

        const contextualManagement = root.sceneManagementResults(needle)
        const builtIns = root.builtInActions
            .filter(action => {
                const haystack = root.normalized(`${action.name} ${action.keywords}`)
                return needle.length === 0 || haystack.includes(needle)
            })
            .map(action => ({
                name: action.name,
                iconName: action.icon,
                iconType: "material",
                verb: action.active ? qsTr("ACTIVE") : (action.execute ? qsTr("APPLY") : qsTr("RUN")),
                type: action.execute ? qsTr("Valora scene") : qsTr("Valora action"),
                comment: action.active ? qsTr("Current scene") : action.keywords,
                execute: action.execute ? action.execute : () => Quickshell.execDetached(action.command)
            }))
        return contextualManagement.concat(builtIns)
    }

    function commandResult(command: string): var {
        if (command.length === 0)
            return []
        return [{
            name: command,
            iconName: "terminal",
            iconType: "material",
            verb: qsTr("RUN"),
            type: qsTr("Shell command"),
            comment: qsTr("Run through your login shell"),
            execute: () => Quickshell.execDetached(["bash", "-lc", command])
        }]
    }

    function calculatorResults(expression: string): var {
        if (expression.length === 0)
            return []
        return [{
            name: root.mathResult.length > 0 ? root.mathResult : qsTr("Calculating…"),
            iconName: "calculate",
            iconType: "material",
            verb: root.mathResult.length > 0 ? qsTr("COPY") : "",
            type: qsTr("Calculator"),
            comment: expression,
            execute: () => {
                if (root.mathResult.length > 0)
                    Quickshell.clipboardText = root.mathResult
            }
        }]
    }

    // Exclude common secret formats before exposing any preview to QML.
    // The external cliphist store still belongs to the user.
    function safePreview(entry: string): bool {
        const value = entry.replace(/^\d+\s+/, "").trim()
        return /^\d+\s/.test(entry) && value.length > 0
            && !/^(?:\d[ -]?){4,8}$/.test(value)
            && !/(?:password|passphrase|пароль|secret|api[_-]?key|token)\s*[:=]|bearer\s+|-----BEGIN .*PRIVATE KEY|github_pat_|gh[pousr]_|sk-[A-Za-z0-9_-]{16,}/i.test(value)
    }

    function clipboardResults(needle: string): var {
        return root.clipboardEntries
            .filter(entry => needle.length === 0 || root.normalized(entry).includes(needle))
            .slice(0, 20)
            .map(entry => ({
                name: entry.replace(/^\s*\d+\s+/, "").slice(0, 180),
                iconName: "content_paste",
                iconType: "material",
                verb: qsTr("COPY"),
                type: qsTr("Clipboard"),
                comment: entry.slice(0, 220),
                execute: () => {
                    const id = entry.match(/^\d+/)?.[0]
                    if (id)
                        Quickshell.execDetached(["bash", "-c", 'cliphist list | awk -v id="$1" \'$1 == id {print; exit}\' | cliphist decode | wl-copy', "valora", id])
                }
            }))
    }

    function buildResults(): var {
        const raw = root.query.trim()
        if (raw.length === 0)
            return []

        if (raw.startsWith("/"))
            return root.actionResults(root.normalized(raw.slice(1)))
        if (raw.startsWith(">"))
            return root.commandResult(raw.slice(1).trim())
        if (raw.startsWith("="))
            return root.calculatorResults(raw.slice(1).trim())
        if (raw.startsWith(":"))
            return root.clipboardResults(root.normalized(raw.slice(1)))

        return root.appResults(root.normalized(raw))
    }

    Timer {
        id: calculatorDelay
        interval: 120
        repeat: false
        onTriggered: {
            const expression = root.query.trim().slice(1).trim()
            if (expression.length === 0) {
                root.mathResult = ""
                return
            }
            calculator.running = false
            calculator.command = ["qalc", "-t", expression]
            calculator.running = true
        }
    }

    Process {
        id: calculator
        stdout: StdioCollector {
            onStreamFinished: root.mathResult = text.trim()
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                root.mathResult = ""
        }
    }

    Timer {
        id: clipboardDelay
        interval: 90
        repeat: false
        onTriggered: {
            clipboardReader.running = false
            clipboardReader.command = ["bash", "-lc", "command -v cliphist >/dev/null 2>&1 && cliphist list | head -80 || true"]
            clipboardReader.running = true
        }
    }

    Process {
        id: clipboardReader
        stdout: StdioCollector {
            onStreamFinished: root.clipboardEntries = root.query.trim().startsWith(":")
                ? text.split("\n").filter(line => root.safePreview(line)) : []
        }
    }
}
