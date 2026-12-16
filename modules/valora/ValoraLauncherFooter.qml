pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root

    spacing: ValoraTheme.spacingSmall

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 1
        color: ValoraTheme.borderFaint
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 22
        Layout.leftMargin: ValoraTheme.spacingTiny
        Layout.rightMargin: ValoraTheme.spacingTiny

        Text {
            text: "VALORA"
            color: ValoraTheme.textMuted
            font.pixelSize: 7
            font.letterSpacing: 1.2
            font.weight: Font.DemiBold
        }

        Item { Layout.fillWidth: true }

        Text {
            text: "↑↓ navigate   ↵ open   esc close"
            color: ValoraTheme.textFaint
            font.pixelSize: 7
        }
    }
}
