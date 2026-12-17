"""Find a managed predecessor desktop profile and import only missing user settings."""
import json
import os
from pathlib import Path
import re
import shutil
import sys


def managed_profile(config, home):
    candidates = []
    for runtime in (config / "quickshell").glob("*"):
        name = runtime.name
        if name == "valora" or not re.fullmatch(r"[a-z][a-z0-9_-]+", name):
            continue
        module = runtime / "modules" / name
        unit = config / "systemd/user" / (name + ".service")
        if not (unit.is_file() and (config / name / "native.json").is_file()):
            continue
        if runtime.is_symlink() or unit.is_symlink():
            continue
        unit_lines = unit.read_text().splitlines()
        if f"ExecStart={home}/.local/bin/{name} run" not in unit_lines:
            continue
        vela_widget = module / (name.capitalize() + "DesktopVelaWidget.qml")
        # Older releases predate the Vela widget. Require the exact generated
        # service identity and runtime marker before retiring that integration.
        legacy_release = (
            name == "raohane"
            and "Description=Raohane shell for Hyprland" in unit_lines
            and (module / "RaohaneDesktopWidgetHost.qml").is_file()
        )
        if vela_widget.is_file() or legacy_release:
            candidates.append(name)
    if len(candidates) > 1:
        sys.exit("Multiple earlier shell profiles found. Select the profile manually before installing.")
    return candidates[0] if candidates else ""


def migrate(config, state, old):
    previous = config / "quickshell" / old
    current = previous.with_name("valora")

    def rewrite(value):
        if isinstance(value, dict):
            return {k: rewrite(v) for k, v in value.items()}
        if isinstance(value, list):
            return [rewrite(v) for v in value]
        if isinstance(value, str):
            if value == old + "-dark":
                return "valora-dark"
            if value.startswith(str(previous / "assets") + "/"):
                return str(current / Path(value).relative_to(previous))
        return value

    for base, files in [(config, ("native.json", "monitors.json", "themes.json", "language", "autostart.conf")),
                        (state / "quickshell", ("scenes.json", "welcome-v2.state", "startup-v1.state"))]:
        for filename in files:
            src = base / old / filename
            dest = base / "valora" / filename
            if not src.is_file() or src.is_symlink() or dest.exists() or dest.is_symlink():
                continue
            dest.parent.mkdir(parents=True, exist_ok=True)
            if filename.endswith(".json"):
                data = rewrite(json.loads(src.read_text()))
                with dest.open("x") as out:
                    json.dump(data, out, ensure_ascii=False, indent=2)
                    out.write("\n")
                shutil.copymode(src, dest)
            else:
                shutil.copy2(src, dest)


if __name__ == "__main__":
    home = Path.home()
    config = Path(sys.argv[1])
    old = managed_profile(config, home)
    if old:
        migrate(config, Path(os.getenv("XDG_STATE_HOME") or home / ".local/state"), old)
        print(old)
