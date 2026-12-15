"""Offscreen results viewport test: QML=/path/to/qml python3 scripts/test-launcher-results.py."""
import importlib.util
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

SCRIPTS = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("radio_fixture", SCRIPTS / "test-control-radios.py")
fixture = importlib.util.module_from_spec(spec)
spec.loader.exec_module(fixture)

CHECK = """
import QtQuick

Window {
    width: 400
    height: 330
    visible: true

    RaohaneLauncherResultsView {
        id: viewport
        width: 290
        height: 120
        results: Array.from({length: 8}, (_, i) => ({
            name: "Application " + i, iconType: "material",
            iconName: "apps", comment: "Description", verb: "Open"
        }))
    }

    RaohaneLauncherIdleContent {
        id: idle
        y: 120
        width: 290
        pinnedApps: Array.from({length: 6}, (_, i) => ({name: "App " + i}))
    }

    Timer {
        repeat: true
        running: true
        interval: 60
        property int step: 0
        property int narrowIdleHeight: 0

        function check(ok, label) {
            if (!ok) {
                console.error(label)
                Qt.exit(1)
                throw Error(label)
            }
        }

        onTriggered: {
            switch (step++) {
            case 0:
                narrowIdleHeight = idle.implicitHeight
                idle.width = 560
                check(viewport.clip && viewport.contentHeight > viewport.height, "results must scroll")
                check(viewport.contentWidth === viewport.width, "results must not scroll horizontally")
                viewport.selectedIndex = 7
                viewport.reveal(7)
                check(viewport.contentY + viewport.height >= viewport.contentHeight - 1, "bottom result hidden")
                viewport.selectedIndex = 0
                viewport.reveal(0)
                check(viewport.contentY === 0, "top result hidden")
                viewport.selectedIndex = 7
                viewport.reveal(7)
                viewport.height = 65
                break
            case 1:
                check(idle.implicitHeight < narrowIdleHeight, "pinned apps must wrap on narrow layouts")
                check(viewport.contentY + viewport.height >= viewport.contentHeight - 1, "selection lost after resize")
                viewport.selectedIndex = -1
                viewport.results = []
                break
            case 2:
                check(viewport.contentY === 0 && viewport.contentHeight === 100, "empty state did not replace results")
                console.log("launcher results viewport passed")
                Qt.quit()
            }
        }
    }
}
"""


with tempfile.TemporaryDirectory() as directory:
    folder = Path(directory)
    fixture.prepare(folder)
    for name in ("RaohaneLauncherResultsView.qml", "RaohaneLauncherIdleContent.qml"):
        shutil.copy(fixture.SOURCE / name, folder)
    # Desktop icon lookup requires Quickshell; it is unrelated to row geometry.
    (folder / "RaohaneAdaptiveIcon.qml").write_text("""
import QtQuick
Item {
    property string iconSource
    property int iconSize
    property color fallbackColor
}
""")
    (folder / "Check.qml").write_text(CHECK)
    env = dict(os.environ, QML_IMPORT_PATH=directory, QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software")
    result = subprocess.run([env.get("QML", "qml"), "Check.qml"], cwd=folder, env=env,
                            timeout=10, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    print(result.stdout, end="")
    if result.returncode or "launcher results viewport passed" not in result.stdout or "file:///" in result.stdout:
        raise SystemExit(1)
