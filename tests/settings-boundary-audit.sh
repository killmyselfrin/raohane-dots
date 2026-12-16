#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() {
  printf 'settings-boundary-audit: %s\n' "$*" >&2
  exit 1
}

settings='modules/valora/ValoraSettings.qml'
search='modules/valora/ValoraSettingsSearch.qml'
content='modules/valora/ValoraSettingsContentV3.qml'
navigation='modules/valora/ValoraSettingsNavigation.qml'
header='modules/valora/ValoraSettingsPageHeader.qml'
registry='modules/valora/ValoraSettingsPageRegistry.qml'
section_registry='modules/valora/ValoraSettingsSectionRegistry.qml'
router='modules/valora/ValoraSettingsRouter.qml'
section='modules/valora/ValoraSettingsSectionPage.qml'
control_row='modules/valora/ValoraSettingsControlRow.qml'
preferences='modules/valora/ValoraSettingsPreferences.qml'
preferences_hub='modules/valora/ValoraPreferencesHub.qml'
language='modules/valora/ValoraSettingsLanguage.qml'
backup='modules/valora/ValoraBackupSettings.qml'
home='modules/valora/ValoraSettingsHome.qml'
catalog='modules/valora/ValoraThemeCatalog.qml'
bar_studio='modules/valora/ValoraBarStudio.qml'
bar_appearance='modules/valora/ValoraBarAppearanceSettings.qml'
bar_layout_editor='modules/valora/ValoraBarLayoutEditor.qml'
quick_studio='modules/valora/ValoraQuickControlsStudio.qml'
quick_runtime='modules/valora/ValoraQuickControls.qml'
quick_registry='modules/valora/ValoraQuickControlRegistry.qml'
about='modules/valora/ValoraSettingsAbout.qml'
config='modules/valora/config/ValoraConfig.qml'
defaults='defaults/native.json'
state='modules/valora/ValoraState.qml'
qmldir='modules/valora/qmldir'

required=(
  "$settings" "$search" "$content" "$navigation" "$header" "$registry" "$section_registry" "$router"
  "$section" "$control_row" "$preferences" "$preferences_hub" "$language" "$backup" "$home" "$catalog"
  "$bar_studio" "$bar_appearance" "$bar_layout_editor" "$quick_studio" "$quick_runtime" "$quick_registry" "$about" "$config" "$defaults" "$state" "$qmldir"
)
for path in "${required[@]}"; do
  [[ -f "$path" ]] || fail "missing settings path: $path"
done

for registration in \
  '^ValoraSettingsSearch .*ValoraSettingsSearch.qml$' \
  '^ValoraSettingsContentV3 .*ValoraSettingsContentV3.qml$' \
  '^ValoraSettingsNavigation .*ValoraSettingsNavigation.qml$' \
  '^ValoraSettingsPageHeader .*ValoraSettingsPageHeader.qml$' \
  '^singleton ValoraSettingsPageRegistry .*ValoraSettingsPageRegistry.qml$' \
  '^singleton ValoraSettingsSectionRegistry .*ValoraSettingsSectionRegistry.qml$' \
  '^singleton ValoraSettingsRouter .*ValoraSettingsRouter.qml$' \
  '^singleton ValoraQuickControlRegistry .*ValoraQuickControlRegistry.qml$' \
  '^ValoraSettingsSectionPage .*ValoraSettingsSectionPage.qml$' \
  '^ValoraSettingsControlRow .*ValoraSettingsControlRow.qml$' \
  '^ValoraSettingsPreferences .*ValoraSettingsPreferences.qml$' \
  '^ValoraSettingsLanguage .*ValoraSettingsLanguage.qml$' \
  '^ValoraBackupSettings .*ValoraBackupSettings.qml$' \
  '^ValoraQuickControlsStudio .*ValoraQuickControlsStudio.qml$'; do
  rg -q "$registration" "$qmldir" || fail "missing Settings registration: $registration"
done

rg -q 'ValoraSettingsContentV3[[:space:]]*\{' "$settings" || fail 'Settings window is not routed through Settings V3'
if rg -n 'ValoraState\.settingsPage|^[[:space:]]*property string settingsPage:' modules/valora; then
  fail 'legacy Settings page state returned to runtime'
