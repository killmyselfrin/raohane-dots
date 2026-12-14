"""Offscreen Qt 6 radio test. Run with python3 scripts/test-control-radios.py."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

SOURCE = Path(__file__).resolve().parents[1] / "modules/raohane"
CHECK = r"""
import "NetworkSnapshot.js" as Snapshot
import QtQuick
import qs.modules.raohane.services

RaohaneQuickControlTile {
    width: 210
    height: 64
    tileId: "network"
    RaohaneConnectionMap { id: diagram; width: 410; height: implicitHeight; wifi: true }
    property string picked: ""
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
        const wired = "GENERAL.DEVICE:eth0\nGENERAL.TYPE:ethernet\nGENERAL.STATE:100 (connected)\nIP4.ADDRESS[1]:10.0.0.1/24\n"
        const wifi = "GENERAL.DEVICE:wlan0\nGENERAL.TYPE:wifi\nGENERAL.STATE:100 (connected)\nGENERAL.CONNECTION:work\\:1\n"
        const addresses = "IP4.ADDRESS[1]:192.168.3.230/24\nIP4.ADDRESS[2]:10.1.1.2/8\n"
        const state = Snapshot.devices(wired + wifi + addresses)
        check(state.wired && state.active.name === "work:1" && state.active.ip === "192.168.3.230", "Wi-Fi primary address")
        check(!Snapshot.devices(wifi + wired).active.ip, "IPv6 only Wi-Fi")
        const pending = Snapshot.devices(wifi.replace("100 (connected)", "70 (connecting)") + addresses)
        check(pending.connecting && !pending.active, "pending address")
        check(!Snapshot.devices(wired).active, "wired only")
        const radios = Snapshot.activeRadios("no:98:wlan0:ignored\nyes:75:wlan1:home\nyes:46:wlan0:office\\:guest")
        const active = radios.find(ap => ap.device === state.active.device)
        check(radios.length === 2 && active.ssid === "office:guest" && active.strength === 46, "adapter match")
        RaohaneNetwork.wifiIpv4 = state.active.ip
        RaohaneNetwork.networkName = "office"
        RaohaneNetwork.wifiConnected = true
        RaohaneNetwork.availableNetworks = [
            {active: true, ssid: "old", frequency: "2412 MHz"},
            {active: true, ssid: "office", frequency: "5180 MHz", secure: true, security: "WPA2"}
        ]
        check(diagram.address === "192.168.3.230", "address on map")
        check(diagram.accessPoint.frequency === "5180 MHz", "only current SSID")
        RaohaneNetwork.wifiConnected = false
        check(diagram.address === "—" && !diagram.accessPoint, "clear stale AP")
        diagram.wifi = false
        diagram.width = 300
        check(diagram.stacked && diagram.battery === "—", "missing battery")
        RaohaneBluetooth.available = true
        RaohaneBluetooth.connected = true
        RaohaneBluetooth.firstConnectedDevice = {batteryAvailable: true, battery: 0.74, address: "01:02"}
        check(diagram.battery === "74%", "normalized battery")
        RaohaneBluetooth.firstConnectedDevice = {batteryAvailable: true, battery: 58, address: "01:02"}
        check(diagram.battery === "58%", "percent battery")
        console.log("radio checks passed")
        Qt.quit()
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


def run(folder):
    for name in ("QuickControlTile", "ConnectionMap", "Surface", "IconButton", "Icon", "QuickControlRegistry"):
        shutil.copy(SOURCE / f"Raohane{name}.qml", folder)
    shutil.copy(SOURCE / "services/NetworkSnapshot.js", folder)
    (folder / "qmldir").write_text("singleton RaohaneQuickControlRegistry 1.0 RaohaneQuickControlRegistry.qml\n")
    services = folder / "qs/modules/raohane/services"
    singleton(services.parent / "config", "RaohaneConfig", "")
    singleton(services, "RaohanePerformance", "property bool gameModeActive: false")
    singleton(services, "RaohaneNetwork", """
        property string wifiIpv4: ""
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
        property int micro: 0
        property int easeStandard: 0
        property int easeEmphasized: 0
        property real disabledOpacity: 0.6
    """)
    colors = ("accent accentSecondary accentSoft accentBorder border borderStrong borderFaint "
              "critical highlight surface surfaceSubtle surfaceRaised surfacePressed surfaceHover "
              "surfaceContainerHigh backgroundElevated text textMuted textFaint")
    sizes = "typeClock typeCaption radiusSmall radius radiusLarge spacing spacingSmall spacingTiny typeLabel typeBody"
    singleton(folder, "RaohaneTheme", """
        property bool sheenEnabled: false
        readonly property color onAccent: Qt.rgba(0,0,0,1)
        readonly property color onAccentSecondary: Qt.rgba(1,1,1,1)
    """ + "\n".join(f'property color {key}: "gray"' for key in colors.split())
        + "\n" + "\n".join(f"property int {key}: 10" for key in sizes.split()))
    (folder / "Check.qml").write_text(CHECK)
    env = dict(os.environ, QML_IMPORT_PATH=str(folder), QT_QPA_PLATFORM="offscreen",
               QT_QUICK_BACKEND="software")
    result = subprocess.run([env.get("QML", "qml"), "Check.qml"], cwd=folder, env=env,
                            timeout=10, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    print(result.stdout, end="")
    if result.returncode or "radio checks passed" not in result.stdout or "file:///" in result.stdout:
        raise SystemExit(1)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as directory:
        run(Path(directory))
