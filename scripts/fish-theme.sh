#!/usr/bin/env bash
# Shared by the Settings card and valora fish. Only manage our own conf.d link.
set -euo pipefail
theme="$(dirname -- "${BASH_SOURCE[0]}")/valora-nocturne.fish"
link="${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d/valora-nocturne.fish"
action="${1:-preview}"
managed() {
    [[ -L "$link" && "$(readlink -- "$link")" == "$theme" ]]
}
if [[ "$action" != disable ]]; then
    [[ -f "$theme" ]] || { echo 'Missing Valora Fish theme.' >&2; exit 1; }
    if [[ "$action" == status ]] && managed; then echo enabled; exit 0; fi
    command -v fish >/dev/null || { echo 'Install fish first.' >&2; exit 3; }
fi
if [[ "$action" != preview && ( -e "$link" || -L "$link" ) ]] && ! managed; then
    echo "Unmanaged file left unchanged: $link" >&2
    exit 4
fi
case "$action" in
    status) echo disabled; exit 2 ;;
    preview)
        VALORA_FISH_PREVIEW=1 fish --no-config -c 'source "$argv[1]"; fish_greeting; fish_prompt; echo "git status"; false; fish_prompt; echo' "$theme"
        ;;
    enable)
        mkdir -p -- "$(dirname -- "$link")"
        managed || ln -sT -- "$theme" "$link"
        echo 'Valora Nocturne enabled. Open a new Fish session.'
        ;;
    disable)
        if managed; then unlink -- "$link"; fi
        echo 'Valora Nocturne disabled. Open a new Fish session.'
        ;;
    *) echo 'Usage: valora fish [preview|enable|disable|status]' >&2; exit 1 ;;
esac
