"""Run the real player HUD in Qt with deterministic artwork and playback fixtures."""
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
    id: scene
    width: 540
    height: 126
    visible: true
    color: "#161925"

    RaohaneMediaPlayerHud {
        id: hud
        anchors.centerIn: parent
        width: scene.width - 18
        height: implicitHeight
        mediaAvailable: true
        playing: true
        canSeek: true
        canRaise: true
        canGoPrevious: true
        canTogglePlaying: true
        canGoNext: true
        volumeSupported: true
        playerCount: 2
        progress: 0.41
        volume: 0.64
        artUrl: Qt.resolvedUrl("cover.svg")
        accent: "#d8a1be"
        playerName: "Local Player"
        title: "Night Garden"
        artist: "Raohane Sessions"
        album: "Nocturne"
        elapsedText: "1:42"
        remainingText: "−2:19"
        onSeekRequested: ratio => scene.seekRatio = ratio
    }

    property real seekRatio: -1

    function lookup(item, name) {
        if (item.objectName === name)
            return item
        for (const child of item.children) {
            const match = lookup(child, name)
            if (match)
                return match
        }
        return null
    }

    function check(ok, label) {
        if (!ok) {
            console.error(label)
            Qt.exit(1)
            throw Error(label)
        }
    }

    Timer {
        repeat: true
        running: true
        interval: 70
        property int step: 0
        property int loadTicks: 0
        onTriggered: {
            const art = scene.lookup(hud, "mediaHudArtwork")
            const cover = scene.lookup(hud, "mediaHudCover")
            const fallback = scene.lookup(hud, "mediaHudCoverFallback")
            const meter = scene.lookup(hud, "mediaHudProgress")
            const title = scene.lookup(hud, "mediaHudTrackTitle")
            switch (step) {
            case 0:
                if (cover.status === Image.Loading && ++loadTicks < 12)
                    return
                scene.check(art.width === 90 && cover.visible && !fallback.visible, "desktop artwork")
                scene.check(String(meter.fillColor) === String(hud.accent), "timeline accent")
                scene.check(title.font.pixelSize === 18 && title.width > 190, "readable desktop title")
                meter.applyX(meter.width / 2)
                scene.check(scene.seekRatio === 0.5, "seek routing")
                hud.gamingEdgeMode = true
                scene.width = 430
                break
            case 1:
                scene.check(art.width === 76 && title.font.pixelSize === 14 && title.width > 130,
                            "compact Gaming layout")
                hud.lyricsOpen = true
                break
            case 2:
                scene.check(art.width === 60, "artwork scales for the lyrics header")
                hud.mediaAvailable = false
                hud.canSeek = false
                break
            case 3:
                scene.check(!cover.visible && fallback.visible && String(cover.source) === "",
                            "artwork released when player disappears")
                scene.check(!meter.enabled, "no seek without a capable player")
                console.log("media HUD fixture passed")
                Qt.quit()
            }
            step += 1
        }
    }
}
"""

COVER = """<svg xmlns="http://www.w3.org/2000/svg" width="240" height="180" viewBox="0 0 240 180">
<defs><linearGradient id="wash" x1="0" x2="1" y1="0" y2="1">
<stop offset="0" stop-color="#181a36"/><stop offset="1" stop-color="#843e67"/></linearGradient></defs>
<path fill="url(#wash)" d="M0 0h240v180H0z"/>
<circle cx="124" cy="69" r="36" fill="#ecc4cd"/>
<path fill="#412c56" d="M0 144l58-46 47 28 44-23 91 45v32H0z"/>
<path fill="#231c37" d="M0 155l55-16 38 13 61-16 86 15v29H0z"/>
</svg>"""


def prepare(folder):
    fixture.prepare(folder)
    for name in ("MediaPlayerHud", "Slider"):
        shutil.copy(fixture.SOURCE / f"Raohane{name}.qml", folder)
    (folder / "Check.qml").write_text(CHECK)
    (folder / "cover.svg").write_text(COVER)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as directory:
        folder = Path(directory)
        prepare(folder)
        env = dict(os.environ, QML_IMPORT_PATH=directory, QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software")
        result = subprocess.run([env.get("QML", "qml"), "Check.qml"], cwd=folder, env=env,
                                timeout=10, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        print(result.stdout, end="")
        if result.returncode or "media HUD fixture passed" not in result.stdout or "file:///" in result.stdout:
            raise SystemExit(1)
