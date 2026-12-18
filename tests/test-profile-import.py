"""Upgrade a managed fixture without altering custom profiles or newer settings."""
import json
from pathlib import Path
import runpy
import tempfile

api = runpy.run_path(str(Path(__file__).resolve().parents[1] / "scripts" / "import-shell-profile.py"))
with tempfile.TemporaryDirectory() as tmp:
    home = Path(tmp)
    config, state = home / "config", home / "state"
    old = config / "retired"
    target = config / "valora"
    runtime = config / "quickshell/retired"
    module = runtime / "modules/retired"
    units = config / "systemd/user"
    oldstate = state / "quickshell/retired"
    for folder in (old, target, units, module, oldstate):
        folder.mkdir(parents=True)
    data = {"themePreset": "retired-dark", "wallpaper": str(runtime / "assets/background.jpg"),
            "files": ["/home/user/retired.png"]}
    (old / "native.json").write_text(json.dumps(data))
    (old / "language").write_text("en_US")
    (target / "language").write_text("ru_RU")
    (oldstate / "startup-v1.state").write_text("seen")
    (module / "RetiredDesktopVelaWidget.qml").touch()
    assert not api["managed_profile"](config, home)
    (units / "retired.service").write_text(f"ExecStart={home}/.local/bin/retired run\n")
    profile = api["managed_profile"](config, home)
    assert profile == "retired"
    api["migrate"](config, state, profile)
    migrated = json.loads((target / "native.json").read_text())
    assert migrated["themePreset"] == "valora-dark"
    assert migrated["wallpaper"] == str(config / "quickshell/valora/assets/background.jpg")
    assert migrated["files"] == data["files"]
    assert (target / "language").read_text() == "ru_RU"
    assert (state / "quickshell/valora/startup-v1.state").read_text() == "seen"
    assert json.loads((old / "native.json").read_text()) == data
    (target / "native.json").write_text("{}")
    api["migrate"](config, state, profile)
    assert (target / "native.json").read_text() == "{}"
with tempfile.TemporaryDirectory() as tmp:
    home = Path(tmp)
    config, state = home / "config", home / "state"
    old = config / "raohane"
    module = config / "quickshell/raohane/modules/raohane"
    unit = config / "systemd/user/raohane.service"
    for folder in (old, module, unit.parent):
        folder.mkdir(parents=True)
    (old / "native.json").write_text('{"schemaVersion": 18, "language": "ru"}')
    (module / "RaohaneDesktopWidgetHost.qml").touch()
    start = f"ExecStart={home}/.local/bin/raohane run\n"
    unit.write_text("Description=Custom user service\n" + start)
    assert not api["managed_profile"](config, home)
    unit.write_text("Description=Raohane shell for Hyprland\n" + start)
    assert api["managed_profile"](config, home) == "raohane"
    api["migrate"](config, state, "raohane")
    assert (config / "valora/native.json").is_file()
    assert (old / "native.json").is_file()
print("Valora profile migration passed")
