#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() {
  printf 'media-overlay-boundary-audit: %s\n' "$*" >&2
  exit 1
}

MEDIA=modules/valora/ValoraMediaOverlay.qml
HUD=modules/valora/ValoraMediaPlayerHud.qml
LYRICS_STAGE=modules/valora/ValoraMediaLyricsStage.qml
HEADER=modules/valora/ValoraMediaLyricsHeader.qml
STATUS=modules/valora/ValoraMediaLyricsStatus.qml
VIEWPORT=modules/valora/ValoraMediaLyricsViewport.qml
CONTEXT=modules/valora/ValoraContext.qml
ISLAND=modules/valora/ValoraContextIsland.qml
CONFIG=modules/valora/config/ValoraConfig.qml
SETTINGS=modules/valora/ValoraSettingsPageRegistry.qml
SECTIONS=modules/valora/ValoraSettingsSectionRegistry.qml
STUDIO=modules/valora/ValoraMediaStudio.qml
DEFAULTS=defaults/native.json

for file in "$MEDIA" "$HUD" "$LYRICS_STAGE" "$HEADER" "$STATUS" "$VIEWPORT" "$CONTEXT" "$ISLAND" "$CONFIG" "$SETTINGS" "$SECTIONS" "$STUDIO" "$DEFAULTS"; do
  [[ -f "$file" ]] || fail "missing media placement contract file: $file"
done

for contract in \
  'import qs\.modules\.valora\.config' \
  'readonly property bool gamingScene: ValoraScenes\.gaming' \
  'readonly property bool gamingEdgeMode: root\.gamingScene' \
  'readonly property int gamingAutoHideSeconds:' \
  'readonly property bool gamingAutoHideEnabled:' \
  'function armGamingAutoHide\(\): void' \
  'id: gamingAutoHideTimer' \
  'id: mediaHover' \
  'ValoraConfig\.mediaOverlayPosition' \
  'ValoraConfig\.mediaOverlayGamingPosition' \
  'left: root\.positionLeft' \
  'right: root\.positionRight' \
  'top: root\.positionTop' \
  'bottom: root\.positionBottom' \
  'left: root\.positionLeft && !root\.lyricsFocus \? 24 : 0' \
  'right: root\.positionRight && !root\.lyricsFocus \? 24 : 0' \
  'top: root\.positionTop && !root\.lyricsFocus \? 26 : 0' \
  'bottom: root\.positionBottom && !root\.lyricsFocus \? 26 : 0' \
  'implicitWidth: root\.lyricsFocus \? Math.max\(1, screen\?\.width' \
  ': root\.gamingEdgeMode \? 430' \
  ': root\.gamingEdgeMode \? 108' \
  'ValoraMediaPlayerHud[[:space:]]*\{' \
  'id: playerHud' \
  'ValoraMediaLyricsStage[[:space:]]*\{' \
  'id: lyricsStage' \
  'visible: root\.lyricsOpen' \
  'lyricsStage\.centerCurrentLine\(animated\)' \
  'lines: ValoraLyrics\.displayLines' \
  'syncedIndex: ValoraLyrics\.currentLineIndex' \
  'ValoraMedia\.cyclePlayer\(step\)' \
  'ValoraMedia\.raisePlayer\(\)' \
  'ValoraMedia\.setVolume\(value\)' \
  'ValoraMedia\.previous\(\)' \
  'ValoraMedia\.togglePlaying\(\)' \
  'ValoraMedia\.next\(\)' \
  'ValoraMedia\.seekRatio' \
  'ValoraMedia\.formatTime\(ValoraMedia\.position\)' \
  'ValoraMedia\.formatTime\(Math\.max\(0, ValoraMedia\.length - ValoraMedia\.position\)\)' \
  'ValoraLyrics\.currentLineIndex'; do
  rg -q "$contract" "$MEDIA" || fail "media overlay lost contract: $contract"
done

# Lyrics presentation is composed through one Stage. The coordinator owns
# service state/actions and must not rebuild Header/Status/Viewport directly.
for contract in \
  'ValoraMediaLyricsHeader[[:space:]]*\{' \
  'ValoraMediaLyricsStatus[[:space:]]*\{' \
  'ValoraMediaLyricsViewport[[:space:]]*\{' \
  'lyricsViewport\.centerCurrentLine\(animated\)'; do
  rg -q "$contract" "$LYRICS_STAGE" || fail "lyrics stage lost leaf composition contract: $contract"
done
if rg -n 'ValoraMediaLyrics(Header|Status|Viewport)[[:space:]]*\{' "$MEDIA"; then
  fail 'media overlay regained direct lyrics leaf composition'
fi

