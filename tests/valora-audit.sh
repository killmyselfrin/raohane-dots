#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() {
  printf 'valora-audit: %s\n' "$*" >&2
  exit 1
}

required_root=(
  shell.qml
  qmldir
  VERSION
  LICENSE
  docs/licenses/NOTICE-UPSTREAM.md
  panelFamilies/ValoraFamily.qml
  modules/valora/qmldir
  modules/valora/config/qmldir
  modules/valora/services/qmldir
  modules/valora/ValoraState.qml
  modules/valora/ValoraTheme.qml
  modules/valora/ValoraThemeLibrary.qml
  modules/valora/ValoraIcon.qml
  modules/valora/ValoraRuntimeProbe.qml
  modules/valora/ValoraSettingsSearch.qml
  modules/valora/ValoraTaskManager.qml
  modules/valora/config/ValoraConfig.qml
  modules/valora/config/ValoraPaths.qml
  modules/valora/services/ValoraProcesses.qml
  modules/valora/services/ValoraLyrics.qml
  defaults/native.json
  scripts/valora
  scripts/lyrics-resolve.py
  scripts/theme-catalog.py
  tests/valora-audit.sh
  tests/source-lineage-audit.sh
  tests/product-branding-audit.sh
  tests/theme-library-audit.sh
  tests/nix-boundary-audit.sh
  tests/runtime-payload-audit.sh
  scripts/package-release.sh
  scripts/release-live-check.sh
  tests/runtime-surface-boundary-audit.sh
  tests/phase4-visible-runtime-audit.sh
  scripts/phase4-live-check.sh
  tests/multimonitor-boundary-audit.sh
  tests/fullscreen-boundary-audit.sh
  tests/primary-surface-boundary-audit.sh
  tests/overview-pointer-boundary-audit.sh
  tests/privacy-performance-audit.sh
  tests/sidebar-performance-audit.sh
  tests/bluetooth-performance-audit.sh
  tests/easyeffects-performance-audit.sh
  tests/keyboard-layout-boundary-audit.sh
  tests/desktop-widget-boundary-audit.sh
  tests/wallpaper-studio-audit.sh
  scripts/install-deps.sh
  scripts/migrate-legacy-config.py
  scripts/screen-translate.sh
  scripts/region-ocr.sh
  scripts/region-search.sh
  install.sh
  install-valora.sh
  install/install-valora.sh
  install/arch/required.txt
  install/arch/features.txt
)
for path in "${required_root[@]}"; do
  [[ -e "$path" ]] || fail "required project path is missing: $path"
done

while IFS= read -r module_dir; do
  directory="$(dirname -- "$module_dir")"
  while read -r first second third rest; do
    [[ -z "${first:-}" || "$first" == module || "$first" == plugin || "$first" == classname || "$first" == depends || "$first" == optional || "$first" == prefer || "$first" == typeinfo || "$first" == internal ]] && continue
    if [[ "$first" == singleton ]]; then
      file="${rest:-}"
    else
      file="${third:-}"
    fi
    [[ -z "$file" || "$file" == *.so ]] && continue
    [[ -f "$directory/$file" ]] || fail "$module_dir references missing file $directory/$file"
  done < "$module_dir"
done < <(find . -name qmldir -not -path './.git/*' -print)

rg -q '^module[[:space:]]+qs$' qmldir \
  || fail 'root qmldir no longer declares module qs'
if rg -n '^[[:space:]]*(singleton[[:space:]]+)?GlobalStates\b' qmldir; then
  fail 'root qmldir exports GlobalStates and can pull the inherited service graph into shell bootstrap'
fi

rg -q '^import "modules/valora/config"$' shell.qml \
  || fail 'shell.qml does not import native Valora config'
rg -q '^import "panelFamilies"$' shell.qml \
  || fail 'shell.qml does not import panel families'
rg -q 'active:[[:space:]]*ValoraConfig\.ready' shell.qml \
  || fail 'shell.qml is not gated by ValoraConfig readiness'
rg -q 'component:[[:space:]]*ValoraFamily[[:space:]]*\{' shell.qml \
  || fail 'shell.qml does not load ValoraFamily'

if rg -n \
  '^import "modules/common"|^import "services"|\bIllogicalImpulseFamily\b|\bPanelFamilyLoader\b|\bConfig\.|\bGlobalStates\.|\bMaterialThemeLoader\b|\bHyprsunset\b|\bFirstRunExperience\b|\bConflictKiller\b|\bCliphist\b|\bUpdates\b|\bLyricsService\b' \
  shell.qml; then
  fail 'shell bootstrap resolves inherited framework or services'
