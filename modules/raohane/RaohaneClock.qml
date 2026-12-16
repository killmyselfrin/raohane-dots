pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import qs.modules.raohane.config

Item {
    id: root

    property bool showDate: true
    property bool compactMode: false
    readonly property bool effectiveShowDate: showDate && !compactMode
    property bool active: true
    property bool use24Hour: RaohaneConfig.barClock24Hour
    property bool showSeconds: RaohaneConfig.barClockShowSeconds
    property string dateFormat: RaohaneConfig.barClockDateFormat
    property date now: new Date()

    implicitWidth: clockRow.implicitWidth
    implicitHeight: Math.max(24, clockRow.implicitHeight)

    readonly property string timeText: Qt.formatTime(root.now,
        root.use24Hour
            ? (root.showSeconds ? "HH:mm:ss" : "HH:mm")
            : (root.showSeconds ? "h:mm:ss AP" : "h:mm AP"))
    readonly property string dateText: Qt.locale(RaohaneI18n.language).toString(root.now,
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

    readonly property bool stacked: RaohaneConfig.barStylePreset === "mosaic" && effectiveShowDate
    GridLayout {
        id: clockRow
        columns: root.stacked ? 1 : 3
        rowSpacing: 0
        anchors.centerIn: parent
        columnSpacing: 7

        Text {
            font.family: RaohaneTheme.interfaceFont
            Layout.alignment: Qt.AlignCenter
            text: root.timeText
            color: root.stacked ? RaohaneTheme.accent : RaohaneTheme.text
            font.pixelSize: root.stacked ? 15 : root.compactMode ? RaohaneTheme.typeLabel : RaohaneTheme.typeClock
            font.weight: Font.DemiBold
            font.letterSpacing: -0.15
        }

        Rectangle {
            visible: root.effectiveShowDate && !root.stacked
            Layout.alignment: Qt.AlignCenter
            Layout.preferredWidth: 1
            Layout.preferredHeight: 13
            color: RaohaneTheme.borderFaint
        }

        Text {
            font.family: RaohaneTheme.interfaceFont
            visible: root.effectiveShowDate
            Layout.alignment: Qt.AlignCenter
            text: root.dateText
            color: RaohaneTheme.textMuted
            font.pixelSize: root.stacked ? 10 : RaohaneTheme.typeTiny
            font.weight: Font.Medium
        }
    }
}
