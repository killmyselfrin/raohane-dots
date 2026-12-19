pragma ComponentBehavior: Bound

import QtQuick

ListView {
    id: root

    property var lines: []
    property real playbackPosition: 0
    property bool focusMode: false
    property int lineSize: 10
    property bool softenEdges: false
    property bool syncedAvailable: false
    property int syncedIndex: -1
    property bool canSeek: false
    property bool lyricEffectActive: false
    property string lyricEffectMode: "off"
    property color accent: ValoraTheme.accent
    property color focusActive: ValoraTheme.text
    property color focusSecondary: ValoraTheme.textMuted
    property color focusHalo: "transparent"

    signal seekRequested(real time)

    model: root.lines
    currentIndex: root.syncedAvailable ? root.syncedIndex : -1
    clip: true
    spacing: root.focusMode ? 9 : 4
    topMargin: root.focusMode && root.syncedAvailable ? height / 2 : 0
    bottomMargin: topMargin
    Timer { id: recenter; interval: 0; onTriggered: root.centerCurrentLine(false) }
    onHeightChanged: recenter.restart()
    onFocusModeChanged: recenter.restart()
    boundsBehavior: Flickable.StopAtBounds
    flickDeceleration: 2200
    cacheBuffer: root.focusMode ? height * 1.5 : 0

    function centerCurrentLine(animated: bool): void {
        scrollAnimation.stop()
        if (!root.syncedAvailable || root.syncedIndex < 0 || root.count <= 0)
            return

        const item = root.itemAtIndex(root.syncedIndex)
        if (!item) {
            root.positionViewAtIndex(root.syncedIndex, ListView.Center)
            return
        }

        const maxContentY = root.originY + Math.max(0, root.contentHeight - root.height + root.bottomMargin)
        const targetContentY = Math.max(root.originY - root.topMargin, Math.min(maxContentY,
            item.y + item.height / 2 - root.height / 2))

        if (animated && ValoraMotion.enabled) {
            scrollAnimation.from = root.contentY
            scrollAnimation.to = targetContentY
            scrollAnimation.start()
        } else {
            root.contentY = targetContentY
        }
    }

    onMovementStarted: scrollAnimation.stop()

    NumberAnimation {
        id: scrollAnimation
        target: root
        property: "contentY"
        duration: ValoraMotion.standard
        easing.type: ValoraMotion.easeStandard
    }

    delegate: ValoraMediaLyricLine {
        required property var modelData
        required property int index

        width: ListView.view.width
        opacity: {
            if (!root.softenEdges || !root.syncedAvailable || root.height < 95 || current) return 1
            const top = y - root.contentY
            const distance = Math.min(top + height / 2, root.height - top - height / 2)
            return Math.max(0, Math.min(1, (distance - 3) / 18))
        }
        lineSize: root.lineSize
        lineData: modelData
        current: root.syncedAvailable && index === root.syncedIndex
        playbackPosition: current ? root.playbackPosition : 0
        focusMode: root.focusMode
        seekEnabled: root.syncedAvailable
            && Number(modelData.time) >= 0
            && root.canSeek
        accent: root.accent
        focusActive: root.focusActive
        focusSecondary: root.focusSecondary
        focusHalo: root.focusHalo
        lyricEffectActive: root.lyricEffectActive
        lyricEffectMode: root.lyricEffectMode
        onSeekRequested: time => root.seekRequested(time)
    }
}
