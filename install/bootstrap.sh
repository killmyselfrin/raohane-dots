#!/usr/bin/env bash
# Keep the entire program in a function so a truncated download cannot start it.
valora_bootstrap() (
    set -euo pipefail
    if ((EUID == 0)); then echo 'Run Valora as a normal user.' >&2; exit 1; fi
    command -v git >/dev/null || { echo 'Install git first (sudo pacman -S git).' >&2; exit 1; }
    if [[ ! -t 0 ]]; then
        case " $* " in
            *" --yes "*|*" --help "*|*" --dry-run "*) exec </dev/null ;;
            *) exec </dev/tty ;;
        esac
    fi
    local checkout
    checkout="$(mktemp -d)"
    trap 'rm -rf -- "$checkout"' EXIT
    git clone --quiet --depth 1 --single-branch --branch main \
        https://github.com/killmyselfrin/Velora.git "$checkout"
    bash "$checkout/install.sh" "$@"
)
valora_bootstrap "$@"
