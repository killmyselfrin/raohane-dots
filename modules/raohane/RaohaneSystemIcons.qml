pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import qs.modules.raohane.services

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
            symbol: RaohaneAudio.muted ? "volume_off" : "volume_up"
            label: RaohaneAudio.muted ? qsTr("Muted") : Math.round(RaohaneAudio.volume * 100) + "%"
            accessibleLabel: qsTr("Volume")
            highlighted: !RaohaneAudio.muted
            onClicked: root.activated()
        }
        RaohaneIcon {
            visible: RaohaneAudio.microphoneMuted
            text: "mic_off"
            iconSize: 16
            color: RaohaneTheme.warning
        }
        StatusChip {
            symbol: RaohaneNetwork.materialSymbol
            label: RaohaneNetwork.ethernet ? qsTr("Ethernet")
                : RaohaneNetwork.wifiConnected ? RaohaneNetwork.networkStrength + "%"
                : RaohaneNetwork.wifiEnabled ? qsTr("On") : qsTr("Off")
            accessibleLabel: qsTr("Wi-Fi")
            selected: root.openRadio === "wifi"
            highlighted: RaohaneNetwork.wifiConnected || RaohaneNetwork.ethernet
            onClicked: root.radioRequested("wifi")
        }
        StatusChip {
            visible: RaohaneBluetooth.available
            symbol: RaohaneBluetooth.connected ? "bluetooth_connected"
                : RaohaneBluetooth.enabled ? "bluetooth" : "bluetooth_disabled"
            label: ""
            accessibleLabel: qsTr("Bluetooth")
            selected: root.openRadio === "bluetooth"
            highlighted: RaohaneBluetooth.connected
            onClicked: root.radioRequested("bluetooth")
        }

        Item {
            visible: RaohaneNotifications.silent || RaohaneNotifications.unread > 0
            Layout.preferredWidth: 21
            Layout.preferredHeight: 22

            RaohaneIcon {
                anchors.centerIn: parent
                text: RaohaneNotifications.silent ? "notifications_off" : "notifications"
                iconSize: 16
                color: RaohaneNotifications.unread > 0 ? RaohaneTheme.accent : RaohaneTheme.textMuted
            }

            Rectangle {
                visible: RaohaneNotifications.unread > 0
                width: 7
                height: 7
                radius: 4
                anchors {
                    right: parent.right
                    top: parent.top
                }
                color: RaohaneTheme.accent
                border.width: 1
                border.color: RaohaneTheme.glassStrong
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
        radius: Math.min(9, RaohaneTheme.radiusSmall)
        color: selected ? RaohaneTheme.accentSoft
            : highlighted && detailed ? RaohaneTheme.accent
            : pointer.containsMouse || activeFocus ? RaohaneTheme.surfaceHover : "transparent"
        border.width: selected || activeFocus ? 1 : 0
        border.color: selected ? RaohaneTheme.accentBorder : RaohaneTheme.borderStrong
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 4
            RaohaneIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.symbol
                iconSize: 16
                color: chip.selected ? RaohaneTheme.accent
                    : chip.highlighted ? (chip.detailed ? RaohaneTheme.onAccent : RaohaneTheme.accent) : RaohaneTheme.textMuted
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: chip.detailed
                text: chip.label
                font.pixelSize: RaohaneTheme.typeLabel
                font.weight: Font.DemiBold
                color: !chip.selected && chip.highlighted ? RaohaneTheme.onAccent : RaohaneTheme.text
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
