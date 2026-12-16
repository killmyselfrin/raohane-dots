pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtQml
import QtQml.Models
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Singleton {
    id: root

    property MprisPlayer activePlayer: null
    property real livePosition: 0
    property double sampledAt: Date.now()
    readonly property real playbackRate: activePlayerKnown && Number(activePlayer?.rate) > 0
        ? Number(activePlayer.rate) : 1

    function samplePosition(seconds: real): void {
        root.sampledAt = Date.now()
        root.livePosition = Math.max(0, seconds)
    }

    // Only extrapolate between player updates. Never poll D-Bus from a frame handler.
    function positionAt(now: real): real {
        const elapsed = isPlaying ? Math.max(0, Math.min(1, (now - sampledAt) / 1000)) : 0
        return Math.min(length > 0 ? length : Infinity, position + elapsed * playbackRate)
    }

    readonly property list<MprisPlayer> players: Mpris.players.values.filter(player => root.acceptPlayer(player))
    readonly property int playerCount: players.length
    readonly property int activePlayerIndex: activePlayer ? players.indexOf(activePlayer) : -1
    readonly property bool activePlayerKnown: activePlayer !== null && activePlayerIndex >= 0

    readonly property bool available: activePlayerKnown
    readonly property bool isPlaying: activePlayerKnown ? (activePlayer?.isPlaying ?? false) : false
    readonly property bool canTogglePlaying: activePlayerKnown ? (activePlayer?.canTogglePlaying ?? false) : false
    readonly property bool canGoPrevious: activePlayerKnown ? (activePlayer?.canGoPrevious ?? false) : false
    readonly property bool canGoNext: activePlayerKnown ? (activePlayer?.canGoNext ?? false) : false
    readonly property bool canSeek: activePlayerKnown && (activePlayer?.canSeek ?? false) && (activePlayer?.positionSupported ?? false)
    readonly property bool canRaise: activePlayerKnown ? (activePlayer?.canRaise ?? false) : false
    readonly property bool canQuit: activePlayerKnown ? (activePlayer?.canQuit ?? false) : false
    readonly property bool volumeSupported: activePlayerKnown && (activePlayer?.volumeSupported ?? false) && (activePlayer?.canControl ?? false)
    readonly property bool shuffleSupported: activePlayerKnown && (activePlayer?.shuffleSupported ?? false) && (activePlayer?.canControl ?? false)

    readonly property string title: activePlayerKnown ? (activePlayer?.trackTitle ?? "") : ""
    readonly property string artist: activePlayerKnown ? (activePlayer?.trackArtist ?? "") : ""
    readonly property string album: activePlayerKnown ? (activePlayer?.trackAlbum ?? "") : ""
    readonly property string albumArtist: activePlayerKnown ? (activePlayer?.trackAlbumArtist ?? "") : ""
    readonly property string artUrl: activePlayerKnown ? (activePlayer?.trackArtUrl ?? "") : ""
    readonly property string playerName: activePlayerKnown ? (activePlayer?.identity ?? activePlayer?.desktopEntry ?? "") : ""
    readonly property string desktopEntry: activePlayerKnown ? (activePlayer?.desktopEntry ?? "") : ""
    readonly property string dbusName: activePlayerKnown ? (activePlayer?.dbusName ?? "") : ""

    readonly property real position: available ? livePosition : 0
    readonly property real length: activePlayerKnown ? (activePlayer?.length ?? 0) : 0
    readonly property real progress: length > 0 ? Math.max(0, Math.min(1, position / length)) : 0
    readonly property real volume: volumeSupported ? Math.max(0, Math.min(1, activePlayer?.volume ?? 1)) : 1
    readonly property bool shuffle: shuffleSupported ? Boolean(activePlayer?.shuffle ?? false) : false

    function acceptPlayer(player): bool {
        if (!player)
            return false

        const bus = player.dbusName ?? ""
        if (bus.startsWith("org.mpris.MediaPlayer2.playerctld"))
            return false

        if (bus.endsWith(".mpd") && !bus.endsWith("MediaPlayer2.mpd"))
            return false

        return true
    }

    function chooseBestPlayer(): void {
        const candidates = root.players
        if (candidates.length === 0) {
            root.activePlayer = null
            root.livePosition = 0
            return
        }

        const playing = candidates.find(player => player.isPlaying)
        if (playing) {
            root.activePlayer = playing
            root.refreshPosition()
            return
        }

        if (root.activePlayer && candidates.includes(root.activePlayer)) {
            root.refreshPosition()
            return
        }

        root.activePlayer = candidates[0]
        root.refreshPosition()
    }

    function promote(player): void {
        if (!root.acceptPlayer(player))
            return
        if (player.isPlaying || root.activePlayer === null) {
            root.activePlayer = player
            root.refreshPosition()
        }
    }

    function selectPlayer(index: int): void {
        if (index < 0 || index >= root.players.length)
            return
        root.activePlayer = root.players[index]
        root.refreshPosition()
    }

    function cyclePlayer(direction: int): void {
        const count = root.players.length
        if (count <= 1)
            return
        const current = root.activePlayerIndex >= 0 ? root.activePlayerIndex : 0
        const nextIndex = (current + (direction >= 0 ? 1 : -1) + count) % count
        root.selectPlayer(nextIndex)
    }

    function togglePlaying(): void {
        if (root.canTogglePlaying)
            root.activePlayer.togglePlaying()
    }

    function previous(): void {
        if (root.canGoPrevious)
            root.activePlayer.previous()
    }

    function next(): void {
        if (root.canGoNext)
            root.activePlayer.next()
    }

    function seekRatio(ratio: real): void {
        if (!root.canSeek || root.length <= 0)
            return
        const target = Math.max(0, Math.min(1, ratio)) * root.length
        root.activePlayer.position = target
        root.samplePosition(target)
    }

    function seekSeconds(offset: real): void {
        if (!root.activePlayerKnown || !root.activePlayer?.canSeek)
            return
        root.activePlayer.seek(offset)
        root.samplePosition(root.livePosition + offset)
    }

    function setVolume(value: real): void {
        if (!root.volumeSupported)
            return
        root.activePlayer.volume = Math.max(0, Math.min(1, value))
    }

    function toggleShuffle(): void {
        if (root.shuffleSupported)
            root.activePlayer.shuffle = !root.activePlayer.shuffle
    }

    function raisePlayer(): void {
        if (root.canRaise)
            root.activePlayer.raise()
    }

    function quitPlayer(): void {
        if (root.canQuit)
            root.activePlayer.quit()
    }

    function pauseAll(): void {
        for (const player of root.players) {
            if (player.canPause)
                player.pause()
        }
    }

    // Reading MprisPlayer.position asks the remote player for a fresh value.
    // Do that only at meaningful synchronization points; polling a player that
    // has just disappeared creates repeated ServiceUnknown D-Bus warnings.
    function refreshPosition(): void {
        if (!root.activePlayerKnown || !(root.activePlayer?.positionSupported ?? false)) {
            root.livePosition = 0
            return
        }
        root.samplePosition(Number(root.activePlayer.position ?? 0))
    }

    function advanceLocalPosition(): void {
        if (!root.activePlayerKnown || !root.isPlaying) return
        const now = Date.now()
        if (now < root.sampledAt || now - root.sampledAt > 1500) {
            root.refreshPosition()
            return
        }
        root.samplePosition(root.livePosition + (now - root.sampledAt) / 1000 * root.playbackRate)
        if (root.length > 0) root.livePosition = Math.min(root.length, root.livePosition)
    }

    function formatTime(seconds: real): string {
        const safe = Math.max(0, Math.floor(Number(seconds) || 0))
        const minutes = Math.floor(safe / 60)
        const remaining = safe % 60
        return minutes + ":" + String(remaining).padStart(2, "0")
    }

    onPlayersChanged: Qt.callLater(root.chooseBestPlayer)
    onActivePlayerChanged: {
        if (!root.activePlayerKnown) {
            root.livePosition = 0
            return
        }
        Qt.callLater(root.refreshPosition)
    }

    Timer {
        interval: 500
        repeat: true
        running: root.activePlayerKnown && root.isPlaying
        onTriggered: root.advanceLocalPosition()
    }

    Instantiator {
        model: Mpris.players

        Connections {
            required property MprisPlayer modelData
            target: modelData

            Component.onCompleted: root.promote(modelData)
            Component.onDestruction: {
                if (root.activePlayer === modelData) {
                    root.activePlayer = null
                    root.livePosition = 0
                }
                Qt.callLater(root.chooseBestPlayer)
            }

            function onPlaybackStateChanged(): void {
                if (modelData.isPlaying) {
                    root.activePlayer = modelData
                    root.refreshPosition()
                } else if (root.activePlayer === modelData) {
                    root.refreshPosition()
                    Qt.callLater(root.chooseBestPlayer)
                }
            }

            function onRateChanged(): void {
                if (root.activePlayer === modelData) root.refreshPosition()
            }

            function onPostTrackChanged(): void {
                if (modelData.isPlaying || root.activePlayer === modelData) {
                    root.activePlayer = modelData
                    Qt.callLater(root.refreshPosition)
                }
            }

            function onPositionChanged(): void {
                if (root.activePlayer === modelData && root.activePlayerKnown)
                    root.samplePosition(Number(modelData.position ?? root.livePosition))
            }
        }
    }

    IpcHandler {
        target: "valoraMpris"

        function playPause(): void { root.togglePlaying() }
        function previous(): void { root.previous() }
        function next(): void { root.next() }
        function pauseAll(): void { root.pauseAll() }
        function playerNext(): void { root.cyclePlayer(1) }
        function playerPrevious(): void { root.cyclePlayer(-1) }
        function seekForward(): void { root.seekSeconds(10) }
        function seekBack(): void { root.seekSeconds(-10) }
    }
}
