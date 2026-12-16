pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.modules.valora.services

ValoraSurface {
    id: root
    property bool compact: false
    readonly property bool hasMedia: ValoraMedia.available
    readonly property string coverUrl: root.hasMedia ? String(ValoraMedia.artUrl ?? "") : ""
    readonly property bool expanded: height >= 290 && width >= 300
    property bool showLyrics: true
    readonly property bool readable: root.hasMedia && !ValoraLyrics.instrumental && ValoraLyrics.displayLines.length > 0
    readonly property bool miniLyrics: !root.expanded && root.hasMedia && root.showLyrics && ValoraLyrics.syncedAvailable
    implicitHeight: root.hasMedia && !root.compact ? 360 : 176
    surfaceRadius: ValoraTheme.radiusHero
    idleColor: ValoraTheme.surfaceDeep
    idleBorderColor: ValoraTheme.borderStrong
    showSheen: false
    showInnerRim: false
    clip: true

    Rectangle {
        anchors.fill: parent
        radius: root.surfaceRadius
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: ValoraTheme.accentSoft }
            GradientStop { position: 1; color: "transparent" }
        }
        opacity: 0.35
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.expanded ? 16 : 10
        spacing: 8
        RowLayout {
            Layout.fillWidth: true
            spacing: 16
            Item {
                visible: root.width >= 280
                Layout.preferredWidth: visible ? Math.min(root.width * 0.33, root.expanded ? 136 : 108) : 0
                Layout.preferredHeight: width
                Canvas {
                    id: record
                    anchors.fill: parent
                    property string art: root.visible && root.hasMedia ? root.coverUrl : ""
                    property string previousArt: ""
                    property real progress: ValoraMedia.progress
                    onProgressChanged: if (record.visible && root.visible && root.hasMedia) requestPaint()
                    onArtChanged: {
                        if (previousArt.length) unloadImage(previousArt)
                        previousArt = art
                        if (art.length) loadImage(art)
                        requestPaint()
                    }
                    onImageLoaded: requestPaint()
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                    Connections {
                        target: ValoraTheme
                        function onAccentChanged() { record.requestPaint() }
                        function onSurfaceDeepChanged() { record.requestPaint() }
                    }
                    onPaint: {
                        const c = getContext("2d"), size = Math.min(width, height), r = size / 2
                        c.reset(); c.save(); c.beginPath(); c.arc(r, r, r - 3, 0, Math.PI * 2); c.clip()
                        c.fillStyle = ValoraTheme.surfaceDeep; c.fillRect(0, 0, size, size)
                        if (art.length && isImageLoaded(art)) {
                            c.drawImage(art, 0, 0, size, size)
                        }
                        c.strokeStyle = ValoraTheme.accent; c.lineWidth = 1
                        for (let n = 0; n < 5; n++) {
                            c.globalAlpha = 0.12; c.beginPath(); c.arc(r, r, r * (0.45 + n * 0.11), 0, Math.PI * 2); c.stroke()
                        }
                        c.globalAlpha = 1; c.restore()
                        c.strokeStyle = ValoraTheme.accent; c.lineWidth = 2
                        c.globalAlpha = 0.25; c.beginPath(); c.arc(r, r, r - 2, 0, Math.PI*2); c.stroke()
                        c.globalAlpha = 1; c.lineWidth = 3
                        c.beginPath(); c.arc(r, r, r - 2, -Math.PI/2, -Math.PI/2 + Math.PI*2*Math.max(0, Math.min(1, progress))); c.stroke()
                    }
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width * 0.27
                    height: width
                    radius: width / 2
                    color: ValoraTheme.accentSoft
                    border.color: ValoraTheme.accent
                    Rectangle {
                        anchors.centerIn: parent
                        width: 9; height: 9; radius: 5
                        color: ValoraTheme.surfaceDeep
                    }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: root.expanded ? 4 : 2
                Text {
                    font.family: ValoraTheme.interfaceFont
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    text: root.hasMedia ? (ValoraMedia.title || qsTr("Unknown track")) : qsTr("Your next favourite song")
                    color: ValoraTheme.text
                    font.pixelSize: root.expanded ? 18 : 15
                    font.weight: Font.Bold
                    maximumLineCount: root.expanded && root.height >= 330 ? 2 : 1; wrapMode: Text.WordWrap; elide: Text.ElideRight
                }
                Text {
                    font.family: ValoraTheme.interfaceFont
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    text: root.hasMedia ? (ValoraMedia.artist || ValoraMedia.playerName) : qsTr("Start a player to bring this record to life")
                    color: ValoraTheme.textMuted
                    font.pixelSize: 12
                    elide: Text.ElideRight
                }
                Text {
                    font.family: ValoraTheme.interfaceFont
                    visible: root.hasMedia && root.expanded
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    text: ValoraMedia.playerName
                    color: ValoraTheme.accent
                    font.pixelSize: 10; elide: Text.ElideRight
                }
                Loader {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 18
                    visible: active
                    active: root.miniLyrics && root.visible
                    sourceComponent: ValoraDesktopLyrics { singleLine: true }
                }
                ValoraSlider {
                    Layout.fillWidth: true
                    visible: root.hasMedia
                    enabled: ValoraMedia.canSeek
                    value: ValoraMedia.progress
                    trackHeight: 4
                    onMoved: value => ValoraMedia.seekRatio(value)
                    Accessible.name: qsTr("Track position")
                }
                RowLayout {
                    visible: root.hasMedia && root.expanded
                    Layout.fillWidth: true
                    Text { font.family: ValoraTheme.interfaceFont; text: ValoraMedia.formatTime(ValoraMedia.position); color: ValoraTheme.textMuted; font.pixelSize: 10 }
                    Item { Layout.fillWidth: true }
                    Text { font.family: ValoraTheme.interfaceFont; text: ValoraMedia.formatTime(ValoraMedia.length); color: ValoraTheme.textMuted; font.pixelSize: 10 }
                }
                RowLayout {
                    visible: root.hasMedia
                    spacing: 8
                    ValoraIconButton {
                        icon: "skip_previous"; buttonSize: 28
                        enabled: ValoraMedia.canGoPrevious
                        Accessible.name: qsTr("Previous track")
                        onClicked: ValoraMedia.previous()
                    }
                    ValoraIconButton {
                        icon: ValoraMedia.isPlaying ? "pause" : "play_arrow"
                        buttonSize: 34; emphasized: true
                        enabled: ValoraMedia.canTogglePlaying
                        Accessible.name: ValoraMedia.isPlaying ? qsTr("Pause") : qsTr("Play")
                        onClicked: ValoraMedia.togglePlaying()
                    }
                    ValoraIconButton {
                        icon: "skip_next"; buttonSize: 28
                        enabled: ValoraMedia.canGoNext
                        Accessible.name: qsTr("Next track")
                        onClicked: ValoraMedia.next()
                    }
                }
            }
        }
        Rectangle { visible: root.expanded; Layout.fillWidth: true; implicitHeight: 1; color: ValoraTheme.borderFaint }
        RowLayout {
            visible: root.expanded
            Layout.fillWidth: true
            spacing: 5
            ValoraIconButton {
                icon: "subtitles"; emphasized: root.showLyrics
                Accessible.name: qsTr("Lyrics")
                onClicked: root.showLyrics = !root.showLyrics
            }
            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                font.family: ValoraTheme.interfaceFont
                text: !root.showLyrics ? qsTr("Album")
                    : !ValoraLyrics.syncedAvailable ? qsTr("Lyrics")
                    : modes.currentTitle
                color: ValoraTheme.text
                font.pixelSize: 13
                elide: Text.ElideRight
            }
            ValoraDesktopLyricModes {
                id: modes
                visible: root.showLyrics && root.hasMedia && ValoraLyrics.syncedAvailable
            }
            ValoraIconButton {
                icon: "refresh"; buttonSize: 26
                visible: root.hasMedia && root.showLyrics
                Accessible.name: qsTr("Refresh lyrics")
                onClicked: ValoraLyrics.forceRefresh()
            }
        }
        Loader {
            Layout.fillWidth: true
            Layout.fillHeight: true
            active: root.visible && root.expanded && root.showLyrics && root.readable
            visible: active
            sourceComponent: ValoraDesktopLyrics {}
        }
        Text {
            font.family: ValoraTheme.interfaceFont
            visible: root.expanded && (!root.showLyrics || !root.readable)
            Layout.fillWidth: true
            Layout.fillHeight: true
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            text: !root.showLyrics ? (ValoraMedia.album || qsTr("No album information"))
                : !root.hasMedia ? qsTr("Start playback in any MPRIS player")
                : ValoraLyrics.loading ? qsTr("Finding lyrics…")
                : ValoraLyrics.instrumental ? "♫  " + qsTr("Instrumental")
                : ValoraLyrics.errorText || qsTr("Lyrics will appear here when available")
            textFormat: Text.PlainText
            color: ValoraTheme.textMuted
            font.pixelSize: 13
            wrapMode: Text.WordWrap
        }
    }
}
