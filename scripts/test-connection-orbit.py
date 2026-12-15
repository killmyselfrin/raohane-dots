"""Render and exercise the real connection map with fake radio data in Qt 6."""

import os
from pathlib import Path
import runpy
import shutil
import subprocess
import tempfile

CHECK = """
import QtQuick
import qs.modules.raohane.services

Window {
    id: win
    width: 660
    height: 360
    visible: true

    RaohaneConnectionMap {
        id: map
        width: 300
        height: implicitHeight
        wifi: true
    }

    RaohaneDevicePicker {
        id: picker
        width: 600
        height: implicitHeight
        standalone: true
        visible: false
    }

    RaohaneDevicePicker {
        id: coldPicker
        mode: "wifi"
        standalone: true
        visible: false
    }

    function check(ok, label) {
        if (!ok) {
            probe.stop()
            console.error(label)
            Qt.exit(1)
            throw Error(label)
        }
    }

    function items(parent, name) {
        let result = parent.objectName === name ? [parent] : []
        for (const child of parent.children)
            result = result.concat(win.items(child, name))
        return result
    }

    function box(item) {
        const origin = item.mapToItem(map, 0, 0)
        return Qt.rect(origin.x, origin.y, item.width, item.height)
    }

    function overlaps(a, b) {
        return a.x < b.x + b.width && b.x < a.x + a.width
            && a.y < b.y + b.height && b.y < a.y + a.height
    }

    function geometry() {
        const core = box(items(map, "connectionCore")[0])
        const cards = items(map, "connectionTelemetry").map(box)
        check(cards.length === 4, "four telemetry cards")
        for (let i = 0; i < cards.length; i++) {
            const c = cards[i]
            check(c.x >= 0 && c.y >= 0 && c.x + c.width <= map.width
                  && c.y + c.height <= map.height - 44, "clipped node at " + map.width)
            // Closest point of the rectangular card to the central circle.
            const cx = core.x + core.width / 2
            const cy = core.y + core.height / 2
            const dx = cx - Math.max(c.x, Math.min(cx, c.x + c.width))
            const dy = cy - Math.max(c.y, Math.min(cy, c.y + c.height))
            check(dx * dx + dy * dy >= core.width * core.width / 4, "node over core at " + map.width)
            for (let j = 0; j < i; j++)
                check(!overlaps(c, cards[j]), "nodes overlap at " + map.width)
        }
    }

    Component.onCompleted: {
        RaohaneState.setPrimaryOpen("controlCenter", true)
        RaohaneState.showRadioPicker("wifi", "DP-2", 48)
        win.check(RaohaneState.radioPanelOpen && !RaohaneState.controlCenterOpen
                  && RaohaneState.radioPanelOutput === "DP-2" && RaohaneState.radioPanelBarInset === 48,
                  "radio panel must replace Control Center and keep the bar output")
        RaohaneState.showRadioPicker("bluetooth", "DP-2", 48)
        win.check(RaohaneState.radioPanelOpen && RaohaneState.radioPanelMode === "bluetooth", "switch bar mode")
        RaohaneState.showRadioPicker("bluetooth", "DP-2", 48)
        win.check(!RaohaneState.radioPanelOpen, "same bar button must toggle the panel")
        RaohaneState.screenLocked = true
        RaohaneState.showRadioPicker("wifi", "DP-2", 48)
        win.check(!RaohaneState.radioPanelOpen, "radio panel must not open over lock")
        RaohaneState.screenLocked = false

        RaohaneNetwork.wifiIpv4 = "192.0.2.45"
        RaohaneNetwork.networkName = "Test Wi-Fi"
        RaohaneNetwork.wifiConnected = true
        RaohaneNetwork.availableNetworks = [
            { active: true, ssid: "Test Wi-Fi", frequency: "5180 MHz", secure: true, security: "WPA2" }
        ]
        RaohaneMotion.panelMotionEnabled = true
    }

    Timer {
        id: probe
        interval: 130
        repeat: true
        running: true
        property int step: 0
        property real phase: 0

        onTriggered: {
            if (step < 5)
                win.geometry()
            switch (step++) {
            case 0:
                win.check(map.bloomAnimating && win.items(map, "connectionVines").length === 1,
                          "connected visible map must animate")
                win.check(!coldPicker.entriesExpanded, "standalone list expanded during cold load")
                picker.mode = "wifi"
                win.check(!picker.entriesExpanded, "standalone list should start collapsed")
                picker.showEntries()
                win.check(picker.entriesExpanded, "network list did not open")
                picker.setRadioPower(false)
                win.check(!RaohaneNetwork.wifiEnabled, "radio power was not delegated")
                RaohaneBluetooth.enabled = true
                picker.mode = "bluetooth"
                win.check(!picker.entriesExpanded && picker.bluetoothScanStarted && RaohaneBluetooth.discovering,
                          "Bluetooth mode did not reset the list or acquire discovery")
                picker.interactionActive = false
                win.check(!RaohaneBluetooth.discovering, "exit animation held a discovery subscription")
                picker.interactionActive = true
                win.check(RaohaneBluetooth.discovering, "reopen must restart discovery")
                picker.mode = ""
                win.check(!RaohaneBluetooth.discovering, "closed picker retained discovery")
                phase = map.bloomProgress
                map.width = 240
                break
            case 1:
                win.check(map.bloomProgress !== phase, "rose opening must advance")
                RaohaneMotion.panelMotionEnabled = false
                map.width = 389
                break
            case 2:
                win.check(!map.bloomAnimating, "reduced motion or Gaming Mode should use static links")
                win.check(win.items(map, "connectionVines")[0].visible && map.bloomProgress === 1
                          && !map.swayRunning && win.items(map, "connectionBlossom").every(rose => rose.rotation === 0),
                          "reduced motion must show static artwork")
                phase = map.bloomProgress
                map.width = 390
                break
            case 3:
                win.check(map.bloomProgress === phase, "static mode still advances the bloom")
                map.roomy = true
                map.width = 620
                break
            case 4:
                map.visible = false
                RaohaneMotion.panelMotionEnabled = true
                break
            case 5:
                win.check(!map.bloomAnimating, "hidden map animates")
                map.visible = true
                RaohaneNetwork.wifiConnected = false
                break
            case 6:
                win.check(!map.bloomAnimating, "disconnected map animates")
                map.wifi = false
                RaohaneBluetooth.connected = true
                RaohaneBluetooth.firstConnectedName = "Test headset"
                break
            case 7:
                win.check(map.bloomAnimating && map.name === "Test headset", "Bluetooth did not switch modes")
                win.geometry()
                break
            case 13:
                win.check(!map.bloomAnimating && map.bloomProgress === 1 && map.swayRunning,
                          "the entrance must settle before the idle motion starts")
                phase = map.swayPhase
                break
            case 14:
                win.check(map.swayPhase > phase && win.items(map, "connectionBlossom").length === 4
                          && win.items(map, "connectionBlossom").some(rose => Math.abs(rose.rotation) > 0),
                          "open roses must sway after the entrance")
                map.visible = false
                win.check(!map.swayRunning && !map.bloomAnimating, "hidden panel must not animate")
                RaohaneBluetooth.connected = false
                RaohaneNetwork.availableNetworks = [{ssid: "Studio", secure: true, strength: 85}]
                RaohaneNetwork.wifiEnabled = true
                RaohaneNetwork.scanning = true
                picker.mode = "wifi"
                picker.visible = true
                break
            case 15: {
                const card = win.items(picker, "connectionTelemetry")[0].parent
                win.check(card.title === "Studio" && card.selectable, "Wi-Fi shortcut unavailable")
                card.choose()
                win.check(picker.entriesExpanded && picker.selectedWifi === "Studio",
                          "secured shortcut did not open the password form")
                picker.interactionActive = false
                win.check(!card.selectable, "closing picker still accepts shortcuts")
                picker.interactionActive = true
                RaohaneBluetooth.devices = [{name: "Headphones", state: 9}]
                picker.mode = "bluetooth"
                break
            }
            case 16: {
                const card = win.items(picker, "connectionTelemetry")[0].parent
                win.check(card.title === "Test device" && card.selectable, "Bluetooth shortcut unavailable")
                win.check(win.items(picker, "connectionTelemetry").filter(item => item.visible).length === 1,
                          "empty radio slots should stay hidden")
                card.choose()
                win.check(RaohaneBluetooth.chosen === "Headphones", "wrong Bluetooth shortcut")
                RaohaneBluetooth.connected = true
                win.check(!card.selectable, "connected telemetry remains interactive")
                probe.stop()
                console.log("connection orbit checks passed")
                Qt.quit()
                break
            }
            }
        }
    }
}
"""


