#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() { printf 'welcome-boundary-audit: %s\n' "$*" >&2; exit 1; }

welcome='modules/raohane/RaohaneWelcome.qml'
state='modules/raohane/RaohaneOnboardingState.qml'
mascot='assets/images/welcome-mascot.svg'
credit='assets/images/WELCOME-MASCOT.md'
translations='translations/raohane/ru_RU_ui.json'

for path in "$welcome" "$state" "$mascot" "$credit" "$translations"; do
  [[ -s "$path" ]] || fail "missing Welcome file: $path"
done

for expected in \
  'RaohanePaths.join(RaohanePaths.assetsPath, "icons/raohane-emblem.png")' \
  'source: root.logoUrl' \
  'visible: !root.compactLayout' \
  'function startTour(): void' \
  'RaohaneOnboardingState.skip()' \
  'z: 150' \
  'preventStealing: true' \
  'activeFocusOnTab: true' \
  'if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter)' \
  'RaohaneOnboardingState.start()' \
  'root.compactLayout' \
  'RaohaneI18n.languageChosen' \
  '!RaohaneI18n.pickerOpen'; do
  rg -Fq "$expected" "$welcome" || fail "Welcome lost contract: $expected"
done
# Welcome must use an installed local mark and preserve working Settings routes.
[[ -s assets/icons/raohane-emblem.png ]] || fail 'Welcome logo is missing'
if rg -q 'raohane-welcome-girl\.png|Animation.Infinite|ShaderEffect' "$welcome"; then
  fail 'Welcome probes an absent asset or runs an unbounded decorative effect'
fi
if rg -n 'id: shellPreview|component PreviewTile:|component PreviewPod:|Qt.formatTime\(new Date\(\)' "$welcome"; then
  fail 'Welcome still displays a fake dashboard or abandoned preview components'
fi
rg -Fq 'if (!root.ready || root.completed || root.active || !RaohaneStartupState.welcomeAllowed || RaohaneState.screenLocked)' "$state" \
  || fail 'Welcome launch does not re-check startup permission/completion/locked state inside deferred callback'
rg -Fq 'RaohaneState.setPrimaryOpen("welcome", true)' "$state" \
  || fail 'Welcome open route was lost'

# The source action must finish updating state before the lazy Welcome
# component is allowed to unload. The old order dropped user clicks.
python3 - "$state" <<'PY'
import pathlib, re, sys
src = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8")
def body(name):
    m = re.search(r"function " + name + r"\([^)]*\): void \{([\s\S]*?)\n    \}", src)
    assert m, "Missing onboarding function " + name
    return m.group(1)
start = body("start")
assert start.index("root.active = true") < start.index("root.applyStep()"), "Tour must activate before closing Welcome"
assert 'setPrimaryOpen("welcome", false)' not in start, "Tour must not eagerly destroy its caller"
complete = body("complete")
assert complete.index("root.markCompleted()") < complete.index("root.closeTourSurfaces()"), "Completion must persist before closing Welcome"
assert "if (root.completed && !root.active)" not in complete, "Skip must also dismiss explicitly reopened Welcome"
PY
rg -Uq '"welcome":[[:space:]]*\{[^}]*deferredUnload:[[:space:]]*true' modules/raohane/RaohaneSurfaceRegistry.qml \
  || fail 'Welcome buttons can be destroyed before click callbacks finish'

rg -Fq 'assets "$runtime/"' scripts/runtime-payload-audit.sh \
  || fail 'mascot might be omitted from installed shell payload'

# The mascot remains a small static SVG with no remote dependencies or script.
if rg -ni '<script\b|<foreignObject\b|<image\b|(?:xlink:)?href=["\x27]https?://' "$mascot"; then
  fail 'mascot SVG embeds executable or remote content'
fi
# The previous asset was silently truncated mid-path, which SVG viewers
# rejected without a QML parse failure. Parse the entire SVG in CI.
python3 - "$mascot" <<'PY'
import sys
import xml.etree.ElementTree as ET

try:
    root = ET.parse(sys.argv[1]).getroot()
