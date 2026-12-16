#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() {
  printf 'phase4-visible-runtime-audit: %s\n' "$*" >&2
  exit 1
}

family='panelFamilies/ValoraFamily.qml'
qmldir='modules/valora/qmldir'
services_qmldir='modules/valora/services/qmldir'
config='modules/valora/config/ValoraConfig.qml'
settings='modules/valora/ValoraSettings.qml'
settings_content='modules/valora/ValoraSettingsContentV3.qml'
settings_navigation='modules/valora/ValoraSettingsNavigation.qml'
settings_header='modules/valora/ValoraSettingsPageHeader.qml'
settings_registry='modules/valora/ValoraSettingsPageRegistry.qml'
settings_router='modules/valora/ValoraSettingsRouter.qml'
settings_search='modules/valora/ValoraSettingsSearch.qml'
surface_router='modules/valora/ValoraSurfaceRouter.qml'
translation_service='modules/valora/services/ValoraScreenTranslation.qml'
runtime_probe='modules/valora/ValoraRuntimeProbe.qml'
runtime_smoke='scripts/runtime-smoke-check.sh'
live_check='scripts/phase4-live-check.sh'
cli='scripts/valora'

phase4_surfaces=(
  modules/valora/ValoraBackground.qml
  modules/valora/ValoraDesktopCanvas.qml
  modules/valora/ValoraOverview.qml
  modules/valora/ValoraDock.qml
  modules/valora/ValoraMediaOverlay.qml
  modules/valora/ValoraLock.qml
  modules/valora/ValoraLockContext.qml
  modules/valora/ValoraLockSurface.qml
  modules/valora/ValoraBar.qml
  modules/valora/ValoraVerticalBar.qml
  modules/valora/ValoraOverlay.qml
  modules/valora/ValoraRegionSelector.qml
  modules/valora/ValoraScreenTranslator.qml
  modules/valora/ValoraScreenFrame.qml
  modules/valora/ValoraScreenCorners.qml
  modules/valora/ValoraDropShelfPanel.qml
  modules/valora/ValoraOnScreenKeyboard.qml
  "$settings"
  "$settings_content"
  "$settings_navigation"
  "$settings_header"
  "$settings_registry"
  "$settings_router"
  "$settings_search"
  "$surface_router"
  "$runtime_probe"
)

for path in "$family" "$qmldir" "$services_qmldir" "$config" "$translation_service" "$runtime_smoke" "$live_check" "$cli" "${phase4_surfaces[@]}"; do
  [[ -f "$path" ]] || fail "missing Phase 4 path: $path"
done

for retired in modules/ii modules/common services GlobalStates.qml; do
  [[ ! -e "$retired" ]] || fail "retired runtime source returned: $retired"
done

if rg -n '^import qs\.modules\.ii|^import qs\.modules\.common|^import qs\.services$|\bGlobalStates\.|\bValoraLegacyBridge\b' \
  "${phase4_surfaces[@]}" "$family"; then
  fail 'Phase 4 surface graph resolves inherited runtime code'
fi

for type in \
  ValoraBackground ValoraDesktopCanvas ValoraOverview ValoraDock \
  ValoraMediaOverlay ValoraLock ValoraVerticalBar ValoraOverlay \
  ValoraRegionSelector ValoraScreenTranslator \
  ValoraScreenFrame ValoraScreenCorners ValoraDropShelfPanel \
  ValoraOnScreenKeyboard ValoraSettings ValoraRuntimeProbe; do
  rg -q "^${type} .*${type}\.qml$" "$qmldir" \
    || fail "Phase 4 type is not registered: $type"
  rg -q "component:[[:space:]]*${type}[[:space:]]*\\{" "$family" \
    || fail "active family does not load Phase 4 type: $type"
done
for type in ValoraSettingsNavigation ValoraSettingsPageHeader; do
  rg -q "^${type} .*${type}\.qml$" "$qmldir" \
    || fail "Settings architecture type is not registered: $type"
done
rg -q '^singleton ValoraSettingsRouter .*ValoraSettingsRouter.qml$' "$qmldir" \
  || fail 'Settings router is not registered'
rg -q '^singleton ValoraScreenTranslation .*ValoraScreenTranslation.qml$' "$services_qmldir" \
  || fail 'screen translation service is not registered'
rg -q 'ValoraSettingsNavigation[[:space:]]*\{' "$settings_content" \
  || fail 'Settings coordinator lost extracted navigation'
