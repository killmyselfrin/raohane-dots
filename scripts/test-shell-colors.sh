#!/usr/bin/env bash
# Run with QML=/path/to/qt6/bin/qml bash scripts/test-shell-colors.sh.
# Load the real shared component and theme without a desktop or live services.
set -euo pipefail
src="$(cd "$(dirname "$0")/../modules/raohane" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir -p qs/modules/raohane/{config,services}
cp "$src"/Raohane{ShellColors,MaterialYouEditor,WallpaperStudio,WallpaperHero,Slider,Theme,Surface,Icon,IconButton,BarFlow,BarChromaticWash}.qml "$src/RaohaneColor.js" .
cat > RaohaneThemeLibrary.qml <<'QML'
pragma Singleton
import QtQuick
QtObject {property var presets: []}
QML
cat > RaohaneMotion.qml <<'QML'
pragma Singleton
import QtQuick
QtObject {
    property bool enabled: true
    property var disabledOpacity: 0
    property var easeEmphasized: 0
    property var easeStandard: 0
    property var micro: 0
    property var panelMotionEnabled: 0
    property var transformMotionEnabled: 0
}
QML
cat > qs/modules/raohane/config/RaohaneConfig.qml <<'QML'
pragma Singleton
import QtQuick
QtObject {
    property string wallpaperPaletteProvider: "matugen"
    property bool wallpaperAdaptiveTheme: false

    property var wallpaperAdaptivePalette: ({})

    property bool barChromaticFlow: false
    property bool barShowBackground: true
    property real barChromaticIntensity: 0.3
    property int barChromaticSeconds: 8
    property color wallpaperFlowColorA: "#ff0000"
    property color wallpaperFlowColorB: "#00ff00"
    property string wallpaperPath: ""
    property var wallpaperCollections: []
    property string wallpaperTransitionMode: "random"
    property string wallpaperTransitionEffect: "fade"
    property real wallpaperTransitionStrength: 0.65
    property string wallpaperPickerStyle: "classic"
    property bool ready: true
    property int wallpaperTransitionDuration: 0
    property string themePreset: ""
    property var style: ({materialOverrides: {}})
    function sanitizeStyle(s) {return s}
}
QML
cat > qs/modules/raohane/config/RaohanePaths.qml <<'QML'
pragma Singleton
import QtQuick
QtObject {
    property string defaultWallpaperPath: ""
    property string defaultWallpaperUrl: ""
    property string bundledWallpaperDirectory: ""
    function fileUrl(p) {return ""}
    function join(a,b) {return ""}
}
QML
cat > qs/modules/raohane/services/RaohaneWallpapers.qml <<'QML'
pragma Singleton
import QtQuick
import qs.modules.raohane.config
QtObject {
    property string defaultFolderPath: ""
    property string effectiveDirectory: ""
    function isVideo(p) {return false}
    function cleanPath(p) {return ""}
    property bool palettePending: false
    property bool paletteFailed: false
    function queueWallpaperPalette() {}
}
QML
cat > RaohaneWallpaperTransitionEffect.qml <<'QML'
import QtQuick
Item { property string source; property string effectType; property real progress; property real strength }
QML
cat > qs/modules/raohane/services/RaohanePerformance.qml <<'QML'
pragma Singleton
import QtQuick
QtObject { property bool gameModeActive: false }
QML

for directory in . qs/modules/raohane/{config,services}; do
    (
        cd "$directory"
        for file in Raohane*.qml; do
            if grep -q '^pragma Singleton' "$file"; then printf 'singleton '; fi
            echo "${file%.qml} 1.0 $file"
        done > qmldir
    )
done
cat > Check.qml <<'QML'
import QtQuick
import qs.modules.raohane.config
import qs.modules.raohane.services
Item {
    RaohaneBarFlow { id: clock; onScreen: true }
    Rectangle {
        width: 360; height: 48
        RaohaneBarChromaticWash { id: horizontal; flow: clock }
    }
    Rectangle {
        width: 48; height: 360
        RaohaneBarChromaticWash { id: vertical; flow: clock; vertical: true }
    }
    RaohaneMaterialYouEditor { id: editor; width: 750; height: 700 }
    RaohaneWallpaperStudio { width: 680; height: 700 }
    RaohaneShellColors { id: narrow; width: 320; height: implicitHeight }
    function check(ok, label) { if (!ok) throw Error(label) }
    Component.onCompleted: {
        check(!clock.animating, "disabled clock")
        RaohaneConfig.barChromaticFlow = true
        check(clock.animating && clock.primary == RaohaneConfig.wallpaperFlowColorA, "raw color pair")
        clock.onScreen = false
        check(!clock.animating, "hidden")
        clock.onScreen = true
        RaohanePerformance.gameModeActive = true
        check(!clock.animating, "game mode")
        RaohanePerformance.gameModeActive = false
        RaohaneMotion.enabled = false
        check(!clock.animating, "motion disabled")
        check(horizontal.gradient.orientation === Gradient.Horizontal && vertical.gradient.orientation === Gradient.Vertical, "axis")
        check(horizontal.firstTone == vertical.firstTone && horizontal.secondTone == vertical.secondTone, "same tones")
        check(horizontal.firstTone != horizontal.secondTone, "distinct tones")
        check(RaohaneTheme.contextColor("recording", "", "") == RaohaneTheme.critical, "recording")
        check(RaohaneTheme.contextColor("privacy", "", "") == RaohaneTheme.warning, "privacy")
        check(RaohaneTheme.contextColor("event", "success", "") == RaohaneTheme.success, "event")
        const original = String(RaohaneTheme.accent)
        check(!narrow.adaptive && editor.colorFor("primary") == RaohaneTheme.accent, "base")
        RaohaneConfig.wallpaperAdaptiveTheme = true
        check(narrow.fallback, "missing")
        RaohaneConfig.wallpaperAdaptivePalette = {dark: {primary:"#a1b2c3",secondary:"#ccddbb",surface:"#151515"},light:{primary:"#254360",surface:"#eeeeee"}}
        check(!narrow.fallback && String(RaohaneTheme.accent) === "#a1b2c3","dark palette")
        RaohaneConfig.themePreset = RaohaneTheme.presets.find(t => !t.dark).id
        check(String(RaohaneTheme.accent) === "#254360" && editor.colorFor("primary") == RaohaneTheme.accent,"light palette")
        check(clock.primary == RaohaneTheme.accent && vertical.firstTone.hslLightness > 0.6, "light bar")
        editor.roleFilter = "on primary"
        check(editor.filteredRoles(["primary","on_primary"]).length === 1, "role search")
        editor.setRoleColor("primary","#aa1122")
        check(String(RaohaneTheme.accent) === "#aa1122", "manual")
        RaohaneConfig.wallpaperAdaptiveTheme = false
        check(String(RaohaneTheme.accent) === "#aa1122", "keep manual")
        check(String(clock.primary) === "#aa1122", "manual bar")
        editor.clearRoleColor("primary")
        RaohaneConfig.themePreset = ""
        check(String(RaohaneTheme.accent) === original && editor.colorFor("primary") == RaohaneTheme.accent,"restore")
        console.log("PASS shell colors")
        Qt.quit()
    }
}
QML
export QML_IMPORT_PATH="$tmp" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
timeout 12 "${QML:-qml}" Check.qml 2>&1 | tee result.log
grep -q 'PASS shell colors' result.log
if grep -Eq 'ReferenceError|TypeError|Binding loop|Cannot assign|Unable to assign|recursive rearrange' result.log; then exit 1; fi
