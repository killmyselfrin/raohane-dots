pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

Row {
    id: root
    required property bool active
    required property color color
    property var bins: []
    spacing: 3
    visible: active && bins.length === 24

    Process {
        running: root.active
        command: ["sh", "-c", 'command -v cava >/dev/null || exit 0; exec cava -p "$1"', "valora", Quickshell.shellPath("scripts/spectrum.conf")]
        stdout: SplitParser {
            onRead: data => {
                const samples = data.trim().split(";").slice(0, 24).map(Number)
                if (samples.length === 24 && samples.every(Number.isFinite))
                    root.bins = samples
            }
        }
        onExited: root.bins = []
    }

    Repeater {
        model: root.visible ? 24 : 0
        Rectangle {
            required property int index
            anchors.bottom: parent.bottom
            width: (root.width - 23 * root.spacing) / 24
            height: Math.max(2, root.height * Math.min(1, root.bins[index] / 100))
            radius: width / 2
            color: root.color
            opacity: 0.8
        }
    }
}
