"""Offline checks for weather requests and the lifetime of focus statistics."""
from pathlib import Path
import runpy
import tempfile

from PySide6.QtCore import QCoreApplication, QUrl
from PySide6.QtQml import QQmlEngine, QQmlComponent

tests = Path(__file__).resolve().parent
scripts = tests.parent / "scripts"
forecast = runpy.run_path(str(scripts / "current-weather.py"))["forecast"]
calls = []


def mock_fetch(url, **params):
    calls.append((url, params))
    if len(calls) == 1:
        return {"results": [{"name": "Example", "latitude": 10, "longitude": 5}]}
    return {"current": {"temperature_2m": -3.2}}


forecast.__globals__["fetch"] = mock_fetch
assert forecast("Example") == {"city": "Example", "celsius": -3.2}
assert calls[0][1] == {"name": "Example", "count": 1}
assert calls[1][1] == {"latitude": 10, "longitude": 5, "current": "temperature_2m"}

def detailed_fetch(url, **params):
    if "name" in params:
        return {"results": [{"name": "Example", "latitude": 10, "longitude": 5}]}
    assert params["timezone"] == "auto" and params["forecast_days"] == 5
    assert "sunrise" in params["daily"] and "weather_code" in params["hourly"]
    return {"current": {"temperature_2m": 0}, "daily": {"time": ["2026-03-01"]},
            "hourly": {"temperature_2m": [-2]}, "utc_offset_seconds": 10800}


forecast.__globals__["fetch"] = detailed_fetch
details = forecast("Example", detailed=True)
assert details["offset"] == 10800 and details["hourly"]["temperature_2m"] == [-2]
assert details["daily"]["time"] == ["2026-03-01"]

sync = runpy.run_path(str(scripts / "hyprland-sync.py"))
keys = sync["keybinds_from"]({})
assert keys["calendar"] == "SUPER + S"
for mode in ("legacy", "lua"):
    assert sum("quickshell:calendarToggle" in line for line in sync[mode + "_bind_lines"](keys)) == 1

app = QCoreApplication([])
engine = QQmlEngine()
with tempfile.TemporaryDirectory() as tmp:
    folder = Path(tmp)
    helpers = runpy.run_path(str(tests / "test-control-radios.py"))
    config = folder / "qs/modules/valora/config"
    helpers["singleton"](config, "ValoraConfig", "property bool trackFocusTime: false")
    helpers["singleton"](config, "ValoraScenes", 'property string activeAppId: "demo"')
    engine.addImportPath(tmp)
    source = (helpers["SOURCE"] / "services/ValoraFocusTime.qml").read_text()
    source = source.replace("pragma Singleton", "").replace("import Quickshell", "")
    source = source.replace("Singleton {", "QtObject {").replace("Timer {", "property Timer ticker: Timer {")
    source = source.rstrip()[:-1] + """
    function probe(): bool {
        if (foreground || ranking.length) return false
        ValoraConfig.trackFocusTime = true
        since = Date.now() - 40000
        locked = true
        if (foreground || ranking[0] !== "app:demo" || totals["app:demo"] < 40000) return false
        const elapsed = totals["app:demo"]
        since = Date.now() - 60000
        locked = false
        if (totals["app:demo"] !== elapsed) return false
        ValoraConfig.trackFocusTime = false
        return !foreground && !ranking.length
    }
}"""
    component = QQmlComponent(engine)
    component.setData(source.encode(), QUrl.fromLocalFile(str(folder / "Probe.qml")))
    assert component.isReady(), component.errors()
    probe = component.create()
    assert probe.probe()
print("Weather and focus policies passed")