rg -q 'ValoraSettingsPageHeader[[:space:]]*\{' "$settings_content" \
  || fail 'Settings coordinator lost extracted page header'

rg -q 'WlSessionLock[[:space:]]*\{' modules/valora/ValoraLock.qml \
  || fail 'native Lock lost WlSessionLock'
rg -q 'function status\(\): string' modules/valora/ValoraLock.qml \
  || fail 'native Lock lost runtime status IPC'
rg -q 'PamContext[[:space:]]*\{' modules/valora/ValoraLockContext.qml \
  || fail 'native Lock lost PAM transaction'

for file in modules/valora/ValoraBar.qml modules/valora/ValoraVerticalBar.qml; do
  for symbol in \
    'monitorHasFullscreen' \
    'fullscreenSuppressed' \
    'ValoraConfig\.barShowOnSuper' \
    'ValoraState\.superDown' \
    'target:[[:space:]]*"bar"' \
    'function mode\(\): string' \
    'name:[[:space:]]*"barToggle"'; do
    rg -q "$symbol" "$file" || fail "$file lost Phase 4 bar contract: $symbol"
  done
done
rg -q 'return[[:space:]]+"horizontal"' modules/valora/ValoraBar.qml \
  || fail 'horizontal bar lost runtime mode identity'
rg -q 'return[[:space:]]+"vertical"' modules/valora/ValoraVerticalBar.qml \
  || fail 'vertical bar lost runtime mode identity'

for file in \
  modules/valora/ValoraOverlay.qml \
  modules/valora/ValoraRegionSelector.qml \
  modules/valora/ValoraScreenTranslator.qml \
  modules/valora/ValoraScreenFrame.qml \
  modules/valora/ValoraScreenCorners.qml \
  modules/valora/ValoraDropShelfPanel.qml; do
  [[ -s "$file" ]] || fail "empty Phase 4 chrome/capture surface: $file"
done
rg -q 'region-ocr\.sh' modules/valora/ValoraRegionSelector.qml \
  || fail 'region selector lost native OCR backend'
rg -q 'region-search\.sh' modules/valora/ValoraRegionSelector.qml \
  || fail 'region selector lost native image-search backend'
rg -q 'screen-translate\.sh' "$translation_service" \
  || fail 'screen translation service lost native translation backend'
rg -q 'ValoraScreenTranslation\.' modules/valora/ValoraScreenTranslator.qml \
  || fail 'screen translator presentation no longer consumes the native translation service'
if rg -n -i 'still being migrated|migration placeholder|temporary compatibility' \
  modules/valora/ValoraRegionSelector.qml modules/valora/ValoraScreenTranslator.qml \
  modules/valora/ValoraVerticalBar.qml; then
  fail 'Phase 4 visible surface regressed to migration-only UX'
fi

rg -q '^ValoraSettingsSearch .*ValoraSettingsSearch.qml$' "$qmldir" \
  || fail 'global Settings search is not registered'
rg -q '^singleton ValoraSettingsPageRegistry .*ValoraSettingsPageRegistry.qml$' "$qmldir" \
  || fail 'Settings page registry is not registered'
rg -q 'ValoraSettingsSearch[[:space:]]*\{' "$settings" \
  || fail 'Settings window does not consume native global search'
rg -q 'Qt\.ControlModifier' "$settings" \
  || fail 'Settings lost Ctrl+F search focus shortcut'

# Settings presentation is on-demand. Public IPC and compositor entrypoints must
# remain resident in ValoraSurfaceRouter, while page resolution and cold-open
# route state stay in ValoraSettingsRouter. Never duplicate those entrypoints
# inside the heavy Settings presentation merely to satisfy an audit.
for contract in \
  'target:[[:space:]]*"settings"' \
  'function page\(page: string\): void' \
  'function status\(\): string' \
  'ValoraSettingsRouter\.request\(page, ""\)' \
  'name:[[:space:]]*"settingsToggle"'; do
  rg -q "$contract" "$surface_router" \
    || fail "resident Settings surface router lost contract: $contract"
done
if rg -n 'target:[[:space:]]*"settings"|name:[[:space:]]*"settingsToggle"' "$settings"; then
  fail 'lazy Settings presentation regained duplicate resident IPC/shortcut ownership'
