pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtMultimedia
import qs.modules.valora.config
import qs.modules.valora.services

Item {
    id: root

    required property string outputName
    required property real paneRadius
    required property point offset
    required property size viewport
    readonly property var style: ValoraConfig.style
    readonly property bool liquid: style.liquidGlass === true
    readonly property bool accelerated: GraphicsInfo.api !== GraphicsInfo.Software && !ValoraMotion.conserving
    readonly property string path: ValoraConfig.wallpaperPathForScreen(outputName) || ValoraPaths.defaultWallpaperPath
    readonly property bool video: ValoraWallpapers.isVideo(path)
    readonly property string picture: video ? ValoraWallpapers.generatedVideoPosterUrl(path) : ValoraPaths.fileUrl(path)
    readonly property bool ready: picture.length ? image.status === Image.Ready : still.item?.ready ?? false
    readonly property real strength: Number(style.glassBlur ?? 0.56)
    readonly property real tint: Number(style.glassTint ?? 0.44)
    readonly property real depth: liquid ? Number(style.glassDepth ?? 0.64) : 0
    readonly property real gloss: liquid ? Number(style.glassGloss ?? 0.7) : 0
    readonly property bool prism: liquid && style.glassFinish === "prism"
    readonly property bool satin: liquid && style.glassFinish === "satin"

    readonly property bool fallback: !accelerated || lens.status === ShaderEffect.Error
    clip: fallback

    // A single, bounded texture of the current desktop, never a screen capture.
    // Moving the window changes sample coordinates, not the blur input.
    Item {
        id: wallpaper
        visible: root.fallback
        x: root.fallback ? -root.offset.x : 0
        y: root.fallback ? -root.offset.y : 0
        opacity: root.fallback ? 1 - root.tint : 1
        width: root.fallback ? root.viewport.width : Math.min(960, root.viewport.width)
        height: Math.max(1, Math.round(width * root.viewport.height / Math.max(1, root.viewport.width)))
        layer.enabled: root.accelerated
        layer.smooth: true
        Image {
            id: image
            anchors.fill: parent
            source: root.picture
            // Software rendering softens the wallpaper by upscaling a thumbnail.
            sourceSize.width: root.fallback ? Math.round(1280 / (1 + root.strength * 64)) : 1280
            smooth: true
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
        Loader {
            id: still
            anchors.fill: parent
            active: root.video && !root.picture
            sourceComponent: VideoOutput {
                id: frame
                property bool ready: false
                fillMode: VideoOutput.PreserveAspectCrop
                MediaPlayer {
                    source: ValoraPaths.fileUrl(root.path)
                    videoOutput: frame
                    activeAudioTrack: -1
                    onTracksChanged: activeAudioTrack = -1
                    autoPlay: true
                    onSourceChanged: frame.ready = false
                    onPositionChanged: value => {
                        if (value > 0 && playing) {
                            pause()
                            frame.ready = true
                        }
                    }
                }
            }
        }
    }

    MultiEffect {
        id: frost
        visible: false
        width: wallpaper.width
        height: wallpaper.height
        source: wallpaper
        autoPaddingEnabled: false
        blurEnabled: root.accelerated && root.strength > 0
        blurMax: 48
        blur: root.strength * (root.satin || !root.liquid ? 1 : 0.46)
        layer.enabled: root.accelerated
        layer.smooth: true
    }

    HoverHandler { id: pointer; enabled: root.liquid && root.accelerated && ValoraMotion.panelTransformEnabled }

    ShaderEffect {
        id: lens
        anchors.fill: parent
        visible: !root.fallback && root.ready
        readonly property variant source: frost
        readonly property vector2d paneSize: Qt.vector2d(width, height)
        readonly property vector2d screenSize: Qt.vector2d(Math.max(1, root.viewport.width), Math.max(1, root.viewport.height))
        readonly property vector2d origin: Qt.vector2d(root.offset.x, root.offset.y)
        readonly property vector2d light: pointer.hovered
            ? Qt.vector2d(pointer.point.position.x, pointer.point.position.y) : Qt.vector2d(width * 0.15, -height * 0.3)
        readonly property real curve: root.paneRadius
        readonly property real depth: root.depth * (root.satin ? 0.45 : 1)
        readonly property real gloss: root.gloss
        readonly property real dispersion: root.prism ? 1 : 0
        readonly property real saturation: root.satin ? 0.65 : root.liquid ? 1.25 : 1
        readonly property real density: 1 - root.tint
        readonly property color tone: ValoraTheme.backgroundElevated
        fragmentShader: Qt.resolvedUrl("shaders/liquid.frag.qsb")
    }
}
