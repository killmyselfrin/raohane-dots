pragma Singleton

import QtQuick

// Single source of truth for Settings navigation, routing, page loading and
// generic native setting schemas. Persistent values remain owned by ValoraConfig.
QtObject {
    id: root

    readonly property var pages: [
        { key: "home", name: qsTr("Home"), icon: "home", group: qsTr("GENERAL"), subtitle: qsTr("Valora at a glance"), source: "ValoraSettingsHome.qml" },
        { key: "profile", name: qsTr("Profile"), icon: "account_circle", group: qsTr("GENERAL"), subtitle: qsTr("Local identity used by Valora surfaces"), source: "ValoraSettingsSectionPage.qml" },
        { key: "sound", name: qsTr("Interface sounds"), icon: "volume_up", group: qsTr("GENERAL"), subtitle: qsTr("Button feedback"), source: "ValoraSettingsSectionPage.qml" },
        { key: "weather", name: qsTr("Weather"), icon: "partly_cloudy_day", group: qsTr("GENERAL"), subtitle: qsTr("Location, temperature and refresh interval"), source: "ValoraSettingsSectionPage.qml" },
        { key: "language", name: qsTr("Language"), icon: "language", group: qsTr("GENERAL"), subtitle: qsTr("Choose the language used by Valora"), source: "ValoraSettingsLanguage.qml" },
        { key: "backup", name: qsTr("Backup & Restore"), icon: "inventory_2", group: qsTr("GENERAL"), subtitle: qsTr("Portable Valora settings, wallpapers and monitor profiles"), source: "ValoraBackupSettings.qml" },
        { key: "interface", name: qsTr("Appearance"), icon: "wand_stars", group: qsTr("PERSONALIZE"), subtitle: qsTr("Material, geometry and motion"), source: "ValoraAppearanceStudio.qml" },
        { key: "themes", name: qsTr("Material You"), icon: "palette", group: qsTr("PERSONALIZE"), subtitle: qsTr("Dynamic palettes, semantic color roles and live theme editing"), source: "ValoraThemeStudio.qml" },
        { key: "wallpapers", name: qsTr("Wallpapers"), icon: "wallpaper", group: qsTr("PERSONALIZE"), subtitle: qsTr("Current wallpaper, library and transition effects"), source: "ValoraWallpaperStudio.qml", hideHeader: true },
        { key: "lockscreen", name: qsTr("Lock screen"), icon: "lock", group: qsTr("PERSONALIZE"), subtitle: qsTr("Wallpaper and dimming"), source: "ValoraSettingsSectionPage.qml" },
        { key: "desktop", name: qsTr("Desktop & Spaces"), icon: "view_quilt", group: qsTr("DESKTOP"), subtitle: qsTr("Wallpaper, transitions and workspace overview"), source: "ValoraSettingsSectionPage.qml" },
        { key: "widgets", name: qsTr("Desktop Widgets"), icon: "widgets", group: qsTr("DESKTOP"), subtitle: qsTr("Choose the quiet information shown on your wallpaper"), source: "ValoraWidgetStudio.qml" },
        { key: "displays", name: qsTr("Displays"), icon: "monitor", group: qsTr("DESKTOP"), subtitle: qsTr("Resolution, refresh rate, scale and multi-monitor layout"), source: "", externalSurface: "displaySettings" },
        { key: "bar", name: qsTr("Bar & Dock"), icon: "dock_to_bottom", group: qsTr("SHELL"), subtitle: qsTr("Placement, reveal behavior, modules and dock sizing"), source: "ValoraSettingsSectionPage.qml" },
        { key: "launcher", name: qsTr("Launcher"), icon: "search", group: qsTr("SHELL"), subtitle: qsTr("Search results and pinned apps"), source: "ValoraSettingsSectionPage.qml" },
        { key: "screenshot", name: qsTr("Screenshots"), icon: "screenshot", group: qsTr("SHELL"), subtitle: qsTr("Clipboard and local copies"), source: "ValoraSettingsSectionPage.qml" },
        { key: "quick", name: qsTr("Quick Controls"), icon: "instant_mix", group: qsTr("SHELL"), subtitle: qsTr("Choose controls shown in the compact command surface"), source: "ValoraSettingsSectionPage.qml" },
        { key: "notifications", name: qsTr("Notifications"), icon: "notifications", group: qsTr("SHELL"), subtitle: qsTr("Card size, density and message preview"), source: "ValoraSettingsSectionPage.qml" },
        { key: "general", name: qsTr("Media & OSD"), icon: "music_note", group: qsTr("SHELL"), subtitle: qsTr("Context Island, media overlay and display feedback"), source: "ValoraSettingsSectionPage.qml" },
        { key: "scenes", name: qsTr("Scenes"), icon: "tune", group: qsTr("SHELL"), subtitle: qsTr("Context-aware modes and application rules"), source: "ValoraSettingsScenes.qml" },
        { key: "wellbeing", name: qsTr("Screen time"), icon: "timelapse", group: qsTr("SYSTEM"), subtitle: qsTr("App focus time in this session"), source: "ValoraSettingsSectionPage.qml" },
        { key: "idle", name: qsTr("Idle"), icon: "bedtime", group: qsTr("SYSTEM"), subtitle: qsTr("Automatic keep awake"), source: "ValoraSettingsSectionPage.qml" },
        { key: "hyprland", name: qsTr("Hyprland"), icon: "select_window_2", group: qsTr("SYSTEM"), subtitle: qsTr("Compositor-facing behavior and interaction boundaries"), source: "ValoraSettingsSectionPage.qml" },
        { key: "preferences", name: qsTr("Keyboard & Motion"), icon: "keyboard", group: qsTr("SYSTEM"), subtitle: qsTr("Shortcuts, application bindings and animation behavior"), source: "ValoraSettingsPreferences.qml" },
        { key: "services", name: qsTr("Integrations"), icon: "hub", group: qsTr("SYSTEM"), subtitle: qsTr("External commands and native system helpers"), source: "ValoraSettingsSectionPage.qml" },
        { key: "about", name: qsTr("About"), icon: "info", group: qsTr("SYSTEM"), subtitle: qsTr("Version, runtime and system information"), source: "ValoraSettingsAbout.qml" }
    ]

    readonly property var aliases: ({
        "appearance": "interface",
        "wallpaper": "wallpapers",
        "wallpaper studio": "wallpapers",
        "display": "displays",
        "monitor": "displays",
        "monitors": "displays",
        "bar & dock": "bar",
        "dock": "bar",
        "quick controls": "quick",
        "scene": "scenes",
        "scenes": "scenes",
        "modes": "scenes",
        "media": "general",
        "media & osd": "general",
        "desktop & spaces": "desktop",
        "spaces": "desktop",
        "integrations": "services",
        "system": "services",
        "restore": "backup",
        "backup & restore": "backup",
        "locale": "language"
    })

    readonly property var routeAliases: ({
        "keybinds": { page: "preferences", control: "keybinds" },
        "shortcuts": { page: "preferences", control: "keybinds" },
        "keyboard": { page: "preferences", control: "keybinds" },
        "motion": { page: "preferences", control: "motion" },
        "animations": { page: "preferences", control: "motion" },
        "animation": { page: "preferences", control: "motion" }
    })

    readonly property var sectionOrder: [
        "weather", "wellbeing", "sound", "notifications", "lockscreen", "launcher", "screenshot", "idle", "quick", "general", "bar", "desktop", "widgets", "interface", "hyprland", "services", "profile"
    ]

    readonly property var sectionSchemas: ({
        weather: {
            title: qsTr("Current weather"),
            description: qsTr("When enabled, Valora sends the city to Open-Meteo and displays the current temperature in Control Center."),
            entries: [
                { type: "toggle", key: "weatherEnabled", label: qsTr("Show weather"), detail: qsTr("Fetch weather only when a city is set") },
                { type: "text", key: "weatherLocation", label: qsTr("City"), detail: qsTr("Enter a city name and press Enter") },
                { type: "choice", key: "weatherUnit", label: qsTr("Temperature unit"), detail: qsTr("Choose the display scale"), options: [
                    { label: "°C", value: "celsius" }, { label: "°F", value: "fahrenheit" }, { label: "K", value: "kelvin" }
                ] },
                { type: "number", key: "weatherMinutes", label: qsTr("Refresh interval"), detail: qsTr("Minutes between weather updates"), min: 15, max: 180, step: 15 }
            ]
        },
        wellbeing: {
            title: qsTr("Focused windows"),
            description: qsTr("Counts foreground time while unlocked, including idle time. Data stays in memory and clears when disabled or restarted."),
            entries: [
                { type: "toggle", key: "trackFocusTime", label: qsTr("Track app focus time"), detail: qsTr("Only application IDs and durations are counted") }
            ]
        },
        sound: {
            title: qsTr("Interface sounds"),
            description: qsTr("Adjust shell feedback independently of media volume."),
            entries: [
                { type: "toggle", key: "uiSounds", label: qsTr("Play interface sounds"), detail: qsTr("Clicks, navigation and confirmation") },
                { type: "number", key: "uiSoundVolume", label: qsTr("Effect volume"), detail: qsTr("Volume of interface sounds"), min: 0, max: 1, step: 0.05 }
            ]
        },
        launcher: {
            title: qsTr("Search layout"),
            description: qsTr("Open the launcher to try these settings."),
            entries: [
                { type: "number", key: "launcherWidth", label: qsTr("Launcher width"), detail: qsTr("Maximum width in logical pixels"), min: 520, max: 920, step: 10 },
                { type: "number", key: "launcherResults", label: qsTr("Result limit"), detail: qsTr("Maximum matches for each search"), min: 3, max: 12, step: 1 },
                { type: "toggle", key: "launcherPinned", label: qsTr("Pinned apps"), detail: qsTr("Show dock apps before you type") }
            ]
        },
        screenshot: {
            title: qsTr("Region capture"),
            description: qsTr("Selected regions are always copied to the clipboard."),
            entries: [
                { type: "toggle", key: "captureSave", label: qsTr("Save a PNG copy"), detail: qsTr("Store captures in the Screenshots folder under Pictures") },
                { type: "toggle", key: "captureNotification", label: qsTr("Capture notification"), detail: qsTr("Notify when the image is copied") }
            ]
        },
        idle: {
            title: qsTr("Keep Awake"),
            description: qsTr("These rules can delay automatic screen locking. Manual locking stays available."),
            entries: [
                { type: "toggle", key: "awakeDuringMedia", label: qsTr("During playback"), detail: qsTr("Prevent idle while your media player is playing") },
                { type: "toggle", key: "awakeDuringRecording", label: qsTr("During recording"), detail: qsTr("Prevent idle during screen recording") }
            ]
        },
        notifications: {
            title: qsTr("Notification style"),
            description: qsTr("Changes below apply to popups and notification history."),
            entries: [
                { type: "toggle", style: true, key: "notificationCompact", label: qsTr("Compact notifications"), detail: qsTr("Use smaller cards and up to two lines of text") },
                { type: "number", style: true, key: "notificationScale", label: qsTr("Notification scale"), detail: qsTr("Adjust the size of notification cards"), min: 0.85, max: 1.15, step: 0.05 },
                { type: "number", style: true, key: "notificationBodyLines", label: qsTr("Message lines"), detail: qsTr("Maximum number of visible lines"), min: 1, max: 6, step: 1 }
            ]
        },
        lockscreen: {
            title: qsTr("Lock screen"),
            description: qsTr("Preview the background without locking your session."),
            entries: [
                { type: "choice", key: "lockStyle", label: qsTr("Lock layout"), detail: qsTr("Use the desktop wallpaper on each display"), options: [
                    { label: qsTr("Dashboard"), value: "dashboard" },
                    { label: qsTr("Cinematic"), value: "cinematic" },
                    { label: qsTr("Minimal"), value: "minimal" }
                ] },
                { type: "toggle", key: "lockPrivate", label: qsTr("Private lock screen"), detail: qsTr("Hide profile, location, apps and media while locked") },
                { type: "number", key: "lockWallpaperDim", label: qsTr("Dimming"), detail: qsTr("Darken the background behind the clock"), min: 0, max: 0.9, step: 0.05 }
            ]
        },
        quick: {
            title: qsTr("Control layout"),
            description: qsTr("Choose the controls that belong in the compact Control Center surface."),
            entries: [
                { type: "toggle", key: "quickSliderBrightness", label: qsTr("Brightness slider"), detail: qsTr("Show display brightness in Quick Controls") },
                { type: "toggle", key: "quickSliderVolume", label: qsTr("Volume slider"), detail: qsTr("Show speaker volume in Quick Controls") },
                { type: "toggle", key: "quickSliderMic", label: qsTr("Microphone slider"), detail: qsTr("Show microphone gain in Quick Controls") }
            ]
        },
        general: {
            title: qsTr("Playback & display feedback"),
            description: qsTr("Tune Context Island, media presentation, OSD timing and night-light behavior."),
            entries: [
                { type: "toggle", key: "contextIslandEnabled", label: qsTr("Context Island"), detail: qsTr("Show live media, privacy and active-window context") },
                { type: "toggle", key: "mediaOverlayEnabled", label: qsTr("Media overlay"), detail: qsTr("Enable Valora media overlay surfaces") },
                { type: "number", key: "osdTimeout", label: qsTr("OSD timeout"), detail: qsTr("Milliseconds before the native OSD closes"), min: 250, max: 10000, step: 250 },
                { type: "number", key: "colorTemperature", label: qsTr("Night temperature"), detail: qsTr("Target color temperature in Kelvin"), min: 1000, max: 10000, step: 250 },
                { type: "toggle", key: "nightLightAutomatic", label: qsTr("Automatic night light"), detail: qsTr("Allow Valora display service to automate color temperature") }
            ]
        },
        bar: {
            title: qsTr("Dock"),
            description: qsTr("Control dock visibility and icon size."),
            entries: [
                { type: "toggle", key: "dockEnabled", label: qsTr("Dock"), detail: qsTr("Enable the Valora dock") },
                { type: "toggle", key: "dockAutoHide", label: qsTr("Auto-hide dock"), detail: qsTr("Hide the dock when it is not in use") },
                { type: "number", key: "dockHeight", label: qsTr("Dock height"), detail: qsTr("Overall dock surface height in pixels"), min: 48, max: 96, step: 2 },
                { type: "number", key: "dockIconSize", label: qsTr("Dock icon size"), detail: qsTr("Native dock icon size in pixels"), min: 26, max: 72, step: 2 }
            ]
        },
        desktop: {
            title: qsTr("Wallpaper & overview"),
            description: qsTr("Configure wallpaper browsing, transitions and the Spaces overview grid."),
            entries: [
                { type: "toggle", key: "wallpaperPreview", label: qsTr("Wallpaper preview"), detail: qsTr("Preview wallpapers before applying them") },
                { type: "toggle", key: "wallpaperHideWhenFullscreen", label: qsTr("Hide wallpaper on fullscreen"), detail: qsTr("Reduce background rendering behind fullscreen clients") },
                { type: "number", key: "wallpaperColumns", label: qsTr("Wallpaper columns"), detail: qsTr("Columns in the wallpaper selector"), min: 2, max: 8, step: 1 },
                { type: "number", key: "overviewWorkspaceCount", label: qsTr("Overview workspaces"), detail: qsTr("Workspace count represented in Overview"), min: 2, max: 12, step: 1 },
                { type: "number", key: "overviewColumns", label: qsTr("Overview columns"), detail: qsTr("Workspace grid columns"), min: 1, max: 4, step: 1 }
            ]
        },
        widgets: {
            title: qsTr("Desktop composition"),
            description: qsTr("Build a calm desktop composition from native Valora widgets."),
            entries: [
                { type: "toggle", key: "desktopWidgetsEnabled", label: qsTr("Desktop widgets"), detail: qsTr("Show the native widget layer on the wallpaper") },
                { type: "toggle", key: "desktopWidgetClock", label: qsTr("Clock and date"), detail: qsTr("Large time with a restrained secondary label") },
                { type: "toggle", key: "desktopWidgetContext", label: qsTr("Live context"), detail: qsTr("Show media, privacy or active-window context") },
                { type: "toggle", key: "desktopWidgetSystem", label: qsTr("System status"), detail: qsTr("Show network, audio and host status") },
                { type: "toggle", key: "desktopWidgetMotto", label: qsTr("Quiet motto"), detail: qsTr("Add a small ambient motto card") },
                { type: "toggle", key: "desktopWidgetsCompact", label: qsTr("Compact layout"), detail: qsTr("Reduce spacing and card sizes on smaller screens") },
                { type: "number", key: "desktopWidgetsScale", label: qsTr("Widget scale"), detail: qsTr("Resize the complete desktop composition"), min: 0.75, max: 1.25, step: 0.05 },
                { type: "number", key: "desktopWidgetsOpacity", label: qsTr("Surface opacity"), detail: qsTr("Blend widgets softly into the wallpaper"), min: 0.45, max: 1.0, step: 0.05 }
            ]
        },
        interface: {
            title: qsTr("Screen framing"),
            description: qsTr("Refine screen framing, rounding and hot-corner presentation."),
            entries: [
                { type: "toggle", key: "frameEnabled", label: qsTr("Screen frame"), detail: qsTr("Draw the native Valora screen frame") },
                { type: "number", key: "frameThickness", label: qsTr("Frame thickness"), detail: qsTr("Screen frame thickness in pixels"), min: 1, max: 24, step: 1 },
                { type: "toggle", key: "frameBarSideVisible", label: qsTr("Frame on bar edge"), detail: qsTr("Keep frame visible on the bar side") },
                { type: "choice", key: "screenRoundingMode", label: qsTr("Rounding mode"), detail: qsTr("Choose when simulated screen rounding is visible"), options: [
                    { value: 0, label: qsTr("Off"), icon: "rounded_corner" },
                    { value: 1, label: qsTr("Always"), icon: "crop_square" },
                    { value: 2, label: qsTr("Hide on fullscreen"), icon: "fullscreen" }
                ] },
                { type: "number", key: "screenCornerRadius", label: qsTr("Corner radius"), detail: qsTr("Fake-screen rounding radius in pixels"), min: 6, max: 96, step: 2 },
                { type: "toggle", key: "hotCornersEnabled", label: qsTr("Hot corners"), detail: qsTr("Enable native bottom-corner actions") },
                { type: "choice", key: "hotCornerBottomLeftAction", label: qsTr("Bottom-left action"), detail: qsTr("Choose what the lower-left hot corner opens"), options: ValoraActionRegistry.hotCornerOptions() },
                { type: "choice", key: "hotCornerBottomRightAction", label: qsTr("Bottom-right action"), detail: qsTr("Choose what the lower-right hot corner opens"), options: ValoraActionRegistry.hotCornerOptions() },
                { type: "toggle", key: "hotCornerVisualize", label: qsTr("Visualize hot corners"), detail: qsTr("Show interaction regions while tuning them") }
            ]
        },
        hyprland: {
            title: qsTr("Interaction"),
            description: qsTr("Configure Hyprland-facing interaction behavior owned by Valora."),
            entries: [
                { type: "toggle", key: "integrationMode", label: qsTr("Integration mode"), detail: qsTr("Keep Hyprland integration features enabled") },
                { type: "toggle", key: "deadPixelWorkaround", label: qsTr("Dead-pixel workaround"), detail: qsTr("Enable the native screen-edge workaround") },
                { type: "toggle", key: "hotCornerValueScroll", label: qsTr("Hot-corner value scroll"), detail: qsTr("Allow scroll interaction in native hot corners") },
                { type: "toggle", key: "hotCornerClickless", label: qsTr("Clickless hot corners"), detail: qsTr("Trigger corner actions without a click") },
                { type: "number", key: "hotCornerRegionWidth", label: qsTr("Corner region width"), detail: qsTr("Hyprland edge interaction width"), min: 12, max: 600, step: 10 },
                { type: "number", key: "hotCornerRegionHeight", label: qsTr("Corner region height"), detail: qsTr("Hyprland edge interaction height"), min: 2, max: 80, step: 1 },
            ]
        },
        services: {
            title: qsTr("External tools"),
            description: qsTr("Choose commands Valora launches for system configuration and helper tools."),
            entries: [
                { type: "text", key: "networkCommand", label: qsTr("Network command"), detail: qsTr("Program launched for Wi-Fi/network settings") },
                { type: "text", key: "networkEthernetCommand", label: qsTr("Ethernet command"), detail: qsTr("Program launched for wired network settings") },
                { type: "text", key: "bluetoothCommand", label: qsTr("Bluetooth command"), detail: qsTr("Program launched for Bluetooth management") },
                { type: "text", key: "taskManagerCommand", label: qsTr("Task manager command"), detail: qsTr("Optional process manager command") },
                { type: "text", key: "changePasswordCommand", label: qsTr("Password command"), detail: qsTr("Command used by profile/session password actions") }
            ]
        },
        profile: {
            title: qsTr("Identity"),
            description: qsTr("Set the local identity used by Settings and session surfaces."),
            entries: [
                { type: "text", key: "profileDisplayName", label: qsTr("Display name"), detail: qsTr("Name shown in Valora profile surfaces") },
                { type: "text", key: "profileAvatarPath", label: qsTr("Avatar path"), detail: qsTr("Absolute local path to your profile image") }
            ]
        }
    })

    readonly property var searchOnlyEntries: [
        { section: "interface", key: "cursor", label: qsTr("Mouse cursor"), detail: "Iris · Frost · Ink", description: "cursor pointer", icon: "mouse" },
        { section: "interface", key: "fish", label: qsTr("Fish terminal theme"), detail: "Valora Nocturne", icon: "terminal" },
        { section: "bar", key: "barAutoHide", label: qsTr("Auto-hide bar"), detail: qsTr("Bar Studio") },
        { section: "bar", key: "barShowDate", label: qsTr("Show date"), detail: qsTr("Bar Studio") },
        { section: "bar", key: "barShowOnSuper", label: qsTr("Reveal on Super"), detail: qsTr("Bar Studio") },
        { section: "bar", key: "barModuleLayout", label: qsTr("Bar modules"), detail: qsTr("Bar Studio") },
        { section: "bar", key: "barWorkspaceCount", label: qsTr("Visible workspaces"), detail: qsTr("Bar Studio") },
        { section: "bar", key: "barWorkspaceStyle", label: qsTr("Indicator style"), detail: qsTr("Bar Studio") },
        { section: "bar", key: "barClock24Hour", label: qsTr("24-hour time"), detail: qsTr("Bar Studio") },
        { section: "bar", key: "barClockShowSeconds", label: qsTr("Show seconds"), detail: qsTr("Bar Studio") },
        { section: "bar", key: "barClockDateFormat", label: qsTr("Date format"), detail: qsTr("Bar Studio") },
        { section: "quick", key: "quickControlTiles", label: qsTr("Quick Control tiles"), detail: qsTr("Quick Controls Studio") },
        { section: "general", key: "mediaOverlayPosition", label: qsTr("Player position"), detail: qsTr("Media & OSD") },
        { section: "general", key: "mediaOverlayGamingPosition", label: qsTr("Gaming position"), detail: qsTr("Media & OSD") },
        { section: "scenes", key: "scenes", label: qsTr("Scenes and app rules"), detail: qsTr("Scenes") },
        { section: "widgets", key: "desktopWidgetsLayout", label: qsTr("Composition preset"), detail: qsTr("Desktop Widgets") },
        { section: "widgets", key: "desktopWidgetComposition", label: qsTr("Widget positions"), detail: qsTr("Desktop Widgets") },
        { section: "preferences", key: "keybinds", label: qsTr("Keyboard shortcuts"), detail: qsTr("Keyboard & Motion") },
        { section: "preferences", key: "motion", label: qsTr("Motion & animations"), detail: qsTr("Keyboard & Motion") },
        { section: "backup", key: "backup", label: qsTr("Backup & Restore"), detail: qsTr("System") },
        { section: "language", key: "language", label: qsTr("Interface language"), detail: qsTr("System") }
    ]

    function isFirstInGroup(index: int): bool {
        return index <= 0 || root.pages[index - 1].group !== root.pages[index].group
    }

    function page(key: string): var {
        const normalized = String(key ?? "").trim().toLowerCase()
        return root.pages.find(item => item.key === normalized) ?? null
    }

    function resolvePageIndex(requestedValue: string): int {
        let requested = String(requestedValue ?? "").trim().toLowerCase()
        requested = root.aliases[requested] ?? requested
        return root.pages.findIndex(item => item.key === requested || item.name.toLowerCase() === requested)
    }

    function resolveRoute(requestedValue: string, control: string): var {
        const requested = String(requestedValue ?? "").trim().toLowerCase()
        const explicitControl = String(control ?? "").trim()
        if (explicitControl === "") {
            const routed = root.routeAliases[requested]
            if (routed)
                return { page: routed.page, control: routed.control }
        }
        const index = root.resolvePageIndex(requested)
        if (index < 0)
            return null
        return { page: root.pages[index].key, control: explicitControl }
    }

    function sectionSchema(key: string): var {
        const normalized = String(key ?? "").trim().toLowerCase()
        return root.sectionSchemas[normalized] ?? null
    }

    function sectionTitle(key: string): string {
        return root.sectionSchema(key)?.title ?? ""
    }

    function sectionDescription(key: string): string {
        return root.sectionSchema(key)?.description ?? ""
    }

    function sectionEntries(key: string): var {
        return root.sectionSchema(key)?.entries ?? []
    }

    function searchEntries(): var {
        const result = root.searchOnlyEntries.slice()
        for (const pageInfo of root.pages) {
            if (!result.some(entry => entry.section === pageInfo.key && entry.label === pageInfo.name)) {
                result.push({
                    section: pageInfo.key,
                    key: "",
                    label: pageInfo.name,
                    detail: pageInfo.group,
                    description: pageInfo.subtitle,
                    icon: pageInfo.icon
                })
            }
        }
        for (let i = 0; i < root.sectionOrder.length; ++i) {
            const sectionKey = root.sectionOrder[i]
            const pageInfo = root.page(sectionKey)
            const entries = root.sectionEntries(sectionKey)
            for (let j = 0; j < entries.length; ++j) {
                const entry = entries[j]
                result.push({
                    section: sectionKey,
                    key: entry.key,
                    label: entry.label,
                    detail: pageInfo?.name ?? sectionKey,
                    description: entry.detail,
                    icon: pageInfo?.icon ?? "tune"
                })
            }
        }
        return result
    }

    function normalizeSearch(value: string): string {
        return String(value ?? "").replace(/([a-z])([A-Z])/g, "$1 $2")
            .toLowerCase().replace(/ё/g, "е").trim().replace(/\s+/g, " ")
    }

    // A single adjacent swap is common when typing quickly. Never fuzzy
    // match short words, and always rank literal results above corrections.
    function transposed(word: string, candidate: string): bool {
        if (word.length < 4 || word.length !== candidate.length)
            return false
        let i = 0
        while (i < word.length && word[i] === candidate[i]) ++i
        return i + 1 < word.length && word[i] === candidate[i + 1]
            && word[i + 1] === candidate[i] && word.slice(i + 2) === candidate.slice(i + 2)
    }

    function rankedSearch(entries: var, value: string): var {
        const query = root.normalizeSearch(value)
        if (query.length === 0)
            return []
        const words = query.split(" ")
        const ranked = []
        for (let index = 0; index < entries.length; ++index) {
            const entry = entries[index]
            const label = root.normalizeSearch(entry.label)
            const key = root.normalizeSearch(entry.key)
            const aliases = Object.keys(root.aliases).filter(alias => root.aliases[alias] === entry.section)
            const text = root.normalizeSearch([entry.label, entry.detail, entry.description ?? "",
                entry.key, entry.section, aliases.join(" ")].join(" "))
            const exact = words.every(word => text.includes(word))
            if (!exact && !words.every(word => text.includes(word)
                    || text.split(" ").some(token => root.transposed(word, token))))
                continue
            const score = !exact ? 10 : label === query || key === query ? 100
                : label.startsWith(query) ? 80
                : label.includes(query) ? 60
                : words.every(word => label.includes(word)) ? 40 : 20
            ranked.push({ entry: entry, score: score, index: index })
        }
        ranked.sort((a, b) => b.score - a.score || a.index - b.index)
        return ranked.map(match => match.entry)
    }
}
