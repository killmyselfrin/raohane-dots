pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import qs.modules.raohane.config
import qs.modules.raohane.services

Item {
    id: root

    property var pages: []
    property int currentPage: 0
    property bool compact: false
    property bool detailed: false
    readonly property var secondary: ["sound", "backup", "profile", "themes", "screenshot", "quick", "scenes", "graphics", "services", "hyprland",
        "wellbeing", "idle", "general", "about", "weather", "desktop", "lockscreen"]


    signal pageRequested(int index)

    implicitWidth: compact ? 62 : 212

    property var collapsed: ({ [qsTr("SYSTEM")]: true, [qsTr("DESKTOP")]: true })

    function setCollapsed(group: string, value: bool): void {
        const next = Object.assign({}, root.collapsed)
        next[group] = value
        root.collapsed = next
    }

    function expandPage(index: int): void {
        const group = root.pages[index]?.group
        if (group && root.collapsed[group])
            root.setCollapsed(group, false)
    }

    function revealPage(index: int): void {
        const item = navRepeater.itemAt(index)
        if (!item)
            return
        const top = item.y
        const bottom = item.y + item.height
        const nextY = top < navigation.contentY ? top
            : bottom > navigation.contentY + navigation.height ? bottom - navigation.height
            : navigation.contentY
        navigation.contentY = Math.max(0, Math.min(Math.max(0, navigation.contentHeight - navigation.height), nextY))
    }

    function focusPage(index: int): void {
        if (root.secondary.includes(root.pages[index]?.key)) root.detailed = true
        root.expandPage(index)
        const item = navRepeater.itemAt(Math.max(0, Math.min(root.pages.length - 1, index)))
        if (item)
            item.focusControl()
    }

    onCurrentPageChanged: {
        root.expandPage(root.currentPage)
        Qt.callLater(() => root.revealPage(root.currentPage))
    }
    onCompactChanged: Qt.callLater(() => root.revealPage(root.currentPage))

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: RaohaneTheme.spacingSmall
        spacing: RaohaneTheme.spacingSmall

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 44

            RowLayout {
                anchors.fill: parent
                spacing: RaohaneTheme.spacing

                RaohaneSurface {
                    Layout.preferredWidth: 26
                    Layout.preferredHeight: 26
                    surfaceRadius: RaohaneTheme.radiusLarge
                    raised: false
                    active: false
                    showSheen: false
                    idleColor: RaohaneTheme.surfaceSubtle
                    idleBorderColor: "transparent"

                    RaohaneIcon {
                        anchors.centerIn: parent
                        text: "spa"
                        iconSize: 18
                        fill: 1
                        symbolWeight: 560
                        grade: 40
                        color: RaohaneTheme.accent
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: !root.compact
                    spacing: RaohaneTheme.spacingTiny / 3

                    Text {
                        font.family: RaohaneTheme.interfaceFont
                        text: "VELORA"
                        color: RaohaneTheme.text
                        font.pixelSize: RaohaneTheme.typeClock
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.1
                    }

                    Text {
                        font.family: RaohaneTheme.interfaceFont
                        text: qsTr("System settings")
                        color: RaohaneTheme.textFaint
                        font.pixelSize: RaohaneTheme.typeCaption
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: RaohaneTheme.borderFaint
        }

        RaohaneSurface {
            visible: !root.compact
            Layout.fillWidth: true
            Layout.preferredHeight: 32
            surfaceRadius: 9
            hovered: more.containsMouse
            active: root.detailed
            Text {
                anchors.centerIn: parent
                text: root.detailed ? qsTr("Essentials") : qsTr("More settings")
                color: RaohaneTheme.text
                font.pixelSize: 12
                font.family: RaohaneTheme.interfaceFont
            }
            MouseArea {
                id: more
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.detailed = !root.detailed
                    root.expandPage(root.currentPage)
                    Qt.callLater(() => root.revealPage(root.currentPage))
                }
            }
        }

        Flickable {
            id: navigation
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: navContent.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            flickDeceleration: 2600

            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
                width: 3
                contentItem: Rectangle {
                    implicitWidth: 3
                    radius: 2
                    color: RaohaneTheme.accent
                    opacity: 0.42
                }
            }

            Item {
                id: navContent
                width: navigation.width
                height: navColumn.implicitHeight

                readonly property var selectedDelegate: navRepeater.itemAt(root.currentPage)
                readonly property real selectedY: selectedDelegate
                    ? selectedDelegate.y + selectedDelegate.height - 34
                    : 0

                RaohaneSurface {
                    id: selectionRail
                    z: 0
                    x: 0
                    y: navContent.selectedY
                    width: navContent.width
                    height: 34
                    visible: navContent.selectedDelegate !== null && !navContent.selectedDelegate.folded
                    opacity: visible ? 1 : 0
                    surfaceRadius: RaohaneTheme.radius
                    active: true
                    raised: false
                    showSheen: false
                    showInnerRim: false
                    activeColor: RaohaneTheme.accentSoft
                    activeBorderColor: "transparent"
                    showStateRail: false

                    Behavior on y {
                        enabled: RaohaneMotion.transformMotionEnabled
                        NumberAnimation {
                            duration: RaohaneMotion.selectionTravel
                            easing.type: RaohaneMotion.easeEmphasized
                        }
                    }

                    Behavior on opacity {
                        NumberAnimation { duration: RaohaneMotion.micro }
                    }
                }

                Column {
                    id: navColumn
                    z: 1
                    width: navContent.width
                    spacing: 1

                    Repeater {
                        id: navRepeater
                        model: root.pages

                        delegate: Item {
                            id: navDelegate
                            required property var modelData
                            required property int index
                            readonly property bool firstInGroup: RaohaneSettingsPageRegistry.isFirstInGroup(index)
                            readonly property bool selected: root.currentPage === navDelegate.index

                            function focusControl(): void { navItem.forceActiveFocus(Qt.TabFocusReason) }

                            width: navColumn.width
                            readonly property bool folded: !root.compact && (root.detailed
                                ? Boolean(root.collapsed[modelData.group])
                                : !selected && root.secondary.includes(modelData.key))
                            readonly property bool heading: root.detailed && !root.compact && firstInGroup
                            visible: heading || !folded
                            height: (heading ? 34 : 0) + (folded ? 0 : 34)

                            Item {
                                id: section
                                visible: navDelegate.heading
                                width: parent.width
                                height: 34
                                activeFocusOnTab: visible
                                Accessible.role: Accessible.Button
                                Accessible.name: navDelegate.modelData.group
                                Accessible.onPressAction: toggle()
                                function toggle(): void {
                                    root.setCollapsed(navDelegate.modelData.group, !navDelegate.folded)
                                }
                                Keys.onSpacePressed: toggle()
                                Keys.onReturnPressed: toggle()
                                RaohaneIcon {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: navDelegate.modelData.group === qsTr("PERSONALIZE") ? "palette"
                                        : navDelegate.modelData.group === qsTr("SYSTEM") ? "memory"
                                        : navDelegate.modelData.group === qsTr("DESKTOP") ? "desktop_windows"
                                        : navDelegate.modelData.group === qsTr("SHELL") ? "widgets" : "settings"
                                    color: navDelegate.folded ? RaohaneTheme.textMuted : RaohaneTheme.accent
                                    iconSize: 17
                                }
                                Text {
                                    font.family: RaohaneTheme.interfaceFont
                                    anchors.left: parent.left
                                    anchors.leftMargin: 34
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: navDelegate.modelData.group
                                    color: section.activeFocus || groupMouse.containsMouse ? RaohaneTheme.accent : RaohaneTheme.textMuted
                                    font.pixelSize: RaohaneTheme.typeLabel
                                    font.weight: Font.DemiBold
                                }
                                RaohaneIcon {
                                    anchors.right: parent.right
                                    anchors.rightMargin: RaohaneTheme.spacing
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "expand_more"
                                    iconSize: 17
                                    color: RaohaneTheme.textMuted
                                    rotation: navDelegate.folded ? -90 : 0
                                    Behavior on rotation {
                                        enabled: RaohaneMotion.transformMotionEnabled
                                        NumberAnimation { duration: RaohaneMotion.micro }
                                    }
                                }
                                MouseArea {
                                    id: groupMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: section.toggle()
                                }
                            }

                            RaohaneSurface {
                                id: navItem
                                visible: !navDelegate.folded
                                anchors {
                                    left: parent.left
                                    right: parent.right
                                    bottom: parent.bottom
                                }
                                height: 34
                                surfaceRadius: RaohaneTheme.radiusSmall
                                active: false
                                transparentIdle: true
                                showSheen: false
                                showInnerRim: false
                                interactive: true
                                hovered: !navDelegate.selected && (navMouse.containsMouse || activeFocus)
                                pressed: !navDelegate.selected && navMouse.pressed
                                hoverScale: 1
                                pressedScale: 1
                                activeFocusOnTab: true
                                Accessible.role: Accessible.Button
                                Accessible.name: navDelegate.modelData.name
                                Accessible.onPressAction: root.pageRequested(navDelegate.index)
                                onActiveFocusChanged: { if (activeFocus) root.revealPage(navDelegate.index) }
                                ToolTip.visible: root.compact && navMouse.containsMouse
                                ToolTip.text: navDelegate.modelData.name
                                ToolTip.delay: 500
                                hoverColor: RaohaneTheme.surfaceSubtle
                                hoverBorderColor: "transparent"

                                RowLayout {
                                    id: navRow
                                    anchors.fill: parent
                                    anchors.leftMargin: root.compact ? 0 : RaohaneTheme.spacing + 2
                                    anchors.rightMargin: root.compact ? 0 : RaohaneTheme.spacing
                                    spacing: RaohaneTheme.spacing

                                    transform: Translate {
                                        x: navItem.hovered && RaohaneMotion.transformMotionEnabled ? 2 : 0
                                        Behavior on x {
                                            NumberAnimation {
                                                duration: RaohaneMotion.micro
                                                easing.type: RaohaneMotion.easeStandard
                                            }
                                        }
                                    }

                                    RaohaneIcon {
                                        Layout.alignment: root.compact ? Qt.AlignCenter : Qt.AlignVCenter
                                        text: navDelegate.modelData.icon
                                        iconSize: 15
                                        fill: navDelegate.selected ? 1 : navItem.hovered ? 0.30 : 0
                                        symbolWeight: navDelegate.selected ? 550 : navItem.hovered ? 490 : 420
                                        color: navDelegate.selected ? RaohaneTheme.accent : RaohaneTheme.textMuted

                                        Behavior on color {
                                            ColorAnimation { duration: RaohaneMotion.micro }
                                        }
                                        Behavior on fill {
                                            NumberAnimation { duration: RaohaneMotion.micro }
                                        }
                                    }

                                    Text {
                                        font.family: RaohaneTheme.interfaceFont
                                        Layout.fillWidth: true
                                        visible: !root.compact
                                        text: navDelegate.modelData.name
                                        color: navDelegate.selected ? RaohaneTheme.text : RaohaneTheme.textMuted
                                        font.pixelSize: RaohaneTheme.typeBody
                                        font.weight: navDelegate.selected ? Font.DemiBold : Font.Normal
                                        elide: Text.ElideRight

                                        Behavior on color {
                                            ColorAnimation { duration: RaohaneMotion.micro }
                                        }
                                    }
                                }

                                MouseArea {
                                    id: navMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onPressed: navItem.forceActiveFocus()
                                    onClicked: root.pageRequested(navDelegate.index)
                                }

                                Keys.onPressed: event => {
                                    if (event.key === Qt.Key_Home) {
                                        root.focusPage(0)
                                        event.accepted = true
                                    } else if (event.key === Qt.Key_End) {
                                        root.focusPage(root.pages.length - 1)
                                        event.accepted = true
                                    } else if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                        root.pageRequested(navDelegate.index)
                                        event.accepted = true
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: RaohaneTheme.borderFaint
        }

        RaohaneSurface {
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            surfaceRadius: RaohaneTheme.radiusLarge
            transparentIdle: true
            showSheen: false
            interactive: true
            hovered: profileMouse.containsMouse
            pressed: profileMouse.pressed
            hoverScale: 1
            pressedScale: 1
            hoverColor: RaohaneTheme.surfaceSubtle
            hoverBorderColor: "transparent"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: root.compact ? RaohaneTheme.spacingSmall : RaohaneTheme.spacingSmall + 1
                anchors.rightMargin: RaohaneTheme.spacingSmall + 1
                spacing: RaohaneTheme.spacing

                transform: Translate {
                    x: profileMouse.containsMouse && RaohaneMotion.transformMotionEnabled ? 2 : 0
                    Behavior on x {
                        NumberAnimation {
                            duration: RaohaneMotion.micro
                            easing.type: RaohaneMotion.easeStandard
                        }
                    }
                }

                RaohaneSurface {
                    Layout.preferredWidth: 30
                    Layout.preferredHeight: 30
                    surfaceRadius: RaohaneTheme.radiusLarge
                    showSheen: false
                    clip: true

                    Image {
                        id: avatar
                        anchors.fill: parent
                        source: RaohaneConfig.profileAvatarPath !== ""
                            ? "file://" + RaohaneConfig.profileAvatarPath
                            : RaohanePaths.defaultAvatarUrl
                        fillMode: Image.PreserveAspectCrop
                        visible: status === Image.Ready
                        asynchronous: true
                    }

                    RaohaneIcon {
                        anchors.centerIn: parent
                        visible: !avatar.visible
                        text: "account_circle"
                        iconSize: 18
                        color: RaohaneTheme.textMuted
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: !root.compact
                    spacing: 0

                    Text {
                        font.family: RaohaneTheme.interfaceFont
                        Layout.fillWidth: true
                        text: RaohaneConfig.profileDisplayName === ""
                            ? RaohaneSystemInfo.username
                            : RaohaneConfig.profileDisplayName
                        color: RaohaneTheme.text
                        font.pixelSize: RaohaneTheme.typeClock
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    Text {
                        font.family: RaohaneTheme.interfaceFont
                        Layout.fillWidth: true
                        text: RaohaneSystemInfo.distroName || qsTr("Hyprland")
                        color: RaohaneTheme.textFaint
                        font.pixelSize: RaohaneTheme.typeCaption
                        elide: Text.ElideRight
                    }
                }

                RaohaneIcon {
                    visible: !root.compact
                    text: "chevron_right"
                    iconSize: 13
                    color: profileMouse.containsMouse ? RaohaneTheme.accent : RaohaneTheme.textFaint

                    Behavior on color {
                        ColorAnimation { duration: RaohaneMotion.micro }
                    }
                }
            }

            MouseArea {
                id: profileMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    const index = RaohaneSettingsPageRegistry.resolvePageIndex("profile")
                    if (index >= 0)
                        root.pageRequested(index)
                }
            }
        }
    }
}
