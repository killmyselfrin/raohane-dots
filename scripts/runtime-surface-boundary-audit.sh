#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() {
  printf 'runtime-surface-boundary-audit: %s\n' "$*" >&2
  exit 1
}

shell='shell.qml'
family='panelFamilies/ValoraFamily.qml'
qmldir='modules/valora/qmldir'
services_qmldir='modules/valora/services/qmldir'
required='install/arch/required.txt'
features='install/arch/features.txt'
translator_backend='scripts/screen-translate.sh'
translation_service='modules/valora/services/ValoraScreenTranslation.qml'
surface_router='modules/valora/ValoraSurfaceRouter.qml'
region_ocr_backend='scripts/region-ocr.sh'
region_search_backend='scripts/region-search.sh'

aoverlay='modules/valora/ValoraOverlay.qml'

native_surfaces=(
  modules/valora/ValoraOverlay.qml
  modules/valora/ValoraRegionSelector.qml
  modules/valora/ValoraScreenTranslator.qml
  modules/valora/ValoraVerticalBar.qml
  modules/valora/ValoraDropShelfPanel.qml
  modules/valora/ValoraDesktopMenu.qml
  modules/valora/ValoraBackground.qml
  modules/valora/ValoraDesktopCanvas.qml
  modules/valora/services/ValoraDropShelf.qml
  "$translation_service"
)

active_roots=(
  modules/valora/ValoraBackground.qml
  modules/valora/ValoraDesktopCanvas.qml
  modules/valora/ValoraBar.qml
  modules/valora/ValoraVerticalBar.qml
  modules/valora/ValoraDock.qml
  modules/valora/ValoraLock.qml
  modules/valora/ValoraNotificationPopup.qml
  modules/valora/ValoraOsd.qml
  modules/valora/ValoraOnScreenKeyboard.qml
  modules/valora/ValoraOverlay.qml
  modules/valora/ValoraOverview.qml
  modules/valora/ValoraPolkit.qml
  modules/valora/ValoraRegionSelector.qml
  modules/valora/ValoraScreenCorners.qml
  modules/valora/ValoraScreenTranslator.qml
  modules/valora/ValoraLauncher.qml
  modules/valora/ValoraControlCenter.qml
  modules/valora/ValoraSettings.qml
  modules/valora/ValoraMediaOverlay.qml
  modules/valora/ValoraWallpaperSelector.qml
  modules/valora/ValoraDesktopMenu.qml
  modules/valora/ValoraSessionScreen.qml
  modules/valora/ValoraDropShelfPanel.qml
  modules/valora/ValoraScreenFrame.qml
)

for path in "$shell" "$family" "$qmldir" "$services_qmldir" "$required" "$features" "$translator_backend" "$surface_router" "$region_ocr_backend" "$region_search_backend" "${native_surfaces[@]}" "${active_roots[@]}"; do
  [[ -f "$path" ]] || fail "missing native runtime surface path: $path"
done

rg -q 'active:[[:space:]]*ValoraConfig\.ready' "$shell" \
  || fail 'shell.qml is not gated by native ValoraConfig readiness'
rg -q 'component:[[:space:]]*ValoraFamily[[:space:]]*\{' "$shell" \
  || fail 'shell.qml no longer resolves ValoraFamily'

if rg -n \
  '^import "modules/common"|^import "services"|\bIllogicalImpulseFamily\b|\bPanelFamilyLoader\b|\bConfig\.|\bMaterialThemeLoader\b|\bHyprsunset\b|\bFirstRunExperience\b|\bConflictKiller\b|\bCliphist\b|\bUpdates\b|\bLyricsService\b|\bWallpapers\.load\b' \
  "$shell"; then
  fail 'shell.qml can resolve inherited bootstrap framework/services'
fi

if rg -n '\bValoraLegacyBridge\b' "$family"; then
  fail 'ValoraFamily still resolves the legacy bridge during startup'
fi

if rg -n '^import qs\.modules\.ii(\.|$)' "$family"; then
  fail 'ValoraFamily still imports inherited modules/ii presentation code'
fi

for legacy_type in Overlay RegionSelector ScreenTranslator SidebarLeft VerticalBar DropShelfPanel; do
  if rg -n "component:[[:space:]]*${legacy_type}[[:space:]]*\\{" "$family"; then
    fail "ValoraFamily still instantiates inherited ${legacy_type}"
  fi
done

for native_type in \
  ValoraOverlay \
  ValoraRegionSelector \
  ValoraScreenTranslator \
  ValoraVerticalBar \
  ValoraDropShelfPanel; do
  rg -q "^${native_type} .*${native_type}\.qml$" "$qmldir" \
    || fail "missing native runtime registration: ${native_type}"
  rg -q "component:[[:space:]]*${native_type}[[:space:]]*\\{" "$family" \
    || fail "ValoraFamily does not load ${native_type}"