fi

family='panelFamilies/ValoraFamily.qml'
if rg -n '^import qs\.modules\.ii(\.|$)|\bValoraLegacyBridge\b|\bIllogicalImpulseFamily\b' "$family"; then
  fail 'ValoraFamily resolves a legacy presentation/bootstrap path'
fi

if [[ -e modules/valora/ValoraLegacyBridge.qml ]]; then
  fail 'retired ValoraLegacyBridge returned to the runtime tree'
fi
if rg -n '\bValoraLegacyBridge\b' modules/valora/qmldir; then
  fail 'native qmldir exports the retired compatibility bridge'
fi

active_surfaces=(
  ValoraBackground
  ValoraDesktopCanvas
  ValoraBar
  ValoraVerticalBar
  ValoraDock
  ValoraLock
  ValoraNotificationPopup
  ValoraOsd
  ValoraOnScreenKeyboard
  ValoraOverlay
  ValoraOverview
  ValoraPolkit
  ValoraRegionSelector
  ValoraScreenCorners
  ValoraScreenTranslator
  ValoraLauncher
  ValoraControlCenter
  ValoraSettings
  ValoraMediaOverlay
  ValoraWallpaperSelector
  ValoraDesktopMenu
  ValoraSessionScreen
  ValoraTaskManager
  ValoraDropShelfPanel
  ValoraScreenFrame
)
for surface in "${active_surfaces[@]}"; do
  rg -q "component:[[:space:]]*${surface}[[:space:]]*\\{" "$family" \
    || fail "ValoraFamily does not load $surface"
  rg -q "^${surface} .*${surface}\.qml$" modules/valora/qmldir \
    || fail "$surface is not registered in native qmldir"
done

rg -q '^ValoraRuntimeProbe .*ValoraRuntimeProbe.qml$' modules/valora/qmldir \
  || fail 'ValoraRuntimeProbe is not registered'
rg -q 'component:[[:space:]]*ValoraRuntimeProbe[[:space:]]*\{' "$family" \
  || fail 'ValoraFamily does not load the runtime probe'

active_root_files=()
for surface in "${active_surfaces[@]}"; do
  active_root_files+=("modules/valora/${surface}.qml")
done
for file in "${active_root_files[@]}"; do
  [[ -f "$file" ]] || fail "missing active root file: $file"
  if rg -n '^import qs\.modules\.common\.widgets(\.|$)|^import qs\.modules\.ii(\.|$)' "$file"; then
    fail "$file can resolve inherited widget/ii types during boot"
  fi
done

rg -q '^singleton ValoraState .*ValoraState.qml$' modules/valora/qmldir \
  || fail 'ValoraState is not registered'
rg -q '^singleton ValoraConfig .*ValoraConfig.qml$' modules/valora/config/qmldir \
  || fail 'ValoraConfig is not registered'
rg -q '^ValoraIcon .*ValoraIcon.qml$' modules/valora/qmldir \
  || fail 'ValoraIcon is not registered'
rg -q '^singleton ValoraDropShelf .*ValoraDropShelf.qml$' modules/valora/services/qmldir \
  || fail 'ValoraDropShelf is not registered'
rg -q '^singleton ValoraAutostart .*ValoraAutostart.qml$' modules/valora/services/qmldir \
  || fail 'ValoraAutostart is not registered'
rg -q '^singleton ValoraProcesses .*ValoraProcesses.qml$' modules/valora/services/qmldir \
  || fail 'ValoraProcesses is not registered'
rg -q '^singleton ValoraLyrics .*ValoraLyrics.qml$' modules/valora/services/qmldir \
  || fail 'ValoraLyrics is not registered'

if rg -n -i '\bniri\b|waffle|ricelin' modules/valora shell.qml "$family"; then
  fail 'Valora product runtime contains a non-target/legacy identity'
fi
rg -q '^import Quickshell\.Hyprland$' modules/valora/ValoraBar.qml \
  || fail 'native bar lost Hyprland integration'

