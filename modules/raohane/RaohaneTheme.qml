pragma Singleton

import QtQuick
import qs.modules.raohane.config
import "RaohaneColor.js" as ColorUtils

QtObject {
    id: root

    // Theme presets own the base mood. Style Studio applies global persisted
    // overrides on top without changing Raohane's information architecture.
    readonly property var builtInPresets: [
        {
            // Cool graphite surfaces keep the lavender accent reserved for
            // selection and focus across the shell and desktop widgets.
            id: "raohane-dark", name: qsTr("Raohane"), description: qsTr("Cool charcoal glass for low-light sessions"), tone: qsTr("Dark"), dark: true,
            background: "#10131a", backgroundElevated: "#191d27", surface: "#d2191d28", surfaceRaised: "#e0222734", surfaceDeep: "#f012151e", surfaceSubtle: "#94272d3a", surfaceHover: "#e02c3343", surfacePressed: "#eb363e50",
            border: "#405d687e", borderStrong: "#706f7d96", borderFaint: "#285e6a81", highlight: "#42ffffff",
            text: "#eef1f8", textMuted: "#b2bacc", textFaint: "#8b96ad", accent: "#b9b3f3", accentSecondary: "#a29bd7", accentBlue: "#94b5e5",
            success: "#97daba", warning: "#ebc48d", critical: "#e59aaf", info: "#a0c6f1"
        },
        {
            id: "paper", name: qsTr("Paper"), description: qsTr("Neutral white with crisp ink contrast"), tone: qsTr("Light"), dark: false,
            background: "#f0f0ee", backgroundElevated: "#f8f8f6", surface: "#ddfbfbf8", surfaceRaised: "#f2ffffff", surfaceDeep: "#f3e8e8e4", surfaceSubtle: "#96ffffff", surfaceHover: "#e8eeeeeb", surfacePressed: "#efdcdcd8",
            border: "#211a1a19", borderStrong: "#421a1a19", borderFaint: "#121a1a19", highlight: "#c8ffffff",
            text: "#191918", textMuted: "#666663", textFaint: "#92928e", accent: "#1f1f1e", accentSecondary: "#62625f", accentBlue: "#66737c",
            success: "#5f7464", warning: "#96794d", critical: "#9b5e5e", info: "#647984"
        },
        {
            id: "rose-glass", name: qsTr("Rose Glass"), description: qsTr("Soft blush glass with muted rose accents"), tone: qsTr("Warm"), dark: false,
            background: "#eee7e6", backgroundElevated: "#f6f0ef", surface: "#dcf8f1f0", surfaceRaised: "#effcf7f5", surfaceDeep: "#f1e8dfdf", surfaceSubtle: "#91fffafa", surfaceHover: "#e9eee2e2", surfacePressed: "#efdccfd0",
            border: "#2a5c4b4d", borderStrong: "#496c5659", borderFaint: "#185c4b4d", highlight: "#c0ffffff",
            text: "#302829", textMuted: "#796d6e", textFaint: "#a09697", accent: "#8b666b", accentSecondary: "#a98585", accentBlue: "#79838b",
            success: "#6c7b6d", warning: "#9b7b58", critical: "#a55e68", info: "#74818b"
        },
        {
            id: "sage-glass", name: qsTr("Sage Glass"), description: qsTr("Quiet sage tones with restrained natural accents"), tone: qsTr("Natural"), dark: false,
            background: "#e9ece6", backgroundElevated: "#f1f4ef", surface: "#dcf4f6f1", surfaceRaised: "#effafbf7", surfaceDeep: "#f1e1e6df", surfaceSubtle: "#90f8fff7", surfaceHover: "#e8e6ece4", surfacePressed: "#eed4ddd2",
            border: "#29475046", borderStrong: "#47525e51", borderFaint: "#17475046", highlight: "#bdffffff",
            text: "#293029", textMuted: "#687167", textFaint: "#929a91", accent: "#647263", accentSecondary: "#82907c", accentBlue: "#6e7c80",
            success: "#5d7663", warning: "#927a50", critical: "#9b6261", info: "#667b82"
        },
        {
            id: "slate", name: qsTr("Slate"), description: qsTr("Cool mist with restrained blue-gray accents"), tone: qsTr("Cool"), dark: false,
            background: "#e7eaec", backgroundElevated: "#f0f3f4", surface: "#dcf5f7f8", surfaceRaised: "#effcfdfe", surfaceDeep: "#f1dfe4e7", surfaceSubtle: "#90f8fbff", surfaceHover: "#e8e3e8eb", surfacePressed: "#eed0d8dd",
            border: "#29404a50", borderStrong: "#48515d64", borderFaint: "#17404a50", highlight: "#bdffffff",
            text: "#252b2f", textMuted: "#657078", textFaint: "#9099a0", accent: "#5d6d78", accentSecondary: "#7b8790", accentBlue: "#647f90",
            success: "#61786b", warning: "#957a51", critical: "#9d6266", info: "#5f7989"
        },
        {
            id: "sand", name: qsTr("Sand"), description: qsTr("Warm stone, linen and quiet earthy contrast"), tone: qsTr("Warm"), dark: false,
            background: "#eee9df", backgroundElevated: "#f6f1e8", surface: "#dcfaf6ee", surfaceRaised: "#effffbf3", surfaceDeep: "#f1e7dfd2", surfaceSubtle: "#90fffaf0", surfaceHover: "#e9eee8dd", surfacePressed: "#efded4c5",
            border: "#2956493b", borderStrong: "#48665748", borderFaint: "#1756493b", highlight: "#c0ffffff",
            text: "#312c25", textMuted: "#776e62", textFaint: "#9d9589", accent: "#776956", accentSecondary: "#93826c", accentBlue: "#748087",
            success: "#677765", warning: "#947546", critical: "#9e625e", info: "#697a82"
        },
        {
            id: "ink-dark", name: qsTr("Ink"), description: qsTr("Ink-black glass with warm paper text"), tone: qsTr("Dark"), dark: true,
            background: "#101110", backgroundElevated: "#171817", surface: "#dc1b1c1a", surfaceRaised: "#ee222320", surfaceDeep: "#f20c0d0c", surfaceSubtle: "#8f292a27", surfaceHover: "#df2d2e2b", surfacePressed: "#e8383935",
            border: "#2efffff7", borderStrong: "#50fffdf5", borderFaint: "#18fffdf5", highlight: "#36ffffff",
            text: "#eeeae2", textMuted: "#aaa69e", textFaint: "#77746e", accent: "#d8d3ca", accentSecondary: "#aba59b", accentBlue: "#a5b1b6",
            success: "#86a08b", warning: "#b59a6d", critical: "#bd7777", info: "#8fa7b2"
        },
        {
            id: "midnight", name: qsTr("Midnight"), description: qsTr("Cool charcoal glass for low-light sessions"), tone: qsTr("Dark"), dark: true,
            background: "#0f1215", backgroundElevated: "#15191d", surface: "#dc191e23", surfaceRaised: "#ee20262c", surfaceDeep: "#f20b0e11", surfaceSubtle: "#8f273039", surfaceHover: "#df2a333c", surfacePressed: "#e836424d",
            border: "#2ed7e2e8", borderStrong: "#50dce7ed", borderFaint: "#18d7e2e8", highlight: "#34ffffff",
            text: "#edf1f3", textMuted: "#a8b0b5", textFaint: "#737d84", accent: "#bdc9cf", accentSecondary: "#9eabb2", accentBlue: "#91aab8",
            success: "#7d9986", warning: "#b3986b", critical: "#bb777c", info: "#87a3b2"
        }
    ]
    readonly property var presets: root.builtInPresets.concat(RaohaneThemeLibrary.presets)

    function presetFor(id): var {
        const match = root.presets.find(item => item.id === String(id ?? ""))
        return match ?? root.presets[0]
    }

    function styleValue(key, fallback): var {
        const current = RaohaneConfig.style
        if (!current || !Object.prototype.hasOwnProperty.call(current, key))
            return fallback
        return current[key]
    }

    function resetStyle(): void {
        RaohaneConfig.style = RaohaneConfig.defaultStyle()
    }

    readonly property real glassOpacity: Number(styleValue("glassOpacity", 1.0))
    readonly property real borderStrength: Number(styleValue("borderStrength", 1.0))
    readonly property real radiusScale: Number(styleValue("radiusScale", 1.0))
    readonly property real densityScale: Number(styleValue("densityScale", 1.0))
    readonly property real motionScale: Number(styleValue("motionScale", 1.0))
    readonly property real accentStrength: Number(styleValue("accentStrength", 1.0))
    readonly property string accentMode: String(styleValue("accentMode", "theme"))
    readonly property color customAccent: String(styleValue("customAccent", "#657987"))
    readonly property bool sheenEnabled: Boolean(styleValue("sheenEnabled", true))

    readonly property var activePreset: presetFor(RaohaneConfig.themePreset)
    readonly property bool dark: Boolean(activePreset.dark)
    readonly property string presetName: String(activePreset.name)

    readonly property color presetBackground: activePreset.background
    readonly property color presetBackgroundElevated: activePreset.backgroundElevated
    readonly property color presetSurface: activePreset.surface
    readonly property color presetSurfaceRaised: activePreset.surfaceRaised
    readonly property color presetSurfaceDeep: activePreset.surfaceDeep
    readonly property color presetSurfaceSubtle: activePreset.surfaceSubtle
    readonly property color presetSurfaceHover: activePreset.surfaceHover
    readonly property color presetSurfacePressed: activePreset.surfacePressed
    readonly property color presetBorder: activePreset.border
    readonly property color presetBorderStrong: activePreset.borderStrong
    readonly property color presetBorderFaint: activePreset.borderFaint
    readonly property color presetHighlight: activePreset.highlight

    // Full Material You roles are opt-in and layered over the selected
    // Raohane preset. Missing roles always fall back to the preset token.
    readonly property var wallpaperPalette: RaohaneConfig.wallpaperAdaptivePalette && RaohaneConfig.wallpaperAdaptivePalette[dark ? "dark" : "light"] ? RaohaneConfig.wallpaperAdaptivePalette[dark ? "dark" : "light"] : ({})
    readonly property bool wallpaperAdaptiveThemeActive: RaohaneConfig.wallpaperAdaptiveTheme
        && RaohaneConfig.wallpaperPaletteProvider === "matugen"
        && Boolean(wallpaperPalette.primary)
        && Boolean(wallpaperPalette.surface)

    function hasMaterialOverride(role: string): bool {
        const overrides = root.styleValue("materialOverrides", ({}))
        return Boolean(overrides && Object.prototype.hasOwnProperty.call(overrides, role)
            && /^#[0-9a-fA-F]{6}$/.test(String(overrides[role])))
    }

    function materialColor(role: string, fallback: color): color {
        const overrides = root.styleValue("materialOverrides", ({}))
        const manual = overrides && Object.prototype.hasOwnProperty.call(overrides, role)
            ? String(overrides[role]) : ""
        if (/^#[0-9a-fA-F]{6}$/.test(manual))
            return manual
        if (!root.wallpaperAdaptiveThemeActive)
            return fallback
        const value = root.wallpaperPalette && root.wallpaperPalette[role] !== undefined ? String(root.wallpaperPalette[role]) : ""
        return /^#[0-9a-fA-F]{6}$/.test(value) ? value : fallback
    }

    function materialSurface(role: string, fallback: color, alpha: real): color {
        const value = root.materialColor(role, fallback)
        return Qt.rgba(value.r, value.g, value.b, Math.max(0, Math.min(1, alpha * root.glassOpacity)))
    }

    // A wallpaper accent used to recolor only the glass material, borders
    // and highlights. Keep preset text colors and light/dark contrast intact.
    // All Bar/desktop widget surfaces already consume these shared tokens.
    readonly property bool adaptivePaletteActive: RaohaneConfig.wallpaperAdaptiveAccent
    property color wallpaperTint: RaohaneConfig.wallpaperAdaptiveColor
    Behavior on wallpaperTint {
        enabled: RaohaneConfig.ready && RaohaneMotion.panelMotionEnabled
        ColorAnimation {
            duration: Math.round(RaohaneConfig.wallpaperTransitionDuration * root.motionScale)
            easing.type: Easing.InOutCubic
        }
    }

    function tintedMaterial(base, mix) {
        if (!root.adaptivePaletteActive)
            return base
        // Preserve the detected hue instead of mixing it with the preset's
        // blue/violet RGB channels. Keep tonal depth and alpha for readability.
        const tint = root.wallpaperTint
        const lightness = dark
            ? Math.min(0.28, base.hslLightness + mix * 0.12)
            : Math.max(0.80, base.hslLightness - mix * 0.12)
        return Qt.hsla(Math.max(0, tint.hslHue), tint.hslSaturation,
                       lightness, base.a)
    }

    readonly property color background: root.materialColor("background", root.tintedMaterial(presetBackground, dark ? 0.16 : 0.07))
    readonly property color backgroundElevated: root.materialColor("surface_container", root.tintedMaterial(presetBackgroundElevated, dark ? 0.27 : 0.10))
    readonly property color surface: (root.wallpaperAdaptiveThemeActive || root.hasMaterialOverride("surface")) ? root.materialSurface("surface", presetSurface, presetSurface.a) : root.tintedMaterial(Qt.rgba(presetSurface.r, presetSurface.g, presetSurface.b, Math.min(1, presetSurface.a * glassOpacity)), dark ? 0.42 : 0.15)
    readonly property color surfaceRaised: (root.wallpaperAdaptiveThemeActive || root.hasMaterialOverride("surface_container")) ? root.materialSurface("surface_container", presetSurfaceRaised, presetSurfaceRaised.a) : root.tintedMaterial(Qt.rgba(presetSurfaceRaised.r, presetSurfaceRaised.g, presetSurfaceRaised.b, Math.min(1, presetSurfaceRaised.a * glassOpacity)), dark ? 0.45 : 0.18)
    readonly property color surfaceDeep: (root.wallpaperAdaptiveThemeActive || root.hasMaterialOverride("surface_container_lowest")) ? root.materialSurface("surface_container_lowest", presetSurfaceDeep, presetSurfaceDeep.a) : root.tintedMaterial(Qt.rgba(presetSurfaceDeep.r, presetSurfaceDeep.g, presetSurfaceDeep.b, Math.min(1, presetSurfaceDeep.a * glassOpacity)), dark ? 0.32 : 0.13)
    readonly property color surfaceSubtle: (root.wallpaperAdaptiveThemeActive || root.hasMaterialOverride("surface_variant")) ? root.materialSurface("surface_variant", presetSurfaceSubtle, presetSurfaceSubtle.a) : root.tintedMaterial(Qt.rgba(presetSurfaceSubtle.r, presetSurfaceSubtle.g, presetSurfaceSubtle.b, Math.min(1, presetSurfaceSubtle.a * glassOpacity)), dark ? 0.40 : 0.14)
    readonly property color surfaceHover: (root.wallpaperAdaptiveThemeActive || root.hasMaterialOverride("surface_container_high")) ? root.materialSurface("surface_container_high", presetSurfaceHover, presetSurfaceHover.a) : root.tintedMaterial(Qt.rgba(presetSurfaceHover.r, presetSurfaceHover.g, presetSurfaceHover.b, Math.min(1, presetSurfaceHover.a * glassOpacity)), dark ? 0.48 : 0.18)
    readonly property color surfacePressed: (root.wallpaperAdaptiveThemeActive || root.hasMaterialOverride("surface_container_highest")) ? root.materialSurface("surface_container_highest", presetSurfacePressed, presetSurfacePressed.a) : root.tintedMaterial(Qt.rgba(presetSurfacePressed.r, presetSurfacePressed.g, presetSurfacePressed.b, Math.min(1, presetSurfacePressed.a * glassOpacity)), dark ? 0.52 : 0.22)

    readonly property color glass: surface
    readonly property color glassStrong: surfaceRaised
    readonly property color glassDeep: surfaceDeep
    readonly property color surfacePanel: surfaceRaised
    readonly property color surfaceCard: surface
    readonly property color surfaceMuted: surfaceSubtle

    readonly property color border: (root.wallpaperAdaptiveThemeActive || root.hasMaterialOverride("outline_variant")) ? root.materialSurface("outline_variant", presetBorder, presetBorder.a * borderStrength) : root.tintedMaterial(Qt.rgba(presetBorder.r, presetBorder.g, presetBorder.b, Math.min(1, presetBorder.a * borderStrength)), dark ? 0.56 : 0.24)
    readonly property color borderStrong: (root.wallpaperAdaptiveThemeActive || root.hasMaterialOverride("outline")) ? root.materialSurface("outline", presetBorderStrong, presetBorderStrong.a * borderStrength) : root.tintedMaterial(Qt.rgba(presetBorderStrong.r, presetBorderStrong.g, presetBorderStrong.b, Math.min(1, presetBorderStrong.a * borderStrength)), dark ? 0.55 : 0.22)
    readonly property color borderFaint: (root.wallpaperAdaptiveThemeActive || root.hasMaterialOverride("outline_variant")) ? root.materialSurface("outline_variant", presetBorderFaint, presetBorderFaint.a * borderStrength * 0.65) : root.tintedMaterial(Qt.rgba(presetBorderFaint.r, presetBorderFaint.g, presetBorderFaint.b, Math.min(1, presetBorderFaint.a * borderStrength)), dark ? 0.54 : 0.20)
    readonly property color highlight: root.wallpaperAdaptiveThemeActive ? Qt.rgba(root.materialColor("surface_tint", presetAccent).r, root.materialColor("surface_tint", presetAccent).g, root.materialColor("surface_tint", presetAccent).b, 0.12) : presetHighlight
    readonly property color divider: borderFaint

    // Wallpaper-derived roles are untrusted presentation input: preserve a
    // generated foreground only when it remains readable against the opaque
    // preset background. Translucent glass surfaces cannot be measured here,
    // so components keep their existing local surface/overlay treatment.
    readonly property color text: ColorUtils.accessibleForeground(
        background, root.materialColor("on_surface", activePreset.text))
    readonly property color textMuted: ColorUtils.accessibleForeground(
        background, root.materialColor("on_surface_variant", activePreset.textMuted))
    readonly property color textFaint: ColorUtils.accessibleForeground(
        background, root.materialColor("outline", activePreset.textFaint))

    // Complete Material You semantic roles. Components can opt into
    // container/fixed/inverse roles without bypassing the theme abstraction.
    readonly property color onBackground: root.materialColor("on_background", activePreset.text)
    readonly property color primaryContainer: root.materialColor("primary_container", accentSoft)
    readonly property color onPrimaryContainer: ColorUtils.accessibleForeground(primaryContainer, root.materialColor("on_primary_container", onAccent))
    readonly property color secondaryContainer: root.materialColor("secondary_container", accentSoft)
    readonly property color onSecondaryContainer: ColorUtils.accessibleForeground(secondaryContainer, root.materialColor("on_secondary_container", onAccentSecondary))
    readonly property color tertiaryContainer: root.materialColor("tertiary_container", accentSoft)
    readonly property color onTertiaryContainer: ColorUtils.accessibleForeground(tertiaryContainer, root.materialColor("on_tertiary_container", onAccentBlue))
    readonly property color error: root.materialColor("error", activePreset.critical)
    readonly property color onError: ColorUtils.accessibleForeground(error, root.materialColor("on_error", "#ffffff"))
    readonly property color errorContainer: root.materialColor("error_container", accentSoft)
    readonly property color onErrorContainer: ColorUtils.accessibleForeground(errorContainer, root.materialColor("on_error_container", text))
    readonly property color surfaceDim: root.materialColor("surface_dim", surfaceDeep)
    readonly property color surfaceBright: root.materialColor("surface_bright", surfaceRaised)
    readonly property color surfaceContainerLowest: root.materialColor("surface_container_lowest", surfaceDeep)
    readonly property color surfaceContainerLow: root.materialColor("surface_container_low", surface)
    readonly property color surfaceContainer: root.materialColor("surface_container", surfaceRaised)
    readonly property color surfaceContainerHigh: root.materialColor("surface_container_high", surfaceHover)
    readonly property color surfaceContainerHighest: root.materialColor("surface_container_highest", surfacePressed)
    readonly property color inverseSurface: root.materialColor("inverse_surface", activePreset.text)
    readonly property color inverseOnSurface: root.materialColor("inverse_on_surface", activePreset.background)
    readonly property color inversePrimary: root.materialColor("inverse_primary", accentSecondary)
    readonly property color primaryFixed: root.materialColor("primary_fixed", primaryContainer)
    readonly property color primaryFixedDim: root.materialColor("primary_fixed_dim", accent)
    readonly property color onPrimaryFixed: root.materialColor("on_primary_fixed", onPrimaryContainer)
    readonly property color onPrimaryFixedVariant: root.materialColor("on_primary_fixed_variant", onPrimaryContainer)
    readonly property color secondaryFixed: root.materialColor("secondary_fixed", secondaryContainer)
    readonly property color secondaryFixedDim: root.materialColor("secondary_fixed_dim", accentSecondary)
    readonly property color onSecondaryFixed: root.materialColor("on_secondary_fixed", onSecondaryContainer)
    readonly property color onSecondaryFixedVariant: root.materialColor("on_secondary_fixed_variant", onSecondaryContainer)
    readonly property color tertiaryFixed: root.materialColor("tertiary_fixed", tertiaryContainer)
    readonly property color tertiaryFixedDim: root.materialColor("tertiary_fixed_dim", accentBlue)
    readonly property color onTertiaryFixed: root.materialColor("on_tertiary_fixed", onTertiaryContainer)
    readonly property color onTertiaryFixedVariant: root.materialColor("on_tertiary_fixed_variant", onTertiaryContainer)

    readonly property color presetAccent: activePreset.accent
    readonly property color accent: (root.wallpaperAdaptiveThemeActive || root.hasMaterialOverride("primary"))
        ? root.materialColor("primary", presetAccent)
        : RaohaneConfig.wallpaperAdaptiveAccent
        ? root.wallpaperTint
        : accentMode === "ink" ? (dark ? "#eeeae2" : "#2b2a27")
        : accentMode === "rose" ? "#9a7077"
        : accentMode === "sage" ? "#667866"
        : accentMode === "slate" ? "#657987"
        : accentMode === "sand" ? "#806f59"
        : accentMode === "custom" ? customAccent
        : presetAccent
    readonly property color accentSecondary: (root.wallpaperAdaptiveThemeActive || root.hasMaterialOverride("secondary")) ? root.materialColor("secondary", activePreset.accentSecondary) : root.adaptivePaletteActive ? accent : accentMode === "theme" ? activePreset.accentSecondary : accent
    readonly property color accentBlue: (root.wallpaperAdaptiveThemeActive || root.hasMaterialOverride("tertiary")) ? root.materialColor("tertiary", activePreset.accentBlue) : root.adaptivePaletteActive ? accent : accentMode === "theme" ? activePreset.accentBlue : accent
    readonly property color onAccent: ColorUtils.accessibleForeground(accent, root.materialColor("on_primary", accent.hslLightness > 0.58 ? "#171717" : "#ffffff"))
    readonly property color onAccentSecondary: ColorUtils.accessibleForeground(accentSecondary, root.materialColor("on_secondary", accentSecondary.hslLightness > 0.58 ? "#171717" : "#ffffff"))
    readonly property color onAccentBlue: ColorUtils.accessibleForeground(accentBlue, root.materialColor("on_tertiary", accentBlue.hslLightness > 0.58 ? "#171717" : "#ffffff"))
    readonly property color accentSoft: Qt.rgba(accent.r, accent.g, accent.b, Math.min(0.46, (dark ? 0.15 : 0.10) * accentStrength))
    readonly property color accentHover: Qt.rgba(accent.r, accent.g, accent.b, Math.min(0.56, (dark ? 0.22 : 0.15) * accentStrength))
    readonly property color accentPressed: Qt.rgba(accent.r, accent.g, accent.b, Math.min(0.66, (dark ? 0.30 : 0.21) * accentStrength))
    readonly property color accentGlow: Qt.rgba(accent.r, accent.g, accent.b, Math.min(0.68, (dark ? 0.34 : 0.22) * accentStrength))
    readonly property color accentBorder: Qt.rgba(accent.r, accent.g, accent.b, Math.min(0.86, (dark ? 0.58 : 0.44) * accentStrength))

    readonly property color success: activePreset.success
    readonly property color positive: success
    readonly property color warning: root.materialColor("tertiary", activePreset.warning)
    readonly property color critical: root.materialColor("error", activePreset.critical)
    readonly property color info: root.materialColor("secondary", activePreset.info)

    // Modular geometry with soft corners; user-configured Style Studio scales
    // remain authoritative and no new persisted fields are required.
    readonly property int barHeight: Math.round(42 * densityScale)
    readonly property int islandHeight: Math.round(42 * densityScale)
    readonly property int radiusTiny: Math.max(3, Math.round(6 * radiusScale))
    readonly property int radiusSmall: Math.max(4, Math.round(10 * radiusScale))
    readonly property int radius: Math.max(5, Math.round(12 * radiusScale))
    readonly property int radiusLarge: Math.max(7, Math.round(16 * radiusScale))
    readonly property int radiusHero: Math.max(9, Math.round(20 * radiusScale))

    readonly property int spacingTiny: Math.max(2, Math.round(3 * densityScale))
    readonly property int spacingSmall: Math.max(4, Math.round(7 * densityScale))
    readonly property int spacing: Math.max(6, Math.round(10 * densityScale))
    readonly property int spacingLarge: Math.max(9, Math.round(16 * densityScale))
    readonly property int panelPadding: Math.max(10, Math.round(14 * densityScale))

    // Shared typography roles. Keep these independent from density scaling:
    // compact layouts change spacing, not the legibility of text.
    readonly property int typeTiny: 8
    readonly property int typeMicro: 9
    readonly property int typeCaption: 10
    readonly property int typeLabel: 11
    readonly property int typeClock: 12
    readonly property int typeBody: 13
    readonly property int typeTitle: 16
    readonly property int typeDisplay: 20

    readonly property int animationFast: Math.max(0, Math.round(100 * motionScale))
    readonly property int animationDuration: Math.max(0, Math.round(160 * motionScale))
    readonly property int animationSlow: Math.max(0, Math.round(210 * motionScale))
}
