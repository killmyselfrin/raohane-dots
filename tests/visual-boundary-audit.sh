#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() {
  printf 'visual-boundary-audit: %s\n' "$*" >&2
  exit 1
}

theme='modules/valora/ValoraTheme.qml'
catalog='modules/valora/ValoraThemeCatalog.qml'
config='modules/valora/config/ValoraConfig.qml'
defaults='defaults/native.json'
launcher='modules/valora/ValoraLauncher.qml'
launcher_search='modules/valora/ValoraLauncherSearchBar.qml'
launcher_mode='modules/valora/ValoraLauncherModeBar.qml'
launcher_idle='modules/valora/ValoraLauncherIdleContent.qml'
launcher_results='modules/valora/ValoraLauncherResultsView.qml'
launcher_footer='modules/valora/ValoraLauncherFooter.qml'
media='modules/valora/ValoraMediaOverlay.qml'
media_hud='modules/valora/ValoraMediaPlayerHud.qml'
media_header='modules/valora/ValoraMediaLyricsHeader.qml'
media_status='modules/valora/ValoraMediaLyricsStatus.qml'
control='modules/valora/ValoraControlCenter.qml'
control_header='modules/valora/ValoraControlCenterHeader.qml'
control_footer='modules/valora/ValoraControlCenterFooter.qml'
settings='modules/valora/ValoraSettings.qml'
settings_content='modules/valora/ValoraSettingsContentV3.qml'
settings_navigation='modules/valora/ValoraSettingsNavigation.qml'
settings_header='modules/valora/ValoraSettingsPageHeader.qml'
settings_section='modules/valora/ValoraSettingsSectionPage.qml'
settings_control='modules/valora/ValoraSettingsControlRow.qml'
settings_home='modules/valora/ValoraSettingsHome.qml'
bar='modules/valora/ValoraBar.qml'
bar_module='modules/valora/ValoraBarModule.qml'
vertical='modules/valora/ValoraVerticalBar.qml'
dock='modules/valora/ValoraDock.qml'
context='modules/valora/ValoraContextIsland.qml'
notification='modules/valora/ValoraNotificationCard.qml'
surface='modules/valora/ValoraSurface.qml'
icon_button='modules/valora/ValoraIconButton.qml'
motion='modules/valora/ValoraMotion.qml'
slider='modules/valora/ValoraSlider.qml'
switch='modules/valora/ValoraSwitch.qml'
clock='modules/valora/ValoraClock.qml'
quick='modules/valora/ValoraQuickControls.qml'
quick_tile='modules/valora/ValoraQuickControlTile.qml'
session='modules/valora/ValoraSessionScreen.qml'
task_manager='modules/valora/ValoraTaskManager.qml'
overlay='modules/valora/ValoraOverlay.qml'
lock_surface='modules/valora/ValoraLockSurface.qml'
polkit='modules/valora/ValoraPolkit.qml'
dropshelf='modules/valora/ValoraDropShelfPanel.qml'
translator='modules/valora/ValoraScreenTranslator.qml'
osk='modules/valora/ValoraOnScreenKeyboard.qml'
osk_key='modules/valora/ValoraOskKey.qml'

for file in \
  "$theme" "$catalog" "$config" "$defaults" "$launcher" "$launcher_search" "$launcher_mode" "$launcher_idle" "$launcher_results" "$launcher_footer" \
  "$media" "$media_hud" "$media_header" "$media_status" "$control" "$control_header" "$control_footer" "$settings" "$settings_content" \
  "$settings_navigation" "$settings_header" "$settings_section" "$settings_control" "$settings_home" "$bar" "$bar_module" "$vertical" "$dock" \
  "$context" "$notification" "$surface" "$icon_button" "$motion" "$slider" "$switch" "$clock" "$quick" "$quick_tile" \
  "$session" "$task_manager" "$overlay" "$lock_surface" "$polkit" "$dropshelf" "$translator" "$osk" "$osk_key"; do
  [[ -f "$file" ]] || fail "missing visual surface: $file"
done