while IFS= read -r qml; do
  if rg -q '^[[:space:]]*Singleton[[:space:]]*\{' "$qml"; then
    rg -q '^import[[:space:]]+Quickshell([[:space:]]|$)' "$qml" \
      || fail "$qml uses Singleton without importing Quickshell"
  fi
  if rg -q '\bConnections[[:space:]]*\{' "$qml"; then
    rg -q '^import (QtQuick|QtQml)([[:space:]]|;|$)' "$qml" \
      || fail "$qml uses Connections without QtQuick/QtQml"
  fi
  if rg -q '\b(IpcHandler|Process|StdioCollector|SplitParser)[[:space:]]*\{' "$qml"; then
    rg -q '^import Quickshell\.Io([[:space:]]|;|$)' "$qml" \
      || fail "$qml uses Quickshell.Io types without importing Quickshell.Io"
  fi
done < <(find modules/valora -type f -name '*.qml' -print)

# Lyrics network resolution belongs in an owned backend helper. Keep networking
# out of QML so UI state, request lifecycle and LRCLIB HTTP behavior stay separate.
rg -q 'Quickshell\.shellPath\("scripts/lyrics-resolve\.py"\)' modules/valora/services/ValoraLyrics.qml \
  || fail 'ValoraLyrics does not invoke the owned resolver backend'
if rg -n 'XMLHttpRequest|https://lrclib\.net/api' modules/valora/services/ValoraLyrics.qml; then
  fail 'ValoraLyrics regressed to direct QML HTTP requests'
fi
# Lyric payloads can be large. A resident singleton must evict old
# successful track records instead of growing for the entire login session.
lyrics='modules/valora/services/ValoraLyrics.qml'
for contract in \
  'readonly property int maxCacheEntries:[[:space:]]*64' \
  'property var cacheOrder:[[:space:]]*\[\]' \
  'function cachedRecord\(key: string\): var' \
  'function forgetCachedRecord\(key: string\): void' \
  'function rememberRecord\(key: string, record\): void' \
  'while \(order\.length > root\.maxCacheEntries\)' \
  'const oldestKey = order\.shift\(\)' \
  'delete root\.cache\[oldestKey\]' \
  'root\.cacheOrder = order' \
  'root\.rememberRecord\(key, compact\)' \
  'root\.cachedRecord\(key\)' \
  'root\.forgetCachedRecord\(key\)'; do
  rg -q "$contract" "$lyrics" || fail "lyrics cache lost bounded LRU contract: $contract"
done
[[ "$(rg -c 'root\.cache\[key\][[:space:]]*=' "$lyrics")" == 1 ]] \
  || fail 'lyrics cache has direct write paths outside the eviction policy'

python3 - scripts/lyrics-resolve.py <<'PY'
import pathlib
import sys
path = pathlib.Path(sys.argv[1])
compile(path.read_text(encoding="utf-8"), str(path), "exec")
PY

for route in \
  'ipc valoraLauncher toggle' \
  'ipc valoraMedia toggle' \
  'ipc valoraDesktop toggle' \
  'ipc wallpaperSelector toggle' \
  'ipc session toggle' \
  'ipc screenTranslator translate'; do
  rg -q "$route" scripts/valora || fail "CLI route missing: $route"
done

rg -q 'validate release' scripts/valora \
  || fail 'CLI usage does not expose live release validation'
rg -q '^find_release_validator\(\)' scripts/valora \
  || fail 'CLI does not resolve the installed live release validator'
rg -q '\$RUNTIME/scripts/release-live-check\.sh' scripts/valora \
  || fail 'CLI does not prefer the installed live release validator'
rg -q 'run_release_validator "\$@"' scripts/valora \
  || fail 'validate release route does not execute the release validator'

rg -q 'VALORA_CONFIG_FILE="\$VALORA_CONFIG/native\.json"' install/install-valora.sh \
  || fail 'installer does not use native.json as the authoritative config'
rg -q 'VALORA_AUTOSTART_FILE="\$VALORA_CONFIG/autostart\.conf"' install/install-valora.sh \
  || fail 'installer does not use native Valora autostart'
rg -q 'defaults/native\.json' install/install-valora.sh \
  || fail 'installer does not seed native schema defaults'
rg -q 'migrate-legacy-config\.py' install/install-valora.sh \
  || fail 'installer lost safe legacy conversion'
rg -q 'scripts/install-deps\.sh' install/install-valora.sh \
  || fail 'main installer is not using the Valora dependency installer'

# Nocturne Glass rules must stay scoped to designated floating layer surfaces.
for namespace in valora-control-center valora-launcher valora-overview valora-radio-panel; do
  rg -Fq "quickshell:$namespace" install/install-valora.sh \
    || fail "Nocturne Glass layer rule missing for $namespace"
