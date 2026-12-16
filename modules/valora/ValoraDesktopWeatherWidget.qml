pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.modules.valora.services

ValoraSurface {
    property bool compact: false
    implicitHeight: 88
    idleColor: ValoraTheme.surfaceRaised
    hovered: mouse.containsMouse
    Accessible.name: qsTr("Weather")
    Accessible.role: Accessible.Button
    Accessible.onPressAction: ValoraSettingsRouter.request("weather", "")
    RowLayout {
        anchors.fill: parent
        anchors.margins: 14
        ValoraIcon { text: "thermostat"; color: ValoraTheme.accent; iconSize: 30 }
        Text {
            font.family: ValoraTheme.interfaceFont
            Layout.fillWidth: true
            text: ValoraWeather.city || qsTr("Choose a city")
            color: ValoraTheme.text
            font.pixelSize: 14
            elide: Text.ElideRight
        }
        Text {
            font.family: ValoraTheme.interfaceFont
            text: ValoraWeather.available ? ValoraWeather.temperature : "—"
            color: ValoraTheme.accent
            font.pixelSize: 21
            font.weight: Font.DemiBold
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        onClicked: ValoraSettingsRouter.request("weather", "")
    }
}
