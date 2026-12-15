"""Exercise the actual power strip, with a signal recorder instead of system commands."""
import os
from pathlib import Path
import runpy
import shutil
import tempfile

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
os.environ.setdefault("QT_QUICK_BACKEND", "software")
from PySide6.QtCore import QPoint, Qt
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtTest import QTest

helpers = runpy.run_path(str(Path(__file__).with_name("test-control-radios.py")))
app = QGuiApplication([])
engine = QQmlApplicationEngine()
with tempfile.TemporaryDirectory() as tmp:
    folder = Path(tmp)
    helpers["prepare"](folder)
    helpers["singleton"](folder, "RaohaneActionRegistry", "function hotCornerOptions() { return [] }")
    for name in ("RaohanePowerStrip", "RaohaneHoldArea", "RaohaneSettingsPageRegistry"):
        shutil.copy(helpers["SOURCE"] / (name + ".qml"), folder)
    with (folder / "qmldir").open("a") as manifest:
        manifest.write("singleton RaohaneSettingsPageRegistry 1.0 RaohaneSettingsPageRegistry.qml\n")
    (folder / "Check.qml").write_text("""
import QtQuick
Window {
    id: win
    visible: true
    width: 480; height: 78
    property alias pending: strip.pending
    property alias opened: strip.enabled
    property string actions: ""
    property var matches: RaohaneSettingsPageRegistry.rankedSearch(
        RaohaneSettingsPageRegistry.searchEntries(), "notificaitons")
    property string found: matches[0]?.section ?? ""
    RaohanePowerStrip {
        id: strip
        anchors.fill: parent
        onExecute: key => win.actions += key + ";"
    }
}
""")
    engine.addImportPath(tmp)
    engine.load(str(folder / "Check.qml"))
    win = engine.rootObjects()[0]
    QTest.qWait(100)
    assert win.property("found") == "notifications"

    def hold(x, ms):
        pos = QPoint(x, 54)
        QTest.mousePress(win, Qt.LeftButton, Qt.NoModifier, pos)
        QTest.qWait(ms)
        QTest.mouseRelease(win, Qt.LeftButton, Qt.NoModifier, pos)

    hold(440, 150)
    assert win.property("pending") == -1 and not win.property("actions")
    hold(440, 2150)
    assert win.property("pending") == 5 and not win.property("actions")
    QTest.keyClick(win, Qt.Key_Return)
    assert win.property("pending") == -1 and not win.property("actions")
    hold(360, 1520)
    assert win.property("pending") == 4 and not win.property("actions")
    hold(360, 40)
    assert win.property("actions") == "reboot;"
    hold(40, 690)
    assert win.property("actions") == "reboot;lock;"
    hold(280, 1500)
    win.setProperty("opened", False)
    assert win.property("pending") == -1
    assert win.property("actions") == "reboot;lock;"
    print("Inline power and settings search checks passed")
