pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.valora.config
import qs.modules.valora.services

Scope {
    id: root

    property bool lyricsOpen: false
    property bool lyricsFocus: false

    // The default player lives at a configurable screen edge. Gaming scenes
    // keep their own corner and use an even denser presentation so media
    // controls never sit on the aiming/focus area.
    readonly property bool gamingScene: ValoraScenes.gaming
    readonly property bool gamingEdgeMode: root.gamingScene && !root.lyricsFocus
    readonly property int gamingAutoHideSeconds: ValoraConfig.sanitizeMediaOverlayGamingAutoHideSeconds(
        ValoraConfig.mediaOverlayGamingAutoHideSeconds)
    readonly property bool gamingAutoHideEnabled: root.gamingScene && root.gamingAutoHideSeconds > 0
    readonly property string overlayPosition: root.gamingScene
        ? ValoraConfig.sanitizeMediaOverlayPosition(ValoraConfig.mediaOverlayGamingPosition)
        : ValoraConfig.sanitizeMediaOverlayPosition(ValoraConfig.mediaOverlayPosition)
    readonly property bool positionLeft: root.overlayPosition.endsWith("-left")
    readonly property bool positionRight: root.overlayPosition.endsWith("-right")
    readonly property bool positionTop: root.overlayPosition.startsWith("top-")
    readonly property bool positionBottom: root.overlayPosition.startsWith("bottom-")

    readonly property color lyricsFocusForeground: "#fffdfc"
    readonly property color lyricsFocusSecondary: "#e7e5ef"
    readonly property color lyricsFocusHalo: Qt.rgba(0.01, 0.012, 0.02, 0.88)

    readonly property color playerAccent: ValoraCoverAccent.available
        ? ValoraCoverAccent.accent
        : ValoraTheme.accent
    readonly property real lyricsFocusAccentMix: 0.30
    readonly property color lyricsFocusActive: Qt.rgba(
        root.lyricsFocusForeground.r * (1 - root.lyricsFocusAccentMix) + root.playerAccent.r * root.lyricsFocusAccentMix,
        root.lyricsFocusForeground.g * (1 - root.lyricsFocusAccentMix) + root.playerAccent.g * root.lyricsFocusAccentMix,
        root.lyricsFocusForeground.b * (1 - root.lyricsFocusAccentMix) + root.playerAccent.b * root.lyricsFocusAccentMix,
        1)

    readonly property var focusedScreen: Quickshell.screens.find(candidate => candidate.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]

    function armGamingAutoHide(): void {
        gamingAutoHideTimer.stop()
        if (!ValoraState.mediaOverlayOpen
                || !root.gamingAutoHideEnabled
                || root.lyricsOpen
                || root.lyricsFocus
                || mediaHover.hovered)
            return
        gamingAutoHideTimer.interval = root.gamingAutoHideSeconds * 1000
        gamingAutoHideTimer.restart()
    }

    function toggle(): void {
        ValoraState.mediaOverlayOpen = !ValoraState.mediaOverlayOpen
        Qt.callLater(root.armGamingAutoHide)
    }
    function open(): void {
        ValoraState.mediaOverlayOpen = true
        Qt.callLater(root.armGamingAutoHide)
    }
    function close(): void {
        gamingAutoHideTimer.stop()
        ValoraState.mediaOverlayOpen = false
        root.lyricsOpen = false
        root.lyricsFocus = false
    }
    function showLyrics(): void {
        gamingAutoHideTimer.stop()
        ValoraState.mediaOverlayOpen = true
        root.lyricsOpen = true
        root.lyricsFocus = false
        if (!ValoraLyrics.available && !ValoraLyrics.loading)
            ValoraLyrics.forceRefresh()
        Qt.callLater(() => root.centerCurrentLyric(false))
    }
    function toggleLyrics(): void {
        if (root.lyricsOpen) {
            root.lyricsOpen = false
            root.lyricsFocus = false
            Qt.callLater(root.armGamingAutoHide)
        } else {
            root.showLyrics()
        }
    }
    function toggleLyricsFocus(): void {
        gamingAutoHideTimer.stop()
        root.lyricsFocus = !root.lyricsFocus
        Qt.callLater(() => root.centerCurrentLyric(false))
    }
    function centerCurrentLyric(animated: bool): void {
        if (!root.lyricsOpen)
            return
        lyricsStage.centerCurrentLine(animated)
    }

    onGamingSceneChanged: Qt.callLater(root.armGamingAutoHide)
    onGamingAutoHideSecondsChanged: Qt.callLater(root.armGamingAutoHide)

    Connections {
        target: ValoraState
        function onMediaOverlayOpenChanged(): void {
            if (ValoraState.mediaOverlayOpen)
                Qt.callLater(root.armGamingAutoHide)
            else
                gamingAutoHideTimer.stop()
        }
    }

    Connections {
        target: ValoraLyrics
        function onCurrentLineIndexChanged(): void {
            if (!root.lyricsOpen || !ValoraLyrics.syncedAvailable || ValoraLyrics.currentLineIndex < 0)
                return
            Qt.callLater(() => root.centerCurrentLyric(true))
        }
    }

    PanelWindow {
        id: panelWindow

        visible: ValoraState.mediaOverlayOpen && !ValoraState.screenLocked
        screen: root.focusedScreen
        exclusiveZone: 0
        exclusionMode: root.lyricsFocus ? ExclusionMode.Ignore : ExclusionMode.Normal
        implicitWidth: root.lyricsFocus ? Math.max(1, screen?.width ?? 720)
            : root.lyricsOpen ? 620
            : root.gamingEdgeMode ? 430
            : 540
        implicitHeight: root.lyricsFocus ? Math.max(1, screen?.height ?? 520)
            : root.lyricsOpen ? 470
            : root.gamingEdgeMode ? 108
            : 126
        color: "transparent"

        WlrLayershell.namespace: "quickshell:valora-media-overlay"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            left: root.positionLeft
            right: root.positionRight
            top: root.positionTop
            bottom: root.positionBottom
        }
        margins {
            left: root.positionLeft && !root.lyricsFocus ? 24 : 0
            right: root.positionRight && !root.lyricsFocus ? 24 : 0
            top: root.positionTop && !root.lyricsFocus ? 26 : 0
            bottom: root.positionBottom && !root.lyricsFocus ? 26 : 0
        }

        Rectangle {
            anchors.fill: parent
            visible: root.lyricsFocus
            property color backdrop: root.playerAccent
            Behavior on backdrop { enabled: ValoraMotion.panelMotionEnabled; ColorAnimation { duration: 650 } }
            id: songBackground
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.tint("#10121b", Qt.alpha(songBackground.backdrop, 0.33))
                }
                GradientStop { position: 1; color: "#090a12" }
            }
        }

        ValoraSpectrum {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 8
            width: Math.min(320, parent.width / 2)
            height: 22
            color: root.playerAccent
            active: panelWindow.visible && root.lyricsFocus && ValoraMedia.isPlaying
                && ValoraMotion.panelTransformEnabled && !ValoraState.screenLocked
        }

        ValoraSurface {
            id: mediaSurface
            anchors.fill: parent
            surfaceRadius: ValoraTheme.radiusLarge
            raised: !root.lyricsFocus
            showSheen: !root.lyricsFocus
            showInnerRim: !root.lyricsFocus
            color: root.lyricsFocus ? "transparent" : ValoraTheme.surfaceRaised
            border.width: root.lyricsFocus ? 0 : 1
            border.color: root.lyricsFocus ? "transparent" : ValoraTheme.borderStrong
            clip: true
            opacity: panelWindow.visible ? 1 : 0

            HoverHandler {
                id: mediaHover
                onHoveredChanged: {
                    if (hovered)
                        gamingAutoHideTimer.stop()
                    else
                        root.armGamingAutoHide()
                }
            }

            Behavior on opacity {
                NumberAnimation { duration: ValoraMotion.micro; easing.type: ValoraMotion.easeStandard }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: root.lyricsFocus ? 32 : 9
                anchors.leftMargin: root.lyricsFocus ? Math.max(20, parent.width * 0.14) : 9
                anchors.rightMargin: anchors.leftMargin
                spacing: root.lyricsOpen && !root.lyricsFocus ? 7 : 0

                ValoraMediaLyricsStage {
                    id: lyricsStage
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: root.lyricsOpen

                    playbackPosition: root.lyricsOpen && ValoraLyrics.syncedAvailable ? ValoraMedia.position : 0
                    focusMode: root.lyricsFocus
                    artUrl: ValoraMedia.artUrl
                    accent: root.playerAccent
                    title: ValoraMedia.title.length > 0 ? ValoraMedia.title : qsTr("Lyrics")
                    subtitle: ValoraLyrics.syncedAvailable
                        ? qsTr("%1 · synced by %2").arg(ValoraMedia.artist).arg(ValoraLyrics.providerName)
                        : ValoraMedia.artist
                    mediaAvailable: ValoraMedia.available
                    lyricsLoading: ValoraLyrics.loading
                    lyricsAvailable: ValoraLyrics.available
                    instrumental: ValoraLyrics.instrumental
                    errorText: ValoraLyrics.errorText
                    lines: ValoraLyrics.displayLines
                    syncedAvailable: ValoraLyrics.syncedAvailable
                    syncedIndex: ValoraLyrics.currentLineIndex
                    canSeek: ValoraMedia.canSeek
                    focusActive: root.lyricsFocusActive
                    focusSecondary: root.lyricsFocusSecondary
                    focusHalo: root.lyricsFocusHalo
                    lyricEffectMode: ValoraConfig.lyricEffectMode
                    lyricEffectActive: root.lyricsOpen
                        && ValoraMedia.isPlaying
                        && !root.gamingScene
                        && ValoraMotion.panelMotionEnabled

                    onEffectModeRequested: {
                        const choices = ["off", "gentle", "expressive"]
                        const index = choices.indexOf(ValoraConfig.lyricEffectMode)
                        ValoraConfig.lyricEffectMode = choices[(index + 1) % choices.length]
                    }
                    onBackRequested: {
                        root.lyricsOpen = false
                        Qt.callLater(root.armGamingAutoHide)
                    }
                    onRefreshRequested: ValoraLyrics.forceRefresh()
                    onFocusRequested: root.toggleLyricsFocus()
                    onCloseRequested: root.close()
                    onSeekRequested: time => {
                        if (ValoraMedia.length > 0)
                            ValoraMedia.seekRatio(time / ValoraMedia.length)
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.lyricsOpen && !root.lyricsFocus ? 1 : 0
                    visible: root.lyricsOpen && !root.lyricsFocus
                    color: ValoraTheme.borderFaint
                }

                ValoraMediaPlayerHud {
                    id: playerHud
                    Layout.fillWidth: true
                    Layout.preferredHeight: visible ? implicitHeight : 0
                    visible: !root.lyricsFocus

                    lyricsOpen: root.lyricsOpen
                    gamingEdgeMode: root.gamingEdgeMode
                    mediaAvailable: ValoraMedia.available
                    playing: ValoraMedia.isPlaying
                    canSeek: ValoraMedia.canSeek
                    canRaise: ValoraMedia.canRaise
                    canGoPrevious: ValoraMedia.canGoPrevious
                    canTogglePlaying: ValoraMedia.canTogglePlaying
                    canGoNext: ValoraMedia.canGoNext
                    volumeSupported: ValoraMedia.volumeSupported
                    playerCount: ValoraMedia.playerCount
                    progress: ValoraMedia.progress
                    volume: ValoraMedia.volume
                    accent: root.playerAccent
                    artUrl: ValoraMedia.artUrl
                    playerName: ValoraMedia.playerName
                    title: ValoraMedia.title
                    artist: ValoraMedia.artist
                    album: ValoraMedia.album
                    elapsedText: ValoraMedia.length > 0
                        ? ValoraMedia.formatTime(ValoraMedia.position)
                        : "--:--"
                    remainingText: ValoraMedia.length > 0
                        ? "−" + ValoraMedia.formatTime(Math.max(0, ValoraMedia.length - ValoraMedia.position))
                        : "--:--"

                    onCyclePlayerRequested: step => ValoraMedia.cyclePlayer(step)
                    onSeekRequested: ratio => ValoraMedia.seekRatio(ratio)
                    onLyricsRequested: root.toggleLyrics()
                    onRaiseRequested: ValoraMedia.raisePlayer()
                    onCloseRequested: root.close()
                    onPreviousRequested: ValoraMedia.previous()
                    onTogglePlayingRequested: ValoraMedia.togglePlaying()
                    onNextRequested: ValoraMedia.next()
                    onVolumeRequested: value => ValoraMedia.setVolume(value)
                }
            }
        }
    }

    Timer {
        id: gamingAutoHideTimer
        interval: Math.max(1000, root.gamingAutoHideSeconds * 1000)
        repeat: false
        onTriggered: {
            if (root.gamingAutoHideEnabled
                    && ValoraState.mediaOverlayOpen
                    && !root.lyricsOpen
                    && !root.lyricsFocus
                    && !mediaHover.hovered)
                root.close()
            else
                root.armGamingAutoHide()
        }
    }

    IpcHandler {
        target: "valoraMedia"
        function toggle(): void { root.toggle() }
        function open(): void { root.open() }
        function close(): void { root.close() }
        function lyrics(): void { root.showLyrics() }
    }

    CompositorGlobalShortcut {
        name: "valoraMediaOverlayToggle"
        description: "Toggle the Valora media overlay"
        onPressed: root.toggle()
    }
}