fi

for contract in \
  'readonly property var pages:' 'readonly property var aliases:' 'readonly property var routeAliases:' \
  'readonly property var sectionOrder:' 'readonly property var sectionSchemas:' \
  'function resolvePageIndex\(requestedValue: string\): int' \
  'function resolveRoute\(requestedValue: string, control: string\): var' \
  'function sectionSchema\(key: string\): var' 'function sectionEntries\(key: string\): var' \
  'function searchEntries\(\): var'; do
  rg -q "$contract" "$registry" || fail "Settings page registry lost contract: $contract"
done
for page_key in home themes widgets interface bar quick general desktop displays hyprland preferences services profile backup language about; do
  rg -q "key:[[:space:]]*\"${page_key}\"" "$registry" || fail "native Settings route is missing: $page_key"
done
for group in PERSONALIZE SHELL SYSTEM; do
  rg -q "$group" "$registry" || fail "Settings page registry lost navigation group: $group"
done
for source in \
  ValoraSettingsPreferences.qml ValoraBackupSettings.qml ValoraSettingsLanguage.qml; do
  rg -q "source:[[:space:]]*\"${source//./\\.}\"" "$registry" || fail "Settings registry lost unified page source: $source"
done
if rg -q 'key:[[:space:]]*"preferences".*hideHeader:[[:space:]]*true' "$registry"; then
  fail 'Keyboard & Motion regressed to a duplicate page-local header'
fi
rg -q 'externalSurface:[[:space:]]*"displaySettings"' "$registry" || fail 'Display Settings route lost external surface ownership'
for alias in keybinds shortcuts keyboard motion animations animation; do
  rg -q "\"${alias}\"[[:space:]]*:" "$registry" || fail "Settings deep alias is missing: $alias"
done
for alias in restore 'backup & restore' locale; do
  rg -q "\"${alias}\"[[:space:]]*:" "$registry" || fail "Settings page alias is missing: $alias"
done

# Bar Studio is the only UI owner for bar-specific controls.
bar_schema="$(sed -n '/^[[:space:]]*bar:[[:space:]]*{/,/^[[:space:]]*desktop:[[:space:]]*{/p' "$registry")"
for key in barBottom barVertical barAutoHide barAutoHidePushWindows barShowOnSuper barShowOnSuperDelay barShowDate; do
  grep -q "key:[[:space:]]*\"$key\"" <<<"$bar_schema" && fail "duplicate generic bar control: $key"
done
hyprland_schema="$(sed -n '/^[[:space:]]*hyprland:[[:space:]]*{/,/^[[:space:]]*services:[[:space:]]*{/p' "$registry")"
grep -q 'key:[[:space:]]*"barShowOnSuperDelay"' <<<"$hyprland_schema" && fail 'duplicate Super reveal delay outside Bar Studio'
rg -q 'Bar pod size|styleValue\("barScale"' "$catalog" && fail 'duplicate bar size control returned to Theme Studio'

for contract in \
  'signal pageRequested\(string pageKey, string controlKey\)' \
  'function splitRoute\(route: string, control: string\): var' \
  'function request\(route: string, control: string\): bool' \
  'function requestSearch\(section: string, key: string\): bool' \
  'ValoraSettingsPageRegistry\.resolveRoute' \
  'ValoraSettingsPageRegistry\.resolvePageIndex' \
  'ValoraState\.setPrimaryOpen\("settings", true\)' \
  'ValoraState\.setPrimaryOpen\(page\.externalSurface, true\)'; do
  rg -q "$contract" "$router" || fail "Settings router lost unified route contract: $contract"
done
if rg -n 'specialAliases|preferencesRequested|backupRequested|languageRequested|legacyStateBridge|onSettingsPageChanged' "$router"; then
  fail 'Settings router reintroduced special or legacy route transport'
fi

