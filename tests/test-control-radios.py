"""Offscreen Qt 6 radio and Control Center layout test. Run with python3 tests/test-control-radios.py."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

SOURCE = Path(__file__).resolve().parents[1] / "modules/valora"
CHECK = r"""
import "NetworkSnapshot.js" as Snapshot
import QtQuick
import qs.modules.valora.services

Window {
    width: 1130
    height: 190
    visible: true

    ValoraQuickControlTile {
        id: tile
        width: 210
        height: 64
        tileId: "network"
        ValoraConnectionMap { id: diagram; width: 410; height: implicitHeight; wifi: true }
        ValoraControlCenterHeader {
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
            readonly property var widths: [260, 310, 460, 778, 780, 1120, 460, 480, 340, 310]
            onTriggered: {
                const actions = header.children.find(child => child.children.some(
                    row => row.objectName === "controlCenterActions")).children.find(
                    row => row.objectName === "controlCenterActions")
                const search = actions.children.find(child => child.objectName === "controlCenterSearch")
                const layout = actions.children.find(child => child.objectName === "controlCenterLayout")
                const settings = actions.children.find(child => child.objectName === "controlCenterSettings")
                const power = actions.children.find(child => child.objectName === "controlCenterPower")
                tile.check(!power, "duplicate power action in header")
                tile.check(search.width >= 36, "search hit target")
                tile.check(search.x + search.width <= layout.x && layout.x + layout.width <= settings.x, "header actions overlap at " + header.width)
                const right = settings.mapToItem(header, settings.width, settings.height)
                tile.check(right.x <= header.width && right.y <= header.height, "header clipping at " + header.width)
                const top = actions.mapToItem(header, 0, 0)
                tile.check(header.width < 780 && !(header.drawer && header.width >= 340) ? top.y >= 38 : top.y < 38, "action row reflow at " + header.width)
                step += 1
                header.drawer = step >= 7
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
            check(filled && !picked && ink == ValoraTheme.onAccent, "Wi-Fi power")
            openPicker()
            check(picked === "wifi" && ValoraNetwork.wifiEnabled, "Wi-Fi details")
            ValoraNetwork.wifiBusy = true
            triggerPrimary()
            check(ValoraNetwork.wifiEnabled, "duplicate request")
            ValoraNetwork.wifiBusy = false
            ValoraNetwork.wifiToggleError = "failed"
            check(!filled && tileError, "error styling")
            tileId = "bluetooth"
            triggerPrimary()
            check(filled && picked === "wifi" && ink == ValoraTheme.onAccentSecondary, "Bluetooth power")
            openPicker()
            check(picked === "bluetooth" && ValoraBluetooth.enabled, "Bluetooth details")
            iconOnly = true
            picked = ""
            triggerPrimary()
            check(picked === "bluetooth" && ValoraBluetooth.enabled, "drawer Bluetooth picker")
            triggerSecondary()
            check(!ValoraBluetooth.enabled, "drawer Bluetooth toggle")
            triggerSecondary()
            tileId = "network"
            triggerPrimary()
            check(picked === "wifi" && ValoraNetwork.wifiEnabled, "drawer Wi-Fi picker")
            tileId = "bluetooth"
            ValoraBluetooth.available = false
            triggerPrimary()
            check(!enabled && !filled && ValoraBluetooth.enabled, "missing adapter")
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
            ValoraNetwork.wifiIpv4 = state.active.ip
            ValoraNetwork.networkName = "office"
            ValoraNetwork.wifiConnected = true
            ValoraNetwork.availableNetworks = [
                {active: true, ssid: "old", frequency: "2412 MHz"},
                {active: true, ssid: "office", frequency: "5180 MHz", secure: true, security: "WPA2"}
            ]
            check(diagram.address === "192.168.3.230", "address on map")
            check(diagram.accessPoint.frequency === "5180 MHz", "only current SSID")
            ValoraNetwork.wifiConnected = false
            check(diagram.address === "—" && !diagram.accessPoint, "clear stale AP")
            diagram.wifi = false
            diagram.width = 300
            check(diagram.stacked && diagram.battery === "—", "missing battery")
            ValoraBluetooth.available = true
            ValoraBluetooth.connected = true
            ValoraBluetooth.firstConnectedDevice = {batteryAvailable: true, battery: 0.74, address: "01:02"}
            check(diagram.battery === "74%", "normalized battery")
            ValoraBluetooth.firstConnectedDevice = {batteryAvailable: true, battery: 58, address: "01:02"}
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
        shutil.copy(SOURCE / f"Valora{name}.qml", folder)
    shutil.copy(SOURCE / "ValoraRoseVine.js", folder)
    shutil.copy(SOURCE / "services/NetworkSnapshot.js", folder)
    (folder / "qmldir").write_text("singleton ValoraQuickControlRegistry 1.0 ValoraQuickControlRegistry.qml\n")
    services = folder / "qs/modules/valora/services"
    singleton(services.parent / "config", "ValoraConfig", "")
    singleton(services, "ValoraPerformance", "property bool gameModeActive: false")
    singleton(services, "ValoraNetwork", """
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
    singleton(services, "ValoraBluetooth", """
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
    singleton(folder, "ValoraMotion", """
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
              "critical highlight surface surfaceDeep surfaceSubtle surfaceRaised surfacePressed surfaceHover "
              "surfaceContainerHigh backgroundElevated text textMuted textFaint")
    sizes = "typeClock typeCaption radiusSmall radius radiusLarge spacing spacingSmall spacingTiny typeLabel typeBody typeTitle typeDisplay"
    singleton(folder, "ValoraTheme", """
        property string interfaceFont: "Sans Serif"
        property bool sheenEnabled: false
        property bool mattePreset: true
        readonly property color onAccent: Qt.rgba(0,0,0,1)
        readonly property color onAccentSecondary: Qt.rgba(1,1,1,1)
    """ + "\n".join(f'property color {key}: "gray"' for key in colors.split())
        + "\n" + "\n".join(f"property int {key}: 10" for key in sizes.split()))
    (folder / "Check.qml").write_text(CHECK)


def run(folder):
    icons = folder / "assets/icons"
    icons.mkdir(parents=True)
    shutil.copy(SOURCE.parents[1] / "assets/icons/valora.svg", icons)
    folder = folder / "modules/valora"
    folder.mkdir(parents=True)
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