for token in \
  background backgroundElevated surface surfaceRaised surfaceDeep surfaceSubtle \
  surfaceHover surfacePressed border borderStrong borderFaint highlight \
  text textMuted textFaint accent accentSecondary accentBlue accentSoft \
  accentHover accentPressed accentGlow accentBorder success warning critical info \
  radiusTiny radiusSmall radius radiusLarge radiusHero animationFast animationDuration animationSlow; do
  rg -q "property .* ${token}:" "$theme" || fail "theme lost design token: $token"
done

rg -q 'ValoraConfig\.themePreset' "$theme" || fail 'theme engine is not driven by persisted ValoraConfig selection'
rg -q 'readonly property var presets:' "$theme" || fail 'theme engine lost its preset catalog'
for preset in valora-dark paper rose-glass sage-glass slate sand ink-dark midnight; do
  rg -q "id:[[:space:]]*\"${preset}\"" "$theme" || fail "theme preset missing: $preset"
done
rg -q 'property string themePreset:[[:space:]]*"valora-dark"' "$config" || fail 'native config does not default to Valora'
rg -q '"themePreset"[[:space:]]*:[[:space:]]*"valora-dark"' "$defaults" || fail 'native defaults do not select Valora'
# Valora's primary material is intentionally implemented with existing QML
# color/shape tokens without expensive shader dependencies.
rg -Fq 'background: "#1d1d2b", backgroundElevated: "#252536"' "$theme" \
  || fail 'Valora lost its layered matte palette'
rg -Fq 'accent: "#d2afff"' "$theme" \
  || fail 'Valora lost its subdued mauve accent'
rg -Fq 'Math.round((mattePreset ? 8 : 16) * radiusScale)' "$theme" \
  || fail 'Valora modular surface radius regressed'
rg -Fq 'Math.round((mattePreset ? 10 : 20) * radiusScale)' "$theme" \
  || fail 'Valora raised surface radius regressed'
rg -Fq 'root.raised ? 0.095 : 0.055' "$surface" \
  || fail 'Valora soft raised glass rim regressed'

rg -q 'ValoraTheme\.presets' "$catalog" || fail 'Theme Library does not consume the shared preset source'
rg -q 'ValoraConfig\.themePreset[[:space:]]*=' "$catalog" || fail 'Theme Library cannot apply a preset live'

if rg -n '^[[:space:]]*(topPadding|bottomPadding):' "$catalog"; then
  fail 'Theme Library uses padding properties unsupported by QtQuick.Layouts ColumnLayout'
fi

for key in \
  glassOpacity borderStrength radiusScale densityScale motionScale accentStrength sheenEnabled \
  dockHoverScale contextIslandScale contextIslandDetail contextIslandIndicators \
  notificationScale notificationCompact notificationBodyLines; do
  rg -q "${key}" "$config" || fail "native style schema missing: $key"
  rg -q "\"${key}\"" "$defaults" || fail "native style defaults missing: $key"
done
for key in dockHoverScale contextIslandScale contextIslandDetail contextIslandIndicators notificationScale notificationCompact notificationBodyLines; do
  rg -q "${key}" "$catalog" || fail "Advanced Surfaces UI missing: $key"
done
rg -q 'dockHoverScale' "$dock" || fail 'Dock does not consume advanced hover scale'
rg -q 'contextIslandScale' "$context" || fail 'Context Island does not consume advanced scale'
rg -q 'contextIslandDetail' "$context" || fail 'Context Island does not consume detail visibility'
rg -q 'contextIslandIndicators' "$context" || fail 'Context Island does not consume indicator visibility'
rg -q 'notificationScale' "$notification" || fail 'Notification card does not consume advanced scale'
rg -q 'notificationCompact' "$notification" || fail 'Notification card does not consume compact mode'
rg -q 'notificationBodyLines' "$notification" || fail 'Notification card does not consume body-line limit'

rg -q 'property bool raised:[[:space:]]*false' "$surface" || fail 'ValoraSurface lost its raised-state contract'
rg -q 'property bool active:[[:space:]]*false' "$surface" || fail 'ValoraSurface lost its active-state contract'
rg -q 'property bool hovered:[[:space:]]*false' "$surface" || fail 'ValoraSurface lost its hovered-state contract'
rg -q 'ValoraTheme\.surfaceRaised' "$surface" || fail 'ValoraSurface no longer owns the raised surface token'
rg -q 'ValoraTheme\.accentBorder' "$surface" || fail 'ValoraSurface no longer owns the active accent-border token'
rg -q 'showSheen' "$surface" || fail 'ValoraSurface lost the shared glass highlight contract'