for symbol in \
  'ValoraSettingsPageRegistry\.pages' 'ValoraSettingsPageRegistry\.resolvePageIndex' \
  'ValoraSettingsNavigation[[:space:]]*\{' 'ValoraSettingsPageHeader[[:space:]]*\{' \
  'target:[[:space:]]*ValoraSettingsRouter' 'function onPageRequested\(pageKey: string, controlKey: string\): void' \
  'pageOwnsHeader' 'root\.currentPageInfo\?\.source' \
  'pageLoader\.source[[:space:]]*=[[:space:]]*nextSource' \
  'pageLoader\.source[[:space:]]*=[[:space:]]*root\.currentPageInfo\?\.source' \
  'pageLoader\.item\.hasOwnProperty\("sectionKey"\)' 'typeof pageLoader\.item\.goTo'; do
  rg -q "$symbol" "$content" || fail "Settings coordinator lost animated page-loader contract: $symbol"
done
if rg -q 'externalSurface|function componentForKind\(|sourceComponent:|ValoraConfig\.profile|ValoraPaths\.defaultAvatarUrl' "$content"; then
  fail 'Settings coordinator reabsorbed imperative routing or profile ownership'
fi

for symbol in \
  'ValoraPaths\.defaultAvatarUrl' 'ValoraConfig\.profileDisplayName' 'ValoraConfig\.profileAvatarPath' \
  'ValoraSystemInfo\.' 'ValoraSettingsPageRegistry\.isFirstInGroup' 'signal pageRequested\(int index\)'; do
  rg -q "$symbol" "$navigation" || fail "Settings navigation lost contract: $symbol"
done
for symbol in \
  'property var pageInfo:' \
  'property var displayedPageInfo:' \
  'root\.displayedPageInfo\?\.icon' \
  'root\.displayedPageInfo\?\.name' \
  'root\.displayedPageInfo\?\.subtitle' \
  'root\.displayedPageInfo[[:space:]]*=[[:space:]]*root\.pageInfo' \
  'id:[[:space:]]*headerSwap'; do
  rg -q "$symbol" "$header" || fail "Settings page header lost animated contract: $symbol"
done

for contract in \
  'readonly property var extensions:' \
  'source:[[:space:]]*"ValoraBarStudio\.qml"' \
  'source:[[:space:]]*"ValoraQuickControlsStudio\.qml"' \
  'controlKeys:[[:space:]]*\["quickControlTiles"\]' \
  'function extension\(sectionKey: string\): var' 'function source\(sectionKey: string\): string' \
  'function ownsControl\(sectionKey: string, controlKey: string\): bool'; do
  rg -q "$contract" "$section_registry" || fail "Settings section registry lost contract: $contract"
done

mapfile -t page_sources < <(rg -o 'source:[[:space:]]*"[A-Za-z0-9_/-]+\.qml"' "$registry" | sed -E 's/.*"([^"]+)"/\1/' | sort -u)
[[ "${#page_sources[@]}" -ge 8 ]] || fail 'Settings registry exposes too few declarative page sources'
for source in "${page_sources[@]}"; do
  [[ -f "modules/valora/$source" ]] || fail "Settings registry points to missing page source: $source"
done

for symbol in \
  'ValoraSettingsPageRegistry\.sectionEntries' 'ValoraSettingsPageRegistry\.sectionTitle' \
  'ValoraSettingsPageRegistry\.sectionDescription' 'ValoraSettingsSectionRegistry\.source' \
  'ValoraSettingsSectionRegistry\.ownsControl' 'ValoraSettingsControlRow[[:space:]]*\{' \
  'Loader[[:space:]]*\{' 'source:[[:space:]]*root\.extensionSource' 'highlightedControl'; do
  rg -q "$symbol" "$section" || fail "native section renderer lost generic composition contract: $symbol"
done
if rg -n 'ValoraConfig\[|ValoraSwitch[[:space:]]*\{|ValoraIconButton[[:space:]]*\{|TextInput[[:space:]]*\{|ValoraBarStudio[[:space:]]*\{|ValoraQuickControlsStudio[[:space:]]*\{|sectionKey[[:space:]]*===?[[:space:]]*"(bar|quick)"' "$section"; then
  fail 'generic Settings section renderer reabsorbed control or section-specific implementation'
