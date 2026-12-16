pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts

ValoraSurface {
    id: root
    property bool compact: false
    property double now: Date.now()
    readonly property bool counting: ValoraState.focusDeadline > now
    readonly property int seconds: ValoraState.focusDeadline > 0
        ? Math.max(0, Math.ceil((ValoraState.focusDeadline - now) / 1000)) : ValoraState.focusRemaining
    implicitHeight: 86
    idleColor: ValoraTheme.surfaceRaised
    Timer {
        interval: 500
        running: root.visible && root.counting
        repeat: true
        onTriggered: root.now = Date.now()
    }
    onVisibleChanged: now = Date.now()
    RowLayout {
        anchors.fill: parent
        anchors.margins: 12
        Column {
            Layout.fillWidth: true
            Text { font.family: ValoraTheme.interfaceFont; text: qsTr("Focus timer"); color: ValoraTheme.textMuted; font.pixelSize: 11 }
            Text {
                font.family: ValoraTheme.interfaceFont
                text: String(Math.floor(root.seconds / 60)).padStart(2, "0") + ":" + String(root.seconds % 60).padStart(2, "0")
                color: ValoraTheme.text
                font.pixelSize: 24
                font.weight: Font.DemiBold
            }
        }
        ValoraIconButton {
            icon: root.counting ? "pause" : "play_arrow"
            emphasized: true
            Accessible.name: root.counting ? qsTr("Pause") : qsTr("Start")
            onClicked: {
                root.now = Date.now()
                if (root.counting) {
                    ValoraState.focusRemaining = root.seconds
                    ValoraState.focusDeadline = 0
                } else {
                    ValoraState.focusDeadline = root.now + (root.seconds || 1500) * 1000
                }
            }
        }
        ValoraIconButton {
            icon: "restart_alt"
            Accessible.name: qsTr("Reset")
            onClicked: {
                ValoraState.focusRemaining = 1500
                ValoraState.focusDeadline = 0
            }
        }
    }
}
