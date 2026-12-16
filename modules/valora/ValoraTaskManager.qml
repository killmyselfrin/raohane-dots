pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.valora.services

Scope {
    id: root

    readonly property var focusedScreen: Quickshell.screens.find(candidate => candidate.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]
    property string query: ""
    property string sortMode: "cpu"
    property string selectedCommand: ""
    property string pendingAction: ""
    property string pendingCommand: ""

    readonly property var groups: {
        const generation = ValoraProcesses.generation
        const source = ValoraProcesses.processes
        const grouped = ({})

        for (const process of source) {
            const name = String(process.command ?? qsTr("Process"))
            const key = name.toLowerCase()
            if (!grouped[key]) {
                grouped[key] = {
                    command: name,
                    cpu: 0,
                    memoryPercent: 0,
                    rssMiB: 0,
                    pids: [],
                    processes: []
                }
            }
            const group = grouped[key]
            group.cpu += Number(process.cpu ?? 0)
            group.memoryPercent += Number(process.memoryPercent ?? 0)
            group.rssMiB += Number(process.rssMiB ?? 0)
            group.pids.push(Number(process.pid))
            group.processes.push(process)
        }

        const needle = root.query.trim().toLowerCase()
        let values = Object.keys(grouped).map(key => grouped[key])
        if (needle.length > 0) {
            values = values.filter(group => {
                if (group.command.toLowerCase().includes(needle))
                    return true
                return group.processes.some(process => String(process.pid).includes(needle))
            })
        }

        values.sort((left, right) => {
            if (root.sortMode === "memory")
                return right.rssMiB - left.rssMiB || left.command.localeCompare(right.command)
            if (root.sortMode === "name")
                return left.command.localeCompare(right.command)
            return right.cpu - left.cpu || right.rssMiB - left.rssMiB
        })
        return values
    }

    readonly property var selectedGroup: {
        const name = root.selectedCommand
        if (name.length === 0)
            return null
        for (const group of root.groups) {
            if (group.command === name)
                return group
        }
        return null
    }

    function close(): void {
        root.pendingAction = ""
        root.pendingCommand = ""
        ValoraState.setPrimaryOpen("taskManager", false)
    }

    function prepareOpen(): void {
        root.query = ""
        root.pendingAction = ""
        root.pendingCommand = ""
        ValoraProcesses.beginSession()
        Qt.callLater(() => {
            if (ValoraState.taskManagerOpen)
                searchInput.forceActiveFocus()
        })
    }

    function formatMemory(value: real): string {
        const mib = Math.max(0, Number(value ?? 0))
        if (mib >= 1024)
            return (mib / 1024).toFixed(mib >= 10240 ? 0 : 1) + " GiB"
        return mib.toFixed(mib >= 100 ? 0 : 1) + " MiB"
    }

    function formatAge(seconds: real): string {
        const value = Math.max(0, Math.floor(Number(seconds ?? 0)))
        if (value >= 86400)
            return Math.floor(value / 86400) + "d " + Math.floor((value % 86400) / 3600) + "h"
        if (value >= 3600)
            return Math.floor(value / 3600) + "h " + Math.floor((value % 3600) / 60) + "m"
        if (value >= 60)
            return Math.floor(value / 60) + "m " + (value % 60) + "s"
        return value + "s"
    }

    function requestSignal(signalName: string): void {
        const group = root.selectedGroup
        if (!group)
            return

        if (root.pendingAction === signalName && root.pendingCommand === group.command) {
            if (signalName === "KILL")
                ValoraProcesses.forceKill(group.pids)
            else
                ValoraProcesses.terminate(group.pids)
            root.pendingAction = ""
            root.pendingCommand = ""
            return
        }

        root.pendingAction = signalName
        root.pendingCommand = group.command
        confirmTimer.restart()
    }

    Component.onCompleted: {
        if (ValoraState.taskManagerOpen)
            root.prepareOpen()
    }

    Connections {
        target: ValoraState

        function onTaskManagerOpenChanged(): void {
            if (ValoraState.taskManagerOpen)
                root.prepareOpen()
            else
                ValoraProcesses.endSession()
        }
    }

    Connections {
        target: ValoraProcesses
        function onGenerationChanged(): void {
            if (root.selectedCommand.length > 0 && !root.selectedGroup)
                root.selectedCommand = ""
        }
    }

    // Match the procfs backend's minimum 2.8-second interval: no redundant
    // wakeups while the view is open, and none when the view is closed.
    Timer {
        interval: 3000
        repeat: true
        running: ValoraState.taskManagerOpen
        onTriggered: ValoraProcesses.refresh()
    }

    Timer {
        id: confirmTimer
        interval: 4200
        repeat: false
        onTriggered: {
            root.pendingAction = ""
            root.pendingCommand = ""
        }
    }

    PanelWindow {
        id: taskWindow

        visible: ValoraState.taskManagerOpen
        screen: root.focusedScreen
        implicitWidth: Math.min(1040, Math.max(760, screen?.width - 160 ?? 960))
        implicitHeight: Math.min(700, Math.max(540, screen?.height - 140 ?? 620))
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0

        anchors {
            top: true
            left: true
        }

        margins {
            top: Math.max(42, ((screen?.height ?? implicitHeight) - implicitHeight) / 2)
            left: Math.max(42, ((screen?.width ?? implicitWidth) - implicitWidth) / 2)
        }

        WlrLayershell.namespace: "quickshell:valora-task-manager"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        ValoraSurface {
            id: taskSurface
            anchors.fill: parent
            raised: true
            showSheen: false
            surfaceRadius: 18
            color: ValoraTheme.backgroundElevated
            border.color: ValoraTheme.borderStrong
            clip: true
            opacity: taskWindow.visible ? 1 : 0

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
                opacity: 0.34
            }

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    root.close()
                    event.accepted = true
                } else if (event.key === Qt.Key_F5) {
                    ValoraProcesses.refresh()
                    event.accepted = true
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 15
                spacing: 9

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 46
                    spacing: 10

                    Rectangle {
                        Layout.preferredWidth: 3
                        Layout.preferredHeight: 30
                        radius: 1.5
                        color: ValoraTheme.accent
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Text {
                            text: qsTr("Task Manager")
                            color: ValoraTheme.text
                            font.pixelSize: 16
                            font.weight: Font.DemiBold
                            font.letterSpacing: -0.2
                        }
                        Text {
                            text: qsTr("Applications and processes running in your session")
                            color: ValoraTheme.textFaint
                            font.pixelSize: 7
                        }
                    }

                    ValoraSurface {
                        implicitWidth: loadText.implicitWidth + 16
                        implicitHeight: 27
                        surfaceRadius: 8
                        transparentIdle: true
                        showSheen: false

                        Text {
                            id: loadText
                            anchors.centerIn: parent
                            text: qsTr("Load %1 / %2 cores").arg(ValoraProcesses.loadOne.toFixed(2)).arg(ValoraProcesses.cpuCount)
                            color: ValoraTheme.textFaint
                            font.pixelSize: 7
                            font.weight: Font.Medium
                        }
                    }

                    ValoraIconButton {
                        buttonSize: 30
                        iconSize: 15
                        icon: "refresh"
                        enabled: !ValoraProcesses.busy
                        transparentIdle: true
                        showSheen: false
                        hoverScale: 1
                        pressedScale: 1
                        onClicked: ValoraProcesses.refresh()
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

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 7

                    ValoraSurface {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 36
                        surfaceRadius: 9
                        showSheen: false
                        active: searchInput.activeFocus
                        color: ValoraTheme.surfaceDeep
                        border.color: searchInput.activeFocus ? ValoraTheme.accentBorder : ValoraTheme.borderFaint

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 7

                            ValoraIcon {
                                text: "search"
                                iconSize: 15
                                symbolWeight: searchInput.activeFocus ? 520 : 400
                                color: searchInput.activeFocus ? ValoraTheme.accent : ValoraTheme.textMuted

                                Behavior on color { ColorAnimation { duration: ValoraMotion.micro } }
                            }

                            TextInput {
                                id: searchInput
                                Layout.fillWidth: true
                                color: ValoraTheme.text
                                selectionColor: ValoraTheme.accentSoft
                                selectedTextColor: ValoraTheme.text
                                font.pixelSize: 9
                                clip: true
                                text: root.query
                                onTextChanged: root.query = text
                            }

                            Text {
                                visible: searchInput.text.length === 0
                                text: qsTr("Search applications or PID")
                                color: ValoraTheme.textFaint
                                font.pixelSize: 8
                            }
                        }
                    }

                    SortButton { mode: "cpu"; icon: "speed"; title: qsTr("CPU") }
                    SortButton { mode: "memory"; icon: "memory"; title: qsTr("Memory") }
                    SortButton { mode: "name"; icon: "sort_by_alpha"; title: qsTr("Name") }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 7

                    StatCard {
                        icon: "apps"
                        title: qsTr("Applications")
                        value: String(root.groups.length)
                    }
                    StatCard {
                        icon: "account_tree"
                        title: qsTr("Processes")
                        value: String(ValoraProcesses.processes.length)
                    }
                    StatCard {
                        icon: "memory"
                        title: qsTr("Memory")
                        value: root.formatMemory(ValoraProcesses.memoryUsedMiB) + " / " + root.formatMemory(ValoraProcesses.memoryTotalMiB)
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 8

                    ValoraSurface {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        surfaceRadius: 11
                        showSheen: false
                        color: ValoraTheme.surfaceDeep
                        border.color: ValoraTheme.borderFaint
                        clip: true

                        ListView {
                            id: groupList
                            anchors.fill: parent
                            anchors.margins: 6
                            model: root.groups
                            spacing: 3
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds

                            delegate: ValoraSurface {
                                id: groupRow
                                required property var modelData
                                required property int index

                                readonly property bool selected: root.selectedCommand === modelData.command

                                width: ListView.view.width
                                height: 44
                                surfaceRadius: 8
                                showSheen: false
                                transparentIdle: !selected && !hovered
                                active: selected
                                hovered: rowMouse.containsMouse
                                pressed: rowMouse.pressed
                                interactive: true
                                hoverScale: 1
                                pressedScale: 1
                                border.color: selected
                                    ? ValoraTheme.accentBorder
                                    : hovered ? ValoraTheme.borderStrong : ValoraTheme.borderFaint
                                color: selected ? ValoraTheme.surfaceRaised
                                    : hovered ? ValoraTheme.surfaceSubtle : ValoraTheme.surfaceDeep

                                Rectangle {
                                    anchors {
                                        left: parent.left
                                        top: parent.top
                                        bottom: parent.bottom
                                        leftMargin: 2
                                        topMargin: 8
                                        bottomMargin: 8
                                    }
                                    width: 2
                                    radius: 1
                                    color: groupRow.modelData.cpu >= 50 ? ValoraTheme.warning : ValoraTheme.accent
                                    opacity: groupRow.selected ? 1 : groupRow.hovered ? 0.48 : 0.18

                                    Behavior on opacity { NumberAnimation { duration: ValoraMotion.micro } }
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 9
                                    anchors.rightMargin: 9
                                    spacing: 8

                                    ValoraSurface {
                                        width: 28
                                        height: 28
                                        surfaceRadius: 8
                                        showSheen: false
                                        active: groupRow.selected
                                        raised: false

                                        ValoraIcon {
                                            anchors.centerIn: parent
                                            text: "deployed_code"
                                            iconSize: 14
                                            fill: groupRow.selected ? 1 : rowMouse.containsMouse ? 0.25 : 0
                                            symbolWeight: groupRow.selected ? 540 : rowMouse.containsMouse ? 490 : 420
                                            color: groupRow.selected || rowMouse.containsMouse ? ValoraTheme.accent : ValoraTheme.textMuted

                                            Behavior on color { ColorAnimation { duration: ValoraMotion.micro } }
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0
                                        Text {
                                            Layout.fillWidth: true
                                            text: groupRow.modelData.command
                                            color: ValoraTheme.text
                                            font.pixelSize: 8
                                            font.weight: Font.DemiBold
                                            elide: Text.ElideRight
                                        }
                                        Text {
                                            text: qsTr("%1 process(es)").arg(groupRow.modelData.pids.length)
                                            color: ValoraTheme.textFaint
                                            font.pixelSize: 6
                                        }
                                    }

                                    Text {
                                        Layout.preferredWidth: 62
                                        text: groupRow.modelData.cpu.toFixed(1) + "%"
                                        color: groupRow.modelData.cpu >= 50 ? ValoraTheme.warning : ValoraTheme.textMuted
                                        horizontalAlignment: Text.AlignRight
                                        font.pixelSize: 7
                                        font.weight: Font.DemiBold
                                    }
                                    Text {
                                        Layout.preferredWidth: 76
                                        text: root.formatMemory(groupRow.modelData.rssMiB)
                                        color: ValoraTheme.textMuted
                                        horizontalAlignment: Text.AlignRight
                                        font.pixelSize: 7
                                    }
                                }

                                MouseArea {
                                    id: rowMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.selectedCommand = groupRow.modelData.command
                                        root.pendingAction = ""
                                        root.pendingCommand = ""
                                    }
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: root.groups.length === 0 && !ValoraProcesses.busy
                                text: root.query.length > 0 ? qsTr("No matching processes") : qsTr("No process data")
                                color: ValoraTheme.textMuted
                                font.pixelSize: 8
                            }
                        }
                    }

                    ValoraSurface {
                        Layout.preferredWidth: 270
                        Layout.fillHeight: true
                        surfaceRadius: 11
                        showSheen: false
                        color: ValoraTheme.surfaceDeep
                        border.color: ValoraTheme.borderFaint

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 11
                            spacing: 8

                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                visible: root.selectedGroup === null

                                ColumnLayout {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    ValoraIcon {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: "select_check_box"
                                        iconSize: 24
                                        color: ValoraTheme.textFaint
                                    }
                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: qsTr("Select an application")
                                        color: ValoraTheme.textMuted
                                        font.pixelSize: 8
                                    }
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                visible: root.selectedGroup !== null
                                spacing: 8

                                Text {
                                    Layout.fillWidth: true
                                    text: root.selectedGroup?.command ?? ""
                                    color: ValoraTheme.text
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    DetailStat { title: qsTr("CPU"); value: (root.selectedGroup?.cpu ?? 0).toFixed(1) + "%" }
                                    DetailStat { title: qsTr("RAM"); value: root.formatMemory(root.selectedGroup?.rssMiB ?? 0) }
                                }

                                Text {
                                    text: qsTr("Processes")
                                    color: ValoraTheme.textMuted
                                    font.pixelSize: 7
                                    font.weight: Font.DemiBold
                                }

                                ListView {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    model: root.selectedGroup?.processes ?? []
                                    spacing: 3
                                    clip: true

                                    delegate: ValoraSurface {
                                        required property var modelData
                                        width: ListView.view.width
                                        height: 32
                                        surfaceRadius: 7
                                        raised: false
                                        showSheen: false
                                        color: ValoraTheme.surfaceSubtle
                                        border.color: ValoraTheme.borderFaint

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 8
                                            anchors.rightMargin: 8
                                            Text {
                                                text: "PID " + modelData.pid
                                                color: ValoraTheme.text
                                                font.pixelSize: 7
                                                font.weight: Font.DemiBold
                                            }
                                            Item { Layout.fillWidth: true }
                                            Text {
                                                text: modelData.cpu.toFixed(1) + "% · " + root.formatAge(modelData.elapsedSeconds)
                                                color: ValoraTheme.textFaint
                                                font.pixelSize: 7
                                            }
                                        }
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    visible: root.pendingAction.length > 0 && root.pendingCommand === (root.selectedGroup?.command ?? "")
                                    text: root.pendingAction === "KILL"
                                        ? qsTr("Press Force stop again to confirm")
                                        : qsTr("Press End again to confirm")
                                    color: root.pendingAction === "KILL" ? ValoraTheme.critical : ValoraTheme.warning
                                    font.pixelSize: 7
                                    wrapMode: Text.WordWrap
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    ProcessButton {
                                        Layout.fillWidth: true
                                        title: root.pendingAction === "TERM" && root.pendingCommand === (root.selectedGroup?.command ?? "")
                                            ? qsTr("Confirm end") : qsTr("End")
                                        icon: "stop_circle"
                                        warning: true
                                        confirming: root.pendingAction === "TERM" && root.pendingCommand === (root.selectedGroup?.command ?? "")
                                        onTriggered: root.requestSignal("TERM")
                                    }
                                    ProcessButton {
                                        Layout.fillWidth: true
                                        title: root.pendingAction === "KILL" && root.pendingCommand === (root.selectedGroup?.command ?? "")
                                            ? qsTr("Confirm") : qsTr("Force stop")
                                        icon: "dangerous"
                                        danger: true
                                        confirming: root.pendingAction === "KILL" && root.pendingCommand === (root.selectedGroup?.command ?? "")
                                        onTriggered: root.requestSignal("KILL")
                                    }
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 22
                    Text {
                        Layout.fillWidth: true
                        text: ValoraProcesses.errorText.length > 0
                            ? ValoraProcesses.errorText
                            : qsTr("Only processes owned by your user are shown · F5 refreshes manually")
                        color: ValoraProcesses.errorText.length > 0 ? ValoraTheme.critical : ValoraTheme.textFaint
                        font.pixelSize: 7
                    }
                    Text {
                        text: ValoraProcesses.busy ? qsTr("Refreshing…") : qsTr("Live · 3 s")
                        color: ValoraProcesses.busy ? ValoraTheme.accent : ValoraTheme.textFaint
                        font.pixelSize: 7
                    }
                }
            }
        }
    }

    component SortButton: ValoraSurface {
        id: sortButton
        required property string mode
        required property string icon
        required property string title

        Layout.preferredWidth: 82
        Layout.preferredHeight: 36
        surfaceRadius: 9
        showSheen: false
        active: root.sortMode === mode
        hovered: sortMouse.containsMouse || activeFocus
        pressed: sortMouse.pressed
        interactive: true
        activeFocusOnTab: true
        hoverScale: 1
        pressedScale: 1
        transparentIdle: !active && !hovered
        border.color: active ? ValoraTheme.accentBorder
            : hovered ? ValoraTheme.borderStrong : ValoraTheme.borderFaint

        RowLayout {
            anchors.centerIn: parent
            spacing: 5
            ValoraIcon {
                text: sortButton.icon
                iconSize: 13
                fill: sortButton.active ? 1 : sortButton.hovered ? 0.25 : 0
                symbolWeight: sortButton.active ? 540 : sortButton.hovered ? 490 : 420
                color: sortButton.active || sortButton.hovered ? ValoraTheme.accent : ValoraTheme.textMuted

                Behavior on color { ColorAnimation { duration: ValoraMotion.micro } }
            }
            Text {
                text: sortButton.title
                color: sortButton.active ? ValoraTheme.text : ValoraTheme.textMuted
                font.pixelSize: 7
                font.weight: Font.DemiBold
            }
        }

        MouseArea {
            id: sortMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: sortButton.forceActiveFocus()
            onClicked: root.sortMode = sortButton.mode
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.sortMode = sortButton.mode
                event.accepted = true
            }
        }
    }

    component StatCard: ValoraSurface {
        id: stat
        required property string icon
        required property string title
        required property string value

        Layout.fillWidth: true
        Layout.preferredHeight: 46
        surfaceRadius: 9
        showSheen: false
        color: ValoraTheme.surfaceDeep
        border.color: ValoraTheme.borderFaint

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 7
            ValoraIcon { text: stat.icon; iconSize: 15; symbolWeight: 450; color: ValoraTheme.textMuted }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text { text: stat.title; color: ValoraTheme.textFaint; font.pixelSize: 6 }
                Text { text: stat.value; color: ValoraTheme.text; font.pixelSize: 8; font.weight: Font.DemiBold }
            }
        }
    }

    component DetailStat: ValoraSurface {
        id: detail
        required property string title
        required property string value

        Layout.fillWidth: true
        Layout.preferredHeight: 42
        surfaceRadius: 8
        raised: false
        showSheen: false
        color: ValoraTheme.surfaceSubtle
        border.color: ValoraTheme.borderFaint

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 0
            Text { Layout.alignment: Qt.AlignHCenter; text: detail.value; color: ValoraTheme.text; font.pixelSize: 9; font.weight: Font.DemiBold }
            Text { Layout.alignment: Qt.AlignHCenter; text: detail.title; color: ValoraTheme.textFaint; font.pixelSize: 6 }
        }
    }

    component ProcessButton: ValoraSurface {
        id: processButton
        required property string title
        required property string icon
        property bool warning: false
        property bool danger: false
        property bool confirming: false
        signal triggered()

        Layout.preferredHeight: 34
        surfaceRadius: 8
        showSheen: false
        raised: false
        hovered: buttonMouse.containsMouse || activeFocus
        pressed: buttonMouse.pressed
        interactive: true
        active: confirming
        activeFocusOnTab: true
        hoverScale: 1
        pressedScale: 1
        border.color: danger
            ? ValoraTheme.critical
            : warning
                ? ValoraTheme.warning
                : hovered
                    ? ValoraTheme.borderStrong
                    : ValoraTheme.borderFaint

        RowLayout {
            anchors.centerIn: parent
            spacing: 5
            ValoraIcon {
                text: processButton.icon
                iconSize: 13
                fill: processButton.confirming ? 1 : processButton.hovered ? 0.24 : 0
                symbolWeight: processButton.confirming ? 560 : processButton.hovered ? 500 : 430
                color: processButton.danger ? ValoraTheme.critical
                    : processButton.warning ? ValoraTheme.warning : ValoraTheme.textMuted
            }
            Text {
                text: processButton.title
                color: processButton.danger ? ValoraTheme.critical
                    : processButton.warning && processButton.confirming ? ValoraTheme.warning : ValoraTheme.text
                font.pixelSize: 7
                font.weight: Font.DemiBold
            }
        }

        MouseArea {
            id: buttonMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: processButton.forceActiveFocus()
            onClicked: processButton.triggered()
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                processButton.triggered()
                event.accepted = true
            }
        }
    }
}
