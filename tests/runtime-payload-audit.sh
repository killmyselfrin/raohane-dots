#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() {
  printf 'runtime-payload-audit: %s\n' "$*" >&2
  exit 1
}

for path in \
  shell.qml qmldir VERSION assets translations \
  modules/valora panelFamilies/ValoraFamily.qml defaults/native.json \
  install/arch scripts scripts/prune-runtime.sh scripts/validate-runtime-payload.sh \
  scripts/lyrics-resolve.py scripts/product-live-check.sh \
  scripts/phase4-live-check.sh scripts/release-live-check.sh; do
  [[ -e "$path" ]] || fail "missing source path required for staging: $path"
done

tmp_root="$(mktemp -d /tmp/valora-runtime-payload.XXXXXX)"
runtime="$tmp_root/runtime"
config_home="$tmp_root/config"
cleanup() { rm -rf -- "$tmp_root"; }
trap cleanup EXIT

mkdir -p \
  "$runtime/modules" \
  "$runtime/panelFamilies" \
  "$runtime/defaults" \
  "$runtime/install" \
  "$config_home/valora"

# Mirror install-valora.sh's explicit payload staging. This must stay verbose on
# purpose: changing the release payload should require updating both contracts.
cp -a shell.qml qmldir VERSION "$runtime/"
cp -a modules/valora "$runtime/modules/"
cp -a panelFamilies/ValoraFamily.qml "$runtime/panelFamilies/"
cp -a defaults/native.json "$runtime/defaults/"
cp -a install/arch "$runtime/install/"
cp -a assets "$runtime/"
cp -a translations "$runtime/"
cp -a scripts "$runtime/"
cp -a defaults/native.json "$config_home/valora/native.json"

XDG_CONFIG_HOME="$config_home" bash scripts/prune-runtime.sh "$runtime" >/dev/null
bash scripts/validate-runtime-payload.sh "$runtime" >/dev/null

# A clean installation depends on the bundled fallback; reject partial packs.
mv "$runtime/assets/wallpapers/nature/08-path.jpg" "$tmp_root/default-wallpaper.jpg"
if bash scripts/validate-runtime-payload.sh "$runtime" >"$tmp_root/missing-wallpaper.log" 2>&1; then
  fail 'staged payload validator accepted a missing default wallpaper'
fi
grep -Fq 'assets/wallpapers/nature/08-path.jpg' "$tmp_root/missing-wallpaper.log" \
  || fail 'staged validator did not identify the missing default wallpaper'
mv "$tmp_root/default-wallpaper.jpg" "$runtime/assets/wallpapers/nature/08-path.jpg"
bash scripts/validate-runtime-payload.sh "$runtime" >/dev/null

# An updater must reject a syntactically valid but mismatched schema.
cp "$runtime/defaults/native.json" "$tmp_root/valid-native.json"
python3 - "$runtime/defaults/native.json" <<'PY'
import json
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
data = json.loads(path.read_text(encoding="utf-8"))
data["schemaVersion"] = 13 if data["schemaVersion"] != 13 else 14
path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
PY
if bash scripts/validate-runtime-payload.sh "$runtime" >"$tmp_root/invalid-schema.log" 2>&1; then
  fail 'staged payload validator accepted a mismatched JSON/QML schema'
fi
grep -Fq 'schemaVersion does not match the Valora runtime config' "$tmp_root/invalid-schema.log" \
  || fail 'staged payload validator did not identify the schema mismatch'
mv "$tmp_root/valid-native.json" "$runtime/defaults/native.json"
bash scripts/validate-runtime-payload.sh "$runtime" >/dev/null

# Regression: a partial update without the newly introduced QML component
# must be rejected BEFORE it becomes a broken installed shell.
mv "$runtime/modules/valora/ValoraDesktopEditGrid.qml" "$tmp_root/ValoraDesktopEditGrid.qml"
if bash scripts/validate-runtime-payload.sh "$runtime" >"$tmp_root/missing-grid.log" 2>&1; then
  fail 'staged payload validator accepted a runtime without desktop edit grid'
fi
grep -Fq 'missing modules/valora/ValoraDesktopEditGrid.qml' "$tmp_root/missing-grid.log" \
  || fail 'staged payload validator did not identify the missing grid'
mv "$tmp_root/ValoraDesktopEditGrid.qml" "$runtime/modules/valora/ValoraDesktopEditGrid.qml"
bash scripts/validate-runtime-payload.sh "$runtime" >/dev/null

# The new Chromatic Flow material is a statically referenced QML type.
# Stage validation must reject a missing component before a shell restart.
mv "$runtime/modules/valora/ValoraBarChromaticWash.qml" "$tmp_root/ValoraBarChromaticWash.qml"
if bash scripts/validate-runtime-payload.sh "$runtime" >"$tmp_root/missing-chromatic.log" 2>&1; then
  fail 'staged runtime accepted a missing Chromatic Flow component'
fi
grep -Fq 'missing modules/valora/ValoraBarChromaticWash.qml' "$tmp_root/missing-chromatic.log" \
  || fail 'staged validator did not identify the missing Chromatic Flow component'
mv "$tmp_root/ValoraBarChromaticWash.qml" "$runtime/modules/valora/ValoraBarChromaticWash.qml"
bash scripts/validate-runtime-payload.sh "$runtime" >/dev/null

