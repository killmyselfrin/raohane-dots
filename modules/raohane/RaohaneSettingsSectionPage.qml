pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    property string sectionKey: "general"
    property bool settingsEntered: false
    property bool extensionEntered: false
    property string highlightedControl: ""

    readonly property var pageInfo: RaohaneSettingsPageRegistry.page(root.sectionKey)
    readonly property var entries: RaohaneSettingsPageRegistry.sectionEntries(root.sectionKey)
    readonly property string sectionTitle: RaohaneSettingsPageRegistry.sectionTitle(root.sectionKey)
    readonly property string sectionDescription: RaohaneSettingsPageRegistry.sectionDescription(root.sectionKey)
    readonly property string extensionSource: RaohaneSettingsSectionRegistry.source(root.sectionKey)
    readonly property bool compactLayout: width < 700

    readonly property var tabs: RaohaneSettingsSectionRegistry.extension(sectionKey)?.tabs ?? []
    property int subpage: 0

    function selectTab(index: int): void {
        subpage = index
        settingsFlick.contentY = 0
        highlightedControl = ""
    }

    function entryHeight(entry): int {
        if (entry?.type === "number")
            return root.compactLayout ? 80 : 56
        if (entry?.type === "text")
            return 64
        return 56
    }

    function entryOffset(index: int): real {
        let offset = 0
        for (let i = 0; i < index && i < root.entries.length; ++i)
            offset += root.entryHeight(root.entries[i])
        return offset
    }

    function replayEntrance(): void {
        settingsEntered = false
        extensionEntered = false
        settingsTimer.restart()
        extensionTimer.restart()
    }

    function goTo(search: string): void {
        const needle = String(search ?? "").trim()
        if (needle === "")
            return
        if (RaohaneSettingsSectionRegistry.ownsControl(root.sectionKey, needle)) {
            root.selectTab(["barModuleLayout", "barVerticalModuleLayout"].includes(needle) ? 2 : 1)
            return
        }
        root.selectTab(0)
        const normalized = needle.toLowerCase()
        const index = root.entries.findIndex(entry => String(entry.label).toLowerCase().includes(normalized) || entry.key.toLowerCase().includes(normalized))
        if (index >= 0) {
            root.highlightedControl = String(root.entries[index].key ?? "")
            const row = settingsRows.itemAt(index)
            const rowY = row ? row.y : root.entryOffset(index)
            const offset = sectionColumn.y + settingsSurface.y + settingsList.y + rowY
            settingsFlick.contentY = Math.max(0, Math.min(Math.max(0, settingsFlick.contentHeight - settingsFlick.height),
                offset - RaohaneTheme.spacingLarge))
            highlightTimer.restart()
        }
    }

    onSectionKeyChanged: {
        root.selectTab(0)
        Qt.callLater(root.replayEntrance)
    }
    Component.onCompleted: root.replayEntrance()


    Timer {
        id: highlightTimer
        interval: 1100
        repeat: false
        onTriggered: root.highlightedControl = ""
    }

    Timer {
        id: settingsTimer
        interval: Math.max(1, RaohaneMotion.staggerStep)
        repeat: false
        onTriggered: root.settingsEntered = true
    }

    Timer {
        id: extensionTimer
        interval: Math.max(1, RaohaneMotion.staggerStep * 2)
        repeat: false
        onTriggered: root.extensionEntered = true
    }

    RowLayout {
        id: tabBar
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 8
        visible: root.tabs.length > 0
        width: Math.min(parent.width - 24, 540)
        height: 36
        spacing: 4
        Repeater {
            model: root.tabs
            delegate: RaohaneSurface {
                id: tab
                required property string modelData
                required property int index
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                active: root.subpage === index
                activeColor: RaohaneTheme.accentSoft
                activeBorderColor: RaohaneTheme.accentBorder
                hovered: tabMouse.containsMouse || activeFocus
                activeFocusOnTab: true
                surfaceRadius: RaohaneTheme.radiusSmall
                Accessible.role: Accessible.PageTab
                Accessible.name: modelData
                Accessible.selected: active
                Accessible.onPressAction: root.selectTab(index)
                Keys.onSpacePressed: root.selectTab(index)
                Keys.onReturnPressed: root.selectTab(index)
                Text {
                    font.family: RaohaneTheme.interfaceFont
                    anchors.centerIn: parent
                    width: parent.width - 10
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: tab.modelData
                    color: tab.active ? RaohaneTheme.accent : RaohaneTheme.textMuted
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }
                MouseArea {
                    id: tabMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selectTab(tab.index)
                }
            }
        }
    }

    Flickable {
        id: settingsFlick
        anchors.fill: parent
        anchors.topMargin: tabBar.visible ? 52 : 0
        contentWidth: width
        contentHeight: sectionColumn.implicitHeight + RaohaneTheme.panelPadding * 3
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickDeceleration: 2600

        ScrollBar.vertical: ScrollBar {
            policy: ScrollBar.AsNeeded
            width: 4
            anchors.right: parent.right
            anchors.rightMargin: RaohaneTheme.spacingTiny
            contentItem: Rectangle {
                implicitWidth: 4
                radius: 2
                color: RaohaneTheme.accent
                opacity: 0.38
            }
        }

        Column {
            id: sectionColumn
            y: RaohaneTheme.spacing
            width: Math.min(
                Math.max(0, settingsFlick.width - (root.compactLayout ? RaohaneTheme.panelPadding * 2 : 52)),
                root.compactLayout ? 680 : 1080
            )
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: RaohaneTheme.spacing


            Column {
                visible: root.subpage === 0
                width: parent.width
                spacing: 2

                Text {
                    font.family: RaohaneTheme.interfaceFont
                    width: parent.width
                    text: root.sectionTitle
                    color: RaohaneTheme.text
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    font.family: RaohaneTheme.interfaceFont
                    width: parent.width
                    text: root.sectionDescription
                    color: RaohaneTheme.textMuted
                    font.pixelSize: 9
                    wrapMode: Text.WordWrap
                }
            }

            Loader {
                width: parent.width
                active: ["notifications", "lockscreen", "weather", "wellbeing"].includes(root.sectionKey)
                visible: active
                sourceComponent: RaohaneSettingsPreview { sectionKey: root.sectionKey }
            }

            Loader {
                id: desktopPreviewLoader
                width: parent.width
                active: root.sectionKey === "desktop"
                source: active ? Qt.resolvedUrl("RaohaneDesktopPreview.qml") : ""
                visible: active
                height: item ? item.implicitHeight : 0
            }

            RaohaneSurface {
                id: settingsSurface
                visible: root.subpage === 0
                width: parent.width
                height: settingsList.implicitHeight
                surfaceRadius: RaohaneTheme.radiusLarge
                raised: false
                showSheen: false
                transparentIdle: true
                showInnerRim: false
                border.color: "transparent"
                clip: true
                opacity: root.settingsEntered ? 1 : 0

                transform: Translate {
                    y: root.settingsEntered || !RaohaneMotion.transformMotionEnabled ? 0 : 10
                    Behavior on y {
                        NumberAnimation {
                            duration: RaohaneMotion.relaxed
                            easing.type: RaohaneMotion.easeEmphasized
                        }
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: RaohaneMotion.standard
                        easing.type: RaohaneMotion.easeStandard
                    }
                }

                Column {
                    id: settingsList
                    width: parent.width
                    spacing: 5

                    Repeater {
                        id: settingsRows
                        model: root.entries

                        delegate: RaohaneSettingsControlRow {
                            required property var modelData
                            required property int index

                            width: settingsList.width
                            entry: modelData
                            lastRow: index >= root.entries.length - 1
                            highlighted: String(modelData?.key ?? "") === root.highlightedControl
                        }
                    }
                }
            }

            Item {
                id: extensionHost
                width: parent.width
                height: extensionLoader.active ? extensionLoader.implicitHeight : 0
                visible: extensionLoader.active
                opacity: root.extensionEntered ? 1 : 0

                transform: Translate {
                    y: root.extensionEntered || !RaohaneMotion.transformMotionEnabled ? 0 : 10
                    Behavior on y {
                        NumberAnimation {
                            duration: RaohaneMotion.relaxed
                            easing.type: RaohaneMotion.easeEmphasized
                        }
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: RaohaneMotion.standard
                        easing.type: RaohaneMotion.easeStandard
                    }
                }

                Loader {
                    id: extensionLoader
                    width: parent.width
                    active: root.subpage > 0 && root.extensionSource !== ""
                    source: root.extensionSource

                    onLoaded: {
                        if (item && item.hasOwnProperty("modulesOnly"))
                            item.modulesOnly = Qt.binding(() => root.subpage === 2)
                    }
                }
            }
        }
    }
}
