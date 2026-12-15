pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: root
    property bool compact: false
    property bool flutter: false
    property bool airborne: false
    property bool resting: false
    property bool gliding: false
    property real effort: 0
    property real tilt: 0
    property real beat: 0
    property real fold: 0
    FrameAnimation {
        running: root.moving && (root.flutter || pointer.hovered)
        onTriggered: {
            const dt = Math.min(frameTime, 0.05)
            const hz = !root.airborne ? 1.6 : root.resting ? 0.52 : 4.4 + 2.8 * root.effort
            root.beat = (root.beat + dt * hz * 2 * Math.PI) % (2 * Math.PI)
            const stroke = (1 - Math.cos(root.beat)) / 2
            const target = !root.airborne ? 58 * stroke : root.resting ? 48 + stroke * 22
                : root.gliding ? 12 : 4 + 78 * stroke
            root.fold += (target - root.fold) * (1 - Math.exp(-dt * 48))
        }
        onRunningChanged: if (!running) root.fold = 0
    }
    implicitHeight: 138
    readonly property bool moving: visible && RaohaneMotion.transformMotionEnabled
    readonly property color tip: RaohaneTheme.accent
    readonly property color base: RaohaneTheme.accentBlue
    Accessible.name: qsTr("Vela")
    HoverHandler { id: pointer }

    Item {
        id: butterfly
        width: 154
        height: 110
        x: (parent.width - width) / 2 + (pointer.hovered && root.moving ? (pointer.point.position.x - parent.width / 2) * 0.32 : 0)
        y: 14 + (pointer.hovered && root.moving ? (pointer.point.position.y - 69) * 0.22 : 0)
        rotation: pointer.hovered && root.moving ? 12 * (pointer.point.position.x / Math.max(1, root.width) - 0.5) : 0
        Behavior on x { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
        Behavior on rotation { NumberAnimation { duration: 260 } }
        Repeater {
            model: 2
            delegate: Canvas {
                id: wing
                required property int index
                width: 77
                height: 110
                x: 77
                transform: [
                    Scale { xScale: wing.index ? 1 : -1 },
                    Rotation {
                        axis { x: 0; y: 1; z: 0 }
                        angle: (wing.index ? 1 : -1) * Math.min(83 - Math.abs(root.tilt), root.fold) + root.tilt
                    }
                ]
                Connections {
                    target: root
                    function onTipChanged(): void { wing.requestPaint() }
                    function onBaseChanged(): void { wing.requestPaint() }
                }
                onPaint: {
                    const c = getContext("2d")
                    c.reset()
                    c.scale(width / 77, height / 110)
                    const g = c.createLinearGradient(0, 94, 60, 6)
                    g.addColorStop(0, root.base)
                    g.addColorStop(0.7, root.tip)
                    g.addColorStop(1, "#fff5ff")
                    c.fillStyle = g
                    c.beginPath()
                    c.moveTo(1, 84)
                    c.bezierCurveTo(9, 47, 29, 6, 73, 4)
                    c.bezierCurveTo(62, 45, 54, 57, 27, 62)
                    c.quadraticCurveTo(65, 60, 38, 101)
                    c.quadraticCurveTo(20, 99, 1, 84)
                    c.fill()
                    c.fillStyle = "#493563"
                    c.globalAlpha = 0.6
                    c.beginPath()
                    c.moveTo(9, 74)
                    c.quadraticCurveTo(29, 24, 62, 14)
                    c.quadraticCurveTo(48, 47, 9, 74)
                    c.fill()
                    c.globalAlpha = 0.85
                    c.fillStyle = "white"
                    for (const point of [[44,43,3],[52,35,2],[36,82,4],[28,77,2]]) {
                        c.beginPath()
                        c.arc(point[0], point[1], point[2], 0, Math.PI * 2)
                        c.fill()
                    }
                }
            }
        }
        Canvas {
            width: 154
            height: 110
            onPaint: {
                const c = getContext("2d")
                c.strokeStyle = "#f3ddff"
                c.lineWidth = 1.5
                for (const sign of [-1, 1]) {
                    c.beginPath()
                    c.moveTo(77, 59)
                    c.quadraticCurveTo(77 + sign * 2, 41, 77 + sign * 13, 36)
                    c.stroke()
                }
            }
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 55
            width: 5
            height: 33
            radius: 3
            color: "#f7eaff"
        }
    }
}
