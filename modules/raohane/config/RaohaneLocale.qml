pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtQml.Models
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string language: "en_US"
    property int revision: 0
    property var russianBase: ({})
    property var russianA: ({})
    property var russianGN: ({})
    property var russianOS: ({})
    property var russianTZ: ({})
    property var russianUI: ({})

    // Load the specialized catalogs only when Russian is selected.
    // Keep precedence deterministic even when FileView completes out of order.
    readonly property var extraCatalogs: [
        "bar", "bar_studio_cloud", "cloud_sync", "control_center",
        "desktop_preview", "graphics", "hot_corner_actions", "media_v13",
        "overview_v2", "quick_controls_studio", "reference_redesign", "runtime_diagnostics",
        "runtime_feedback", "scenes", "settings_home_dashboard", "settings_routes",
        "style_profiles", "theme_presets", "wallpaper_studio", "welcome_mascot",
        "widget_layout_studio"
    ]
    property var fragments: ({})
    Instantiator {
        active: root.language === "ru_RU"
        model: root.extraCatalogs
        delegate: FileView {
            required property string modelData
            path: Quickshell.shellPath("translations/raohane/ru_RU_" + modelData + ".json")
            watchChanges: true
            onLoaded: {
                root.fragments[modelData] = root.parse(text())
                root.revision++
            }
            onFileChanged: reload()
        }
    }

    function extraTranslation(key: string): var {
        for (let i = root.extraCatalogs.length - 1; i >= 0; --i) {
            const value = root.fragments[root.extraCatalogs[i]]?.[key]
            if (typeof value === "string")
                return value
        }
        return undefined
    }

    function parse(contents: string): var {
        try {
            const value = JSON.parse(contents)
            return value && typeof value === "object" ? value : ({})
        } catch (error) {
            console.warn("[RaohaneLocale] Invalid translation catalog:", error)
            return ({})
        }
    }

    function normalizeLanguage(value: string): string {
        const code = String(value ?? "").trim()
        return code === "ru_RU" || code.toLowerCase().startsWith("ru") ? "ru_RU" : "en_US"
    }

    function tr(source: string): string {
        const dependency = root.revision
        const text = String(source ?? "")
        if (root.language !== "ru_RU")
            return text
        return root.russianUI?.[text]
            ?? root.russianTZ?.[text]
            ?? root.russianOS?.[text]
            ?? root.russianGN?.[text]
            ?? root.russianA?.[text]
            ?? root.extraTranslation(text)
            ?? root.russianBase?.[text]
            ?? text
    }

    FileView {
        id: baseFile
        path: Quickshell.shellPath("translations/ru_RU.json")
        watchChanges: true
        onLoaded: { root.russianBase = root.parse(baseFile.text()); root.revision++ }
        onFileChanged: reload()
    }

    FileView {
        id: runtimeAFile
        path: Quickshell.shellPath("translations/raohane/ru_RU.json")
        watchChanges: true
        onLoaded: { root.russianA = root.parse(runtimeAFile.text()); root.revision++ }
        onFileChanged: reload()
    }

    FileView {
        id: runtimeGNFile
        path: Quickshell.shellPath("translations/raohane/ru_RU_gn.json")
        watchChanges: true
        onLoaded: { root.russianGN = root.parse(runtimeGNFile.text()); root.revision++ }
        onFileChanged: reload()
    }

    FileView {
        id: runtimeOSFile
        path: Quickshell.shellPath("translations/raohane/ru_RU_os.json")
        watchChanges: true
        onLoaded: { root.russianOS = root.parse(runtimeOSFile.text()); root.revision++ }
        onFileChanged: reload()
    }

    FileView {
        id: runtimeTZFile
        path: Quickshell.shellPath("translations/raohane/ru_RU_tz.json")
        watchChanges: true
        onLoaded: { root.russianTZ = root.parse(runtimeTZFile.text()); root.revision++ }
        onFileChanged: reload()
    }

    FileView {
        id: runtimeUIFile
        path: Quickshell.shellPath("translations/raohane/ru_RU_ui.json")
        watchChanges: true
        onLoaded: { root.russianUI = root.parse(runtimeUIFile.text()); root.revision++ }
        onFileChanged: reload()
    }

    FileView {
        id: languageFile
        path: RaohanePaths.configDirectory + "/language"
        watchChanges: true
        onLoaded: {
            root.language = root.normalizeLanguage(languageFile.text())
            root.revision++
        }
        onFileChanged: reload()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                root.language = "en_US"
                root.revision++
            }
        }
    }

    Component.onCompleted: {
        baseFile.reload()
        runtimeAFile.reload()
        runtimeGNFile.reload()
        runtimeOSFile.reload()
        runtimeTZFile.reload()
        runtimeUIFile.reload()
        languageFile.reload()
    }
}