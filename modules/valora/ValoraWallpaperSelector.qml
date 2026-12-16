pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.valora.config
import qs.modules.valora.services

Scope {
    id: root

    readonly property var focusedScreen: Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]
    readonly property string homePath: ValoraPaths.home
    readonly property string picturesPath: ValoraPaths.pictures
    readonly property string wallpapersPath: root.picturesPath.length > 0
        ? root.picturesPath + "/Wallpapers"
        : ""
    property string pendingPath: ""
    property string targetScreenName: ""
    property bool studioExpanded: false

    Timer {
        interval: 180
        running: ValoraState.wallpaperSelectorOpen && ValoraConfig.wallpaperPickerStyle === "grid"
            && ValoraWallpapers.videosOnly && !ValoraWallpapers.useSamples
            && ValoraWallpapers.folderModel.count > 0
            && !ValoraWallpapers.generatedVideoPosterUrl(String(ValoraWallpapers.folderModel.get(0, "filePath"))).length
        onTriggered: {
            if (!ValoraWallpapers.thumbnailGenerationRunning)
                ValoraWallpapers.generateThumbnail("x-large")
        }
    }

    function isVideo(path: string): bool {
        return ValoraWallpapers.isVideo(path)
    }

    function appliedPath(): string {
        return ValoraState.wallpaperSelectorTarget === "lockWall"
            ? ValoraConfig.lockWallpaperPath
            : ValoraConfig.wallpaperPathForScreen(root.targetScreenName)
    }

    function resetPending(): void {
        root.pendingPath = root.appliedPath()
    }

    function close(): void {
        ValoraWallpapers.stopPreview()
        ValoraState.setPrimaryOpen("wallpaper", false)
    }

    function toggle(): void {
        ValoraState.togglePrimary("wallpaper")
    }

    function selectPath(path: string, isDirectory: bool): void {
        if (!path || path.length === 0)
            return
        if (isDirectory) {
            ValoraWallpapers.setDirectory(path)
            return
        }

        root.pendingPath = path
        if (ValoraConfig.wallpaperPreview)
            ValoraWallpapers.startPreview(path, root.targetScreenName)
    }

    function previewPending(): void {
        if (root.pendingPath.length > 0)
            ValoraWallpapers.startPreview(root.pendingPath, root.targetScreenName)
    }

    function applyPending(): void {
        const path = root.pendingPath
        if (!path || path.length === 0)
            return

        ValoraWallpapers.stopPreview()
        if (ValoraState.wallpaperSelectorTarget === "lockWall") {
            ValoraWallpapers.select(path, true, finalPath => {
                ValoraConfig.lockWallpaperPath = finalPath
                ValoraState.wallpaperSelectorTarget = "wallpaper"
                root.close()
            })
        } else {
            // Keep the selector open until the file probe has validated the
            // chosen path; a bad selection must not close the UI.
            ValoraWallpapers.select(path, true, finalPath => {
                // "All monitors" is deliberate: remove per-output overrides
                // only for this explicit Apply, never for auto-rotation.
                if (!root.targetScreenName.length)
                    ValoraConfig.wallpaperMonitors = ({})
                ValoraWallpapers.apply(finalPath, true, root.targetScreenName)
                root.close()
            })
        }
    }

    Loader {
        active: ValoraState.wallpaperSelectorOpen

        sourceComponent: PanelWindow {
            id: panelWindow

            screen: root.focusedScreen
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0
            WlrLayershell.namespace: "quickshell:valora-wallpaper-selector"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Component.onCompleted: {
                ValoraWallpapers.load()
                root.studioExpanded = false
                ValoraWallpapers.searchQuery = ""
                ValoraWallpapers.videosOnly = root.isVideo(root.appliedPath()) && ValoraState.wallpaperSelectorTarget !== "lockWall"
                root.resetPending()
                ValoraFocusGrab.addDismissable(panelWindow)
                selector.entered = false
                Qt.callLater(() => selector.entered = true)
            }
            Component.onDestruction: {
                ValoraWallpapers.stopPreview()
                ValoraWallpapers.videosOnly = false
                ValoraFocusGrab.removeDismissable(panelWindow)
            }

            Connections {
                target: ValoraFocusGrab
                function onDismissed(): void { root.close() }
            }

            Rectangle {
                anchors.fill: parent
                // Let the actual wallpaper show around the selector instead
                // of covering the desktop in an opaque full-screen scrim.
                color: "transparent"

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.close()
                }
            }

            ValoraSurface {
                id: selector
                property bool entered: false
                readonly property bool cinematicMode: ValoraConfig.wallpaperPickerStyle !== "grid"

                width: Math.max(1, Math.min(parent.width - 32, cinematicMode ? 1400 : 1040))
                height: Math.max(1, Math.min(parent.height - 48, cinematicMode ? 790 : 720))
                anchors.centerIn: parent
                surfaceRadius: ValoraTheme.radiusHero
                raised: false
                showSheen: false
                showInnerRim: false
                transparentIdle: true
                idleColor: "transparent"
                idleBorderColor: "transparent"
                clip: true
                opacity: entered ? 1 : 0

                Behavior on opacity {
                    NumberAnimation { duration: ValoraMotion.standard; easing.type: ValoraMotion.easeStandard }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                }

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        root.close()
                        event.accepted = true
                    } else if ((event.modifiers & Qt.AltModifier) && event.key === Qt.Key_Up) {
                        ValoraWallpapers.navigateUp()
                        event.accepted = true
                    } else if ((event.modifiers & Qt.AltModifier) && event.key === Qt.Key_Left) {
                        ValoraWallpapers.navigateBack()
                        event.accepted = true
                    } else if ((event.modifiers & Qt.AltModifier) && event.key === Qt.Key_Right) {
                        ValoraWallpapers.navigateForward()
                        event.accepted = true
                    } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_F) {
                        searchField.forceActiveFocus()
                        event.accepted = true
                    } else if (selector.cinematicMode && event.key === Qt.Key_Left) {
                        if (cinemaLoader.item)
                            cinemaLoader.item.step(-1)
                        event.accepted = true
                    } else if (selector.cinematicMode && event.key === Qt.Key_Right) {
                        if (cinemaLoader.item)
                            cinemaLoader.item.step(1)
                        event.accepted = true
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        root.applyPending()
                        event.accepted = true
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 0

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 68

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: ValoraTheme.panelPadding + ValoraTheme.spacingTiny
                            anchors.rightMargin: ValoraTheme.panelPadding
                            spacing: ValoraTheme.spacing + 2

                            Item { Layout.fillWidth: true }
                            ValoraSurface {
                                Layout.preferredWidth: Math.min(330, selector.width * 0.32)
                                Layout.preferredHeight: 36
                                surfaceRadius: ValoraTheme.radiusLarge
                                active: searchField.activeFocus
                                showSheen: false
                                showInnerRim: false
                                idleColor: Qt.rgba(ValoraTheme.background.r,
                                    ValoraTheme.background.g, ValoraTheme.background.b,
                                    ValoraTheme.dark ? 0.42 : 0.68)
                                activeColor: Qt.rgba(ValoraTheme.background.r,
                                    ValoraTheme.background.g, ValoraTheme.background.b,
                                    ValoraTheme.dark ? 0.65 : 0.84)
                                idleBorderColor: ValoraTheme.borderFaint
                                activeBorderColor: ValoraTheme.accentBorder

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: ValoraTheme.spacing + 1
                                    anchors.rightMargin: ValoraTheme.spacing + 1
                                    spacing: ValoraTheme.spacingSmall + 1

                                    ValoraIcon {
                                        text: "search"
                                        iconSize: 15
                                        fill: searchField.activeFocus ? 1 : 0
                                        color: searchField.activeFocus
                                            ? ValoraTheme.accent
                                            : ValoraTheme.textMuted
                                    }

                                    TextField {
                                        id: searchField
                                        Layout.fillWidth: true
                                        background: null
                                        color: ValoraTheme.text
                                        placeholderText: qsTr("Search wallpapers")
                                        placeholderTextColor: ValoraTheme.textFaint
                                        font.pixelSize: ValoraTheme.typeMicro
                                        selectByMouse: true
                                        onTextChanged: ValoraWallpapers.searchQuery = text
                                    }
                                }
                            }

                            FooterButton {
                                visible: ValoraState.wallpaperSelectorTarget !== "lockWall"
                                icon: ValoraWallpapers.videosOnly ? "image" : "movie"
                                label: ValoraWallpapers.videosOnly ? qsTr("Images") : qsTr("Videos")
                                accent: ValoraWallpapers.videosOnly
                                onTriggered: {
                                    ValoraWallpapers.stopPreview()
                                    root.pendingPath = ""
                                    searchField.clear()
                                    ValoraWallpapers.videosOnly = !ValoraWallpapers.videosOnly
                                }
                            }
                            NavButton {
                                icon: "tune"
                                Accessible.name: qsTr("Studio")
                                onTriggered: root.studioExpanded = !root.studioExpanded
                            }
                            NavButton {
                                icon: selector.cinematicMode ? "grid_view" : "view_carousel"
                                Accessible.name: qsTr("Wallpaper picker")
                                onTriggered: ValoraConfig.wallpaperPickerStyle = ValoraConfig.wallpaperPickerStyle === "classic"
                                    ? "grid" : ValoraConfig.wallpaperPickerStyle === "grid" ? "gallery" : "classic"
                            }
                            NavButton {
                                icon: "casino"
                                visible: !ValoraWallpapers.videosOnly
                                onTriggered: {
                                    ValoraWallpapers.stopPreview()
                                    ValoraWallpapers.randomFromCurrentFolder()
                                    root.close()
                                }
                            }

                            NavButton {
                                icon: "close"
                                onTriggered: root.close()
                            }
                            Item { Layout.fillWidth: true }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: ValoraTheme.borderFaint
                    }

                    // Saved folders, quick favorites, source and timing controls
                    // share the normal wallpaper picker instead of creating a
                    // second wallpaper manager or an always-active overlay.
                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: root.studioExpanded
                        spacing: 6
                        Layout.leftMargin: 14
                        Layout.rightMargin: 14

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            StudioChip {
                                glyph: ValoraWallpapers.isFavorite(root.pendingPath) ? "star" : "star_border"
                                title: qsTr("Favorite")
                                enabled: root.pendingPath.startsWith("/")
                                onTriggered: ValoraWallpapers.toggleFavorite(root.pendingPath)
                            }
                            StudioChip {
                                glyph: "create_new_folder"
                                title: qsTr("Save collection")
                                onTriggered: ValoraWallpapers.saveCurrentCollection()
                            }

                            Text {
                                text: qsTr("Monitor")
                                color: ValoraTheme.textMuted
                                font.pixelSize: ValoraTheme.typeCaption
                            }
                            ComboBox {
                                id: targetMonitorChoice
                                Layout.preferredWidth: 150
                                Layout.preferredHeight: 30
                                enabled: ValoraState.wallpaperSelectorTarget !== "lockWall"
                                model: [qsTr("All monitors")].concat(
                                    Quickshell.screens.map(screen => String(screen.name)))
                                currentIndex: Math.max(0, model.indexOf(root.targetScreenName.length
                                    ? root.targetScreenName : qsTr("All monitors")))
                                onActivated: index => {
                                    root.targetScreenName = index > 0
                                        ? String(Quickshell.screens[index - 1]?.name ?? "") : ""
                                    ValoraWallpapers.stopPreview()
                                    root.resetPending()
                                }
                            }

                            Text {
                                text: qsTr("Auto")
                                color: ValoraTheme.textMuted
                                font.pixelSize: ValoraTheme.typeCaption
                            }
                            ComboBox {
                                Layout.preferredWidth: 112
                                Layout.preferredHeight: 30
                                model: [qsTr("Off"), qsTr("5 min"), qsTr("15 min"), qsTr("1 hour")]
                                currentIndex: ValoraConfig.wallpaperChangeInterval === 300000 ? 1
                                    : ValoraConfig.wallpaperChangeInterval === 900000 ? 2
                                    : ValoraConfig.wallpaperChangeInterval === 3600000 ? 3 : 0
                                onActivated: index => {
                                    const intervals = [0, 300000, 900000, 3600000]
                                    ValoraConfig.wallpaperChangeInterval = intervals[index]
                                }
                            }
                            ComboBox {
                                Layout.preferredWidth: 125
                                Layout.preferredHeight: 30
                                model: [qsTr("Folder"), qsTr("Favorites")]
                                currentIndex: ValoraConfig.wallpaperAutoSource === "favorites" ? 1 : 0
                                onActivated: index => ValoraConfig.wallpaperAutoSource =
                                    index === 1 ? "favorites" : "folder"
                            }
                            Item { Layout.fillWidth: true }
                        }

                        Flickable {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 36
                            contentWidth: shortcuts.implicitWidth
                            contentHeight: height
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds

                            Row {
                                id: shortcuts
                                spacing: 6
                                height: parent.height

                                Repeater {
                                    model: ValoraConfig.wallpaperCollections
                                    delegate: StudioChip {
                                        required property var modelData
                                        glyph: "folder"
                                        title: modelData.name
                                        onTriggered: ValoraWallpapers.setDirectory(modelData.path)
                                        onRemoveRequested: ValoraWallpapers.removeCollection(modelData.path)
                                    }
                                }
                                Repeater {
                                    model: ValoraConfig.wallpaperFavorites
                                    delegate: StudioChip {
                                        required property string modelData
                                        glyph: "star"
                                        title: modelData.split("/").pop()
                                        onTriggered: root.selectPath(modelData, false)
                                        onRemoveRequested: ValoraWallpapers.toggleFavorite(modelData)
                                    }
                                }
                                Text {
                                    visible: ValoraConfig.wallpaperCollections.length === 0
                                        && ValoraConfig.wallpaperFavorites.length === 0
                                    text: qsTr("Star an image or save a folder to build your library")
                                    color: ValoraTheme.textFaint
                                    font.pixelSize: ValoraTheme.typeCaption
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 0

                        ValoraSurface {
                            visible: !selector.cinematicMode && root.studioExpanded
                            Layout.preferredWidth: visible ? 176 : 0
                            Layout.fillHeight: true
                            surfaceRadius: 0
                            raised: false
                            showSheen: false
                            showInnerRim: false
                            idleColor: Qt.rgba(ValoraTheme.background.r,
                                ValoraTheme.background.g, ValoraTheme.background.b,
                                ValoraTheme.dark ? 0.34 : 0.64)
                            idleBorderColor: "transparent"
                            border.width: 0

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: ValoraTheme.panelPadding
                                spacing: ValoraTheme.spacingSmall

                                Text {
                                    Layout.leftMargin: ValoraTheme.spacingSmall + 2
                                    text: qsTr("Wallpapers")
                                    color: ValoraTheme.text
                                    font.pixelSize: ValoraTheme.typeTitle
                                    font.weight: Font.DemiBold
                                    font.letterSpacing: 0.8
                                }

                                LibraryButton {
                                    icon: "image"
                                    label: qsTr("Pictures")
                                    selected: root.picturesPath.length > 0
                                        && ValoraWallpapers.effectiveDirectory === root.picturesPath
                                    onTriggered: {
                                        if (root.picturesPath.length > 0)
                                            ValoraWallpapers.setDirectory(root.picturesPath)
                                    }
                                }

                                LibraryButton {
                                    icon: "wallpaper"
                                    label: qsTr("Wallpapers")
                                    selected: root.wallpapersPath.length > 0
                                        && ValoraWallpapers.effectiveDirectory === root.wallpapersPath
                                    onTriggered: {
                                        if (root.wallpapersPath.length > 0)
                                            ValoraWallpapers.setDirectory(root.wallpapersPath)
                                    }
                                }

                                LibraryButton {
                                    icon: "home"
                                    label: qsTr("Home")
                                    selected: root.homePath.length > 0
                                        && ValoraWallpapers.effectiveDirectory === root.homePath
                                    onTriggered: {
                                        if (root.homePath.length > 0)
                                            ValoraWallpapers.setDirectory(root.homePath)
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 1
                                    Layout.topMargin: ValoraTheme.spacingTiny
                                    Layout.bottomMargin: ValoraTheme.spacingTiny
                                    color: ValoraTheme.borderFaint
                                }

                                LibraryButton {
                                    icon: "arrow_upward"
                                    label: qsTr("Parent folder")
                                    onTriggered: ValoraWallpapers.navigateUp()
                                }

                                LibraryButton {
                                    icon: "folder_open"
                                    label: qsTr("Browse")
                                    onTriggered: ValoraWallpapers.openFallbackPicker(true, ValoraWallpapers.effectiveDirectory)
                                }

                                Item { Layout.fillHeight: true }

                                Text {
                                    Layout.fillWidth: true
                                    Layout.leftMargin: ValoraTheme.spacingSmall + 2
                                    text: qsTr("%1 items").arg(ValoraWallpapers.folderModel.count)
                                    color: ValoraTheme.textFaint
                                    font.pixelSize: ValoraTheme.typeTiny
                                }
                            }
                        }

                        Rectangle {
                            visible: !selector.cinematicMode && root.studioExpanded
                            Layout.fillHeight: true
                            Layout.preferredWidth: visible ? 1 : 0
                            color: ValoraTheme.borderFaint
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.leftMargin: ValoraTheme.panelPadding + 1
                            Layout.rightMargin: ValoraTheme.panelPadding + 1
                            Layout.topMargin: ValoraTheme.spacing + 2
                            Layout.bottomMargin: ValoraTheme.spacing + 2
                            spacing: ValoraTheme.spacing

                            RowLayout {
                                Layout.fillWidth: true
                                visible: root.studioExpanded || ValoraWallpapers.effectiveDirectory !== ValoraWallpapers.defaultFolderPath
                                Layout.preferredHeight: 34
                                spacing: ValoraTheme.spacingSmall

                                NavButton { icon: "arrow_back"; onTriggered: ValoraWallpapers.navigateBack() }
                                NavButton { icon: "arrow_forward"; onTriggered: ValoraWallpapers.navigateForward() }

                                Text {
                                    Layout.fillWidth: true
                                    text: ValoraWallpapers.effectiveDirectory
                                    color: ValoraTheme.textFaint
                                    font.pixelSize: ValoraTheme.typeTiny
                                    elide: Text.ElideMiddle
                                }

                                ValoraSurface {
                                    implicitWidth: countText.implicitWidth + ValoraTheme.spacingLarge
                                    implicitHeight: 24
                                    surfaceRadius: ValoraTheme.radiusSmall
                                    transparentIdle: true
                                    showSheen: false
                                    showInnerRim: false

                                    Text {
                                        id: countText
                                        anchors.centerIn: parent
                                        text: qsTr("%1 items").arg(ValoraWallpapers.folderModel.count)
                                        color: ValoraTheme.textFaint
                                        font.pixelSize: ValoraTheme.typeTiny
                                    }
                                }
                            }

                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                // A URL loader prevents a faulty optional carousel
                                // from breaking startup of the existing grid.
                                Loader {
                                    id: cinemaLoader
                                    anchors.fill: parent
                                    active: selector.cinematicMode
                                    visible: selector.cinematicMode
                                    // The URL is constant. Toggling active only
                                    // creates/destroys the item; deriving source
                                    // from active creates an unnecessary cycle.
                                    source: Qt.resolvedUrl("ValoraWallpaperCinema.qml")
                                    // The model may select its first item before
                                    // Connections attaches to the new Loader item.
                                    onLoaded: {
                                        // Pass the real Qt model explicitly at creation
                                        // time. Relying on later Binding evaluation may
                                        // leave the ListView without delegates.
                                        if (item) {
                                            item.folderModel = ValoraWallpapers.folderModel
                                            item.width = cinemaLoader.width
                                            item.height = cinemaLoader.height
                                        }
                                        Qt.callLater(() => {
                                            if (selector.cinematicMode && cinemaLoader.item)
                                                cinemaLoader.item.focusCurrent()
                                        })
                                        cinemaHealthCheck.restart()
                                    }
                                    onStatusChanged: {
                                        if (status === Loader.Error && selector.cinematicMode) {
                                            console.warn("[Valora] Cinematic gallery unavailable, restoring grid")
                                            // Changing active synchronously from its own
                                            // statusChanged notification triggers a
                                            // re-entrant binding loop on this Qt version.
                                            Qt.callLater(() => {
                                                if (selector.cinematicMode
                                                        && cinemaLoader.status === Loader.Error)
                                                    ValoraConfig.wallpaperPickerStyle = "grid"
                                            })
                                        }
                                    }
                                }

                                // A QML type can report Loader.Ready while a
                                // ListView failed to create delegates (for
                                // example, incorrect required model roles).
                                // Never strand the user in an empty gallery.
                                Timer {
                                    id: cinemaHealthCheck
                                    interval: 1200
                                    repeat: false
                                    onTriggered: {
                                        const gallery = cinemaLoader.item
                                        if (selector.cinematicMode && gallery
                                                && ValoraWallpapers.folderModel.count > 0
                                                && (!gallery.hasCurrentCard || gallery.width < 2 || gallery.height < 2)) {
                                            console.warn("[Valora] Cinematic cards are unavailable; reverting to Grid")
                                            ValoraConfig.wallpaperPickerStyle = "grid"
                                        }
                                    }
                                }

                                Binding {
                                    target: cinemaLoader.item
                                    property: "folderModel"
                                    value: ValoraWallpapers.folderModel
                                    when: cinemaLoader.item !== null
                                }
                                // Force real viewport dimensions even if a
                                // dynamically instantiated root Item has no
                                // implicit size. A zero-size carousel produces
                                // the exact blank picker shown in the report.
                                Binding {
                                    target: cinemaLoader.item
                                    property: "width"
                                    value: cinemaLoader.width
                                    when: cinemaLoader.item !== null
                                }
                                Binding {
                                    target: cinemaLoader.item
                                    property: "height"
                                    value: cinemaLoader.height
                                    when: cinemaLoader.item !== null
                                }
                                Binding {
                                    target: cinemaLoader.item
                                    property: "selectedPath"
                                    value: root.pendingPath
                                    when: cinemaLoader.item !== null
                                }
                                Binding {
                                    target: cinemaLoader.item
                                    property: "appliedPath"
                                    value: root.appliedPath()
                                    when: cinemaLoader.item !== null
                                }
                                Binding {
                                    target: cinemaLoader.item
                                    property: "animateMotion"
                                    value: ValoraMotion.transformMotionEnabled && !ValoraPerformance.gameModeActive
                                    when: cinemaLoader.item !== null
                                }
                                Connections {
                                    target: cinemaLoader.item
                                    ignoreUnknownSignals: true
                                    function onEntryChosen(path: string, directory: bool): void {
                                        root.selectPath(path, directory)
                                    }
                                    // Browsing updates the pending selection immediately,
                                    // but live wallpaper decoding happens only after the
                                    // cinematic debounce (or an explicit click).
                                    function onEntryHighlighted(path: string): void {
                                        if (path.length > 0)
                                            root.pendingPath = path
                                    }
                                    function onPreviewRequested(path: string): void {
                                        if (ValoraConfig.wallpaperPreview
                                                && ValoraState.wallpaperSelectorOpen
                                                && root.pendingPath === path)
                                            ValoraWallpapers.startPreview(path, root.targetScreenName)
                                    }
                                    function onApplyRequested(): void {
                                        root.applyPending()
                                    }
                                }

                                GridView {
                                    id: gallery
                                    anchors.fill: parent
                                    clip: true
                                    visible: !selector.cinematicMode
                                    model: selector.cinematicMode ? null : ValoraWallpapers.folderModel
                                    boundsBehavior: Flickable.StopAtBounds
                                    cellWidth: width / Math.max(1, width >= 650 ? 3 : 2)
                                    cellHeight: Math.max(158, Math.min(198, cellWidth * 0.69))

                                    ScrollBar.vertical: ScrollBar {
                                        id: galleryScroll
                                        policy: ScrollBar.AsNeeded
                                        width: 6
                                        background: Item {}
                                        contentItem: Rectangle {
                                            implicitWidth: 4
                                            radius: 2
                                            color: galleryScroll.pressed
                                                ? ValoraTheme.accent
                                                : ValoraTheme.borderStrong
                                            opacity: galleryScroll.active ? 0.78 : 0.26
                                        }
                                    }

                                    delegate: Item {
                                        id: cell
                                        required property var modelData
                                        required property int index

                                        width: gallery.cellWidth
                                        height: gallery.cellHeight
                                        readonly property bool isDirectory: modelData.fileIsDir ?? false
                                        readonly property string filePath: modelData.filePath ?? ""
                                        readonly property string fileName: modelData.fileName ?? filePath.split("/").pop()
                                        readonly property bool video: root.isVideo(filePath)
                                        readonly property bool selected: !isDirectory && filePath === root.pendingPath
                                        readonly property bool applied: !isDirectory && filePath === root.appliedPath()

                                        ValoraSurface {
                                            id: card
                                            anchors.fill: parent
                                            anchors.margins: ValoraTheme.spacingSmall - 1
                                            surfaceRadius: ValoraTheme.radiusLarge
                                            active: cell.selected
                                            hovered: cellMouse.containsMouse
                                            pressed: cellMouse.pressed
                                            interactive: true
                                            raised: false
                                            showSheen: false
                                            showInnerRim: cell.selected
                                            hoverScale: 1
                                            pressedScale: 1
                                            idleBorderColor: ValoraTheme.borderFaint
                                            hoverBorderColor: ValoraTheme.borderStrong
                                            pressedBorderColor: ValoraTheme.borderStrong
                                            activeBorderColor: ValoraTheme.accentBorder
                                            clip: true

                                            Image {
                                                anchors.fill: parent
                                                visible: !cell.isDirectory && !cell.video
                                                source: !cell.isDirectory && !cell.video && cell.filePath.length > 0
                                                    ? ValoraPaths.fileUrl(cell.filePath)
                                                    : ""
                                                fillMode: Image.PreserveAspectCrop
                                                asynchronous: true
                                                cache: false
                                            }

                                            Image {
                                                id: gridPoster
                                                anchors.fill: parent
                                                visible: cell.video
                                                source: cell.video ? ValoraWallpapers.generatedVideoPosterUrl(cell.filePath) : ""
                                                fillMode: Image.PreserveAspectCrop
                                                asynchronous: true
                                            }

                                            Rectangle {
                                                anchors.fill: parent
                                                visible: cell.video && gridPoster.status !== Image.Ready
                                                color: ValoraTheme.surfaceDeep

                                                Column {
                                                    anchors.centerIn: parent
                                                    spacing: ValoraTheme.spacingSmall

                                                    ValoraIcon {
                                                        anchors.horizontalCenter: parent.horizontalCenter
                                                        text: "movie"
                                                        iconSize: 28
                                                        color: cellMouse.containsMouse
                                                            ? ValoraTheme.accent
                                                            : ValoraTheme.textMuted
                                                    }

                                                    Text {
                                                        width: Math.min(190, card.width - 26)
                                                        text: cell.fileName
                                                        color: ValoraTheme.textMuted
                                                        font.pixelSize: ValoraTheme.typeTiny
                                                        horizontalAlignment: Text.AlignHCenter
                                                        elide: Text.ElideMiddle
                                                    }
                                                }
                                            }

                                            Rectangle {
                                                anchors.fill: parent
                                                visible: cell.isDirectory
                                                color: ValoraTheme.surfaceSubtle

                                                Column {
                                                    anchors.centerIn: parent
                                                    spacing: ValoraTheme.spacingSmall + 1

                                                    ValoraIcon {
                                                        anchors.horizontalCenter: parent.horizontalCenter
                                                        text: "folder"
                                                        iconSize: 30
                                                        fill: cellMouse.containsMouse ? 0.4 : 0
                                                        color: cellMouse.containsMouse
                                                            ? ValoraTheme.accent
                                                            : ValoraTheme.textMuted
                                                    }

                                                    Text {
                                                        width: Math.min(180, card.width - 26)
                                                        text: cell.fileName
                                                        color: ValoraTheme.text
                                                        font.pixelSize: ValoraTheme.typeTiny
                                                        font.weight: Font.Medium
                                                        horizontalAlignment: Text.AlignHCenter
                                                        elide: Text.ElideMiddle
                                                    }
                                                }
                                            }

                                            Rectangle {
                                                anchors.fill: parent
                                                visible: !cell.isDirectory && !cell.video
                                                gradient: Gradient {
                                                    GradientStop { position: 0.58; color: "#00000000" }
                                                    GradientStop { position: 1.0; color: "#b8000000" }
                                                }
                                            }

                                            ValoraSurface {
                                                visible: cell.selected || cell.applied
                                                anchors {
                                                    top: parent.top
                                                    right: parent.right
                                                    margins: ValoraTheme.spacingSmall + 2
                                                }
                                                width: 24
                                                height: 24
                                                surfaceRadius: ValoraTheme.radiusSmall
                                                active: cell.selected
                                                raised: false
                                                showSheen: false
                                                showInnerRim: false
                                                idleColor: ValoraTheme.surfaceRaised
                                                activeColor: ValoraTheme.accent
                                                idleBorderColor: ValoraTheme.borderStrong
                                                activeBorderColor: "transparent"

                                                ValoraIcon {
                                                    anchors.centerIn: parent
                                                    text: cell.selected ? "check" : "wallpaper"
                                                    iconSize: 13
                                                    fill: 1
                                                    color: cell.selected
                                                        ? ValoraTheme.background
                                                        : ValoraTheme.accent
                                                }
                                            }

                                            RowLayout {
                                                visible: !cell.isDirectory
                                                anchors {
                                                    left: parent.left
                                                    right: parent.right
                                                    bottom: parent.bottom
                                                    leftMargin: ValoraTheme.spacing + 1
                                                    rightMargin: ValoraTheme.spacing + 1
                                                    bottomMargin: ValoraTheme.spacingSmall + 2
                                                }
                                                spacing: ValoraTheme.spacingSmall

                                                ValoraIcon {
                                                    text: cell.video ? "movie" : "image"
                                                    iconSize: 12
                                                    color: cell.selected
                                                        ? ValoraTheme.accent
                                                        : ValoraTheme.text
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    text: cell.fileName
                                                    color: ValoraTheme.text
                                                    font.pixelSize: ValoraTheme.typeTiny
                                                    font.weight: Font.DemiBold
                                                    elide: Text.ElideMiddle
                                                }
                                            }

                                            MouseArea {
                                                id: cellMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onEntered: {
                                                    gallery.currentIndex = cell.index
                                                    if (!cell.isDirectory && ValoraConfig.wallpaperPreview)
                                                        ValoraWallpapers.startPreview(cell.filePath)
                                                }
                                                onExited: {
                                                    if (!cell.isDirectory && ValoraConfig.wallpaperPreview && cell.filePath !== root.pendingPath)
                                                        ValoraWallpapers.stopPreview()
                                                }
                                                onClicked: root.selectPath(cell.filePath, cell.isDirectory)
                                                onDoubleClicked: {
                                                    if (!cell.isDirectory) {
                                                        root.selectPath(cell.filePath, false)
                                                        root.applyPending()
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                Column {
                                    anchors.centerIn: parent
                                    visible: !selector.cinematicMode && ValoraWallpapers.folderModel.count === 0
                                    spacing: ValoraTheme.spacingSmall + 1

                                    ValoraSurface {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: 42
                                        height: 42
                                        surfaceRadius: ValoraTheme.radiusLarge
                                        raised: false
                                        showSheen: false
                                        showInnerRim: false
                                        idleColor: ValoraTheme.surfaceSubtle
                                        idleBorderColor: ValoraTheme.borderFaint

                                        ValoraIcon {
                                            anchors.centerIn: parent
                                            text: "image_not_supported"
                                            iconSize: 22
                                            color: ValoraTheme.textFaint
                                        }
                                    }

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: qsTr("No wallpapers found")
                                        color: ValoraTheme.textMuted
                                        font.pixelSize: ValoraTheme.typeMicro
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 1
                                color: ValoraTheme.borderFaint
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 40
                                spacing: ValoraTheme.spacingSmall + 2

                                Text {
                                    Layout.fillWidth: true
                                    text: root.pendingPath.length > 0
                                        ? root.pendingPath.split("/").pop()
                                        : qsTr("Select a wallpaper")
                                    color: ValoraTheme.textMuted
                                    font.pixelSize: ValoraTheme.typeTiny
                                    elide: Text.ElideMiddle
                                }

                                FooterButton {
                                    visible: root.isVideo(root.pendingPath)
                                        && ValoraWallpapers.previewPath === root.pendingPath
                                    icon: ValoraWallpapers.videoPreviewPaused ? "play_arrow" : "pause"
                                    label: ValoraWallpapers.videoPreviewPaused
                                        ? qsTr("Resume") : qsTr("Pause")
                                    onTriggered: ValoraWallpapers.videoPreviewPaused =
                                        !ValoraWallpapers.videoPreviewPaused
                                }

                                FooterButton {
                                    icon: "visibility"
                                    label: qsTr("Preview")
                                    enabled: root.pendingPath.length > 0
                                    onTriggered: root.previewPending()
                                }

                                FooterButton {
                                    icon: "check"
                                    label: qsTr("Apply")
                                    accent: true
                                    enabled: root.pendingPath.length > 0
                                    onTriggered: root.applyPending()
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "wallpaperSelector"
        function toggle(): void { root.toggle() }
        function random(): void { ValoraWallpapers.randomFromCurrentFolder() }
    }

    CompositorGlobalShortcut {
        name: "wallpaperSelectorToggle"
        description: "Toggle Valora wallpaper selector"
        onPressed: root.toggle()
    }

    CompositorGlobalShortcut {
        name: "wallpaperSelectorRandom"
        description: "Select random wallpaper in current folder"
        onPressed: ValoraWallpapers.randomFromCurrentFolder()
    }

    component StudioChip: ValoraSurface {
        id: chip
        required property string glyph
        required property string title
        signal triggered()
        signal removeRequested()
        implicitWidth: Math.min(200, chipLabel.implicitWidth + 43)
        implicitHeight: 30
        surfaceRadius: 10
        showSheen: false
        raised: false
        idleColor: ValoraTheme.surfaceDeep
        idleBorderColor: ValoraTheme.borderFaint

        Row {
            anchors.centerIn: parent
            spacing: 6
            ValoraIcon {
                text: chip.glyph
                iconSize: 14
                color: ValoraTheme.accent
            }
            Text {
                id: chipLabel
                text: chip.title
                color: ValoraTheme.text
                font.pixelSize: ValoraTheme.typeCaption
                elide: Text.ElideRight
                width: Math.min(155, implicitWidth)
            }
        }
        MouseArea {
            anchors.fill: parent
            enabled: chip.enabled
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton)
                    chip.removeRequested()
                else
                    chip.triggered()
            }
        }
    }

    component NavButton: ValoraIconButton {
        id: button
        signal triggered()

        buttonSize: 30
        iconSize: 15
        transparentIdle: false
        showSheen: false
        hoverScale: 1
        pressedScale: 1
        onClicked: button.triggered()
    }

    component LibraryButton: ValoraSurface {
        id: library

        required property string icon
        required property string label
        property bool selected: false
        signal triggered()

        Layout.fillWidth: true
        Layout.preferredHeight: 38
        surfaceRadius: ValoraTheme.radius
        active: library.selected
        transparentIdle: !library.selected && !library.hovered
        showSheen: false
        showInnerRim: library.selected
        interactive: true
        hovered: libraryMouse.containsMouse || activeFocus
        pressed: libraryMouse.pressed
        hoverScale: 1
        pressedScale: 1
        activeFocusOnTab: true
        idleBorderColor: "transparent"
        hoverBorderColor: ValoraTheme.borderStrong
        pressedBorderColor: ValoraTheme.borderStrong
        activeBorderColor: ValoraTheme.accentBorder

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: ValoraTheme.spacing
            anchors.rightMargin: ValoraTheme.spacingSmall + 2
            spacing: ValoraTheme.spacingSmall + 2

            ValoraIcon {
                text: library.icon
                iconSize: 14
                fill: library.selected ? 1 : library.hovered ? 0.35 : 0
                color: library.selected || library.hovered
                    ? ValoraTheme.accent
                    : ValoraTheme.textMuted
            }

            Text {
                Layout.fillWidth: true
                text: library.label
                color: library.selected || library.hovered
                    ? ValoraTheme.text
                    : ValoraTheme.textMuted
                font.pixelSize: ValoraTheme.typeTiny
                font.weight: library.selected ? Font.DemiBold : Font.Medium
                elide: Text.ElideRight
            }
        }

        MouseArea {
            id: libraryMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: library.forceActiveFocus()
            onClicked: library.triggered()
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                library.triggered()
                event.accepted = true
            }
        }
    }

    component FooterButton: ValoraSurface {
        id: footer

        required property string icon
        required property string label
        property bool accent: false
        signal triggered()

        implicitWidth: footerRow.implicitWidth + ValoraTheme.spacingLarge + ValoraTheme.spacingSmall
        implicitHeight: 34
        surfaceRadius: ValoraTheme.radius
        active: footer.accent
        showSheen: false
        showInnerRim: footer.accent
        interactive: true
        hovered: footerMouse.containsMouse || activeFocus
        pressed: footerMouse.pressed
        hoverScale: 1
        pressedScale: 1
        activeFocusOnTab: enabled
        opacity: enabled ? 1 : ValoraMotion.disabledOpacity
        idleBorderColor: ValoraTheme.borderFaint
        hoverBorderColor: ValoraTheme.borderStrong
        pressedBorderColor: ValoraTheme.borderStrong
        activeBorderColor: ValoraTheme.accentBorder

        Row {
            id: footerRow
            anchors.centerIn: parent
            spacing: ValoraTheme.spacingSmall

            ValoraIcon {
                text: footer.icon
                iconSize: 13
                fill: footer.accent ? 1 : footer.hovered ? 0.35 : 0
                color: footer.accent || footer.hovered
                    ? ValoraTheme.accent
                    : ValoraTheme.textMuted
            }

            Text {
                text: footer.label
                color: footer.accent || footer.hovered
                    ? ValoraTheme.text
                    : ValoraTheme.textMuted
                font.pixelSize: ValoraTheme.typeTiny
                font.weight: Font.Medium
            }
        }

        MouseArea {
            id: footerMouse
            anchors.fill: parent
            enabled: footer.enabled
            hoverEnabled: true
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onPressed: footer.forceActiveFocus()
            onClicked: footer.triggered()
        }

        Keys.onPressed: event => {
            if (!footer.enabled)
                return
            if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                footer.triggered()
                event.accepted = true
            }
        }
    }
}
