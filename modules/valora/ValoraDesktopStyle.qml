pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.valora.config

Singleton {
    id: root

    readonly property bool ready: ValoraConfig.ready
    readonly property bool busy: apply.running
    property bool failed: false
    readonly property string colors: [
        ValoraTheme.text, ValoraTheme.accent, ValoraTheme.accentSecondary,
        ValoraTheme.success, ValoraTheme.error, ValoraTheme.textMuted, ValoraTheme.surfaceHover
    ].map(color => color.toString().slice(-6)).join(" ")

    // A data file read at Fish startup. No shell code is generated or sourced.
    FileView {
        id: palette
        path: ValoraPaths.join(ValoraPaths.configDirectory, "fish.palette")
        onLoadFailed: error => {
            if (error !== FileViewError.FileNotFound)
                console.warn("[Valora] Cannot read Fish palette", error)
        }
    }
    Timer {
        id: saveColors
        interval: 300
        onTriggered: if (root.ready && palette.text().trim() !== root.colors)
            palette.setText(root.colors + "\n")
    }

    function choose(name: string, size: int): void {
        if (apply.running || !root.ready) return
        root.failed = false
        apply.command = ["python3", ValoraPaths.join(ValoraPaths.scriptsPath, "cursor-theme.py"), name, String(size)]
        apply.running = true
    }

    Process {
        id: apply
        onExited: (code, status) => {
            root.failed = code !== 0
            if (root.failed) return
            ValoraConfig.cursorTheme = command[2]
            ValoraConfig.cursorSize = Number(command[3])
        }
    }

    function initialize(): void {
        if (!ready) return
        saveColors.restart()
        if (ValoraConfig.cursorTheme !== "system")
            choose(ValoraConfig.cursorTheme, ValoraConfig.cursorSize)
    }
    onColorsChanged: if (ready) saveColors.restart()
    onReadyChanged: initialize()
    Component.onCompleted: initialize()
}
