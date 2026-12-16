#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() { printf 'wallpaper-studio-audit: %s\n' "$*" >&2; exit 1; }
config=modules/valora/config/ValoraConfig.qml
wallpapers=modules/valora/services/ValoraWallpapers.qml
selector=modules/valora/ValoraWallpaperSelector.qml
background=modules/valora/ValoraBackground.qml
theme=modules/valora/ValoraTheme.qml
studio=modules/valora/ValoraWallpaperStudio.qml
hero=modules/valora/ValoraWallpaperHero.qml
effect=modules/valora/ValoraWallpaperTransitionEffect.qml
matugen_adapter=scripts/matugen-palette.py
settings=modules/valora/ValoraSettingsPageRegistry.qml
section_registry=modules/valora/ValoraSettingsSectionRegistry.qml
qmldir=modules/valora/qmldir
palette=scripts/wallpaper-palette.py
defaults=defaults/native.json
for path in "$config" "$wallpapers" "$selector" "$background" "$theme" "$palette" "$defaults" "$studio" "$hero" "$effect" "$settings" "$section_registry" "$qmldir" "$matugen_adapter"; do
  [[ -f "$path" ]] || fail "missing $path"
done

for key in wallpaperFavorites wallpaperCollections wallpaperMonitors wallpaperAutoSource wallpaperAdaptiveTheme wallpaperAdaptivePalette; do
  rg -q "property (var|string|bool) $key:" "$config" || fail "missing native property $key"
done
for fn in sanitizeWallpaperPaths sanitizeWallpaperCollections sanitizeWallpaperMonitors sanitizeWallpaperPalette wallpaperPathForScreen setWallpaperForScreen; do
  rg -Fq "function $fn" "$config" || fail "missing sanitizer/API $fn"
done
for name in favorites collections monitors autoSource adaptiveTheme adaptivePalette; do
  rg -Fq "$name: " "$config" || fail "wallpaper preferences not serialized: $name"
  rg -Fq "assignIfPresent(wallpaper, \"$name\"" "$config" || fail "wallpaper preferences not restored: $name"
done

for contract in \
  'function isFavorite' \
  'function toggleFavorite' \
  'function saveCurrentCollection' \
  'function removeCollection' \
  'function autoAdvance' \
  'function generatedVideoPosterUrl' \
  'function queueWallpaperPalette' \
  'id: paletteProcess' \
  'id: paletteDebounce' \
  'id: fileProbe' \
  'fileProbe.exec'; do
  rg -Fq "$contract" "$wallpapers" || fail "missing wallpaper service contract: $contract"
done

! rg -Fq 'wallpaperAdaptiveAccent' "$selector" || fail 'Wallpaper Selector still exposes a duplicate accent toggle'
for contract in \
  'property bool studioExpanded: false' \
  'ValoraWallpapers.toggleFavorite' \
  'ValoraWallpapers.saveCurrentCollection' \
  'ValoraWallpapers.removeCollection' \
  'root.targetScreenName = index > 0' \
  'ValoraConfig.wallpaperChangeInterval = intervals[index]' \
  'ValoraConfig.wallpaperAutoSource =' \
  'ValoraWallpapers.videoPreviewPaused =' \
  'ValoraWallpapers.apply'; do
  rg -Fq "$contract" "$selector" || fail "wallpaper Studio UI lost action: $contract"
done
rg -Fq 'ValoraConfig.wallpaperPathForScreen' "$background" \
  || fail 'monitor-specific backgrounds do not use saved override'
rg -Fq 'ValoraWallpapers.previewScreenName ===' "$background" \
  || fail 'preview leaks onto other monitors'
rg -Fq 'ValoraWallpapers.autoAdvance' "$background" \
  || fail 'background lost native scheduler source selection'
for token in 'pausePreview: backgroundWindow.previewingVideo' '&& ValoraWallpapers.videoPreviewPaused' \
  'onPausePreviewChanged: Qt.callLater(syncPlayback)' 'if (pausePreview)' 'pause()' 'play()'; do
  rg -Fq "$token" "$background" || fail "paused previews must resume on application: $token"
done
for token in 'if (!idleLayer.ready)' 'firstActive = !firstActive' 'backgroundWindow.idleLayer.path = ""'; do
  rg -Fq "$token" "$background" || fail "wallpaper handoff lost its decoded layer: $token"
