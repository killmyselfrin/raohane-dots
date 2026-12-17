#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() {
  printf 'bar-boundary-audit: %s\n' "$*" >&2
  exit 1
}

bar='modules/valora/ValoraBar.qml'
vertical='modules/valora/ValoraVerticalBar.qml'
module_host='modules/valora/ValoraBarModule.qml'
module_registry='modules/valora/ValoraBarModuleRegistry.qml'
bar_studio='modules/valora/ValoraBarStudio.qml'
bar_appearance='modules/valora/ValoraBarAppearanceSettings.qml'
bar_layout_editor='modules/valora/ValoraBarLayoutEditor.qml'
context='modules/valora/ValoraContext.qml'
config='modules/valora/config/ValoraConfig.qml'
defaults='defaults/native.json'
workspaces='modules/valora/ValoraWorkspaces.qml'
tray='modules/valora/ValoraSysTray.qml'
status='modules/valora/ValoraSystemIcons.qml'
clock='modules/valora/ValoraClock.qml'
qmldir='modules/valora/qmldir'

for path in "$bar" "$vertical" "$module_host" "$module_registry" "$bar_studio" "$bar_appearance" "$bar_layout_editor" "$context" "$config" "$defaults" "$workspaces" "$tray" "$status" "$clock" "$qmldir"; do
  [[ -f "$path" ]] || fail "missing native bar path: $path"
done

for registration in \
  'ValoraVerticalBar .*ValoraVerticalBar.qml' \
  'singleton ValoraBarModuleRegistry .*ValoraBarModuleRegistry.qml' \
  'ValoraBarModule .*ValoraBarModule.qml' \
  'ValoraBarStudio .*ValoraBarStudio.qml' \
  'ValoraBarLayoutEditor .*ValoraBarLayoutEditor.qml' \
  'ValoraWorkspaces .*ValoraWorkspaces.qml' \
  'ValoraSysTray .*ValoraSysTray.qml' \
  'ValoraSystemIcons .*ValoraSystemIcons.qml' \
  'ValoraClock .*ValoraClock.qml'; do
  rg -q "^${registration}$" "$qmldir" || fail "missing qmldir registration: $registration"
done

for module_id in settings launcher workspaces context tray system network bluetooth notifications clock audio control session separator; do
  rg -q "\"${module_id}\"[[:space:]]*:" "$module_registry" \
    || fail "bar module registry lost module id: $module_id"
done
for zone in left center right; do
  rg -q "${zone}:[[:space:]]*\[" "$module_registry" \
    || fail "bar module registry lost default zone: $zone"
done
for contract in moduleIds defaultLayout defaultVerticalLayout defaultLayoutFor sanitizeZone sanitizeLayout supports isRepeatable preferredZone label description; do
  rg -q "$contract" "$module_registry" || fail "bar module registry lost contract: $contract"
done

for contract in \
  'property var barModuleLayout:[[:space:]]*root\.defaultBarModuleLayout\(\)' \
  'function defaultBarModuleLayout\(\): var' \
  'function sanitizeBarModuleLayout\(value\): var' \
  'modules:[[:space:]]*root\.sanitizeBarModuleLayout\(root\.barModuleLayout\)' \
  'root\.barModuleLayout[[:space:]]*=[[:space:]]*root\.sanitizeBarModuleLayout\(value\)' \
  'onBarModuleLayoutChanged:[[:space:]]*scheduleSave\(\)'; do
  rg -q "$contract" "$config" || fail "native config lost persisted horizontal bar-module contract: $contract"
done
for contract in \
  'property var barVerticalModuleLayout:[[:space:]]*root\.defaultVerticalBarModuleLayout\(\)' \
  'function defaultVerticalBarModuleLayout\(\): var' \
  'function sanitizeVerticalBarModuleLayout\(value\): var' \
  'verticalModules:[[:space:]]*root\.sanitizeVerticalBarModuleLayout\(root\.barVerticalModuleLayout\)' \
  'root\.barVerticalModuleLayout[[:space:]]*=[[:space:]]*root\.sanitizeVerticalBarModuleLayout\(value\)' \
  'onBarVerticalModuleLayoutChanged:[[:space:]]*scheduleSave\(\)'; do
  rg -q "$contract" "$config" || fail "native config lost persisted vertical bar-module contract: $contract"
done
for module_id in settings launcher workspaces context tray system clock control separator; do
  rg -q "\"${module_id}\"" "$defaults" || fail "native defaults lost horizontal bar module id: $module_id"
done
for module_id in network bluetooth notifications audio session; do
  rg -q "\"${module_id}\"" "$defaults" || fail "native defaults lost vertical bar module id: $module_id"
