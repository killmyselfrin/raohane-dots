#!/usr/bin/env bash
# Run with QML=/path/to/qt6/bin/qml bash scripts/test-shell-colors.sh.
# Load the real shared component and theme without a desktop or live services.
set -euo pipefail
src="$(cd "$(dirname "$0")/../modules/raohane" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir -p qs/modules/raohane/{config,services}
cp "$src"/Raohane{ShellColors,Theme,Surface,Icon,IconButton}.qml "$src/RaohaneColor.js" .
cat > RaohaneThemeLibrary.qml <<'QML'
pragma Singleton
import QtQuick
QtObject {property var presets: []}
QML
cat > RaohaneMotion.qml <<'QML'
pragma Singleton
import QtQuick
QtObject {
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
    property string wallpaperPaletteProvider: "builtin"
    property bool wallpaperAdaptiveTheme: false
    property bool wallpaperAdaptiveAccent: false
    property var wallpaperAdaptivePalette: ({})
    property string wallpaperAdaptiveColor: "#aa1122"
    property bool barChromaticFlow: false
    property bool ready: true
    property int wallpaperTransitionDuration: 0
    property string themePreset: ""
    property var style: ({accentMode: "custom", customAccent: "#54a3b2"})
}
QML
cat > qs/modules/raohane/services/RaohanePerformance.qml <<'QML'
pragma Singleton
import QtQuick
QtObject {
    property bool gameModeActive: false
}
QML
# Keep the mode binding and transition logic identical to the service.
{
    cat <<'QML'
pragma Singleton
import QtQuick
import qs.modules.raohane.config
QtObject {
    property bool palettePending: false
    property bool paletteFailed: false
    function queueAdaptiveAccent() {}
QML
    sed -n '/^    readonly property string colorMode:/,/^    readonly property string paletteSource:/{ /paletteSource:/!p; }
            /^    function selectColorMode(/,/^    }$/p' "$src/services/RaohaneWallpapers.qml"
    echo '}'
} > qs/modules/raohane/services/RaohaneWallpapers.qml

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
    RaohaneShellColors { id: wide; width: 720; height: implicitHeight }
    RaohaneShellColors { id: narrow; width: 320; height: implicitHeight }
    function check(ok, label) { if (!ok) throw Error(label) }
    Component.onCompleted: {
        const original = String(RaohaneTheme.accent)
        check(original === "#54a3b2", "manual accent")
        check(wide.mode === "preset" && narrow.compact && !wide.compact, "initial")
        RaohaneWallpapers.selectColorMode("material")
        check(wide.fallback && narrow.fallback && narrow.mode === "material", "missing palette")
        RaohaneConfig.wallpaperAdaptivePalette = {dark: {primary:"#a1b2c3",secondary:"#ccddbb",surface:"#151515"},light:{primary:"#254360",surface:"#eeeeee"}}
        check(!wide.fallback && String(RaohaneTheme.accent) === "#a1b2c3","dark palette")
        RaohaneConfig.themePreset = RaohaneTheme.presets.find(t => !t.dark).id
        check(String(RaohaneTheme.accent) === "#254360","light palette")
        RaohaneWallpapers.selectColorMode("accent")
        check(!RaohaneConfig.wallpaperAdaptiveTheme && String(RaohaneTheme.accent) === "#aa1122","accent")
        RaohaneWallpapers.selectColorMode("invalid")
        check(narrow.mode === "accent","invalid")
        RaohaneConfig.themePreset = ""
        RaohaneWallpapers.selectColorMode("preset")
        check(!RaohaneConfig.wallpaperAdaptiveAccent && String(RaohaneTheme.accent) === original,"restore")
        check(narrow.height > wide.height && wide.height > 0, "responsive height")
        console.log("PASS shell colors")
        Qt.quit()
    }
}
QML
export QML_IMPORT_PATH="$tmp" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
timeout 12 "${QML:-qml}" Check.qml 2>&1 | tee result.log
grep -q 'PASS shell colors' result.log
if grep -Eq 'ReferenceError|TypeError|Binding loop|Cannot assign|Unable to assign' result.log; then exit 1; fi