fi
for symbol in \
  'ValoraConfig\[' 'ValoraSwitch[[:space:]]*\{' 'ValoraSlider[[:space:]]*\{' \
  'Controls\.ComboBox[[:space:]]*\{' 'TextInput[[:space:]]*\{' 'function changeNumber\(delta: real\): void' 'Keys\.onPressed'; do
  rg -q "$symbol" "$control_row" || fail "Settings control row lost config-bound contract: $symbol"
done

rg -q 'ValoraPreferencesHub[[:space:]]*\{' "$preferences" || fail 'Preferences route lost reusable PreferencesHub'
rg -q 'function goTo\(control: string\): void' "$preferences" || fail 'Preferences route lost deep-link selection'
rg -q 'preferences\.section[[:space:]]*=' "$preferences" || fail 'Preferences route cannot select requested tab'
rg -q 'ValoraSettingsRouter\.request\("home", ""\)' "$preferences" || fail 'Preferences back button bypasses Settings router'
for tab in keybinds motion; do
  rg -q "root\.section[[:space:]]*===?[[:space:]]*\"${tab}\"" "$preferences_hub" || fail "PreferencesHub lost tab: $tab"
done

rg -q 'ValoraI18n\.supportedLanguages' "$language" || fail 'Language page lost supported language model'
rg -q 'ValoraI18n\.language' "$language" || fail 'Language page lost selected-state binding'
rg -q 'ValoraI18n\.setLanguage' "$language" || fail 'Language page cannot apply language'
rg -q 'FileDialog[[:space:]]*\{' "$backup" || fail 'Backup page lost native file workflow'
rg -q 'ValoraBackup\.(exportBackup|restoreBackup)' "$backup" || fail 'Backup page bypasses native backup service'

if rg -n 'id:[[:space:]]*commandStrip|ValoraSettingsRouter\.request\("(backup|keybinds|motion|language)", ""\)' "$settings"; then
  fail 'Settings reintroduced duplicated top-chrome quick actions'
fi
rg -Fq 'anchors.topMargin: 52' "$settings" || fail 'universal Settings search lacks its reserved header strip'
rg -Fq 'maximumResultsHeight:' "$settings" || fail 'universal Settings results are not bounded to the window'
rg -q 'Qt\.ControlModifier' "$settings" || fail 'Settings lost Ctrl+F search shortcut'
rg -q 'settingsSearch\.focusSearch\(\)' "$settings" || fail 'Settings lost keyboard search focus'
if rg -n 'preferencesOpen|backupOpen|openPreferences\(|openBackup\(|showMainSettings\(|onPreferencesRequested|onBackupRequested|onLanguageRequested' "$settings"; then
  fail 'Settings window reintroduced special overlay state'
fi

rg -q 'ValoraSettingsPageRegistry\.searchEntries\(\)' "$search" || fail 'global Settings search is not registry-backed'
rg -q 'ValoraSettingsRouter\.requestSearch\(entry\.section, entry\.key\)' "$search" || fail 'global Settings search bypasses router'
for key in barModuleLayout quickControlTiles desktopWidgetsLayout keybinds motion backup language; do
  rg -q "key:[[:space:]]*\"${key}\"" "$registry" || fail "Settings registry lost search route: $key"
done

rg -q 'readonly property var commonSettings:' "$home" || fail 'Settings Home lost its non-navigation common-settings model'
rg -q 'ValoraSettingsControlRow[[:space:]]*\{' "$home" || fail 'Settings Home common controls no longer use the shared settings row'
rg -q 'ValoraSystemInfo\.' "$home" || fail 'Settings Home lost the read-only system summary'
rg -q 'ValoraSettingsRouter\.request\(String\(page' "$home" || fail 'Settings Home overview links bypass centralized router'
if rg -q 'component CategorySection|personalizePages|shellPages|systemPages' "$home"; then
  fail 'Settings Home duplicates the left navigation hierarchy'
fi
rg -q 'ValoraTheme\.presets' "$catalog" || fail 'Theme Library lost shared preset catalog'
rg -q 'ValoraConfig\.themePreset[[:space:]]*=' "$catalog" || fail 'Theme Library cannot apply theme through native config'
for contract in 'ValoraBarAppearanceSettings' 'ValoraBarLayoutEditor'; do
  rg -q "$contract" "$bar_studio" || fail "Bar Studio lost composed editor contract: $contract"