def prepare_picker(folder):
    helpers = runpy.run_path(str(Path(__file__).with_name("test-control-radios.py")))
    helpers["prepare"](folder)
    source = Path(__file__).resolve().parents[1] / "modules" / "raohane"
    with (folder / "qmldir").open("a") as manifest:
        for name in ("RaohaneState", "RaohaneSurfaceRegistry"):
            shutil.copy(source / f"{name}.qml", folder)
            manifest.write(f"singleton {name} 1.0 {name}.qml\n")
    for name in ("RaohaneDevicePicker", "RaohaneSwitch"):
        shutil.copy(source / f"{name}.qml", folder)

    bluetooth_module = folder / "Quickshell/Bluetooth"
    helpers["singleton"](bluetooth_module, "BluetoothDeviceState",
                         "enum Status { Connecting, Disconnecting }")
    services = folder / "qs/modules/raohane/services"
    helpers["singleton"](services, "RaohaneAudio", """
        property var outputDevices: []
        property var inputDevices: []
        property bool devicesRefreshing: false
        property bool ready: false
        property bool microphoneReady: false
    """)
    extra = {
        services / "RaohaneNetwork.qml": """
            property bool scanning: false
            property string materialSymbol: "wifi"
            property string lastActionError: ""
            property string connectingSsid: ""
            function scanNetworks() {}
            function setWifiEnabled(value) { wifiEnabled = value }
            function signalIcon(value) { return "wifi" }
        """,
        services / "RaohaneBluetooth.qml": """
            property bool blocked: false
            property bool discovering: false
            function startDiscovery() { discovering = true }
            function stopDiscovery() { discovering = false }
            function setEnabled(value) { enabled = value }
            property string chosen: ""
            function toggleDevice(device) { chosen = device.name }
            function deviceLabel(device) { return "Test device" }
        """,
        folder / "RaohaneTheme.qml": """
            property color surfaceDeep: "#10131a"
            property color success: "#97daba"
            property int radiusHero: 20
            property int typeMicro: 9
            property int typeTiny: 8
        """,
        folder / "RaohaneMotion.qml": "property int standard: 0",
    }
    for path, declarations in extra.items():
        current = path.read_text().rstrip()
        path.write_text(current[:-1] + declarations + "\n}\n")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as directory:
        folder = Path(directory)
        prepare_picker(folder)
        (folder / "Check.qml").write_text(CHECK)
        env = dict(os.environ, QML_IMPORT_PATH=directory, QT_QPA_PLATFORM="offscreen",
                   QT_QUICK_BACKEND="software")
        result = subprocess.run([env.get("QML", "qml"), "Check.qml"], cwd=folder, env=env,
                                timeout=10, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        print(result.stdout, end="")
        if result.returncode or "connection orbit checks passed" not in result.stdout or "file:///" in result.stdout:
            raise SystemExit(1)
