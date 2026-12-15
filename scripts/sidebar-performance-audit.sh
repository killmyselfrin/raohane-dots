#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() {
  printf 'sidebar-performance-audit: %s\n' "$*" >&2
  exit 1
}

# The retired panel must not install a shortcut, mount a timer, or leave
# a callable endpoint. Old preference documents may still name the action.
if rg -in 'sidebarLeft|leftSidebar' modules/raohane --glob '!RaohaneConfig.qml' ||
   rg -in 'sidebarLeft|leftSidebar' panelFamilies defaults/native.json scripts/hyprland-sync.py; then
  fail 'retired left panel is still reachable'
fi
rg -Fq 'running: RaohaneState.controlCenterOpen' modules/raohane/RaohaneControlCenter.qml ||
  fail 'control center clock must stop while hidden'
echo 'sidebar-performance-audit: retired panel absent and remaining clock gated'
python3 - <<'PY'
import runpy

sync = runpy.run_path("scripts/hyprland-sync.py")
bindings = sync["keybinds_from"]({"keybinds": {"leftSidebar": "SUPER + A"}})
assert "leftSidebar" not in bindings
for backend in ("legacy", "lua"):
    generated = "\n".join(sync[backend + "_bind_lines"](bindings))
    assert "sidebarLeftToggle" not in generated
    assert "sidebarRightToggle" in generated
PY