done
for contract in 'ValoraConfig\.barModuleLayout' 'ValoraConfig\.barVerticalModuleLayout' 'ValoraBarModuleRegistry\.sanitizeLayout'; do
  rg -q "$contract" "$bar_layout_editor" || fail "Bar layout editor lost native contract: $contract"
done
for contract in \
  'ValoraConfig\.quickControlTiles' \
  'ValoraQuickControlRegistry\.sanitizeLayout' \
  'ValoraQuickControlRegistry\.tileIds' \
  'function addTile\(id: string\): void' \
  'function removeAt\(index: int\): void' \
  'function move\(index: int, delta: int\): void' \
  'function resetLayout\(\): void'; do
  rg -q "$contract" "$quick_studio" || fail "Quick Controls Studio lost native contract: $contract"
done
for symbol in 'ValoraSystemInfo\.' 'Quickshell\.shellPath\("VERSION"\)' 'valora doctor all'; do
  rg -q "$symbol" "$about" || fail "About page lost native contract: $symbol"
done

# Quick Control composition is a persisted product contract: defaults feed the
# additive schema-v13 config, runtime consumes the sanitized array, Studio
# mutates it live and Settings search routes directly to the Studio extension.
for contract in \
  'property var quickControlTiles:[[:space:]]*root\.defaultQuickControlTiles\(\)' \
  'function defaultQuickControlTiles\(\): var' \
  'function sanitizeQuickControlTiles\(value\): var' \
  'tiles:[[:space:]]*root\.sanitizeQuickControlTiles\(root\.quickControlTiles\)' \
  'root\.quickControlTiles[[:space:]]*=[[:space:]]*root\.sanitizeQuickControlTiles\(value\)' \
  'onQuickControlTilesChanged:[[:space:]]*scheduleSave\(\)'; do
  rg -q "$contract" "$config" || fail "native config lost persisted Quick Control layout contract: $contract"
done
rg -q '"tiles"[[:space:]]*:[[:space:]]*\[' "$defaults" || fail 'native defaults lost Quick Control tile composition'
rg -q 'ValoraConfig\.quickControlTiles' "$quick_runtime" || fail 'Quick Controls runtime does not consume persisted tile composition'
rg -q 'ValoraQuickControlRegistry\.sanitizeLayout' "$quick_runtime" || fail 'Quick Controls runtime does not validate persisted tile composition'
rg -q 'function isKnown\(tileId: string\): bool' "$quick_registry" || fail 'Quick Control registry lost membership validation'
rg -q 'ValoraQuickControlRegistry\.isKnown' "$quick_studio" || fail 'Quick Controls Studio does not validate tile ids through the registry'

mapfile -t registry_keys < <(rg -o 'type:[[:space:]]*"(toggle|number|text)",[[:space:]]*key:[[:space:]]*"[A-Za-z0-9_]+"' "$registry" | sed -E 's/.*key:[[:space:]]*"([A-Za-z0-9_]+)"/\1/' | sort -u)
[[ "${#registry_keys[@]}" -gt 0 ]] || fail 'could not discover native Settings control keys'
for key in "${registry_keys[@]}" barModuleLayout quickControlTiles desktopWidgetsLayout; do
  rg -q "property [^:]+ ${key}:" "$config" || fail "Settings registry points to non-native config key: $key"
done

if rg -n '\.\./ii/settings/pages|modules/ii/settings/pages|^import qs$|^import qs\.services$|^import qs\.modules\.common|^import qs\.modules\.ii|\bGlobalStates\.' \
  "$content" "$navigation" "$header" "$registry" "$section_registry" "$router" "$section" "$control_row" "$preferences" "$language" "$settings" "$search" "$quick_studio"; then
  fail 'Settings architecture resolves inherited settings/common/root types'
fi

printf 'settings-boundary-audit: all Settings routes share one animated registry/router/workspace, with neutral theming, generic sections, reusable control rows and persisted studios/preferences pages\n'
