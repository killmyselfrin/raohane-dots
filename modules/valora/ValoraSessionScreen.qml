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

    readonly property var focusedScreen: Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]
    property int currentIndex: 0
    property string pendingAction: ""

    readonly property var actions: [
        { id: "lock", holdMs: 550, icon: "lock", title: qsTr("Lock"), detail: qsTr("Secure this session"), danger: false },
        { id: "sleep", holdMs: 1100, icon: "dark_mode", title: qsTr("Sleep"), detail: qsTr("Suspend to memory"), danger: false },
        { id: "logout", holdMs: 1375, icon: "logout", title: qsTr("Logout"), detail: qsTr("End the Hyprland session"), danger: true },
        { id: "tasks", holdMs: 0, icon: "browse_activity", title: qsTr("Task Manager"), detail: qsTr("Inspect running processes"), danger: false },
        { id: "hibernate", holdMs: 825, icon: "downloading", title: qsTr("Hibernate"), detail: qsTr("Suspend to disk"), danger: false },
        { id: "shutdown", holdMs: 2000, icon: "power_settings_new", title: qsTr("Shutdown"), detail: qsTr("Power off the system"), danger: true },
        { id: "reboot", holdMs: 1375, icon: "restart_alt", title: qsTr("Reboot"), detail: qsTr("Restart the system"), danger: true },
        { id: "firmware", holdMs: 2000, icon: "settings_applications", title: qsTr("Firmware"), detail: qsTr("Restart into firmware settings"), danger: true }
    ]

    readonly property var pendingActionModel: root.actions.find(action => action.id === root.pendingAction) ?? null

    function close(): void {
        confirmTimer.stop()
        root.pendingAction = ""
        ValoraState.setPrimaryOpen("session", false)
    }

    function cancelPendingAction(): void {
        confirmTimer.stop()
        root.pendingAction = ""
    }

    function requestAction(actionId: string, dangerous: bool): void {
        if (dangerous) {
            root.pendingAction = actionId
            confirmTimer.restart()
            return
        }

        root.cancelPendingAction()
        root.executeAction(actionId)
    }

    function confirmPendingAction(): void {
        if (root.pendingAction.length === 0)
            return

        const actionId = root.pendingAction
        root.pendingAction = ""
        confirmTimer.stop()
        root.executeAction(actionId)
    }

    function executeAction(actionId: string): void {
        root.close()
        switch (actionId) {
        case "lock": ValoraSession.lock(); break
        case "sleep": ValoraSession.suspend(); break
        case "logout": ValoraSession.logout(); break
        case "tasks": ValoraSession.launchTaskManager(); break
        case "hibernate": ValoraSession.hibernate(); break
        case "shutdown": ValoraSession.poweroff(); break
        case "reboot": ValoraSession.reboot(); break
        case "firmware": ValoraSession.rebootToFirmware(); break
        }
    }

    Timer {
        id: confirmTimer
        interval: 10000
        repeat: false
        onTriggered: root.pendingAction = ""
    }

    Connections {
        target: ValoraState
        function onSessionOpenChanged(): void {
            if (ValoraState.sessionOpen) {
                root.currentIndex = 0
                root.pendingAction = ""
                ValoraSessionWarnings.refresh()
            }
        }
        function onScreenLockedChanged(): void {
            if (ValoraState.screenLocked)
                root.close()
        }
    }

    Loader {
        active: ValoraState.sessionOpen

        sourceComponent: PanelWindow {
            id: panelWindow

            screen: root.focusedScreen
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0
            WlrLayershell.namespace: "quickshell:valora-session"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Image {
                anchors.fill: parent
                source: ValoraConfig.wallpaperPath
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                opacity: status === Image.Ready ? (ValoraTheme.dark ? 0.18 : 0.14) : 0
            }

            Rectangle {
                anchors.fill: parent
                color: ValoraTheme.dark
                    ? Qt.rgba(0.01, 0.015, 0.035, 0.62)
                    : Qt.rgba(0.18, 0.17, 0.15, 0.24)
                opacity: dialog.entered ? 1 : 0

                Behavior on opacity {
                    NumberAnimation { duration: ValoraMotion.standard; easing.type: ValoraMotion.easeStandard }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.close()
                }
            }

            ValoraSurface {
                id: dialog
                property bool entered: false

                width: Math.min(parent.width - 96, 900)
                height: Math.min(parent.height - 104, root.pendingActionModel ? 630 : 570)
                anchors.centerIn: parent
                surfaceRadius: ValoraTheme.radiusHero
                raised: true
                showSheen: true
                idleBorderColor: ValoraTheme.borderStrong
                clip: true
                opacity: entered ? 1 : 0

                Behavior on opacity {
                    NumberAnimation { duration: ValoraMotion.standard; easing.type: ValoraMotion.easeStandard }
                }
                Behavior on height {
                    NumberAnimation { duration: ValoraMotion.standard; easing.type: ValoraMotion.easeEmphasized }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                }

                Keys.onPressed: event => {
                    const columns = 4
                    if ([Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down].includes(event.key))
                        dialog.forceActiveFocus()
                    if (event.isAutoRepeat && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)) {
                        event.accepted = true
                        return
                    }

                    if (event.key === Qt.Key_Escape) {
                        if (root.pendingAction.length > 0)
                            root.cancelPendingAction()
                        else
                            root.close()
                        event.accepted = true
                        return
                    }

                    if (root.pendingAction.length > 0) {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            root.confirmPendingAction()
                            event.accepted = true
                        }
                        return
                    }

                    if (event.key === Qt.Key_Left) {
                        root.currentIndex = Math.max(0, root.currentIndex - 1)
                        event.accepted = true
                    } else if (event.key === Qt.Key_Right) {
                        root.currentIndex = Math.min(root.actions.length - 1, root.currentIndex + 1)
                        event.accepted = true
                    } else if (event.key === Qt.Key_Up) {
                        root.currentIndex = Math.max(0, root.currentIndex - columns)
                        event.accepted = true
                    } else if (event.key === Qt.Key_Down) {
                        root.currentIndex = Math.min(root.actions.length - 1, root.currentIndex + columns)
                        event.accepted = true
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                        const card = actionCards.itemAt(root.currentIndex)
                        if (card)
                            card.activateKey(event.key)
                        event.accepted = true
                    }
                }

                Component.onCompleted: {
                    forceActiveFocus()
                    Qt.callLater(() => entered = true)
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: ValoraTheme.panelPadding + ValoraTheme.spacingSmall
                    spacing: ValoraTheme.spacingLarge

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 48
                        spacing: ValoraTheme.spacing + 1

                        ValoraSurface {
                            Layout.preferredWidth: 38
                            Layout.preferredHeight: 38
                            surfaceRadius: ValoraTheme.radiusLarge
                            active: true
                            raised: false
                            showSheen: false
                            showInnerRim: false

                            ValoraIcon {
                                anchors.centerIn: parent
                                text: "power_settings_new"
                                iconSize: 19
                                fill: 1
                                symbolWeight: 550
                                grade: 30
                                color: ValoraTheme.accent
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: Math.max(1, ValoraTheme.spacingTiny - 2)

                            Text {
                                text: qsTr("Session")
                                color: ValoraTheme.text
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                            }
                            Text {
                                text: qsTr("Choose what happens next")
                                color: ValoraTheme.textMuted
                                font.pixelSize: 8
                            }
                        }

                        Text {
                            text: ValoraSystemInfo.username + " @ " + ValoraSystemInfo.hostname
                            color: ValoraTheme.textFaint
                            font.pixelSize: 8
                        }

                        ValoraIconButton {
                            buttonSize: 30
                            iconSize: 15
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
                        columnSpacing: ValoraTheme.spacing
                        rowSpacing: ValoraTheme.spacing

                        Repeater {
                            id: actionCards
                            model: root.actions

                            delegate: ValoraSurface {
                                id: actionCard
                                required property var modelData
                                required property int index

                                function activateKey(key: int): void {
                                    if (modelData.holdMs > 0)
                                        actionMouse.startHold(key)
                                    else
                                        root.requestAction(modelData.id, modelData.danger)
                                }

                                readonly property bool selected: root.currentIndex === index
                                readonly property bool pending: root.pendingAction === modelData.id

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.minimumHeight: 124
                                surfaceRadius: ValoraTheme.radiusLarge
                                active: selected && !pending
                                hovered: actionMouse.containsMouse || activeFocus
                                pressed: actionMouse.pressed || actionMouse.charging
                                interactive: true
                                raised: false
                                showSheen: false
                                showInnerRim: selected || pending
                                showStateRail: selected || pending
                                stateRailColor: pending ? ValoraTheme.critical : ValoraTheme.accent
                                stateRailOpacity: 1
                                stateRailLength: 34
                                hoverScale: 1
                                pressedScale: 1
                                activeFocusOnTab: false
                                idleBorderColor: pending ? ValoraTheme.critical : ValoraTheme.borderFaint
                                hoverBorderColor: pending ? ValoraTheme.critical : ValoraTheme.borderStrong
                                pressedBorderColor: pending ? ValoraTheme.critical : ValoraTheme.borderStrong
                                activeBorderColor: ValoraTheme.accentBorder

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: ValoraTheme.panelPadding + 1
                                    spacing: ValoraTheme.spacingSmall - 1

                                    ValoraSurface {
                                        Layout.preferredWidth: 38
                                        Layout.preferredHeight: 38
                                        surfaceRadius: ValoraTheme.radiusLarge
                                        active: actionCard.selected && !actionCard.pending
                                        raised: false
                                        showSheen: false
                                        showInnerRim: false
                                        idleBorderColor: actionCard.pending
                                            ? ValoraTheme.critical
                                            : ValoraTheme.borderFaint

                                        ValoraIcon {
                                            anchors.centerIn: parent
                                            text: actionCard.modelData.icon
                                            iconSize: 20
                                            fill: actionCard.pending || actionCard.selected ? 1 : 0
                                            symbolWeight: actionCard.pending ? 600 : actionCard.selected ? 550 : 430
                                            color: actionCard.pending
                                                ? ValoraTheme.critical
                                                : actionCard.selected
                                                    ? ValoraTheme.accent
                                                    : ValoraTheme.textMuted
                                        }
                                    }

                                    Item { Layout.fillHeight: true }

                                    Text {
                                        Layout.fillWidth: true
                                        text: actionCard.modelData.title
                                        color: actionCard.pending ? ValoraTheme.critical : ValoraTheme.text
                                        font.pixelSize: 10
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: actionCard.modelData.holdMs > 0
                                            ? qsTr("Hold for %1 s").arg(actionCard.modelData.holdMs / 1000)
                                            : actionCard.modelData.detail
                                        color: ValoraTheme.textMuted
                                        font.pixelSize: 8
                                        wrapMode: Text.Wrap
                                        maximumLineCount: 2
                                        elide: Text.ElideRight
                                    }
                                }

                                ValoraHoldArea {
                                    id: actionMouse
                                    anchors.fill: parent
                                    holdMs: actionCard.modelData.holdMs
                                    ink: actionCard.modelData.danger ? ValoraTheme.critical : ValoraTheme.accent
                                    animateFill: ValoraMotion.transformMotionEnabled
                                    corner: actionCard.surfaceRadius
                                    enabled: !root.pendingAction && ValoraState.sessionOpen
                                    activeFocusOnTab: true
                                    Accessible.role: Accessible.Button
                                    Accessible.name: actionCard.modelData.title
                                    onActiveFocusChanged: if (activeFocus) root.currentIndex = actionCard.index
                                    onEntered: {
                                        if (root.currentIndex !== actionCard.index)
                                            dialog.forceActiveFocus()
                                        root.currentIndex = actionCard.index
                                    }
                                    onCommitted: {
                                        dialog.forceActiveFocus()
                                        root.requestAction(actionCard.modelData.id, actionCard.modelData.danger)
                                    }
                                }
                            }
                        }
                    }

                    ValoraSurface {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 78
                        visible: root.pendingActionModel !== null
                        surfaceRadius: ValoraTheme.radiusLarge
                        showSheen: false
                        raised: false
                        showInnerRim: true
                        showStateRail: true
                        stateRailColor: ValoraTheme.critical
                        stateRailOpacity: 1
                        stateRailLength: 34
                        idleBorderColor: ValoraTheme.critical

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: ValoraTheme.panelPadding
                            spacing: ValoraTheme.spacing + 2

                            ValoraSurface {
                                Layout.preferredWidth: 38
                                Layout.preferredHeight: 38
                                surfaceRadius: ValoraTheme.radiusLarge
                                showSheen: false
                                showInnerRim: false
                                raised: false
                                idleBorderColor: ValoraTheme.critical

                                ValoraIcon {
                                    anchors.centerIn: parent
                                    text: root.pendingActionModel?.icon ?? "warning"
                                    iconSize: 19
                                    fill: 1
                                    color: ValoraTheme.critical
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: Math.max(1, ValoraTheme.spacingTiny - 1)

                                Text {
                                    text: root.pendingActionModel
                                        ? qsTr("Confirm %1").arg(root.pendingActionModel.title)
                                        : ""
                                    color: ValoraTheme.text
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                }
                                Text {
                                    text: root.pendingAction === "logout"
                                        ? qsTr("Applications will be asked to close before the Hyprland session ends.")
                                        : qsTr("This system action will be executed immediately after confirmation.")
                                    color: ValoraTheme.textMuted
                                    font.pixelSize: 8
                                    elide: Text.ElideRight
                                }
                            }

                            ConfirmButton {
                                label: qsTr("Cancel")
                                icon: "close"
                                danger: false
                                onClicked: root.cancelPendingAction()
                            }

                            ConfirmButton {
                                label: root.pendingActionModel?.title ?? qsTr("Confirm")
                                icon: root.pendingAction === "logout" ? "logout" : "check"
                                danger: true
                                onClicked: root.confirmPendingAction()
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: ValoraTheme.spacingSmall - 1

                        WarningBar {
                            visible: ValoraSessionWarnings.packageManagerRunning
                            icon: "package_2"
                            text: qsTr("A package manager appears to be running. Avoid shutdown or reboot until it finishes.")
                        }
                        WarningBar {
                            visible: ValoraSessionWarnings.downloadRunning
                            icon: "download"
                            text: qsTr("A download may still be in progress. Check Downloads before ending the session.")
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: root.pendingAction.length > 0
                                ? qsTr("Enter confirms · Esc cancels")
                                : qsTr("Destructive actions open a confirmation panel")
                            color: root.pendingAction.length > 0 ? ValoraTheme.critical : ValoraTheme.textFaint
                            font.pixelSize: 7
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: root.pendingAction.length > 0
                                ? qsTr("Choose Cancel or confirm the action")
                                : qsTr("Arrows navigate · Hold Enter to select · Esc closes")
                            color: ValoraTheme.textFaint
                            font.pixelSize: 7
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "session"
        function toggle(): void { ValoraState.togglePrimary("session") }
        function open(): void { ValoraState.setPrimaryOpen("session", true) }
        function close(): void { root.close() }
    }

    CompositorGlobalShortcut {
        name: "sessionToggle"
        description: "Toggle Valora session screen"
        onPressed: ValoraState.togglePrimary("session")
    }
    CompositorGlobalShortcut {
        name: "sessionOpen"
        description: "Open Valora session screen"
        onPressed: ValoraState.setPrimaryOpen("session", true)
    }
    CompositorGlobalShortcut {
        name: "sessionClose"
        description: "Close Valora session screen"
        onPressed: root.close()
    }

    component ConfirmButton: ValoraSurface {
        id: button

        property string label: ""
        property string icon: "check"
        property bool danger: false
        signal clicked()

        Layout.preferredWidth: 112
        Layout.preferredHeight: 36
        surfaceRadius: ValoraTheme.radius
        showSheen: false
        showInnerRim: false
        raised: false
        interactive: true
        hovered: buttonMouse.containsMouse || activeFocus
        pressed: buttonMouse.pressed
        idleBorderColor: danger ? ValoraTheme.critical : ValoraTheme.borderStrong
        hoverBorderColor: danger ? ValoraTheme.critical : ValoraTheme.borderStrong
        pressedBorderColor: danger ? ValoraTheme.critical : ValoraTheme.borderStrong
        hoverScale: 1
        pressedScale: 0.98
        activeFocusOnTab: true

        RowLayout {
            anchors.centerIn: parent
            spacing: ValoraTheme.spacingSmall

            ValoraIcon {
                text: button.icon
                iconSize: 14
                fill: 1
                color: button.danger ? ValoraTheme.critical : ValoraTheme.textMuted
            }

            Text {
                text: button.label
                color: button.danger ? ValoraTheme.critical : ValoraTheme.text
                font.pixelSize: 8
                font.weight: Font.DemiBold
            }
        }

        MouseArea {
            id: buttonMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: button.forceActiveFocus()
            onClicked: button.clicked()
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                button.clicked()
                event.accepted = true
            }
        }
    }

    component WarningBar: ValoraSurface {
        id: warning
        required property string icon
        required property string text

        Layout.fillWidth: true
        Layout.preferredHeight: 34
        surfaceRadius: ValoraTheme.radius
        showSheen: false
        showInnerRim: false
        idleBorderColor: ValoraTheme.warning

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: ValoraTheme.spacing + 1
            anchors.rightMargin: ValoraTheme.spacing + 1
            spacing: ValoraTheme.spacingSmall + 2

            ValoraIcon {
                text: warning.icon
                iconSize: 14
                fill: 1
                color: ValoraTheme.warning
            }

            Text {
                Layout.fillWidth: true
                text: warning.text
                color: ValoraTheme.textMuted
                font.pixelSize: 8
                elide: Text.ElideRight
            }
        }
    }
}
