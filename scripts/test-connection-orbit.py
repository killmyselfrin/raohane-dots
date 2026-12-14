"""Render and exercise the real connection map with fake radio data in Qt 6."""

import os
from pathlib import Path
import runpy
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
                win.check(map.signalsRunning && win.items(map, "connectionSignal").length === 4,
                          "connected visible map must animate")
                phase = map.signalPhase
                map.width = 240
                break
            case 1:
                win.check(map.signalPhase !== phase, "signal phase must advance")
                RaohaneMotion.panelMotionEnabled = false
                map.width = 389
                break
            case 2:
                win.check(!map.signalsRunning, "reduced motion or Gaming Mode should use static links")
                phase = map.signalPhase
                map.width = 390
                break
            case 3:
                win.check(map.signalPhase === phase, "static mode still advances the clock")
                map.width = 620
                break
            case 4:
                map.visible = false
                RaohaneMotion.panelMotionEnabled = true
                break
            case 5:
                win.check(!map.signalsRunning, "hidden map animates")
                map.visible = true
                RaohaneNetwork.wifiConnected = false
                break
            case 6:
                win.check(!map.signalsRunning, "disconnected map animates")
                map.wifi = false
                RaohaneBluetooth.connected = true
                RaohaneBluetooth.firstConnectedName = "Test headset"
                break
            case 7:
                win.check(map.signalsRunning && map.name === "Test headset", "Bluetooth did not switch modes")
                win.geometry()
                probe.stop()
                console.log("connection orbit checks passed")
                Qt.quit()
                break
            }
        }
    }
}
"""


if __name__ == "__main__":
    prepare = runpy.run_path(str(Path(__file__).with_name("test-control-radios.py")))["prepare"]
    with tempfile.TemporaryDirectory() as directory:
        folder = Path(directory)
        prepare(folder)
        (folder / "Check.qml").write_text(CHECK)
        env = dict(os.environ, QML_IMPORT_PATH=directory, QT_QPA_PLATFORM="offscreen",
                   QT_QUICK_BACKEND="software")
        result = subprocess.run([env.get("QML", "qml"), "Check.qml"], cwd=folder, env=env,
                                timeout=10, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        print(result.stdout, end="")
        if result.returncode or "connection orbit checks passed" not in result.stdout or "file:///" in result.stdout:
            raise SystemExit(1)
