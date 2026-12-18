#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() {
  printf 'graphics-driver-boundary-audit: %s\n' "$*" >&2
  exit 1
}

probe='scripts/graphics-driver-check.py'
registry='modules/valora/ValoraSettingsPageRegistry.qml'
runtime_validator='scripts/validate-runtime-payload.sh'

for path in "$probe" "$registry" "$runtime_validator"; do
  [[ -f "$path" ]] || fail "missing graphics driver path: $path"
done

python3 - "$probe" <<'PY' || fail 'graphics driver probe has invalid Python syntax'
import pathlib
import sys
path = pathlib.Path(sys.argv[1])
compile(path.read_text(encoding="utf-8"), str(path), "exec")
PY

rg -q 'FULL_UPGRADE_COMMAND[[:space:]]*=[[:space:]]*"sudo pacman -Syu"' "$probe" \
  || fail 'Arch update recommendation is no longer the full-system pacman upgrade'
rg -q 'checkupdates' "$probe" \
  || fail 'fresh Arch repository update check is missing'
rg -q 'pacman", "-Qu"' "$probe" \
  || fail 'local pacman database fallback is missing'
rg -q '^pacman-contrib$' install/arch/features.txt \
  || fail 'pacman-contrib is not part of the full feature dependency profile'
rg -q '^polkit$' install/arch/required.txt \
  || fail 'Polkit is not part of the required runtime profile'

# Detection remains read-only. The probe may inspect package names, but must
# never install/remove/switch a graphics driver family.
if rg -n \
  'pacman[[:space:]]+-(S|R)[^\n]*(nvidia|nouveau|mesa|vulkan|amdvlk)|subprocess\.(run|Popen).*pacman.*-(S|R)|\["pacman",[[:space:]]*"-(S|R)' \
  "$probe"; then
  fail 'graphics probe can mutate installed driver packages'
fi
if rg -n \
  '(nvidia-open|nvidia-dkms|xf86-video-amdgpu|vulkan-radeon|vulkan-intel).*(install|remove|replace|switch)' \
  "$probe"; then
  fail 'graphics probe contains a driver-family switch path'
fi

if rg -n 'ValoraGraphics|ValoraSettingsGraphics|"graphics"' "$registry" modules/valora/{,services/}qmldir "$runtime_validator"; then
  fail 'retired graphics page or privileged updater still registered'
fi
echo 'graphics-driver-boundary-audit: read-only CLI only'
