#!/usr/bin/env bash
# Integration check for Quickshell's real file watcher. Never launch Hyprland sync.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
export XDG_CONFIG_HOME="$work/config" XDG_STATE_HOME="$work/state" XDG_CACHE_HOME="$work/cache"
export XDG_RUNTIME_DIR="$work/run" QT_QPA_PLATFORM=offscreen
mkdir -p "$work/modules/valora" "$work/scripts" "$XDG_CONFIG_HOME/valora"
mkdir -m 700 "$XDG_RUNTIME_DIR"
cp -r modules/valora/config "$work/modules/valora/"
cp defaults/native.json "$XDG_CONFIG_HOME/valora/native.json"
touch "$work/scripts/hyprland-sync.py"
cat > "$work/shell.qml" <<'QML'
import QtQuick
import Quickshell
import qs.modules.valora.config

ShellRoot {
    id: check
    readonly property string lastPath: "/tmp/Лето %20 #1?.jpg"
    property int step: 0

    Timer {
        interval: 170
        running: ValoraConfig.ready
        repeat: true
        onTriggered: {
            ++check.step
            if (check.step === 1)
                ValoraConfig.wallpaperPath = "/tmp/first.jpg"
            if (check.step === 2)
                ValoraConfig.wallpaperPath = check.lastPath
            if (check.step === 6) {
                const url = ValoraPaths.fileUrl(check.lastPath)
                if (ValoraConfig.wallpaperPath === check.lastPath
                        && ValoraPaths.cleanPath(url) === check.lastPath
                        && url.endsWith("%20%2520%20%231%3F.jpg"))
                    console.log("PERSISTENCE_OK")
                Qt.quit()
            }
        }
    }
}
QML
timeout 15 quickshell -p "$work/shell.qml" >"$work/log" 2>&1 || { cat "$work/log"; exit 1; }
grep -q PERSISTENCE_OK "$work/log" || { cat "$work/log"; exit 1; }
python3 - "$XDG_CONFIG_HOME/valora/native.json" <<'PY'
import json
import sys
from pathlib import Path
assert json.loads(Path(sys.argv[1]).read_text())["wallpaper"]["path"] == "/tmp/Лето %20 #1?.jpg"
print("Config watcher preserves rapid edits and literal filename characters")
PY
