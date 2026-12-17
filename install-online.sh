#!/usr/bin/env bash
# Keep execution in one function so Bash must read the body before running it
# when this file is supplied on stdin.
install_online() (
  set -euo pipefail

  local workdir terminal=0 arg
  if ( : </dev/tty ) 2>/dev/null; then
    terminal=1
  else
    local noninteractive=0
    for arg in "$@"; do
      case "$arg" in --yes|-y|--help|-h) noninteractive=1 ;; esac
    done
    if (( ! noninteractive )); then
      printf '%s\n' 'Open a terminal to run the interactive Valora installer.' >&2
      return 1
    fi
  fi

  workdir="$(mktemp -d)"
  trap 'rm -rf -- "$workdir"' EXIT
  curl -fsSL --retry 3 https://codeload.github.com/killmyselfrin/Velora/tar.gz/refs/heads/main \
    -o "$workdir/valora.tar.gz"
  tar -xzf "$workdir/valora.tar.gz" -C "$workdir"
  cd "$workdir/Velora-main"
  if (( terminal )); then
    bash install.sh "$@" </dev/tty
  else
    bash install.sh "$@" </dev/null
  fi
)

install_online "$@"