done

rg -q '^singleton ValoraDropShelf .*ValoraDropShelf.qml$' "$services_qmldir" \
  || fail 'ValoraDropShelf is not registered in native services'
rg -q '^singleton ValoraScreenTranslation .*ValoraScreenTranslation.qml$' "$services_qmldir" \
  || fail 'ValoraScreenTranslation is not registered in native services'

for file in "${native_surfaces[@]}"; do
  if rg -n '^import qs$|^import qs\.services$|^import qs\.modules\.common|^import qs\.modules\.ii|\bConfig\.|\bGlobalStates\.|\bAppearance\.' "$file"; then
    fail "$file regressed to inherited runtime framework"
  fi
done

for file in "${active_roots[@]}"; do
  if rg -n '^import qs\.modules\.common\.widgets(\.|$)|^import qs\.modules\.ii(\.|$)' "$file"; then
    fail "$file can resolve inherited widget/ii types during boot"
  fi
done

if rg -n '\bMaterialSymbol[[:space:]]*\{' modules/valora/ValoraDesktopMenu.qml; then
  fail 'ValoraDesktopMenu regressed to inherited MaterialSymbol instead of ValoraIcon'
fi

for contract in \
  'ValoraState\.overlayOpen' \
  'running:[[:space:]]*ValoraState\.overlayOpen' \
  'target:[[:space:]]*"overlay"' \
  'name:[[:space:]]*"overlayToggle"'; do
  rg -q "$contract" "$aoverlay" \
    || fail "native overlay lost contract: $contract"
done
if rg -n 'running:[[:space:]]*true' "$aoverlay"; then
  fail 'hidden overlay can keep an unconditional repeating timer alive'
fi

for contract in \
  'target:[[:space:]]*"region"' \
  'name:[[:space:]]*"regionScreenshot"' \
  'name:[[:space:]]*"regionSearch"' \
  'name:[[:space:]]*"regionOcr"' \
  'name:[[:space:]]*"regionRecord"' \
  'region-search\.sh' \
  'region-ocr\.sh' \
  'ValoraPaths.*videos/record\.sh'; do
  rg -q "$contract" modules/valora/ValoraRegionSelector.qml \
    || fail "native region capture lost contract: $contract"
done
if rg -n 'OCR is still being migrated|Native OCR is still being migrated' modules/valora/ValoraRegionSelector.qml; then
  fail 'native region OCR regressed to a migration placeholder'
fi

for tool in grim slurp wf-recorder; do
  rg -q "^${tool}$" "$features" || fail "feature package manifest lost ${tool}"
done
rg -q '^wl-clipboard$' "$required" || fail 'required package manifest lost wl-clipboard'
rg -q '^xdg-utils$' "$required" || fail 'required package manifest lost xdg-utils for image-search handoff'

for package in tesseract tesseract-data-eng tesseract-data-rus translate-shell; do
  rg -q "^${package}$" "$features" || fail "screen translation/OCR package manifest lost ${package}"
done

for command in slurp grim tesseract wl-copy; do
  rg -q "for command in .*${command}" "$region_ocr_backend" \
    || rg -q "${command}" "$region_ocr_backend" \
    || fail "region OCR backend lost command contract: ${command}"
done
rg -q 'wl-copy --type text/plain' "$region_ocr_backend" \
  || fail 'region OCR backend no longer copies recognized text'
rg -q 'tesseract .* -l eng\+rus' "$region_ocr_backend" \
  || fail 'region OCR backend lost English/Russian OCR languages'

for command in slurp grim wl-copy xdg-open; do
  rg -q "${command}" "$region_search_backend" \
    || fail "region image-search backend lost command contract: ${command}"
done
rg -q 'https://lens\.google\.com/' "$region_search_backend" \
  || fail 'region image-search backend lost Lens handoff'
rg -q 'wl-copy --type image/png' "$region_search_backend" \
  || fail 'region image-search backend no longer places capture in clipboard'

rg -q 'for command in slurp grim tesseract trans python3; do' "$translator_backend" \
  || fail 'screen translation backend lost required command list'
rg -q 'command -v "\$command"' "$translator_backend" \
  || fail 'screen translation backend lost generic command probe'

