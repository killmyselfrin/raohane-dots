"""Offscreen Qt 6 radio and Control Center layout test. Run with python3 scripts/test-control-radios.py."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

SOURCE = Path(__file__).resolve().parents[1] / "modules/raohane"
CHECK = """
import QtQuick
import qs.modules.raohane.services

Window {
    width: 1130
    height: 190
    visible: true

    RaohaneQuickControlTile {
        id: tile
        width: 210
        height: 64
        tileId: "network"
        RaohaneConnectionMap { id: diagram; width: 410; height: implicitHeight; wifi: true }
        RaohaneControlCenterHeader {
            id: header
            width: 260
            height: implicitHeight
            identityText: "long-profile-name @ desktop-workstation"
            timeText: "21:45"
            dateText: "Mon, 14 Dec"
        }
        property string picked: ""

        // Let Qt Quick Layouts polish each width before inspecting hit targets.
        Timer {
            interval: 80
            repeat: true
            running: true
            property int step: 0
            readonly property var widths: [260, 310, 460, 778, 780, 1120, 460]
            onTriggered: {
                const actions = header.children.find(child => child.children.some(
                    row => row.objectName === "controlCenterActions")).children.find(
                    row => row.objectName === "controlCenterActions")
                const search = actions.children.find(child => child.objectName === "controlCenterSearch")
                const layout = actions.children.find(child => child.objectName === "controlCenterLayout")
                const settings = actions.children.find(child => child.objectName === "controlCenterSettings")
                const power = actions.children.find(child => child.objectName === "controlCenterPower")
                tile.check(search.width >= 36, "search hit target")
                tile.check(search.x + search.width <= layout.x && layout.x + layout.width <= settings.x
                      && settings.x + settings.width <= power.x, "header actions overlap at " + header.width)
                const right = power.mapToItem(header, power.width, power.height)
                tile.check(right.x <= header.width && right.y <= header.height, "header clipping at " + header.width)
                const top = actions.mapToItem(header, 0, 0)
                tile.check(header.width < 780 ? top.y >= 38 : top.y < 38, "action row reflow at " + header.width)
                step += 1
                if (step < widths.length)
                    header.width = widths[step]
                else {
                    console.log("radio and header checks passed")
                    Qt.quit()
                }
            }
        }
        onPickerRequested: mode => picked = mode

        function check(ok, label) {
            if (!ok) {
                console.error(label)
                Qt.exit(1)
                throw Error(label)
            }
        }

        Component.onCompleted: {
            check(!filled && currentIcon === "signal_wifi_off", "Wi-Fi off with Ethernet")
            triggerPrimary()
            check(filled && !picked && ink == RaohaneTheme.onAccent, "Wi-Fi power")
            openPicker()
            check(picked === "wifi" && RaohaneNetwork.wifiEnabled, "Wi-Fi details")
            RaohaneNetwork.wifiBusy = true
            triggerPrimary()
            check(RaohaneNetwork.wifiEnabled, "duplicate request")
            RaohaneNetwork.wifiBusy = false
            RaohaneNetwork.wifiToggleError = "failed"
            check(!filled && tileError, "error styling")
            tileId = "bluetooth"
            triggerPrimary()
            check(filled && picked === "wifi" && ink == RaohaneTheme.onAccentSecondary, "Bluetooth power")
            openPicker()
            check(picked === "bluetooth" && RaohaneBluetooth.enabled, "Bluetooth details")
            RaohaneBluetooth.available = false
            triggerPrimary()
            check(!enabled && !filled && RaohaneBluetooth.enabled, "missing adapter")
            RaohaneNetwork.networkName = "office"
            RaohaneNetwork.wifiConnected = true
            RaohaneNetwork.availableNetworks = [
                {active: true, ssid: "old", frequency: "2412 MHz"},
                {active: true, ssid: "office", frequency: "5180 MHz", secure: true, security: "WPA2"}
            ]
            check(diagram.accessPoint.frequency === "5180 MHz", "only current SSID")
            RaohaneNetwork.wifiConnected = false
            check(!diagram.accessPoint, "clear stale AP")
            diagram.wifi = false
            diagram.width = 300
            check(diagram.stacked && diagram.battery === "—", "missing battery")
            RaohaneBluetooth.available = true
            RaohaneBluetooth.connected = true
            RaohaneBluetooth.firstConnectedDevice = {batteryAvailable: true, battery: 0.74, address: "01:02"}
            check(diagram.battery === "74%", "normalized battery")
            RaohaneBluetooth.firstConnectedDevice = {batteryAvailable: true, battery: 58, address: "01:02"}
            check(diagram.battery === "58%", "percent battery")
        }
    }
}
"""


def singleton(folder, name, body):
    folder.mkdir(parents=True, exist_ok=True)
    (folder / f"{name}.qml").write_text(
        "pragma Singleton\nimport QtQuick\nQtObject {\n" + body + "\n}\n"
    )
    with (folder / "qmldir").open("a") as manifest:
        manifest.write(f"singleton {name} 1.0 {name}.qml\n")


def prepare(folder):
    for name in ("QuickControlTile", "ConnectionMap", "Surface", "IconButton", "Icon", "QuickControlRegistry", "ControlCenterHeader"):
        shutil.copy(SOURCE / f"Raohane{name}.qml", folder)
    shutil.copy(SOURCE / "RaohaneRoseVine.js", folder)
    (folder / "qmldir").write_text("singleton RaohaneQuickControlRegistry 1.0 RaohaneQuickControlRegistry.qml\n")
    services = folder / "qs/modules/raohane/services"
    singleton(services.parent / "config", "RaohaneConfig", "")
    singleton(services, "RaohanePerformance", "property bool gameModeActive: false")
    singleton(services, "RaohaneNetwork", """
        property string networkName: ""
        property int networkStrength: 82
        property var availableNetworks: []
        property bool ethernet: true
        property bool wifiEnabled: false
        property bool wifiConnected: false
        property bool wifiBusy: false
        property string wifiToggleError: ""
        property string wifiStatus: "disconnected"
        function toggleWifi() { wifiEnabled = !wifiEnabled }
    """)
    singleton(services, "RaohaneBluetooth", """
        property var devices: []
        property int connectedCount: 0
        property var firstConnectedDevice: null
        property bool available: true
        property bool enabled: false
        property bool connected: false
        property bool busy: false
        property string firstConnectedName: ""
        property string lastError: ""
        function toggle() { enabled = !enabled }
    """)
    singleton(folder, "RaohaneMotion", """
        property bool transformMotionEnabled: false
        property bool panelMotionEnabled: false
        property bool panelTransformEnabled: panelMotionEnabled
        property int panelEnterDuration: 220
        property int micro: 0
        property int easeStandard: 0
        property int easeEmphasized: 0
        property real disabledOpacity: 0.6
    """)
    colors = ("accent accentSecondary accentSoft accentBorder border borderStrong borderFaint "
              "critical highlight surface surfaceSubtle surfaceRaised surfacePressed surfaceHover "
              "surfaceContainerHigh backgroundElevated text textMuted textFaint")
    sizes = "typeClock typeCaption radiusSmall radius radiusLarge spacing spacingSmall spacingTiny typeLabel typeBody typeTitle typeDisplay"
    singleton(folder, "RaohaneTheme", """
        property bool sheenEnabled: false
        readonly property color onAccent: Qt.rgba(0,0,0,1)
        readonly property color onAccentSecondary: Qt.rgba(1,1,1,1)
    """ + "\n".join(f'property color {key}: "gray"' for key in colors.split())
        + "\n" + "\n".join(f"property int {key}: 10" for key in sizes.split()))
    (folder / "Check.qml").write_text(CHECK)


def run(folder):
    prepare(folder)
    env = dict(os.environ, QML_IMPORT_PATH=str(folder), QT_QPA_PLATFORM="offscreen",
               QT_QUICK_BACKEND="software")
    result = subprocess.run([env.get("QML", "qml"), "Check.qml"], cwd=folder, env=env,
                            timeout=10, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    print(result.stdout, end="")
    if result.returncode or "radio and header checks passed" not in result.stdout or "file:///" in result.stdout:
        raise SystemExit(1)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as directory:
        run(Path(directory))
