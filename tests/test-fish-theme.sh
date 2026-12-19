#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp" XDG_CONFIG_HOME="$tmp/config" XDG_DATA_HOME="$tmp/data"
export VALORA_RUNTIME="$XDG_CONFIG_HOME/quickshell/valora"
mkdir -p "$VALORA_RUNTIME/scripts" "$XDG_CONFIG_HOME/fish/conf.d"
cp scripts/fish-theme.sh scripts/valora-nocturne.fish "$VALORA_RUNTIME/scripts/"
link="$XDG_CONFIG_HOME/fish/conf.d/valora-nocturne.fish"
echo '# personal' > "$XDG_CONFIG_HOME/fish/config.fish"
if ! command -v fish >/dev/null; then
    echo "Fish unavailable, checking activation and ownership only"
    ln -s /bin/true "$tmp/fish"
    export PATH="$tmp:$PATH"
else
    fish -n scripts/valora-nocturne.fish
    preview="$(bash scripts/valora fish preview)"
    [[ "$preview" == *'× 1'* && ! -e "$link" ]]
    bash scripts/valora fish enable
    definition="$(fish -i -c 'functions fish_prompt')"
    [[ "$definition" == *"Valora Nocturne"* ]]
fi
bash scripts/valora fish enable
[[ "$(bash scripts/valora fish status)" == enabled ]]
[[ "$(readlink "$link")" == "$VALORA_RUNTIME/scripts/valora-nocturne.fish" ]]
bash scripts/valora fish disable
[[ ! -L "$link" ]]
if bash scripts/valora fish status; then exit 1; else [[ $? == 2 ]]; fi
echo '# personal' > "$link"
if bash scripts/valora fish status 2>/dev/null; then exit 1; else [[ $? == 4 ]]; fi
if bash scripts/valora fish enable 2>/dev/null || bash scripts/valora fish disable 2>/dev/null; then
    exit 1
fi
cmp "$link" "$XDG_CONFIG_HOME/fish/config.fish"