# A palette helper missing from a partial update must be rejected in staging,
# not discovered only after the user enables adaptive colors.
mv "$runtime/scripts/wallpaper-palette.py" "$tmp_root/wallpaper-palette.py"
if bash scripts/validate-runtime-payload.sh "$runtime" >"$tmp_root/missing-palette.log" 2>&1; then
  fail 'staged payload validator accepted a runtime without wallpaper palette helper'
fi
grep -Fq 'missing scripts/wallpaper-palette.py' "$tmp_root/missing-palette.log" \
  || fail 'staged payload validator did not identify the missing palette helper'
mv "$tmp_root/wallpaper-palette.py" "$runtime/scripts/wallpaper-palette.py"
bash scripts/validate-runtime-payload.sh "$runtime" >/dev/null

# Prove common source-only paths never enter a clean staged runtime even before
# an actual Hyprland session is involved.
for path in \
  .git .github docs tests patches AGENTS.md ARCHITECTURE.md INDEPENDENCE-PLAN.md \
  README.md install-valora.sh modules/common modules/ii services; do
  [[ ! -e "$runtime/$path" ]] || fail "source-only path entered staged runtime: $path"
done

[[ -f "$runtime/VERSION" ]] || fail 'VERSION was lost from staged runtime'
[[ -d "$runtime/assets" ]] || fail 'assets were lost from staged runtime'
[[ -d "$runtime/translations" ]] || fail 'translations were lost from staged runtime'
[[ -f "$runtime/install/arch/required.txt" ]] || fail 'required package manifest was lost'
[[ -f "$runtime/install/arch/features.txt" ]] || fail 'feature package manifest was lost'
[[ -f "$runtime/modules/valora/ValoraWallpaperCinema.qml" ]] \
  || fail 'cinematic wallpaper picker was lost during staging'

# A partial wallpaper picker update must fail staging, rather than causing a
# missing-type crash the first time Cinematic is opened.
mv "$runtime/modules/valora/ValoraWallpaperCinema.qml" "$tmp_root/ValoraWallpaperCinema.qml"
if bash scripts/validate-runtime-payload.sh "$runtime" >"$tmp_root/missing-cinema.log" 2>&1; then
  fail 'staged validator accepted a runtime without cinematic wallpaper QML'
fi
grep -Fq 'missing modules/valora/ValoraWallpaperCinema.qml' "$tmp_root/missing-cinema.log" \
  || fail 'staged validator did not identify missing cinematic wallpaper component'
mv "$tmp_root/ValoraWallpaperCinema.qml" "$runtime/modules/valora/ValoraWallpaperCinema.qml"
bash scripts/validate-runtime-payload.sh "$runtime" >/dev/null

[[ -f "$runtime/modules/valora/ValoraDesktopEditGrid.qml" ]] || fail 'desktop editing grid was lost during staging'
for face in ValoraDesktopClockStyles ValoraDesktopMediaStyles ValoraDesktopSystemStyles ValoraDesktopWidgetStyleStudio; do
  [[ -f "$runtime/modules/valora/$face.qml" ]] || fail "widget face library lost $face during staging"
done

# Regression: a missing alternative face must be rejected before installation.
mv "$runtime/modules/valora/ValoraDesktopMediaStyles.qml" "$tmp_root/ValoraDesktopMediaStyles.qml"
if bash scripts/validate-runtime-payload.sh "$runtime" >"$tmp_root/missing-music-style.log" 2>&1; then
  fail 'staged payload validator accepted missing media-style widget'
fi
grep -Fq 'missing modules/valora/ValoraDesktopMediaStyles.qml' "$tmp_root/missing-music-style.log" \
  || fail 'staged validator did not report missing media-style widget'
mv "$tmp_root/ValoraDesktopMediaStyles.qml" "$runtime/modules/valora/ValoraDesktopMediaStyles.qml"
bash scripts/validate-runtime-payload.sh "$runtime" >/dev/null

[[ -f "$runtime/modules/valora/ValoraTaskManager.qml" ]] || fail 'native Task Manager was lost'
[[ -f "$runtime/modules/valora/ValoraOverlay.qml" ]] || fail 'Command Deck was lost'
[[ -f "$runtime/modules/valora/services/ValoraProcesses.qml" ]] || fail 'native process service was lost'
[[ -f "$runtime/modules/valora/services/ValoraLyrics.qml" ]] || fail 'native lyrics service was lost'
[[ -f "$runtime/scripts/lyrics-resolve.py" ]] || fail 'lyrics resolver was lost'
[[ -f "$runtime/scripts/theme-catalog.py" ]] || fail 'native theme catalog tool was lost'
[[ -f "$runtime/scripts/product-live-check.sh" ]] || fail 'current product live validator was lost'
[[ -f "$runtime/scripts/validate-runtime-payload.sh" ]] || fail 'runtime payload validator was lost'
[[ -f "$runtime/scripts/phase4-live-check.sh" ]] || fail 'Phase 4 live validator was lost'
[[ -f "$runtime/scripts/release-live-check.sh" ]] || fail 'release live validator was lost'

printf 'runtime-payload-audit: clean standalone staging retains current Task/Lyrics/theme/product validators and post-prune payload validation succeeds\n'
