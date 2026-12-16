#!/usr/bin/env bash
# Existing Valora updaters locate source archives by this filename.
set -euo pipefail
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
exec bash "$root/install/install-valora.sh" "$@"
