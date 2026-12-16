#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() {
  printf 'osk-boundary-audit: %s\n' "$*" >&2
  exit 1
}

osk='modules/valora/ValoraOnScreenKeyboard.qml'
content='modules/valora/ValoraOskContent.qml'
key='modules/valora/ValoraOskKey.qml'
layout='modules/valora/osk/layouts.js'
ydotool='modules/valora/services/ValoraYdotool.qml'
config='modules/valora/config/ValoraConfig.qml'
family='panelFamilies/ValoraFamily.qml'
state='modules/valora/ValoraState.qml'
qmldir='modules/valora/qmldir'
services_qmldir='modules/valora/services/qmldir'
features='install/arch/features.txt'

for path in "$osk" "$content" "$key" "$layout" "$ydotool" "$config" "$family" "$state" "$qmldir" "$services_qmldir" "$features"; do
  [[ -f "$path" ]] || fail "missing native OSK path: $path"
done

for registration in \
  '^ValoraOskKey .*ValoraOskKey.qml$' \
  '^ValoraOskContent .*ValoraOskContent.qml$' \
  '^ValoraOnScreenKeyboard .*ValoraOnScreenKeyboard.qml$'; do
  rg -q "$registration" "$qmldir" || fail "missing native OSK registration: $registration"
done
rg -q '^singleton ValoraYdotool .*ValoraYdotool.qml$' "$services_qmldir" \
  || fail 'ValoraYdotool is not registered in native services'

for symbol in \
  'ValoraState\.oskOpen' \
  'ValoraState\.screenLocked' \
  'ValoraConfig\.oskPinned' \
  'ValoraConfig\.oskLayout' \
  'ValoraYdotool\.releaseAllKeys' \
  'onScreenLockedChanged' \
  'IpcHandler[[:space:]]*\{' \
  'target:[[:space:]]*"osk"' \
  'name:[[:space:]]*"oskToggle"' \
  'WlrLayer\.Overlay'; do
  rg -q "$symbol" "$osk" || fail "native OSK lost runtime contract: $symbol"
done

for config_symbol in \
  'property bool oskPinned:' \
  'property string oskLayout:' \
  'osk:[[:space:]]*\{' \
  'onOskPinnedChanged:[[:space:]]*scheduleSave\(\)' \
  'onOskLayoutChanged:[[:space:]]*scheduleSave\(\)'; do
  rg -q "$config_symbol" "$config" || fail "native config lost OSK persistence contract: $config_symbol"
done

for file in "$osk" "$content" "$key" "$ydotool"; do
  if rg -n '^import qs$|^import qs\.services$|^import qs\.modules\.common|^import qs\.modules\.ii|\bConfig\.|\bGlobalStates\.|\bAppearance\.|\bYdotool\.' "$file"; then
    fail "$file regressed to inherited OSK framework/services"
  fi
done

rg -q '^import qs\.modules\.valora\.config$' "$osk" || fail 'native OSK does not import Valora config'
rg -q 'ValoraYdotool\.press' "$key" || fail 'native key does not press through ValoraYdotool'
rg -q 'ValoraYdotool\.release' "$key" || fail 'native key does not release through ValoraYdotool'
rg -q 'import "osk/layouts\.js" as Layouts' "$content" || fail 'native OSK does not own its layout data'
rg -q 'Quickshell\.execDetached' "$ydotool" || fail 'ValoraYdotool does not own ydotool execution'
rg -q '"ydotool"' "$ydotool" || fail 'ValoraYdotool lost executable contract'
rg -q '^ydotool$' "$features" || fail 'Arch feature dependencies do not include ydotool'

rg -q 'property bool oskOpen:' "$state" || fail 'ValoraState does not own OSK open state'
rg -q 'property bool screenLocked:' "$state" || fail 'ValoraState does not expose lock state to native OSK'
rg -q 'component:[[:space:]]*ValoraOnScreenKeyboard[[:space:]]*\{' "$family" \
  || fail 'ValoraFamily does not load native OSK'
if rg -n '^import qs\.modules\.ii\.onScreenKeyboard$|component:[[:space:]]*OnScreenKeyboard[[:space:]]*\{' "$family"; then
  fail 'legacy OnScreenKeyboard is active in ValoraFamily'
fi

printf 'osk-boundary-audit: native keyboard UI, persisted preferences, lock-time key release, ydotool service and layout data have no legacy reference requirement\n'