done


# Material Wallpaper Studio and the shared desktop/preview transition renderer.
rg -Fq 'key: "wallpapers"' "$settings" || fail 'dedicated Wallpapers Settings route is missing'
rg -Fq 'source: "ValoraWallpaperStudio.qml"' "$settings" || fail 'Wallpaper Studio page source is not registered'
rg -Fq '"wallpaper": "wallpapers"' "$settings" || fail 'wallpaper route alias is missing'
rg -Fq 'ValoraWallpaperStudio 1.0 ValoraWallpaperStudio.qml' "$qmldir" || fail 'Wallpaper Studio QML type is not registered'
rg -Fq 'ValoraWallpaperHero 1.0 ValoraWallpaperHero.qml' "$qmldir" || fail 'Wallpaper hero is not registered'
rg -Fq 'onEditColorsRequested: ValoraSettingsRouter.request("themes", "")' "$studio" \
  || fail 'Wallpaper Studio must open the existing Material You editor'
rg -Fq 'embedded: true' "$hero" || fail 'current wallpaper hero no longer shows the active palette'
rg -Fq 'ValoraWallpaperTransitionEffect 1.0 ValoraWallpaperTransitionEffect.qml' "$qmldir" || fail 'shared transition QML type is not registered'
rg -Fq 'FolderDialog {' "$studio" || fail 'native directory picker is missing'
rg -Fq 'ValoraWallpapers.setDirectory' "$studio" || fail 'directory selection bypasses the existing wallpaper service'
rg -Fq 'ValoraState.setPrimaryOpen' "$studio" || fail 'Select wallpaper does not open the existing selector'
rg -Fq 'ValoraWallpaperTransitionEffect {' "$background" || fail 'desktop renderer does not use the shared transition component'
rg -Fq 'MultiEffect {' "$effect" || fail 'circle reveal effect is missing'
rg -Fq 'model: !root.plainImage && root.effectType === "dissolve" ? root.tileCount : 0' "$effect" || fail 'dissolve tiles must load on demand'
rg -Fq 'x: -parent.x' "$effect" && rg -Fq 'y: -parent.y' "$effect" || fail 'dissolve tiles must align with the full image'
rg -Fq 'chooseTransitionType' "$background" || fail 'random/custom mode is not consumed by the desktop renderer'
# Catch mismatches between the saved effect, the studio and the shader index.
python3 - "$config" "$effect" <<'PYTHON'
import json
from pathlib import Path
import re
import sys

config, renderer = (Path(arg).read_text() for arg in sys.argv[1:])
effects = json.loads(re.search(r'wallpaperEffects: (\[.*?\])', config)[1])
variants = json.loads(re.search(r'int variant: (\[.*?\])', renderer)[1])
assert len(set(effects)) == len(effects) == 22
assert [e for e in effects if e not in ("fade", "wipe", "circle", "dissolve", "zoom")] == variants
PYTHON
rg -q '^ +visible: !selector\.cinematicMode$' "$selector" || fail 'missing standalone wallpaper grid'
rg -Fq 'thumbnailsReady = ValoraWallpapers.useSamples' modules/valora/ValoraWallpaperCinema.qml || fail 'bundled video posters must not wait for local thumbnails'
rg -Fq 'ValoraWallpapers.generatedVideoPosterUrl(cell.filePath)' "$selector" || fail 'grid lost video posters'

for effect_name in fade wipe circle dissolve wave lens blinds zoom swipe paint clock hex ink spiral curtain diamond tide petals prism ripple shutter rain; do
  rg -Fq "id: \"$effect_name\"" "$studio" || fail "transition preview missing: $effect_name"
done
for key in wallpaperTransitionMode wallpaperTransitionEffect; do
  rg -Fq "property string $key:" "$config" || fail "missing transition config property: $key"
  rg -Fq "on${key^}Changed: scheduleSave()" "$config" || fail "transition config not autosaved: $key"
done
rg -Fq 'transitionMode: root.wallpaperTransitionMode' "$config" || fail 'transition mode is not serialized'
rg -Fq 'transitionEffect: root.wallpaperTransitionEffect' "$config" || fail 'transition effect is not serialized'
rg -Fq 'wallpaper, "transitionMode"' "$config" || fail 'transition mode is not restored'
rg -Fq 'wallpaper, "transitionEffect"' "$config" || fail 'transition effect is not restored'

