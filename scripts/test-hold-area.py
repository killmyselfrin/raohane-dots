"""Offscreen input regression tests. No session services or power commands."""
import os
from pathlib import Path
import tempfile

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
os.environ.setdefault("QT_QUICK_BACKEND", "software")
from PySide6.QtCore import QPoint, Qt
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtTest import QTest

app = QGuiApplication([])
engine = QQmlApplicationEngine()
source = Path(__file__).resolve().parents[1] / "modules/raohane/RaohaneHoldArea.qml"
with tempfile.TemporaryDirectory() as tmp:
    folder = Path(tmp)
    (folder / source.name).write_bytes(source.read_bytes())
    (folder / "Check.qml").write_text("""
import QtQuick
Window {
    id: harness
    visible: true
    width: 240; height: 140
    property int commits: 0
    property alias animated: hold.animateFill
    property alias enabledArea: hold.enabled
    property alias duration: hold.holdMs
    property alias level: hold.progress
    RaohaneHoldArea {
        id: hold
        width: 120; height: 100
        holdMs: 200
        animateFill: true
        ink: "#b8baff"
        onCommitted: harness.commits++
    }
}
""")
    engine.load(str(folder / "Check.qml"))
    win = engine.rootObjects()[0]
    QTest.qWait(80)
    pos = QPoint(50, 50)
    def press():
        QTest.mousePress(win, Qt.LeftButton, Qt.NoModifier, pos)
    def release():
        QTest.mouseRelease(win, Qt.LeftButton, Qt.NoModifier, pos)
    def check(count):
        assert win.property("commits") == count, (count, win.property("commits"))

    press()
    QTest.qWait(100)
    assert 0 < win.property("level") < 1
    release()
    QTest.qWait(270)
    assert win.property("level") == 0
    check(0)
    press()
    QTest.mouseMove(win, QPoint(210, 110))
    QTest.qWait(270)
    release()
    check(0)
    press()
    win.setProperty("enabledArea", False)
    QTest.qWait(250)
    release()
    win.setProperty("enabledArea", True)
    check(0)
    press()
    QTest.qWait(480)
    release()
    check(1)
    win.setProperty("animated", False)
    QTest.keyClick(win, Qt.Key_Space)
    QTest.qWait(260)
    check(1)
    QTest.keyPress(win, Qt.Key_Return)
    QTest.qWait(70)
    check(1)
    QTest.qWait(220)
    QTest.keyRelease(win, Qt.Key_Return)
    check(2)
    win.setProperty("duration", 0)
    press()
    release()
    check(3)
    print("hold input checks passed")
