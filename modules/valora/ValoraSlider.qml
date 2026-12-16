import QtQuick

FocusScope {
    id: root

    property real from: 0
    property real to: 1
    property real value: 0
    property real stepSize: 0.01
    property bool wheelEnabled: true
    property bool showHandle: true
    property int trackHeight: 8
    property color fillColor: ValoraTheme.accent
    property int handleSize: 14
    property int handleWidth: handleSize
    property int handleHeight: handleSize
    signal moved(real value)

    readonly property real span: Math.max(0.000001, to - from)
    readonly property real normalizedValue: Math.max(0, Math.min(1, (value - from) / span))
    readonly property real shownRatio: pointer.pressed ? dragRatio : normalizedValue
    readonly property bool hovered: pointer.containsMouse
    property real dragRatio: normalizedValue

    implicitWidth: 148
    implicitHeight: Math.max(24, handleHeight + 4)
    activeFocusOnTab: enabled
    opacity: enabled ? 1 : ValoraMotion.disabledOpacity

    function clamp(valueToClamp: real): real {
        return Math.max(from, Math.min(to, valueToClamp))
    }

    function snapped(valueToSnap: real): real {
        const safe = clamp(valueToSnap)
        if (stepSize <= 0)
            return safe
        const steps = Math.round((safe - from) / stepSize)
        return clamp(from + steps * stepSize)
    }

    function valueForX(mouseX: real): real {
        if (width <= 0)
            return root.value
        const inset = showHandle && width > handle.width ? handle.width / 2 : 0
        return root.snapped(root.from + Math.max(0, Math.min(1, (mouseX - inset) / (width - 2 * inset))) * root.span)
    }

    function applyX(mouseX: real): void {
        const next = root.valueForX(mouseX)
        root.dragRatio = Math.max(0, Math.min(1, (next - root.from) / root.span))
        root.moved(next)
    }

    function nudge(direction: int): void {
        const increment = stepSize > 0 ? stepSize : span / 100
        root.moved(root.snapped(root.value + increment * direction))
    }

    Behavior on opacity {
        NumberAnimation { duration: ValoraMotion.micro; easing.type: ValoraMotion.easeStandard }
    }

    property real displayRatio: shownRatio
    Behavior on displayRatio {
        enabled: !pointer.pressed && ValoraMotion.transformMotionEnabled
        NumberAnimation { duration: ValoraMotion.micro; easing.type: ValoraMotion.easeStandard }
    }
    readonly property real knobX: root.showHandle
        ? handle.width / 2 + root.displayRatio * Math.max(0, width - handle.width)
        : width * root.displayRatio

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: Math.min(root.trackHeight, root.hovered || pointer.pressed ? 8 : 6)
        radius: height / 2
        color: ValoraTheme.borderStrong
        Behavior on height {
            enabled: ValoraMotion.transformMotionEnabled
            NumberAnimation { duration: ValoraMotion.micro }
        }
        Rectangle {
            width: Math.min(parent.width, root.knobX)
            height: parent.height
            radius: parent.radius
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.darker(root.fillColor, 1.16) }
                GradientStop { position: 1; color: root.fillColor }
            }
        }
    }

    Rectangle {
        anchors.centerIn: handle
        width: handle.width + 9
        height: width
        radius: width / 2
        color: root.fillColor
        visible: root.showHandle
        opacity: pointer.pressed ? 0.28 : root.hovered || root.activeFocus ? 0.16 : 0
        Behavior on opacity { NumberAnimation { duration: ValoraMotion.micro } }
    }

    Rectangle {
        id: handle
        visible: root.showHandle
        width: Math.min(root.width, Math.max(root.handleSize, root.handleWidth, root.handleHeight))
        height: width
        radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        x: root.knobX - width / 2
        color: root.fillColor
        border.width: 2
        border.color: ValoraTheme.surfaceDeep
        scale: pointer.pressed ? 0.9 : root.hovered || root.activeFocus ? 1.1 : 1
        Behavior on scale {
            enabled: ValoraMotion.transformMotionEnabled
            NumberAnimation { duration: ValoraMotion.micro; easing.type: ValoraMotion.easeStandard }
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        preventStealing: true
        acceptedButtons: Qt.LeftButton
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor

        onPressed: mouse => {
            root.forceActiveFocus()
            root.dragRatio = root.normalizedValue
            root.applyX(mouse.x)
        }
        onPositionChanged: mouse => {
            if (pressed)
                root.applyX(mouse.x)
        }
        onReleased: mouse => root.applyX(mouse.x)
        onWheel: wheel => {
            if (!root.wheelEnabled)
                return
            const direction = wheel.angleDelta.y >= 0 ? 1 : -1
            root.nudge(direction)
            wheel.accepted = true
        }
    }

    Keys.onPressed: event => {
        if (!root.enabled)
            return
        if (event.key === Qt.Key_Left || event.key === Qt.Key_Down) {
            root.nudge(-1)
            event.accepted = true
        } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Up) {
            root.nudge(1)
            event.accepted = true
        } else if (event.key === Qt.Key_Home) {
            root.moved(root.from)
            event.accepted = true
        } else if (event.key === Qt.Key_End) {
            root.moved(root.to)
            event.accepted = true
        }
    }
}
