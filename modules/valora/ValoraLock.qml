pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Valora-owned secure session lock. The compositor lock contract and PAM
// transaction live entirely in the native module; legacy LockScreen/LockSurface
// are no longer needed by the active panel family.
Scope {
    id: root

    property alias context: lockContext

    function lock(): void {
        ValoraState.closeTransientSurfaces()
        if (!ValoraState.screenLocked)
            ValoraState.screenLocked = true
    }

    function unlock(): void {
        ValoraState.screenLocked = false
        lockContext.reset()
    }

    ValoraLockContext {
        id: lockContext

        onUnlocked: root.unlock()
    }

    Component {
        id: lockSurfaceComponent

        WlSessionLockSurface {
            id: lockWindow
            color: "transparent"

            ValoraLockSurface {
                anchors.fill: parent
                context: lockContext
                outputName: lockWindow.screen?.name ?? ""
            }
        }
    }

    WlSessionLock {
        id: sessionLock
        locked: ValoraState.screenLocked
        surface: lockSurfaceComponent
    }

    Connections {
        target: ValoraState

        function onScreenLockedChanged(): void {
            if (ValoraState.screenLocked) {
                lockContext.reset()
                lockContext.refreshFingerprints()
                refocusTimer.restart()
            } else {
                lockContext.reset()
            }
        }
    }

    Timer {
        id: refocusTimer
        interval: 120
        repeat: false
        onTriggered: lockContext.shouldRefocus()
    }

    IpcHandler {
        target: "lock"

        function activate(): void { root.lock() }
        function focus(): void { lockContext.shouldRefocus() }
        function status(): string { return ValoraState.screenLocked ? "locked" : "unlocked" }
    }

    CompositorGlobalShortcut {
        name: "lock"
        description: "Locks the Valora session"
        onPressed: root.lock()
    }

    CompositorGlobalShortcut {
        name: "lockFocus"
        description: "Restores keyboard focus to the Valora lock screen"
        onPressed: lockContext.shouldRefocus()
    }
}