# Matugen is the only selectable palette provider; the adapter retains a safe fallback when unavailable.
rg -Fq 'property string wallpaperPaletteProvider: "matugen"' "$config" || fail 'Matugen is not the palette provider default'
rg -Fq 'paletteProvider: root.wallpaperPaletteProvider' "$config" || fail 'palette provider is not serialized'
rg -Fq 'wallpaper, "paletteProvider"' "$config" || fail 'palette provider is not restored'
rg -Fq 'onWallpaperPaletteProviderChanged:' "$config" || fail 'palette provider is not autosaved'
rg -Fq 'matugen-palette.py' "$wallpapers" || fail 'Matugen adapter is not wired to wallpaper palette extraction'
rg -Fq 'ValoraConfig.wallpaperPaletteProvider' "$wallpapers" || fail 'wallpaper palette provider setting is not consumed'
rg -Fq '"--dry-run"' "$matugen_adapter" || fail 'Matugen invocation must not run user templates or wallpaper commands'
rg -Fq 'tempfile.TemporaryDirectory' "$matugen_adapter" || fail 'Matugen must use an isolated temporary config'
rg -Fq '"-c"' "$matugen_adapter" || fail 'Matugen must not read user config.toml'
rg -Fq '"--source-color-index", "0"' "$matugen_adapter" || fail 'Matugen must choose a source color without an interactive prompt'
rg -Fq 'matugen_source_image' "$matugen_adapter" || fail 'video wallpapers are not sampled before Matugen'
rg -Fq 'VIDEO_SUFFIXES' "$matugen_adapter" || fail 'Matugen adapter lost supported video formats'
rg -Fq 'ffmpeg' "$matugen_adapter" || fail 'Matugen video frame extraction is missing'
rg -Fq 'binary, "image"' "$matugen_adapter" || fail 'Matugen image generation command is missing'
rg -Fq 'shutil.which("matugen")' "$matugen_adapter" || fail 'Matugen availability must be checked before video sampling'
rg -Fq 'builtin_pair' "$matugen_adapter" || fail 'built-in palette fallback is missing'
! rg -Fq 'Matugen · Material You' "$studio" || fail 'Wallpaper Studio still exposes a duplicate palette provider selector'
rg -Fq 'property bool wallpaperAdaptiveTheme: true' "$config" || fail 'full Material You theme toggle is missing'
rg -Fq 'property var wallpaperAdaptivePalette:' "$config" || fail 'Material You palette cache is missing'
rg -Fq 'onWallpaperAdaptiveThemeChanged:' "$config" || fail 'full palette toggle is not autosaved'
rg -Fq 'onWallpaperAdaptivePaletteChanged:' "$config" || fail 'Material You roles are not autosaved'
! rg -Fq 'Apply full Material You palette' "$studio" || fail 'Wallpaper Studio still exposes a duplicate Material You toggle'
rg -Fq 'wallpaperAdaptiveThemeActive' "$theme" || fail 'ValoraTheme does not expose full dynamic palette mode'
for role in background on_background surface surface_variant surface_dim surface_bright surface_container_lowest surface_container_low surface_container surface_container_high surface_container_highest on_surface on_surface_variant primary on_primary primary_container on_primary_container primary_fixed primary_fixed_dim on_primary_fixed on_primary_fixed_variant secondary on_secondary secondary_container on_secondary_container secondary_fixed secondary_fixed_dim on_secondary_fixed on_secondary_fixed_variant tertiary on_tertiary tertiary_container on_tertiary_container tertiary_fixed tertiary_fixed_dim on_tertiary_fixed on_tertiary_fixed_variant error on_error error_container on_error_container outline outline_variant inverse_surface inverse_on_surface inverse_primary surface_tint; do
  rg -Fq "\"$role\"" "$theme" || fail "ValoraTheme does not map Material role: $role"
done

