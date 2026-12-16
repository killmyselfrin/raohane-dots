#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() {
  printf 'notification-boundary-audit: %s\n' "$*" >&2
  exit 1
}

card='modules/valora/ValoraNotificationCard.qml'
center='modules/valora/ValoraNotificationCenter.qml'
popup='modules/valora/ValoraNotificationPopup.qml'

for file in "$card" "$center" "$popup"; do
  [[ -f "$file" ]] || fail "missing notification surface: $file"
  rg -q 'ValoraNotifications\.' "$file" \
    || fail "$file does not consume ValoraNotifications"
done

for file in "$card" "$center"; do
  rg -q 'ValoraIcon[[:space:]]*\{' "$file" \
    || fail "$file does not use ValoraIcon"
done

controlCenter='modules/valora/ValoraControlCenter.qml'
[[ -f "$controlCenter" ]] || fail "missing Control Center surface"
if sed -n '/function onControlCenterOpenChanged/,/^        }/p' "$controlCenter" | rg -q 'markAllRead'; then
  fail 'opening Control Center must not silently mark notifications as read'
fi

for symbol in 'ValoraState\.controlCenterOpen' 'ValoraConfig\.barBottom'; do
  rg -q "$symbol" "$popup" || fail "notification popup lost native state/config: $symbol"
done

if rg -n '^import qs$|^import qs\.services$|^import qs\.modules\.common|\bMaterialSymbol[[:space:]]*\{|\bGlobalStates\.|\bConfig\.' "$card" "$center" "$popup"; then
  fail 'notification UI regressed to inherited common/config/state/services'
fi

printf 'notification-boundary-audit: card, center and popup framework dependencies are Valora-owned\n'
