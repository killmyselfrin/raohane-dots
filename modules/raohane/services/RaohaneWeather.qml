pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.raohane.config

Singleton {
    id: root
    readonly property string city: RaohaneConfig.weatherEnabled ? RaohaneConfig.weatherLocation.trim() : ""
    property string requested: ""
    property var result: ({})
    readonly property bool loading: request.running || delay.running
    readonly property bool available: Number.isFinite(result.celsius)
    readonly property string temperature: {
        if (!available) return ""
        return formatTemperature(result.celsius)
    }
    function formatTemperature(t): string {
        if (!Number.isFinite(t)) return "—"
        if (RaohaneConfig.weatherUnit === "fahrenheit") return Math.round(t * 1.8 + 32) + " °F"
        if (RaohaneConfig.weatherUnit === "kelvin") return Math.round(t + 273.15) + " K"
        return Math.round(t) + " °C"
    }
    function refresh(): void {
        if (!city || request.running) return
        requested = city
        request.command = ["python3", Quickshell.shellPath("scripts/current-weather.py"), requested]
        request.running = true
    }
    onCityChanged: {
        result = ({})
        if (request.running) request.running = false
        delay.restart()
    }
    Component.onCompleted: if (city) delay.restart()
    Timer { id: delay; interval: 600; onTriggered: root.refresh() }
    Timer {
        interval: RaohaneConfig.weatherMinutes * 60000
        running: root.city.length > 0
        repeat: true
        onTriggered: root.refresh()
    }
    Process {
        id: request
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.city || root.requested !== root.city) return
                try { root.result = JSON.parse(text) } catch (e) { root.result = ({}) }
            }
        }
    }
}
