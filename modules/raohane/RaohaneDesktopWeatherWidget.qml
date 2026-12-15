pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.modules.raohane.services

RaohaneSurface {
    property bool compact: false
    implicitHeight: 88
    idleColor: RaohaneTheme.surfaceRaised
    hovered: mouse.containsMouse
    Accessible.name: qsTr("Weather")
    Accessible.role: Accessible.Button
    Accessible.onPressAction: RaohaneSettingsRouter.request("weather", "")
    RowLayout {
        anchors.fill: parent
        anchors.margins: 14
        RaohaneIcon { text: "thermostat"; color: RaohaneTheme.accent; iconSize: 30 }
        Text {
            font.family: RaohaneTheme.interfaceFont
            Layout.fillWidth: true
            text: RaohaneWeather.city || qsTr("Choose a city")
            color: RaohaneTheme.text
            font.pixelSize: 14
            elide: Text.ElideRight
        }
        Text {
            font.family: RaohaneTheme.interfaceFont
            text: RaohaneWeather.available ? RaohaneWeather.temperature : "—"
            color: RaohaneTheme.accent
            font.pixelSize: 21
            font.weight: Font.DemiBold
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        onClicked: RaohaneSettingsRouter.request("weather", "")
    }
}
