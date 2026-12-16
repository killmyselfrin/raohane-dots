#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() {
  printf 'polkit-boundary-audit: %s\n' "$*" >&2
  exit 1
}

family='panelFamilies/ValoraFamily.qml'
polkit='modules/valora/ValoraPolkit.qml'
qmldir='modules/valora/qmldir'

[[ -f "$polkit" ]] || fail 'ValoraPolkit.qml is missing'
rg -q '^ValoraPolkit .*ValoraPolkit.qml$' "$qmldir" \
  || fail 'ValoraPolkit is not registered in the native module'
rg -q 'component: ValoraPolkit \{\}' "$family" \
  || fail 'ValoraFamily does not load the native Polkit surface'
if rg -n '^import qs\.modules\.ii\.polkit$|component: Polkit \{\}' "$family"; then
  fail 'ValoraFamily regressed to the inherited Polkit surface'
fi

for symbol in \
  '^import Quickshell\.Services\.Polkit$' \
  '\bPolkitAgent[[:space:]]*\{' \
  'isResponseRequired' \
  'responseVisible' \
  'supplementaryMessage' \
  'supplementaryIsError' \
  'onIsResponseRequiredChanged' \
  'onInputPromptChanged' \
  'onAuthenticationFailed' \
  'onAuthenticationSucceeded' \
  'onAuthenticationRequestCancelled' \
  'cancelAuthenticationRequest\(\)' \
  '\.submit\(inputField\.text\)' \
  'WlrKeyboardFocus\.Exclusive'; do
  rg -q "$symbol" "$polkit" || fail "ValoraPolkit lost required native/multi-turn contract: $symbol"
done

rg -q 'interactionAvailable:.*isResponseRequired.*!root\.submitting' "$polkit" \
  || fail 'Polkit interaction state is not tied to the active AuthFlow prompt'
rg -q 'function preparePrompt\(\)' "$polkit" \
  || fail 'Polkit multi-turn prompt reset helper is missing'

if rg -n '^import qs$|^import qs\.services$|modules\.common|PolkitService|FullscreenPolkitWindow|MaterialSymbol|\bAppearance\.|\bConfig\.|\bGlobalStates\.' "$polkit"; then
  fail 'ValoraPolkit depends on inherited service/common/UI framework'
fi

printf 'polkit-boundary-audit: native Polkit agent supports queued/multi-turn AuthFlow prompts, supplementary messages and cancellation\n'