done
rg -q '"modules"[[:space:]]*:' "$defaults" || fail 'native defaults do not persist horizontal bar modules'
rg -q '"verticalModules"[[:space:]]*:' "$defaults" || fail 'native defaults do not persist vertical bar modules'

# Cinematic is opt-in; module identity, configuration and existing layouts
# must continue to use the shared native bar rather than a second panel.
rg -Fq 'id: "cinematic", label: qsTr("Cinematic")' "$bar_appearance" \
  || fail 'Cinematic preset missing from Bar Studio'
rg -Fq 'ValoraConfig.barStylePreset === "cinematic"' "$bar" \
  || fail 'Cinematic visual treatment is not active in native bar'
rg -Fq '"cinematic", "halo", "orbit", "ribbon", "ink", "islands"' "$config" \
  || fail 'Cinematic and Halo presets cannot be loaded from saved settings'
rg -Fq 'ValoraTheme.accentBorder' "$bar" \
  || fail 'Cinematic center island lost accent treatment'

# Halo stays an opt-in, single-surface variant of the existing horizontal Bar.
# It must not fork module rendering, change the vertical Bar, or erase the
# original Floating/Cinematic presets.
rg -Fq 'id: "halo", label: qsTr("Halo")' "$bar_appearance" \
  || fail 'Halo capsule is missing from Bar Studio'
rg -Fq 'ValoraConfig.barStylePreset === "halo"' "$bar" \
  || fail 'Halo is not selectable on the real horizontal bar'
rg -Fq '"cinematic", "halo", "orbit", "ribbon", "ink", "islands"' "$config" \
  || fail 'Halo preset is not restorable from native preferences'
rg -Fq 'surface: "float", group: "transparent", height: 44, radius: 22' "$bar_appearance" \
  || fail 'Halo lost its slender transparent capsule dimensions'
rg -Fq 'ValoraConfig.barModuleLayout = {' "$bar_appearance" \
  || fail 'Halo does not configure the existing native three-zone modules'
rg -Fq 'center: ["clock", "context"]' "$bar_appearance" \
  || fail 'Halo does not center the existing clock and context modules'
rg -Fq 'right: ["tray", "system", "control"]' "$bar_appearance" \
  || fail 'Halo lost existing system/tray/control interactions'
rg -Fq '(barWindow.surfaceStyle === "panel" || barWindow.haloPreset)' "$bar" \
  || fail 'Halo glass backing was lost'
rg -Fq '&& !haloPreset' "$bar" \
  || fail 'Halo overlays separate opaque island backgrounds'
rg -Fq 'barWindow.haloPreset || !barWindow.zoneBackgroundVisible' "$bar" \
  || fail 'Halo did not flatten all three native zone surfaces'
rg -Fq 'readonly property bool haloStyle:' "$workspaces" \
  || fail 'Halo workspace dots are not bound to actual compositor desktops'
rg -Fq 'ValoraConfig.barStylePreset === "halo"' "$workspaces" \
  || fail 'Halo workspace styling is not scoped to its preset'
rg -Fq 'raised: root.priorityMode || (!root.haloStyle && !root.chromaticBackground && !root.integratedBackground)' modules/valora/ValoraContextIsland.qml \
  || fail 'Halo context styling does not preserve privacy/recording emphasis'
rg -Fq 'readonly property bool mediaMode:' modules/valora/ValoraContextIsland.qml \
  || fail 'Halo context styling removed media interaction'
rg -Fq 'border.color: barWindow.haloPreset' "$bar" \
  || fail 'Halo border no longer follows the wallpaper-tinted shared theme'
rg -Fq 'barWindow.haloPreset && barContent.width >= 1100' "$bar" \
  || fail 'Halo zone dividers are not responsive'
# Chromatic Flow is optional and samples two genuine wallpaper colors
# through the *existing* wallpaper palette worker, rather than polling the
# wallpaper or starting another timer for every pill.
wash='modules/valora/ValoraBarChromaticWash.qml'
[[ -f "$wash" ]] || fail 'Chromatic Flow QML is not shipped'
rg -Fq 'ValoraBarChromaticWash 1.0 ValoraBarChromaticWash.qml' modules/valora/qmldir \
  || fail 'Chromatic Flow QML is not registered'
[[ "$(rg -Fc 'ValoraBarChromaticWash {' "$bar")" == 4 ]] \
  || fail 'Chromatic Flow must cover the Panel/Halo backing and all three isolated zones'