rg -q 'motionScale' "$motion" || fail 'shared motion system no longer consumes persisted motion scale'
rg -q 'ValoraMotion\.' "$surface" || fail 'shared surface no longer consumes the motion system'
rg -q 'ValoraIcon[[:space:]]*\{' "$icon_button" || fail 'shared icon button no longer renders through ValoraIcon'
rg -q 'ValoraMotion\.' "$icon_button" || fail 'shared icon button lost tactile motion'
rg -q 'ValoraMotion\.' "$slider" || fail 'shared slider lost tactile motion'
rg -q 'ValoraMotion\.' "$switch" || fail 'shared switch lost tactile motion'
rg -q 'ValoraSlider[[:space:]]*\{' "$quick" || fail 'Quick Controls regressed from the shared slider'
rg -q 'ValoraMediaPlayerHud[[:space:]]*\{' "$media" || fail 'Media Overlay lost the extracted player HUD'
rg -q 'ValoraSlider[[:space:]]*\{' "$media_hud" || fail 'Media Player HUD regressed from the shared slider'
rg -q 'ValoraSlider[[:space:]]*\{' "$catalog" || fail 'Style Studio regressed from the shared slider'
rg -q 'ValoraSwitch[[:space:]]*\{' "$catalog" || fail 'Style Studio regressed from the shared switch'
rg -q 'ValoraSwitch[[:space:]]*\{' "$settings_control" || fail 'Settings control rows regressed from the shared switch'
rg -q 'ValoraSlider[[:space:]]*\{' "$settings_control" || fail 'Settings numeric controls regressed from the shared slider'
rg -q 'Controls\.ComboBox[[:space:]]*\{' "$settings_control" || fail 'Settings choice controls lost the styled dropdown'
rg -q 'ValoraIconButton[[:space:]]*\{' "$media_hud" || fail 'Media Player HUD regressed from shared tactile icon buttons'
rg -q 'ValoraControlCenterHeader[[:space:]]*\{' "$control" || fail 'Control Center lost the extracted tactile header'
rg -q 'ValoraControlCenterFooter[[:space:]]*\{' "$control" || fail 'Control Center lost the extracted tactile footer'
rg -q 'ValoraIconButton[[:space:]]*\{' "$control_header" || fail 'Control Center header regressed from shared tactile icon buttons'
rg -q 'ValoraIconButton[[:space:]]*\{' "$control_footer" || fail 'Control Center footer regressed from shared tactile icon buttons'
rg -q 'ValoraIconButton[[:space:]]*\{' "$osk" || fail 'OSK shell regressed from shared tactile icon buttons'
rg -q 'ValoraSettingsControlRow[[:space:]]*\{' "$settings_section" || fail 'Settings section no longer composes reusable control rows'

# Coordinators are intentionally presentation-light. Shared surfaces for
# Settings live in extracted navigation/header/section implementations, while
# Control Center frame buttons live in its extracted Header/Footer components.
shared_surfaces=(
  "$launcher" "$media" "$control" "$settings" "$settings_navigation" "$settings_header" "$settings_section" "$settings_home" \
  "$bar" "$vertical" "$dock" "$session" "$task_manager" "$overlay" "$lock_surface" "$polkit" "$dropshelf" "$translator" "$osk"
)
for file in "${shared_surfaces[@]}"; do
  rg -q 'ValoraSurface[[:space:]]*\{' "$file" || fail "$file no longer uses the shared ValoraSurface primitive"
done

# Surface elevation and sheen are presentation choices owned by each component.
# The boundary audit intentionally checks shared ValoraSurface/theme ownership
# instead of freezing every shell surface to one raised/matte treatment.

for file in "$context" "$dock" "$control" "$media" "$session" "$task_manager" "$overlay" "$lock_surface" "$polkit" "$dropshelf" "$translator" "$osk"; do
  rg -q 'ValoraTheme\.(accent|accentSecondary|accentGlow|accentBorder)' "$file" || fail "$file lost the centralized Valora accent system"
done

