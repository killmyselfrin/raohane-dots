"""Offscreen Qt test for the system panel frame and shared placement contract."""

import os
from pathlib import Path
import runpy
import shutil
import subprocess
import tempfile

CHECK = """
import QtQuick
import qs.modules.raohane.services
import "RaohanePanelPlacement.js" as Placement

Window {
    id: win
    visible: true
    width: 720
    height: 600
    color: "#415260"

    RaohanePanelChrome {
        id: frame
        anchors.fill: parent
    }

    function check(ok, label) {
        if (!ok) {
            probe.stop()
            console.error(label)
            Qt.exit(1)
            throw Error(label)
        }
    }

    Timer {
        id: probe
        interval: 100
        running: true
        repeat: true
        property int step: 0

        onTriggered: {
            if (step++ === 0) {
                const top = Placement.systemPanel(1920, 1080, false, false, false, 40, 0)
                const bottom = Placement.systemPanel(1280, 720, false, false, true, 40, 44)
                const left = Placement.systemPanel(800, 600, true, false, false, 40, 0)
                const right = Placement.systemPanel(600, 800, true, true, false, 40, 55)
                const tiny = Placement.systemPanel(160, 96, false, false, true, 40, 900)
                win.check(top.right && !top.bottom && top.enterX === 0 && top.enterY < 0
                          && top.topMargin === top.rightMargin, "top placement and entry vector")
                win.check(bottom.bottom && bottom.enterY > 0 && bottom.bottomMargin === 56
                          && bottom.topMargin === 12, "bottom bar inset must follow the bar")
                win.check(!left.right && left.enterX < 0 && left.enterY === 0 && left.width <= 718,
                          "left bar must reserve horizontal room")
                win.check(right.right && right.enterX > 0 && right.rightMargin === 67
                          && right.leftMargin === 12, "right bar inset and entry vector")
                win.check(tiny.height > 0 && tiny.height < 96 && tiny.width > 0 && tiny.bottomMargin === 12,
                          "extreme small screen must remain bounded")
                win.check(frame.color.a < 1 && !frame.opaqueFallback, "normal translucent material")
                RaohanePerformance.gameModeActive = true
            } else {
                win.check(frame.opaqueFallback && frame.color.a === 1,
                          "gaming mode must use a fully opaque frame")
                probe.stop()
                console.log("system panel checks passed")
                Qt.quit()
            }
        }
    }
}
"""


def prepare_chrome(folder):
    source = Path(__file__).resolve().parents[1] / "modules" / "raohane"
    for filename in ("RaohanePanelChrome.qml", "RaohanePanelPlacement.js"):
        shutil.copy(source / filename, folder)
    theme = folder / "RaohaneTheme.qml"
    current_theme = theme.read_text().rstrip()
    current_theme = current_theme.replace('property color surface: "gray"', 'property color surface: "#d2191d28"')
    if "property int radiusHero:" not in current_theme:
        current_theme = current_theme[:-1] + "property int radiusHero: 20\n}"
    if "property color background:" not in current_theme:
        current_theme = current_theme[:-1] + 'property color background: "#10131a"\n}'
    theme.write_text(current_theme + "\n")


if __name__ == "__main__":
    prepare = runpy.run_path(str(Path(__file__).with_name("test-control-radios.py")))["prepare"]
    with tempfile.TemporaryDirectory() as directory:
        folder = Path(directory)
        prepare(folder)
        prepare_chrome(folder)
        (folder / "Check.qml").write_text(CHECK)
        env = dict(os.environ, QML_IMPORT_PATH=directory, QT_QPA_PLATFORM="offscreen",
                   QT_QUICK_BACKEND="software")
        result = subprocess.run([env.get("QML", "qml"), "Check.qml"], cwd=folder, env=env,
                                timeout=10, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        print(result.stdout, end="")
        if result.returncode or "system panel checks passed" not in result.stdout or "file:///" in result.stdout:
            raise SystemExit(1)