flow='modules/valora/ValoraBarFlow.qml'
rg -Fxq 'ValoraBarFlow 1.0 ValoraBarFlow.qml' "$qmldir" || fail 'shared Bar clock is not registered'
for host in "$bar" "$vertical"; do
  [[ "$(rg -Fc 'ValoraBarFlow {' "$host")" == 1 ]] || fail "expected one clock in $host"
  rg -Fq 'onScreen: barWindow.contentShown && barWindow.visible' "$host" || fail "hidden clock in $host"
done
[[ "$(rg -Fc 'flow: barFlow' "$bar")" == 4 ]] || fail 'horizontal zones must share one clock'
rg -Fq 'flow: barFlow' "$vertical" || fail 'vertical wash lost its clock'
rg -Fq 'vertical: true' "$vertical" || fail 'vertical bar lost its gradient orientation'
for contract in \
  'ValoraConfig.barChromaticFlow && ValoraConfig.barShowBackground' \
  'enabled && onScreen && ValoraMotion.enabled' \
  '&& !ValoraPerformance.gameModeActive' \
  'NumberAnimation on phase {' \
  'running: root.animating' \
  'loops: Animation.Infinite' \
  'duration: ValoraConfig.barChromaticSeconds * 1000' \
  'easing.type: Easing.Linear' \
  '? ValoraTheme.accent : ValoraConfig.wallpaperFlowColorA' \
  '? ValoraTheme.accentSecondary : ValoraConfig.wallpaperFlowColorB'; do
  rg -Fq -- "$contract" "$flow" || fail "Chromatic Flow contract missing: $contract"
done
# The previous design layered a 5–45% opacity gradient *over* a tinted
# glass material, washing both colors into a muddy middle. The gradient now
# replaces the original surface fill with a dark, high-contrast two-tone
# material. Its colors stay distinct throughout the whole animation.
for contract in \
  'gradient: Gradient {' \
  'orientation: root.vertical ? Gradient.Vertical : Gradient.Horizontal' \
  'phase: visible ? flow.phase : 0' \
  'firstColor: flow.primary' \
  'secondColor: flow.secondary' \
  'strength: ValoraConfig.barChromaticIntensity' \
  'readonly property color firstTone:' \
  'readonly property color secondTone:' \
  'readonly property real colorStrength:' \
  'opacity: 1' \
  'anchors.fill: parent' \
  'function flowingColor(position) {' \
  'Math.sin(radians)' \
  'position - root.phase' \
  'GradientStop { position: 0.000; color: root.flowingColor(0.000) }' \
  'GradientStop { position: 0.500; color: root.flowingColor(0.500) }' \
  'GradientStop { position: 1.000; color: root.flowingColor(1.000) }' \
  'root.tint(root.materialBase, root.firstColor, root.colorStrength)' \
  'root.tint(root.materialBase, root.secondColor, root.colorStrength)'; do
  rg -Fq -- "$contract" "$wash" || fail "primary chromatic fill lost contract: $contract"
done
for contract in \
  'idleColor: barWindow.chromaticFlowEnabled' \
  '? "transparent"' \
  '!barWindow.chromaticFlowEnabled' \
  '!barWindow.panelPreset || parent === panelSurface' \
  '!barWindow.haloPreset || parent === panelSurface'; do
  rg -Fq -- "$contract" "$bar" || fail "double-layer prevention missing: $contract"
done
if rg -Fq 'id: shiftedTransition' "$wash" \
   || rg -Fq 'SequentialAnimation on phase {' "$flow" \
   || rg -Fq 'opacity: Math.max(0, Math.min(0.45, strength))' "$wash"; then
  fail 'Chromatic Flow reverted to visually static gradient crossfade'
fi
rg -Fq 'root.moduleId !== "separator" && root.moduleId !== "context"' "$module_host" \
  || fail 'module backgrounds were stacked under the gradient'
rg -Fq 'root.chromaticBackground ? "transparent"' "$module_host" \
  || fail 'individual module card still masks the chromatic surface'
rg -Fq 'chromaticBackground: root.chromaticBackground' "$module_host" \
  || fail 'context island still paints its own opaque base'
rg -Fq 'transparentIdle: (root.haloStyle || root.chromaticBackground || root.integratedBackground)' modules/valora/ValoraContextIsland.qml \
  || fail 'chromatic context island still masks the two-tone material'

# Grouped pods own the backdrop for regular context content in all three zones.
[[ "$(rg -Fc 'zoneBackgroundVisible: barWindow.zoneBackgroundVisible' "$bar")" -eq 2 ]] \
  || fail 'one or more horizontal zones can draw an extra pill behind context'
rg -Fq 'integratedBackground: !root.showBackground || root.zoneBackgroundVisible' "$module_host" \
  || fail 'context does not reuse the visible pod backdrop'