fi
for contract in \
  'property string requestedPageKey:' \
  'property string requestedControlKey:' \
  'property int routeRevision:' \
  'function rememberRoute\(' \
  'function acknowledgeRoute\(' \
  'root\.pageRequested\(page\.key, controlKey\)' \
  'ValoraState\.setPrimaryOpen\("settings", true\)'; do
  rg -q "$contract" "$settings_router" \
    || fail "Settings router lost cold-route state contract: $contract"
done
for contract in \
  'function restoreRememberedRoute\(\): bool' \
  'ValoraSettingsRouter\.requestedPageKey' \
  'ValoraSettingsRouter\.requestedControlKey' \
  'ValoraSettingsRouter\.acknowledgeRoute\(revision\)'; do
  rg -q "$contract" "$settings_content" \
    || fail "Settings coordinator lost cold-route restore contract: $contract"
done

rg -q 'ValoraSettingsRouter\.requestSearch\(entry\.section, entry\.key\)' "$settings_search" \
  || fail 'Settings search does not route exact native controls through the router'
rg -q 'function requestSearch\(section: string, key: string\): bool' "$settings_router" \
  || fail 'Settings router lost search-route contract'
rg -q 'ValoraSettingsPageRegistry\.searchEntries\(\)' "$settings_search" \
  || fail 'Settings search does not consume the page registry'

mapfile -t registry_keys < <(rg -o 'type:[[:space:]]*"(toggle|number|text|choice)",[[:space:]]*key:[[:space:]]*"[A-Za-z0-9_]+"' "$settings_registry" \
  | sed -E 's/.*key:[[:space:]]*"([A-Za-z0-9_]+)"/\1/' | sort -u)
[[ "${#registry_keys[@]}" -gt 0 ]] || fail 'Settings registry exposes no native control keys'
for key in "${registry_keys[@]}" themePreset barModuleLayout desktopWidgetsLayout; do
  rg -q "property [^:]+ ${key}:" "$config" \
    || fail "Settings registry points to non-native config key: $key"
done

for symbol in \
  'target:[[:space:]]*"runtime"' \
  'function phase4\(\): string' \
  'function monitors\(\): string' \
  'focusedMonitor' \
  'bar:' 'lock:' 'settings:' 'chrome:' 'capture:' \
  'ValoraConfig\.barVertical' \
  'ValoraState\.screenLocked' \
  'ValoraState\.screenTranslatorOpen' \
  'ValoraDropShelf\.open' \
  'dropShelfOpen:'; do
  rg -q "$symbol" "$runtime_probe" || fail "runtime probe lost contract: $symbol"
done

for symbol in \
  'qs -c "\$QS_CONFIG" ipc call runtime phase4' \
  'ActiveEnterTimestamp' \
  '--log-file' \
  '--strict-logs' \
  'QQmlApplicationEngine failed to load' \
  'is not a type' \
  'ReferenceError:' \
  'TypeError:' \
  'Detected anchors on an item that is managed by a layout' \
  'Runtime smoke validation:'; do
  rg -q -- "$symbol" "$runtime_smoke" || fail "runtime smoke validator lost contract: $symbol"
done
bash -n "$runtime_smoke"

for symbol in \
  'phase4_json' \
  'ipc runtime phase4' \
  '--exercise' \
  '--vertical' \
  '--lock' \
  '--capture' \
  '--translate' \
  '--full' \
  'wait_for_bar_mode' \
  'set_config_vertical' \
  'restore_vertical_config' \
  'trap cleanup EXIT' \
  'ipc dropShelf open' \
  'ipc bar close' \
  'ipc bar open' \
  'ipc lock activate' \
  'ipc region screenshot' \
  'ipc screenTranslator translate' \
  'retired compatibility source trees are absent' \
  'Phase 4 live validation: PASS'; do
  rg -q -- "$symbol" "$live_check" || fail "live Phase 4 validator lost contract: $symbol"
done
bash -n "$live_check"

for symbol in \
  'doctor \[all\|graphics\|deps\|services\|runtime\|performance\|phase4\]' \
  'validate phase4' \
  'find_phase4_validator' \
  'run_phase4_validator' \
  '^[[:space:]]*phase4\)' \
  'run_phase4_validator "\$@"'; do
  rg -q "$symbol" "$cli" || fail "Valora CLI lost Phase 4 route: $symbol"
done

printf 'phase4-visible-runtime-audit: native visible surfaces, service-backed screen translation, bar parity, runtime probe, runtime smoke diagnostics, extracted Settings navigation/header, resident Settings IPC, cold-route restore and full live validation workflow are valid\n'
