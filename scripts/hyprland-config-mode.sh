#!/usr/bin/env bash
set -euo pipefail

if (($# != 3)); then
  echo "Usage: hyprland-config-mode.sh VERSION_OUTPUT LUA_CONFIG LEGACY_CONFIG" >&2
  exit 2
fi

version_output="$1"
lua_config="$2"
legacy_config="$3"

if [[ "$version_output" =~ ([0-9]+)\\.([0-9]+)\\.([0-9]+) ]]; then
  major="${BASH_REMATCH[1]}"
  minor="${BASH_REMATCH[2]}"
else
  echo "[Raohane] Could not parse Hyprland version from: $version_output" >&2
  exit 2
fi

is_lua_only=0
if ((major > 0 || minor >= 57)); then
  is_lua_only=1
fi

if ((is_lua_only)); then
  if [[ -f "$lua_config" ]]; then
    printf 'lua\\n'
    exit 0
  fi
  if [[ -f "$legacy_config" ]]; then
    cat >&2 <<'MESSAGE'
[Raohane] Hyprland 0.57+ requires a Lua configuration, but only
~/.config/hypr/hyprland.conf was found.

The installer will not create hyprland.lua automatically because Hyprland
would then ignore the existing .conf file and its user settings. Migrate your
configuration to ~/.config/hypr/hyprland.lua first, then re-run the installer.
Your existing configuration and running shell were left untouched.
MESSAGE
    exit 3
  fi
  printf 'create-lua\\n'
  exit 0
fi

if [[ -f "$lua_config" ]]; then
  printf 'lua\\n'
else
  printf 'legacy\\n'
fi