rg -Fq '&& !root.priorityMode' modules/valora/ValoraContextIsland.qml \
  || fail 'shared backdrop suppressed priority context styling'

rg -Fq 'zoneBackgroundVisible: centerIsland.ownsBackdrop' "$bar" \
  || fail 'center context does not share the extending island backdrop'
rg -Fq 'bottomMargin: centerIsland.launcherExtension' "$bar" \
  || fail 'the extending island moves its controls'
rg -Fq ': dockGeometry.baseHeight' "$bar" \
  || fail 'the launcher extension changes the bar reservation'
rg -Fq 'autoHide && (!normalReveal || !ValoraConfig.barAutoHidePushWindows)' "$bar" \
  || fail 'opening the search can push windows on an auto-hidden bar'

# The color field must actually travel: opposite hues swap their
# positions halfway through the cycle; phase=1 returns to the identical
# first frame for a seamless repeat. At no sampled point is the complete
# gradient uniformly muddy/grey (the previous crossfade regression).
python3 - <<'PY'
import math
positions = [x / 8 for x in range(9)]
def wave(x, phase):
    v = 0.5 + 0.5 * math.sin(2 * math.pi * (x - phase))
    return v * v * (3 - 2 * v)
for phase in [0, 0.125, 0.25, 0.375, 0.5, 0.625, 0.75, 0.875, 1]:
    values = [wave(x, phase) for x in positions]
    assert max(values) - min(values) > 0.85, (phase, values)
for x in positions:
    assert abs(wave(x, 0) - wave(x, 1)) < 1e-8
assert wave(0.25, 0) > 0.95 and wave(0.25, 0.5) < 0.05
assert wave(0.75, 0) < 0.05 and wave(0.75, 0.5) > 0.95
PY
for setting in barChromaticFlow barChromaticIntensity barChromaticSeconds; do
  rg -Fq "property " "$config" || fail "config properties missing"
  rg -Fq "root.$setting" "$config" || fail "missing persisted Bar value $setting"
done
rg -Fq 'checked: ValoraConfig.barChromaticFlow' "$bar_appearance" \
  || fail 'no opt-out toggle in Bar Studio'
rg -Fq 'ValoraConfig.barChromaticFlow = value' "$bar_appearance" \
  || fail 'Chromatic Flow toggle is not wired'
rg -Fq 'ValoraConfig.barChromaticIntensity = value' "$bar_appearance" \
  || fail 'Chromatic Flow intensity is not user adjustable'
rg -Fq 'ValoraConfig.barChromaticSeconds = Math.round(value)' "$bar_appearance" \
  || fail 'Chromatic Flow cycle time is not user adjustable'
python3 - defaults/native.json <<'PY'
import json
import sys
config = json.load(open(sys.argv[1], encoding="utf-8"))
bar = config["bar"]
assert bar["chromaticFlow"] is False, "Bar gradient must be opt-in"
assert 0.05 <= bar["chromaticIntensity"] <= 0.45
assert 12 <= bar["chromaticSeconds"] <= 60
for key in ("flowColorA", "flowColorB"):
    assert len(config["wallpaper"][key]) == 7
    assert config["wallpaper"][key].startswith("#")
PY

# Existing saved layouts and service calls remain authoritative: no fresh
# timers/Hyprland probes or separate Wayland layer are added for this preset.
if rg -Fq 'Timer {' modules/valora/ValoraBarAppearanceSettings.qml; then
  fail 'Halo Bar Studio gained an unnecessary background timer'
fi


rg -q 'ValoraConfig\.barModuleLayout' "$bar" \
  || fail 'horizontal bar does not consume persisted module layout'
rg -q 'readonly property var activeLayout:[[:space:]]*ValoraBarModuleRegistry\.sanitizeLayout' "$bar" \
  || fail 'horizontal bar does not validate persisted layout through the native registry'
rg -q 'ValoraBarModule[[:space:]]*\{' "$bar" \
  || fail 'horizontal bar does not compose registered module hosts'
for zone in left center right; do
  rg -q "root\.activeLayout\.${zone}" "$bar" || fail "horizontal bar does not render persisted $zone zone"
done

rg -q 'ValoraConfig\.barVerticalModuleLayout' "$vertical" \
  || fail 'vertical bar does not consume persisted vertical module layout'
rg -q 'readonly property var activeLayout:[[:space:]]*ValoraBarModuleRegistry\.sanitizeLayout' "$vertical" \
  || fail 'vertical bar does not validate persisted composition through the native registry'
rg -q 'orientation:[[:space:]]*"vertical"' "$vertical" \
  || fail 'vertical bar does not request vertical module rendering'