# Matugen v4 JSON is nested under colors.dark / colors.light; validate both
# schemes and ensure unknown or malformed values never enter the native palette.
python3 - "$matugen_adapter" <<'PY'
import importlib.util
import sys
spec = importlib.util.spec_from_file_location("matugen_palette", sys.argv[1])
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
fixture = {
    "colors": {
        "dark": {"primary": "#112233", "surface": "#101010", "on_surface": "#ffffff", "surface_container": "#222222", "primary_fixed": "#eeeeee", "on_primary_fixed": "#111111"},
        "light": {"primary": "#445566", "surface": "#fafafa", "on_surface": "#111111", "unknown": "#abcdef"},
    }
}
dark = module.extract_scheme(fixture, "dark")
light = module.extract_scheme(fixture, "light")
assert dark["primary"] == "#112233" and dark["surface_container"] == "#222222"
assert dark["primary_fixed"] == "#eeeeee" and dark["on_primary_fixed"] == "#111111"
assert light["primary"] == "#445566" and light["surface"] == "#fafafa"
assert "unknown" not in light

# Verify video-to-still routing without invoking a real decoder.
from pathlib import Path
from tempfile import TemporaryDirectory
from types import SimpleNamespace
from unittest.mock import patch
with TemporaryDirectory() as temporary:
    root = Path(temporary)
    video = root / "wallpaper.mp4"
    video.write_bytes(b"video fixture")
    def fake_ffmpeg(command, **kwargs):
        Path(command[-1]).write_bytes(b"png fixture")
        return SimpleNamespace(returncode=0)
    with patch.object(module.shutil, "which", return_value="/usr/bin/ffmpeg"), patch.object(module.subprocess, "run", side_effect=fake_ffmpeg):
        frame = module.matugen_source_image(video, root)
    assert frame.name == "wallpaper-frame.png" and frame.stat().st_size > 0
print("wallpaper-studio-audit: Matugen dark/light roles and video frame routing OK")
PY


# QtMultimedia.MediaPlayer is not an Item and cannot contain QML objects.
# A playback state binding is allowed, but nested Connections are invalid.
python3 - "$background" <<'PY'
from pathlib import Path
import re
import sys

source = Path(sys.argv[1]).read_text(encoding="utf-8")
for player in re.finditer(r'\bMediaPlayer\s*\{', source):
    cursor = player.end()
    depth = 1
    while cursor < len(source) and depth:
        if source[cursor] == "{":
            depth += 1
        elif source[cursor] == "}":
            depth -= 1
        cursor += 1
    if depth or re.search(r'\bConnections\s*\{', source[player.end():cursor-1]):
        raise SystemExit("MediaPlayer illegally contains a Connections child or unclosed block")
PY
for token in background backgroundElevated surface surfaceRaised surfaceDeep surfaceSubtle surfaceHover surfacePressed border borderStrong borderFaint; do
  rg -Fq "readonly property color $token:" "$theme" \
    || fail "shared wallpaper material token is missing: $token"
done
rg -Fq 'function materialColor' "$theme" || fail 'Material You role resolver is missing'
rg -Fq 'function materialSurface' "$theme" || fail 'Material You glass surface resolver is missing'
rg -Fq 'root.paletteProbePath =' "$wallpapers" \
  || fail 'applied video cannot be sampled without a pre-existing gallery poster'
rg -Fq 'paletteProcess.sourcePath !== root.' "$wallpapers" \
  || fail 'stale palette subprocess may recolor newer wallpaper'
rg -Fq 'VIDEO_SUFFIXES' "$palette" \
  || fail 'wallpaper palette extractor lost video wallpaper support'
rg -Fq 'ValoraConfig.barChromaticFlow' "$wallpapers" \
  || fail 'two-color Bar glow cannot run with adaptive accent disabled'
rg -Fq 'root.queueWallpaperPalette' "$wallpapers" \
  || fail 'native wallpaper color probe was disconnected'
rg -Fq 'root.matugenPaletteScriptPath, paletteProcess.paletteProvider, paletteProcess.sourcePath' "$wallpapers" \
  || fail 'one-shot wallpaper sampler is not routed through the palette provider adapter'
rg -Fq 'ValoraConfig.wallpaperFlowColorA =' "$wallpapers" \
  || fail 'first wallpaper chromatic color is not persisted'
rg -Fq 'ValoraConfig.wallpaperFlowColorB =' "$wallpapers" \
  || fail 'second wallpaper chromatic color is not persisted'
