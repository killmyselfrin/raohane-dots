pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

import qs.modules.valora.config
import qs.modules.valora.services

Item {
    id: root

    property string selectedRestorePath: ""

    readonly property bool compactLayout: width < 760
    readonly property color statusColor: ValoraBackup.busy
        ? ValoraTheme.info
        : ValoraBackup.lastSucceeded ? ValoraTheme.success : ValoraTheme.critical

    function shortPath(path: string): string {
        const clean = ValoraPaths.cleanPath(path)
        if (clean.length <= 62)
            return clean
        return "…" + clean.substring(clean.length - 61)
    }

    FileDialog {
        id: exportDialog
        title: qsTr("Save Valora backup")
        fileMode: FileDialog.SaveFile
        currentFolder: Qt.resolvedUrl("file://" + (ValoraPaths.downloads || ValoraPaths.home))
        defaultSuffix: "valora-backup"
        nameFilters: [qsTr("Valora backup (*.valora-backup)"), qsTr("All files (*)")]
        onAccepted: ValoraBackup.exportBackup(selectedFile)
    }

    FileDialog {
        id: restoreDialog
        title: qsTr("Choose Valora backup")
        fileMode: FileDialog.OpenFile
        currentFolder: Qt.resolvedUrl("file://" + (ValoraPaths.downloads || ValoraPaths.home))
        nameFilters: [qsTr("Valora backup (*.valora-backup)"), qsTr("All files (*)")]
        onAccepted: root.selectedRestorePath = ValoraPaths.cleanPath(selectedFile)
    }

    Flickable {
        id: backupFlick
        anchors.fill: parent
        contentWidth: width
        contentHeight: pageColumn.implicitHeight + ValoraTheme.panelPadding * 3
        clip: true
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
            id: pageColumn

            y: ValoraTheme.spacingLarge
            width: Math.min(
                Math.max(0, parent.width - (root.compactLayout ? ValoraTheme.panelPadding * 2 : 40)),
                900
            )
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: ValoraTheme.spacingLarge

            Text {
                Layout.fillWidth: true
                text: qsTr("Save the complete Valora-owned setup as one portable file, then restore it after a reinstall or on another machine.")
                color: ValoraTheme.textMuted
                font.pixelSize: 9
                lineHeight: 1.2
                wrapMode: Text.WordWrap
            }

            ValoraSurface {
                Layout.fillWidth: true
                Layout.preferredHeight: 90
                surfaceRadius: ValoraTheme.radiusLarge
                raised: false
                showSheen: false
                border.color: ValoraTheme.borderFaint
                showStateRail: true
                stateRailColor: ValoraTheme.accent
                stateRailOpacity: 0.62
                stateRailWidth: 3
                stateRailLength: 46

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: ValoraTheme.panelPadding + ValoraTheme.spacingSmall
                    anchors.rightMargin: ValoraTheme.panelPadding
                    spacing: ValoraTheme.spacingLarge

                    ValoraSurface {
                        Layout.preferredWidth: 42
                        Layout.preferredHeight: 42
                        surfaceRadius: ValoraTheme.radiusSmall
                        raised: false
                        active: true
                        showSheen: false

                        ValoraIcon {
                            anchors.centerIn: parent
                            text: "inventory_2"
                            iconSize: 21
                            fill: 0.8
                            color: ValoraTheme.accent
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: ValoraTheme.spacingTiny

                        Text {
                            Layout.fillWidth: true
                            text: qsTr("What is included")
                            color: ValoraTheme.text
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }

                        Text {
                            Layout.fillWidth: true
                            text: qsTr("Wallpaper and lock wallpaper · theme and accent · keybinds · motion · bar and dock · monitor profiles · integrations · profile · notification/autostart/theme catalogs")
                            color: ValoraTheme.textMuted
                            font.pixelSize: 8
                            lineHeight: 1.16
                            maximumLineCount: 3
                            elide: Text.ElideRight
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: root.compactLayout ? 1 : 2
                columnSpacing: ValoraTheme.spacing
                rowSpacing: ValoraTheme.spacing

                ToolPanel {
                    id: exportPanel
                    Layout.fillWidth: true
                    icon: "archive"
                    title: qsTr("Create backup")
                    detail: qsTr("Current external wallpaper and avatar files are copied into the archive so the backup stays portable.")

                    ActionButton {
                        Layout.alignment: Qt.AlignLeft
                        icon: "save"
                        label: ValoraBackup.busy && ValoraBackup.operation === "export"
                            ? qsTr("Saving…")
                            : qsTr("Export backup")
                        emphasized: true
                        enabled: !ValoraBackup.busy
                        onTriggered: exportDialog.open()
                    }
                }

                ToolPanel {
                    id: restorePanel
                    Layout.fillWidth: true
                    icon: "settings_backup_restore"
                    title: qsTr("Restore backup")
                    detail: qsTr("Choose a backup first. Nothing is replaced until you explicitly press Restore selected backup.")

                    RowLayout {
                        Layout.alignment: Qt.AlignLeft
                        spacing: ValoraTheme.spacingSmall

                        ActionButton {
                            icon: "folder_open"
                            label: qsTr("Choose backup")
                            emphasized: root.selectedRestorePath.length === 0
                            enabled: !ValoraBackup.busy
                            onTriggered: restoreDialog.open()
                        }

                        ActionButton {
                            visible: root.selectedRestorePath.length > 0
                            icon: "restore"
                            label: ValoraBackup.busy && ValoraBackup.operation === "restore"
                                ? qsTr("Restoring…")
                                : qsTr("Restore selected")
                            emphasized: true
                            enabled: !ValoraBackup.busy
                            onTriggered: ValoraBackup.restoreBackup(root.selectedRestorePath)
                        }
                    }
                }
            }

            ValoraSurface {
                visible: root.selectedRestorePath.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: 62
                surfaceRadius: ValoraTheme.radiusSmall
                raised: false
                showSheen: false
                border.color: ValoraTheme.borderFaint
                showStateRail: true
                stateRailColor: ValoraTheme.accent
                stateRailOpacity: 0.54
                stateRailWidth: 2
                stateRailLength: 28

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: ValoraTheme.panelPadding
                    anchors.rightMargin: ValoraTheme.spacing
                    spacing: ValoraTheme.spacing

                    ValoraIcon {
                        text: "description"
                        iconSize: 18
                        color: ValoraTheme.textMuted
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        Text {
                            text: qsTr("Selected backup")
                            color: ValoraTheme.text
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.shortPath(root.selectedRestorePath)
                            color: ValoraTheme.textFaint
                            font.pixelSize: 8
                            elide: Text.ElideMiddle
                        }
                    }

                    ValoraIconButton {
                        buttonSize: 32
                        iconSize: 14
                        icon: "close"
                        transparentIdle: true
                        showSheen: false
                        hoverScale: 1
                        pressedScale: 1
                        onClicked: root.selectedRestorePath = ""
                    }
                }
            }

            ValoraSurface {
                visible: ValoraBackup.statusMessage.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: 78
                surfaceRadius: ValoraTheme.radiusSmall
                raised: false
                showSheen: false
                border.color: Qt.rgba(root.statusColor.r, root.statusColor.g, root.statusColor.b, 0.48)
                showStateRail: true
                stateRailColor: root.statusColor
                stateRailOpacity: 0.72
                stateRailWidth: 3
                stateRailLength: 34

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: ValoraTheme.panelPadding
                    anchors.rightMargin: ValoraTheme.panelPadding
                    spacing: ValoraTheme.spacing

                    ValoraSurface {
                        Layout.preferredWidth: 38
                        Layout.preferredHeight: 38
                        surfaceRadius: ValoraTheme.radiusSmall
                        raised: false
                        active: ValoraBackup.busy || ValoraBackup.lastSucceeded
                        showSheen: false
                        border.color: Qt.rgba(root.statusColor.r, root.statusColor.g, root.statusColor.b, 0.38)

                        ValoraIcon {
                            anchors.centerIn: parent
                            text: ValoraBackup.busy
                                ? "progress_activity"
                                : ValoraBackup.lastSucceeded ? "check_circle" : "error"
                            iconSize: 19
                            fill: ValoraBackup.lastSucceeded ? 1 : 0
                            color: root.statusColor

                            RotationAnimation on rotation {
                                running: ValoraBackup.busy
                                from: 0
                                to: 360
                                duration: 1000
                                loops: Animation.Infinite
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: ValoraTheme.spacingTiny

                        Text {
                            Layout.fillWidth: true
                            text: ValoraBackup.statusMessage
                            color: ValoraTheme.text
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                        }

                        Text {
                            Layout.fillWidth: true
                            text: ValoraBackup.detailMessage
                            color: ValoraTheme.textMuted
                            font.pixelSize: 8
                            lineHeight: 1.15
                            maximumLineCount: 2
                            wrapMode: Text.WordWrap
                            elide: Text.ElideRight
                        }
                    }

                    ActionButton {
                        visible: ValoraBackup.lastSucceeded && ValoraBackup.operation === "restore"
                        icon: "restart_alt"
                        label: qsTr("Restart Valora")
                        emphasized: true
                        onTriggered: ValoraBackup.restartShell()
                    }
                }
            }

            ValoraDivider {
                Layout.fillWidth: true
                color: ValoraTheme.borderFaint
            }

            Text {
                Layout.fillWidth: true
                text: qsTr("Before every restore, Valora automatically stores your current configuration in ~/.local/state/valora/restore-points.")
                color: ValoraTheme.textFaint
                font.pixelSize: 8
                lineHeight: 1.18
                wrapMode: Text.WordWrap
            }
        }
    }

    component ToolPanel: ValoraSurface {
        id: toolPanel

        required property string icon
        required property string title
        required property string detail
        default property alias body: bodyColumn.data

        Layout.preferredHeight: 174
        surfaceRadius: ValoraTheme.radiusLarge
        raised: false
        showSheen: false
        border.color: ValoraTheme.borderFaint
        showStateRail: true
        stateRailColor: ValoraTheme.accent
        stateRailOpacity: 0.56
        stateRailWidth: 3
        stateRailLength: Math.max(34, height - ValoraTheme.panelPadding * 3)

        ColumnLayout {
            id: bodyColumn
            anchors.fill: parent
            anchors.leftMargin: ValoraTheme.panelPadding + ValoraTheme.spacingSmall
            anchors.rightMargin: ValoraTheme.panelPadding
            anchors.topMargin: ValoraTheme.panelPadding
            anchors.bottomMargin: ValoraTheme.panelPadding
            spacing: ValoraTheme.spacingSmall

            RowLayout {
                Layout.fillWidth: true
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
                        text: toolPanel.icon
                        iconSize: 19
                        fill: 0.55
                        color: ValoraTheme.accent
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: toolPanel.title
                    color: ValoraTheme.text
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }
            }

            Text {
                Layout.fillWidth: true
                text: toolPanel.detail
                color: ValoraTheme.textMuted
                font.pixelSize: 9
                lineHeight: 1.16
                wrapMode: Text.WordWrap
            }

            Item { Layout.fillHeight: true }
        }
    }

    component ActionButton: FocusScope {
        id: actionButton

        required property string icon
        required property string label
        property bool emphasized: false
        signal triggered()

        implicitWidth: actionRow.implicitWidth + 24
        implicitHeight: 36
        activeFocusOnTab: enabled
        opacity: enabled ? 1 : ValoraMotion.disabledOpacity

        ValoraSurface {
            anchors.fill: parent
            surfaceRadius: ValoraTheme.radiusSmall
            active: actionButton.emphasized
            transparentIdle: !actionButton.emphasized && !hovered
            raised: false
            showSheen: false
            interactive: actionButton.enabled
            hovered: actionMouse.containsMouse || actionButton.activeFocus
            pressed: actionMouse.pressed
            hoverScale: 1
            pressedScale: 1
            border.color: actionButton.emphasized ? ValoraTheme.accentBorder
                : hovered ? ValoraTheme.borderStrong : ValoraTheme.borderFaint

            RowLayout {
                id: actionRow
                anchors.centerIn: parent
                spacing: ValoraTheme.spacingSmall

                ValoraIcon {
                    text: actionButton.icon
                    iconSize: 14
                    fill: actionButton.emphasized || actionMouse.containsMouse || actionButton.activeFocus ? 1 : 0
                    color: actionButton.emphasized ? ValoraTheme.accent : ValoraTheme.textMuted
                }

                Text {
                    text: actionButton.label
                    color: actionButton.emphasized ? ValoraTheme.text : ValoraTheme.textMuted
                    font.pixelSize: 9
                    font.weight: Font.DemiBold
                }
            }
        }

        MouseArea {
            id: actionMouse
            anchors.fill: parent
            enabled: actionButton.enabled
            hoverEnabled: true
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onPressed: actionButton.forceActiveFocus()
            onClicked: actionButton.triggered()
        }

        Keys.onPressed: event => {
            if (!actionButton.enabled)
                return
            if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                actionButton.triggered()
                event.accepted = true
            }
        }
    }
}