for zone in left center right; do
  rg -q "root\.activeLayout\.${zone}" "$vertical" || fail "vertical bar does not render persisted $zone zone"
done

for component in ValoraWorkspaces ValoraSysTray ValoraSystemIcons ValoraClock ValoraContextIsland; do
  rg -q "${component}[[:space:]]*\\{" "$module_host" \
    || fail "ValoraBarModule does not render $component"
done
for service in ValoraNetwork ValoraBluetooth ValoraNotifications ValoraAudio ValoraContext; do
  rg -q "${service}\." "$module_host" || fail "bar module renderer lost native service: $service"
done
# Privacy ownership belongs to the shared context service, not to horizontal or
# vertical bar renderers. Both orientations consume the same icon/mode contract.
rg -q 'ValoraPrivacy\.' "$context" \
  || fail 'Context service lost native privacy ownership'
rg -q 'icon:[[:space:]]*ValoraContext\.icon' "$module_host" \
  || fail 'vertical context renderer no longer consumes the shared context icon'
rg -q 'function activateContextPrimary\(\): void' "$module_host" \
  || fail 'bar module renderer lost context-aware primary routing'
for contract in \
  'property string orientation:[[:space:]]*"horizontal"' \
  'readonly property bool vertical:' \
  'verticalNetworkComponent' \
  'verticalBluetoothComponent' \
  'verticalNotificationsComponent' \
  'verticalClockComponent' \
  'verticalAudioComponent' \
  'verticalSessionComponent' \
  'verticalSeparatorComponent'; do
  rg -q "$contract" "$module_host" || fail "orientation-aware module renderer lost contract: $contract"
done

for contract in \
  'property string orientation:' \
  'ValoraBarAppearanceSettings' \
  'ValoraBarLayoutEditor'; do
  rg -q "$contract" "$bar_studio" || fail "Bar Studio lost composition shell contract: $contract"
done

for contract in \
  'property string orientation:' \
  'ValoraConfig\.barModuleLayout' \
  'ValoraConfig\.barVerticalModuleLayout' \
  'ValoraBarModuleRegistry\.supports\(id, root\.orientation\)' \
  'ValoraBarModuleRegistry\.defaultLayoutFor\(root\.orientation\)' \
  'function commit\(next\): void' \
  'function addModule\(id: string, zone: string, index: int\): void' \
  'function removeAt\(zone: string, index: int\): void' \
  'function moveModule\(sourceZone: string, sourceIndex: int, id: string, targetZone: string, targetIndex: int\): void' \
  'function commitDrop\(targetZone: string\): void' \
  'DropArea' \
  'Drag\.active' \
  'ValoraBarModuleRegistry\.preferredZone'; do
  rg -q "$contract" "$bar_layout_editor" || fail "Bar layout editor lost dual-orientation drag/drop contract: $contract"
done
for label in Horizontal Vertical; do
  rg -q "qsTr\(\"${label}\"\)" "$bar_studio" || fail "Bar Studio lost orientation UX label: $label"
done
for label in Top Middle Bottom Left Center Right; do
  rg -q "qsTr\(\"${label}\"\)" "$bar_layout_editor" || fail "Bar layout editor lost zone UX label: $label"
done
for symbol in 'ValoraConfig\.' 'ValoraState\.'; do
  rg -q "$symbol" "$bar" || fail "ValoraBar lost native framework dependency: $symbol"
  rg -q "$symbol" "$vertical" || fail "ValoraVerticalBar lost native framework dependency: $symbol"
done

if rg -n '^import qs$|^import qs\.services$|^import qs\.modules\.common|^import qs\.modules\.ii|\bConfig\.|\bGlobalStates\.' "$bar" "$vertical" "$module_host" "$module_registry" "$bar_studio"; then
  fail 'Valora bar runtime regressed to inherited config/state/common/ii framework'
fi

if rg -n '^[[:space:]]*(Workspaces|SysTray|SystemIcons)[[:space:]]*\{|\bDateTime\.|\bHyprlandData\.' "$bar" "$vertical" "$module_host"; then
  fail 'Valora bar runtime regressed to inherited workspace/tray/status/time backends'
fi

for symbol in 'Hyprland\.workspaces' 'Hyprland\.monitorFor' 'workspace\.activate\(\)' 'Hyprland\.usingLua'; do
  rg -q "$symbol" "$workspaces" || fail "native workspaces lost required Hyprland contract: $symbol"
done
for contract in \
  'property string orientation:[[:space:]]*"horizontal"' \
  'orientation === "vertical"' \
  'verticalWorkspaces' \
  'horizontalWorkspaces'; do
  rg -q "$contract" "$workspaces" || fail "native workspaces lost orientation contract: $contract"
