#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() {
  printf 'core-framework-audit: %s\n' "$*" >&2
  exit 1
}

config_module='modules/valora/config'
config="$config_module/ValoraConfig.qml"
paths="$config_module/ValoraPaths.qml"
config_qmldir="$config_module/qmldir"
valora_qmldir='modules/valora/qmldir'
state='modules/valora/ValoraState.qml'
focus='modules/valora/ValoraFocusGrab.qml'
bar='modules/valora/ValoraBar.qml'
launcher='modules/valora/ValoraLauncher.qml'
overview='modules/valora/ValoraOverview.qml'
control_center='modules/valora/ValoraControlCenter.qml'
osd='modules/valora/ValoraOsd.qml'
session='modules/valora/ValoraSessionScreen.qml'
settings='modules/valora/ValoraSettings.qml'
settings_content='modules/valora/ValoraSettingsContentV3.qml'
settings_navigation='modules/valora/ValoraSettingsNavigation.qml'
settings_header='modules/valora/ValoraSettingsPageHeader.qml'
settings_registry='modules/valora/ValoraSettingsPageRegistry.qml'
settings_section_registry='modules/valora/ValoraSettingsSectionRegistry.qml'
settings_router='modules/valora/ValoraSettingsRouter.qml'
settings_section='modules/valora/ValoraSettingsSectionPage.qml'
settings_control='modules/valora/ValoraSettingsControlRow.qml'
settings_preferences='modules/valora/ValoraSettingsPreferences.qml'
settings_language='modules/valora/ValoraSettingsLanguage.qml'
backup='modules/valora/ValoraBackupSettings.qml'
family='panelFamilies/ValoraFamily.qml'
shell='shell.qml'
installer='install/install-valora.sh'
root_qmldir='qmldir'

required=(
  "$config" "$paths" "$config_qmldir" "$valora_qmldir" "$state" "$focus"
  "$bar" "$launcher" "$overview" "$control_center" "$osd" "$session"
  "$settings" "$settings_content" "$settings_navigation" "$settings_header"
  "$settings_registry" "$settings_section_registry" "$settings_router"
  "$settings_section" "$settings_control" "$settings_preferences" "$settings_language"
  "$backup"
  "$family" "$shell" "$installer" "$root_qmldir"
)
for path in "${required[@]}"; do
  [[ -f "$path" ]] || fail "missing core framework path: $path"
done

for registration in \
  '^singleton ValoraPaths .*ValoraPaths.qml$' \
  '^singleton ValoraConfig .*ValoraConfig.qml$'; do
  rg -q "$registration" "$config_qmldir" || fail "missing native config registration: $registration"
done
for registration in \
  '^singleton ValoraFocusGrab .*ValoraFocusGrab.qml$' \
  '^singleton ValoraState .*ValoraState.qml$' \
  '^singleton ValoraSettingsPageRegistry .*ValoraSettingsPageRegistry.qml$' \
  '^singleton ValoraSettingsSectionRegistry .*ValoraSettingsSectionRegistry.qml$' \
  '^singleton ValoraSettingsRouter .*ValoraSettingsRouter.qml$' \
  '^ValoraSettingsNavigation .*ValoraSettingsNavigation.qml$' \
  '^ValoraSettingsPageHeader .*ValoraSettingsPageHeader.qml$' \
  '^ValoraSettingsSectionPage .*ValoraSettingsSectionPage.qml$' \
  '^ValoraSettingsControlRow .*ValoraSettingsControlRow.qml$' \
  '^ValoraSettingsPreferences .*ValoraSettingsPreferences.qml$' \
  '^ValoraSettingsLanguage .*ValoraSettingsLanguage.qml$'; do
  rg -q "$registration" "$valora_qmldir" || fail "missing native module registration: $registration"
done

[[ "$(tr -d '\r' < "$root_qmldir")" == 'module qs' ]] || fail 'root qs module exports legacy types'
if rg -n 'GlobalStates|ValoraLegacyBridge' "$root_qmldir" "$valora_qmldir"; then
  fail 'legacy root/bridge singleton is registered in active modules'
