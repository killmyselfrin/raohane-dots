pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell

import qs.modules.valora.config

Item {
    id: root

    implicitHeight: column.implicitHeight

    readonly property var presets: [
        {
            id: "silk", label: qsTr("Silk"), detail: qsTr("A slim continuous panel"),
            surface: "panel", group: "transparent", height: 38, radius: 0,
            opacity: 0.92, margin: 0, spacing: 6, padding: 8, background: true, shadow: false
        },
        {
            id: "eclipse", label: qsTr("Eclipse"), detail: qsTr("A low profile bottom panel with central workspaces"),
            surface: "panel", group: "transparent", height: 38, radius: 0,
            opacity: 0.96, margin: 0, spacing: 7, padding: 8, background: true, shadow: false
        },
        {
            id: "prism", label: qsTr("Prism"), detail: qsTr("Separate tiles with the player in the middle"),
            surface: "islands", group: "separated", height: 48, radius: 12,
            opacity: 0.96, margin: 12, spacing: 7, padding: 6, background: true, shadow: true
        },
        {
            id: "mosaic", label: qsTr("Mosaic"), detail: qsTr("Compact modules with a two-line clock"),
            surface: "hug", group: "segmented", height: 44, radius: 7,
            opacity: 1, margin: 0, spacing: 5, padding: 6, background: true, shadow: false
        },
        {
            id: "ether", label: "Éther", detail: qsTr("Floating glass with a centered clock"),
            surface: "float", group: "pills", height: 46, radius: 23,
            opacity: 0.92, margin: 16, spacing: 8, padding: 12, background: true, shadow: true
        },
        {
            id: "nova", label: "Nova", detail: qsTr("Expand the island on track changes"),
            surface: "float", group: "pills", height: 48, radius: 20,
            opacity: 0.97, margin: 12, spacing: 6, padding: 9, background: true, shadow: true
        },
        {
            id: "minimal", label: qsTr("Minimal"), detail: qsTr("Workspaces, clock and essential controls"),
            surface: "panel", group: "transparent", height: 36, radius: 0,
            opacity: 1, margin: 0, spacing: 4, padding: 5, background: true, shadow: false
        },
        {
            id: "classic", label: qsTr("Classic"), detail: qsTr("Calm edge-hugging groups with consistent spacing"),
            surface: "hug", group: "pills", height: 42, radius: 12,
            opacity: 0.96, margin: 0, spacing: 6, padding: 8, background: true, shadow: false
        },
        {
            id: "floating", label: qsTr("Float"), detail: qsTr("Three quiet glass islands with comfortable gaps"),
            surface: "float", group: "pills", height: 44, radius: 18,
            opacity: 0.92, margin: 18, spacing: 6, padding: 9, background: true, shadow: true
        },
        {
            id: "cinematic", label: qsTr("Cinematic"), detail: qsTr("Soft accent highlights and balanced floating pods"),
            surface: "float", group: "pills", height: 44, radius: 22,
            opacity: 0.91, margin: 20, spacing: 7, padding: 10, background: true, shadow: true
        },
        {
            id: "halo", label: qsTr("Halo"), detail: qsTr("One centered, muted adaptive-glass capsule"),
            surface: "float", group: "transparent", height: 44, radius: 22,
            opacity: 0.90, margin: 24, spacing: 6, padding: 10, background: true, shadow: true
        },
        {
            id: "islands", label: qsTr("Islands"), detail: qsTr("Distinct module cards and open breathing room"),
            surface: "islands", group: "separated", height: 44, radius: 16,
            opacity: 0.92, margin: 16, spacing: 8, padding: 7, background: true, shadow: true
        },
        {
            id: "compact", label: qsTr("Compact"), detail: qsTr("A compact bar with simplified clock and context"),
            surface: "float", group: "segmented", height: 38, radius: 11,
            opacity: 0.94, margin: 10, spacing: 3, padding: 5, background: true, shadow: false
        },
        {
            id: "orbit", label: qsTr("Orbit"), detail: qsTr("A compact centered capsule for a focused desktop"),
            surface: "float", group: "transparent", height: 44, radius: 22,
            opacity: 0.94, margin: 18, spacing: 5, padding: 8, background: true, shadow: false
        },
        {
            id: "ribbon", label: qsTr("Ribbon"), detail: qsTr("A slim continuous panel with crisp edges"),
            surface: "panel", group: "transparent", height: 36, radius: 0,
            opacity: 0.98, margin: 0, spacing: 5, padding: 8, background: true, shadow: false
        },
        {
            id: "ink", label: qsTr("Ink"), detail: qsTr("Only the essential modules over your wallpaper"),
            surface: "float", group: "transparent", height: 40, radius: 12,
            opacity: 1, margin: 18, spacing: 6, padding: 8, background: false, shadow: false
        },
        {
            id: "panel", label: qsTr("Panel"), detail: qsTr("Simple continuous edge-to-edge system panel"),
            surface: "panel", group: "transparent", height: 42, radius: 0,
            opacity: 0.96, margin: 0, spacing: 6, padding: 8, background: true, shadow: false
        }
    ]

    readonly property var positionOptions: [
        { id: "top", label: qsTr("Top"), icon: "arrow_upward" },
        { id: "left", label: qsTr("Left"), icon: "arrow_back" },
        { id: "bottom", label: qsTr("Bottom"), icon: "arrow_downward" },
        { id: "right", label: qsTr("Right"), icon: "arrow_forward" }
    ]

    readonly property var surfaceOptions: [
        { id: "hug", label: qsTr("Hug"), icon: "line_curve" },
        { id: "float", label: qsTr("Float"), icon: "view_day" },
        { id: "islands", label: qsTr("Islands"), icon: "view_week" },
        { id: "panel", label: qsTr("Panel"), icon: "toolbar" }
    ]

    readonly property var groupOptions: [
        { id: "transparent", label: qsTr("Transparent"), icon: "opacity" },
        { id: "pills", label: qsTr("Pills"), icon: "pill" },
        { id: "separated", label: qsTr("Separated"), icon: "view_column_2" },
        { id: "segmented", label: qsTr("Segmented"), icon: "table_rows" }
    ]

    readonly property var dividerOptions: [
        { id: "line", label: qsTr("Line"), icon: "remove" },
        { id: "dot", label: qsTr("Dot"), icon: "fiber_manual_record" },
        { id: "space", label: qsTr("Space"), icon: "space_bar" }
    ]

    readonly property var workspaceStyleOptions: [
        { id: "numbers", label: qsTr("Numbers"), icon: "123" },
        { id: "dots", label: qsTr("Dots"), icon: "more_horiz" },
        { id: "minimal", label: qsTr("Minimal"), icon: "drag_handle" }
    ]

    readonly property var dateFormatOptions: [
        { id: "short", label: qsTr("Weekday"), detail: qsTr("Mon 20 Sep"), icon: "calendar_view_week" },
        { id: "compact", label: qsTr("Compact"), detail: qsTr("20 Sep"), icon: "calendar_view_day" },
        { id: "numeric", label: qsTr("Numeric"), detail: qsTr("20.09"), icon: "calendar_month" }
    ]

    function positionId(): string {
        if (ValoraConfig.barVertical)
            return ValoraConfig.barRight ? "right" : "left"
        return ValoraConfig.barBottom ? "bottom" : "top"
    }

    function setPosition(position: string): void {
        const value = String(position)
        if (value === "left" || value === "right") {
            ValoraConfig.barVertical = true
            ValoraConfig.barRight = value === "right"
            ValoraConfig.barBottom = false
        } else {
            ValoraConfig.barVertical = false
            ValoraConfig.barRight = false
            ValoraConfig.barBottom = value === "bottom"
        }
    }

    function applyPreset(preset): void {
        if (ValoraConfig.barStylePreset === "eclipse")
            ValoraConfig.barBottom = false
        ValoraConfig.barStylePreset = String(preset.id)
        ValoraConfig.barSurfaceStyle = String(preset.surface)
        ValoraConfig.barGroupStyle = String(preset.group)
        ValoraConfig.barHeight = Number(preset.height)
        ValoraConfig.barRadius = Number(preset.radius)
        ValoraConfig.barOpacity = Number(preset.opacity)
        ValoraConfig.barEdgeMargin = Number(preset.margin)
        ValoraConfig.barModuleSpacing = Number(preset.spacing)
        ValoraConfig.barHorizontalPadding = Number(preset.padding)
        ValoraConfig.barShowBackground = Boolean(preset.background)
        ValoraConfig.barShadow = Boolean(preset.shadow)
        if (["silk", "eclipse", "prism", "mosaic"].includes(preset.id)) {
            ValoraConfig.barBottom = preset.id === "eclipse"
            ValoraConfig.barVertical = false
        }
        if (preset.id === "silk" || preset.id === "eclipse" || preset.id === "prism") {
            ValoraConfig.barModuleLayout = {
                silk: { left: ["launcher", "workspaces"], center: ["clock"], right: ["tray", "network", "bluetooth", "audio", "control"] },
                eclipse: { left: ["launcher", "context"], center: ["workspaces"], right: ["tray", "system", "clock", "control"] },
                prism: { left: ["settings", "launcher", "workspaces"], center: ["context"], right: ["network", "audio", "clock", "control", "session"] }
            }[preset.id]
            ValoraConfig.barClockShowSeconds = false
            ValoraConfig.barClockDateFormat = "compact"
        }
        if (["ether", "nova", "minimal"].includes(preset.id)) {
            ValoraConfig.barVertical = false
            ValoraConfig.barBottom = false
            ValoraConfig.barModuleLayout = {
                ether: { left: ["launcher", "workspaces"], center: ["clock"], right: ["network", "bluetooth", "audio", "control"] },
                nova: { left: ["launcher", "workspaces"], center: ["context"], right: ["audio", "clock", "control"] },
                minimal: { left: ["workspaces"], center: ["clock"], right: ["audio", "control"] }
            }[preset.id]
        }
        if (preset.id === "mosaic") {
            ValoraConfig.barVertical = false
            ValoraConfig.barModuleLayout = ValoraConfig.defaultBarModuleLayout()
            ValoraConfig.barClockShowSeconds = true
            ValoraConfig.barClockDateFormat = "compact"
        }
        if (preset.id === "halo" || preset.id === "orbit") {
            // Preset composition uses the existing native modules and keeps
            // context/music accessible without introducing duplicate widgets.
            ValoraConfig.barVertical = false
            ValoraConfig.barModuleLayout = {
                left: ["launcher", "workspaces"],
                center: ["clock", "context"],
                right: ["tray", "system", "control"]
            }
        }
    }

    function markCustom(): void {
        ValoraConfig.barStylePreset = "custom"
    }

    function monitorEnabled(name: string): bool {
        const configured = ValoraConfig.barScreenList
        return !configured || configured.length === 0 || configured.includes(name)
    }

    function toggleMonitor(name: string): void {
        const screens = Quickshell.screens
        const allNames = screens.map(screen => String(screen.name))
        let next = (!ValoraConfig.barScreenList || ValoraConfig.barScreenList.length === 0)
            ? allNames.slice()
            : ValoraConfig.barScreenList.slice()

        if (next.includes(name))
            next = next.filter(item => item !== name)
        else
            next.push(name)

        ValoraConfig.barScreenList = next.length === allNames.length ? [] : next
    }

    ColumnLayout {
        id: column
        width: parent.width
        spacing: 12

        SectionCard {
            icon: "palette"
            title: qsTr("Presets")
            subtitle: qsTr("Start from a complete panel layout, then customize any option.")

            Flow {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: root.presets

                    delegate: ChoiceChip {
                        required property var modelData
                        width: 142
                        option: modelData
                        selected: ValoraConfig.barStylePreset === String(modelData.id)
                        onChosen: root.applyPreset(modelData)
                    }
                }
            }
        }

        SectionCard {
            icon: "dashboard_customize"
            title: qsTr("Position & surface")
            subtitle: qsTr("Choose where the bar sits and how its surfaces are grouped.")

            Text {
                Layout.fillWidth: true
                text: qsTr("Position")
                color: ValoraTheme.textMuted
                font.pixelSize: 9
                font.weight: Font.DemiBold
            }

            Flow {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: root.positionOptions

                    delegate: ChoiceChip {
                        required property var modelData
                        width: 132
                        option: modelData
                        selected: root.positionId() === String(modelData.id)
                        onChosen: {
                            root.markCustom()
                            root.setPosition(String(modelData.id))
                        }
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: 4
                text: qsTr("Bar style")
                color: ValoraTheme.textMuted
                font.pixelSize: 9
                font.weight: Font.DemiBold
            }

            Flow {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: root.surfaceOptions

                    delegate: ChoiceChip {
                        required property var modelData
                        width: 132
                        option: modelData
                        selected: ValoraConfig.barSurfaceStyle === String(modelData.id)
                        onChosen: {
                            root.markCustom()
                            ValoraConfig.barSurfaceStyle = String(modelData.id)
                        }
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: 4
                text: qsTr("Group style")
                color: ValoraTheme.textMuted
                font.pixelSize: 9
                font.weight: Font.DemiBold
            }

            Flow {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: root.groupOptions

                    delegate: ChoiceChip {
                        required property var modelData
                        width: 132
                        option: modelData
                        selected: ValoraConfig.barGroupStyle === String(modelData.id)
                        onChosen: {
                            root.markCustom()
                            ValoraConfig.barGroupStyle = String(modelData.id)
                        }
                    }
                }
            }
        }

        SectionCard {
            icon: "tune"
            title: qsTr("Behavior")
            subtitle: qsTr("Control visibility, fullscreen interaction and the panel background.")

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                ToggleRow {
                    Layout.fillWidth: true
                    icon: "variable_insert"
                    title: qsTr("Show background")
                    detail: qsTr("Draw panel and group surfaces")
                    checked: ValoraConfig.barShowBackground
                    onToggled: value => {
                        root.markCustom()
                        ValoraConfig.barShowBackground = value
                    }
                }

                ToggleRow {
                    Layout.fillWidth: true
                    icon: "filter_vintage"
                    title: qsTr("Surface depth")
                    detail: qsTr("Use the raised surface treatment")
                    checked: ValoraConfig.barShadow
                    onToggled: value => {
                        root.markCustom()
                        ValoraConfig.barShadow = value
                    }
                }

                ToggleRow {
                    Layout.fillWidth: true
                    icon: "preview_off"
                    title: qsTr("Auto-hide")
                    detail: qsTr("Hide the bar until interaction requires it")
                    checked: ValoraConfig.barAutoHide
                    onToggled: value => ValoraConfig.barAutoHide = value
                }

                ToggleRow {
                    Layout.fillWidth: true
                    icon: "open_in_full"
                    title: qsTr("Push windows")
                    detail: qsTr("Reserve space while the auto-hidden bar is visible")
                    checked: ValoraConfig.barAutoHidePushWindows
                    enabled: ValoraConfig.barAutoHide
                    onToggled: value => ValoraConfig.barAutoHidePushWindows = value
                }

                ToggleRow {
                    Layout.fillWidth: true
                    icon: "keyboard_command_key"
                    title: qsTr("Reveal on Super")
                    detail: qsTr("Temporarily reveal the bar while Super is held")
                    checked: ValoraConfig.barShowOnSuper
                    onToggled: value => ValoraConfig.barShowOnSuper = value
                }

                ToggleRow {
                    Layout.fillWidth: true
                    icon: "calendar_today"
                    title: qsTr("Show date")
                    detail: qsTr("Display the date alongside the clock")
                    checked: ValoraConfig.barShowDate
                    onToggled: value => ValoraConfig.barShowDate = value
                }

            }
        }

        SectionCard {
            icon: "space_dashboard"
            title: qsTr("Workspaces")
            subtitle: qsTr("Control how workspace navigation is represented in the bar.")

            BarSlider {
                Layout.fillWidth: true
                title: qsTr("Visible workspaces")
                detail: qsTr("Number of workspace buttons shown around the active workspace group")
                value: ValoraConfig.barWorkspaceCount
                minimum: 2
                maximum: 10
                step: 1
                suffix: ""
                onUserChanged: value => ValoraConfig.barWorkspaceCount = Math.round(value)
            }

            Text {
                Layout.fillWidth: true
                text: qsTr("Indicator style")
                color: ValoraTheme.textMuted
                font.pixelSize: 9
                font.weight: Font.DemiBold
            }

            Flow {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: root.workspaceStyleOptions
                    delegate: ChoiceChip {
                        required property var modelData
                        width: 142
                        option: modelData
                        selected: ValoraConfig.barWorkspaceStyle === String(modelData.id)
                        onChosen: ValoraConfig.barWorkspaceStyle = String(modelData.id)
                    }
                }
            }
        }

        SectionCard {
            icon: "schedule"
            title: qsTr("Clock")
            subtitle: qsTr("Time and date formatting for the bar clock module.")

            GridLayout {
                Layout.fillWidth: true
                columns: width >= 720 ? 2 : 1
                columnSpacing: 8
                rowSpacing: 8

                ToggleRow {
                    Layout.fillWidth: true
                    icon: "schedule"
                    title: qsTr("24-hour time")
                    detail: qsTr("Use 24-hour time instead of AM/PM")
                    checked: ValoraConfig.barClock24Hour
                    onToggled: value => ValoraConfig.barClock24Hour = value
                }

                ToggleRow {
                    Layout.fillWidth: true
                    icon: "timer"
                    title: qsTr("Show seconds")
                    detail: qsTr("Update the clock every second")
                    checked: ValoraConfig.barClockShowSeconds
                    onToggled: value => ValoraConfig.barClockShowSeconds = value
                }
            }

            Text {
                Layout.fillWidth: true
                text: qsTr("Date format")
                color: ValoraTheme.textMuted
                font.pixelSize: 9
                font.weight: Font.DemiBold
                opacity: ValoraConfig.barShowDate ? 1 : 0.45
            }

            Flow {
                Layout.fillWidth: true
                spacing: 8
                opacity: ValoraConfig.barShowDate ? 1 : 0.45
                enabled: ValoraConfig.barShowDate

                Repeater {
                    model: root.dateFormatOptions
                    delegate: ChoiceChip {
                        required property var modelData
                        width: 150
                        option: modelData
                        selected: ValoraConfig.barClockDateFormat === String(modelData.id)
                        onChosen: ValoraConfig.barClockDateFormat = String(modelData.id)
                    }
                }
            }
        }

        SectionCard {
            icon: "gradient"
            title: qsTr("Chromatic Flow")
            subtitle: qsTr("Two wallpaper colors quietly flow across the glass bar.")

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                ToggleRow {
                    Layout.fillWidth: true
                    icon: "auto_awesome"
                    title: qsTr("Wallpaper gradient")
                    detail: qsTr("Gently exchange two prominent wallpaper colors")
                    checked: ValoraConfig.barChromaticFlow
                    onToggled: value => ValoraConfig.barChromaticFlow = value
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: ValoraConfig.barChromaticFlow
                    spacing: 9
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    Layout.bottomMargin: 4

                    Rectangle {
                        width: 22
                        height: 22
                        radius: 11
                        color: ValoraConfig.wallpaperFlowColorA
                        border.width: 1
                        border.color: ValoraTheme.borderStrong
                    }
                    Rectangle {
                        width: 22
                        height: 22
                        radius: 11
                        color: ValoraConfig.wallpaperFlowColorB
                        border.width: 1
                        border.color: ValoraTheme.borderStrong
                    }
                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Colors extracted from the currently applied wallpaper")
                        color: ValoraTheme.textMuted
                        font.pixelSize: 10
                        wrapMode: Text.WordWrap
                    }
                }

                BarSlider {
                    Layout.fillWidth: true
                    title: qsTr("Color richness")
                    detail: qsTr("Make both wallpaper tones clearer without increasing opacity")
                    enabled: ValoraConfig.barChromaticFlow
                    value: ValoraConfig.barChromaticIntensity
                    minimum: 0.05
                    maximum: 0.45
                    step: 0.01
                    multiplier: 100
                    suffix: "%"
                    onUserChanged: value => ValoraConfig.barChromaticIntensity = value
                }

                BarSlider {
                    Layout.fillWidth: true
                    title: qsTr("Flow duration")
                    detail: qsTr("Time for a complete, gentle color exchange")
                    enabled: ValoraConfig.barChromaticFlow
                    value: ValoraConfig.barChromaticSeconds
                    minimum: 12
                    maximum: 60
                    step: 2
                    suffix: " s"
                    showDivider: false
                    onUserChanged: value => ValoraConfig.barChromaticSeconds = Math.round(value)
                }
            }
        }

        SectionCard {
            icon: "straighten"
            title: qsTr("Geometry")
            subtitle: qsTr("Tune panel dimensions independently from the global interface scale.")

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                BarSlider {
                    Layout.fillWidth: true
                    title: qsTr("Bar height")
                    detail: qsTr("Thickness of horizontal pods and vertical bar")
                    value: ValoraConfig.barHeight
                    minimum: 34
                    maximum: 58
                    step: 1
                    suffix: " px"
                    onUserChanged: value => {
                        root.markCustom()
                        ValoraConfig.barHeight = Math.round(value)
                    }
                }

                BarSlider {
                    Layout.fillWidth: true
                    title: qsTr("Corner radius")
                    detail: qsTr("Roundness of bar surfaces")
                    value: ValoraConfig.barRadius
                    minimum: 0
                    maximum: 30
                    step: 1
                    suffix: " px"
                    onUserChanged: value => {
                        root.markCustom()
                        ValoraConfig.barRadius = Math.round(value)
                    }
                }

                BarSlider {
                    Layout.fillWidth: true
                    title: qsTr("Opacity")
                    detail: qsTr("Transparency of panel surfaces")
                    value: ValoraConfig.barOpacity
                    minimum: 0.35
                    maximum: 1.0
                    step: 0.01
                    multiplier: 100
                    suffix: "%"
                    onUserChanged: value => {
                        root.markCustom()
                        ValoraConfig.barOpacity = value
                    }
                }

                BarSlider {
                    Layout.fillWidth: true
                    title: qsTr("Outer gap")
                    detail: qsTr("Distance between a floating bar and the screen edge")
                    value: ValoraConfig.barEdgeMargin
                    minimum: 0
                    maximum: 48
                    step: 1
                    suffix: " px"
                    onUserChanged: value => {
                        root.markCustom()
                        ValoraConfig.barEdgeMargin = Math.round(value)
                    }
                }

                BarSlider {
                    Layout.fillWidth: true
                    title: qsTr("Module spacing")
                    detail: qsTr("Gap between modules inside a group")
                    value: ValoraConfig.barModuleSpacing
                    minimum: 0
                    maximum: 20
                    step: 1
                    suffix: " px"
                    onUserChanged: value => {
                        root.markCustom()
                        ValoraConfig.barModuleSpacing = Math.round(value)
                    }
                }

                BarSlider {
                    Layout.fillWidth: true
                    title: qsTr("Group padding")
                    detail: qsTr("Space inside grouped bar surfaces")
                    value: ValoraConfig.barHorizontalPadding
                    minimum: 2
                    maximum: 24
                    step: 1
                    suffix: " px"
                    onUserChanged: value => {
                        root.markCustom()
                        ValoraConfig.barHorizontalPadding = Math.round(value)
                    }
                }

                BarSlider {
                    Layout.fillWidth: true
                    title: qsTr("Super reveal delay")
                    detail: qsTr("Delay before Super reveals the bar")
                    value: ValoraConfig.barShowOnSuperDelay
                    minimum: 0
                    maximum: 1000
                    step: 20
                    suffix: " ms"
                    showDivider: false
                    enabled: ValoraConfig.barShowOnSuper
                    onUserChanged: value => ValoraConfig.barShowOnSuperDelay = Math.round(value)
                }

            }
        }

        SectionCard {
            icon: "horizontal_rule"
            title: qsTr("Divider")
            subtitle: qsTr("Choose how separator modules look inside the panel.")

            Flow {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: root.dividerOptions

                    delegate: ChoiceChip {
                        required property var modelData
                        width: 132
                        option: modelData
                        selected: ValoraConfig.barDividerStyle === String(modelData.id)
                        onChosen: ValoraConfig.barDividerStyle = String(modelData.id)
                    }
                }
            }

            BarSlider {
                Layout.fillWidth: true
                visible: ValoraConfig.barDividerStyle === "space"
                title: qsTr("Space width")
                detail: qsTr("Width of an invisible spacing divider")
                value: ValoraConfig.barDividerSpacing
                minimum: 4
                maximum: 48
                step: 1
                suffix: " px"
                onUserChanged: value => ValoraConfig.barDividerSpacing = Math.round(value)
            }
        }

        SectionCard {
            icon: "monitor"
            title: qsTr("Displays")
            subtitle: qsTr("Choose which monitors show the bar. No selection means all displays.")

            Flow {
                Layout.fillWidth: true
                spacing: 8

                ChoiceChip {
                    width: 142
                    option: ({ id: "all", label: qsTr("All displays"), icon: "tv_displays" })
                    selected: !ValoraConfig.barScreenList || ValoraConfig.barScreenList.length === 0
                    onChosen: ValoraConfig.barScreenList = []
                }

                Repeater {
                    model: Quickshell.screens

                    delegate: ChoiceChip {
                        required property var modelData
                        width: 142
                        option: ({
                            id: String(modelData.name),
                            label: String(modelData.name),
                            icon: "monitor"
                        })
                        selected: root.monitorEnabled(String(modelData.name))
                        onChosen: root.toggleMonitor(String(modelData.name))
                    }
                }
            }
        }
    }

    component SectionCard: ValoraSurface {
        id: section

        property string icon: "tune"
        property string title: ""
        property string subtitle: ""
        default property alias content: body.data

        Layout.fillWidth: true
        implicitHeight: sectionColumn.implicitHeight + 24
        surfaceRadius: ValoraTheme.radiusLarge
        raised: false
        showSheen: false
        showInnerRim: false
        idleColor: ValoraTheme.surfaceSubtle
        border.color: "transparent"

        ColumnLayout {
            id: sectionColumn
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 12
            }
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 9

                ValoraIcon {
                    Layout.alignment: Qt.AlignTop
                    Layout.topMargin: 1
                    text: section.icon
                    iconSize: 17
                    fill: 0.8
                    color: ValoraTheme.accent
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        text: section.title
                        color: ValoraTheme.text
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }

                    Text {
                        Layout.fillWidth: true
                        text: section.subtitle
                        color: ValoraTheme.textMuted
                        font.pixelSize: 8
                        wrapMode: Text.WordWrap
                    }
                }
            }

            ColumnLayout {
                id: body
                Layout.fillWidth: true
                spacing: 0
            }
        }
    }

    component ChoiceChip: ValoraSurface {
        id: chip

        required property var option
        property bool selected: false
        signal chosen()

        implicitHeight: 42
        surfaceRadius: ValoraTheme.radius
        raised: false
        active: selected
        interactive: true
        hovered: chipMouse.containsMouse
        pressed: chipMouse.pressed
        showSheen: false
        showInnerRim: false
        transparentIdle: !selected
        idleBorderColor: "transparent"
        hoverBorderColor: "transparent"
        activeBorderColor: "transparent"
        activeColor: ValoraTheme.accentSoft
        hoverColor: ValoraTheme.surfaceHover

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 7

            ValoraIcon {
                text: String(chip.option.icon ?? "tune")
                iconSize: 15
                fill: chip.selected ? 1 : 0
                color: chip.selected ? ValoraTheme.accent : ValoraTheme.textMuted
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Text {
                    Layout.fillWidth: true
                    text: String(chip.option.label ?? chip.option.id ?? "")
                    color: chip.selected ? ValoraTheme.text : ValoraTheme.textMuted
                    font.pixelSize: 9
                    font.weight: chip.selected ? Font.DemiBold : Font.Medium
                    elide: Text.ElideRight
                }

                Text {
                    visible: String(chip.option.detail ?? "").length > 0
                    Layout.fillWidth: true
                    text: String(chip.option.detail ?? "")
                    color: ValoraTheme.textFaint
                    font.pixelSize: 7
                    elide: Text.ElideRight
                }
            }

            ValoraIcon {
                visible: chip.selected
                text: "check"
                iconSize: 13
                color: ValoraTheme.accent
            }
        }

        MouseArea {
            id: chipMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.chosen()
        }
    }

    component ToggleRow: ValoraSurface {
        id: toggle

        property string icon: "toggle_on"
        property string title: ""
        property string detail: ""
        property bool checked: false
        signal toggled(bool value)

        implicitHeight: 54
        surfaceRadius: ValoraTheme.radius
        raised: false
        interactive: enabled
        hovered: enabled && toggleMouse.containsMouse
        pressed: enabled && toggleMouse.pressed
        showSheen: false
        showInnerRim: false
        transparentIdle: true
        idleBorderColor: "transparent"
        hoverBorderColor: "transparent"
        hoverColor: ValoraTheme.surfaceHover
        opacity: enabled ? 1 : 0.45

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 4
            anchors.rightMargin: 4
            spacing: 10

            ValoraIcon {
                text: toggle.icon
                iconSize: 16
                color: toggle.checked ? ValoraTheme.accent : ValoraTheme.textMuted
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Text {
                    text: toggle.title
                    color: ValoraTheme.text
                    font.pixelSize: 9
                    font.weight: Font.Medium
                }

                Text {
                    Layout.fillWidth: true
                    text: toggle.detail
                    color: ValoraTheme.textMuted
                    font.pixelSize: 8
                    elide: Text.ElideRight
                }
            }

            ValoraSwitch {
                checked: toggle.checked
                enabled: toggle.enabled
                onToggled: toggle.toggled(checked)
            }
        }

        MouseArea {
            id: toggleMouse
            anchors.fill: parent
            enabled: toggle.enabled
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: toggle.toggled(!toggle.checked)
        }
    }

    component BarSlider: Item {
        id: sliderRow

        property string title: ""
        property string detail: ""
        property real value: 0
        property real minimum: 0
        property real maximum: 1
        property real step: 0.1
        property real multiplier: 1
        property string suffix: ""
        property bool showDivider: true
        signal userChanged(real value)

        Layout.fillWidth: true
        Layout.preferredHeight: 64
        opacity: enabled ? 1 : 0.42

        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: 4
            anchors.rightMargin: 4
            anchors.topMargin: 7
            anchors.bottomMargin: 7
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        text: sliderRow.title
                        color: ValoraTheme.text
                        font.pixelSize: 10
                        font.weight: Font.Medium
                    }

                    Text {
                        Layout.fillWidth: true
                        text: sliderRow.detail
                        color: ValoraTheme.textFaint
                        font.pixelSize: 8
                        elide: Text.ElideRight
                    }
                }

                ValoraSurface {
                    Layout.preferredWidth: Math.max(48, valueText.implicitWidth + 16)
                    Layout.preferredHeight: 24
                    surfaceRadius: ValoraTheme.radiusSmall
                    raised: false
                    showSheen: false
                    showInnerRim: false
                    idleColor: ValoraTheme.surfaceDeep
                    idleBorderColor: "transparent"

                    Text {
                        id: valueText
                        anchors.centerIn: parent
                        text: Math.round(sliderRow.value * sliderRow.multiplier) + sliderRow.suffix
                        color: ValoraTheme.textMuted
                        font.pixelSize: 8
                        font.weight: Font.DemiBold
                    }
                }
            }

            ValoraSlider {
                Layout.fillWidth: true
                Layout.preferredHeight: 24
                enabled: sliderRow.enabled
                from: sliderRow.minimum
                to: sliderRow.maximum
                stepSize: sliderRow.step
                value: sliderRow.value
                trackHeight: 8
                showHandle: true
                onMoved: value => sliderRow.userChanged(value)
            }
        }

        ValoraDivider {
            visible: sliderRow.showDivider
            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
                leftMargin: 4
                rightMargin: 4
            }
            height: 1
            color: ValoraTheme.borderFaint
            opacity: 0.55
        }
    }

}
