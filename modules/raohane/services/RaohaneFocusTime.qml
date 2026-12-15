pragma Singleton
import QtQuick
import Quickshell
import qs.modules.raohane.config

Singleton {
    id: root
    property bool locked: false
    readonly property bool enabled: RaohaneConfig.trackFocusTime
    readonly property string foreground: enabled && !locked ? RaohaneScenes.activeAppId : ""
    property string previous: ""
    property double since: 0
    property var totals: ({})
    readonly property var ranking: Object.keys(totals).sort((a,b) => totals[b] - totals[a]).slice(0, 8)
    function checkpoint(): void {
        const now = Date.now()
        if (!enabled) {
            totals = ({})
        } else if (previous && since > 0 && now > since) {
            const next = Object.assign({}, totals)
            const key = "app:" + previous
            next[key] = (next[key] ?? 0) + now - since
            totals = next
        }
        since = now
        previous = foreground
    }
    onForegroundChanged: checkpoint()
    onEnabledChanged: if (!enabled) totals = ({})
    Component.onCompleted: checkpoint()
    Timer {
        interval: 15000
        repeat: true
        running: root.foreground.length > 0
        onTriggered: root.checkpoint()
    }
}