fi

for symbol in 'StandardPaths\.standardLocations' 'Quickshell\.shellPath' 'configDirectory' 'nativeConfigFile' 'notificationsFile' 'defaultAvatarUrl'; do
  rg -q "$symbol" "$paths" || fail "ValoraPaths lost contract: $symbol"
done
if rg -n '^import qs\.|\bDirectories\.' "$paths"; then
  fail 'ValoraPaths depends on inherited path framework'
fi

rg -q 'schemaVersion:[[:space:]]*18' "$config" || fail 'ValoraConfig schema is not v18'
rg -q 'ValoraPaths\.nativeConfigFile' "$config" || fail 'ValoraConfig does not use ValoraPaths'
if rg -n '\bStandardPaths\.|\bDirectories\.|^import qs$|^import qs\.modules\.common|\bConfig\.' "$config"; then
  fail 'ValoraConfig depends on inherited config/path framework'
fi
for property_name in \
  barBottom barVertical barAutoHide barAutoHidePushWindows barShowOnSuper barShowOnSuperDelay barScreenList barShowDate \
  frameEnabled frameThickness frameColor frameBarSideVisible screenRoundingMode screenCornerRadius deadPixelWorkaround \
  hotCornersEnabled hotCornerValueScroll hotCornerClickless hotCornerRegionWidth hotCornerRegionHeight \
  hotCornerBottomLeftAction hotCornerBottomRightAction hotCornerVisualize hotCornerClicklessEnd hotCornerVerticalOffset \
  oskPinned oskLayout profileDisplayName profileAvatarPath quickSliderBrightness quickSliderVolume quickSliderMic \
  contextIslandEnabled mediaOverlayEnabled integrationMode; do
  rg -q "property .* ${property_name}:" "$config" || fail "ValoraConfig missing product property: $property_name"
done

for property_name in \
  barOpen controlCenterOpen overlayOpen regionSelectorOpen screenTranslatorOpen oskOpen settingsOpen \
  sessionOpen osdOpen screenLocked superDown desktopMenuOpen; do
  rg -q "property bool ${property_name}:" "$state" || fail "ValoraState missing runtime property: $property_name"
done
if rg -q "wallpaperSelectorTarget|lockWallpaperPath" "$state" "$config"; then fail "Retired lock wallpaper override is still active"; fi
rg -q "function wallpaperPathForScreen" "$config" || fail "Per-output wallpaper routing is missing"
if rg -n '^[[:space:]]*property string settingsPage:|ValoraState\.settingsPage' modules/valora; then
  fail 'Settings page routing leaked back into global ValoraState'
fi
for contract in \
  'function primaryOpen\(name: string\): bool' \
  'function closePrimarySurfaces\(except: string\): void' \
  'function setPrimaryOpen\(name: string, open: bool\): void' \
  'function togglePrimary\(name: string\): void' \
  'function toggleAction\(name: string\)'; do
  rg -q "$contract" "$state" || fail "ValoraState missing action/coordinator contract: $contract"
done

rg -q '^import Quickshell\.Hyprland$' "$focus" || fail 'ValoraFocusGrab is not bound to Hyprland'
rg -q '\bHyprlandFocusGrab[[:space:]]*\{' "$focus" || fail 'ValoraFocusGrab does not own HyprlandFocusGrab'
if rg -n '^import qs\.|\bWM\.' "$focus"; then
  fail 'ValoraFocusGrab depends on inherited compositor plumbing'
fi

for symbol in \
  'ValoraConfig\.barAutoHide' 'ValoraConfig\.barScreenList' 'ValoraConfig\.barShowDate' \
  'ValoraState\.barOpen' 'ValoraState\.togglePrimary\("controlCenter"\)' 'ValoraState\.screenLocked'; do
  rg -q "$symbol" "$bar" || fail "ValoraBar lost native symbol: $symbol"
