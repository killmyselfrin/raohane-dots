import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.valora.services

// Valora-owned full-screen command deck. It stays lightweight while hidden
// and routes feature entry points through the same native surface coordinator.
Scope {
    id: root

    property date now: new Date()
    readonly property var focusedScreen: Quickshell.screens.find(candidate => candidate.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]

    function open(): void {
        root.now = new Date()
        ValoraState.setPrimaryOpen("overlay", true)
    }

    function close(): void {
        ValoraState.setPrimaryOpen("overlay", false)
    }

    function toggle(): void {
        ValoraState.togglePrimary("overlay")
    }

    function openSurface(name: string): void {
        switch (name) {
        case "launcher": ValoraState.setPrimaryOpen("launcher", true); break
        case "control": ValoraState.setPrimaryOpen("controlCenter", true); break
        case "tasks": ValoraState.setPrimaryOpen("taskManager", true); break
        case "settings": ValoraState.setPrimaryOpen("settings", true); break
        case "translate": ValoraState.setPrimaryOpen("screenTranslator", true); break
        case "session": ValoraState.setPrimaryOpen("session", true); break
        case "media":
            root.close()
            ValoraState.mediaOverlayOpen = true
            break
        case "osk":
            root.close()
            ValoraState.oskOpen = true
            break
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: ValoraState.overlayOpen
        onTriggered: root.now = new Date()
    }

    PanelWindow {
        id: overlayWindow

        visible: ValoraState.overlayOpen
        screen: root.focusedScreen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        WlrLayershell.namespace: "quickshell:valora-overlay"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        onVisibleChanged: {
            if (visible) {
                commandDeck.entered = false
                Qt.callLater(() => commandDeck.entered = true)
            } else {
                commandDeck.entered = false
            }
        }

        FocusScope {
            anchors.fill: parent
            focus: overlayWindow.visible

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    root.close()
                    event.accepted = true
                }
            }

            Rectangle {
                anchors.fill: parent
                color: ValoraTheme.dark
                    ? Qt.rgba(0.005, 0.008, 0.018, 0.76)
                    : Qt.rgba(0.14, 0.13, 0.12, 0.26)
                opacity: commandDeck.entered ? 1 : 0

                Behavior on opacity {
                    NumberAnimation { duration: ValoraMotion.standard; easing.type: ValoraMotion.easeStandard }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.close()
                }
            }

            ValoraSurface {
                id: commandDeck
                property bool entered: false

                anchors.centerIn: parent
                width: Math.min(parent.width - 72, 860)
                height: Math.min(parent.height - 96, 472)
                raised: true
                showSheen: false
                surfaceRadius: 17
                border.color: ValoraTheme.borderStrong
                opacity: entered ? 1 : 0
                clip: true

                Behavior on opacity {
                    NumberAnimation { duration: ValoraMotion.standard; easing.type: ValoraMotion.easeStandard }
                }

                Rectangle {
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        leftMargin: 18
                        rightMargin: 18
                    }
                    height: 1
                    color: ValoraTheme.accent
                    opacity: 0.40
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                    onClicked: mouse => mouse.accepted = true
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 48
                        spacing: 9

                        Rectangle {
                            Layout.preferredWidth: 3
                            Layout.preferredHeight: 31
                            radius: 1.5
                            color: ValoraTheme.accent
                        }

                        ValoraIcon {
                            text: "dashboard_customize"
                            iconSize: 19
                            fill: 1
                            symbolWeight: 550
                            color: ValoraTheme.accent
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Text {
                                text: qsTr("Command Deck")
                                color: ValoraTheme.text
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                                font.letterSpacing: -0.2
                            }

                            Text {
                                text: ValoraPrivacy.recordingActive ? qsTr("Screen capture active")
                                    : ValoraPrivacy.cameraActive || ValoraPrivacy.microphoneActive ? qsTr("Privacy device active")
                                    : qsTr("Fast access without leaving the current workspace")
                                color: ValoraPrivacy.recordingActive || ValoraPrivacy.cameraActive || ValoraPrivacy.microphoneActive
                                    ? ValoraTheme.warning : ValoraTheme.textFaint
                                font.pixelSize: 7
                            }
                        }

                        ValoraSurface {
                            implicitWidth: clockRow.implicitWidth + 16
                            implicitHeight: 30
                            surfaceRadius: 8
                            transparentIdle: true
                            showSheen: false

                            Row {
                                id: clockRow
                                anchors.centerIn: parent
                                spacing: 7

                                Text {
                                    text: Qt.formatDate(root.now, "ddd, d MMM")
                                    color: ValoraTheme.textFaint
                                    font.pixelSize: 7
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Rectangle {
                                    width: 1
                                    height: 13
                                    color: ValoraTheme.borderFaint
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    text: Qt.formatTime(root.now, "HH:mm")
                                    color: ValoraTheme.text
                                    font.pixelSize: 9
                                    font.weight: Font.DemiBold
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }
                        }

                        ValoraIconButton {
                            buttonSize: 29
                            iconSize: 14
                            icon: "close"
                            transparentIdle: true
                            showSheen: false
                            hoverScale: 1
                            pressedScale: 1
                            onClicked: root.close()
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: ValoraTheme.borderFaint
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        columns: 4
                        columnSpacing: 7
                        rowSpacing: 7

                        QuickAction {
                            icon: "search"
                            title: qsTr("Launcher")
                            subtitle: qsTr("Apps & commands")
                            onTriggered: root.openSurface("launcher")
                        }
                        QuickAction {
                            icon: "tune"
                            title: qsTr("Control Center")
                            subtitle: qsTr("Audio & devices")
                            onTriggered: root.openSurface("control")
                        }
                        QuickAction {
                            icon: "music_note"
                            title: qsTr("Media")
                            subtitle: ValoraMedia.available
                                ? (ValoraMedia.title.length > 0 ? ValoraMedia.title : qsTr("Active player"))
                                : qsTr("No active player")
                            onTriggered: root.openSurface("media")
                        }
                        QuickAction {
                            icon: "browse_activity"
                            title: qsTr("Tasks")
                            subtitle: qsTr("CPU, RAM & processes")
                            onTriggered: root.openSurface("tasks")
                        }
                        QuickAction {
                            icon: "translate"
                            title: qsTr("Translate")
                            subtitle: qsTr("Capture & OCR")
                            onTriggered: root.openSurface("translate")
                        }
                        QuickAction {
                            icon: "keyboard"
                            title: qsTr("Keyboard")
                            subtitle: qsTr("On-screen input")
                            onTriggered: root.openSurface("osk")
                        }
                        QuickAction {
                            icon: "settings"
                            title: qsTr("Settings")
                            subtitle: qsTr("Configure Valora")
                            onTriggered: root.openSurface("settings")
                        }
                        QuickAction {
                            icon: "power_settings_new"
                            title: qsTr("Session")
                            subtitle: qsTr("Lock, logout & power")
                            accent: true
                            onTriggered: root.openSurface("session")
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: ValoraTheme.borderFaint
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 25
                        spacing: 7

                        Rectangle {
                            width: 5
                            height: 5
                            radius: 2.5
                            color: ValoraAudio.ready ? ValoraTheme.success : ValoraTheme.textFaint
                        }

                        ValoraIcon {
                            text: ValoraAudio.muted ? "volume_off" : "volume_up"
                            iconSize: 12
                            color: ValoraTheme.textMuted
                        }

                        Text {
                            text: ValoraAudio.ready
                                ? (ValoraAudio.muted ? qsTr("Muted") : qsTr("%1% volume").arg(Math.round(ValoraAudio.volume * 100)))
                                : qsTr("Audio unavailable")
                            color: ValoraTheme.textMuted
                            font.pixelSize: 7
                        }

                        Item { Layout.fillWidth: true }

                        RowLayout {
                            visible: ValoraPrivacy.recordingActive || ValoraPrivacy.cameraActive || ValoraPrivacy.microphoneActive
                            spacing: 5

                            Rectangle {
                                width: 5
                                height: 5
                                radius: 2.5
                                color: ValoraTheme.warning
                            }

                            Text {
                                text: qsTr("Privacy active")
                                color: ValoraTheme.warning
                                font.pixelSize: 7
                                font.weight: Font.Medium
                            }
                        }

                        Text {
                            text: qsTr("Esc to close")
                            color: ValoraTheme.textFaint
                            font.pixelSize: 7
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "overlay"
        function toggle(): void { root.toggle() }
        function open(): void { root.open() }
        function close(): void { root.close() }
    }

    CompositorGlobalShortcut {
        name: "overlayToggle"
        description: "Toggle the Valora command overlay"
        onPressed: root.toggle()
    }

    component QuickAction: ValoraSurface {
        id: action

        required property string icon
        required property string title
        required property string subtitle
        property bool accent: false
        signal triggered()

        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 86
        surfaceRadius: 10
        showSheen: false
        raised: false
        active: action.accent
        transparentIdle: !action.accent && !action.hovered
        interactive: true
        hovered: actionMouse.containsMouse || activeFocus
        pressed: actionMouse.pressed
        hoverScale: 1
        pressedScale: 1
        activeFocusOnTab: true
        border.color: action.accent ? ValoraTheme.accentBorder
            : action.hovered ? ValoraTheme.borderStrong : ValoraTheme.borderFaint
        color: action.accent ? ValoraTheme.surfaceRaised
            : action.hovered ? ValoraTheme.surfaceSubtle : ValoraTheme.surfaceDeep

        Rectangle {
            anchors {
                left: parent.left
                top: parent.top
                bottom: parent.bottom
                leftMargin: 2
                topMargin: 10
                bottomMargin: 10
            }
            width: 2
            radius: 1
            color: ValoraTheme.accent
            opacity: action.accent ? 1 : action.hovered ? 0.48 : 0.14

            Behavior on opacity { NumberAnimation { duration: ValoraMotion.micro } }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 5

            RowLayout {
                Layout.fillWidth: true
                spacing: 7

                ValoraIcon {
                    text: action.icon
                    iconSize: 17
                    fill: action.accent ? 1 : action.hovered || action.activeFocus ? 0.35 : 0
                    symbolWeight: action.accent ? 550 : action.hovered || action.activeFocus ? 500 : 420
                    color: action.accent || action.hovered || action.activeFocus
                        ? ValoraTheme.accent : ValoraTheme.textMuted

                    Behavior on color { ColorAnimation { duration: ValoraMotion.micro } }
                }

                Item { Layout.fillWidth: true }

                ValoraIcon {
                    text: "arrow_forward"
                    iconSize: 11
                    color: action.hovered ? ValoraTheme.accent : ValoraTheme.textFaint
                }
            }

            Item { Layout.fillHeight: true }

            Text {
                Layout.fillWidth: true
                text: action.title
                color: ValoraTheme.text
                font.pixelSize: 9
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: action.subtitle
                color: ValoraTheme.textFaint
                font.pixelSize: 7
                maximumLineCount: 1
                elide: Text.ElideRight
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
}
