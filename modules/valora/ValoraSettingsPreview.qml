pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.valora.services
import qs.modules.valora.config

Item {
    id: root
    required property string sectionKey
    implicitHeight: sectionKey === "notifications" ? sample.implicitHeight
        : sectionKey === "lockscreen" ? 170
        : sectionKey === "weather" ? 58
        : sectionKey === "wellbeing" && ValoraFocusTime.enabled ? activity.implicitHeight : 0
    visible: implicitHeight > 0

    ValoraSurface {
        anchors.fill: parent
        visible: root.sectionKey === "weather"
        surfaceRadius: ValoraTheme.radiusLarge
        Text {
            anchors.centerIn: parent
            width: parent.width - 30
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.pixelSize: 14
            color: ValoraTheme.text
            text: !parent.visible || !ValoraConfig.weatherEnabled ? qsTr("Weather is off")
                : !ValoraWeather.city ? qsTr("Enter a city")
                : ValoraWeather.available ? ValoraWeather.result.city + " · " + ValoraWeather.temperature + " · Open-Meteo"
                : ValoraWeather.loading ? qsTr("Loading…") : qsTr("Check the city name and connection")
        }
    }
    Column {
        id: activity
        visible: root.sectionKey === "wellbeing" && ValoraFocusTime.enabled
        width: parent.width
        spacing: 6
        Text {
            visible: ValoraFocusTime.ranking.length === 0
            text: qsTr("Waiting for a focused application")
            color: ValoraTheme.textMuted
        }
        Repeater {
            model: activity.visible ? ValoraFocusTime.ranking : []
            delegate: Rectangle {
                id: usage
                required property string modelData
                readonly property real elapsed: ValoraFocusTime.totals[modelData] ?? 0
                height: 34
                width: activity.width
                color: ValoraTheme.surfaceSubtle
                radius: 8
                Rectangle {
                    height: parent.height
                    radius: 8
                    color: ValoraTheme.accentSoft
                    width: parent.width * usage.elapsed / Math.max(1, ValoraFocusTime.totals[ValoraFocusTime.ranking[0]] ?? 0)
                }
                Text {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    verticalAlignment: Text.AlignVCenter
                    text: usage.modelData.slice(4) + "  ·  " + Math.floor(usage.elapsed / 60000) + ":" + String(Math.floor(usage.elapsed / 1000) % 60).padStart(2, "0")
                    textFormat: Text.PlainText
                    color: ValoraTheme.text
                    elide: Text.ElideMiddle
                }
            }
        }
    }
    ValoraNotificationCard {
        id: sample
        visible: root.sectionKey === "notifications"
        enabled: false
        width: Math.min(parent.width, 420)
        anchors.horizontalCenter: parent.horizontalCenter
        notification: ({
            appName: "Valora", summary: qsTr("Live preview"),
            body: qsTr("This sample shows how longer messages wrap. Adjust the card size and line limit to see the result before the next notification arrives."),
            actions: [], urgency: "normal"
        })
    }
    Rectangle {
        anchors.fill: parent
        visible: root.sectionKey === "lockscreen"
        color: ValoraTheme.surfaceDeep
        clip: true
        Image {
            anchors.fill: parent
            asynchronous: true
            sourceSize.width: 960
            fillMode: Image.PreserveAspectCrop
            source: parent.visible ? ValoraConfig.wallpaperPath || ValoraPaths.defaultWallpaperUrl : ""
        }
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0.03, 0.04, 0.08, ValoraConfig.lockWallpaperDim)
        }
        Column {
            anchors.centerIn: parent
            spacing: 6
            ValoraIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                text: ValoraConfig.lockPrivate || ValoraConfig.lockStyle === "minimal" ? "shield" : "lock"
                iconSize: 20
                color: "white"
            }
            Text {
                text: Qt.formatTime(new Date(), ValoraConfig.barClock24Hour ? "HH:mm" : "h:mm AP")
                font.pixelSize: ValoraConfig.lockStyle === "cinematic" ? 56 : 40
                font.weight: Font.DemiBold
                color: "white"
                style: Text.Raised
                styleColor: "#78000000"
            }
        }
    }
}