done
if rg -n '^import qs$|^import qs\.modules\.common|\bConfig\.|\bGlobalStates\.' "$bar"; then
  fail 'ValoraBar regressed to inherited framework'
fi

for surface in "$launcher" "$settings" "$control_center"; do
  rg -q 'ValoraFocusGrab\.' "$surface" || fail "$surface does not consume ValoraFocusGrab"
  if rg -n '\bGlobalFocusGrab\.|^import qs\.services$' "$surface"; then
    fail "$surface regressed to inherited focus/services"
  fi
done
for symbol in \
  'ValoraState\.controlCenterOpen' 'ValoraState\.setPrimaryOpen\("controlCenter"' \
  'ValoraConfig\.profileDisplayName' 'ValoraSystemInfo\.'; do
  rg -q "$symbol" "$control_center" || fail "ValoraControlCenter lost native symbol: $symbol"
done
if rg -n 'ValoraNotifications\.markAllRead' "$control_center"; then
  fail 'opening Control Center must not silently mark notifications as read'
fi
rg -q 'ValoraNotifications\.markAllRead\(\)' 'modules/valora/ValoraNotificationCenter.qml' \
  || fail 'notification center lost its explicit mark-all-read action'
for symbol in 'ValoraState\.osdOpen' 'ValoraAudio\.' 'ValoraDisplay\.' 'ValoraConfig\.osdTimeout'; do
  rg -q "$symbol" "$osd" || fail "ValoraOsd lost native symbol: $symbol"
done
for symbol in \
  'ValoraState\.sessionOpen' 'ValoraState\.screenLocked' 'ValoraSession\.' \
  'ValoraSessionWarnings\.' 'ValoraSystemInfo\.' 'ValoraConfig\.wallpaperPath'; do
  rg -q "$symbol" "$session" || fail "ValoraSessionScreen lost native symbol: $symbol"
done

rg -q 'ValoraState\.settingsOpen' "$settings" || fail 'ValoraSettings does not own open state'
rg -q 'ValoraState\.setPrimaryOpen\("settings"' "$settings" || fail 'ValoraSettings does not use primary coordinator'
rg -q 'ValoraSettingsContentV3[[:space:]]*\{' "$settings" || fail 'ValoraSettings lost the unified Settings workspace'
if rg -n 'preferencesOpen|backupOpen|openPreferences\(|openBackup\(|showMainSettings\(|onPreferencesRequested|onBackupRequested|onLanguageRequested' "$settings"; then
  fail 'Settings window reintroduced special overlay routing state'
fi
if rg -n '\bGlobalStates\.settingsOpen\b|^import qs$|^import qs\.modules\.common|\bMaterialSymbol[[:space:]]*\{' "$settings"; then
  fail 'ValoraSettings regressed to inherited root/common/widgets'
fi

for symbol in \
  'ValoraSettingsPageRegistry\.pages' 'ValoraSettingsPageRegistry\.resolvePageIndex' \
  'ValoraSettingsNavigation[[:space:]]*\{' 'ValoraSettingsPageHeader[[:space:]]*\{' \
  'target:[[:space:]]*ValoraSettingsRouter' 'function onPageRequested\(pageKey: string, controlKey: string\): void' \
  'ValoraSettingsRouter\.request\(root\.pages\[index\]\.key, ""\)' \
  'function loadCurrentPage\(animated: bool\): void' \
  'root\.currentPageInfo\?\.source' \
  'pageLoader\.source[[:space:]]*=[[:space:]]*nextSource' \
  'pageOwnsHeader'; do
  rg -q "$symbol" "$settings_content" || fail "ValoraSettingsContent lost unified coordinator contract: $symbol"
done
if rg -q 'externalSurface|ValoraPaths\.defaultAvatarUrl|ValoraConfig\.profile(DisplayName|AvatarPath)|function componentForKind\(|sourceComponent:' "$settings_content"; then
  fail 'ValoraSettingsContent reabsorbed routing/profile responsibilities'