if rg -Fq 'Process {' "$theme"; then
  fail 'adaptive theme creates a rendering subprocess'
fi
rg -Fq 'readonly property string paletteScriptPath:' "$wallpapers" \
  || fail 'palette helper is not invoked through the native wallpaper service'

python3 - "$palette" "$defaults" <<'PY'
import ast
import json
import pathlib
import sys

script = pathlib.Path(sys.argv[1])
ast.parse(script.read_text(encoding="utf-8"), filename=str(script))
data = json.loads(pathlib.Path(sys.argv[2]).read_text(encoding="utf-8"))
wallpaper = data["wallpaper"]
expected = dict(favorites=[], collections=[], monitors={}, autoSource="folder",
                adaptiveTheme=True, adaptivePalette={"dark": {}, "light": {}}, paletteProvider="matugen", transitionMode="random", transitionEffect="fade")
for key, expected_value in expected.items():
    assert wallpaper.get(key) == expected_value, f"unsafe default: {key}"
assert wallpaper["changeInterval"] == 0, "automatic changes must remain opt-in"
PY

# Real one-shot palette fixture when Pillow is available.
if python3 -c 'from PIL import Image' >/dev/null 2>&1; then
  python3 "$ROOT/scripts/wallpaper-palette-test.py"
  temp_dir="$(mktemp -d)"
  trap 'rm -rf "$temp_dir"' EXIT
  python3 - "$temp_dir" <<'PY'
from PIL import Image
from pathlib import Path
import sys
Image.new("RGB", (32, 32), (50, 115, 220)).save(Path(sys.argv[1]) / "accent.png")
PY
  color="$(python3 "$palette" "$temp_dir/accent.png")" || fail 'palette extractor failed for fixture'
  [[ "$color" =~ ^#[[:xdigit:]]{6}$ ]] || fail "invalid adaptive accent: $color"

  # Two real visible hues, not a fabricated complementary color. Verify
  # backward-compatible single output and a distinct dual-color result.
  python3 - "$temp_dir" <<'PY'
from PIL import Image
from pathlib import Path
import sys
image = Image.new("RGB", (100, 40), (187, 62, 78))
image.paste((215, 158, 53), (50, 0, 100, 40))
image.save(Path(sys.argv[1]) / "two-tones.png")
PY
  dual="$(python3 "$palette" --dual "$temp_dir/two-tones.png")" \
    || fail 'palette extractor failed for two-color fixture'
  python3 - "$dual" <<'PY'
import re
import sys
match = re.fullmatch(r"(#[0-9a-f]{6}) (#[0-9a-f]{6})", sys.argv[1])
if not match or match.group(1) == match.group(2):
    raise SystemExit("two-color palette failed to distinguish warm red and gold")
PY

  if command -v ffmpeg >/dev/null 2>&1; then
    ffmpeg -hide_banner -loglevel error -nostdin -y \
      -f lavfi -i 'color=c=#bd4a32:size=96x54:rate=1:duration=7' \
      -c:v mpeg4 -q:v 6 "$temp_dir/warm.mp4" \
      || fail 'cannot produce sample video wallpaper'
    video_color="$(python3 "$palette" "$temp_dir/warm.mp4")" \
      || fail 'adaptive palette cannot sample a video directly'
    [[ "$video_color" =~ ^#[[:xdigit:]]{6}$ ]] \
      || fail "invalid video wallpaper accent: $video_color"
    python3 - "$video_color" <<'PY'
import sys
value = sys.argv[1]
red = int(value[1:3], 16)
blue = int(value[5:7], 16)
if red <= blue:
    raise SystemExit(f"video accent is not derived from the warm red frame: {value}")
PY
  fi
fi

printf 'wallpaper-studio-audit: native library, scoped monitors, opt-in scheduler, palette and video preview contracts verified\n'
for key in wallpaperPickerStyle wallpaperTransitionStrength; do
  rg -Fq "on${key^}Changed: scheduleSave()" "$config" || fail "missing persistence for $key"
  rg -Fq "ValoraConfig.$key" "$studio" || fail "missing studio control for $key"
done
test -s modules/valora/shaders/reveal.frag.qsb || fail 'missing compiled transition shader'
rg -Fq 'GraphicsInfo.Software' "$effect" || fail 'software renderer needs a shader fallback'
