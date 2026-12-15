pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Io
import qs.modules.raohane.config
import qs.modules.raohane.services

Scope {
    id: root

    function toggle(): void {
        if (!RaohaneState.screenLocked) RaohaneState.togglePrimary("calendar")
    }
    function dismiss(): void {
        RaohaneState.setPrimaryOpen("calendar", false)
    }

    CompositorGlobalShortcut {
        name: "calendarToggle"
        description: "Toggle Velora calendar"
        onPressed: root.toggle()
    }
    IpcHandler {
        target: "calendar"
        function toggle(): void { root.toggle() }
        function close(): void { root.dismiss() }
    }

    LazyLoader {
        active: RaohaneState.calendarOpen && !RaohaneState.screenLocked
        PanelWindow {
            id: panel
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.namespace: "quickshell:velora-calendar"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            MouseArea {
                anchors.fill: parent
                focus: true
                acceptedButtons: Qt.AllButtons
                onClicked: root.dismiss()
                Keys.onEscapePressed: root.dismiss()
                Keys.onLeftPressed: board.shift(-1)
                Keys.onRightPressed: board.shift(1)
                Keys.onPressed: event => { if (event.key === Qt.Key_Home) board.resetDate() }
            }
            Item {
                id: board
                width: 1060
                height: 338
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.min(72, panel.height * 0.13)
                transformOrigin: Item.Top
                scale: Math.min(1, (panel.width - 32) / width, (panel.height - y - 10) / height)
                property date now: new Date()
                property date month: now
                readonly property var locale: Qt.locale(RaohaneI18n.language)
                readonly property var dataSet: RaohaneWeather.result
                readonly property var daily: dataSet.daily
                readonly property var hours: dataSet.hourly
                readonly property date cityTime: new Date(now.getTime() + (dataSet.offset ?? 0) * 1000)
                readonly property string cityDate: cityTime.toISOString().slice(0, 10)
                readonly property int first: daily?.time.indexOf(cityDate) ?? -1
                property int selected: 0
                readonly property int day: first + selected
                readonly property bool ready: !!hours?.time?.length && first >= 0 && !!daily?.time[day]
                readonly property int hour: ready ? day * 24 + cityTime.getUTCHours() : 0
                readonly property string dawn: daily?.sunrise[first]?.slice(-5) ?? ""
                readonly property string dusk: daily?.sunset[first]?.slice(-5) ?? ""
                readonly property bool solar: !!dawn && !!dusk && minutes(dusk) > minutes(dawn)
                readonly property real progress: solar
                    ? Math.max(0, Math.min(1, (cityTime.getUTCHours() * 60 + cityTime.getUTCMinutes() - minutes(dawn)) / (minutes(dusk) - minutes(dawn))))
                    : (now.getHours() * 60 + now.getMinutes()) / 1440
                onFirstChanged: selected = 0

                function minutes(s) { return Number(s.slice(0, 2)) * 60 + Number(s.slice(-2)) }
                function shift(n) { month = new Date(month.getFullYear(), month.getMonth() + n, 1) }
                function resetDate() { month = Qt.binding(() => board.now); selected = 0 }
                function symbol(code) {
                    if (code == null) return "cloud_off"
                    if (code === 0) return "sunny"
                    if (code <= 3) return "cloud"
                    if (code <= 48) return "foggy"
                    if ((code >= 71 && code <= 77) || code === 85 || code === 86) return "ac_unit"
                    return code >= 95 ? "thunderstorm" : "rainy"
                }
                function metric(value, suffix) { return Number.isFinite(value) ? Math.round(value) + suffix : "—" }
                function settings() { root.dismiss(); RaohaneSettingsRouter.request("weather", "") }

                Timer { interval: 1000; repeat: true; running: true; onTriggered: board.now = new Date() }

                component Label: Text {
                    font.family: RaohaneTheme.interfaceFont
                    color: RaohaneTheme.text
                    font.pixelSize: 14
                    font.weight: Font.Medium
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }
                component Card: Rectangle {
                    height: 338
                    radius: 26
                    color: RaohaneTheme.background
                    border.color: RaohaneTheme.borderFaint
                    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
                    opacity: 0
                    Component.onCompleted: intro.start()
                    ParallelAnimation {
                        id: intro
                        NumberAnimation { target: cardRoot; property: "opacity"; to: 1; duration: RaohaneMotion.transformMotionEnabled ? 260 : 0 }
                        NumberAnimation { target: cardRoot; property: "y"; from: -16; to: 0; duration: RaohaneMotion.transformMotionEnabled ? 380 : 0; easing.type: Easing.OutCubic }
                    }
                    id: cardRoot
                }
                component Action: Rectangle {
                    id: action
                    required property string title
                    signal triggered()
                    height: 34
                    radius: 12
                    color: hit.containsMouse ? RaohaneTheme.borderStrong : RaohaneTheme.surfaceRaised
                    Accessible.role: Accessible.Button
                    Accessible.name: title
                    Accessible.onPressAction: triggered()
                    MouseArea {
                        id: hit
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: action.triggered()
                    }
                }

                Card {
                    width: 300
                    Action {
                        x: 16; y: 16; width: 34
                        title: qsTr("Previous month")
                        onTriggered: board.shift(-1)
                        RaohaneIcon { anchors.centerIn: parent; text: "chevron_left"; color: RaohaneTheme.text }
                    }
                    Label {
                        x: 52; y: 16; width: 196; height: 34
                        text: board.locale.standaloneMonthName(board.month.getMonth(), Locale.LongFormat).toUpperCase() + " " + board.month.getFullYear()
                        font.weight: Font.Bold
                    }
                    Action {
                        x: 250; y: 16; width: 34
                        title: qsTr("Next month")
                        onTriggered: board.shift(1)
                        RaohaneIcon { anchors.centerIn: parent; text: "chevron_right"; color: RaohaneTheme.text }
                    }
                    Grid {
                        x: 17; y: 58; columns: 7
                        Repeater {
                            model: 7
                            Label {
                                required property int index
                                width: 38; height: 25
                                text: board.locale.dayName((index + 1) % 7, Locale.ShortFormat)
                                color: RaohaneTheme.textMuted
                            }
                        }
                        Repeater {
                            model: 42
                            Item {
                                id: cell
                                required property int index
                                width: 38; height: 34
                                readonly property date start: new Date(board.month.getFullYear(), board.month.getMonth(), 1)
                                readonly property date dateValue: new Date(start.getFullYear(), start.getMonth(), index + 1 - (start.getDay() + 6) % 7)
                                readonly property bool current: dateValue.toDateString() === board.now.toDateString()
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 32; height: 32; radius: 11
                                    color: cell.current ? RaohaneTheme.accent : "transparent"
                                    Label {
                                        anchors.fill: parent
                                        text: cell.dateValue.getDate()
                                        color: cell.current ? RaohaneTheme.background : RaohaneTheme.text
                                        opacity: cell.dateValue.getMonth() === board.month.getMonth() ? 1 : 0.28
                                    }
                                }
                            }
                        }
                    }
                    Action {
                        x: 96; y: 294; width: 108
                        title: qsTr("Today")
                        onTriggered: board.resetDate()
                        Label { anchors.fill: parent; text: parent.title; color: RaohaneTheme.accent }
                    }
                }

                Card {
                    x: 314; width: 432
                    Canvas {
                        id: arc
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 20; width: 382; height: 198
                        property real fraction: board.progress
                        property color tint: RaohaneTheme.accent
                        property color track: RaohaneTheme.borderStrong
                        onFractionChanged: requestPaint()
                        onTintChanged: requestPaint()
                        onTrackChanged: requestPaint()
                        onPaint: {
                            const c = getContext("2d")
                            c.clearRect(0, 0, width, height)
                            const angle = Math.PI * (1 + fraction)
                            c.lineCap = "round"
                            c.lineWidth = 5
                            for (const end of [2 * Math.PI, angle]) {
                                c.beginPath()
                                c.strokeStyle = end === angle ? tint : track
                                c.arc(191, 188, 174, Math.PI, end)
                                c.stroke()
                            }
                            const x = 191 + Math.cos(angle) * 174
                            const y = 188 + Math.sin(angle) * 174
                            c.fillStyle = tint
                            for (const r of [14, 7]) {
                                c.globalAlpha = r === 14 ? 0.22 : 1
                                c.beginPath()
                                c.arc(x, y, r, 0, 2 * Math.PI)
                                c.fill()
                            }
                        }
                    }
                    Label {
                        y: 102; width: parent.width
                        font.pixelSize: RaohaneConfig.barClock24Hour ? 52 : 40
                        font.weight: Font.Bold
                        text: Qt.formatTime(board.now, RaohaneConfig.barClock24Hour ? "HH:mm:ss" : "h:mm:ss AP")
                    }
                    Label { y: 170; width: parent.width; text: board.locale.toString(board.now, "dddd, d MMMM"); color: RaohaneTheme.accent }
                    Label { x: 13; y: 216; width: 58; text: board.solar ? board.dawn : "00:00"; color: RaohaneTheme.textMuted }
                    Label { x: 361; y: 216; width: 58; text: board.solar ? board.dusk : "24:00"; color: RaohaneTheme.textMuted }
                    Row {
                        visible: board.ready
                        x: 16; y: 246; spacing: 5
                        Repeater {
                            model: board.ready ? 7 : 0
                            Rectangle {
                                id: slot
                                required property int index
                                readonly property int at: Math.max(0, Math.min(board.hour - 3, (board.hours?.time?.length ?? 0) - 19)) + index * 3
                                width: 53; height: 76; radius: 15
                                color: at === board.hour ? RaohaneTheme.accent : RaohaneTheme.surfaceRaised
                                readonly property color ink: at === board.hour ? RaohaneTheme.background : RaohaneTheme.text
                                Label { y: 7; width: parent.width; text: board.hours?.time?.[slot.at]?.slice(-5) ?? ""; font.pixelSize: 11; color: slot.ink }
                                RaohaneIcon { anchors.centerIn: parent; text: board.symbol(board.hours?.weather_code?.[slot.at]); color: slot.ink; iconSize: 20 }
                                Label { y: 53; width: parent.width; text: RaohaneWeather.formatTemperature(board.hours?.temperature_2m?.[slot.at]); font.pixelSize: 11; color: slot.ink }
                            }
                        }
                    }
                    Action {
                        visible: !board.ready
                        x: 66; y: 265; width: 300; height: 44
                        title: RaohaneWeather.city || qsTr("Choose a city")
                        onTriggered: board.settings()
                        Label { anchors.centerIn: parent; width: parent.width - 24; text: parent.title; color: RaohaneTheme.accent }
                    }
                }
                Card {
                    x: 760; width: 300
                    Action {
                        x: 22; y: 16; width: 256
                        title: RaohaneWeather.city || qsTr("Weather")
                        onTriggered: board.settings()
                        Label { anchors.centerIn: parent; width: 220; text: parent.title; color: RaohaneTheme.accent }
                    }
                    Column {
                        visible: !board.ready
                        y: 92; width: parent.width; spacing: 16
                        RaohaneIcon { anchors.horizontalCenter: parent.horizontalCenter; iconSize: 74; text: "partly_cloudy_day"; color: RaohaneTheme.accent }
                        Label {
                            width: parent.width
                            text: RaohaneWeather.loading ? "…" : RaohaneWeather.city ? qsTr("Check the city name and connection") : qsTr("Choose a city")
                        }
                    }
                    Item {
                        anchors.fill: parent
                        visible: board.ready
                        Label {
                            y: 62; width: parent.width; font.pixelSize: 46; font.weight: Font.Bold
                            text: !board.ready ? "" : board.selected ? RaohaneWeather.formatTemperature(board.daily.temperature_2m_max[board.day]) : RaohaneWeather.temperature
                        }
                        Row {
                            x: 18; y: 132; spacing: 6
                            Repeater {
                                model: board.ready ? board.daily.time.length - board.first : 0
                                Action {
                                    id: dayButton
                                    required property int index
                                    width: 48; height: 78
                                    readonly property int at: board.first + index
                                    title: board.daily.time[at]
                                    border.width: board.selected === index ? 1 : 0
                                    border.color: RaohaneTheme.accent
                                    onTriggered: board.selected = index
                                    Label { width: parent.width; y: 7; text: board.locale.toString(new Date(dayButton.title + "T12:00:00"), "ddd") }
                                    RaohaneIcon { anchors.centerIn: parent; text: board.symbol(board.daily.weather_code[dayButton.at]); color: RaohaneTheme.accent; iconSize: 20 }
                                    Label { width: parent.width; y: 54; font.pixelSize: 11; text: RaohaneWeather.formatTemperature(board.daily.temperature_2m_max[dayButton.at]) }
                                }
                            }
                        }
                        Grid {
                            x: 18; y: 222; columns: 2; spacing: 6
                            Repeater {
                                model: board.ready ? [
                                    [qsTr("Wind"), board.metric(board.daily.wind_speed_10m_max[board.day], " " + qsTr("km/h"))],
                                    [qsTr("Humidity"), board.metric(board.hours?.relative_humidity_2m?.[board.hour], "%")],
                                    [qsTr("Rain chance"), board.metric(board.daily.precipitation_probability_max[board.day], "%")],
                                    [qsTr("Feels like"), RaohaneWeather.formatTemperature(board.hours?.apparent_temperature?.[board.hour])]
                                ] : []
                                Rectangle {
                                    required property var modelData
                                    width: 129; height: 46; radius: 13
                                    color: RaohaneTheme.surfaceRaised
                                    Label { width: parent.width; y: 4; text: parent.modelData[1] }
                                    Label { width: parent.width; y: 24; text: parent.modelData[0]; font.pixelSize: 11; color: RaohaneTheme.textMuted }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