# The Context Island owns compact media context only while the dedicated media
# overlay is closed. Recording/privacy/transient event priority stays intact.
for contract in \
  'readonly property bool mediaOverlayVisible: ValoraState\.mediaOverlayOpen' \
  'readonly property bool mediaActive: ValoraMedia\.available && !root\.mediaOverlayVisible' \
  'mediaOverlayVisible: mediaOverlayVisible'; do
  rg -q "$contract" "$CONTEXT" || fail "Context Island media handoff lost contract: $contract"
done

# The small Now Playing island can play/pause, but the full media overlay
# remains the only owner of rich controls, lyrics and player configuration.
# Leave recording/privacy precedence and all service ownership unchanged.
for contract in \
  'readonly property bool mediaMode: ValoraContext\.mode === "media"' \
  'ValoraMedia\.isPlaying \? "pause" : "play_arrow"' \
  'ValoraMedia\.canTogglePlaying' \
  'ValoraMedia\.togglePlaying\(\)' \
  'id: mediaOpenArea' \
  'enabled: root\.mediaMode' \
  'ValoraState\.mediaOverlayOpen = true'; do
  rg -q "$contract" "$ISLAND" || fail "Context Island Now Playing contract lost: $contract"
done

# One Scene change should produce one coherent Island event. DND, Game Mode and
# Keep Awake changes applied by that Scene are implementation details and must
# not cascade over the scene feedback. Manual changes outside this short
# transition window still surface normally.
for contract in \
  'property bool sceneTransitionMuted: false' \
  'root\.sceneTransitionMuted = true' \
  'sceneTransitionTimer\.restart\(\)' \
  'id: sceneTransitionTimer' \
  'interval: 1800' \
  'if \(!root\.eventSignalsReady \|\| root\.sceneTransitionMuted\)'; do
  rg -q "$contract" "$CONTEXT" || fail "Context Island scene coalescing lost contract: $contract"
done
coalesced_guards="$(rg -c 'if \(!root\.eventSignalsReady \|\| root\.sceneTransitionMuted\)' "$CONTEXT" || true)"
if (( coalesced_guards < 3 )); then
  fail 'scene transition no longer suppresses DND, Game Mode and Keep Awake event cascades'
fi

for contract in \
  'property string mediaOverlayPosition: "bottom-right"' \
  'property string mediaOverlayGamingPosition: "bottom-right"' \
  'property int mediaOverlayGamingAutoHideSeconds: 8' \
  'function sanitizeMediaOverlayPosition' \
  'function sanitizeMediaOverlayGamingAutoHideSeconds' \
  'mediaOverlayPosition: root\.sanitizeMediaOverlayPosition' \
  'mediaOverlayGamingPosition: root\.sanitizeMediaOverlayPosition' \
  'mediaOverlayGamingAutoHideSeconds: root\.sanitizeMediaOverlayGamingAutoHideSeconds' \
  'onMediaOverlayPositionChanged: scheduleSave\(\)' \
  'onMediaOverlayGamingPositionChanged: scheduleSave\(\)' \
  'onMediaOverlayGamingAutoHideSecondsChanged: scheduleSave\(\)'; do
  rg -q "$contract" "$CONFIG" || fail "native config lost media placement contract: $contract"
done

# Media controls belong to one visual studio. Generic rows must not reappear
# beside the studio and duplicate the same settings. Keep the ownership check
# key-based so formatting the array over multiple lines cannot break CI.
rg -q 'source: "ValoraMediaStudio\.qml"' "$SECTIONS" \
  || fail 'Media & OSD lost the visual Media Position Studio extension'
for key in mediaOverlayPosition mediaOverlayGamingPosition mediaOverlayGamingAutoHideSeconds; do
  rg -q "\"$key\"" "$SECTIONS" \
    || fail "Media Studio ownership lost control key: $key"
  rg -q "ValoraConfig\.$key" "$STUDIO" \
    || fail "Media Position Studio lost config binding: $key"
done

for key in mediaOverlayPosition mediaOverlayGamingPosition; do
  if rg -q "type: \"choice\", key: \"$key\"" "$SETTINGS"; then
    fail "Media & OSD duplicated $key as both generic choice and visual studio"
  fi
  rg -q "section: \"general\", key: \"$key\"" "$SETTINGS" \
    || fail "Settings search lost visual studio route: $key"
done

for value in top-left top-right bottom-left bottom-right; do
  rg -q "value: \"$value\"" "$STUDIO" \
    || fail "Media Position Studio lost position option: $value"
done