# Launcher visual ownership is intentionally split across extracted presentation
# surfaces. The coordinator owns search/execution state; accent hierarchy lives
# in the controls that actually render it.
for file in "$launcher_search" "$launcher_mode" "$launcher_idle" "$launcher_results"; do
  rg -q 'ValoraTheme\.(accent|accentSecondary|accentGlow|accentBorder)' "$file" || fail "$file lost Launcher accent ownership"
done

if rg -n '#76171420|#8b2b203b|#841c1826|#1fc56cff' "$quick" "$quick_tile" "$control" "$settings" "$settings_content" "$settings_navigation" "$settings_header" "$settings_section" "$settings_control"; then
  fail 'minimal primary controls contain retired cyber-noir hard-coded colors'
fi
rg -q 'ValoraTheme\.surfaceSubtle' "$quick_tile" || fail 'Quick Control tiles do not consume quiet surface tokens'
rg -q 'ValoraTheme\.accentSoft' "$quick_tile" || fail 'Quick Control tiles lost soft active-state fill'
rg -q 'ValoraTheme\.presetSurfaceDeep' "$settings_content" || fail 'Settings coordinator lost the solid navigation pane'
rg -q 'ValoraSettingsNavigation[[:space:]]*\{' "$settings_content" || fail 'Settings coordinator no longer composes extracted navigation'
rg -q 'ValoraSettingsPageHeader[[:space:]]*\{' "$settings_content" || fail 'Settings coordinator no longer composes extracted page header'

edge_surfaces=("$session" "$task_manager" "$overlay" "$lock_surface" "$polkit" "$dropshelf" "$translator" "$osk" "$osk_key")
if rg -n '#18ffffff|#20ffffff|#24ffffff|#10ffffff|#12ffffff|#14ffffff|#2affffff|#35ffffff|#63171320|#3814111c|#74120f19|#1fc56cff|#2cff668c|#32ff668c' "${edge_surfaces[@]}"; then
  fail 'a system/edge surface reintroduced retired one-off glass/neon colors'
fi

for file in "$session" "$task_manager" "$overlay" "$lock_surface" "$polkit" "$dropshelf" "$translator" "$osk"; do
  rg -q 'ValoraIcon(Button)?[[:space:]]*\{' "$file" || fail "$file no longer uses the shared Material-symbol icon system"
done

if rg -n 'VALORA / SIDE|VALORA / SESSION|VALORA / LOCK|VALORA / POLKIT|VALORA / OVERLAY|text:[[:space:]]*"[⌕◎▧文⚙⏻⏮⏭♪⌨ラ⌫↵]"' \
  "$session" "$task_manager" "$overlay" "$lock_surface" "$polkit" "$dropshelf" "$translator" "$osk" "$osk_key" "$launcher" "$bar" "$vertical"; then
  fail 'an active surface regressed to decorative legacy labels or arbitrary glyph controls'
fi

placement='modules/valora/ValoraPanelPlacement.js'
rg -Fq 'implicitHeight: dockGeometry.baseHeight + (canDockLauncher ? dockGeometry.launcherStretch : 0)' "$bar" || fail 'horizontal bar lost its shared geometry or launcher stretch allowance'
rg -Fq 'const baseHeight = Math.max(40, podHeight + 2 * outerGap)' "$placement" || fail 'horizontal bar lost the adaptive compositor height floor'
rg -Fq 'const podHeight = Math.max(34, Math.min(64,' "$placement" || fail 'horizontal bar lost safe adaptive pod-height bounds'
rg -q 'ValoraBarModule[[:space:]]*\{' "$bar" || fail 'horizontal bar no longer composes through the native module host'
rg -q 'ValoraBarModule[[:space:]]*\{' "$vertical" || fail 'vertical bar no longer composes through the native module host'
rg -q 'orientation:[[:space:]]*"vertical"' "$vertical" || fail 'vertical bar does not request vertical module presentation'
rg -q 'ValoraContextIsland[[:space:]]*\{' "$bar_module" || fail 'horizontal bar module host lost the centered Context Island'
rg -q 'ValoraIconButton[[:space:]]*\{' "$bar_module" || fail 'shared bar module host no longer uses tactile icon buttons'
rg -q 'ValoraClock[[:space:]]*\{' "$bar_module" || fail 'horizontal bar module host lost the shared clock hierarchy'
rg -q 'ValoraTheme\.(textMuted|textFaint)' "$bar_module" || fail 'shared bar module host lost restrained vertical text hierarchy'
rg -q 'ValoraTheme\.(textMuted|textFaint)' "$icon_button" || fail 'shared icon button lost restrained secondary icon hierarchy'
rg -q 'ValoraTheme\.(textMuted|textFaint)' "$clock" || fail 'shared clock lost restrained secondary text hierarchy'
rg -q 'ValoraTheme\.islandHeight' "$context" || fail 'Context Island no longer derives from the shared height token'

