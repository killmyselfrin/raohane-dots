pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Dialogs
import QtQuick.Layouts

import qs.modules.valora.config
import qs.modules.valora.services

ValoraSurface {
    id: root

    property string presetName: ValoraTheme.presetName + " Custom"
    property var pendingExportPreset: null

    readonly property var activePreset: ValoraTheme.activePreset
    readonly property bool activeIsUser: String(activePreset?.source ?? "") === "user"
    readonly property int userPresetCount: ValoraThemeLibrary.userPresets.length

    implicitHeight: managerColumn.implicitHeight + 28
    surfaceRadius: 13
    raised: false
    showSheen: false
    border.color: ValoraTheme.borderFaint

    function slug(value: string): string {
        const clean = String(value ?? "")
            .toLowerCase()
            .replace(/[^a-z0-9]+/g, "-")
            .replace(/^-+|-+$/g, "")
        return clean.length > 0 ? clean : "custom-theme"
    }

    function colorString(value): string {
        return String(value)
    }

    function currentPreset(): var {
        const name = root.presetName.trim().length > 0 ? root.presetName.trim() : qsTr("Custom theme")
        return {
            id: "user-" + root.slug(name),
            name: name,
            description: qsTr("Saved from the current Valora palette"),
            tone: ValoraTheme.dark ? qsTr("Custom · Dark") : qsTr("Custom · Light"),
            dark: ValoraTheme.dark,
            source: "user",
            background: root.colorString(ValoraTheme.background),
            backgroundElevated: root.colorString(ValoraTheme.backgroundElevated),
            surface: root.colorString(ValoraTheme.surface),
            surfaceRaised: root.colorString(ValoraTheme.surfaceRaised),
            surfaceDeep: root.colorString(ValoraTheme.surfaceDeep),
            surfaceSubtle: root.colorString(ValoraTheme.surfaceSubtle),
            surfaceHover: root.colorString(ValoraTheme.surfaceHover),
            surfacePressed: root.colorString(ValoraTheme.surfacePressed),
            border: root.colorString(ValoraTheme.border),
            borderStrong: root.colorString(ValoraTheme.borderStrong),
            borderFaint: root.colorString(ValoraTheme.borderFaint),
            highlight: root.colorString(ValoraTheme.highlight),
            text: root.colorString(ValoraTheme.text),
            textMuted: root.colorString(ValoraTheme.textMuted),
            textFaint: root.colorString(ValoraTheme.textFaint),
            accent: root.colorString(ValoraTheme.accent),
            accentSecondary: root.colorString(ValoraTheme.accentSecondary),
            accentBlue: root.colorString(ValoraTheme.accentBlue),
            success: root.colorString(ValoraTheme.success),
            warning: root.colorString(ValoraTheme.warning),
            critical: root.colorString(ValoraTheme.critical),
            info: root.colorString(ValoraTheme.info)
        }
    }

    function exportActive(): void {
        root.pendingExportPreset = root.activePreset
        exportDialog.open()
    }

    Connections {
        target: ValoraThemePresets

        function onCompleted(operation: string, success: bool, themeId: string, path: string): void {
            if (!success)
                return
            ValoraThemeLibrary.refresh()
            if (operation === "save" && themeId.length > 0)
                ValoraConfig.themePreset = themeId
        }
    }

    FileDialog {
        id: importDialog
        title: qsTr("Import Valora theme")
        fileMode: FileDialog.OpenFile
        currentFolder: Qt.resolvedUrl("file://" + (ValoraPaths.downloads || ValoraPaths.home))
        nameFilters: [qsTr("Valora theme (*.json)"), qsTr("JSON files (*.json)"), qsTr("All files (*)")]
        onAccepted: ValoraThemePresets.importTheme(selectedFile)
    }

    FileDialog {
        id: exportDialog
        title: qsTr("Export Valora theme")
        fileMode: FileDialog.SaveFile
        currentFolder: Qt.resolvedUrl("file://" + (ValoraPaths.downloads || ValoraPaths.home))
        defaultSuffix: "json"
        nameFilters: [qsTr("Valora theme (*.json)"), qsTr("JSON files (*.json)"), qsTr("All files (*)")]
        onAccepted: {
            if (root.pendingExportPreset)
                ValoraThemePresets.exportPreset(root.pendingExportPreset, selectedFile)
            root.pendingExportPreset = null
        }
        onRejected: root.pendingExportPreset = null
    }

    Rectangle {
        anchors {
            left: parent.left
            top: parent.top
            bottom: parent.bottom
            topMargin: 12
            bottomMargin: 12
        }
        width: 3
        radius: 2
        color: ValoraTheme.accent
        opacity: 0.68
    }

    ColumnLayout {
        id: managerColumn

        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: 14
            leftMargin: 17
        }
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 11

            ValoraSurface {
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                surfaceRadius: 11
                active: true
                raised: false
                showSheen: false

                ValoraIcon {
                    anchors.centerIn: parent
                    text: "palette"
                    iconSize: 18
                    fill: 0.75
                    color: ValoraTheme.accent
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    text: qsTr("User presets")
                    color: ValoraTheme.text
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }

                Text {
                    Layout.fillWidth: true
                    text: qsTr("Save, import and export portable Valora color themes")
                    color: ValoraTheme.textMuted
                    font.pixelSize: 9
                    elide: Text.ElideRight
                }
            }

            ValoraSurface {
                implicitWidth: presetCount.implicitWidth + 18
                implicitHeight: 26
                surfaceRadius: 9
                raised: false
                showSheen: false
                border.color: ValoraTheme.borderFaint

                Text {
                    id: presetCount
                    anchors.centerIn: parent
                    text: qsTr("%1 custom").arg(root.userPresetCount)
                    color: ValoraTheme.textMuted
                    font.pixelSize: 8
                    font.weight: Font.DemiBold
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            ValoraSurface {
                Layout.fillWidth: true
                Layout.minimumWidth: 164
                Layout.preferredHeight: 36
                surfaceRadius: 10
                raised: false
                showSheen: false
                active: presetNameInput.activeFocus
                border.color: presetNameInput.activeFocus ? ValoraTheme.accentBorder : ValoraTheme.borderFaint

                TextInput {
                    id: presetNameInput
                    anchors.fill: parent
                    anchors.leftMargin: 11
                    anchors.rightMargin: 11
                    verticalAlignment: TextInput.AlignVCenter
                    text: root.presetName
                    color: ValoraTheme.text
                    selectionColor: ValoraTheme.accentSoft
                    selectedTextColor: ValoraTheme.text
                    font.pixelSize: 9
                    clip: true
                    onTextEdited: root.presetName = text

                    Text {
                        anchors.fill: parent
                        visible: presetNameInput.text.length === 0 && !presetNameInput.activeFocus
                        text: qsTr("Preset name")
                        color: ValoraTheme.textFaint
                        font: presetNameInput.font
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }

            ManagerButton {
                icon: "bookmark_add"
                label: qsTr("Save current")
                emphasized: true
                enabled: !ValoraThemePresets.busy && root.presetName.trim().length > 0
                onTriggered: ValoraThemePresets.savePreset(root.currentPreset())
            }

            ManagerButton {
                icon: "file_open"
                label: qsTr("Import")
                enabled: !ValoraThemePresets.busy
                onTriggered: importDialog.open()
            }

            ManagerButton {
                icon: "download"
                label: qsTr("Export selected")
                enabled: !ValoraThemePresets.busy && !!root.activePreset
                onTriggered: root.exportActive()
            }

            ManagerButton {
                visible: root.activeIsUser
                icon: "delete"
                label: qsTr("Remove")
                enabled: !ValoraThemePresets.busy
                destructive: true
                onTriggered: {
                    const removedId = String(root.activePreset?.id ?? "")
                    ValoraConfig.themePreset = "valora-dark"
                    ValoraThemePresets.removePreset(removedId)
                }
            }
        }

        RowLayout {
            visible: ValoraThemePresets.statusMessage.length > 0
            Layout.fillWidth: true
            spacing: 8

            ValoraIcon {
                text: ValoraThemePresets.busy
                    ? "progress_activity"
                    : ValoraThemePresets.lastSucceeded ? "check_circle" : "error"
                iconSize: 14
                fill: ValoraThemePresets.lastSucceeded ? 1 : 0
                color: ValoraThemePresets.lastSucceeded ? ValoraTheme.accent : ValoraTheme.textMuted
            }

            Text {
                text: ValoraThemePresets.statusMessage
                color: ValoraTheme.textMuted
                font.pixelSize: 8
                font.weight: Font.DemiBold
            }

            Text {
                Layout.fillWidth: true
                text: ValoraThemePresets.detailMessage
                color: ValoraTheme.textFaint
                font.pixelSize: 8
                elide: Text.ElideMiddle
            }
        }
    }

    component ManagerButton: ValoraSurface {
        id: button

        required property string icon
        required property string label
        property bool emphasized: false
        property bool destructive: false
        signal triggered()

        implicitWidth: buttonRow.implicitWidth + 20
        implicitHeight: 36
        surfaceRadius: 10
        raised: false
        active: emphasized
        transparentIdle: !emphasized
        interactive: enabled
        hovered: buttonMouse.containsMouse
        pressed: buttonMouse.pressed
        hoverScale: 1
        pressedScale: 1
        showSheen: false
        border.color: destructive && hovered
            ? ValoraTheme.critical
            : emphasized ? ValoraTheme.accentBorder
            : hovered ? ValoraTheme.borderStrong : ValoraTheme.borderFaint
        opacity: enabled ? 1 : 0.42

        RowLayout {
            id: buttonRow
            anchors.centerIn: parent
            spacing: 6

            ValoraIcon {
                text: button.icon
                iconSize: 14
                fill: button.emphasized ? 1 : 0
                color: button.destructive
                    ? ValoraTheme.critical
                    : button.emphasized ? ValoraTheme.accent : ValoraTheme.textMuted
            }

            Text {
                text: button.label
                color: button.destructive ? ValoraTheme.critical : ValoraTheme.text
                font.pixelSize: 9
                font.weight: Font.DemiBold
            }
        }

        MouseArea {
            id: buttonMouse
            anchors.fill: parent
            enabled: button.enabled
            hoverEnabled: true
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: button.triggered()
        }
    }
}
