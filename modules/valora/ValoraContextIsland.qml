import QtQuick

import qs.modules.valora.config
import qs.modules.valora.services

ValoraSurface {
    id: root

    property string densityMode: "full"  // full | compact | icon
    // Only the Bar passes this flag. Other Context Island instances keep
    // their original material and urgent state emphasis.
    property bool chromaticBackground: false
    property bool integratedBackground: false
    readonly property bool nova: ValoraConfig.barStylePreset === "nova"
    readonly property bool condensed: densityMode !== "full" || (nova && mediaMode && !trackPeek.running)
    Timer { id: trackPeek; interval: 3400 }
    Connections {
        target: ValoraMedia
        enabled: root.nova && root.visible
        function onTitleChanged(): void {
            if (ValoraMedia.title.length && !ValoraState.screenLocked)
                trackPeek.restart()
        }
    }
    readonly property bool iconOnly: densityMode === "icon"
    readonly property var styleConfig: ValoraConfig.style ?? ({})
    readonly property real islandScale: Number(styleConfig.contextIslandScale ?? 1.0)
    readonly property bool showDetail: !root.condensed
        && (styleConfig.contextIslandDetail === undefined ? true : Boolean(styleConfig.contextIslandDetail))
    readonly property bool showIndicators: !root.iconOnly
        && (styleConfig.contextIslandIndicators === undefined ? true : Boolean(styleConfig.contextIslandIndicators))
    readonly property bool priorityMode: ValoraContext.mode === "recording" || ValoraContext.mode === "privacy"
    readonly property bool progressMode: ValoraContext.mode === "event" && ValoraContext.eventProgress >= 0
    readonly property bool mediaMode: ValoraContext.mode === "media"
    readonly property bool albumArtAvailable: root.mediaMode
        && ValoraMedia.available && String(ValoraMedia.artUrl ?? "").length > 0
    readonly property bool haloStyle: ValoraConfig.barStylePreset === "halo"
    readonly property bool mediaProgressMode: root.mediaMode
        && ValoraMedia.available
        && ValoraMedia.length > 0
    readonly property bool showProgress: !root.iconOnly && (root.progressMode || root.mediaProgressMode)
    readonly property real progressValue: root.progressMode
        ? ValoraContext.eventProgress
        : root.mediaProgressMode ? ValoraMedia.progress : 0
    readonly property bool morphMotionAllowed: root.visible
        && ValoraMotion.transformMotionEnabled
        && !ValoraPerformance.gameModeActive

    readonly property string sceneId: ValoraScenes.activeSceneId
    readonly property bool sceneActive: root.sceneId !== "balanced"
    readonly property bool sceneAutomatic: ValoraContext.sceneAutomatic
    readonly property bool sceneMarkerVisible: root.sceneActive
        && ValoraContext.mode !== "scene"
        && !root.priorityMode
        && ValoraContext.mode !== "event"
        && !root.showProgress
    readonly property bool gameplayRecording: ValoraContext.gameplayRecording
    readonly property bool indicatorIsIcon: root.mediaMode
        || ValoraContext.mode === "scene"
        || root.gameplayRecording
        || (root.sceneActive && !root.priorityMode && ValoraContext.mode !== "event")

    readonly property color sceneColor: ValoraTheme.contextColor("scene", "", root.sceneId)
    readonly property color modeColor: ValoraTheme.contextColor(ValoraContext.mode, ValoraContext.eventTone, root.sceneId)
    readonly property int modeMinimumWidth: root.mediaMode ? 286
        : ValoraContext.mode === "privacy" ? 208
        : ValoraContext.mode === "recording" ? 218
        : ValoraContext.mode === "event" ? (root.progressMode ? 214 : 196)
        : ValoraContext.mode === "scene" ? 224
        : ValoraContext.mode === "window" ? 186
        : 168

    function sceneIcon(sceneId): string {
        switch (String(sceneId ?? "")) {
        case "gaming": return "sports_esports"
        case "focus": return "center_focus_strong"
        case "work": return "work"
        default: return "circle"
        }
    }

    readonly property string indicatorIcon: root.gameplayRecording ? "stop_circle"
        : root.mediaMode ? (ValoraMedia.isPlaying ? "pause" : "play_arrow")
        : ValoraContext.mode === "scene" ? (root.sceneAutomatic ? "auto_awesome" : "touch_app")
        : root.sceneActive ? root.sceneIcon(root.sceneId)
        : "circle"

    implicitWidth: {
        if (root.iconOnly)
            return 42
        if (root.condensed)
            return Math.max(130, Math.min(176, Math.round(160 * root.islandScale)))
        const titleWidth = titleMetrics.advanceWidth
        const detailWidth = root.showDetail ? detailMetrics.advanceWidth : 0
        const indicatorSpace = root.showIndicators ? (root.mediaMode ? 44 : root.indicatorIsIcon ? 34 : 28) : 10
        const contentWidth = Math.max(titleWidth, detailWidth) + 58 + indicatorSpace
        return Math.max(root.modeMinimumWidth, Math.min(root.mediaMode ? 440 : 380, Math.round(contentWidth * root.islandScale)))
    }
    implicitHeight: Math.max(38, Math.min(50, Math.round((root.showProgress ? ValoraTheme.islandHeight + 3 : ValoraTheme.islandHeight) * root.islandScale)))
    surfaceRadius: Math.min(ValoraTheme.radiusHero, height / 2)
    // Do not stack an opaque inner capsule on top of Halo's continuous
    // glass backing. Important media/privacy events keep their own emphasis.
    raised: root.priorityMode || (!root.haloStyle && !root.chromaticBackground && !root.integratedBackground)
    transparentIdle: (root.haloStyle || root.chromaticBackground || root.integratedBackground) && !root.priorityMode
    showSheen: root.priorityMode || (!root.haloStyle && !root.chromaticBackground && !root.integratedBackground)
    showInnerRim: root.priorityMode || (!root.haloStyle && !root.chromaticBackground && !root.integratedBackground)
    clip: true
    border.width: (root.haloStyle || root.chromaticBackground || root.integratedBackground) && !root.priorityMode ? 0 : 1
    border.color: root.priorityMode
        ? Qt.rgba(root.modeColor.r, root.modeColor.g, root.modeColor.b, 0.72)
        : ValoraContext.mode === "event"
            ? Qt.rgba(root.modeColor.r, root.modeColor.g, root.modeColor.b, 0.42)
            : ValoraContext.mode === "scene"
                ? Qt.rgba(root.sceneColor.r, root.sceneColor.g, root.sceneColor.b, 0.46)
                : root.sceneActive
                    ? Qt.rgba(root.sceneColor.r, root.sceneColor.g, root.sceneColor.b, 0.30)
                    : ValoraTheme.borderStrong

    Behavior on implicitWidth {
        enabled: root.morphMotionAllowed
        NumberAnimation {
            duration: ValoraMotion.standard
            easing.type: ValoraMotion.easeEmphasized
        }
    }

    Behavior on implicitHeight {
        enabled: root.morphMotionAllowed
        NumberAnimation {
            duration: ValoraMotion.shortDuration
            easing.type: ValoraMotion.easeEmphasized
        }
    }

    Behavior on border.color {
        enabled: root.morphMotionAllowed
        ColorAnimation { duration: ValoraMotion.micro }
    }

    Rectangle {
        id: activityWash
        anchors.fill: parent
        radius: parent.radius
        visible: ValoraContext.mode === "event" || ValoraContext.mode === "scene"
        color: root.modeColor
        opacity: ValoraContext.mode === "scene" ? 0.035 : 0.045

        Behavior on color { enabled: root.morphMotionAllowed; ColorAnimation { duration: ValoraMotion.micro } }
        Behavior on opacity { enabled: root.morphMotionAllowed; NumberAnimation { duration: ValoraMotion.micro } }
    }

    Rectangle {
        id: sceneMarker
        visible: root.sceneMarkerVisible
        anchors {
            right: parent.right
            bottom: parent.bottom
            rightMargin: 14
            bottomMargin: 4
        }
        width: Math.max(22, Math.min(42, Math.round(root.width * 0.12)))
        height: 2
        radius: 1
        color: root.sceneColor
        opacity: ValoraScenes.autoSceneActive ? 0.94 : 0.62

        Behavior on width {
            enabled: root.morphMotionAllowed
            NumberAnimation { duration: ValoraMotion.shortDuration; easing.type: ValoraMotion.easeEmphasized }
        }
        Behavior on color { enabled: root.morphMotionAllowed; ColorAnimation { duration: ValoraMotion.micro } }
        Behavior on opacity { enabled: root.morphMotionAllowed; NumberAnimation { duration: ValoraMotion.micro } }
    }

    Rectangle {
        id: iconPlate
        width: root.mediaMode
            ? Math.min(38, Math.max(32, Math.round(root.height - 6)))
            : Math.max(29, Math.min(34, Math.round(root.height * 0.70)))
        height: width
        radius: Math.min(ValoraTheme.radiusSmall, width / 2)
        clip: true
        anchors.left: parent.left
        anchors.leftMargin: root.iconOnly ? 5 : 7
        anchors.verticalCenter: parent.verticalCenter
        color: Qt.rgba(root.modeColor.r, root.modeColor.g, root.modeColor.b,
            root.priorityMode ? 0.16 : ValoraContext.mode === "idle" ? 0.055 : ValoraContext.mode === "scene" ? 0.13 : 0.10)
        border.width: 1
        border.color: Qt.rgba(root.modeColor.r, root.modeColor.g, root.modeColor.b,
            root.priorityMode ? 0.56 : ValoraContext.mode === "event" ? 0.38 : ValoraContext.mode === "scene" ? 0.40 : 0.24)

        Behavior on color { enabled: root.morphMotionAllowed; ColorAnimation { duration: ValoraMotion.micro } }
        Behavior on border.color { enabled: root.morphMotionAllowed; ColorAnimation { duration: ValoraMotion.micro } }

        // Artwork is decoded only while the media state is visible. Keep
        // the existing status symbol as a fallback for missing/error covers.
        Image {
            id: mediaCover
            anchors.fill: parent
            anchors.margins: 1
            visible: root.albumArtAvailable && status === Image.Ready
            source: root.albumArtAvailable && root.visible ? ValoraMedia.artUrl : ""
            sourceSize.width: 96
            sourceSize.height: 96
            asynchronous: true
            cache: true
            fillMode: Image.PreserveAspectCrop
        }

        ValoraIcon {
            anchors.centerIn: parent
            visible: !root.albumArtAvailable || mediaCover.status !== Image.Ready
            text: ValoraContext.icon
            iconSize: root.priorityMode ? 16 : 15
            fill: root.mediaMode
                || ValoraContext.mode === "recording"
                || ValoraContext.mode === "privacy"
                || ValoraContext.mode === "event"
                || ValoraContext.mode === "scene" ? 1 : 0
            symbolWeight: root.priorityMode || ValoraContext.mode === "event" || ValoraContext.mode === "scene" ? 560 : 470
            color: root.modeColor

            Behavior on color { enabled: root.morphMotionAllowed; ColorAnimation { duration: ValoraMotion.micro } }
        }
    }

    Column {
        visible: !root.iconOnly
        anchors.left: iconPlate.right
        anchors.leftMargin: 9
        anchors.right: root.showIndicators ? statusIndicator.left : parent.right
        anchors.rightMargin: root.showIndicators ? 8 : 13
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: root.showProgress ? -2 : 0
        spacing: root.showDetail ? 1 : 0

        Text {
            width: parent.width
            text: ValoraContext.title
            color: ValoraTheme.text
            font.pixelSize: ValoraTheme.typeLabel
            font.weight: root.priorityMode || ValoraContext.mode === "event" || ValoraContext.mode === "scene" ? Font.DemiBold : Font.Medium
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            visible: root.showDetail && text.length > 0
            text: ValoraContext.detail
            color: root.priorityMode || ValoraContext.mode === "event" || ValoraContext.mode === "scene"
                ? root.modeColor
                : ValoraTheme.textMuted
            opacity: root.priorityMode ? 0.90 : ValoraContext.mode === "event" || ValoraContext.mode === "scene" ? 0.82 : 1
            font.pixelSize: ValoraTheme.typeMicro
            elide: Text.ElideRight

            Behavior on color { enabled: root.morphMotionAllowed; ColorAnimation { duration: ValoraMotion.micro } }
        }
    }

    Item {
        id: statusIndicator
        visible: root.showIndicators
        anchors {
            right: parent.right
            rightMargin: 10
            verticalCenter: parent.verticalCenter
        }
        width: root.mediaMode ? 30 : root.indicatorIsIcon ? 18 : 12
        height: root.mediaMode ? 28 : 20

        Rectangle {
            visible: root.mediaMode
            anchors.fill: parent
            radius: ValoraTheme.radiusSmall
            color: ValoraTheme.accentSoft
            border.width: 1
            border.color: ValoraTheme.accentBorder
        }

        Rectangle {
            visible: !root.indicatorIsIcon
            anchors.centerIn: parent
            width: root.priorityMode ? 3 : 6
            height: root.priorityMode ? 15 : 6
            radius: width / 2
            color: root.modeColor
            opacity: ValoraContext.mode === "idle" ? 0.38 : 0.88

            Behavior on width {
                enabled: root.morphMotionAllowed
                NumberAnimation { duration: ValoraMotion.shortDuration; easing.type: ValoraMotion.easeEmphasized }
            }
            Behavior on height {
                enabled: root.morphMotionAllowed
                NumberAnimation { duration: ValoraMotion.shortDuration; easing.type: ValoraMotion.easeEmphasized }
            }
            Behavior on color { enabled: root.morphMotionAllowed; ColorAnimation { duration: ValoraMotion.micro } }
            Behavior on opacity { enabled: root.morphMotionAllowed; NumberAnimation { duration: ValoraMotion.micro } }
        }

        ValoraIcon {
            visible: root.indicatorIsIcon
            anchors.centerIn: parent
            text: root.indicatorIcon
            iconSize: root.gameplayRecording ? 14 : root.mediaMode ? 17 : 12
            fill: 1
            symbolWeight: 600
            color: root.gameplayRecording ? ValoraTheme.critical
                : root.mediaMode ? root.modeColor
                : root.sceneColor
            scale: root.morphMotionAllowed && recorderMouse.containsMouse && root.gameplayRecording ? 1.08 : 1

            Behavior on color { enabled: root.morphMotionAllowed; ColorAnimation { duration: ValoraMotion.micro } }
            Behavior on scale { enabled: root.morphMotionAllowed; NumberAnimation { duration: ValoraMotion.micro } }
        }

        MouseArea {
            id: recorderMouse
            anchors.fill: parent
            enabled: root.gameplayRecording
            hoverEnabled: enabled
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: ValoraRecorder.stop()
        }
    }

    Rectangle {
        id: progressTrack
        visible: root.showProgress
        anchors {
            left: iconPlate.right
            right: statusIndicator.left
            bottom: parent.bottom
            leftMargin: 9
            rightMargin: 8
            bottomMargin: 5
        }
        height: 3
        radius: height / 2
        color: ValoraTheme.surfaceSubtle

        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, root.progressValue))
            height: parent.height
            radius: parent.radius
            color: root.modeColor

            Behavior on width {
                enabled: root.morphMotionAllowed
                NumberAnimation { duration: ValoraMotion.micro; easing.type: ValoraMotion.easeStandard }
            }
            Behavior on color { enabled: root.morphMotionAllowed; ColorAnimation { duration: ValoraMotion.micro } }
        }
    }

    MouseArea {
        id: mediaOpenArea
        anchors.fill: parent
        z: 40
        enabled: root.mediaMode
        hoverEnabled: enabled
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: mouse => {
            // The right-hand media action is the transport button; clicking
            // artwork/title/progress still opens the full music surface.
            if (root.showIndicators && mouse.x >= statusIndicator.x && ValoraMedia.canTogglePlaying) {
                ValoraMedia.togglePlaying()
                return
            }
            ValoraState.mediaOverlayOpen = true
        }
    }

    TextMetrics {
        id: titleMetrics
        font.pixelSize: ValoraTheme.typeLabel
        font.weight: root.priorityMode || ValoraContext.mode === "event" || ValoraContext.mode === "scene" ? Font.DemiBold : Font.Medium
        text: ValoraContext.title
    }
    TextMetrics {
        id: detailMetrics
        font.pixelSize: ValoraTheme.typeMicro
        text: ValoraContext.detail
    }
}
