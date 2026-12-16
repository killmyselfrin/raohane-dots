#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() {
  printf 'media-status-boundary-audit: %s\n' "$*" >&2
  exit 1
}

MEDIA='modules/valora/ValoraMediaOverlay.qml'
STAGE='modules/valora/ValoraMediaLyricsStage.qml'
STATUS='modules/valora/ValoraMediaLyricsStatus.qml'
VIEWPORT='modules/valora/ValoraMediaLyricsViewport.qml'

for path in "$MEDIA" "$STAGE" "$STATUS" "$VIEWPORT"; do
  [[ -f "$path" ]] || fail "missing media status boundary path: $path"
done

# Overlay owns service state and passes status-ready values through Stage.
for contract in \
  'ValoraMediaLyricsStage[[:space:]]*\{' \
  'lyricsLoading: ValoraLyrics\.loading' \
  'instrumental: ValoraLyrics\.instrumental' \
  'lyricsAvailable: ValoraLyrics\.available' \
  'errorText: ValoraLyrics\.errorText' \
  'accent: root\.playerAccent'; do
  rg -q "$contract" "$MEDIA" || fail "overlay lost lyrics-status stage contract: $contract"
done

# Stage owns the status/viewport composition, never the underlying services.
for contract in \
  'ValoraMediaLyricsStatus[[:space:]]*\{' \
  'loading: root\.lyricsLoading' \
  'instrumental: root\.instrumental' \
  'available: root\.lyricsAvailable' \
  'errorText: root\.errorText' \
  'accent: root\.accent' \
  'ValoraMediaLyricsViewport[[:space:]]*\{' \
  'id: lyricsViewport' \
  'visible: !root\.lyricsLoading && root\.lyricsAvailable && !root\.instrumental'; do
  rg -q "$contract" "$STAGE" || fail "lyrics stage lost status/viewport ownership contract: $contract"
done

for contract in \
  'property bool loading: false' \
  'property bool instrumental: false' \
  'property bool available: false' \
  'property string errorText: ""' \
  'property color accent: ValoraTheme\.accent' \
  'visible: root\.loading \|\| root\.instrumental \|\| !root\.available' \
  'text: qsTr\("Looking for lyrics…"\)' \
  'text: qsTr\("Instrumental track"\)' \
  'text: qsTr\("No vocal lyrics are expected for this recording\."\)' \
  'qsTr\("Lyrics are not available yet"\)'; do
  rg -q "$contract" "$STATUS" || fail "lyrics status lost presentation contract: $contract"
done

for file in "$STAGE" "$STATUS"; do
  if rg -n '^import qs\.modules\.valora\.(services|config)' "$file"; then
    fail "$file imported service/config modules"
  fi
  if rg -n 'Valora(Media|Lyrics|Scenes|State|Config)\.|playerctl|Quickshell\.execDetached|\bProcess[[:space:]]*\{' "$file"; then
    fail "$file bypasses the overlay/service boundary"
  fi
done

# Status rendering stays isolated from synced-line mechanics. Stage may compose
# the separate viewport, but the Status leaf itself must never absorb it.
if rg -n 'ListView[[:space:]]*\{|ValoraMediaLyricLine|seekRequested|contentY' "$STATUS"; then
  fail 'lyrics status absorbed synced-list/seek responsibilities'
fi
rg -q 'ListView[[:space:]]*\{' "$VIEWPORT" \
  || fail 'synced viewport lost ListView ownership after Stage extraction'
if rg -n 'ValoraMediaLyrics(Status|Viewport)[[:space:]]*\{' "$MEDIA"; then
  fail 'Overlay regained direct lyrics status/viewport composition'
fi

printf 'media-status-boundary-audit: status states remain presentation-only behind Stage while synced scrolling belongs to the extracted viewport\n'