# Translation is a cross-lifetime transaction: backend process/state belongs to
# a resident service, public invocation belongs to the resident surface router,
# and the full-screen presentation only consumes state and emits user intents.
for contract in \
  'scripts/screen-translate\.sh' \
  'function start\(\): bool' \
  'property bool awaitingResult:' \
  'signal translationFinished\(\)' \
  'Process[[:space:]]*\{' \
  'StdioCollector[[:space:]]*\{'; do
  rg -q "$contract" "$translation_service" \
    || fail "screen translation service lost transaction contract: $contract"
done
for contract in \
  'target:[[:space:]]*"screenTranslator"' \
  'function translate\(\): void' \
  'name:[[:space:]]*"screenTranslate"' \
  'ValoraScreenTranslation\.start\(\)' \
  'function onTranslationFinished\(\): void'; do
  rg -q "$contract" "$surface_router" \
    || fail "resident screen translation router lost contract: $contract"
done
for contract in \
  'function startTranslation\(\): void' \
  'ValoraScreenTranslation\.' \
  'Quickshell\.clipboardText' \
  'ScreencopyView[[:space:]]*\{'; do
  rg -q "$contract" modules/valora/ValoraScreenTranslator.qml \
    || fail "screen translator presentation lost contract: $contract"
done
if rg -n 'Quickshell\.Io|Process[[:space:]]*\{|StdioCollector[[:space:]]*\{|target:[[:space:]]*"screenTranslator"|name:[[:space:]]*"screenTranslate"' modules/valora/ValoraScreenTranslator.qml; then
  fail 'on-demand screen translator presentation regained resident backend/entrypoint ownership'
fi

bash -n "$region_ocr_backend"
bash -n "$region_search_backend"
bash -n "$translator_backend"

for contract in \
  'ValoraDropShelf\.addItems' \
  'ValoraDropShelf\.copyAll' \
  'ValoraDropShelf\.clear' \
  'ValoraDropShelf\.hide'; do
  rg -q "$contract" modules/valora/ValoraDropShelfPanel.qml \
    || fail "native drop shelf panel lost contract: $contract"
done
rg -q 'wl-copy --type text/uri-list' modules/valora/services/ValoraDropShelf.qml \
  || fail 'native drop shelf backend lost clipboard transfer contract'

for contract in \
  'ValoraState\.desktopMenuOpen' \
  'ValoraConfig\.wallpaperPath' \
  'ValoraWallpapers\.randomFromCurrentFolder' \
  'ValoraDropShelf\.show' \
  'ValoraIcon[[:space:]]*\{'; do
  rg -q "$contract" modules/valora/ValoraDesktopMenu.qml \
    || fail "native desktop menu lost contract: $contract"
done

# Primary panel motion is a single policy: shell entry can be slower than
# exit, Game Mode/reduced-motion skips expensive transforms, and the on-demand
# loader must not destroy Launcher/Settings/Control Center mid-exit.
motion='modules/valora/ValoraMotion.qml'
registry='modules/valora/ValoraSurfaceRegistry.qml'
loader='modules/valora/ValoraPanelLoader.qml'
for symbol in 'panelMotionEnabled' 'panelTransformEnabled' 'panelEnterDuration' 'panelExitDuration' 'panelHoldDuration' 'ValoraPerformance.gameModeActive'; do
  rg -Fq "$symbol" "$motion" || fail "shared panel motion lost $symbol"
done
rg -q 'ValoraMotion\.panelHoldDuration' "$loader" \
  || fail 'lazy loader can unload a panel before its exit motion completes'
rg -Uq '"launcher":[[:space:]]*\{[^}]*deferredUnload:[[:space:]]*true' "$registry" \
  || fail 'launcher exit animation is truncated by immediate unload'
for spec in \
  'ValoraLauncher.qml:launcher:Launcher' \
  'ValoraControlCenter.qml:panelSurface:ControlCenter' \
  'ValoraSettings.qml:workspace:Settings'; do
  IFS=: read -r file surface signal <<< "$spec"
  path="modules/valora/$file"
  for symbol in "on${signal}OpenChanged" 'ValoraMotion.panelEnterDuration' 'ValoraMotion.panelExitDuration' 'ValoraMotion.panelHoldDuration' 'ValoraMotion.panelMotionEnabled' 'ValoraMotion.panelTransformEnabled'; do
    rg -Fq "$symbol" "$path" || fail "$file lost panel motion/lifetime contract: $symbol"
  done
done
for path in modules/valora/ValoraLauncher.qml modules/valora/ValoraSettings.qml modules/valora/ValoraControlCenter.qml; do
  rg -q 'visible:[[:space:]]*(heldVisible|presented)' "$path" \
    || fail "$path unmaps its layer before exit transition"
done

printf 'runtime-surface-boundary-audit: native bootstrap, idle-safe overlay, service-backed translation, capture/OCR/search and active family boundaries are valid\n'
