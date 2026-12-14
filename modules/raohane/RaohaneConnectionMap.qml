pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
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
    readonly property string battery: {
        if (!device?.batteryAvailable)
            return "—"
        const value = Number(device.battery)
        return Number.isFinite(value) && value >= 0
            ? Math.round(Math.min(100, value <= 1 ? value * 100 : value)) + "%" : "—"
    }
    readonly property bool stacked: width < 390
    implicitHeight: stacked ? 248 : Math.min(344, 280 + Math.round((width - 390) * 0.18))

    // One animation clock for the visible, connected diagram. Only the small
    // signal markers move; the paths, text and hit targets remain still.
    property real signalPhase: 0
    readonly property bool signalsRunning: visible && connected && RaohaneMotion.panelMotionEnabled
    NumberAnimation on signalPhase {
        running: root.signalsRunning
        from: 0
        to: 1
        duration: 2300
        loops: Animation.Infinite
    }

    Item {
        id: field
        objectName: "connectionOrbit"
        width: Math.min(parent.width, 630)
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 44

        readonly property real centerX: width * 0.5
        readonly property real centerY: height * 0.48
        // Wi-Fi/BT telemetry occupy the same slots so the diagram never
        // jumps during mode changes. The compact view uses top/bottom lanes.
        readonly property var orbitX: root.stacked ? [0.27, 0.74, 0.73, 0.26] : [0.16, 0.85, 0.73, 0.18]
        readonly property var orbitY: root.stacked ? [0.10, 0.13, 0.83, 0.89] : [0.22, 0.36, 0.80, 0.62]

        Repeater {
            model: root.wifi ? [
                { icon: "router", value: root.accessPoint?.frequency || "—" },
                { icon: "network_wifi", value: root.connected ? RaohaneNetwork.networkStrength + "%" : "—" },
                { icon: "lock", value: root.accessPoint ? (root.accessPoint.secure ? root.accessPoint.security : qsTr("Open network")) : "—" },
                { icon: "wifi_find", value: String(RaohaneNetwork.availableNetworks.length) }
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
                width: Math.min(144, field.width * (root.stacked ? 0.43 : 0.29))
                height: root.stacked ? 32 : 38
                x: Math.max(0, Math.min(field.width - width, field.width * field.orbitX[index] - width / 2))
                y: field.height * field.orbitY[index] - height / 2

                readonly property real startX: field.centerX - x
                readonly property real startY: field.centerY - y
                readonly property real endX: width / 2
                readonly property real endY: height / 2
                readonly property real dx: endX - startX
                readonly property real dy: endY - startY
                readonly property real length: Math.max(1, Math.hypot(dx, dy))
                readonly property real ripple: Math.min(20, length * 0.17) * (index % 2 ? -1 : 1)
                readonly property real offsetX: -dy / length * ripple
                readonly property real offsetY: dx / length * ripple
                readonly property real controlX1: startX + dx * 0.38 + offsetX
                readonly property real controlY1: startY + dy * 0.38 + offsetY
                readonly property real controlX2: endX - dx * 0.28 - offsetX
                readonly property real controlY2: endY - dy * 0.28 - offsetY
                readonly property real signalProgress: (root.signalPhase + index * 0.23) % 1

                function pointAt(t: real, start: real, c1: real, c2: real, end: real): real {
                    const u = 1 - t
                    return u * u * u * start + 3 * u * u * t * c1 + 3 * u * t * t * c2 + t * t * t * end
                }

                Shape {
                    // Absolute source geometry in the node's local axes.
                    // Give Qt Quick Shapes the entire map as its render area.
                    x: -node.x
                    y: -node.y
                    width: field.width
                    height: field.height

                    ShapePath {
                        fillColor: "transparent"
                        strokeColor: root.connected ? RaohaneTheme.accentBorder : RaohaneTheme.borderFaint
                        strokeWidth: 1.35
                        capStyle: ShapePath.RoundCap
                        startX: node.x + node.startX
                        startY: node.y + node.startY
                        PathCubic {
                            control1X: node.x + node.controlX1
                            control1Y: node.y + node.controlY1
                            control2X: node.x + node.controlX2
                            control2Y: node.y + node.controlY2
                            x: node.x + node.endX
                            y: node.y + node.endY
                        }
                    }
                }

                Item {
                    objectName: "connectionSignal"
                    visible: root.signalsRunning
                    x: node.pointAt(node.signalProgress, node.startX, node.controlX1, node.controlX2, node.endX)
                    y: node.pointAt(node.signalProgress, node.startY, node.controlY1, node.controlY2, node.endY)
                    opacity: Math.sin(Math.PI * node.signalProgress)

                    Rectangle {
                        anchors.centerIn: parent
                        width: 14
                        height: width
                        radius: width / 2
                        color: RaohaneTheme.accentSoft
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        width: 5
                        height: width
                        radius: width / 2
                        color: RaohaneTheme.accent
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    objectName: "connectionTelemetry"
                    radius: RaohaneTheme.radius
                    color: RaohaneTheme.backgroundElevated
                    border.color: RaohaneTheme.borderFaint
                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        visible: root.signalsRunning
                        color: "transparent"
                        border.color: RaohaneTheme.accentBorder
                        // A soft flash at arrival without moving the label.
                        opacity: Math.max(0, 1 - Math.abs(node.signalProgress - 0.89) * 9) * 0.65
                    }
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 6
                        spacing: 5
                        RaohaneIcon { text: node.modelData.icon; iconSize: 15; color: RaohaneTheme.accent }
                        Text {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            text: node.modelData.value
                            textFormat: Text.PlainText
                            elide: Text.ElideMiddle
                            color: RaohaneTheme.text
                            font.pixelSize: RaohaneTheme.typeLabel
                        }
                    }
                }
            }
        }

        Rectangle {
            anchors.centerIn: core
            width: core.width + (root.stacked ? 10 : 24)
            height: width
            radius: width / 2
            color: root.connected ? RaohaneTheme.accentSoft : "transparent"
            border.color: root.connected ? RaohaneTheme.accentBorder : RaohaneTheme.borderFaint
            opacity: 0.58
        }

        Rectangle {
            anchors.centerIn: parent
            width: root.stacked ? 100 : 126
            id: core
            objectName: "connectionCore"
            anchors.verticalCenterOffset: field.centerY - field.height / 2
            height: width
            radius: width / 2
            border.color: root.connected ? RaohaneTheme.accentBorder : RaohaneTheme.borderFaint
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: root.connected ? Qt.tint(RaohaneTheme.backgroundElevated, RaohaneTheme.accentSoft)
                                          : RaohaneTheme.backgroundElevated
                }
                GradientStop {
                    position: 1
                    color: RaohaneTheme.backgroundElevated
                }
            }
            Column {
                anchors.centerIn: parent
                width: parent.width - 16
                spacing: 4
                RaohaneIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.wifi ? "wifi" : "bluetooth"
                    iconSize: 24
                    color: root.connected ? RaohaneTheme.accent : RaohaneTheme.textFaint
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: root.name
                    textFormat: Text.PlainText
                    font.pixelSize: RaohaneTheme.typeClock
                    font.weight: Font.DemiBold
                    color: RaohaneTheme.text
                    elide: Text.ElideMiddle
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: root.connected ? qsTr("Connected") : qsTr("Not connected")
                    font.pixelSize: RaohaneTheme.typeCaption
                    color: RaohaneTheme.textMuted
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
