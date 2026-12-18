pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

import qs.modules.valora.config

Singleton {
    id: root

    property bool automaticUpdates: false
    property bool preferenceReady: false
    property bool checking: false
    property bool applying: false
    property bool updateAvailable: false
    property string currentRevision: ""
    property string latestRevision: ""
    property string channel: "main"
    property string errorText: ""
    property string lastApplyError: ""
    property string lastCheckedText: ""
    property bool autoApplyAfterCheck: false

    readonly property string preferencePath: ValoraPaths.join(ValoraPaths.stateDirectory, "updater-mode.state")
    readonly property string updaterScript: Quickshell.shellPath("scripts/update-valora.py")
    readonly property string currentShortRevision: root.currentRevision.length >= 7 ? root.currentRevision.slice(0, 7) : root.currentRevision
    readonly property string latestShortRevision: root.latestRevision.length >= 7 ? root.latestRevision.slice(0, 7) : root.latestRevision

    function setExperimental(value: bool): void {
        if (!root.preferenceReady || root.checking || root.applying) return
        root.automaticUpdates = false
        root.channel = value ? "experimental" : "main"
        root.updateAvailable = false
        root.latestRevision = ""
        preferenceFile.setText(value ? "experimental\n" : "manual\n")
        root.checkNow(false)
    }

    function setAutomaticUpdates(value: bool): void {
        if (root.channel !== "main") return
        root.automaticUpdates = value
        if (root.preferenceReady)
            preferenceFile.setText(value ? "automatic\n" : "manual\n")
    }

    function checkNow(allowAutomaticApply = false): void {
        if (checkProcess.running || root.applying)
            return
        root.autoApplyAfterCheck = allowAutomaticApply
        root.errorText = ""
        root.checking = true
        checkProcess.running = true
    }

    function applyUpdate(): void {
        if (root.applying || root.checking || !root.updateAvailable || root.latestRevision.length !== 40)
            return
        root.errorText = ""
        root.lastApplyError = ""
        root.applying = true
        const transactionId = `${root.latestShortRevision}-${Date.now()}`
        applyProcess.command = [
            "systemd-run",
            "--user",
            "--wait",
            "--pipe",
            "--collect",
            `--unit=valora-update-${transactionId}`,
            "python3",
            root.updaterScript,
            "--channel", root.channel,
            "apply",
            "--revision",
            root.latestRevision
        ]
        applyProcess.running = true
    }

    function consumeCheckPayload(payload: string): void {
        try {
            const line = String(payload ?? "").trim().split("\n").filter(value => value.trim().length > 0).pop() ?? ""
            const data = JSON.parse(line)
            if (!data.ok) {
                root.errorText = String(data.error ?? qsTr("Update check failed"))
                return
            }
            root.currentRevision = String(data.current ?? "")
            root.latestRevision = String(data.latest ?? "")
            root.channel = String(data.channel ?? "main")
            root.updateAvailable = Boolean(data.available)
            root.lastCheckedText = Qt.formatDateTime(new Date(), "HH:mm")
            root.errorText = ""
            root.lastApplyError = String(data.last_error ?? "")

        } catch (error) {
            root.errorText = qsTr("Could not read update information")
        }
    }

    Component.onCompleted: {
        ensureStateDirectory.running = true
        startupCheck.start()
        periodicCheck.start()
    }

    Process {
        id: ensureStateDirectory
        command: ["mkdir", "-p", ValoraPaths.stateDirectory]
        onExited: (exitCode, exitStatus) => {
            root.preferenceReady = exitCode === 0
            if (root.preferenceReady)
                preferenceFile.reload()
        }
    }

    FileView {
        id: preferenceFile
        path: root.preferencePath

        onLoaded: {
            root.preferenceReady = true
            root.channel = preferenceFile.text().trim() === "experimental" ? "experimental" : "main"
            root.automaticUpdates = preferenceFile.text().trim() === "automatic"
        }

        onLoadFailed: error => {
            if (!root.preferenceReady)
                return
            root.automaticUpdates = false
            preferenceFile.setText("manual\n")
        }
    }

    // Keep login/startup warm-up free of network and git work. Manual checks
    // remain immediate; the automatic check begins only after the shell has had
    // enough time to settle and the user has started interacting with it.
    Timer {
        id: startupCheck
        interval: 90000
        repeat: false
        onTriggered: root.checkNow(true)
    }

    Timer {
        id: periodicCheck
        interval: 6 * 60 * 60 * 1000
        repeat: true
        onTriggered: root.checkNow(false)
    }

    Process {
        id: checkProcess
        command: ["python3", root.updaterScript, "--channel", root.channel, "check"]

        stdout: StdioCollector {
            onStreamFinished: root.consumeCheckPayload(text)
        }

        stderr: StdioCollector {
            onStreamFinished: {
                const value = String(text ?? "").trim()
                if (value.length > 0 && root.errorText.length === 0)
                    root.errorText = value.split("\n").pop()
            }
        }

        onExited: (exitCode, exitStatus) => {
            // applyUpdate() rejects concurrent checks. Wait until the
            // process has exited before considering an automatic install.
            const automaticApplyRequested = root.autoApplyAfterCheck
            root.checking = false
            root.autoApplyAfterCheck = false
            if (exitCode !== 0 && root.errorText.length === 0)
                root.errorText = qsTr("Update check failed")
            if (exitCode === 0 && root.errorText.length === 0
                    && root.updateAvailable && root.automaticUpdates
                    && automaticApplyRequested)
                Qt.callLater(root.applyUpdate)
        }
    }

    Process {
        id: applyProcess

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = String(text ?? "").trim().split("\n").filter(value => value.trim().length > 0)
                if (lines.length === 0)
                    return
                try {
                    const data = JSON.parse(lines[lines.length - 1])
                    if (!data.ok) {
                        root.errorText = String(data.error ?? qsTr("Update failed"))
                        root.lastApplyError = root.errorText
                    } else {
                        root.lastApplyError = ""
                    }
                } catch (error) {
                    // The updater may write progress before its final JSON record.
                }
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                const value = String(text ?? "").trim()
                if (value.length > 0 && root.errorText.length === 0) {
                    root.errorText = value.split("\n").pop()
                    root.lastApplyError = root.errorText
                }
            }
        }

        onExited: (exitCode, exitStatus) => {
            root.applying = false
            if (exitCode !== 0 && root.errorText.length === 0) {
                root.errorText = qsTr("Update installation failed")
                root.lastApplyError = root.errorText
            }
            if (exitCode === 0)
                Qt.callLater(() => root.checkNow(false))
        }
    }
}
