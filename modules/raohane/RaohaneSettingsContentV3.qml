pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import qs.modules.raohane.services

Item {
    id: root

    property bool wallpaperVisible: false
    property int currentPage: 0
    property int transitionDirection: 1
    property string pendingControl: ""
    property bool initialPageLoaded: false
    readonly property bool compactNav: width < 900
    readonly property var pages: RaohaneSettingsPageRegistry.pages
    readonly property var currentPageInfo: root.pages[root.currentPage] ?? null
    readonly property bool pageOwnsHeader: Boolean(root.currentPageInfo?.hideHeader)

    function showPage(pageKey: string, controlKey: string): void {
        const index = RaohaneSettingsPageRegistry.resolvePageIndex(pageKey)
        if (index < 0 || index >= root.pages.length)
            return
        root.pendingControl = String(controlKey ?? "")
        if (root.currentPage === index) {
            Qt.callLater(root.configureLoadedPage)
            return
        }
        root.transitionDirection = index > root.currentPage ? 1 : -1
        root.currentPage = index
    }

    function restoreRememberedRoute(): bool {
        const pageKey = String(RaohaneSettingsRouter.requestedPageKey ?? "")
        if (pageKey === "")
            return false

        const index = RaohaneSettingsPageRegistry.resolvePageIndex(pageKey)
        if (index < 0 || index >= root.pages.length)
            return false

        const revision = RaohaneSettingsRouter.routeRevision
        root.pendingControl = String(RaohaneSettingsRouter.requestedControlKey ?? "")
        root.currentPage = index
        pageLoader.source = root.currentPageInfo?.source ?? ""
        RaohaneSettingsRouter.acknowledgeRoute(revision)
        return true
    }

    function configureLoadedPage(): void {
        const page = root.currentPageInfo
        if (!pageLoader.item || !page)
            return
        if (pageLoader.item.hasOwnProperty("sectionKey"))
            pageLoader.item.sectionKey = page.key
        if (root.pendingControl !== "" && typeof pageLoader.item.goTo === "function")
            pageLoader.item.goTo(root.pendingControl)
        root.pendingControl = ""
    }

    function resolvedSource(source: string): string {
        const value = String(source ?? "")
        return value.length > 0 ? String(Qt.resolvedUrl(value)) : ""
    }

    function isLoaded(source: string): bool {
        // Quickshell may resolve the same URL with a qs: or file: prefix.
        // Registry pages are siblings with unique filenames.
        return source !== "" && pageLoader.item !== null
            && String(pageLoader.source).split("/").pop() === root.resolvedSource(source).split("/").pop()
    }

    function preparePageEnter(): void {
        pageFrame.opacity = 0
        pageTranslate.x = RaohaneMotion.transformMotionEnabled ? root.transitionDirection * 14 : 0
        pageEnter.restart()
    }

    function loadCurrentPage(animated: bool): void {
        pageExit.stop()
        pageEnter.stop()

        const nextSource = String(root.currentPageInfo?.source ?? "")
        const sameSource = root.isLoaded(nextSource)

        if (!animated || !RaohaneMotion.enabled || String(pageLoader.source) === "") {
            pageFrame.opacity = 1
            pageTranslate.x = 0
            if (sameSource && pageLoader.item)
                Qt.callLater(root.configureLoadedPage)
            else
                pageLoader.source = nextSource
            return
        }

        pageExit.restart()
    }

    onCurrentPageChanged: {
        if (root.currentPageInfo?.key === "about" && RaohaneSystemInfo.cpu === "")
            RaohaneSystemInfo.refresh()
        root.loadCurrentPage(root.initialPageLoaded)
    }

    Component.onCompleted: {
        if (!root.restoreRememberedRoute())
            pageLoader.source = root.currentPageInfo?.source ?? ""
        root.initialPageLoaded = true
    }

    Connections {
        target: RaohaneSettingsRouter

        function onPageRequested(pageKey: string, controlKey: string): void {
            const revision = RaohaneSettingsRouter.routeRevision
            root.showPage(pageKey, controlKey)
            RaohaneSettingsRouter.acknowledgeRoute(revision)
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: navigation.implicitWidth + 1
            readonly property color sideTone: RaohaneTheme.wallpaperAdaptiveThemeActive
                || RaohaneTheme.hasMaterialOverride("surface_container_lowest")
                ? RaohaneTheme.surfaceDeep : RaohaneTheme.presetSurfaceDeep
            color: Qt.rgba(
                sideTone.r,
                sideTone.g,
                sideTone.b,
                root.wallpaperVisible ? 0.62 : 1
            )

            RaohaneSettingsNavigation {
                id: navigation
                anchors {
                    fill: parent
                    rightMargin: 1
                }
                pages: root.pages
                currentPage: root.currentPage
                compact: root.compactNav
                onPageRequested: index => {
                    if (index >= 0 && index < root.pages.length)
                        RaohaneSettingsRouter.request(root.pages[index].key, "")
                }
            }

            Rectangle {
                anchors {
                    top: parent.top
                    right: parent.right
                    bottom: parent.bottom
                }
                width: 1
                color: RaohaneTheme.borderFaint
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: Qt.rgba(
                RaohaneTheme.background.r,
                RaohaneTheme.background.g,
                RaohaneTheme.background.b,
                root.wallpaperVisible ? 0.48 : 1
            )

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                RaohaneSettingsPageHeader {
                    Layout.fillWidth: true
                    Layout.preferredHeight: visible ? implicitHeight : 0
                    visible: !root.pageOwnsHeader
                    pageInfo: root.currentPageInfo
                    compact: root.compactNav
                    direction: root.transitionDirection
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    Item {
                        id: pageFrame
                        anchors.fill: parent
                        opacity: 1
                        enabled: !pageExit.running

                        transform: Translate {
                            id: pageTranslate
                        }

                        Loader {
                            id: pageLoader
                            anchors.fill: parent
                            anchors.leftMargin: 0
                            anchors.rightMargin: 0
                            anchors.bottomMargin: 0

                            onLoaded: {
                                Qt.callLater(root.configureLoadedPage)
                                if (!root.initialPageLoaded || !RaohaneMotion.enabled) {
                                    pageFrame.opacity = 1
                                    pageTranslate.x = 0
                                    return
                                }
                                root.preparePageEnter()
                            }
                        }
                    }

                    ParallelAnimation {
                        id: pageExit

                        NumberAnimation {
                            target: pageFrame
                            property: "opacity"
                            to: 0
                            duration: RaohaneMotion.micro
                            easing.type: RaohaneMotion.easeExit
                        }

                        NumberAnimation {
                            target: pageTranslate
                            property: "x"
                            to: RaohaneMotion.transformMotionEnabled ? -root.transitionDirection * 8 : 0
                            duration: RaohaneMotion.micro
                            easing.type: RaohaneMotion.easeExit
                        }

                        onFinished: {
                            const nextSource = String(root.currentPageInfo?.source ?? "")
                            if (nextSource === "") {
                                pageLoader.source = ""
                                pageTranslate.x = 0
                                pageFrame.opacity = 1
                                return
                            }

                            if (root.isLoaded(nextSource) && pageLoader.item) {
                                root.configureLoadedPage()
                                root.preparePageEnter()
                            } else {
                                pageLoader.source = nextSource
                            }
                        }
                    }

                    ParallelAnimation {
                        id: pageEnter

                        NumberAnimation {
                            target: pageFrame
                            property: "opacity"
                            from: 0
                            to: 1
                            duration: RaohaneMotion.standard
                            easing.type: RaohaneMotion.easeStandard
                        }

                        NumberAnimation {
                            target: pageTranslate
                            property: "x"
                            from: RaohaneMotion.transformMotionEnabled ? root.transitionDirection * 14 : 0
                            to: 0
                            duration: RaohaneMotion.relaxed
                            easing.type: RaohaneMotion.easeEmphasized
                        }
                    }
                }
            }
        }
    }

}
