#!/usr/bin/env python3
"""Offscreen Qt Quick smoke test for the active lyric effect layout.

Run in an environment with PySide6. No Hyprland session or network required.
"""

from __future__ import annotations

import os
import shutil
import tempfile
from pathlib import Path
import shiboken6

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")

from PySide6.QtCore import QUrl  # noqa: E402
from PySide6.QtGui import QColor, QFont, QGuiApplication  # noqa: E402
from PySide6.QtQml import QJSEngine, QQmlComponent, QQmlEngine  # noqa: E402
from PySide6.QtQuick import QQuickItem, QQuickWindow  # noqa: E402


def main() -> int:
    app = QGuiApplication([])
    engine = QQmlEngine()
    source_dir = Path(__file__).resolve().parents[1] / "modules/valora"
    js_engine = QJSEngine()
    script = (source_dir / "ValoraLyricEffects.js").read_text(encoding="utf-8")
    script_result = js_engine.evaluate(script)
    if script_result.isError():
        raise AssertionError(script_result.toString())
    for lyric, expected in (
        ("Крыльями", "wings"),
        ("Розами", "rose"),
        ("Broken heart", "heart"),
    ):
        value = js_engine.evaluate(f"detect({lyric!r}).family")
        if value.toString() != expected:
            raise AssertionError(f"Qt JS detection of {lyric!r}: {value.toString()} != {expected}")

    timing = js_engine.evaluate((source_dir / "ValoraLyricTiming.js").read_text())
    if timing.isError():
        raise AssertionError(timing.toString())
    result = js_engine.evaluate(r"""
        const lines = parse("[offset:100]\n[00:02]<00:02>Мой <00:03>дом\n[00:04]\n[00:08]Свет");
        lines.length === 2 && lines[0].text === "Мой дом"
            && indexAt(lines, 1.91) === 0 && indexAt(lines, 4) === -1
            && indexAt(lines, 10) === 1 && indexAt(lines, 2.5) === 0
            && highlight(lines[0], 2.5, "#abc").includes("Мой </font>дом")
    """)
    if result.isError() or not result.toBool():
        raise AssertionError("Qt JS lyric timing: " + result.toString())

    temporary = tempfile.TemporaryDirectory(prefix="valora-lyric-qt-")
    temporary_dir = Path(temporary.name)
    for name in ("ValoraMediaLyricEffect.qml", "ValoraMediaLyricWings.qml", "ValoraLyricEffects.js"):
        shutil.copy2(source_dir / name, temporary_dir / name)
    component = QQmlComponent(engine, QUrl.fromLocalFile(str(temporary_dir / "ValoraMediaLyricEffect.qml")))
    if component.isError():
        raise AssertionError("\n".join(str(error) for error in component.errors()))

    effect = component.createWithInitialProperties({
        "lineText": "Крыльями",
        "lyricFont": QFont("DejaVu Sans", 12),
        "accent": QColor("#9c94d7"),
    })
    if effect is None:
        raise AssertionError("\n".join(str(error) for error in component.errors()))
    item = shiboken6.wrapInstance(shiboken6.getCppPointer(effect)[0], QQuickItem)
    window = QQuickWindow()
    window.resize(480, 60)
    window.setColor(QColor("#121526"))
    item.setParentItem(window.contentItem())
    item.setWidth(460)
    item.setHeight(34)
    effect.setProperty("active", True)
    effect.setProperty("mode", "expressive")
    window.show()
    for _ in range(5):
        app.processEvents()

    match = effect.property("match")
    bounds = effect.property("wordBounds")
    match = match.toVariant() if hasattr(match, "toVariant") else match
    bounds = bounds.toVariant() if hasattr(bounds, "toVariant") else bounds
    if not match or not bounds or not item.isVisible():
        raise AssertionError(f"active effect did not render: match={match}, bounds={bounds}, visible={item.isVisible()}")
    if not 0 <= bounds["x"] <= item.width():
        raise AssertionError(f"word anchor escaped the text: {bounds}")
    wings = effect.findChild(QQuickItem, "valoraLyricWings")
    if wings is None or not wings.isVisible() or wings.width() < bounds["width"] + 100:
        raise AssertionError("wing motif did not render its pair of native feather shapes")

    preview_path = os.environ.get("VALORA_LYRIC_PREVIEW_PATH")
    if preview_path:
        for _ in range(5):
            app.processEvents()
        if not window.grabWindow().save(preview_path):
            raise AssertionError("could not save wing render preview")

    effect.setProperty("mode", "off")
    app.processEvents()
    if item.isVisible():
        raise AssertionError("disabled effect stayed visible")
    print("lyric-effects-qt-test: Qt JS words, paired wings, word geometry and disabled mode pass")
    window.close()
    effect.deleteLater()
    temporary.cleanup()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
