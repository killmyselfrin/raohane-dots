pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import qs.modules.valora.services

Item {
    id: root

    property bool compact: false
    property string openRadio: ""
    signal activated()
    signal radioRequested(string mode)

    implicitWidth: statusRow.implicitWidth
    implicitHeight: 30

    RowLayout {
        id: statusRow
        anchors.centerIn: parent
        spacing: 7

        StatusChip {
            symbol: ValoraAudio.muted ? "volume_off" : "volume_up"
            label: ValoraAudio.muted ? qsTr("Muted") : Math.round(ValoraAudio.volume * 100) + "%"
            accessibleLabel: qsTr("Volume")
            highlighted: !ValoraAudio.muted
            onClicked: root.activated()
        }
        ValoraIcon {
            visible: ValoraAudio.microphoneMuted
            text: "mic_off"
            iconSize: 16
            color: ValoraTheme.warning
        }
        StatusChip {
            symbol: ValoraNetwork.materialSymbol
            label: ValoraNetwork.ethernet ? qsTr("Ethernet")
                : ValoraNetwork.wifiConnected ? ValoraNetwork.networkStrength + "%"
                : ValoraNetwork.wifiEnabled ? qsTr("On") : qsTr("Off")
            accessibleLabel: qsTr("Wi-Fi")
            selected: root.openRadio === "wifi"
            highlighted: ValoraNetwork.wifiConnected || ValoraNetwork.ethernet
            onClicked: root.radioRequested("wifi")
        }
        StatusChip {
            visible: ValoraBluetooth.available
            symbol: ValoraBluetooth.connected ? "bluetooth_connected"
                : ValoraBluetooth.enabled ? "bluetooth" : "bluetooth_disabled"
            label: ""
            accessibleLabel: qsTr("Bluetooth")
            selected: root.openRadio === "bluetooth"
            highlighted: ValoraBluetooth.connected
            onClicked: root.radioRequested("bluetooth")
        }

        Item {
            visible: ValoraNotifications.silent || ValoraNotifications.unread > 0
            Layout.preferredWidth: 21
            Layout.preferredHeight: 22

            ValoraIcon {
                anchors.centerIn: parent
                text: ValoraNotifications.silent ? "notifications_off" : "notifications"
                iconSize: 16
                color: ValoraNotifications.unread > 0 ? ValoraTheme.accent : ValoraTheme.textMuted
            }

            Rectangle {
                visible: ValoraNotifications.unread > 0
                width: 7
                height: 7
                radius: 4
                anchors {
                    right: parent.right
                    top: parent.top
                }
                color: ValoraTheme.accent
                border.width: 1
                border.color: ValoraTheme.glassStrong
            }
        }
    }

    MouseArea {
        z: -1
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }

    component StatusChip: Rectangle {
        id: chip
        required property string symbol
        required property string label
        required property bool highlighted
        required property string accessibleLabel
        property bool selected: false
        signal clicked()
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: label.length > 0 ? accessibleLabel + ": " + label : accessibleLabel
        Accessible.onPressAction: clicked()
        Keys.onSpacePressed: clicked()
        Keys.onReturnPressed: clicked()
        readonly property bool detailed: !root.compact && label.length > 0
        implicitWidth: row.implicitWidth + (detailed ? 14 : 2)
        implicitHeight: 25
        radius: Math.min(9, ValoraTheme.radiusSmall)
        color: selected ? ValoraTheme.accentSoft
            : highlighted && detailed ? ValoraTheme.accent
            : pointer.containsMouse || activeFocus ? ValoraTheme.surfaceHover : "transparent"
        border.width: selected || activeFocus ? 1 : 0
        border.color: selected ? ValoraTheme.accentBorder : ValoraTheme.borderStrong
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 4
            ValoraIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.symbol
                iconSize: 16
                color: chip.selected ? ValoraTheme.accent
                    : chip.highlighted ? (chip.detailed ? ValoraTheme.onAccent : ValoraTheme.accent) : ValoraTheme.textMuted
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: chip.detailed
                text: chip.label
                font.pixelSize: ValoraTheme.typeLabel
                font.weight: Font.DemiBold
                color: !chip.selected && chip.highlighted ? ValoraTheme.onAccent : ValoraTheme.text
            }
        }
        MouseArea {
            id: pointer
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }
}