done
if rg -n '^import qs\.(services|modules\.ii|modules\.common)$|\bWorkspaceModel\b' "$workspaces"; then
  fail 'ValoraWorkspaces regressed to inherited workspace plumbing'
fi

rg -q '^import Quickshell\.Services\.SystemTray$' "$tray" || fail 'native tray does not import Quickshell SystemTray'
for symbol in 'SystemTray\.items' '\.activate\(\)' '\.secondaryActivate\(\)' '\.display\(' '\.scroll\('; do
  rg -q "$symbol" "$tray" || fail "native tray lost required interaction: $symbol"
done
if rg -n '^import qs\.(services|modules\.ii|modules\.common)' "$tray"; then
  fail 'ValoraSysTray regressed to inherited tray plumbing'
fi

for symbol in 'ValoraAudio\.' 'ValoraNetwork\.' 'ValoraBluetooth\.' 'ValoraNotifications\.'; do
  rg -q "$symbol" "$status" || fail "native system icons lost required service: $symbol"
done
if rg -n '^import qs\.(services|modules\.ii|modules\.common)' "$status"; then
  fail 'ValoraSystemIcons regressed to inherited status plumbing'
fi

for symbol in \
  'property bool active:' \
  '\bTimer[[:space:]]*\{' \
  'running:[[:space:]]*root\.active'; do
  rg -q "$symbol" "$clock" || fail "ValoraClock lost idle-safe timer contract: $symbol"
done
rg -q 'active:[[:space:]]*root\.hostActive' "$module_host" \
  || fail 'horizontal module renderer does not suspend ValoraClock while hidden'
rg -q 'running:[[:space:]]*root\.hostActive' "$module_host" \
  || fail 'vertical module renderer does not suspend its clock while hidden'
for host in "$bar" "$vertical"; do
  rg -q 'hostActive:[[:space:]]*barWindow\.visible[[:space:]]*&&[[:space:]]*!barWindow\.fullscreenSuppressed' "$host" \
    || fail "$host does not suspend module timers while fullscreen-suppressed"
done
if rg -n '\bDateTime\.|^import qs\.services$|^import qs\.modules\.common' "$clock"; then
  fail 'ValoraClock regressed to inherited DateTime plumbing'
fi

# Halo zone dividers use the shared density-aware spacing scale rather
# than fixed pixel offsets, keeping the three islands balanced as density changes.
for contract in \
  'readonly property int zoneDividerInset: Math.max(6, ValoraTheme.spacingSmall + 2)' \
  'readonly property int zoneDividerHeight: Math.max(12, ValoraTheme.spacingLarge - 1)' \
  'anchors.rightMargin: barWindow.zoneDividerInset' \
  'anchors.leftMargin: barWindow.zoneDividerInset' \
  'height: barWindow.zoneDividerHeight'; do
  rg -Fq -- "$contract" "$bar" || fail "Bar zone-divider spacing contract missing: $contract"
done
[[ "$(rg -Fc 'height: barWindow.zoneDividerHeight' "$bar")" == 2 ]] \
  || fail 'both Halo zone dividers must share the same vertical rhythm'

# Every preset shares a collision-free three-zone geometry and never
# hides clock/system under a long media title. Width budgets depend only on
# the physical viewport, not a circular width->implicitWidth dependency.
for contract in \
  'readonly property real contentWidthLimit:' \
  'haloPreset ? 1240' \
  'cinematicPreset ? 1360' \
  'readonly property real centerWidthLimit:' \
  'readonly property bool compactWidth:' \
  'readonly property bool narrowWidth:' \
  'readonly property bool ultraNarrow:' \
  'readonly property real sideIslandLimit:' \
  '(width - centerIsland.width) / 2' \
  '- sideInset - zoneGap' \
  'Math.min(barContent.sideIslandLimit, Math.max(0, leftRow.implicitWidth' \
  'Math.min(barContent.sideIslandLimit, Math.max(0, rightRow.implicitWidth' \
  'Math.min(barWindow.centerWidthLimit, Math.max(0, centerRow.implicitWidth' \
  'width: Math.min(parent.width, barWindow.contentWidthLimit)' \
  'anchors.horizontalCenter: parent.horizontalCenter' \
  'densityMode: barWindow.moduleDensity' \
  'compactClock: barWindow.clockCompact' \
  'compactWorkspaces: barWindow.compactWidth' \
  'minimalWorkspaces: barWindow.ultraNarrow'; do
  rg -Fq -- "$contract" "$bar" || fail "horizontal Bar lost responsive geometry: $contract"
