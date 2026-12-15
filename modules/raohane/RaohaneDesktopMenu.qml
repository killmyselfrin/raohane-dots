pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.raohane.config
import qs.modules.raohane.services

Scope {
    id: root

    function openCentered(shouldOpen: bool): void {
        if (!shouldOpen) {
            RaohaneState.setPrimaryOpen("desktopMenu", false)
            return
        }

        const focusedName = Hyprland.focusedMonitor?.name
        const screen = Quickshell.screens.find(item => item.name === focusedName) ?? Quickshell.screens[0]
        if (!screen)
            return

        RaohaneState.desktopMenuWidgetId = ""
        RaohaneState.desktopMenuWidgetMonitor = ""
        RaohaneState.desktopMenuScreen = screen
        RaohaneState.desktopMenuX = screen.width / 2
        RaohaneState.desktopMenuY = screen.height / 2
        RaohaneState.setPrimaryOpen("desktopMenu", true)
    }

    function close(): void {
        RaohaneState.setPrimaryOpen("desktopMenu", false)
    }

    function startWidgetEditing(): void {
        const screen = RaohaneState.desktopMenuScreen ?? Quickshell.screens[0]
        if (!screen)
            return
        const id = RaohaneState.desktopMenuWidgetId
        RaohaneState.desktopWidgetEditScreenName = String(screen.name)
        RaohaneState.desktopWidgetEditWidgetId =
            RaohaneDesktopWidgetRegistry.definition(id) ? id : ""
        // Free placement is additive: the previous rail composition is saved.
        RaohaneConfig.desktopWidgetsEnabled = true
        RaohaneConfig.desktopWidgetsLayout = "free"
        root.close()
        RaohaneState.desktopWidgetEditMode = true
    }

    Loader {
        active: RaohaneState.desktopMenuOpen

        sourceComponent: PanelWindow {
            id: menuWindow

            screen: RaohaneState.desktopMenuScreen ?? Quickshell.screens[0]
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0
            WlrLayershell.namespace: "quickshell:raohane-desktop-menu"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: root.close()
            }

            RaohaneSurface {
                id: menuCard
                property bool entered: false

                width: Math.max(1, Math.min(menuWindow.width - 24, 266))
                implicitHeight: menuContent.implicitHeight + 22
                x: Math.max(12, Math.min(RaohaneState.desktopMenuX, menuWindow.width - width - 12))
                y: Math.max(12, Math.min(RaohaneState.desktopMenuY, menuWindow.height - implicitHeight - 12))
                surfaceRadius: 15
                raised: true
                showSheen: false
                border.color: RaohaneTheme.borderStrong
                clip: true
                opacity: entered ? 1 : 0

                Behavior on opacity {
                    NumberAnimation { duration: RaohaneMotion.standard; easing.type: RaohaneMotion.easeStandard }
                }

                Component.onCompleted: {
                    forceActiveFocus()
                    Qt.callLater(() => entered = true)
                }

                Rectangle {
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        leftMargin: 15
                        rightMargin: 15
                    }
                    height: 1
                    color: RaohaneTheme.accent
                    opacity: 0.40
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                }

                ColumnLayout {
                    id: menuContent
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        margins: 11
                    }
                    spacing: 5

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 5

                        MenuAction {
                            icon: "widgets"
                            title: qsTr("Edit widgets")
                            detail: qsTr("Position, size and visibility")
                            onTriggered: root.startWidgetEditing()
                        }

                        MenuAction {
                            icon: "wallpaper"
                            title: qsTr("Wallpaper")
                            value: RaohaneConfig.wallpaperPath.split("/").pop() || ""
                            detail: qsTr("Browse and preview backgrounds")
                            onTriggered: {
                                RaohaneState.wallpaperSelectorTarget = "wallpaper"
                                RaohaneState.setPrimaryOpen("wallpaper", true)
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 5

                            CompactAction {
                                Layout.fillWidth: true
                                icon: "casino"
                                title: qsTr("Random")
                                onTriggered: {
                                    RaohaneWallpapers.randomFromCurrentFolder()
                                    root.close()
                                }
                            }

                            CompactAction {
                                Layout.fillWidth: true
                                icon: "folder_open"
                                title: qsTr("Choose file")
                                onTriggered: {
                                    RaohaneWallpapers.openFallbackPicker(true, RaohaneConfig.wallpaperDirectory)
                                    root.close()
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 1
                            Layout.topMargin: 2
                            Layout.bottomMargin: 2
                            color: RaohaneTheme.borderFaint
                        }

                        MenuAction {
                            icon: "stacks"
                            title: qsTr("DropShelf")
                            detail: RaohaneDropShelf.items.length > 0
                                ? qsTr("%1 items ready").arg(RaohaneDropShelf.items.length)
                                : qsTr("Temporary files and drops")
                            onTriggered: {
                                const pointX = RaohaneState.desktopMenuX
                                const pointY = RaohaneState.desktopMenuY
                                root.close()
                                RaohaneDropShelf.show([], pointX, pointY)
                            }
                        }

                        MenuAction {
                            icon: "space_dashboard"
                            title: qsTr("Desktop settings")
                            detail: qsTr("Wallpaper and workspace configuration")
                            onTriggered: RaohaneSettingsRouter.request("desktop", "")
                        }

                        MenuAction {
                            icon: "tune"
                            title: qsTr("Control Center")
                            detail: qsTr("Network, audio, privacy and notifications")
                            onTriggered: RaohaneState.setPrimaryOpen("controlCenter", true)
                        }

                        MenuAction {
                            icon: "settings"
                            title: qsTr("Settings")
                            detail: qsTr("Configure Velora")
                            onTriggered: RaohaneSettingsRouter.request("home", "")
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 1
                            Layout.topMargin: 2
                            Layout.bottomMargin: 2
                            color: RaohaneTheme.borderFaint
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 5

                            CompactAction {
                                Layout.fillWidth: true
                                icon: "refresh"
                                title: qsTr("Reload")
                                onTriggered: {
                                    root.close()
                                    Quickshell.execDetached(["hyprctl", "reload"])
                                    Quickshell.reload(true)
                                }
                            }

                            CompactAction {
                                Layout.fillWidth: true
                                icon: "power_settings_new"
                                title: qsTr("Session")
                                accent: true
                                onTriggered: RaohaneState.setPrimaryOpen("session", true)
                            }
                        }
                    }


                }

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        root.close()
                        event.accepted = true
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "raohaneDesktop"
        function toggle(): void { root.openCentered(!RaohaneState.desktopMenuOpen) }
        function open(): void { root.openCentered(true) }
        function close(): void { root.close() }
    }

    component MenuAction: RaohaneSurface {
        id: action

        required property string icon
        required property string title
        property string detail: ""
        property string value: ""
        Accessible.name: title
        Accessible.description: detail
        Accessible.role: Accessible.Button
        Accessible.onPressAction: triggered()
        signal triggered()

        Layout.fillWidth: true
        Layout.preferredHeight: 34
        surfaceRadius: 9
        transparentIdle: !hovered
        showSheen: false
        raised: false
        interactive: true
        hovered: actionMouse.containsMouse || activeFocus
        pressed: actionMouse.pressed
        hoverScale: 1
        pressedScale: 1
        activeFocusOnTab: true
        border.color: "transparent"
        color: hovered ? RaohaneTheme.surfaceHover : "transparent"

        Rectangle {
            anchors {
                left: parent.left
                top: parent.top
                bottom: parent.bottom
                leftMargin: 2
                topMargin: 9
                bottomMargin: 9
            }
            width: 2
            radius: 1
            color: RaohaneTheme.accent
            opacity: action.hovered || action.activeFocus ? 0.58 : 0

            Behavior on opacity { NumberAnimation { duration: RaohaneMotion.micro } }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 9
            spacing: 8

            RaohaneIcon {
                text: action.icon
                iconSize: 15
                fill: action.hovered || action.activeFocus ? 0.45 : 0
                symbolWeight: action.hovered || action.activeFocus ? 510 : 420
                color: action.hovered || action.activeFocus ? RaohaneTheme.accent : RaohaneTheme.textMuted

                Behavior on color { ColorAnimation { duration: RaohaneMotion.micro } }
            }

            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: action.title
                color: RaohaneTheme.text
                font.family: RaohaneTheme.interfaceFont
                font.pixelSize: 13
                elide: Text.ElideRight
            }
            Text {
                visible: action.value.length > 0
                Layout.maximumWidth: action.width * 0.47
                text: action.value
                textFormat: Text.PlainText
                elide: Text.ElideMiddle
                font.family: RaohaneTheme.interfaceFont
                font.pixelSize: 11
                color: RaohaneTheme.textMuted
            }
        }

        MouseArea {
            id: actionMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: action.forceActiveFocus()
            onClicked: action.triggered()
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                action.triggered()
                event.accepted = true
            }
        }
    }

    component CompactAction: RaohaneSurface {
        id: compact

        required property string icon
        required property string title
        property bool accent: false
        signal triggered()

        Layout.preferredHeight: 36
        surfaceRadius: 9
        active: accent
        transparentIdle: !accent && !hovered
        showSheen: false
        raised: false
        interactive: true
        hovered: compactMouse.containsMouse || activeFocus
        pressed: compactMouse.pressed
        hoverScale: 1
        pressedScale: 1
        activeFocusOnTab: true
        border.color: accent ? RaohaneTheme.accentBorder
            : hovered ? RaohaneTheme.borderStrong : RaohaneTheme.borderFaint

        Row {
            anchors.centerIn: parent
            spacing: 6

            RaohaneIcon {
                text: compact.icon
                iconSize: 13
                fill: compact.accent ? 1 : compact.hovered || compact.activeFocus ? 0.4 : 0
                symbolWeight: compact.accent ? 550 : compact.hovered || compact.activeFocus ? 500 : 420
                color: compact.accent || compact.hovered || compact.activeFocus
                    ? RaohaneTheme.accent : RaohaneTheme.textMuted

                Behavior on color { ColorAnimation { duration: RaohaneMotion.micro } }
            }

            Text {
                font.family: RaohaneTheme.interfaceFont
                text: compact.title
                color: compact.accent ? RaohaneTheme.accent : RaohaneTheme.text
                font.pixelSize: 11
                font.weight: Font.Medium
            }
        }

        MouseArea {
            id: compactMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: compact.forceActiveFocus()
            onClicked: compact.triggered()
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                compact.triggered()
                event.accepted = true
            }
        }
    }
}
