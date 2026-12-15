pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "RaohaneRoseVine.js" as RoseVine
import qs.modules.raohane.services

Item {
    id: root
    required property bool wifi
    signal modeRequested(string mode)
    signal powerRequested()
    signal entryRequested(var entry)
    property var candidates: []
    property bool scanning: false
    readonly property color radioInk: wifi ? RaohaneTheme.accent : RaohaneTheme.accentSecondary
    readonly property bool searching: visible && motionActive && scanning && radioPowerOn
        && RaohaneMotion.panelTransformEnabled
    property bool roomy: false
    property bool motionActive: true
    property bool showRadioPower: false
    property bool radioPowerAvailable: false
    property bool radioPowerOn: false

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
    readonly property bool stacked: width < 390
    implicitHeight: stacked ? 248 : roomy ? Math.min(458, Math.round(width * 0.67))
        : Math.min(344, 280 + Math.round((width - 390) * 0.18))

    // Paint the entrance once, then transform the small blossom textures
    // without repainting the branch artwork or the card labels.
    property real bloomProgress: 1
    readonly property bool bloomAllowed: visible && motionActive && connected && RaohaneMotion.panelMotionEnabled
    readonly property bool bloomAnimating: bloomEntrance.running
    readonly property bool swayRunning: bloomAllowed && !bloomAnimating
        && RaohaneMotion.panelTransformEnabled && bloomProgress === 1
    property real swayPhase: 0

    NumberAnimation on swayPhase {
        running: root.swayRunning
        from: 0
        to: 1
        duration: 5800
        loops: Animation.Infinite
    }

    function revealBlooms(): void {
        bloomEntrance.stop()
        if (!root.bloomAllowed) {
            root.bloomProgress = 1
            return
        }
        root.bloomProgress = 0
        bloomEntrance.start()
    }

    onBloomAllowedChanged: revealBlooms()
    onWifiChanged: { if (bloomAllowed) revealBlooms() }
    Component.onCompleted: revealBlooms()

    NumberAnimation {
        id: bloomEntrance
        target: root
        property: "bloomProgress"
        from: 0
        to: 1
        duration: Math.min(850, 3 * RaohaneMotion.panelEnterDuration)
        easing.type: Easing.OutCubic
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

        Canvas {
            id: vines
            objectName: "connectionVines"
            anchors.fill: parent
            readonly property bool connected: root.connected
            readonly property color ink: root.radioInk
            readonly property color contour: RaohaneTheme.accentBorder
            readonly property var pigments: RoseVine.colors(ink, contour)

            function redraw(): void {
                if (visible && available)
                    requestPaint()
            }
            onAvailableChanged: redraw()
            onVisibleChanged: redraw()
            onWidthChanged: redraw()
            onHeightChanged: redraw()
            onConnectedChanged: redraw()
            onPigmentsChanged: redraw()

            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                for (let i = 0; i < nodes.count; ++i) {
                    const edge = nodes.itemAt(i)
                    if (edge && edge.visible)
                        RoseVine.drawBranch(ctx, edge, i, connected, pigments)
                }
            }
        }

        Repeater {
            id: nodes
            onItemAdded: vines.redraw()
            onItemRemoved: vines.redraw()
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
                readonly property var entry: !root.connected && root.radioPowerOn
                    ? root.candidates[index] ?? null : null
                visible: root.connected || !!entry
                onVisibleChanged: vines.redraw()
                readonly property string title: !entry ? modelData.value
                    : root.wifi ? String(entry.ssid ?? "") : RaohaneBluetooth.deviceLabel(entry)
                readonly property string glyph: !entry ? modelData.icon
                    : root.wifi ? (entry.secure ? "wifi_lock" : "wifi") : "bluetooth"
                readonly property bool selectable: !!entry && root.motionActive && root.radioPowerAvailable
                function choose(): void {
                    if (selectable)
                        root.entryRequested(entry)
                }
                activeFocusOnTab: selectable
                Accessible.role: selectable ? Accessible.Button : Accessible.StaticText
                Accessible.name: title
                Accessible.onPressAction: choose()
                Keys.onReturnPressed: choose()
                Keys.onSpacePressed: choose()
                width: Math.min(144, field.width * (root.stacked ? 0.43 : 0.29))
                height: root.stacked ? 32 : 38
                z: 1
                x: Math.max(0, Math.min(field.width - width, field.width * field.orbitX[index] - width / 2))
                y: field.height * field.orbitY[index] - height / 2

                readonly property real startX: field.centerX - x
                readonly property real startY: field.centerY - y
                readonly property real endX: width / 2
                readonly property real endY: height / 2
                readonly property real dx: endX - startX
                readonly property real dy: endY - startY
                readonly property real length: Math.max(1, Math.hypot(dx, dy))
                // Keep both control points on one side of the center line.
                // The broad bow remains visible outside the core and card;
                // it does not cancel itself like the earlier shallow S.
                readonly property real bendSide: index === 0 || index === 3 ? 1 : -1
                readonly property real bend: Math.min(root.stacked ? 24 : 47, length * 0.28) * bendSide
                readonly property real offsetX: -dy / length * bend
                readonly property real offsetY: dx / length * bend
                readonly property real controlX1: startX + dx * 0.30 + offsetX
                readonly property real controlY1: startY + dy * 0.30 + offsetY
                readonly property real controlX2: endX - dx * 0.24 + offsetX * 0.86
                readonly property real controlY2: endY - dy * 0.24 + offsetY * 0.86
                readonly property var flowerAnchor: RoseVine.flowerAnchor(node, index)

                Canvas {
                    id: blossom
                    objectName: "connectionBlossom"
                    width: 96
                    height: width
                    x: node.flowerAnchor.x - node.x - width / 2
                    y: node.flowerAnchor.y - node.y - height / 2
                    transformOrigin: Item.Center

                    readonly property real breeze: root.swayRunning
                        ? Math.sin(Math.PI * root.swayPhase) * Math.sin(2 * Math.PI * root.swayPhase + node.index * 1.61)
                        : 0
                    rotation: 8 * breeze
                    scale: 1 + 0.025 * breeze

                    readonly property int frame: Math.floor(root.bloomProgress * 24)
                    readonly property bool connected: root.connected
                    readonly property var pigments: vines.pigments
                    readonly property real stemAngle: node.flowerAnchor.angle
                    readonly property real stemLength: node.length

                    function redraw(): void {
                        if (visible && available)
                            requestPaint()
                    }
                    onAvailableChanged: redraw()
                    onVisibleChanged: redraw()
                    onFrameChanged: redraw()
                    onConnectedChanged: redraw()
                    onPigmentsChanged: redraw()
                    onStemAngleChanged: redraw()
                    onStemLengthChanged: redraw()
                    onPaint: {
                        const ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        RoseVine.drawFlower(ctx, width / 2, height / 2, stemAngle, stemLength,
                                            node.index, frame / 24, connected, pigments)
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    objectName: "connectionTelemetry"
                    radius: RaohaneTheme.radius
                    color: RaohaneTheme.backgroundElevated
                    border.color: pick.containsMouse || node.activeFocus ? root.radioInk : RaohaneTheme.borderFaint
                    MouseArea {
                        id: pick
                        anchors.fill: parent
                        enabled: node.selectable
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        property var pressedEntry: null
                        onPressed: pressedEntry = node.entry
                        onCanceled: pressedEntry = null
                        // A scan can reorder the cards between press and release.
                        onClicked: if (node.entry === pressedEntry) node.choose()
                    }
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 6
                        spacing: 5
                        RaohaneIcon { text: node.glyph; iconSize: 15; color: root.radioInk }
                        Text {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            text: node.title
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
            visible: root.searching
            width: core.width
            height: width
            radius: width / 2
            color: "transparent"
            border.color: root.radioInk
            property real phase: 0
            scale: 1 + phase * (root.stacked ? 0.18 : 0.32)
            opacity: 0.7 * (1 - phase)
            NumberAnimation on phase {
                running: root.searching
                loops: Animation.Infinite
                from: 0
                to: 1
                duration: 1450
            }
        }

        Rectangle {
            anchors.centerIn: core
            z: 2
            width: core.width + (root.stacked ? 10 : 24)
            height: width
            radius: width / 2
            color: root.connected ? RaohaneTheme.accentSoft : "transparent"
            border.color: root.connected ? RaohaneTheme.accentBorder : RaohaneTheme.borderFaint
            opacity: 0.58
        }

        Rectangle {
            anchors.centerIn: parent
            width: root.stacked ? 100 : root.roomy ? Math.min(164, field.width * 0.28) : 126
            z: 3
            id: core
            objectName: "connectionCore"
            anchors.verticalCenterOffset: field.centerY - field.height / 2
            height: width
            radius: width / 2
            border.color: RaohaneTheme.borderFaint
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
                    text: root.connected ? qsTr("Connected")
                        : !root.radioPowerOn ? qsTr("Off")
                        : root.scanning ? qsTr("Scanning…") : qsTr("Not connected")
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
        width: Math.min(Math.max(0, parent.width - (root.showRadioPower ? 90 : 0)), 290)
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
                activeColor: root.radioInk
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

    RaohaneIconButton {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        visible: root.showRadioPower
        icon: "power_settings_new"
        buttonSize: 36
        iconSize: 17
        enabled: root.radioPowerAvailable
        emphasized: root.radioPowerOn
        Accessible.role: Accessible.CheckBox
        Accessible.name: qsTr("Power")
        Accessible.checked: root.radioPowerOn
        Accessible.onPressAction: { if (enabled) root.powerRequested() }
        onClicked: root.powerRequested()
    }

}
