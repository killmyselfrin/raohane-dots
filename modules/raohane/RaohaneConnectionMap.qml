pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.raohane.services

Item {
    id: root
    required property bool wifi
    signal modeRequested(string mode)

    readonly property bool connected: wifi ? RaohaneNetwork.wifiConnected : RaohaneBluetooth.connected
    readonly property var accessPoint: wifi && connected
        ? RaohaneNetwork.availableNetworks.find(n => n.active && n.ssid === RaohaneNetwork.networkName) : null
    readonly property var device: !wifi && connected ? RaohaneBluetooth.firstConnectedDevice : null
    readonly property string name: connected
        ? (wifi ? RaohaneNetwork.networkName : RaohaneBluetooth.firstConnectedName)
        : (wifi ? qsTr("Wi-Fi") : qsTr("Bluetooth"))
    readonly property string address: wifi && connected ? (RaohaneNetwork.wifiIpv4 || "—") : "—"
    readonly property string battery: {
        if (!device?.batteryAvailable)
            return "—"
        const value = Number(device.battery)
        return Number.isFinite(value) && value >= 0
            ? Math.round(Math.min(100, value <= 1 ? value * 100 : value)) + "%" : "—"
    }
    readonly property bool stacked: width < 330
    implicitHeight: stacked ? 225 : 212

    Item {
        anchors.fill: parent
        anchors.bottomMargin: 44

        Repeater {
            model: root.wifi ? [
                { icon: "router", value: root.accessPoint?.frequency || "—" },
                { icon: "network_wifi", value: root.connected ? RaohaneNetwork.networkStrength + "%" : "—" },
                { icon: "lock", value: root.accessPoint ? (root.accessPoint.secure ? root.accessPoint.security : qsTr("Open network")) : "—" },
                { icon: "lan", value: root.address }
            ] : [
                { icon: "devices", value: String(RaohaneBluetooth.devices.length) },
                { icon: "battery_full", value: root.battery },
                { icon: "bluetooth_connected", value: String(RaohaneBluetooth.connectedCount) },
                { icon: "fingerprint", value: root.device?.address || "—" }
            ]
            delegate: Item {
                id: node
                required property int index
                required property var modelData
                Accessible.role: Accessible.StaticText
                Accessible.name: modelData.value
                width: Math.max(0, Math.min(154, (parent.width - (root.stacked ? 10 : 130)) / 2))
                height: 36
                x: index % 2 === 0 ? 0 : parent.width - width
                y: index < 2 ? 0 : parent.height - height
                readonly property real dx: parent.width / 2 - x - width / 2
                readonly property real dy: parent.height / 2 - y - height / 2
                Rectangle {
                    x: parent.width / 2
                    y: parent.height / 2
                    transformOrigin: Item.Left
                    width: Math.sqrt(node.dx * node.dx + node.dy * node.dy)
                    height: 1
                    rotation: Math.atan2(node.dy, node.dx) * 180 / Math.PI
                    color: RaohaneTheme.accent
                    opacity: 0.48
                }
                Rectangle {
                    anchors.fill: parent
                    radius: RaohaneTheme.radiusSmall
                    color: RaohaneTheme.backgroundElevated
                    border.color: RaohaneTheme.borderFaint
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 6
                        spacing: 5
                        RaohaneIcon { text: node.modelData.icon; iconSize: 15; color: RaohaneTheme.accent }
                        Text {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            text: node.modelData.value
                            elide: Text.ElideMiddle
                            color: RaohaneTheme.text
                            font.pixelSize: RaohaneTheme.typeLabel
                        }
                    }
                }
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: root.stacked ? 108 : 148
            height: width
            radius: width / 2
            color: RaohaneTheme.accentSoft
            border.color: RaohaneTheme.accentBorder
            visible: root.connected
        }
        Rectangle {
            anchors.centerIn: parent
            width: root.stacked ? 100 : 126
            height: width
            radius: width / 2
            color: root.connected ? RaohaneTheme.accent : RaohaneTheme.backgroundElevated
            border.color: RaohaneTheme.accentBorder
            Column {
                anchors.centerIn: parent
                width: parent.width - 16
                spacing: 4
                RaohaneIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.wifi ? "wifi" : "bluetooth"
                    iconSize: 24
                    color: root.connected ? RaohaneTheme.onAccent : RaohaneTheme.accent
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: root.name
                    textFormat: Text.PlainText
                    font.pixelSize: RaohaneTheme.typeClock
                    font.weight: Font.DemiBold
                    color: root.connected ? RaohaneTheme.onAccent : RaohaneTheme.text
                    elide: Text.ElideMiddle
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: root.connected ? qsTr("Connected") : qsTr("Not connected")
                    font.pixelSize: RaohaneTheme.typeCaption
                    color: root.connected ? RaohaneTheme.onAccent : RaohaneTheme.textMuted
                    elide: Text.ElideRight
                }
            }
        }
    }

    RowLayout {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width, 290)
        spacing: 3
        Repeater {
            model: ["wifi", "bluetooth"]
            delegate: RaohaneSurface {
                id: tab
                required property string modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 34
                active: root.wifi === (modelData === "wifi")
                activeColor: RaohaneTheme.accent
                surfaceRadius: RaohaneTheme.radiusSmall
                hovered: tabMouse.containsMouse || activeFocus
                activeFocusOnTab: true
                Accessible.role: Accessible.RadioButton
                Accessible.name: label.text
                Accessible.checked: active
                Accessible.onPressAction: choose()
                function choose(): void { if (!active) root.modeRequested(modelData) }
                Keys.onSpacePressed: choose()
                Keys.onReturnPressed: choose()
                Text {
                    id: label
                    anchors.centerIn: parent
                    text: tab.modelData === "wifi" ? qsTr("Wi-Fi") : qsTr("Bluetooth")
                    font.pixelSize: RaohaneTheme.typeClock
                    color: tab.active ? RaohaneTheme.onAccent : RaohaneTheme.text
                }
                MouseArea {
                    id: tabMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: tab.choose()
                }
            }
        }
    }
}