fi

for symbol in \
  'ValoraPaths\.defaultAvatarUrl' 'ValoraConfig\.profileDisplayName' 'ValoraConfig\.profileAvatarPath' \
  'ValoraSystemInfo\.' 'ValoraSettingsPageRegistry\.isFirstInGroup' 'signal pageRequested\(int index\)'; do
  rg -q "$symbol" "$settings_navigation" || fail "ValoraSettingsNavigation lost ownership contract: $symbol"
done
for symbol in \
  'property var pageInfo:' 'property var displayedPageInfo:' \
  'root\.displayedPageInfo\?\.icon' 'root\.displayedPageInfo\?\.name' 'root\.displayedPageInfo\?\.subtitle' \
  'root\.displayedPageInfo[[:space:]]*=[[:space:]]*root\.pageInfo' 'id:[[:space:]]*headerSwap'; do
  rg -q "$symbol" "$settings_header" || fail "ValoraSettingsPageHeader lost animated ownership contract: $symbol"
done

for symbol in \
  'readonly property var pages:' 'readonly property var aliases:' 'readonly property var routeAliases:' \
  'function resolvePageIndex\(' 'function resolveRoute\(' 'function sectionEntries\(' 'function searchEntries\(' \
  'source:[[:space:]]*"ValoraSettingsPreferences\.qml"' 'source:[[:space:]]*"ValoraBackupSettings\.qml"' \
  'source:[[:space:]]*"ValoraSettingsLanguage\.qml"' \
  'externalSurface:[[:space:]]*"displaySettings"'; do
  rg -q "$symbol" "$settings_registry" || fail "ValoraSettingsPageRegistry lost unified route contract: $symbol"
done
if rg -q 'key:[[:space:]]*"preferences".*hideHeader:[[:space:]]*true' "$settings_registry"; then
  fail 'Keyboard & Motion regressed to duplicate local header ownership'
fi

for alias in keybinds shortcuts keyboard motion animations animation; do
  rg -q "\"${alias}\"[[:space:]]*:" "$settings_registry" || fail "Settings route registry lost deep alias: $alias"
done

for symbol in \
  'readonly property var extensions:' 'source:[[:space:]]*"ValoraBarStudio\.qml"' \
  'function extension\(sectionKey: string\): var' 'function source\(sectionKey: string\): string' \
  'function ownsControl\(sectionKey: string, controlKey: string\): bool'; do
  rg -q "$symbol" "$settings_section_registry" || fail "ValoraSettingsSectionRegistry lost extension contract: $symbol"
done

for symbol in \
  'signal pageRequested\(string pageKey, string controlKey\)' \
  'function splitRoute\(route: string, control: string\): var' \
  'function request\(route: string, control: string\): bool' \
  'function requestSearch\(section: string, key: string\): bool' \
  'ValoraSettingsPageRegistry\.resolveRoute' 'ValoraSettingsPageRegistry\.resolvePageIndex' \
  'ValoraState\.setPrimaryOpen\(page\.externalSurface, true\)'; do
  rg -q "$symbol" "$settings_router" || fail "ValoraSettingsRouter lost unified routing contract: $symbol"
done
if rg -n 'specialAliases|preferencesRequested|backupRequested|languageRequested|legacyStateBridge|onSettingsPageChanged' "$settings_router"; then
  fail 'ValoraSettingsRouter reintroduced special/legacy route transport'
fi

for symbol in \
  'ValoraSettingsPageRegistry\.sectionEntries' 'ValoraSettingsSectionRegistry\.source' \
  'ValoraSettingsSectionRegistry\.ownsControl' 'ValoraSettingsControlRow[[:space:]]*\{' \
  'Loader[[:space:]]*\{' 'source:[[:space:]]*root\.extensionSource'; do
  rg -q "$symbol" "$settings_section" || fail "ValoraSettingsSectionPage lost generic section composition contract: $symbol"
