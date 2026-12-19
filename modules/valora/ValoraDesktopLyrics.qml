pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.valora.config
import qs.modules.valora.services
import "ValoraLyricTiming.js" as Timing

Item {
    id: root
    property bool singleLine: false
    readonly property string mode: ValoraConfig.widgetLyricMode
    readonly property bool motion: ValoraMotion.transformMotionEnabled && !ValoraPerformance.gameModeActive
    readonly property bool playing: visible && ValoraMedia.isPlaying && ValoraLyrics.syncedAvailable
    readonly property bool list: !singleLine && (!ValoraLyrics.syncedAvailable || mode === "flow")
    readonly property var rows: ValoraLyrics.displayLines
    property real cursor: 0
    readonly property int index: ValoraLyrics.syncedAvailable ? Timing.indexAt(rows, cursor) : -1
    readonly property var line: rows[index] ?? null
    readonly property bool karaoke: mode === "karaoke" && line !== null
    readonly property var sung: karaoke ? Timing.karaokeLine(line, end) : null
    readonly property real end: line && line.end > line.time ? line.end : ValoraMedia.length
    readonly property real progress: line && end > line.time
        ? Math.max(0, Math.min(1, (cursor - line.time) / (end - line.time))) : 0
    implicitHeight: singleLine ? 18 : 110
    clip: true

    // Sleep until the next timestamp, except for the visible karaoke progress bar.
    function sync(): void {
        wake.stop()
        cursor = ValoraMedia.positionAt(Date.now())
        if (!playing) return
        let next = line && line.end >= 0 ? line.end : Infinity
        if (!line) {
            for (const row of rows) {
                if (row.time > cursor) { next = row.time; break }
            }
        }
        if (sung?.words) {
            for (const word of sung.words) {
                if (word.time > cursor) { next = Math.min(next, word.time); break }
            }
        }
        if (motion && karaoke && !singleLine && cursor < end)
            next = Math.min(next, cursor + 0.08)
        const delay = (next - cursor) / ValoraMedia.playbackRate
        if (delay > 0 && isFinite(delay)) {
            wake.interval = Math.max(16, Math.ceil(Math.min(1, delay) * 1000))
            wake.start()
        }
    }

    Timer { id: wake; onTriggered: root.sync() }
    onPlayingChanged: {
        if (!playing) settle()
        Qt.callLater(sync)
    }
    onEndChanged: Qt.callLater(sync)
    onRowsChanged: Qt.callLater(sync)
    onModeChanged: {
        settle()
        Qt.callLater(sync)
    }
    onVisibleChanged: Qt.callLater(sync)
    Component.onCompleted: sync()
    Connections {
        target: ValoraMedia
        enabled: root.visible
        function onPositionChanged(): void { root.sync() }
    }

    Loader {
        anchors.fill: parent
        active: root.list && root.visible
        sourceComponent: ValoraMediaLyricsViewport {
            id: viewport
            // Destroy the pending scroll with the list when switching modes.
            Timer { id: scrollLater; interval: 0; onTriggered: viewport.follow() }
            lineSize: 13
            softenEdges: true
            lines: root.rows
            syncedAvailable: ValoraLyrics.syncedAvailable
            syncedIndex: root.index
            canSeek: ValoraMedia.canSeek && ValoraMedia.length > 0
            onSeekRequested: time => ValoraMedia.seekRatio(time / ValoraMedia.length)
            property int previousIndex: -1
            function follow(): void {
                const smooth = root.motion && root.playing && previousIndex >= 0
                    && syncedIndex === previousIndex + 1
                previousIndex = syncedIndex
                if (dragging || flicking) return
                centerCurrentLine(smooth)
                if (root.rows.length && root.cursor < root.rows[0].time)
                    positionViewAtBeginning()
            }
            onSyncedIndexChanged: scrollLater.restart()
            onLinesChanged: scrollLater.restart()
            onHeightChanged: scrollLater.restart()
            Component.onCompleted: scrollLater.restart()
        }
    }

    Item {
        anchors.fill: parent
        visible: !root.list
        Text {
            id: phrase
            anchors.centerIn: parent
            width: parent.width
            textFormat: root.karaoke ? Text.StyledText : Text.PlainText
            text: !root.line ? "♪" : root.karaoke
                ? Timing.highlight(root.sung, root.cursor, ValoraTheme.accent.toString()) : root.line.text
            color: root.karaoke ? Qt.rgba(ValoraTheme.textMuted.r, ValoraTheme.textMuted.g, ValoraTheme.textMuted.b, 0.65)
                : !root.line ? ValoraTheme.textMuted
                : root.singleLine ? ValoraTheme.accent : ValoraTheme.text
            font.family: ValoraTheme.interfaceFont
            font.weight: Font.DemiBold
            font.pixelSize: root.singleLine ? 12 : Math.min(22, Math.max(14, root.height / 5))
            minimumPixelSize: root.singleLine ? 11 : 13
            fontSizeMode: Text.Fit
            height: Math.max(1, parent.height - (root.singleLine ? 0 : 14))
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: root.singleLine ? Text.AlignLeft : Text.AlignHCenter
            maximumLineCount: root.singleLine ? 1 : Math.max(1, Math.floor(height / 16))
            wrapMode: root.singleLine ? Text.NoWrap : Text.Wrap
            elide: Text.ElideRight
            transform: Translate { id: lift }
        }
        Rectangle {
            visible: root.karaoke && !root.singleLine && root.line !== null && root.end > root.line.time
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 3
            width: parent.width
            height: 3
            radius: 2
            color: ValoraTheme.borderFaint
            Rectangle {
                height: parent.height
                width: parent.width * root.progress
                Behavior on width {
                    enabled: root.motion && root.playing && root.progress > 0.03
                    NumberAnimation { duration: 80; easing.type: Easing.Linear }
                }
                radius: 2
                color: ValoraTheme.accent
            }
        }
        ParallelAnimation {
            id: reveal
            NumberAnimation { target: phrase; property: "opacity"; from: 0.38; to: 1; duration: 200 }
            NumberAnimation { target: lift; property: "y"; from: root.singleLine ? 3 : 7; to: 0; duration: 220; easing.type: Easing.OutCubic }
        }
    }
    function settle(): void {
        reveal.stop()
        lift.y = 0
        phrase.opacity = 1
    }
    onMotionChanged: if (!motion) settle()
    onIndexChanged: {
        if (root.motion && root.playing && !root.list && root.index >= 0)
            reveal.restart()
        else
            settle()
    }
}
