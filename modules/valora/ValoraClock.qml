pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import qs.modules.valora.config

Item {
    id: root

    property bool showDate: true
    property bool compactMode: false
    readonly property bool effectiveShowDate: showDate && !compactMode
    property bool active: true
    property bool use24Hour: ValoraConfig.barClock24Hour
    property bool showSeconds: ValoraConfig.barClockShowSeconds
    property string dateFormat: ValoraConfig.barClockDateFormat
    property date now: new Date()

    implicitWidth: clockRow.implicitWidth
    implicitHeight: Math.max(24, clockRow.implicitHeight)

    readonly property string timeText: Qt.formatTime(root.now,
        root.use24Hour
            ? (root.showSeconds ? "HH:mm:ss" : "HH:mm")
            : (root.showSeconds ? "h:mm:ss AP" : "h:mm AP"))
    readonly property string dateText: Qt.locale(ValoraI18n.language).toString(root.now,
        root.dateFormat === "numeric" ? "dd.MM"
            : root.dateFormat === "compact" ? "d MMM"
            : "ddd d MMM")

    onActiveChanged: {
        if (active)
            root.now = new Date()
    }

    Timer {
        // Update only at the next minute boundary unless seconds are visible.
        interval: root.showSeconds ? 1000 : Math.max(1000, (60 - root.now.getSeconds()) * 1000)
        repeat: true
        running: root.active
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    readonly property bool stacked: ValoraConfig.barStylePreset === "mosaic" && effectiveShowDate
    GridLayout {
        id: clockRow
        columns: root.stacked ? 1 : 3
        rowSpacing: 0
        anchors.centerIn: parent
        columnSpacing: 7

        Text {
            font.family: ValoraTheme.interfaceFont
            Layout.alignment: Qt.AlignCenter
            text: root.timeText
            color: root.stacked ? ValoraTheme.accent : ValoraTheme.text
            font.pixelSize: root.stacked ? 15 : root.compactMode ? ValoraTheme.typeLabel : ValoraTheme.typeClock
            font.weight: Font.DemiBold
            font.letterSpacing: -0.15
        }

        Rectangle {
            visible: root.effectiveShowDate && !root.stacked
            Layout.alignment: Qt.AlignCenter
            Layout.preferredWidth: 1
            Layout.preferredHeight: 13
            color: ValoraTheme.borderFaint
        }

        Text {
            font.family: ValoraTheme.interfaceFont
            visible: root.effectiveShowDate
            Layout.alignment: Qt.AlignCenter
            text: root.dateText
            color: ValoraTheme.textMuted
            font.pixelSize: root.stacked ? 10 : ValoraTheme.typeTiny
            font.weight: Font.Medium
        }
    }
}
