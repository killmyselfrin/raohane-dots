pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

import qs.modules.valora.services

Item {
    id: root

    property bool copied: false

    readonly property bool compactLayout: width < 760
    readonly property color statusColor: ValoraGraphics.updating
        ? ValoraTheme.info
        : ValoraGraphics.updateAvailable
            ? ValoraTheme.warning
            : ValoraGraphics.status === "current"
                ? ValoraTheme.success
                : ValoraGraphics.status === "error"
                    ? ValoraTheme.critical
                    : ValoraTheme.info

    readonly property string statusIcon: ValoraGraphics.checking || ValoraGraphics.updating
        ? "progress_activity"
        : ValoraGraphics.updateAvailable
            ? "system_update_alt"
            : ValoraGraphics.status === "current"
                ? "verified"
                : ValoraGraphics.status === "error"
                    ? "error"
                    : "info"

    readonly property string statusTitle: ValoraGraphics.updating
        ? qsTr("Updating graphics stack…")
        : ValoraGraphics.checking
            ? qsTr("Checking graphics stack…")
            : ValoraGraphics.updateAvailable
                ? qsTr("Graphics updates are available")
                : ValoraGraphics.status === "current"
                    ? qsTr("Graphics stack is up to date")
                    : ValoraGraphics.status === "unverified"
                        ? qsTr("Some graphics packages need manual verification")
                        : ValoraGraphics.status === "unsupported"
                            ? qsTr("Automatic package checks are not available here")
                            : ValoraGraphics.status === "error"
                                ? qsTr("Graphics check needs attention")
                                : qsTr("Graphics status is not verified yet")

    readonly property string statusDetail: ValoraGraphics.updating
        ? qsTr("Valora is running the normal full system upgrade through Polkit. Keep the computer powered on until it finishes.")
        : ValoraGraphics.checking
            ? qsTr("Valora is detecting active GPUs, kernel drivers and installed graphics packages.")
            : ValoraGraphics.errorText.length > 0
                ? ValoraGraphics.errorText
                : ValoraGraphics.updateAvailable
                    ? qsTr("Only packages that already belong to your active graphics stack are reported. Valora will never switch driver families automatically.")
                    : ValoraGraphics.status === "current"
                        ? qsTr("A fresh repository check found no pending updates for the installed graphics packages.")
                        : ValoraGraphics.notes.length > 0
                            ? ValoraGraphics.notes
                            : qsTr("Run a check to inspect the hardware and driver stack used by this session.")

    readonly property string checkSourceLabel: ValoraGraphics.checkSource === "checkupdates"
        ? qsTr("Fresh Arch repository metadata")
        : ValoraGraphics.checkSource === "pacman-local-db"
            ? qsTr("Local pacman sync database")
            : ValoraGraphics.checkSource === "unsupported"
                ? qsTr("Hardware detection only")
                : qsTr("Not checked")

    readonly property color updateResultColor: ValoraGraphics.updateStatus === "success"
        ? ValoraTheme.success
        : ValoraGraphics.updateStatus === "error"
            ? ValoraTheme.critical
            : ValoraGraphics.updateStatus === "cancelled"
                ? ValoraTheme.warning
                : ValoraTheme.info

    readonly property string updateResultIcon: ValoraGraphics.updateStatus === "success"
        ? "check_circle"
        : ValoraGraphics.updateStatus === "error"
            ? "error"
            : ValoraGraphics.updateStatus === "cancelled"
                ? "cancel"
                : "progress_activity"

    readonly property string updateResultText: ValoraGraphics.updateStatus === "running"
        ? qsTr("Installing system and graphics updates…")
        : ValoraGraphics.updateStatus === "success"
            ? qsTr("Graphics update completed. Restart the computer if the kernel or GPU driver was updated.")
            : ValoraGraphics.updateStatus === "cancelled"
                ? (ValoraGraphics.updateErrorText.length > 0
                    ? ValoraGraphics.updateErrorText
                    : qsTr("Driver update was cancelled."))
                : ValoraGraphics.updateStatus === "error"
                    ? (ValoraGraphics.updateErrorText.length > 0
                        ? ValoraGraphics.updateErrorText
                        : qsTr("Driver update failed."))
                    : ""

    function refresh(force = false): void {
        ValoraGraphics.checkNow(force)
    }

    Component.onCompleted: root.refresh(false)

    Timer {
        id: copiedTimer
        interval: 1400
        repeat: false
        onTriggered: root.copied = false
    }

    Flickable {
        id: graphicsFlick
        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: contentColumn.implicitHeight + ValoraTheme.panelPadding * 3
        boundsBehavior: Flickable.StopAtBounds
        flickDeceleration: 2600

        ScrollBar.vertical: ScrollBar {
            policy: ScrollBar.AsNeeded
            width: 4
            anchors.right: parent.right
            anchors.rightMargin: ValoraTheme.spacingTiny
            contentItem: Rectangle {
                implicitWidth: 4
                radius: 2
                color: ValoraTheme.accent
                opacity: 0.42
            }
        }

        ColumnLayout {
            id: contentColumn

            width: Math.min(
                Math.max(0, parent.width - (root.compactLayout ? ValoraTheme.panelPadding * 2 : 40)),
                920
            )
            anchors.top: parent.top
            anchors.topMargin: ValoraTheme.spacingLarge
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: ValoraTheme.spacingLarge

            ValoraSurface {
                Layout.fillWidth: true
                Layout.preferredHeight: root.compactLayout ? 92 : 96
                surfaceRadius: ValoraTheme.radiusLarge
                raised: false
                showSheen: false
                border.color: ValoraTheme.borderFaint
                showStateRail: true
                stateRailColor: root.statusColor
                stateRailOpacity: 0.7
                stateRailWidth: 3
                stateRailLength: Math.max(44, height - ValoraTheme.panelPadding * 3)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: ValoraTheme.panelPadding + ValoraTheme.spacingSmall
                    anchors.rightMargin: ValoraTheme.panelPadding
                    spacing: ValoraTheme.spacingLarge

                    ValoraSurface {
                        Layout.preferredWidth: 36
                        Layout.preferredHeight: 36
                        surfaceRadius: ValoraTheme.radiusSmall
                        raised: false
                        active: true
                        showSheen: false
                        border.color: Qt.rgba(root.statusColor.r, root.statusColor.g, root.statusColor.b, 0.45)

                        ValoraIcon {
                            anchors.centerIn: parent
                            text: root.statusIcon
                            iconSize: 19
                            fill: 1
                            symbolWeight: 480
                            grade: 25
                            color: root.statusColor
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: ValoraTheme.spacingTiny

                        Text {
                            Layout.fillWidth: true
                            text: root.statusTitle
                            color: ValoraTheme.text
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.statusDetail
                            color: ValoraTheme.textMuted
                            font.pixelSize: 9
                            lineHeight: 1.16
                            wrapMode: Text.WordWrap
                            maximumLineCount: root.compactLayout ? 2 : 3
                            elide: Text.ElideRight
                        }
                    }

                    ActionButton {
                        icon: "refresh"
                        label: ValoraGraphics.checking ? qsTr("Checking…") : qsTr("Check again")
                        enabled: !ValoraGraphics.checking && !ValoraGraphics.updating
                        onClicked: root.refresh(true)
                    }
                }
            }

            SectionLabel { text: qsTr("Detected hardware") }

            ValoraSurface {
                Layout.fillWidth: true
                Layout.preferredHeight: hardwareRows.implicitHeight
                surfaceRadius: ValoraTheme.radiusLarge
                raised: false
                showSheen: true
                showInnerRim: true
                idleColor: ValoraTheme.surfaceSubtle
                border.color: ValoraTheme.borderFaint
                clip: true

                Column {
                    id: hardwareRows
                    width: parent.width
                    spacing: 0

                    HardwareRow {
                        width: parent.width
                        icon: "developer_board"
                        label: qsTr("GPU")
                        value: ValoraGraphics.gpuSummary.length > 0 ? ValoraGraphics.gpuSummary : qsTr("Detecting…")
                    }
                    HardwareDivider { width: parent.width }
                    HardwareRow {
                        width: parent.width
                        icon: "memory"
                        label: qsTr("Active driver")
                        value: ValoraGraphics.driverSummary.length > 0 ? ValoraGraphics.driverSummary : qsTr("Detecting…")
                    }
                    HardwareDivider { width: parent.width }
                    HardwareRow {
                        width: parent.width
                        icon: "database"
                        label: qsTr("Update source")
                        value: root.checkSourceLabel
                    }
                    HardwareDivider { width: parent.width }
                    HardwareRow {
                        width: parent.width
                        icon: "package_2"
                        label: qsTr("Pending graphics packages")
                        value: ValoraGraphics.checking ? qsTr("Checking…") : String(ValoraGraphics.updateCount)
                    }
                }
            }

            SectionLabel { text: qsTr("Update policy") }

            ValoraSurface {
                Layout.fillWidth: true
                Layout.preferredHeight: updateColumn.implicitHeight + ValoraTheme.panelPadding * 2
                surfaceRadius: ValoraTheme.radiusLarge
                raised: false
                showSheen: false
                border.color: ValoraGraphics.updateAvailable ? ValoraTheme.accentBorder : ValoraTheme.borderFaint
                showStateRail: ValoraGraphics.updateAvailable || ValoraGraphics.updating
                stateRailColor: ValoraGraphics.updating ? ValoraTheme.info : ValoraTheme.warning
                stateRailOpacity: 0.62
                stateRailWidth: 2
                stateRailLength: Math.max(36, height - ValoraTheme.panelPadding * 3)

                ColumnLayout {
                    id: updateColumn
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: ValoraTheme.panelPadding
                    spacing: ValoraTheme.spacing

                    GridLayout {
                        Layout.fillWidth: true
                        columns: root.compactLayout ? 2 : 3
                        columnSpacing: ValoraTheme.spacingLarge
                        rowSpacing: ValoraTheme.spacingSmall

                        ValoraSurface {
                            Layout.row: 0
                            Layout.column: 0
                            Layout.preferredWidth: 40
                            Layout.preferredHeight: 40
                            surfaceRadius: ValoraTheme.radiusSmall
                            raised: false
                            active: ValoraGraphics.updateAvailable
                            showSheen: false

                            ValoraIcon {
                                anchors.centerIn: parent
                                text: ValoraGraphics.updateAvailable ? "system_update_alt" : "shield"
                                iconSize: 22
                                fill: ValoraGraphics.updateAvailable ? 1 : 0
                                color: ValoraGraphics.updateAvailable ? ValoraTheme.warning : ValoraTheme.accent
                            }
                        }

                        ColumnLayout {
                            Layout.row: 0
                            Layout.column: 1
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: ValoraTheme.spacingTiny

                            Text {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                text: ValoraGraphics.updateAvailable
                                    ? qsTr("Update drivers safely")
                                    : qsTr("Driver families stay under your control")
                                color: ValoraTheme.text
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                wrapMode: Text.WordWrap
                            }

                            Text {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                text: ValoraGraphics.updateAvailable
                                    ? qsTr("Arch-family systems require a full system upgrade. Valora will update the installed graphics stack through Polkit without switching to another driver family.")
                                    : qsTr("Valora detects NVIDIA, nouveau, AMD and Intel stacks, but never converts one driver family into another.")
                                color: ValoraTheme.textMuted
                                font.pixelSize: 9
                                lineHeight: 1.16
                                wrapMode: Text.WordWrap
                            }
                        }

                        RowLayout {
                            Layout.row: root.compactLayout ? 1 : 0
                            Layout.column: root.compactLayout ? 0 : 2
                            Layout.columnSpan: root.compactLayout ? 2 : 1
                            spacing: ValoraTheme.spacingSmall

                            ActionButton {
                                visible: ValoraGraphics.updateAvailable
                                icon: ValoraGraphics.updating ? "progress_activity" : "system_update_alt"
                                label: ValoraGraphics.updating ? qsTr("Updating…") : qsTr("Update drivers")
                                emphasized: true
                                enabled: ValoraGraphics.canUpdate
                                onClicked: ValoraGraphics.updateNow()
                            }

                            ActionButton {
                                visible: ValoraGraphics.updateAvailable && ValoraGraphics.updateCommand.length > 0
                                icon: root.copied ? "check" : "content_copy"
                                label: root.copied ? qsTr("Copied") : qsTr("Copy command")
                                enabled: !ValoraGraphics.updating
                                onClicked: {
                                    Quickshell.clipboardText = ValoraGraphics.updateCommand
                                    root.copied = true
                                    copiedTimer.restart()
                                }
                            }
                        }
                    }

                    Text {
                        visible: ValoraGraphics.updateAvailable && ValoraGraphics.packageSummary.length > 0
                        Layout.fillWidth: true
                        text: ValoraGraphics.packageSummary
                        color: ValoraTheme.warning
                        font.pixelSize: 9
                        font.family: "monospace"
                        wrapMode: Text.WordWrap
                    }

                    ValoraSurface {
                        visible: ValoraGraphics.updateStatus !== "idle"
                        Layout.fillWidth: true
                        Layout.preferredHeight: updateStateRow.implicitHeight + ValoraTheme.panelPadding + ValoraTheme.spacingSmall
                        surfaceRadius: ValoraTheme.radiusSmall
                        raised: false
                        showSheen: false
                        border.color: Qt.rgba(root.updateResultColor.r, root.updateResultColor.g, root.updateResultColor.b, 0.48)
                        showStateRail: true
                        stateRailColor: root.updateResultColor
                        stateRailOpacity: 0.72
                        stateRailWidth: 2
                        stateRailLength: Math.max(18, height - ValoraTheme.spacingLarge * 2)

                        RowLayout {
                            id: updateStateRow
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: ValoraTheme.panelPadding
                            anchors.rightMargin: ValoraTheme.panelPadding
                            spacing: ValoraTheme.spacing

                            ValoraIcon {
                                text: root.updateResultIcon
                                iconSize: 17
                                color: root.updateResultColor
                            }

                            Text {
                                Layout.fillWidth: true
                                text: root.updateResultText
                                color: root.updateResultColor
                                font.pixelSize: 9
                                lineHeight: 1.15
                                wrapMode: Text.WordWrap
                            }
                        }
                    }

                    ValoraSurface {
                        visible: ValoraGraphics.updateAvailable && ValoraGraphics.updateCommand.length > 0
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        surfaceRadius: ValoraTheme.radiusSmall
                        raised: false
                        showSheen: false
                        border.color: ValoraTheme.borderFaint

                        Text {
                            anchors.fill: parent
                            anchors.leftMargin: ValoraTheme.panelPadding
                            anchors.rightMargin: ValoraTheme.panelPadding
                            verticalAlignment: Text.AlignVCenter
                            text: ValoraGraphics.updateCommand
                            color: ValoraTheme.text
                            font.pixelSize: 9
                            font.family: "monospace"
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            ValoraSurface {
                visible: ValoraGraphics.notes.length > 0 && !ValoraGraphics.updateAvailable
                Layout.fillWidth: true
                Layout.preferredHeight: noteText.implicitHeight + ValoraTheme.panelPadding * 2
                surfaceRadius: ValoraTheme.radiusSmall
                raised: false
                showSheen: false
                border.color: ValoraTheme.borderFaint

                Text {
                    id: noteText
                    anchors.fill: parent
                    anchors.margins: ValoraTheme.panelPadding
                    text: ValoraGraphics.notes
                    color: ValoraTheme.textMuted
                    font.pixelSize: 9
                    lineHeight: 1.16
                    wrapMode: Text.WordWrap
                }
            }
        }
    }

    component SectionLabel: Text {
        Layout.topMargin: ValoraTheme.spacingSmall
        Layout.leftMargin: ValoraTheme.spacingTiny
        text: ""
        color: ValoraTheme.textFaint
        font.pixelSize: 9
        font.weight: Font.DemiBold
        font.letterSpacing: 1.0
    }

    component HardwareDivider: Rectangle {
        height: 1
        x: ValoraTheme.panelPadding
        width: parent ? Math.max(0, parent.width - ValoraTheme.panelPadding * 2) : 0
        color: ValoraTheme.borderFaint
    }

    component HardwareRow: Item {
        id: hardwareRow

        property string icon: "info"
        property string label: ""
        property string value: ""

        height: 52

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: ValoraTheme.panelPadding
            anchors.rightMargin: ValoraTheme.panelPadding
            spacing: ValoraTheme.spacing

            ValoraIcon {
                text: hardwareRow.icon
                iconSize: 16
                color: ValoraTheme.textMuted
            }

            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: hardwareRow.label
                color: ValoraTheme.text
                font.pixelSize: 10
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            Text {
                Layout.minimumWidth: 0
                // Long GPU/driver strings must not crowd the left-hand label.
                Layout.preferredWidth: hardwareRow.width < 600
                    ? Math.min(180, hardwareRow.width * 0.43)
                    : Math.min(520, implicitWidth)
                text: hardwareRow.value
                color: ValoraTheme.textMuted
                font.pixelSize: 10
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideRight
            }
        }
    }

    component InfoCard: ValoraSurface {
        id: infoCard

        property string icon: "info"
        property string label: ""
        property string value: ""

        Layout.fillWidth: true
        Layout.preferredHeight: 82
        surfaceRadius: ValoraTheme.radiusSmall
        raised: false
        showSheen: false
        border.color: ValoraTheme.borderFaint

        RowLayout {
            anchors.fill: parent
            anchors.margins: ValoraTheme.panelPadding
            spacing: ValoraTheme.spacing

            ValoraSurface {
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                surfaceRadius: ValoraTheme.radiusSmall
                raised: false
                active: true
                showSheen: false

                ValoraIcon {
                    anchors.centerIn: parent
                    text: infoCard.icon
                    iconSize: 19
                    color: ValoraTheme.accent
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: ValoraTheme.spacingTiny

                Text {
                    text: infoCard.label
                    color: ValoraTheme.textFaint
                    font.pixelSize: 9
                    font.weight: Font.DemiBold
                }

                Text {
                    Layout.fillWidth: true
                    text: infoCard.value
                    color: ValoraTheme.text
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
            }
        }
    }

    component ActionButton: FocusScope {
        id: button

        property string icon: ""
        property string label: ""
        property bool emphasized: false
        signal clicked()

        implicitWidth: buttonRow.implicitWidth + 22
        implicitHeight: 36
        activeFocusOnTab: enabled
        opacity: enabled ? 1 : ValoraMotion.disabledOpacity

        ValoraSurface {
            anchors.fill: parent
            surfaceRadius: ValoraTheme.radiusSmall
            raised: false
            active: button.emphasized
            hovered: actionMouse.containsMouse || button.activeFocus
            pressed: actionMouse.pressed
            interactive: true
            transparentIdle: !button.emphasized && !hovered
            hoverScale: 1
            pressedScale: 1
            showSheen: false
            border.color: button.emphasized
                ? ValoraTheme.accentBorder
                : hovered ? ValoraTheme.borderStrong : ValoraTheme.borderFaint

            RowLayout {
                id: buttonRow
                anchors.centerIn: parent
                spacing: ValoraTheme.spacingSmall

                ValoraIcon {
                    text: button.icon
                    iconSize: 15
                    color: button.emphasized ? ValoraTheme.accent : ValoraTheme.textMuted
                }

                Text {
                    text: button.label
                    color: button.emphasized ? ValoraTheme.text : ValoraTheme.textMuted
                    font.pixelSize: 9
                    font.weight: Font.DemiBold
                }
            }
        }

        MouseArea {
            id: actionMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: button.enabled
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onPressed: button.forceActiveFocus()
            onClicked: button.clicked()
        }

        Keys.onPressed: event => {
            if (button.enabled && (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
                button.clicked()
                event.accepted = true
            }
        }
    }
}
