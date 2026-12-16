import QtQuick
import Quickshell
import Quickshell.Io

import qs.modules.valora.services

// Resident control plane for shell surfaces whose presentation is loaded on
// demand. IPC, compositor shortcuts and cross-lifetime transaction handoffs
// live here so a closed surface never needs to remain instantiated merely to
// open itself again.
Scope {
    id: root

    function startScreenTranslation(): void {
        if (!ValoraScreenTranslation.start())
            return
        ValoraState.setPrimaryOpen("screenTranslator", false)
    }

    IpcHandler {
        target: "valoraLauncher"

        function toggle(): void { ValoraState.togglePrimary("launcher") }
        function open(): void { ValoraState.setPrimaryOpen("launcher", true) }
        function close(): void { ValoraState.setPrimaryOpen("launcher", false) }
    }

    IpcHandler {
        target: "search"

        function toggle(): void { ValoraState.togglePrimary("overview") }
        function workspacesToggle(): void { ValoraState.togglePrimary("overview") }
        function close(): void { ValoraState.setPrimaryOpen("overview", false) }
        function open(): void { ValoraState.setPrimaryOpen("overview", true) }
        function clipboardToggle(): void {
            ValoraSearch.query = ":"
            ValoraState.setPrimaryOpen("launcher", true)
        }
    }

    IpcHandler {
        target: "taskManager"

        function toggle(): void { ValoraState.togglePrimary("taskManager") }
        function open(): void { ValoraState.setPrimaryOpen("taskManager", true) }
        function close(): void { ValoraState.setPrimaryOpen("taskManager", false) }
        function refresh(): void { ValoraProcesses.refresh() }
    }

    IpcHandler {
        target: "sidebarRight"

        function toggle(): void { ValoraState.togglePrimary("controlCenter") }
        function open(): void { ValoraState.setPrimaryOpen("controlCenter", true) }
        function close(): void { ValoraState.setPrimaryOpen("controlCenter", false) }
    }

    IpcHandler {
        target: "settings"

        function toggle(): void { ValoraState.togglePrimary("settings") }
        function open(): void { ValoraState.setPrimaryOpen("settings", true) }
        function close(): void { ValoraState.setPrimaryOpen("settings", false) }
        function status(): string { return ValoraState.settingsOpen ? "open" : "closed" }
        function page(page: string): void { ValoraSettingsRouter.request(page, "") }
    }

    IpcHandler {
        target: "screenTranslator"

        function translate(): void { root.startScreenTranslation() }
        function open(): void { ValoraState.setPrimaryOpen("screenTranslator", true) }
        function close(): void { ValoraState.setPrimaryOpen("screenTranslator", false) }
    }

    Connections {
        target: ValoraScreenTranslation

        function onTranslationFinished(): void {
            ValoraState.setPrimaryOpen("screenTranslator", true)
        }
    }

    CompositorGlobalShortcut {
        name: "valoraLauncherToggle"
        description: "Toggles the Valora launcher"
        onPressed: ValoraState.togglePrimary("launcher")
    }

    CompositorGlobalShortcut {
        name: "overviewWorkspacesClose"
        description: "Close Valora workspace overview"
        onPressed: ValoraState.setPrimaryOpen("overview", false)
    }

    CompositorGlobalShortcut {
        name: "overviewWorkspacesToggle"
        description: "Toggle Valora workspace overview"
        onPressed: ValoraState.togglePrimary("overview")
    }

    CompositorGlobalShortcut {
        name: "overviewClipboardToggle"
        description: "Open clipboard search in Valora launcher"
        onPressed: {
            ValoraSearch.query = ":"
            ValoraState.setPrimaryOpen("launcher", true)
        }
    }

    CompositorGlobalShortcut {
        name: "taskManagerToggle"
        description: "Toggle the Valora Task Manager"
        onPressed: ValoraState.togglePrimary("taskManager")
    }

    CompositorGlobalShortcut {
        name: "sidebarRightToggle"
        description: "Toggles Valora control center"
        onPressed: ValoraState.togglePrimary("controlCenter")
    }

    CompositorGlobalShortcut {
        name: "settingsToggle"
        description: "Toggles Valora settings"
        onPressed: ValoraState.togglePrimary("settings")
    }

    CompositorGlobalShortcut {
        name: "screenTranslate"
        description: "Select a region and translate its text with Valora"
        onPressed: root.startScreenTranslation()
    }
}
