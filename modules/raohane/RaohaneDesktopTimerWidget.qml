pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts

RaohaneSurface {
    id: root
    property bool compact: false
    property double now: Date.now()
    readonly property bool counting: RaohaneState.focusDeadline > now
    readonly property int seconds: RaohaneState.focusDeadline > 0
        ? Math.max(0, Math.ceil((RaohaneState.focusDeadline - now) / 1000)) : RaohaneState.focusRemaining
    implicitHeight: 86
    idleColor: RaohaneTheme.surfaceRaised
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
            Text { font.family: RaohaneTheme.interfaceFont; text: qsTr("Focus timer"); color: RaohaneTheme.textMuted; font.pixelSize: 11 }
            Text {
                font.family: RaohaneTheme.interfaceFont
                text: String(Math.floor(root.seconds / 60)).padStart(2, "0") + ":" + String(root.seconds % 60).padStart(2, "0")
                color: RaohaneTheme.text
                font.pixelSize: 24
                font.weight: Font.DemiBold
            }
        }
        RaohaneIconButton {
            icon: root.counting ? "pause" : "play_arrow"
            emphasized: true
            Accessible.name: root.counting ? qsTr("Pause") : qsTr("Start")
            onClicked: {
                root.now = Date.now()
                if (root.counting) {
                    RaohaneState.focusRemaining = root.seconds
                    RaohaneState.focusDeadline = 0
                } else {
                    RaohaneState.focusDeadline = root.now + (root.seconds || 1500) * 1000
                }
            }
        }
        RaohaneIconButton {
            icon: "restart_alt"
            Accessible.name: qsTr("Reset")
            onClicked: {
                RaohaneState.focusRemaining = 1500
                RaohaneState.focusDeadline = 0
            }
        }
    }
}