done
rg -q 'hl\.layer_rule\(' install/install-valora.sh \
  || fail 'Hyprland Lua integration lost the scoped layer blur rules'
rg -q 'layerrule = blur on, match:namespace' install/install-valora.sh \
  || fail 'Hyprland 0.55–0.56 layer-rule syntax is missing'
rg -q 'layerrule = blur, quickshell:valora-control-center' install/install-valora.sh \
  || fail 'Hyprland <=0.54 layer-rule compatibility is missing'
for contract in \
  'layerrule = blur on, match:namespace ^quickshell:valora-radio-panel$' \
  'layerrule = blur, quickshell:valora-radio-panel' \
  'match = { namespace = "^quickshell:valora-radio-panel$" }'; do
  rg -Fq "$contract" install/install-valora.sh || fail "radio panel glass missing version-specific rule: $contract"
done
if rg -n 'quickshell:valora-(bar|settings|wallpaper-selector)' install/install-valora.sh; then
  fail 'Nocturne Glass must not blur Bar, Settings or Wallpaper Selector'
fi

if rg -n '^[[:space:]]+"(modules/common|modules/ii|services|panelFamilies/IllogicalImpulseFamily\.qml)"' install/install-valora.sh; then
  fail 'installer still requires inherited runtime trees'
fi
if rg -n '\bAUTOSTART_SOURCE_LINE\b' install/install-valora.sh; then
  fail 'installer can still source the retired Hyprland autostart path'
fi
if rg -n 'install-foundation-deps|sync-end4-foundation|git[[:space:]]+clone' install/install-valora.sh scripts/install-deps.sh scripts/valora; then
  fail 'normal install/doctor path executes upstream shell infrastructure'
fi

rg -q '"schemaVersion"[[:space:]]*:[[:space:]]*18' defaults/native.json \
  || fail 'native defaults are not schema v18'
python3 scripts/migrate-legacy-config.py --help >/dev/null

bash -n scripts/valora
bash -n tests/valora-audit.sh
bash -n tests/source-lineage-audit.sh
bash -n tests/product-branding-audit.sh
bash -n tests/theme-library-audit.sh
bash -n tests/nix-boundary-audit.sh
bash -n tests/runtime-payload-audit.sh
bash -n scripts/package-release.sh
bash -n scripts/release-live-check.sh
bash -n tests/runtime-surface-boundary-audit.sh
bash -n tests/phase4-visible-runtime-audit.sh
bash -n scripts/phase4-live-check.sh
bash -n tests/multimonitor-boundary-audit.sh
bash -n tests/fullscreen-boundary-audit.sh
bash -n tests/primary-surface-boundary-audit.sh
bash -n tests/overview-pointer-boundary-audit.sh
bash -n tests/privacy-performance-audit.sh
bash -n tests/sidebar-performance-audit.sh
bash -n tests/bluetooth-performance-audit.sh
bash -n tests/easyeffects-performance-audit.sh
bash -n tests/keyboard-layout-boundary-audit.sh
bash -n tests/desktop-widget-boundary-audit.sh
bash -n tests/wallpaper-studio-audit.sh
bash -n scripts/install-deps.sh
bash -n scripts/screen-translate.sh
bash -n scripts/region-ocr.sh
bash -n scripts/region-search.sh
bash -n scripts/videos/record.sh
bash -n install/install-valora.sh

bash tests/source-lineage-audit.sh
bash tests/product-branding-audit.sh
bash tests/theme-library-audit.sh
bash tests/nix-boundary-audit.sh
bash tests/phase4-visible-runtime-audit.sh
bash tests/multimonitor-boundary-audit.sh
bash tests/fullscreen-boundary-audit.sh
bash tests/primary-surface-boundary-audit.sh
bash tests/overview-pointer-boundary-audit.sh
bash tests/privacy-performance-audit.sh
bash tests/sidebar-performance-audit.sh
bash tests/bluetooth-performance-audit.sh
bash tests/easyeffects-performance-audit.sh
bash tests/keyboard-layout-boundary-audit.sh
bash tests/desktop-widget-boundary-audit.sh
bash tests/wallpaper-studio-audit.sh

printf 'valora-audit: native bootstrap, source lineage, release CLI, coordinated Task Manager, owned lyrics resolver, Phase 4 runtime contract, overview routing, multi-monitor/fullscreen behavior and native release boundaries are valid\n'