rg -q 'Flickable[[:space:]]*\{' "$settings_home" || fail 'Settings home lost scrollable application layout'
rg -q 'component OverviewRow:[[:space:]]*Item' "$settings_home" || fail 'Settings home lost compact overview rows'
rg -q 'ValoraSettingsControlRow[[:space:]]*\{' "$settings_home" || fail 'Settings home lost direct common-setting rows'
rg -q 'component InfoRow:[[:space:]]*Item' "$settings_home" || fail 'Settings home lost compact read-only system rows'
rg -q 'ValoraSettingsRouter\.request' "$settings_home" || fail 'Settings home overview links no longer use the shared router'
if rg -q 'component CategorySection|personalizePages|shellPages|systemPages' "$settings_home"; then
  fail 'Settings home duplicates the navigation sidebar'
fi
rg -q 'ValoraScenes\.activeSceneId' "$settings_home" || fail 'Settings home lost live Scene summary'
rg -q 'ValoraUpdater\.(updateAvailable|checking|applying|errorText)' "$settings_home" || fail 'Settings home lost cached updater summary'
if rg -q 'ValoraWallpapers\.|ValoraNetwork\.|ValoraAudio\.|ValoraPrivacy\.' "$settings_home"; then
  fail 'Settings home regressed to dashboard telemetry instead of settings navigation'
fi
if rg -q 'ValoraScenes\.(activate|reset|setAutoSwitch)|ValoraUpdater\.(checkNow|applyUpdate)' "$settings_home"; then
  fail 'Settings home became a duplicate Scene/update control surface instead of a read-only overview'
fi

if rg -n 'VALORA / LAUNCHER|LIVE CONFIG|id:[[:space:]]*hero' "$launcher" "$media" "$control" "$settings"; then
  fail 'a primary surface regressed to legacy one-off chrome'
fi

for file in "$control" "$dock" "$session" "$task_manager" "$overlay" "$lock_surface" "$polkit" "$dropshelf" "$translator"; do
  rg -q 'ValoraTheme\.(textMuted|textFaint)' "$file" || fail "$file lost restrained secondary text hierarchy"
done
for file in "$launcher_search" "$launcher_mode" "$launcher_idle" "$launcher_results" "$launcher_footer"; do
  rg -q 'ValoraTheme\.(textMuted|textFaint)' "$file" || fail "$file lost restrained Launcher text hierarchy"
done
for file in "$media_hud" "$media_header" "$media_status"; do
  rg -q 'ValoraTheme\.(textMuted|textFaint)' "$file" || fail "$file lost restrained media text hierarchy"
done
rg -q 'ValoraTheme\.(textMuted|textFaint)' "$settings_navigation" || fail 'Settings navigation lost restrained secondary text hierarchy'
rg -q 'ValoraTheme\.(textMuted|textFaint)' "$settings_header" || fail 'Settings page header lost restrained secondary text hierarchy'
rg -q 'ValoraSettingsControlRow[[:space:]]*\{' "$settings_section" || fail 'Settings section renderer lost delegated control-row hierarchy'
rg -q 'ValoraTheme\.(textMuted|textFaint)' "$settings_control" || fail 'Settings control row lost restrained secondary text hierarchy'

printf 'visual-boundary-audit: minimalist themes, application-style Settings with solid navigation/header and reusable control rows, shared motion/slider/switch/icon controls, composable horizontal/vertical bars, registry-backed Quick Controls, extracted Launcher/Media/Control Center presentation, Task Manager/Command Deck, persisted Style Studio/Advanced Surfaces, matte media overlay, matte shell/system chrome and stable geometry are valid\n'
