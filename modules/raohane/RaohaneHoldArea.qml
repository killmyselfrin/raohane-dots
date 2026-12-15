import QtQuick

// A release never commits. Only uninterrupted input can finish the timer.
// Motion preferences affect the feedback, never the safety interval.
MouseArea {
    id: area
    required property int holdMs
    required property color ink
    required property bool animateFill
    property real corner: 12
    property int heldKey: 0
    property real progress: 0
    readonly property bool charging: deadline.running
    signal committed()
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton

    function startHold(key: int): void {
        if (charging || heldKey || !enabled || !visible)
            return
        forceActiveFocus()
        heldKey = key
        drain.stop()
        progress = 0
        deadline.restart()
        if (animateFill)
            fill.restart()
    }

    function abort(): void {
        deadline.stop()
        fill.stop()
        heldKey = 0
        if (animateFill && progress > 0)
            drain.restart()
        else
            progress = 0
    }

    function activationKey(key: int): bool {
        return key === Qt.Key_Return || key === Qt.Key_Enter || key === Qt.Key_Space
    }

    onPressed: if (holdMs > 0) startHold(0)
    onClicked: if (holdMs === 0) committed()
    onReleased: if (!heldKey) abort()
    onCanceled: abort()
    onExited: if (!heldKey && charging) abort()
    onVisibleChanged: if (!visible) abort()
    onEnabledChanged: if (!enabled) abort()
    onActiveFocusChanged: if (!activeFocus) abort()
    onHoldMsChanged: if (charging) abort()

    Keys.onPressed: event => {
        if (activationKey(event.key)) {
            event.accepted = true
            if (!event.isAutoRepeat && !pressed) {
                if (holdMs > 0)
                    startHold(event.key)
                else
                    committed()
            }
        } else if (charging) {
            abort()
        }
    }
    Keys.onReleased: event => {
        if (event.key === heldKey && !event.isAutoRepeat) {
            event.accepted = true
            abort()
        }
    }

    Timer {
        id: deadline
        interval: Math.max(1, area.holdMs)
        onTriggered: {
            const valid = area.enabled && area.visible && area.activeFocus
                && (area.heldKey !== 0 || (area.pressed && area.containsMouse))
            area.abort()
            if (valid)
                area.committed()
        }
    }
    NumberAnimation {
        id: fill
        target: area
        property: "progress"
        to: 1
        duration: Math.max(1, area.holdMs)
        easing.type: Easing.InSine
    }
    NumberAnimation {
        id: drain
        target: area
        property: "progress"
        to: 0
        duration: 230
        easing.type: Easing.OutQuad
    }
    Rectangle {
        anchors.fill: parent
        radius: area.corner
        color: "transparent"
        border.width: 2
        border.color: area.ink
        visible: area.charging
    }
    Canvas {
        id: wave
        anchors.fill: parent
        visible: area.progress > 0 && area.animateFill
        property real level: area.progress
        onLevelChanged: if (visible) requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            ctx.save()
            ctx.beginPath()
            ctx.roundedRect(0, 0, width, height, area.corner, area.corner)
            ctx.clip()
            const y = height * (1 - level)
            const amplitude = Math.min(7, height / 9) * Math.sin(Math.PI * level)
            ctx.beginPath()
            ctx.moveTo(0, height)
            for (let x = 0; x <= width + 3; x += 3)
                ctx.lineTo(x, y + amplitude * Math.sin(2 * Math.PI * (x / width - level)))
            ctx.lineTo(width, height)
            ctx.closePath()
            ctx.fillStyle = area.ink
            ctx.globalAlpha = 0.32
            ctx.fill()
            ctx.restore()
        }
    }
}
