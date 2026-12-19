pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import qs.modules.valora.services

import qs.modules.valora.config

Item {
    id: root

    property string themeQuery: ""
    property bool appearanceOnly: false
    property bool advancedOpen: false
    readonly property string animeCollectionPath: ValoraConfig.wallpaperCollections.find(item => item.name === "Valora Anime")?.path ?? ""
    readonly property var starterWallpapers: [
        {file: root.animeCollectionPath.length ? "01-girl-stars.png" : "anime/01-running-on-snow.jpg", directory: root.animeCollectionPath, folder: "anime", title: qsTr("Anime · 20")},
        {file: "nature/01-bythewater.jpg", folder: "nature", title: qsTr("Nature · 20")},
        {file: "abstract/01-cascade.png", folder: "abstract", title: qsTr("Abstract · 20")}
    ]
    function openWallpaperCategory(item): void {
        ValoraWallpapers.setDirectory(item.directory?.length ? item.directory : ValoraPaths.join(ValoraPaths.bundledWallpaperDirectory, item.folder))
        ValoraState.setPrimaryOpen("wallpaper", true)
    }
    FolderDialog {
        id: folderPicker
        title: qsTr("Wallpaper directory")
        onAccepted: ValoraWallpapers.setDirectory(ValoraPaths.cleanPath(selectedFolder))
    }


    readonly property var themes: {
        const query = root.themeQuery.trim().toLowerCase()
        if (query.length === 0)
            return ValoraTheme.presets
        return ValoraTheme.presets.filter(theme => [theme.name, theme.tone, theme.description, theme.source]
            .some(value => String(value ?? "").toLowerCase().includes(query)))
    }

    readonly property var accents: [
        { id: "theme", name: qsTr("Theme") },
        { id: "ink", name: qsTr("Ink") },
        { id: "rose", name: qsTr("Rose") },
        { id: "sage", name: qsTr("Sage") },
        { id: "slate", name: qsTr("Slate") },
        { id: "sand", name: qsTr("Sand") },
        { id: "custom", name: qsTr("Custom") }
    ]

    readonly property var palette: [
        "#ef4444", "#f97316", "#eab308", "#84cc16", "#22c55e", "#14b8a6",
        "#06b6d4", "#0ea5e9", "#3b82f6", "#6366f1", "#8b5cf6", "#a855f7",
        "#d946ef", "#ec4899", "#f43f5e", "#9a7077", "#667866", "#657987",
        "#806f59", "#64748b", "#d6d3d1", "#fafafa", "#525252", "#171717"
    ]

    function styleValue(key: string, fallback): var {
        const current = ValoraConfig.style
        if (!current || !Object.prototype.hasOwnProperty.call(current, key))
            return fallback
        return current[key]
    }

    function setStyle(key: string, value): void {
        const current = ValoraConfig.style ?? {}
        const next = {}
        for (const name in current)
            next[name] = current[name]
        next[key] = value
        ValoraConfig.style = ValoraConfig.sanitizeStyle(next)
    }

    readonly property string material: !ValoraConfig.style.frostedWallpaper ? "off"
        : !ValoraConfig.style.liquidGlass ? "blur" : ValoraConfig.style.glassFinish ?? "clear"

    function chooseMaterial(mode: string): void {
        ValoraConfig.style = ValoraConfig.sanitizeStyle(Object.assign({}, ValoraConfig.style, {
            frostedWallpaper: mode !== "off",
            liquidGlass: mode !== "off" && mode !== "blur",
            glassFinish: mode === "satin" || mode === "prism" ? mode : "clear"
        }))
    }

    function resetMaterial(): void {
        const defaults = ValoraConfig.defaultStyle()
        const next = Object.assign({}, ValoraConfig.style)
        for (const key of ["frostedWallpaper", "liquidGlass", "glassFinish", "glassOpacity",
                           "glassBlur", "glassDepth", "glassGloss", "glassTint"])
            next[key] = defaults[key]
        ValoraConfig.style = ValoraConfig.sanitizeStyle(next)
    }

    function applyCustomAccent(value: string): void {
        const normalized = String(value ?? "").trim()
        if (!/^#[0-9a-fA-F]{6}$/.test(normalized))
            return
        const current = ValoraConfig.style ?? {}
        const next = {}
        for (const name in current)
            next[name] = current[name]
        next.customAccent = normalized.toUpperCase()
        next.accentMode = "custom"
        ValoraConfig.style = ValoraConfig.sanitizeStyle(next)
    }

    function accentColor(mode: string): color {
        switch (mode) {
        case "ink": return ValoraTheme.dark ? "#eeeae2" : "#2b2a27"
        case "rose": return "#9a7077"
        case "sage": return "#667866"
        case "slate": return "#657987"
        case "sand": return "#806f59"
        case "custom": return String(root.styleValue("customAccent", "#657987"))
        default: return ValoraTheme.presetAccent
        }
    }

    function showIntegration(key: string): void {
        const target = key === "cursor" ? cursorCard : fishCard
        themeFlick.contentY = Math.max(0, Math.min(themeFlick.contentHeight - themeFlick.height,
            target.mapToItem(content, 0, 0).y - 16))
        target.forceActiveFocus()
    }

    Flickable {
        id: themeFlick
        anchors.fill: parent
        contentWidth: width
        contentHeight: content.implicitHeight + 28
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickDeceleration: 2400

        ScrollBar.vertical: ScrollBar {
            policy: ScrollBar.AsNeeded
            width: 4
            contentItem: Rectangle {
                implicitWidth: 4
                radius: 2
                color: ValoraTheme.accent
                opacity: 0.42
            }
        }

        ColumnLayout {
            id: content
            width: parent.width
            spacing: root.appearanceOnly ? 8 : 16

            Rectangle {
                visible: !root.appearanceOnly
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.topMargin: 14
                Layout.preferredHeight: root.width < 650 || root.height < 600 ? 140 : 190
                radius: ValoraTheme.radiusLarge
                color: ValoraTheme.surfaceDeep
                clip: true
                Image {
                    anchors.fill: parent
                    source: ValoraConfig.wallpaperPath.length && !ValoraWallpapers.isVideo(ValoraConfig.wallpaperPath)
                        ? ValoraPaths.fileUrl(ValoraConfig.wallpaperPath) : ValoraPaths.defaultWallpaperUrl
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: 1280
                    asynchronous: true
                }
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0; color: "transparent" }
                        GradientStop { position: 1; color: "#cc10131a" }
                    }
                }
                RowLayout {
                    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                    anchors.margins: 16
                    ValoraIconButton {
                        icon: "wallpaper"; emphasized: true; buttonSize: 36
                        Accessible.name: qsTr("Select wallpaper")
                        onClicked: ValoraState.setPrimaryOpen("wallpaper", true)
                    }
                    Text { text: qsTr("Your desktop, your atmosphere"); color: "white"; font.pixelSize: 16; font.weight: Font.DemiBold; Layout.fillWidth: true; elide: Text.ElideRight }
                }
            }
            RowLayout {
                visible: !root.appearanceOnly
                Layout.fillWidth: true
                Layout.leftMargin: 16; Layout.rightMargin: 16
                spacing: 10
                Repeater {
                    model: root.starterWallpapers
                    delegate: Rectangle {
                        required property var modelData
                        readonly property string path: ValoraPaths.join(modelData.directory?.length ? modelData.directory : ValoraPaths.bundledWallpaperDirectory, modelData.file)
                        readonly property bool selected: ValoraWallpapers.effectiveDirectory === (modelData.directory?.length ? modelData.directory : ValoraPaths.join(ValoraPaths.bundledWallpaperDirectory, modelData.folder))
                        Layout.fillWidth: true
                        Layout.preferredHeight: 74
                        radius: 10
                        clip: true
                        color: ValoraTheme.surfaceDeep
                        Image { anchors.fill: parent; source: ValoraPaths.fileUrl(parent.path); sourceSize.width: 400; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                        Rectangle { anchors.fill: parent; color: "#4010131a"; border.width: parent.selected ? 2 : 0; border.color: ValoraTheme.accent; radius: 10 }
                        Text { anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 10; text: parent.modelData.title; color: "white"; font.pixelSize: 12; font.weight: Font.DemiBold }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.openWallpaperCategory(parent.modelData) }
                        activeFocusOnTab: true
                        Accessible.role: Accessible.Button
                        Accessible.name: modelData.title
                        Keys.onReturnPressed: root.openWallpaperCategory(modelData)
                        Keys.onSpacePressed: root.openWallpaperCategory(modelData)
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 16; Layout.rightMargin: 16
                visible: !root.appearanceOnly
                Text { text: qsTr("Wallpaper directory"); color: ValoraTheme.text; font.pixelSize: 13 }
                Text { Layout.fillWidth: true; text: ValoraWallpapers.defaultFolderPath; color: ValoraTheme.textMuted; font.pixelSize: 11; elide: Text.ElideMiddle }
                ValoraIconButton { icon: "folder_open"; Accessible.name: qsTr("Choose folder"); onClicked: folderPicker.open() }
            }
            RowLayout {
                visible: !root.appearanceOnly
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.topMargin: 14
                spacing: 12

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        font.family: ValoraTheme.interfaceFont
                        text: qsTr("Theme Library")
                        color: ValoraTheme.text
                        font.pixelSize: 17
                        font.weight: Font.DemiBold
                    }

                    Text {
                        font.family: ValoraTheme.interfaceFont
                        Layout.fillWidth: true
                        text: qsTr("Choose a base mood, then tune the whole shell without changing its layout or behavior.")
                        color: ValoraTheme.textMuted
                        font.pixelSize: 9
                        lineHeight: 1.15
                        wrapMode: Text.WordWrap
                    }
                }

                ValoraSurface {
                    Layout.preferredWidth: Math.min(248, Math.max(190, root.width * 0.25))
                    Layout.preferredHeight: 36
                    surfaceRadius: 11
                    raised: false
                    showSheen: false
                    active: themeSearch.activeFocus
                    border.color: themeSearch.activeFocus ? ValoraTheme.accentBorder : ValoraTheme.borderFaint

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 11
                        anchors.rightMargin: 8
                        spacing: 7

                        ValoraIcon {
                            text: "search"
                            fill: themeSearch.activeFocus ? 1 : 0
                            color: themeSearch.activeFocus ? ValoraTheme.accent : ValoraTheme.textFaint
                            iconSize: 15
                        }

                        TextInput {
                            id: themeSearch
                            font.family: ValoraTheme.interfaceFont
                            Layout.fillWidth: true
                            text: root.themeQuery
                            color: ValoraTheme.text
                            selectionColor: ValoraTheme.accentSoft
                            selectedTextColor: ValoraTheme.text
                            font.pixelSize: 9
                            clip: true
                            onTextEdited: root.themeQuery = text

                            Text {
                                anchors.fill: parent
                                visible: themeSearch.text.length === 0
                                text: qsTr("Search themes")
                                color: ValoraTheme.textFaint
                                font: themeSearch.font
                                verticalAlignment: Text.AlignVCenter
                            }
                        }

                        ValoraIconButton {
                            visible: root.themeQuery.length > 0
                            buttonSize: 24
                            iconSize: 12
                            icon: "close"
                            transparentIdle: true
                            showSheen: false
                            hoverScale: 1
                            pressedScale: 1
                            onClicked: {
                                root.themeQuery = ""
                                themeSearch.text = ""
                                themeSearch.forceActiveFocus()
                            }
                        }
                    }
                }

                ValoraSurface {
                    Layout.preferredWidth: activeLabel.implicitWidth + 24
                    Layout.preferredHeight: 36
                    surfaceRadius: 11
                    showSheen: false
                    raised: false
                    border.color: ValoraTheme.borderFaint

                    Row {
                        anchors.centerIn: parent
                        spacing: 7

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 6
                            height: 6
                            radius: 3
                            color: ValoraTheme.accent
                        }

                        Text {
                            font.family: ValoraTheme.interfaceFont
                            id: activeLabel
                            anchors.verticalCenter: parent.verticalCenter
                            text: qsTr("Active · %1").arg(ValoraTheme.presetName)
                            color: ValoraTheme.textMuted
                            font.pixelSize: 9
                            font.weight: Font.Medium
                        }
                    }
                }
            }

            RowLayout {
                id: modeRow
                visible: root.appearanceOnly
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.topMargin: 12
                spacing: 4
                property string darkId: "valora-dark"
                property string lightId: "paper"
                function selectMode(dark: bool): void {
                    if (dark === ValoraTheme.dark)
                        return
                    if (ValoraTheme.dark)
                        darkId = ValoraTheme.activePreset.id
                    else
                        lightId = ValoraTheme.activePreset.id
                    ValoraConfig.themePreset = dark ? darkId : lightId
                }
                ValoraIcon {
                    iconSize: 20
                    text: ValoraTheme.dark ? "dark_mode" : "light_mode"
                    color: ValoraTheme.accent
                }
                Text {
                    font.family: ValoraTheme.interfaceFont
                    Layout.leftMargin: ValoraTheme.spacingSmall
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: qsTr("Shell color mode")
                    color: ValoraTheme.text
                    elide: Text.ElideRight
                    font.pixelSize: ValoraTheme.typeBody
                    font.weight: Font.DemiBold
                }
                Repeater {
                    model: [false, true]
                    delegate: ValoraSurface {
                        id: option
                        required property bool modelData
                        Layout.preferredWidth: root.width < 460 ? 78 : 104
                        Layout.preferredHeight: 34
                        surfaceRadius: ValoraTheme.radiusSmall
                        active: ValoraTheme.dark === modelData
                        activeColor: ValoraTheme.accent
                        hovered: modeMouse.containsMouse || activeFocus
                        activeFocusOnTab: true
                        Accessible.name: modeLabel.text
                        Accessible.role: Accessible.RadioButton
                        Accessible.checked: active
                        Accessible.onPressAction: modeRow.selectMode(option.modelData)
                        Keys.onSpacePressed: modeRow.selectMode(option.modelData)
                        Keys.onReturnPressed: modeRow.selectMode(option.modelData)
                        Text {
                            font.family: ValoraTheme.interfaceFont
                            id: modeLabel
                            anchors.centerIn: parent
                            text: option.modelData ? qsTr("Dark") : qsTr("Light")
                            font.pixelSize: ValoraTheme.typeClock
                            color: option.active ? ValoraTheme.onAccent : ValoraTheme.text
                        }
                        MouseArea {
                            id: modeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: modeRow.selectMode(option.modelData)
                        }
                    }
                }
            }

            SectionHeader {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                title: root.appearanceOnly ? qsTr("Interface") : qsTr("Style Studio")
                detail: root.appearanceOnly ? "" : qsTr("Global material, geometry and motion. Every value is saved in native.json.")
                actionText: qsTr("Reset style")
                onAction: ValoraTheme.resetStyle()
            }

            GridLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                columns: 1
                columnSpacing: 10
                rowSpacing: 2
                ValoraSurface {
                    id: fonts
                    visible: root.appearanceOnly
                    Layout.fillWidth: true
                    Layout.preferredHeight: expanded ? 306 : 62
                    surfaceRadius: ValoraTheme.radiusSmall
                    idleColor: ValoraTheme.surfaceSubtle
                    property bool expanded: false
                    readonly property var families: {
                        if (!expanded) return []
                        const preferred = ["Inter", "IBM Plex Sans", "IBM Plex Serif", "IBM Plex Mono",
                            "Ubuntu", "Fira Sans", "Lato", "Roboto", "JetBrains Mono", "Noto Sans", "DejaVu Serif",
                            "Fira Code", "0xProto Nerd Font", "Agave Nerd Font", "InconsolataGo Nerd Font",
                            "DaddyTimeMono Nerd Font", "ComicShannsMono Nerd Font", "OpenDyslexic Nerd Font"]
                        const blocked = ["emoji", "symbol", "dingbat", "cursor", "awesome", "icons", ".notdef"]
                        const all = Qt.fontFamilies().filter(f => !blocked.some(b => f.toLowerCase().includes(b)))
                        const query = filterField.text.trim().toLowerCase()
                        return preferred.filter(f => all.includes(f)).concat(all.filter(f => !preferred.includes(f)))
                            .filter(f => f.toLowerCase().includes(query))
                    }
                    function toggle(): void {
                        expanded = !expanded
                        filterField.clear()
                        if (expanded) filterField.forceActiveFocus()
                    }
                    FileDialog {
                        id: localFont
                        title: qsTr("Choose a font file")
                        nameFilters: ["Fonts (*.ttf *.otf *.ttc *.woff *.woff2)"]
                        onAccepted: {
                            const url = selectedFile.toString()
                            if (url.startsWith("file:")) root.setStyle("interfaceFont", url)
                        }
                    }
                    RowLayout {
                        id: fontRow
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                        height: 42
                        spacing: 6
                        ValoraIcon { visible: fonts.width > 420; text: "font_download"; iconSize: 19; color: ValoraTheme.textMuted }
                        Text {
                            visible: fonts.width > 360
                            Layout.fillWidth: true
                            font.family: ValoraTheme.interfaceFont
                            text: qsTr("Interface font")
                            font.pixelSize: ValoraTheme.typeBody
                            color: ValoraTheme.text
                        }
                        ValoraSurface {
                            Layout.fillWidth: true
                            Layout.preferredWidth: Math.min(290, fonts.width * 0.45)
                            Layout.minimumWidth: 105
                            Layout.preferredHeight: 36
                            surfaceRadius: 9
                            idleColor: ValoraTheme.surfaceRaised
                            hovered: expandMouse.containsMouse
                            activeFocusOnTab: true
                            Keys.onReturnPressed: fonts.toggle()
                            Keys.onSpacePressed: fonts.toggle()
                            Accessible.name: qsTr("Interface font")
                            Accessible.role: Accessible.Button
                            Accessible.onPressAction: fonts.toggle()
                            Text {
                                anchors { fill: parent; leftMargin: 12; rightMargin: 32 }
                                text: ValoraTheme.localFont.status === FontLoader.Error ? qsTr("Font unavailable") : ValoraTheme.interfaceFont
                                font.family: ValoraTheme.interfaceFont
                                color: ValoraTheme.text
                                verticalAlignment: Text.AlignVCenter
                                elide: Text.ElideRight
                            }
                            ValoraIcon {
                                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                text: fonts.expanded ? "expand_less" : "expand_more"
                                iconSize: 18
                                color: ValoraTheme.accent
                            }
                            MouseArea {
                                id: expandMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: fonts.toggle()
                            }
                        }
                        ValoraIconButton {
                            icon: "folder_open"
                            Accessible.name: qsTr("Choose a font file")
                            onClicked: localFont.open()
                        }
                        ValoraIconButton {
                            icon: "restart_alt"
                            Accessible.name: qsTr("Reset font")
                            onClicked: root.setStyle("interfaceFont", "")
                        }
                    }
                    TextField {
                        id: filterField
                        visible: fonts.expanded
                        anchors { top: fontRow.bottom; left: parent.left; right: parent.right; margins: 10 }
                        height: 36
                        color: ValoraTheme.text
                        placeholderText: qsTr("Search fonts")
                        placeholderTextColor: ValoraTheme.textMuted
                        leftPadding: 12
                        background: Rectangle { radius: 8; color: ValoraTheme.surfaceDeep; border.color: ValoraTheme.borderStrong }
                        onTextChanged: fontGrid.positionViewAtBeginning()
                        Keys.onEscapePressed: fonts.toggle()
                        onAccepted: if (fonts.families.length) root.setStyle("interfaceFont", fonts.families[0])
                    }
                    GridView {
                        id: fontGrid
                        visible: fonts.expanded
                        anchors { left: parent.left; right: parent.right; top: filterField.bottom; bottom: parent.bottom; margins: 10 }
                        cellWidth: Math.floor(width / Math.max(1, Math.floor(width / 206)))
                        cellHeight: 64
                        clip: true
                        model: fonts.families
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: ScrollBar {}
                        Text {
                            anchors.centerIn: parent
                            visible: fontGrid.count === 0
                            text: qsTr("No results")
                            color: ValoraTheme.textMuted
                        }
                        delegate: Rectangle {
                            id: choice
                            required property string modelData
                            width: fontGrid.cellWidth - 6
                            height: fontGrid.cellHeight - 6
                            radius: 8
                            color: familyMouse.containsMouse ? ValoraTheme.surfaceHover : ValoraTheme.surfaceRaised
                            border.color: modelData === ValoraTheme.interfaceFont ? ValoraTheme.accent : "transparent"
                            Accessible.name: modelData
                            Accessible.role: Accessible.Button
                            Accessible.onPressAction: root.setStyle("interfaceFont", modelData)
                            Text {
                                x: 10; y: 7; width: parent.width - 20
                                font.pixelSize: 11
                                color: ValoraTheme.textMuted
                                text: choice.modelData
                                elide: Text.ElideRight
                            }
                            Text {
                                x: 10; y: 24; width: parent.width - 20
                                text: "Valora  ·  Аа Бб  0123"
                                font.family: choice.modelData
                                font.pixelSize: 17
                                color: ValoraTheme.text
                                elide: Text.ElideRight
                            }
                            MouseArea {
                                id: familyMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.setStyle("interfaceFont", choice.modelData)
                            }
                        }
                    }
                }
                ValoraCursorPicker {
                    id: cursorCard
                    visible: root.appearanceOnly
                    Layout.fillWidth: true
                }
                ValoraFishTheme {
                    id: fishCard
                    visible: root.appearanceOnly
                    Layout.fillWidth: true
                }
                StyleToggle {
                    visible: root.appearanceOnly
                    Layout.fillWidth: true
                    title: "Matugen"
                    detail: qsTr("Apply wallpaper colors to the entire shell")
                    checked: ValoraConfig.wallpaperAdaptiveTheme
                    onUserToggled: value => ValoraConfig.wallpaperAdaptiveTheme = value
                }

                StyleSlider { icon: "rounded_corner"; Layout.fillWidth: true; title: qsTr("Corner radius"); detail: qsTr("Global roundness without changing layout"); value: Number(root.styleValue("radiusScale", 1.0)); minimum: 0.7; maximum: 1.4; step: 0.05; multiplier: 100; suffix: "%"; onUserChanged: value => root.setStyle("radiusScale", value) }
                StyleSlider { icon: "motion_photos_on"; Layout.fillWidth: true; title: qsTr("Motion"); detail: qsTr("0 disables shared motion"); value: Number(root.styleValue("motionScale", 1.0)); minimum: 0.0; maximum: 1.4; step: 0.1; multiplier: 100; suffix: "%"; onUserChanged: value => root.setStyle("motionScale", value) }
            }

            ValoraShellColors {
                visible: root.appearanceOnly
                showEditorLink: true
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
            }

            GridLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                columns: root.width >= 980 ? 4 : root.width >= 690 ? 3 : 2
                columnSpacing: 10
                rowSpacing: 10

                Repeater {
                    model: root.themes

                    delegate: Rectangle {
                        id: themeCard

                        required property var modelData
                        required property int index
                        readonly property bool selected: ValoraConfig.themePreset === String(modelData.id)
                        readonly property bool hovered: themeMouse.containsMouse

                        Layout.fillWidth: true
                        Layout.preferredHeight: 76
                        radius: 14
                        color: modelData.surfaceRaised
                        border.width: selected ? 2 : 1
                        border.color: selected ? modelData.accent : hovered ? modelData.textMuted : modelData.border
                        clip: true

                        Behavior on border.color {
                            ColorAnimation { duration: ValoraMotion.micro }
                        }

                        Rectangle {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width: 3
                            height: themeCard.selected ? 42 : themeCard.hovered ? 24 : 10
                            radius: 2
                            color: themeCard.modelData.accent
                            opacity: themeCard.selected ? 1 : themeCard.hovered ? 0.52 : 0

                            Behavior on height {
                                NumberAnimation { duration: ValoraMotion.micro; easing.type: ValoraMotion.easeStandard }
                            }
                            Behavior on opacity { NumberAnimation { duration: ValoraMotion.micro } }
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 11
                            spacing: 8

                            Row {
                                spacing: 5
                                Repeater {
                                    model: [themeCard.modelData.accent, themeCard.modelData.accentSecondary, themeCard.modelData.accentBlue, themeCard.modelData.text, themeCard.modelData.textMuted]
                                    Rectangle {
                                        required property var modelData
                                        width: 10; height: 10; radius: 5
                                        color: modelData
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 7

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        font.family: ValoraTheme.interfaceFont
                                        Layout.fillWidth: true
                                        text: themeCard.modelData.name
                                        color: themeCard.modelData.text
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        font.family: ValoraTheme.interfaceFont
                                        Layout.fillWidth: true
                                        text: themeCard.modelData.tone
                                        color: themeCard.modelData.textMuted
                                        font.pixelSize: 8
                                        elide: Text.ElideRight
                                    }
                                }

                                ValoraIcon {
                                    visible: themeCard.selected
                                    text: "check_circle"
                                    iconSize: 17
                                    fill: 1
                                    symbolWeight: 560
                                    color: themeCard.modelData.accent
                                }
                            }
                        }

                        MouseArea {
                            id: themeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ValoraConfig.themePreset = String(themeCard.modelData.id)
                        }
                    }
                }
            }

            ValoraSurface {
                visible: !root.appearanceOnly
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.preferredHeight: accentBlock.implicitHeight + 26
                surfaceRadius: 14
                showSheen: false
                raised: false
                color: ValoraTheme.surfaceSubtle
                border.color: ValoraTheme.borderFaint

                ColumnLayout {
                    id: accentBlock
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        margins: 13
                    }
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            font.family: ValoraTheme.interfaceFont
                            text: qsTr("Accent color")
                            color: ValoraTheme.text
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            font.family: ValoraTheme.interfaceFont
                            text: qsTr("one accent across the whole shell")
                            color: ValoraTheme.textFaint
                            font.pixelSize: 9
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: root.width >= 800 ? 7 : 4
                        columnSpacing: 7
                        rowSpacing: 7

                        Repeater {
                            model: root.accents

                            delegate: ValoraSurface {
                                id: accentButton

                                required property var modelData
                                readonly property bool selected: String(root.styleValue("accentMode", "theme")) === String(modelData.id)

                                Layout.fillWidth: true
                                Layout.preferredHeight: 34
                                surfaceRadius: 10
                                showSheen: false
                                raised: false
                                active: selected
                                hovered: accentMouse.containsMouse
                                pressed: accentMouse.pressed
                                interactive: true
                                hoverScale: 1
                                pressedScale: 1

                                Row {
                                    anchors.centerIn: parent
                                    spacing: 7

                                    Rectangle {
                                        width: 11
                                        height: 11
                                        radius: 6
                                        anchors.verticalCenter: parent.verticalCenter
                                        color: root.accentColor(String(accentButton.modelData.id))
                                        border.width: 1
                                        border.color: ValoraTheme.borderStrong
                                    }

                                    Text {
                                        font.family: ValoraTheme.interfaceFont
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: accentButton.modelData.name
                                        color: accentButton.selected ? ValoraTheme.text : ValoraTheme.textMuted
                                        font.pixelSize: 9
                                        font.weight: accentButton.selected ? Font.DemiBold : Font.Normal
                                    }
                                }

                                MouseArea {
                                    id: accentMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.setStyle("accentMode", String(accentButton.modelData.id))
                                }
                            }
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: root.width >= 900 ? 12 : root.width >= 650 ? 8 : 6
                        columnSpacing: 7
                        rowSpacing: 7

                        Repeater {
                            model: root.palette

                            delegate: Rectangle {
                                id: swatch

                                required property var modelData
                                readonly property bool selected: String(root.styleValue("accentMode", "theme")) === "custom"
                                    && String(root.styleValue("customAccent", "#657987")).toLowerCase() === String(modelData).toLowerCase()

                                Layout.preferredWidth: 28
                                Layout.preferredHeight: 28
                                radius: 8
                                color: String(modelData)
                                border.width: selected ? 2 : 1
                                border.color: selected ? ValoraTheme.text : ValoraTheme.borderStrong
                                scale: swatchMouse.containsMouse && ValoraMotion.transformMotionEnabled ? 1.08 : 1

                                Behavior on scale {
                                    NumberAnimation { duration: ValoraMotion.micro; easing.type: ValoraMotion.easeStandard }
                                }

                                Rectangle {
                                    visible: swatch.selected
                                    anchors.centerIn: parent
                                    width: 7
                                    height: 7
                                    radius: 4
                                    color: ValoraTheme.dark ? "#101010" : "#f8f7f4"
                                    opacity: 0.78
                                }

                                MouseArea {
                                    id: swatchMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.applyCustomAccent(String(swatch.modelData))
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 9

                        Rectangle {
                            width: 32
                            height: 32
                            radius: 9
                            color: String(root.styleValue("customAccent", "#657987"))
                            border.width: 1
                            border.color: ValoraTheme.borderStrong
                        }

                        ValoraSurface {
                            Layout.preferredWidth: 156
                            Layout.preferredHeight: 34
                            surfaceRadius: 10
                            showSheen: false
                            raised: false
                            active: customHex.activeFocus
                            border.color: customHex.activeFocus ? ValoraTheme.accentBorder : ValoraTheme.borderFaint

                            TextInput {
                                id: customHex
                                anchors.fill: parent
                                anchors.leftMargin: 11
                                anchors.rightMargin: 11
                                verticalAlignment: TextInput.AlignVCenter
                                text: String(root.styleValue("customAccent", "#657987")).toUpperCase()
                                color: ValoraTheme.text
                                selectionColor: ValoraTheme.accentSoft
                                selectedTextColor: ValoraTheme.text
                                font.pixelSize: 9
                                maximumLength: 7
                                validator: RegularExpressionValidator { regularExpression: /^#[0-9A-Fa-f]{6}$/ }
                                onAccepted: root.applyCustomAccent(text)
                                onEditingFinished: root.applyCustomAccent(text)
                            }
                        }

                        Text {
                            font.family: ValoraTheme.interfaceFont
                            text: qsTr("Press Enter to apply any #RRGGBB color")
                            color: ValoraTheme.textFaint
                            font.pixelSize: 9
                        }

                        Item { Layout.fillWidth: true }
                    }

                    StyleToggle {
                        Layout.fillWidth: true
                        title: qsTr("Glass highlight")
                        detail: qsTr("Keep the subtle one-pixel sheen on shared surfaces")
                        checked: Boolean(root.styleValue("sheenEnabled", true))
                        onUserToggled: value => root.setStyle("sheenEnabled", value)
                    }
                }
            }

            SectionHeader {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                actionText: root.advancedOpen ? qsTr("Hide") : qsTr("More settings")
                onAction: root.advancedOpen = !root.advancedOpen
                title: qsTr("Advanced Surfaces")
                detail: qsTr("Tune individual shell surfaces while they continue inheriting the active theme and accent.")
            }

            GridLayout {
                visible: root.advancedOpen
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                columns: 1
                columnSpacing: 10
                rowSpacing: 2

                StyleSlider { icon: "border_style"; Layout.fillWidth: true; title: qsTr("Border strength"); detail: qsTr("Hairline contrast around cards and islands"); value: Number(root.styleValue("borderStrength", 1.0)); minimum: 0.45; maximum: 1.5; step: 0.05; multiplier: 100; suffix: "%"; onUserChanged: value => root.setStyle("borderStrength", value) }
                StyleSlider { icon: "density_medium"; Layout.fillWidth: true; title: qsTr("Interface density"); detail: qsTr("Compact or airy shared spacing"); value: Number(root.styleValue("densityScale", 1.0)); minimum: 0.82; maximum: 1.18; step: 0.03; multiplier: 100; suffix: "%"; onUserChanged: value => root.setStyle("densityScale", value) }
                StyleSlider { icon: "contrast"; Layout.fillWidth: true; title: qsTr("Selection emphasis"); detail: qsTr("Strength of active states and selection"); value: Number(root.styleValue("accentStrength", 1.0)); minimum: 0.45; maximum: 1.5; step: 0.05; multiplier: 100; suffix: "%"; onUserChanged: value => root.setStyle("accentStrength", value) }
                StyleSlider { icon: "dock_to_bottom"; Layout.fillWidth: true; title: qsTr("Dock hover lift"); detail: qsTr("How much dock items grow on hover"); value: Number(root.styleValue("dockHoverScale", 1.04)); minimum: 1.0; maximum: 1.12; step: 0.01; multiplier: 100; suffix: "%"; onUserChanged: value => root.setStyle("dockHoverScale", value) }
                StyleSlider { icon: "view_agenda"; Layout.fillWidth: true; title: qsTr("Context Island size"); detail: qsTr("Independent scale for the center island"); value: Number(root.styleValue("contextIslandScale", 1.0)); minimum: 0.8; maximum: 1.25; step: 0.05; multiplier: 100; suffix: "%"; onUserChanged: value => root.setStyle("contextIslandScale", value) }
                StyleSlider { icon: "notifications"; Layout.fillWidth: true; title: qsTr("Notification scale"); detail: qsTr("Overall notification card density"); value: Number(root.styleValue("notificationScale", 1.0)); minimum: 0.85; maximum: 1.15; step: 0.05; multiplier: 100; suffix: "%"; onUserChanged: value => root.setStyle("notificationScale", value) }
                StyleSlider { icon: "notes"; Layout.fillWidth: true; title: qsTr("Notification body lines"); detail: qsTr("Maximum body lines before text is elided"); value: Number(root.styleValue("notificationBodyLines", 4)); minimum: 1; maximum: 6; step: 1; multiplier: 1; suffix: ""; onUserChanged: value => root.setStyle("notificationBodyLines", Math.round(value)) }
            }

            ValoraSurface {
                visible: root.advancedOpen
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.preferredHeight: advancedToggles.implicitHeight + 24
                surfaceRadius: 14
                showSheen: false
                raised: false
                color: ValoraTheme.surfaceSubtle
                border.color: ValoraTheme.borderFaint

                ColumnLayout {
                    id: advancedToggles
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        margins: 12
                    }
                    spacing: 8

                    StyleToggle { Layout.fillWidth: true; title: qsTr("Context detail"); detail: qsTr("Show the second line inside Context Island"); checked: Boolean(root.styleValue("contextIslandDetail", true)); onUserToggled: value => root.setStyle("contextIslandDetail", value) }
                    StyleToggle { Layout.fillWidth: true; title: qsTr("Context indicators"); detail: qsTr("Show the three quiet state dots on the right"); checked: Boolean(root.styleValue("contextIslandIndicators", true)); onUserToggled: value => root.setStyle("contextIslandIndicators", value) }
                    StyleToggle { Layout.fillWidth: true; title: qsTr("Compact notifications"); detail: qsTr("Use tighter notification spacing and fewer actions"); checked: Boolean(root.styleValue("notificationCompact", false)); onUserToggled: value => root.setStyle("notificationCompact", value) }
                }
            }

            SectionHeader {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                title: qsTr("Window material")
                detail: ValoraPerformance.gameModeActive ? qsTr("Effects pause in game mode")
                    : GraphicsInfo.api === GraphicsInfo.Software || ValoraMotion.conserving
                        ? qsTr("Reduced effects on this device")
                        : qsTr("Uses the wallpaper on this display")
                actionText: qsTr("Reset")
                onAction: root.resetMaterial()
            }

            GridLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                columns: width < 565 ? 2 : 5
                columnSpacing: 6
                rowSpacing: 6
                Repeater {
                    model: [
                        { id: "off", label: qsTr("Solid"), icon: "layers" },
                        { id: "blur", label: qsTr("Blur"), icon: "blur_on" },
                        { id: "clear", label: qsTr("Liquid glass"), icon: "water_drop" },
                        { id: "satin", label: qsTr("Satin"), icon: "grain" },
                        { id: "prism", label: qsTr("Prism"), icon: "flare" }
                    ]
                    delegate: Button {
                        id: modeButton
                        required property var modelData
                        readonly property bool selected: root.material === modelData.id
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        Layout.preferredHeight: 68
                        Accessible.name: modelData.label
                        Accessible.checkable: true
                        Accessible.checked: selected
                        onClicked: root.chooseMaterial(modelData.id)
                        contentItem: ColumnLayout {
                            spacing: 3
                            ValoraIcon {
                                Layout.alignment: Qt.AlignHCenter
                                text: modeButton.modelData.icon
                                iconSize: 20
                                color: modeButton.selected ? ValoraTheme.onAccent : ValoraTheme.accent
                            }
                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: modeButton.modelData.label
                                color: modeButton.selected ? ValoraTheme.onAccent : ValoraTheme.text
                                font.family: ValoraTheme.interfaceFont
                                font.pixelSize: ValoraTheme.typeBody
                                elide: Text.ElideRight
                            }
                        }
                        background: Rectangle {
                            radius: ValoraTheme.radius
                            color: modeButton.selected ? ValoraTheme.accent
                                : modeButton.hovered ? ValoraTheme.surfaceHover : ValoraTheme.surfaceRaised
                            border.color: modeButton.visualFocus ? ValoraTheme.text : ValoraTheme.borderFaint
                            Behavior on color { enabled: ValoraMotion.panelMotionEnabled; ColorAnimation { duration: ValoraMotion.micro } }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                spacing: 4
                StyleSlider { icon: "opacity"; Layout.fillWidth: true; title: qsTr("Glass opacity"); detail: qsTr("How solid the frosted surfaces feel"); value: Number(root.styleValue("glassOpacity", 1.0)); minimum: 0.55; maximum: 1.0; step: 0.05; multiplier: 100; suffix: "%"; onUserChanged: value => root.setStyle("glassOpacity", value) }
                StyleSlider {
                    Layout.fillWidth: true
                    visible: ValoraConfig.style.frostedWallpaper
                    icon: "blur_on"
                    title: qsTr("Blur strength")
                    detail: qsTr("Soften wallpaper details")
                    value: Number(root.styleValue("glassBlur", 0.56))
                    minimum: 0; maximum: 1; step: 0.02
                    multiplier: 100; suffix: "%"
                    onUserChanged: value => root.setStyle("glassBlur", value)
                }
                StyleSlider {
                    Layout.fillWidth: true
                    visible: ValoraConfig.style.frostedWallpaper
                    icon: "contrast"
                    title: qsTr("Tint")
                    detail: qsTr("Control contrast behind text")
                    value: Number(root.styleValue("glassTint", 0.44))
                    minimum: 0.2; maximum: 0.88; step: 0.02
                    multiplier: 100; suffix: "%"
                    onUserChanged: value => root.setStyle("glassTint", value)
                }
                StyleSlider {
                    Layout.fillWidth: true
                    visible: ValoraConfig.style.liquidGlass && ValoraConfig.style.frostedWallpaper
                    icon: "waves"
                    title: qsTr("Refraction")
                    detail: qsTr("Bend the background near the edges")
                    value: Number(root.styleValue("glassDepth", 0.64))
                    minimum: 0; maximum: 1; step: 0.02
                    multiplier: 100; suffix: "%"
                    onUserChanged: value => root.setStyle("glassDepth", value)
                }
                StyleSlider {
                    Layout.fillWidth: true
                    visible: ValoraConfig.style.liquidGlass && ValoraConfig.style.frostedWallpaper
                    icon: "flare"
                    title: qsTr("Highlights")
                    detail: qsTr("Adjust the light along the rim")
                    value: Number(root.styleValue("glassGloss", 0.7))
                    minimum: 0; maximum: 1; step: 0.02
                    multiplier: 100; suffix: "%"
                    onUserChanged: value => root.setStyle("glassGloss", value)
                }
            }

            ValoraThemePresetManager {
                visible: !root.appearanceOnly
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
            }

            Text {
                font.family: ValoraTheme.interfaceFont
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.bottomMargin: 16
                text: qsTr("Appearance, geometry and motion settings are saved in ~/.config/valora/native.json.")
                color: ValoraTheme.textFaint
                font.pixelSize: 9
                wrapMode: Text.WordWrap
            }
        }
    }

    component SectionHeader: RowLayout {
        id: header

        required property string title
        required property string detail
        property string actionText: ""
        signal action()

        spacing: 10

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                font.family: ValoraTheme.interfaceFont
                text: header.title
                color: ValoraTheme.text
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }

            Text {
                font.family: ValoraTheme.interfaceFont
                Layout.fillWidth: true
                text: header.detail
                color: ValoraTheme.textMuted
                font.pixelSize: 9
                lineHeight: 1.15
                wrapMode: Text.WordWrap
            }
        }

        ValoraSurface {
            id: actionButton

            visible: header.actionText !== ""
            implicitWidth: actionLabel.implicitWidth + 22
            implicitHeight: 34
            surfaceRadius: 10
            showSheen: false
            raised: false
            transparentIdle: true
            hovered: actionMouse.containsMouse
            pressed: actionMouse.pressed
            interactive: true
            hoverScale: 1
            pressedScale: 1
            border.color: actionButton.hovered ? ValoraTheme.borderStrong : ValoraTheme.borderFaint

            Text {
                font.family: ValoraTheme.interfaceFont
                id: actionLabel
                anchors.centerIn: parent
                text: header.actionText
                color: actionButton.hovered ? ValoraTheme.text : ValoraTheme.textMuted
                font.pixelSize: 9
                font.weight: Font.DemiBold
            }

            MouseArea {
                id: actionMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: header.action()
            }
        }
    }

    component StyleToggle: ValoraSurface {
        id: toggle

        required property string title
        required property string detail
        property bool checked: false
        signal userToggled(bool value)

        Layout.preferredHeight: 54
        surfaceRadius: 11
        raised: false
        showSheen: false
        border.color: ValoraTheme.borderFaint

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 11
            spacing: 10

            Rectangle {
                Layout.preferredWidth: 3
                Layout.preferredHeight: toggle.checked ? 22 : 10
                radius: 2
                color: ValoraTheme.accent
                opacity: toggle.checked ? 0.9 : 0.16

                Behavior on Layout.preferredHeight {
                    NumberAnimation { duration: ValoraMotion.micro; easing.type: ValoraMotion.easeStandard }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    font.family: ValoraTheme.interfaceFont
                    Layout.fillWidth: true
                    text: toggle.title
                    color: ValoraTheme.text
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    font.family: ValoraTheme.interfaceFont
                    Layout.fillWidth: true
                    text: toggle.detail
                    color: ValoraTheme.textMuted
                    font.pixelSize: 8
                    elide: Text.ElideRight
                }
            }

            ValoraSwitch {
                checked: toggle.checked
                onToggled: value => toggle.userToggled(value)
            }
        }
    }

    component StyleSlider: ValoraSurface {
        id: control

        required property string title
        required property string detail
        property real value: 0
        property real minimum: 0
        property real maximum: 1
        property real step: 0.05
        property real multiplier: 1
        property string suffix: ""
        signal userChanged(real nextValue)

        readonly property string shownValue: String(Math.round(value * multiplier)) + suffix

        required property string icon
        readonly property bool narrow: root.width < 580
        Layout.preferredHeight: narrow ? 88 : 62
        surfaceRadius: ValoraTheme.radiusSmall
        showSheen: false
        showInnerRim: false
        idleColor: ValoraTheme.surfaceSubtle
        idleBorderColor: "transparent"
        hovered: studioSlider.hovered || studioSlider.activeFocus

        GridLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            anchors.topMargin: 8
            anchors.bottomMargin: 8
            columns: control.narrow ? 3 : 4
            columnSpacing: 12
            rowSpacing: 2
            ValoraIcon {
                text: control.icon
                iconSize: 19
                color: control.hovered ? ValoraTheme.accent : ValoraTheme.textMuted
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 2
                Text {
                    font.family: ValoraTheme.interfaceFont
                    Layout.fillWidth: true
                    text: control.title
                    font.pixelSize: ValoraTheme.typeBody
                    font.weight: Font.DemiBold
                    color: ValoraTheme.text
                    elide: Text.ElideRight
                }
                Text {
                    font.family: ValoraTheme.interfaceFont
                    Layout.fillWidth: true
                    text: control.detail
                    font.pixelSize: ValoraTheme.typeLabel
                    color: ValoraTheme.textMuted
                    maximumLineCount: 2
                    wrapMode: Text.WordWrap
                    elide: Text.ElideRight
                }
            }
            Text {
                font.family: ValoraTheme.interfaceFont
                Layout.minimumWidth: 46
                horizontalAlignment: Text.AlignRight
                text: control.shownValue
                color: ValoraTheme.accent
                font.pixelSize: ValoraTheme.typeBody
                font.weight: Font.DemiBold
            }
            ValoraSlider {
                id: studioSlider
                Layout.columnSpan: control.narrow ? 3 : 1
                Layout.fillWidth: control.narrow
                Layout.preferredWidth: control.narrow ? 1 : Math.min(290, root.width * 0.30)
                Layout.preferredHeight: 26
                Accessible.name: control.title
                trackHeight: 7
                from: control.minimum
                to: control.maximum
                value: control.value
                stepSize: control.step
                onMoved: nextValue => control.userChanged(Number(nextValue.toFixed(3)))
            }
        }
    }
}
