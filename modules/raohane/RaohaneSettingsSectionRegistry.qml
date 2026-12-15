pragma Singleton

import QtQuick

// Registry for section-specific Settings extensions. Generic section rendering
// stays independent from concrete editors such as Bar and Quick Controls Studio.
QtObject {
    id: root

    readonly property var extensions: ({
        bar: {
            // Keep the editor source explicit as an architectural contract;
            // shellSource composes it with the native live preview.
            source: "RaohaneBarStudio.qml",
            tabs: [qsTr("Dock"), qsTr("Bar Studio"), qsTr("Bar modules")],
            shellSource: "RaohaneBarStudioShell.qml",
            controlKeys: [
                "barBottom",
                "barVertical",
                "barRight",
                "barAutoHide",
                "barAutoHidePushWindows",
                "barShowOnSuper",
                "barShowOnSuperDelay",
                "barShowDate",
                "barScreenList",
                "barStylePreset",
                "barSurfaceStyle",
                "barGroupStyle",
                "barShowBackground",
                "barShadow",
                "barDividerStyle",
                "barDividerSpacing",
                "barHeight",
                "barRadius",
                "barOpacity",
                "barEdgeMargin",
                "barModuleSpacing",
                "barHorizontalPadding",
                "barModuleLayout",
                "barVerticalModuleLayout",
                "barWorkspaceCount",
                "barWorkspaceStyle",
                "barClock24Hour",
                "barClockShowSeconds",
                "barClockDateFormat"
            ]
        },
        quick: {
            tabs: [qsTr("Sliders"), qsTr("Quick Control tiles")],
            source: "RaohaneQuickControlsStudio.qml",
            controlKeys: ["quickControlTiles"]
        },
        general: {
            tabs: [qsTr("General"), qsTr("Media overlay")],
            source: "RaohaneMediaStudio.qml",
            controlKeys: [
                "mediaOverlayPosition",
                "mediaOverlayGamingPosition",
                "mediaOverlayGamingAutoHideSeconds"
            ]
        }
    })

    function extension(sectionKey: string): var {
        const normalized = String(sectionKey ?? "").trim().toLowerCase()
        return root.extensions[normalized] ?? null
    }

    function source(sectionKey: string): string {
        const entry = root.extension(sectionKey)
        return entry?.shellSource ?? entry?.source ?? ""
    }

    function ownsControl(sectionKey: string, controlKey: string): bool {
        const key = String(controlKey ?? "").trim()
        if (key === "")
            return false
        const keys = root.extension(sectionKey)?.controlKeys ?? []
        return keys.includes(key)
    }
}