except ET.ParseError as error:
    raise SystemExit(f"Invalid Welcome mascot SVG: {error}")
assert root.tag == "{http://www.w3.org/2000/svg}svg", "Mascot root is not SVG"
assert root.attrib.get("viewBox"), "Mascot is missing viewBox"
paths = sum(1 for node in root.iter() if node.tag == "{http://www.w3.org/2000/svg}path")
assert paths >= 20, f"Welcome mascot appears incomplete: only {paths} paths"
PY

rg -Fq 'CC0' "$credit" || fail 'missing licence attribution'
python3 - "$translations" <<'PY'
import json, sys
path = sys.argv[1]
d = json.load(open(path, encoding="utf-8"))
for key in (
    "A quieter place to create",
    "Everything you need, beautifully within reach. Take a short tour or make Raohane your own.",
    "Ready when you are",
    "Made for Hyprland",
    "Make yourself at home",
    "Your desktop, your atmosphere",
):
    assert d.get(key), f"Missing translation for {key}"
PY

# Startup intro is a shell-level surface, not a Welcome animation. Keep the
# ordering gate explicit so localization and persisted onboarding state settle
# before the intro or first-run surfaces can take focus.
startup='modules/raohane/RaohaneStartupState.qml'
intro='modules/raohane/RaohaneIntro.qml'
family='panelFamilies/RaohaneFamily.qml'
i18n='modules/raohane/RaohaneI18n.qml'
[[ -s "$startup" && -s "$intro" ]] || fail 'standalone startup intro files are missing'
rg -Fq 'singleton RaohaneStartupState 1.0 RaohaneStartupState.qml' modules/raohane/qmldir || fail 'startup coordinator is not registered'
rg -Fq 'RaohaneIntro 1.0 RaohaneIntro.qml' modules/raohane/qmldir || fail 'intro surface is not registered'
rg -Fq 'RaohanePanelLoader { component: RaohaneIntro {} }' "$family" || fail 'intro is not mounted at shell level'
rg -Fq '!RaohaneI18n.ready || !RaohaneOnboardingState.ready' "$startup" || fail 'intro does not wait for localization and setup state'
rg -Fq 'RaohaneOnboardingState.startupAllowed = true' "$startup" || fail 'startup coordinator does not release Welcome'
rg -Fq 'root.waitingForUnlock = true' "$startup" || fail 'startup does not defer while the session is locked'
rg -Fq 'root.presentIntroOrContinue()' "$startup" || fail 'startup does not resume its intro decision after unlock'
rg -Fq 'root.introSeen = true' "$startup" || fail 'intro completion is not persisted'
rg -Fq 'root.stateFileMissing && RaohaneOnboardingState.completed' "$startup" || fail 'existing completed profiles are not migrated safely'
rg -Fq 'root.persist()' "$startup" || fail 'intro preference changes are not persisted'
rg -Fq 'if (!root.stateDirectoryReady)' "$startup" || fail 'startup state load can race directory creation'
rg -Fq 'WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None' "$intro" || fail 'intro does not scope keyboard focus to its visible lifetime'
rg -Fq '!RaohaneStartupState.introVisible' modules/raohane/RaohaneLanguageWelcome.qml || fail 'language picker can compete with startup intro'
rg -Fq '!root.startupAllowed' "$state" || fail 'Welcome can bypass startup coordinator'
if rg -q 'RaohaneStartupState' "$state"; then fail 'onboarding state must not depend back on the startup coordinator'; fi
rg -Fq 'root.ready = true' "$i18n" || fail 'localization readiness is not published'
if rg -n 'introActive|introAnimation|finishIntro' "$welcome"; then
  fail 'Welcome still owns the shell startup intro'
fi
if rg -ni '(<script|ShaderEffect|Infinite|https?://)' "$intro"; then
  fail 'startup intro must stay local, finite and shader-free'
fi
rg -Fq 'Click or press any key to continue' "$intro" || fail 'intro skip hint is missing'
printf 'welcome-boundary-audit: local mark, launch lifetime, compact layout, keyboard actions, provenance and translation contracts valid\n'
