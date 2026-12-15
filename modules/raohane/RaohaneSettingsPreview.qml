pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.raohane.services
import qs.modules.raohane.config

Item {
    id: root
    required property string sectionKey
    implicitHeight: sectionKey === "notifications" ? sample.implicitHeight
        : sectionKey === "lockscreen" ? 170
        : sectionKey === "weather" ? 58
        : sectionKey === "wellbeing" && RaohaneFocusTime.enabled ? activity.implicitHeight : 0
    visible: implicitHeight > 0

    RaohaneSurface {
        anchors.fill: parent
        visible: root.sectionKey === "weather"
        surfaceRadius: RaohaneTheme.radiusLarge
        Text {
            anchors.centerIn: parent
            width: parent.width - 30
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.pixelSize: 14
            color: RaohaneTheme.text
            text: !parent.visible || !RaohaneConfig.weatherEnabled ? qsTr("Weather is off")
                : !RaohaneWeather.city ? qsTr("Enter a city")
                : RaohaneWeather.available ? RaohaneWeather.result.city + " · " + RaohaneWeather.temperature + " · Open-Meteo"
                : RaohaneWeather.loading ? qsTr("Loading…") : qsTr("Check the city name and connection")
        }
    }
    Column {
        id: activity
        visible: root.sectionKey === "wellbeing" && RaohaneFocusTime.enabled
        width: parent.width
        spacing: 6
        Text {
            visible: RaohaneFocusTime.ranking.length === 0
            text: qsTr("Waiting for a focused application")
            color: RaohaneTheme.textMuted
        }
        Repeater {
            model: activity.visible ? RaohaneFocusTime.ranking : []
            delegate: Rectangle {
                id: usage
                required property string modelData
                readonly property real elapsed: RaohaneFocusTime.totals[modelData] ?? 0
                height: 34
                width: activity.width
                color: RaohaneTheme.surfaceSubtle
                radius: 8
                Rectangle {
                    height: parent.height
                    radius: 8
                    color: RaohaneTheme.accentSoft
                    width: parent.width * usage.elapsed / Math.max(1, RaohaneFocusTime.totals[RaohaneFocusTime.ranking[0]] ?? 0)
                }
                Text {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    verticalAlignment: Text.AlignVCenter
                    text: usage.modelData.slice(4) + "  ·  " + Math.floor(usage.elapsed / 60000) + ":" + String(Math.floor(usage.elapsed / 1000) % 60).padStart(2, "0")
                    textFormat: Text.PlainText
                    color: RaohaneTheme.text
                    elide: Text.ElideMiddle
                }
            }
        }
    }
    RaohaneNotificationCard {
        id: sample
        visible: root.sectionKey === "notifications"
        enabled: false
        width: Math.min(parent.width, 420)
        anchors.horizontalCenter: parent.horizontalCenter
        notification: ({
            appName: "Velora", summary: qsTr("Live preview"),
            body: qsTr("This sample shows how longer messages wrap. Adjust the card size and line limit to see the result before the next notification arrives."),
            actions: [], urgency: "normal"
        })
    }
    Rectangle {
        anchors.fill: parent
        visible: root.sectionKey === "lockscreen"
        color: RaohaneTheme.surfaceDeep
        clip: true
        Image {
            anchors.fill: parent
            asynchronous: true
            sourceSize.width: 960
            fillMode: Image.PreserveAspectCrop
            source: parent.visible ? RaohaneConfig.lockWallpaperPath || RaohaneConfig.wallpaperPath || RaohanePaths.defaultWallpaperUrl : ""
        }
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0.03, 0.04, 0.08, RaohaneConfig.lockWallpaperDim)
        }
        Column {
            anchors.centerIn: parent
            spacing: 6
            RaohaneIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "lock"
                iconSize: 20
                color: "white"
            }
            Text {
                text: Qt.formatTime(new Date(), RaohaneConfig.barClock24Hour ? "HH:mm" : "h:mm AP")
                font.pixelSize: 40
                font.weight: Font.DemiBold
                color: "white"
                style: Text.Raised
                styleColor: "#78000000"
            }
        }
    }
}
