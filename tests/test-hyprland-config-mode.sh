#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
resolver="$ROOT/scripts/hyprland-config-mode.sh"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

lua="$tmp/hyprland.lua"
legacy="$tmp/hyprland.conf"

assert_mode() {
  local expected="$1"
  local version="$2"
  local actual
  actual="$(bash "$resolver" "$version" "$lua" "$legacy")"
  [[ "$actual" == "$expected" ]] || {
    echo "expected $expected for $version, got $actual" >&2
    exit 1
  }
}

assert_rejected() {
  local version="$1"
  if bash "$resolver" "$version" "$lua" "$legacy" >/dev/null 2>&1; then
    echo "expected rejection for $version" >&2
    exit 1
  fi
}

touch "$legacy"
assert_mode legacy "Hyprland 0.56.2"
assert_rejected "Hyprland 0.57.2"
rm "$legacy"

assert_mode create-lua "Hyprland 0.57.2"
touch "$lua"
assert_mode lua "Hyprland 0.57.2"
assert_mode lua "Hyprland 0.56.2"

if bash "$resolver" "version unavailable" "$lua" "$legacy" >/dev/null 2>&1; then
  echo "expected malformed version to fail" >&2
  exit 1
fi

echo "Hyprland config mode tests passed."