done
for symbol in 'ValoraConfig\[' 'ValoraSwitch[[:space:]]*\{' 'ValoraSlider[[:space:]]*\{' 'Controls\.ComboBox[[:space:]]*\{' 'TextInput[[:space:]]*\{' 'function changeNumber\(delta: real\): void'; do
  rg -q "$symbol" "$settings_control" || fail "ValoraSettingsControlRow lost config-bound control contract: $symbol"
done
if rg -q 'ValoraConfig\[|ValoraBarStudio[[:space:]]*\{|sectionKey[[:space:]]*===?[[:space:]]*"bar"' "$settings_section"; then
  fail 'ValoraSettingsSectionPage reabsorbed config-bound or section-specific implementation'
fi

rg -q 'ValoraPreferencesHub[[:space:]]*\{' "$settings_preferences" || fail 'unified preferences page lost PreferencesHub'
rg -q 'function goTo\(control: string\): void' "$settings_preferences" || fail 'unified preferences page lost deep-link tab routing'
rg -q 'ValoraSettingsRouter\.request\("home", ""\)' "$settings_preferences" || fail 'preferences back action bypasses Settings router'
rg -q 'ValoraI18n\.supportedLanguages' "$settings_language" || fail 'language page lost supported-language source'
rg -q 'ValoraI18n\.setLanguage' "$settings_language" || fail 'language page cannot apply runtime language'

if rg -n '^import qs$|\bDirectories\.|\bConfig\.|\bGlobalStates\.|\.\./ii/settings/pages|modules/ii/settings/pages|compatibilityConfigFile' \
  "$settings_content" "$settings_navigation" "$settings_header" "$settings_registry" "$settings_section_registry" "$settings_router" "$settings_section" "$settings_control" "$settings_preferences" "$settings_language"; then
  fail 'Valora Settings architecture regressed to inherited settings/config/path framework'
fi

rg -q 'ValoraConfig\.barVertical' "$family" || fail 'ValoraFamily does not route bar orientation through native config'
if rg -n '^import qs\.modules\.common|^import qs\.modules\.ii|\bConfig\.|\bGlobalStates\.|\bValoraLegacyBridge\b' "$family"; then
  fail 'ValoraFamily composition root depends on inherited framework'
fi

rg -q '^import "modules/valora/config"$' "$shell" || fail 'shell bootstrap does not import native config'
rg -q 'active:[[:space:]]*ValoraConfig\.ready' "$shell" || fail 'shell bootstrap is not gated by native config readiness'
rg -q 'component:[[:space:]]*ValoraFamily[[:space:]]*\{' "$shell" || fail 'shell bootstrap does not load ValoraFamily'
if rg -n '^import "modules/common"|^import "services"|\bConfig\.|\bGlobalStates\.|\bIllogicalImpulseFamily\b|\bValoraLegacyBridge\b' "$shell"; then
  fail 'shell bootstrap resolves inherited framework/family/bridge'
fi

rg -q '^import Quickshell\.Hyprland$' "$bar" || fail 'ValoraBar lost direct Hyprland integration'
for symbol in \
  'HYPR_LUA_SNIPPET' 'hyprland\.lua' 'require\("valora"\)' \
  'quickshell:valoraLauncherToggle' 'quickshell:settingsToggle' \
  'quickshell:sidebarRightToggle' 'quickshell:valoraMediaOverlayToggle'; do
  rg -q "$symbol" "$installer" || fail "installer lost Hyprland Lua symbol: $symbol"
done
rg -q 'hl\.bind\("SUPER \+ R"' "$installer" || fail 'installer lost SUPER+R launcher bind'
rg -q 'hl\.bind\("SUPER \+ Escape"' "$installer" || fail 'installer lost SUPER+Escape settings bind'

printf 'core-framework-audit: native paths/config/state/focus, Settings routing, explicit notification read action and boot boundaries are valid\n'