done
for file in "$bar" modules/valora/ValoraClock.qml modules/valora/ValoraContextIsland.qml \
            modules/valora/ValoraBarModule.qml modules/valora/ValoraWorkspaces.qml; do
  [[ -f "$file" ]] || fail "required responsive module missing: $file"
done
rg -Fq 'readonly property bool effectiveShowDate: showDate && !compactMode' modules/valora/ValoraClock.qml \
  || fail 'compact Bar no longer hides secondary date'
rg -Fq 'property string densityMode: "full"' modules/valora/ValoraContextIsland.qml \
  || fail 'Bar context cannot switch density'
rg -Fq 'if (root.iconOnly)' modules/valora/ValoraContextIsland.qml \
  || fail 'Bar context has no minimal fallback'
rg -Fq 'if (root.minimalMode)' "$workspaces" \
  || fail 'ultra-narrow bar does not reserve a visible active workspace'
rg -Fq '&& (moduleId === "launcher" || moduleId === "system"))' "$bar" \
  || fail 'ultra-narrow Bar does not reserve a Control Center action'
rg -Fq 'root.moduleId !== "separator" && root.moduleId !== "context"' "$module_host" \
  || fail 'separated/segmented presets draw double surfaces behind context'
rg -Fq '(!root.compactMode && !root.minimalMode)' "$workspaces" \
  || fail 'normal Bar lost full workspace switcher'
python3 - "$bar" <<'PY'
import re
import sys
from pathlib import Path

source = Path(sys.argv[1]).read_text()
for island in ("leftIsland", "centerIsland", "rightIsland"):
    match = re.search(r'id:\s*' + island + r'\b([\s\S]*?)\n\s*RowLayout\s*\{', source)
    if not match or not re.search(r'\bclip:\s*true\b', match.group(1)):
        raise SystemExit(f"{island} no longer clips oversized custom modules")

# Geometry proof for real width limits, center percentages and margins.
# Side islands are capped before the center; a margin + gap is reserved on
# *each* side. Check a range of logical-output sizes and preset profiles.
for screen_width in (320, 480, 590, 680, 770, 960, 1024, 1280, 1540, 1920, 2560, 3840):
    for maximum in (1200, 1240, 1320, 1360, 1400, screen_width):
        width = min(screen_width, maximum)
        ratio = .36 if width < 590 else .38 if width < 770 else .39
        for center_implicit in (0, 80, 240, 420, 750):
            center = min(max(48, min(width * ratio, 460)), center_implicit)
            for edge in (0, 16, 24, 48):
                for halo in (False, True):
                    gap = 3 if width < 590 else 5 if width < 770 else 12 if halo else 10
                    inset = edge + (10 if halo else 0)
                    side_limit = max(0, (width - center) / 2 - inset - gap)
                    left = min(side_limit, 300)
                    right = min(side_limit, 380)
                    left_end = inset + left
                    center_left = (width - center) / 2
                    center_right = (width + center) / 2
                    right_start = width - inset - right
                    # Very narrow windows may have no room for side modules.
                    # In that case the side collapses to zero, never overlaps.
                    assert left_end <= center_left - gap + 1e-7 or left == 0
                    assert right_start >= center_right + gap - 1e-7 or right == 0
PY

# Both bar orientations keep their layer-shell surface resident during fullscreen.
# Content and timers are suspended, exclusion drops to zero, and a zero-sized
# Region makes the transparent surface fully click-through instead of destroying
# and recreating the Wayland surface across game fullscreen transitions.
for file in "$bar" "$vertical"; do
  for symbol in \
    'Hyprland\.monitorFor' \
    'monitorHasFullscreen' \
    'monitorHasSpecialOpen' \
    'effectiveFullscreen' \
    'fullscreenSuppressed' \
    'visible:[[:space:]]*ValoraState\.barOpen[[:space:]]*&&[[:space:]]*!ValoraState\.screenLocked' \
    'mask:[[:space:]]*Region' \
    'barWindow\.fullscreenSuppressed[[:space:]]*\?[[:space:]]*0' \
    'monitorHasSpecialOpen \|\| superShow' \
    'WlrLayer\.Overlay' \
    'target:[[:space:]]*"bar"' \
    'function toggle\(\): void' \
    'function open\(\): void' \
    'function close\(\): void' \
    'function mode\(\): string' \
    'name:[[:space:]]*"barToggle"'; do
    rg -q "$symbol" "$file" || fail "$file lost shared resident bar/runtime contract: $symbol"
  done
done
rg -q 'return[[:space:]]+"horizontal"' "$bar" \
  || fail 'horizontal bar does not identify its active runtime mode'