for contract in \
  'import qs\.modules\.valora\.services' \
  'readonly property bool gamingActive: ValoraScenes\.gaming' \
  'function previewPlayer\(\)' \
  'ValoraState\.mediaOverlayOpen = true' \
  'qsTr\("Gaming active"\)' \
  'qsTr\("Desktop active"\)' \
  'title: qsTr\("Desktop"\)' \
  'title: qsTr\("Gaming"\)' \
  'qsTr\("Gaming auto-hide"\)' \
  'value: 0, label: qsTr\("Off"\)' \
  'value: 4, label: "4s"' \
  'value: 8, label: "8s"' \
  'value: 15, label: "15s"' \
  'activePolicy: !root\.gamingActive' \
  'activePolicy: root\.gamingActive' \
  'onSelected: position => ValoraConfig\.mediaOverlayPosition = position' \
  'onSelected: position => ValoraConfig\.mediaOverlayGamingPosition = position' \
  'onClicked: ValoraConfig\.mediaOverlayGamingAutoHideSeconds = hideChoice\.optionValue' \
  'MouseArea[[:space:]]*\{' \
  'cursorShape: Qt\.PointingHandCursor'; do
  rg -q "$contract" "$STUDIO" || fail "Media Position Studio lost interaction contract: $contract"
done

# Keep the test aligned to the one authoritative native schema rather than
# pinning a retired version number. The installer validates this same pair.
declared_schema="$(sed -n 's/^[[:space:]]*readonly property int schemaVersion: \([0-9][0-9]*\).*/\1/p' "$CONFIG")"
[[ -n "$declared_schema" ]] || fail 'native runtime schema is missing'
jq -e --argjson schema "$declared_schema" '.schemaVersion == $schema' "$DEFAULTS" >/dev/null \
  || fail 'native defaults schema does not match ValoraConfig'
jq -e '.features.mediaOverlayPosition == "bottom-right" and .features.mediaOverlayGamingPosition == "bottom-right" and .features.mediaOverlayGamingAutoHideSeconds == 8' "$DEFAULTS" >/dev/null \
  || fail 'native defaults lost media placement or Gaming auto-hide defaults'
jq -e '.features.lyricEffectMode == "gentle"' "$DEFAULTS" >/dev/null \
  || fail 'native defaults lost gentle lyric effect mode'
rg -q 'property string lyricEffectMode: "gentle"' "$CONFIG" \
  || fail 'native config lost the lyric effect default'
rg -q 'ValoraConfig\.lyricEffectMode' "$STUDIO" \
  || fail 'Media Studio lost the lyric effect mode control'

# The player must stay at a corner. Do not bring back screen-width centering
# math or the old split/deck presentation that occupied the visual focus area.
if rg -n 'focusedScreen.*width.*implicitWidth|id:[[:space:]]*(artworkPane|transportRail|lyricsTransport)' "$MEDIA"; then
  fail 'media overlay regressed to centered or detached-card geometry'
fi

# Gaming auto-hide is opt-out, hover-aware and must never dismiss lyrics.
rg -q '!root\.lyricsOpen' "$MEDIA" \
  || fail 'Gaming auto-hide no longer protects expanded lyrics'
rg -q '!root\.lyricsFocus' "$MEDIA" \
  || fail 'Gaming auto-hide no longer protects lyrics-only focus mode'
rg -q 'if \(hovered\)' "$MEDIA" \
  || fail 'Gaming auto-hide no longer pauses on pointer hover'
rg -q 'gamingAutoHideTimer\.stop\(\)' "$MEDIA" \
  || fail 'Gaming auto-hide lost explicit timer cancellation'

# The outer surface may fade while the nested viewport animates contentY to
# center the current synced line. Lyric glyphs themselves must stay stable.
if rg -n 'Behavior on (scale|color|styleColor)' "$MEDIA" "$LYRICS_STAGE" "$VIEWPORT"; then
  fail 'lyric/player text regained transform or color Behaviors'
fi
if rg -n '^[[:space:]]*scale:[[:space:]]' "$MEDIA" "$LYRICS_STAGE" "$VIEWPORT"; then
  fail 'media presentation contains text/item scale state again'
fi

opacity_behaviors="$(rg -c 'Behavior on opacity' "$MEDIA" || true)"
if (( opacity_behaviors > 1 )); then
  fail 'more than the outer surface opacity animation is present'
fi

# Media actions remain native MPRIS/service calls. Neither coordinator nor
# extracted presentation components may grow shell-process control paths.
if rg -n '\bProcess[[:space:]]*\{|Quickshell\.execDetached|playerctl' "$MEDIA" "$HUD" "$LYRICS_STAGE" "$HEADER" "$STATUS" "$VIEWPORT" "$STUDIO" "$CONTEXT" "$ISLAND"; then
  fail 'media presentation bypasses native ValoraMedia/config services'
fi

printf 'media-overlay-boundary-audit: corner placement, Gaming auto-hide, staged lyrics presentation, context handoff, media island entrypoint, scene coalescing and native coordinator-owned MPRIS controls are valid\n'
