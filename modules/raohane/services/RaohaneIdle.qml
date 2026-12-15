pragma Singleton

import QtQuick
import qs.modules.raohane.config
import Quickshell
import Quickshell.Wayland

Singleton {
    id: root

    property bool inhibit: false

    function setInhibit(active: bool): void {
        root.inhibit = Boolean(active)
    }

    function toggleInhibit(): void {
        root.inhibit = !root.inhibit
    }

    // Keep temporary policies separate from the user's toggle and scene baseline.
    readonly property bool automatic: (RaohaneConfig.awakeDuringMedia && RaohaneMedia.isPlaying)
        || (RaohaneConfig.awakeDuringRecording && RaohaneRecorder.recording)

    IdleInhibitor {
        enabled: root.inhibit || root.automatic
        window: PanelWindow {
            implicitWidth: 0
            implicitHeight: 0
            color: "transparent"
            anchors {
                right: true
                bottom: true
            }
            mask: Region { item: null }
        }
    }
}
