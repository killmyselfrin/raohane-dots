pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.valora.config
import qs.modules.valora.services

Scope {
    id: root

    function openCentered(shouldOpen: bool): void {
        if (!shouldOpen) {
            ValoraState.setPrimaryOpen("desktopMenu", false)
            return
        }

        const focusedName = Hyprland.focusedMonitor?.name
        const screen = Quickshell.screens.find(item => item.name === focusedName) ?? Quickshell.screens[0]
        if (!screen)
            return

        ValoraState.desktopMenuWidgetId = ""
        ValoraState.desktopMenuWidgetMonitor = ""
        ValoraState.desktopMenuScreen = screen
        ValoraState.desktopMenuX = screen.width / 2
        ValoraState.desktopMenuY = screen.height / 2
        ValoraState.setPrimaryOpen("desktopMenu", true)
    }

    function close(): void {
        ValoraState.setPrimaryOpen("desktopMenu", false)
    }

    function startWidgetEditing(): void {
        const screen = ValoraState.desktopMenuScreen ?? Quickshell.screens[0]
        if (!screen)
            return
        const id = ValoraState.desktopMenuWidgetId
        ValoraState.desktopWidgetEditScreenName = String(screen.name)
        ValoraState.desktopWidgetEditWidgetId =
            ValoraDesktopWidgetRegistry.definition(id) ? id : ""
        // Free placement is additive: the previous rail composition is saved.
        ValoraConfig.desktopWidgetsEnabled = true
        ValoraConfig.desktopWidgetsLayout = "free"
        root.close()
        ValoraState.desktopWidgetEditMode = true
    }

    Loader {
        active: ValoraState.desktopMenuOpen

        sourceComponent: PanelWindow {
            id: menuWindow

            screen: ValoraState.desktopMenuScreen ?? Quickshell.screens[0]
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0
            WlrLayershell.namespace: "quickshell:valora-desktop-menu"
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

            ValoraSurface {
                id: menuCard
                property bool entered: false

                width: Math.max(1, Math.min(menuWindow.width - 24, 266))
                implicitHeight: menuContent.implicitHeight + 22
                x: Math.max(12, Math.min(ValoraState.desktopMenuX, menuWindow.width - width - 12))
                y: Math.max(12, Math.min(ValoraState.desktopMenuY, menuWindow.height - implicitHeight - 12))
                surfaceRadius: 15
                raised: true
                showSheen: false
                border.color: ValoraTheme.borderStrong
                clip: true
                opacity: entered ? 1 : 0

                Behavior on opacity {
                    NumberAnimation { duration: ValoraMotion.standard; easing.type: ValoraMotion.easeStandard }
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
                    color: ValoraTheme.accent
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
                            value: ValoraConfig.wallpaperPath.split("/").pop() || ""
                            detail: qsTr("Browse and preview backgrounds")
                            onTriggered: {
                                ValoraState.wallpaperSelectorTarget = "wallpaper"
                                ValoraState.setPrimaryOpen("wallpaper", true)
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
                                    ValoraWallpapers.randomFromCurrentFolder()
                                    root.close()
                                }
                            }

                            CompactAction {
                                Layout.fillWidth: true
                                icon: "folder_open"
                                title: qsTr("Choose file")
                                onTriggered: {
                                    ValoraWallpapers.openFallbackPicker(true, ValoraConfig.wallpaperDirectory)
                                    root.close()
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 1
                            Layout.topMargin: 2
                            Layout.bottomMargin: 2
                            color: ValoraTheme.borderFaint
                        }

                        MenuAction {
                            icon: "stacks"
                            title: qsTr("DropShelf")
                            detail: ValoraDropShelf.items.length > 0
                                ? qsTr("%1 items ready").arg(ValoraDropShelf.items.length)
                                : qsTr("Temporary files and drops")
                            onTriggered: {
                                const pointX = ValoraState.desktopMenuX
                                const pointY = ValoraState.desktopMenuY
                                root.close()
                                ValoraDropShelf.show([], pointX, pointY)
                            }
                        }

                        MenuAction {
                            icon: "space_dashboard"
                            title: qsTr("Desktop settings")
                            detail: qsTr("Wallpaper and workspace configuration")
                            onTriggered: ValoraSettingsRouter.request("desktop", "")
                        }

                        MenuAction {
                            icon: "tune"
                            title: qsTr("Control Center")
                            detail: qsTr("Network, audio, privacy and notifications")
                            onTriggered: ValoraState.setPrimaryOpen("controlCenter", true)
                        }

                        MenuAction {
                            icon: "settings"
                            title: qsTr("Settings")
                            detail: qsTr("Configure Valora")
                            onTriggered: ValoraSettingsRouter.request("home", "")
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 1
                            Layout.topMargin: 2
                            Layout.bottomMargin: 2
                            color: ValoraTheme.borderFaint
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
                                onTriggered: ValoraState.setPrimaryOpen("session", true)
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
        target: "valoraDesktop"
        function toggle(): void { root.openCentered(!ValoraState.desktopMenuOpen) }
        function open(): void { root.openCentered(true) }
        function close(): void { root.close() }
    }

    component MenuAction: ValoraSurface {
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
        color: hovered ? ValoraTheme.surfaceHover : "transparent"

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
            color: ValoraTheme.accent
            opacity: action.hovered || action.activeFocus ? 0.58 : 0

            Behavior on opacity { NumberAnimation { duration: ValoraMotion.micro } }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 9
            spacing: 8

            ValoraIcon {
                text: action.icon
                iconSize: 15
                fill: action.hovered || action.activeFocus ? 0.45 : 0
                symbolWeight: action.hovered || action.activeFocus ? 510 : 420
                color: action.hovered || action.activeFocus ? ValoraTheme.accent : ValoraTheme.textMuted

                Behavior on color { ColorAnimation { duration: ValoraMotion.micro } }
            }

            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: action.title
                color: ValoraTheme.text
                font.family: ValoraTheme.interfaceFont
                font.pixelSize: 13
                elide: Text.ElideRight
            }
            Text {
                visible: action.value.length > 0
                Layout.maximumWidth: action.width * 0.47
                text: action.value
                textFormat: Text.PlainText
                elide: Text.ElideMiddle
                font.family: ValoraTheme.interfaceFont
                font.pixelSize: 11
                color: ValoraTheme.textMuted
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

    component CompactAction: ValoraSurface {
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
        border.color: accent ? ValoraTheme.accentBorder
            : hovered ? ValoraTheme.borderStrong : ValoraTheme.borderFaint

        Row {
            anchors.centerIn: parent
            spacing: 6

            ValoraIcon {
                text: compact.icon
                iconSize: 13
                fill: compact.accent ? 1 : compact.hovered || compact.activeFocus ? 0.4 : 0
                symbolWeight: compact.accent ? 550 : compact.hovered || compact.activeFocus ? 500 : 420
                color: compact.accent || compact.hovered || compact.activeFocus
                    ? ValoraTheme.accent : ValoraTheme.textMuted

                Behavior on color { ColorAnimation { duration: ValoraMotion.micro } }
            }

            Text {
                font.family: ValoraTheme.interfaceFont
                text: compact.title
                color: compact.accent ? ValoraTheme.accent : ValoraTheme.text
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