rg -q 'return[[:space:]]+"vertical"' "$vertical" \
  || fail 'vertical bar does not identify its active runtime mode'
rg -q '^import Quickshell\.Io$' "$vertical" \
  || fail 'vertical bar does not import Quickshell.Io for its IPC handler'

for symbol in \
  'ValoraConfig\.barAutoHide' \
  'ValoraConfig\.barAutoHidePushWindows' \
  'ValoraConfig\.barShowOnSuper' \
  'ValoraState\.superDown' \
  'Behavior on x' \
  'ValoraConfig\.barVerticalModuleLayout' \
  'orientation:[[:space:]]*"vertical"'; do
  rg -q "$symbol" "$vertical" || fail "native vertical bar lost host/runtime contract: $symbol"
done
if rg -n '^import qs$|^import qs\.services$|^import qs\.modules\.common|^import qs\.modules\.ii|\bConfig\.|\bGlobalStates\.|Minimal native vertical|richer parity can evolve' "$vertical"; then
  fail 'ValoraVerticalBar regressed to inherited plumbing or migration-only presentation'
fi

# Shared typography roles keep the Bar's small text consistent without
# shrinking legibility when density presets change.
for contract in \
  'readonly property int typeTiny: 8' \
  'readonly property int typeMicro: 9' \
  'readonly property int typeLabel: 11' \
  'readonly property int typeClock: 12' \
  'readonly property int typeBody: 13' \
  'readonly property int typeTitle: 16'; do
  rg -Fq -- "$contract" modules/valora/ValoraTheme.qml || fail "shared typography role missing: $contract"
done
for contract in \
  'font.pixelSize: ValoraTheme.typeLabel' \
  'font.pixelSize: ValoraTheme.typeMicro'; do
  rg -Fq -- "$contract" modules/valora/ValoraContextIsland.qml || fail "Context Island bypasses typography roles: $contract"
done
rg -Fq 'ValoraTheme.typeTiny' "$workspaces" || fail 'workspace labels bypass shared typography roles'
rg -Fq 'ValoraTheme.typeClock' "$clock" || fail 'clock bypasses shared typography roles'

# Vertical bar clock and count badges use the same legible type scale.
[[ "$(rg -Fc 'font.pixelSize: ValoraTheme.typeCaption' "$module_host")" == 2 ]] \
  || fail 'vertical clock hour/minute bypass shared typography roles'
rg -Fq 'font.pixelSize: ValoraTheme.typeTiny' "$module_host" \
  || fail 'vertical date/badge labels bypass shared typography roles'
rg -Fq 'width: 16' "$module_host" && rg -Fq 'height: 16' "$module_host" \
  || fail 'vertical notification badge lost readable 16px geometry'

# The dots workspace preset is a deliberate Valora signature: a 16px
# neutral surface marker grows into a 16x34 accent pill for the active desktop.
# The spring is shared, finite and disabled under reduced motion/Game Mode.
for contract in \
  'readonly property bool indicatorMotionAllowed: ValoraMotion.transformMotionEnabled' \
  '&& !ValoraPerformance.gameModeActive' \
  'readonly property bool dotStyle: root.workspaceStyle === "dots" && !verticalMode' \
  'root.workspaceStyle === "dots" ? 22' \
  'root.workspaceStyle === "dots" && !root.vertical ? 34' \
  'width: workspaceButton.dotStyle ? (workspaceButton.selected ? 20 : 10)' \
  'height: workspaceButton.dotStyle ? 10' \
  'radius: height / 2' \
  'workspaceButton.occupied ? ValoraTheme.textMuted' \
  'Behavior on width {' \
  'NumberAnimation { duration: ValoraMotion.micro }' \
  'enabled: root.indicatorMotionAllowed'; do
  rg -Fq -- "$contract" "$workspaces" || fail "workspace dot morph lost design contract: $contract"
done
# Workspace app badges reuse Hyprland's live model; avoid polling.
for contract in 'representativeWindow' 'wayland?.appId' 'ValoraAdaptiveIcon' 'Accessible.name' 'workspaceButton.workspaceId'; do
  rg -Fq -- "$contract" "$workspaces" || fail "native workspaces lost app identity/accessibility contract: $contract"
done
# Commented guidance may mention hyprctl: reject executable paths, not prose.
if rg -v '^[[:space:]]*//' "$workspaces" | rg -n 'hyprctl|Process[[:space:]]*\{|Timer[[:space:]]*\{'; then
  fail 'workspace app identity regressed to subprocess polling'
fi

printf 'bar-boundary-audit: horizontal and vertical bars share registry-backed modules, resident fullscreen surfaces, context-owned privacy and independent persisted layouts\n'
