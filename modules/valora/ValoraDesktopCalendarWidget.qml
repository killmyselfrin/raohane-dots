pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.modules.valora.config

ValoraSurface {
    id: root
    property bool compact: false
    property date today: new Date()
    readonly property var locale: Qt.locale(ValoraI18n.language)
    implicitHeight: 140
    idleColor: ValoraTheme.surfaceRaised
    Timer {
        running: root.visible
        interval: 60000
        repeat: true
        triggeredOnStart: true
        onTriggered: root.today = new Date()
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        Text {
            font.family: ValoraTheme.interfaceFont
            text: root.locale.toString(root.today, "dddd, d MMMM")
            color: ValoraTheme.text
            font.pixelSize: 16
            font.weight: Font.DemiBold
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 3
            Repeater {
                model: 7
                delegate: Rectangle {
                    required property int index
                    id: cell
                    readonly property date day: new Date(root.today.getFullYear(), root.today.getMonth(), root.today.getDate() + index)
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: 60
                    radius: 8
                    color: cell.index === 0 ? ValoraTheme.accent : ValoraTheme.surfaceDeep
                    Column {
                        anchors.centerIn: parent
                        spacing: 6
                        Text {
                            font.family: ValoraTheme.interfaceFont
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.locale.toString(cell.day, "ddd")
                            font.pixelSize: 10
                            color: cell.index === 0 ? ValoraTheme.onAccent : ValoraTheme.textMuted
                        }
                        Text {
                            font.family: ValoraTheme.interfaceFont
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: cell.day.getDate()
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                            color: cell.index === 0 ? ValoraTheme.onAccent : ValoraTheme.text
                        }
                    }
                }
            }
        }
    }
}
