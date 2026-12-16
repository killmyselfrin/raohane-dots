"""Render the wallpaper hero with its real controls and a small shell fixture."""

import os
from pathlib import Path
import runpy
import shutil
import subprocess
import tempfile

CHECK = """
import QtQuick
import qs.modules.raohane.config
import qs.modules.raohane.services

Window {
    id: win
    visible: true
    width: 850
    height: 525
    property int chose: 0
    property int edited: 0

    RaohaneWallpaperHero {
        id: hero
        width: 760
        height: implicitHeight
        wallpaperName: "A wallpaper name long enough to elide on a narrow panel.jpg"
        previewSource: "REFERENCE_IMAGE"
        onChooseRequested: win.chose++
        onEditColorsRequested: win.edited++
    }

    function check(ok, label) {
        if (!ok) {
            probe.stop()
            console.error(label)
            Qt.exit(1)
            throw Error(label)
        }
    }

    function item(parent, name) {
        if (parent.objectName === name)
            return parent
        for (const child of parent.children) {
            const found = item(child, name)
            if (found)
                return found
        }
        return null
    }

    function bounds(i) {
        const p = i.mapToItem(hero, 0, 0)
        return Qt.rect(p.x, p.y, i.width, i.height)
    }

    Timer {
        id: probe
        interval: 180
        repeat: true
        running: true
        property int step: 0
        property int retries: 0

        onTriggered: {
            const choose = win.item(hero, "chooseWallpaper")
            const editor = win.item(hero, "editMaterialYou")
            const actions = win.item(hero, "wallpaperHeroActions")
            const preview = win.item(hero, "wallpaperPreview")
            const palette = win.bounds(win.item(hero, "wallpaperPalette"))
            win.check(palette.height > 0 && palette.y + palette.height <= win.bounds(actions).y, "palette overlaps picker actions")
            const c = win.bounds(choose)
            const e = win.bounds(editor)
            win.check(c.x >= 0 && c.x + c.width <= e.x && e.x + e.width <= hero.width
                      && e.y + e.height <= hero.height, "hero actions overlap or clip at " + hero.width)
            win.check(preview.height >= 144 && preview.height <= 290, "unbounded preview height")
            if (step === 0 && !hero.previewReady && retries++ < 10)
                return
            switch (step++) {
            case 0:
                win.check(hero.previewReady && !hero.previewUnavailable && !hero.compact, "wide image preview")
                choose.triggered()
                editor.triggered()
                win.check(win.chose === 1 && win.edited === 1, "two existing actions, not duplicate editors")
                hero.width = 324
                break
            case 1:
                win.check(hero.compact && actions.width >= 270, "actions did not move to compact row")
                hero.width = 258
                hero.previewSource = ""
                break
            case 2:
                win.check(!hero.previewReady && hero.previewUnavailable, "missing preview must show fallback")
                win.check(hero.height > e.y + e.height, "bottom action must fit within the hero")
                probe.stop()
                console.log("wallpaper hero checks passed")
                Qt.quit()
                break
            }
        }
    }
}
"""


def prepare_hero(folder):
    source = Path(__file__).resolve().parents[1]
    fixture = runpy.run_path(str(source / "scripts/test-control-radios.py"))
    fixture["prepare"](folder)
    for name in ("RaohaneWallpaperHero", "RaohaneShellColors"):
        shutil.copy(source / "modules/raohane" / f"{name}.qml", folder)
    services = folder / "qs/modules/raohane/services"
    config_path = services.parent / "config/RaohaneConfig.qml"
    config = config_path.read_text().rstrip()
    config_path.write_text(config[:-1] + "property bool wallpaperAdaptiveTheme: true\n}\n")
    fixture["singleton"](services, "RaohaneWallpapers", """
        property bool palettePending: false
        property bool paletteFailed: false
        function queueWallpaperPalette() {}
    """)
    fixture["singleton"](folder, "RaohaneSettingsRouter", "function request(route, section) {}")
    theme = folder / "RaohaneTheme.qml"
    current_theme = theme.read_text().rstrip()
    theme.write_text(current_theme[:-1] + """
        property color background: "#151924"
        property color accentBlue: "#8DB5E8"
        property int radiusHero: 20
        property int spacingLarge: 14
        property bool wallpaperAdaptiveThemeActive: true
    }
""")
    return (source / "assets/wallpapers/nature/03-darkesthour.jpg").resolve().as_uri()


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as directory:
        folder = Path(directory)
        preview = prepare_hero(folder)
        (folder / "Check.qml").write_text(CHECK.replace("REFERENCE_IMAGE", preview))
        env = dict(os.environ, QML_IMPORT_PATH=directory, QT_QPA_PLATFORM="offscreen",
                   QT_QUICK_BACKEND="software")
        result = subprocess.run([env.get("QML", "qml"), "Check.qml"], cwd=folder, env=env,
                                timeout=10, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        print(result.stdout, end="")
        if result.returncode or "wallpaper hero checks passed" not in result.stdout or "file:///" in result.stdout:
            raise SystemExit(1)
