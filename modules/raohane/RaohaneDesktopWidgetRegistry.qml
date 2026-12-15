pragma Singleton

import QtQuick

// Single declarative catalog for native desktop widgets. Runtime rendering,
// Widget Studio and future persisted composition all consume the same IDs.
QtObject {
    id: root

    readonly property var widgetIds: ["clock", "context", "system", "motto", "vela", "calendar", "weather", "timer"]

    // One persistent style key per existing widget slot. Each alternative
    // is a lightweight presentation of the same services, not another widget
    // instance or backend.
    readonly property var faceStyles: [
        { key: "classic", title: qsTr("Classic"), detail: qsTr("Original glass card") },
        { key: "minimal", title: qsTr("Minimal"), detail: qsTr("Quiet typography") },
        { key: "aurora", title: qsTr("Aurora"), detail: qsTr("Soft violet glow") }
    ]

    readonly property var widgets: ({
        clock: {
            id: "clock",
            key: "desktopWidgetClock",
            source: "RaohaneDesktopClockWidget.qml",
            freeWidth: 420,
            freeHeight: 190,
            icon: "schedule",
            title: qsTr("Clock and date"),
            detail: qsTr("Large time with a restrained secondary label"),
            preferredZone: "primary"
        },
        context: {
            id: "context",
            key: "desktopWidgetContext",
            source: "RaohaneDesktopContextWidget.qml",
            freeWidth: 420,
            freeHeight: 360,
            icon: "music_note",
            title: qsTr("Media and live context"),
            detail: qsTr("Album art, track progress, privacy and active-window state"),
            preferredZone: "primary"
        },
        system: {
            id: "system",
            key: "desktopWidgetSystem",
            source: "RaohaneDesktopSystemWidget.qml",
            freeWidth: 278,
            freeHeight: 142,
            icon: "monitor_heart",
            title: qsTr("System status"),
            detail: qsTr("Network, audio level and host status"),
            preferredZone: "secondary"
        },
        vela: {
            id: "vela", key: "desktopWidgetVela",
            source: "RaohaneDesktopVelaWidget.qml",
            freeWidth: 236, freeHeight: 138, icon: "flutter_dash",
            title: qsTr("Vela"), detail: qsTr("A butterfly that follows your pointer"),
            preferredZone: "primary"
        },
        calendar: {
            id: "calendar", key: "desktopWidgetCalendar",
            source: "RaohaneDesktopCalendarWidget.qml",
            freeWidth: 288, freeHeight: 140, icon: "calendar_month",
            title: qsTr("Calendar"), detail: qsTr("Today and the week ahead"),
            preferredZone: "secondary"
        },
        weather: {
            id: "weather", key: "desktopWidgetWeather",
            source: "RaohaneDesktopWeatherWidget.qml",
            freeWidth: 270, freeHeight: 88, icon: "partly_cloudy_day",
            title: qsTr("Weather"), detail: qsTr("Temperature in your selected city"),
            preferredZone: "secondary"
        },
        timer: {
            id: "timer", key: "desktopWidgetTimer",
            source: "RaohaneDesktopTimerWidget.qml",
            freeWidth: 264, freeHeight: 86, icon: "timer",
            title: qsTr("Focus timer"), detail: qsTr("Start or pause a 25-minute session"),
            preferredZone: "primary"
        },
        motto: {
            id: "motto",
            key: "desktopWidgetMotto",
            source: "RaohaneDesktopMottoWidget.qml",
            freeWidth: 278,
            freeHeight: 46,
            icon: "spa",
            title: qsTr("Quiet motto"),
            detail: qsTr("A small ambient motto card"),
            preferredZone: "secondary"
        }
    })

    readonly property var layouts: [
        { key: "balanced", icon: "space_dashboard", title: qsTr("Balanced"), detail: qsTr("Clock left, status right") },
        { key: "left", icon: "align_horizontal_left", title: qsTr("Left rail"), detail: qsTr("Keep the composition together on the left") },
        { key: "right", icon: "align_horizontal_right", title: qsTr("Right rail"), detail: qsTr("Keep the composition together on the right") },
        { key: "free", icon: "dashboard_customize", title: qsTr("Free layout"), detail: qsTr("Position each widget freely") }
    ]

    function definition(id: string): var {
        const normalized = String(id ?? "").trim()
        return root.widgets[normalized] ?? null
    }

    function definitions(): var {
        return root.widgetIds.map(id => root.widgets[id])
    }

    function idsForZone(zone: string): var {
        const normalized = String(zone ?? "").trim()
        return root.widgetIds.filter(id => root.widgets[id]?.preferredZone === normalized)
    }

    function configKey(id: string): string {
        return root.definition(id)?.key ?? ""
    }

    function sourceFor(id: string, style: string): string {
        const known = root.definition(id)
        if (!known)
            return ""
        if (style === "minimal" || style === "aurora") {
            switch (id) {
            case "clock": return "RaohaneDesktopClockStyles.qml"
            case "context": return "RaohaneDesktopMediaStyles.qml"
            case "system": return "RaohaneDesktopSystemStyles.qml"
            }
        }
        return known.source
    }

    function source(id: string): string {
        return root.definition(id)?.source ?? ""
    }
}
