pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects

// Shared wallpaper reveal primitive. The Settings previews and the desktop
// renderer both use this component, so the selected transition is not merely
// a decorative mock-up.
Item {
    id: root

    property url source: ""
    property string effectType: "fade"
    property real progress: 1
    property real strength: 0.65
    readonly property int variant: ["wave", "lens", "blinds", "swipe", "paint", "clock", "hex", "ink", "spiral", "curtain", "diamond", "tide", "petals", "prism", "ripple", "shutter", "rain"].indexOf(effectType)
    readonly property bool software: GraphicsInfo.api === GraphicsInfo.Software
    readonly property bool shaderActive: variant >= 0 && !software && progress < 1
    readonly property bool ready: fadeImage.status === Image.Ready
    readonly property bool plainImage: progress >= 1 || effectType === "fade" || effectType === "zoom"
        || variant >= 0 || (effectType === "circle" && (software || progress >= 1))
    property int dissolveColumns: 8
    property int dissolveRows: 5

    readonly property int tileCount: Math.max(1, dissolveColumns * dissolveRows)

    clip: true

    Image {
        id: fadeImage
        anchors.fill: parent
        source: root.source
        sourceSize: Qt.size(Math.max(1, root.width), Math.max(1, root.height))
        asynchronous: true
        cache: true
        smooth: true
        fillMode: Image.PreserveAspectCrop
        visible: root.plainImage && (!root.shaderActive || reveal.status === ShaderEffect.Error)
        opacity: root.shaderActive && reveal.status !== ShaderEffect.Error ? 1 : root.progress
        scale: root.effectType === "zoom" || (root.software && root.variant >= 0)
            ? 1 + (1 - root.progress) * 0.16 * root.strength : 1
        layer.enabled: root.shaderActive
    }

    ShaderEffect {
        id: reveal
        anchors.fill: parent
        visible: root.shaderActive && status !== ShaderEffect.Error
        property variant source: fadeImage
        property real phase: root.progress
        property real variant: root.variant
        property real strength: root.strength
        property real aspect: width / Math.max(1, height)
        fragmentShader: root.shaderActive ? Qt.resolvedUrl("shaders/reveal.frag.qsb") : ""
    }

    Item {
        id: wipeViewport
        anchors.fill: parent
        clip: true
        visible: !root.plainImage && root.effectType === "wipe"
        Item {
            width: root.width * Math.max(0, Math.min(1, root.progress))
            height: root.height
            clip: true
            Image {
                width: root.width
                height: root.height
                source: wipeViewport.visible ? root.source : ""
                sourceSize: Qt.size(Math.max(1, root.width), Math.max(1, root.height))
                asynchronous: true
                cache: true
                smooth: true
                fillMode: Image.PreserveAspectCrop
            }
        }
    }

    Image {
        id: circleSource
        anchors.fill: parent
        source: circleMask.layer.enabled ? root.source : ""
        sourceSize: Qt.size(Math.max(1, root.width), Math.max(1, root.height))
        asynchronous: true
        cache: true
        smooth: true
        fillMode: Image.PreserveAspectCrop
        visible: false
    }

    Item {
        id: circleMask
        layer.enabled: root.effectType === "circle" && !root.software && root.progress < 1
        anchors.fill: parent
        visible: false
        Rectangle {
            readonly property real diameter: Math.max(root.width, root.height) * 1.55
                * Math.max(0, Math.min(1, root.progress))
            width: diameter
            height: diameter
            radius: diameter / 2
            anchors.centerIn: parent
            color: "white"
        }
    }

    MultiEffect {
        anchors.fill: parent
        source: circleSource
        maskEnabled: root.effectType === "circle"
        maskSource: circleMask
        visible: circleMask.layer.enabled
    }

    Grid {
        anchors.fill: parent
        columns: Math.max(1, root.dissolveColumns)
        rows: Math.max(1, root.dissolveRows)
        visible: !root.plainImage && root.effectType === "dissolve"
        Repeater {
            model: !root.plainImage && root.effectType === "dissolve" ? root.tileCount : 0
            delegate: Item {
                required property int index
                readonly property int columnIndex: index % Math.max(1, root.dissolveColumns)
                readonly property int rowIndex: Math.floor(index / Math.max(1, root.dissolveColumns))
                readonly property real threshold: {
                    const seed = (index * 37 + rowIndex * 17 + columnIndex * 13) % 101
                    return seed / 101
                }
                width: root.width / Math.max(1, root.dissolveColumns)
                height: root.height / Math.max(1, root.dissolveRows)
                // Clip one shared, aspect-cropped image in logical pixels.
                // sourceClipRect uses image pixels, not normalized UV coordinates.
                clip: true
                opacity: Math.max(0, Math.min(1, (root.progress * 1.16 - threshold) / 0.16))
                Image {
                    x: -parent.x
                    y: -parent.y
                    width: root.width
                    height: root.height
                    source: root.source
                    sourceSize: Qt.size(Math.max(1, root.width), Math.max(1, root.height))
                    asynchronous: true
                    cache: true
                    smooth: true
                    fillMode: Image.PreserveAspectCrop
                }
            }
        }
    }
}
