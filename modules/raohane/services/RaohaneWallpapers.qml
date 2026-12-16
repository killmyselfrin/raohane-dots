pragma Singleton
pragma ComponentBehavior: Bound

import QtCore
import QtQuick
import QtQuick.Dialogs
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import qs.modules.raohane.config

Singleton {
    id: root

    readonly property string picturesPath: root.cleanPath(StandardPaths.standardLocations(StandardPaths.PicturesLocation)[0] ?? "")
    readonly property string fallbackFolderPath: picturesPath.length > 0 ? `${picturesPath}/Wallpapers` : ""
    readonly property string defaultFolderPath: RaohaneConfig.wallpaperDirectory.length > 0
        ? RaohaneConfig.wallpaperDirectory
        : RaohanePaths.join(RaohanePaths.bundledWallpaperDirectory, "nature")
    property alias directory: imageFiles.folder
    readonly property string effectiveDirectory: root.cleanPath(imageFiles.folder.toString())
    property bool videosOnly: false
    readonly property var folderModel: videosOnly ? (useSamples ? samples : localVideos) : imageFiles
    readonly property bool useSamples: videosOnly && localVideos.status === FolderListModel.Ready
        && localVideos.count === 0 && (!effectiveSearchQuery || (allVideos.status === FolderListModel.Ready && allVideos.count === 0))
    readonly property string videoPattern: effectiveSearchQuery.trim() ? "*" + effectiveSearchQuery.trim().replace(/\s+/g, "*") + "*" : "*"
    FolderListModel {
        id: allVideos
        folder: root.directory
        showDirs: false
        caseSensitive: false
        nameFilters: root.videoExtensions.map(ext => "*." + ext)
    }
    FolderListModel {
        id: localVideos
        folder: root.directory
        showDirs: false
        caseSensitive: false
        nameFilters: root.videoExtensions.map(ext => root.videoPattern + "." + ext)
        sortField: FolderListModel.Time
    }
    FolderListModel {
        id: samples
        folder: Qt.resolvedUrl(RaohanePaths.join(RaohanePaths.bundledWallpaperDirectory, "motion"))
        showDirs: false
        caseSensitive: false
        nameFilters: [root.videoPattern + ".mp4"]
    }
    property string searchQuery: ""
    property string effectiveSearchQuery: ""
    readonly property list<string> videoExtensions: ["mp4", "webm", "mkv", "mov", "avi"]
    readonly property list<string> extensions: [
        "jpg", "jpeg", "png", "webp", "avif", "bmp", "svg",
        ...root.videoExtensions
    ]
    property list<string> wallpapers: []
    property string previewPath: ""
    property string previewScreenName: ""
    property bool videoPreviewPaused: false
    property string confirmedPath: RaohaneConfig.wallpaperPath
    // Exact thumbnail locations reported by the existing Python generator.
    // Keep only video posters in memory; their URI may differ from an
    // independently calculated QML hash when browsing a symlinked folder.
    property var generatedVideoPosters: ({})

    property list<url> folderHistory: []
    property int currentFolderHistoryIndex: -1
    property bool historyNavigationLock: false

    readonly property string thumbgenScriptPath: Quickshell.shellPath("scripts/thumbnails/thumbgen.sh")
    readonly property string magickThumbnailScriptPath: Quickshell.shellPath("scripts/thumbnails/generate-thumbnails-magick.sh")
    readonly property string paletteScriptPath: Quickshell.shellPath("scripts/wallpaper-palette.py")
    readonly property string matugenPaletteScriptPath: Quickshell.shellPath("scripts/matugen-palette.py")
    property string paletteProbePath: ""
    readonly property bool thumbnailGenerationRunning: thumbnailProcess.running
    property real thumbnailGenerationProgress: 0

    signal changed()
    signal thumbnailGenerated(directory: string)
    signal thumbnailGeneratedFile(filePath: string)

    function load(): void {}

    function cleanPath(value): string {
        if (value === null || value === undefined)
            return ""
        let path = value.toString()
        if (path.startsWith("file://"))
            path = path.substring(7)
        try {
            return decodeURIComponent(path)
        } catch (error) {
            return path
        }
    }

    function isVideo(path: string): bool {
        const clean = root.cleanPath(path).toLowerCase()
        if (!clean.length)
            return false
        return root.videoExtensions.some(extension => clean.endsWith("." + extension))
    }

    function generatedVideoPosterUrl(path: string): string {
        const bundled = RaohanePaths.join(RaohanePaths.bundledWallpaperDirectory, "motion")
        const clean = root.cleanPath(path)
        if (clean === bundled + "/Aurora.mp4" || clean === bundled + "/Ember.mp4")
            return RaohanePaths.fileUrl(clean.slice(0, -4) + ".jpg")
        const stored = root.generatedVideoPosters[root.cleanPath(path)] ?? ""
        return stored.length > 0 ? "file://" + stored : ""
    }

    function rememberVideoPoster(path: string, location: string): void {
        const key = root.cleanPath(path)
        const file = root.cleanPath(location)
        if (!root.isVideo(key) || !file.length || root.generatedVideoPosters[key] === file)
            return
        // Publish a new object to trigger Qt bindings for existing delegates.
        const updated = Object.assign({}, root.generatedVideoPosters)
        updated[key] = file
        root.generatedVideoPosters = updated
        if (key === RaohaneConfig.wallpaperPath && (RaohaneConfig.wallpaperAdaptiveTheme || RaohaneConfig.barChromaticFlow))
            root.queueWallpaperPalette()
    }

    function parentDirectory(path: string): string {
        const clean = root.cleanPath(path).replace(/\/+$/, "")
        if (clean.length === 0 || clean === "/")
            return "/"
        const index = clean.lastIndexOf("/")
        return index <= 0 ? "/" : clean.substring(0, index)
    }

    function startPreview(path: string, screenName): void {
        const clean = root.cleanPath(path)
        if (clean.length > 0) {
            if (root.previewPath !== clean)
                root.videoPreviewPaused = false
            root.previewScreenName = String(screenName ?? "")
            root.previewPath = clean
        }
    }

    function stopPreview(): void {
        root.previewPath = ""
        root.previewScreenName = ""
        root.videoPreviewPaused = false
    }

    function apply(path: string, darkMode = true, screenName = ""): void {
        const clean = root.cleanPath(path)
        if (clean.length === 0)
            return

        if (String(screenName ?? "").length > 0)
            RaohaneConfig.setWallpaperForScreen(screenName, clean)
        else {
            root.confirmedPath = clean
            RaohaneConfig.wallpaperPath = clean
        }
        root.changed()
    }

    function select(filePath: string, darkMode = true, onFileSelected = null): void {
        const clean = root.cleanPath(filePath)
        if (clean.length === 0)
            return

        selectProbe.filePath = clean
        selectProbe.darkMode = darkMode
        selectProbe.onFileSelected = onFileSelected
        selectProbe.exec(["test", "-d", clean])
    }

    function isFavorite(path: string): bool {
        return RaohaneConfig.wallpaperFavorites.includes(root.cleanPath(path))
    }

    function toggleFavorite(path: string): void {
        const clean = root.cleanPath(path)
        if (!clean.startsWith("/") || clean.length > 4096)
            return
        const current = RaohaneConfig.sanitizeWallpaperPaths(RaohaneConfig.wallpaperFavorites)
        const next = current.includes(clean)
            ? current.filter(item => item !== clean)
            : current.concat([clean])
        RaohaneConfig.wallpaperFavorites = RaohaneConfig.sanitizeWallpaperPaths(next)
    }

    function saveCurrentCollection(): void {
        const path = root.effectiveDirectory
        if (!path.startsWith("/"))
            return
        const current = RaohaneConfig.sanitizeWallpaperCollections(RaohaneConfig.wallpaperCollections)
        if (current.some(entry => entry.path === path))
            return
        const name = path.split("/").pop() || qsTr("Wallpapers")
        RaohaneConfig.wallpaperCollections =
            RaohaneConfig.sanitizeWallpaperCollections(current.concat([{ name: name, path: path }]))
    }

    function removeCollection(path): void {
        const target = root.cleanPath(path)
        RaohaneConfig.wallpaperCollections = RaohaneConfig.wallpaperCollections
            .filter(entry => entry.path !== target)
    }

    function autoAdvance(): void {
        const source = RaohaneConfig.wallpaperAutoSource === "favorites"
            ? RaohaneConfig.wallpaperFavorites : root.wallpapers
        const previous = RaohaneConfig.wallpaperPath
        const pool = source.filter(path => path && path !== previous)
        if (pool.length === 0)
            return
        root.select(pool[Math.floor(Math.random() * pool.length)])
    }

    function randomFromCurrentFolder(darkMode = true): void {
        if (root.wallpapers.length === 0)
            return
        const path = root.wallpapers[Math.floor(Math.random() * root.wallpapers.length)]
        root.apply(path, darkMode)
    }

    function getRandomWallpaperPath(excludePath = ""): string {
        const excluded = root.cleanPath(excludePath)
        const candidates = root.wallpapers.filter(path => path !== excluded)
        if (candidates.length === 0)
            return ""
        return candidates[Math.floor(Math.random() * candidates.length)]
    }

    function setDirectory(path): void {
        const clean = root.cleanPath(path).replace(/\/+$/, "") || "/"
        directoryProbe.pathToCheck = clean
        directoryProbe.exec(["test", "-d", clean])
    }

    function pushHistory(path): void {
        const resolved = path.toString()
        if (root.folderHistory[root.currentFolderHistoryIndex]?.toString() === resolved)
            return
        root.folderHistory = root.folderHistory.slice(0, root.currentFolderHistoryIndex + 1)
        root.folderHistory.push(path)
        root.currentFolderHistoryIndex = root.folderHistory.length - 1
    }

    function navigateUp(): void {
        if (imageFiles.parentFolder)
            imageFiles.folder = imageFiles.parentFolder
    }

    function navigateBack(): void {
        if (root.currentFolderHistoryIndex <= 0)
            return
        root.currentFolderHistoryIndex--
        root.historyNavigationLock = true
        imageFiles.folder = root.folderHistory[root.currentFolderHistoryIndex]
    }

    function navigateForward(): void {
        if (root.currentFolderHistoryIndex >= root.folderHistory.length - 1)
            return
        root.currentFolderHistoryIndex++
        root.historyNavigationLock = true
        imageFiles.folder = root.folderHistory[root.currentFolderHistoryIndex]
    }

    function openFallbackPicker(darkMode = true, startDir = ""): void {
        filePicker.darkMode = darkMode
        const cleanStart = root.cleanPath(startDir)
        if (cleanStart.length > 0)
            filePicker.currentFolder = Qt.resolvedUrl(cleanStart)
        filePicker.open()
    }

    function generateThumbnail(size: string): void {
        if (!["normal", "large", "x-large", "xx-large"].includes(size))
            throw new Error("Invalid thumbnail size")
        if (root.effectiveDirectory.length === 0)
            return

        thumbnailProcess.directory = root.effectiveDirectory
        root.thumbnailGenerationProgress = 0
        thumbnailProcess.command = [
            "bash", "-c",
            `bash \"${root.thumbgenScriptPath}\" --size ${size} --machine_progress -d \"${root.effectiveDirectory}\" || \"${root.magickThumbnailScriptPath}\" --size ${size} -d \"${root.effectiveDirectory}\"`
        ]
        thumbnailProcess.running = true
    }

    onSearchQueryChanged: {
        // FolderListModel can rescan a large directory when its nameFilters
        // change. Collapse a typing burst into one filter update instead of
        // forcing a filesystem pass for every key press. Clearing remains
        // immediate so dismissing a query never leaves a stale filtered model.
        if (root.searchQuery.length === 0) {
            searchDebounce.stop()
            root.effectiveSearchQuery = ""
        } else {
            searchDebounce.restart()
        }
    }

    Timer {
        id: searchDebounce
        interval: 220
        repeat: false
        onTriggered: root.effectiveSearchQuery = root.searchQuery
    }

    Process {
        id: directoryProbe
        property string pathToCheck: ""
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                imageFiles.folder = Qt.resolvedUrl(directoryProbe.pathToCheck)
                RaohaneConfig.wallpaperDirectory = directoryProbe.pathToCheck
            }
        }
    }

    Process {
        id: selectProbe
        property string filePath: ""
        property bool darkMode: true
        property var onFileSelected: null

        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                root.setDirectory(selectProbe.filePath)
                return
            }
            // A missing favorite and a regular file both fail 'test -d'.
            // Validate the regular file before changing the active wallpaper.
            fileProbe.filePath = selectProbe.filePath
            fileProbe.darkMode = selectProbe.darkMode
            fileProbe.onFileSelected = selectProbe.onFileSelected
            fileProbe.exec(["test", "-f", selectProbe.filePath])
        }
    }

    Process {
        id: fileProbe
        property string filePath: ""
        property bool darkMode: true
        property var onFileSelected: null
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                console.warn("[Raohane] Wallpaper file is missing:", filePath)
                return
            }
            if (onFileSelected)
                onFileSelected(filePath)
            else
                root.apply(filePath, darkMode)
        }
    }

    FolderListModel {
        id: imageFiles
        folder: Qt.resolvedUrl(root.defaultFolderPath)
        caseSensitive: false
        nameFilters: root.extensions.filter(ext => !root.videoExtensions.includes(ext)).map(extension => {
            const query = root.effectiveSearchQuery.trim().replace(/\s+/g, "*")
            return query.length > 0 ? `*${query}*.${extension}` : `*.${extension}`
        })
        showDirs: true
        showDotAndDotDot: false
        showOnlyReadable: true
        sortField: FolderListModel.Time
        sortReversed: false

        onFolderChanged: {
            if (root.historyNavigationLock) {
                root.historyNavigationLock = false
            } else {
                root.pushHistory(folder)
            }
            const clean = root.cleanPath(folder.toString())
            if (clean.length > 0 && clean !== RaohaneConfig.wallpaperDirectory)
                RaohaneConfig.wallpaperDirectory = clean
        }

        onCountChanged: root.rebuildWallpaperList()
    }

    function rebuildWallpaperList(): void {
        const next = []
        for (let index = 0; index < imageFiles.count; index++) {
            if (imageFiles.get(index, "fileIsDir"))
                continue
            const path = root.cleanPath(imageFiles.get(index, "filePath") || imageFiles.get(index, "fileURL"))
            if (path.length > 0)
                next.push(path)
        }
        root.wallpapers = next
    }

    FileDialog {
        id: filePicker
        property bool darkMode: true
        title: qsTr("Choose a wallpaper")
        fileMode: FileDialog.OpenFile
        nameFilters: [
            qsTr("Wallpapers (*.jpg *.jpeg *.png *.webp *.avif *.bmp *.svg *.mp4 *.webm *.mkv *.mov *.avi)"),
            qsTr("Images (*.jpg *.jpeg *.png *.webp *.avif *.bmp *.svg)"),
            qsTr("Videos (*.mp4 *.webm *.mkv *.mov *.avi)"),
            qsTr("All files (*)")
        ]
        onAccepted: root.apply(selectedFile.toString(), darkMode)
    }

    // Extract one wallpaper palette after a confirmed wallpaper change, never
    // when hovering a carousel item or during video playback.
    readonly property string paletteSource: root.cleanPath(RaohaneConfig.wallpaperPath || RaohanePaths.defaultWallpaperPath)
    readonly property bool palettePending: paletteDebounce.running || paletteProcess.running
    property bool paletteFailed: false

    function queueWallpaperPalette(): void {
        root.paletteFailed = false
        if (!RaohaneConfig.ready
                || (!RaohaneConfig.barChromaticFlow && !RaohaneConfig.wallpaperAdaptiveTheme)) {
            paletteDebounce.stop()
            return
        }
        // Extract one representative frame directly from a video when its
        // poster has not been requested by the picker. This also works at
        // login and for wallpapers applied by another entry point.
        root.paletteProbePath = root.paletteSource
        if (root.paletteProbePath.length > 0) {
            paletteDebounce.restart()
        } else {
            paletteDebounce.stop()
            root.paletteFailed = true
        }
    }

    Timer {
        id: paletteDebounce
        interval: 350
        repeat: false
        onTriggered: {
            if (paletteProcess.running || !root.paletteProbePath.length)
                return
            paletteProcess.received = false
            paletteProcess.sourcePath = root.paletteProbePath
            paletteProcess.paletteProvider = "matugen"
            paletteProcess.command = ["python3", "-E", root.matugenPaletteScriptPath, paletteProcess.paletteProvider, paletteProcess.sourcePath]
            paletteProcess.running = true
        }
    }

    Process {
        id: paletteProcess
        property string sourcePath: ""
        property string paletteProvider: "matugen"
        property bool received: false
        stdout: SplitParser {
            onRead: data => {
                const value = String(data).trim()
                let result
                try {
                    result = JSON.parse(value)
                } catch (error) {
                    return
                }
                const primary = String(result?.primary ?? "")
                const secondary = String(result?.secondary ?? "")
                if (!/^#[0-9a-fA-F]{6}$/.test(primary) || !/^#[0-9a-fA-F]{6}$/.test(secondary)
                        || !RaohaneConfig.ready
                        || (!RaohaneConfig.barChromaticFlow && !RaohaneConfig.wallpaperAdaptiveTheme)
                        || paletteProcess.sourcePath !== root.paletteSource
                        || paletteProcess.paletteProvider !== RaohaneConfig.wallpaperPaletteProvider)
                    return
                // Persist the two-color Bar Chromatic Flow pair and the complete
                // Material You role maps consumed by the shared theme resolver.
                paletteProcess.received = true
                root.paletteFailed = false
                RaohaneConfig.wallpaperFlowColorA = primary.toLowerCase()
                RaohaneConfig.wallpaperFlowColorB = secondary.toLowerCase()
                RaohaneConfig.wallpaperAdaptivePalette = RaohaneConfig.sanitizeWallpaperPalette(result?.palettes ?? {})
            }
        }
        onExited: (code, status) => {
            if (!paletteProcess.received && paletteProcess.sourcePath === root.paletteSource
                    && paletteProcess.paletteProvider === RaohaneConfig.wallpaperPaletteProvider)
                root.paletteFailed = true
            // An old sampling process may finish after the user applies a
            // new wallpaper. Ignore stale stdout and sample the new source.
            if ((RaohaneConfig.barChromaticFlow || RaohaneConfig.wallpaperAdaptiveTheme)
                    && (paletteProcess.sourcePath !== root.paletteSource
                        || paletteProcess.paletteProvider !== RaohaneConfig.wallpaperPaletteProvider))
                root.queueWallpaperPalette()
        }
    }

    Connections {
        target: RaohaneConfig
        function onWallpaperPaletteProviderChanged(): void {
            if (RaohaneConfig.ready)
                root.queueWallpaperPalette()
        }
        function onWallpaperAdaptiveThemeChanged(): void {
            if (RaohaneConfig.ready)
                root.queueWallpaperPalette()
        }
    }

    Process {
        id: thumbnailProcess
        property string directory: ""

        stdout: SplitParser {
            onRead: data => {
                let match = data.match(/PROGRESS (\d+)\/(\d+)/)
                if (match) {
                    const completed = Number(match[1])
                    const total = Number(match[2])
                    root.thumbnailGenerationProgress = total > 0 ? completed / total : 0
                }
                match = data.match(/FILE (.+)/)
                if (match)
                    root.thumbnailGeneratedFile(match[1])
                match = data.match(/^THUMBNAIL ([^\t]+)\t([^\r\n]+)/)
                if (match)
                    root.rememberVideoPoster(match[1], match[2])
            }
        }

        onExited: (exitCode, exitStatus) => root.thumbnailGenerated(thumbnailProcess.directory)
    }

    Connections {
        target: RaohaneConfig
        function onWallpaperPathChanged(): void {
            root.confirmedPath = RaohaneConfig.wallpaperPath
            root.queueWallpaperPalette()
        }
        function onBarChromaticFlowChanged(): void { root.queueWallpaperPalette() }
        function onReadyChanged(): void { root.queueWallpaperPalette() }
        function onWallpaperMonitorsChanged(): void { root.changed() }
        function onWallpaperDirectoryChanged(): void {
            const configured = RaohaneConfig.wallpaperDirectory
            if (configured.length > 0 && root.cleanPath(imageFiles.folder.toString()) !== configured)
                root.setDirectory(configured)
        }
    }

    IpcHandler {
        target: "raohaneWallpapers"

        function apply(path: string): void { root.apply(path) }
        function random(): void { root.randomFromCurrentFolder() }
    }

    Component.onCompleted: {
        root.folderHistory = [imageFiles.folder]
        root.currentFolderHistoryIndex = 0
        root.rebuildWallpaperList()
        if (RaohaneConfig.ready)
            root.queueWallpaperPalette()
    }
}
