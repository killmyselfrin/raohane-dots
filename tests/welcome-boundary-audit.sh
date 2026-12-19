#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() { printf 'welcome-boundary-audit: %s\n' "$*" >&2; exit 1; }

startup='modules/valora/ValoraStartupState.qml'
intro='modules/valora/ValoraIntro.qml'
family='panelFamilies/ValoraFamily.qml'
i18n='modules/valora/ValoraI18n.qml'
[[ -s "$startup" && -s "$intro" ]] || fail 'standalone startup intro files are missing'
rg -Fq 'singleton ValoraStartupState 1.0 ValoraStartupState.qml' modules/valora/qmldir || fail 'startup coordinator is not registered'
rg -Fq 'ValoraIntro 1.0 ValoraIntro.qml' modules/valora/qmldir || fail 'intro surface is not registered'
rg -Fq 'ValoraPanelLoader { component: ValoraIntro {} }' "$family" || fail 'intro is not mounted at shell level'
rg -Fq 'root.waitingForUnlock = true' "$startup" || fail 'startup does not defer while the session is locked'
rg -Fq 'root.presentIntroOrContinue()' "$startup" || fail 'startup does not resume its intro decision after unlock'
rg -Fq 'root.introSeen = true' "$startup" || fail 'intro completion is not persisted'
rg -Fq 'root.persist()' "$startup" || fail 'intro preference changes are not persisted'
rg -Fq 'if (!root.stateDirectoryReady)' "$startup" || fail 'startup state load can race directory creation'
rg -Fq 'WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None' "$intro" || fail 'intro does not scope keyboard focus to its visible lifetime'
rg -Fq '!ValoraStartupState.introVisible' modules/valora/ValoraLanguageWelcome.qml || fail 'language picker can compete with startup intro'
rg -Fq 'root.ready = true' "$i18n" || fail 'localization readiness is not published'
if rg -ni '(<script|ShaderEffect|Infinite|https?://)' "$intro"; then
  fail 'startup intro must stay local, finite and shader-free'
fi
rg -Fq 'onClicked: root.dismiss()' "$intro" || fail 'intro cannot be dismissed by click'
rg -Fq 'Keys.onPressed:' "$intro" || fail 'intro cannot be dismissed by key'
if sed -n '/id: reveal/,/id: fade/p' "$intro" | rg -q 'finishIntro|dismiss\(|fade\.start'; then
  fail 'intro exits on its own after the reveal'
fi
rg -Fq 'Click or press any key to continue' "$intro" || fail 'intro skip hint is missing'
rg -Fq '!ValoraI18n.ready' "$startup" || fail 'intro must wait for localization'
rg -Fq 'ValoraDesktopVelaWidget' "$intro" || fail 'missing animated butterfly'
if rg 'ValoraWelcome|ValoraOnboarding|welcomeOpen' "$family" "$startup" modules/valora/{qmldir,ValoraSurfaceRegistry.qml}; then
  fail 'retired setup wizard can still be opened'
fi
echo 'welcome-boundary-audit: intro only'
