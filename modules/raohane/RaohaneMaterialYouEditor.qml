pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import qs.modules.raohane.config
import qs.modules.raohane.services

Item {
    id: root
    property string selectedMode: RaohaneTheme.dark ? "dark" : "light"
    property string selectedRole: "primary"
    property string roleFilter: ""

    readonly property var groups: [
        { title: qsTr("Primary"), roles: ["primary", "on_primary", "primary_container", "on_primary_container", "primary_fixed", "primary_fixed_dim", "on_primary_fixed", "on_primary_fixed_variant"] },
        { title: qsTr("Secondary"), roles: ["secondary", "on_secondary", "secondary_container", "on_secondary_container", "secondary_fixed", "secondary_fixed_dim", "on_secondary_fixed", "on_secondary_fixed_variant"] },
        { title: qsTr("Tertiary"), roles: ["tertiary", "on_tertiary", "tertiary_container", "on_tertiary_container", "tertiary_fixed", "tertiary_fixed_dim", "on_tertiary_fixed", "on_tertiary_fixed_variant"] },
        { title: qsTr("Surfaces"), roles: ["background", "on_background", "surface", "on_surface", "surface_variant", "on_surface_variant", "surface_dim", "surface_bright", "surface_container_lowest", "surface_container_low", "surface_container", "surface_container_high", "surface_container_highest"] },
        { title: qsTr("Status & borders"), roles: ["error", "on_error", "error_container", "on_error_container", "outline", "outline_variant", "inverse_surface", "inverse_on_surface", "inverse_primary", "scrim", "shadow", "surface_tint"] }
    ]

    function overrides(): var {
        return RaohaneConfig.sanitizeStyle(RaohaneConfig.style).materialOverrides
    }
    function filteredRoles(roles: var): var {
        const query = root.roleFilter.trim().toLowerCase()
        return query.length === 0
            ? roles
            : roles.filter(role => role.replace(/_/g, " ").toLowerCase().includes(query))
    }
    function colorFor(role: string): color {
        const manual = root.overrides()[role]
        if (manual) return manual
        const palette = RaohaneConfig.wallpaperAdaptivePalette
        const modePalette = palette && palette[root.selectedMode] ? palette[root.selectedMode] : ({})
        if (RaohaneConfig.wallpaperAdaptiveTheme && modePalette[role])
            return modePalette[role]
        // Use the same fallback as the shell when a generated role is absent.
        const token = role.replace(/_([a-z])/g, (_, letter) => letter.toUpperCase())
        const aliases = {
            primary: "accent", on_primary: "onAccent", secondary: "accentSecondary",
            on_secondary: "onAccentSecondary", tertiary: "accentBlue", on_tertiary: "onAccentBlue",
            on_surface: "text", on_surface_variant: "textMuted", surface_variant: "surfaceSubtle",
            outline: "borderStrong", outline_variant: "borderFaint", surface_tint: "accent",
            shadow: "surfaceDeep", scrim: "surfaceDeep"
        }
        return RaohaneTheme[aliases[role] ?? token] ?? RaohaneTheme.text
    }
    function writeOverrides(next): void {
        const style = Object.assign({}, RaohaneConfig.style, { materialOverrides: next })
        RaohaneConfig.style = RaohaneConfig.sanitizeStyle(style)
    }
    function setRoleColor(role: string, value: string): void {
        const hex = String(value ?? "")
        if (!/^#[0-9a-fA-F]{6}$/.test(hex)) return
        const next = Object.assign({}, root.overrides())
        next[role] = hex.toLowerCase()
        root.writeOverrides(next)
    }
    function clearRoleColor(role: string): void {
        const next = Object.assign({}, root.overrides())
        delete next[role]
        root.writeOverrides(next)
    }

    Component.onCompleted: {
        if (RaohaneConfig.wallpaperPaletteProvider !== "matugen")
            RaohaneConfig.wallpaperPaletteProvider = "matugen"
    }

    ColorDialog {
        id: picker
        title: qsTr("Edit Material You color")
        selectedColor: root.colorFor(root.selectedRole)
        onAccepted: root.setRoleColor(root.selectedRole, selectedColor.toString())
    }

    Flickable {
        anchors.fill: parent
        contentWidth: width
        contentHeight: page.implicitHeight + 40
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: page
            width: parent.width
            spacing: 18

            GridLayout {
                id: studioHeader
                readonly property bool compact: width < 430
                columns: compact ? 1 : 2
                Layout.fillWidth: true
                Layout.leftMargin: 20
                Layout.rightMargin: 20
                Layout.topMargin: 18
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3
                    Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Material You Studio"); color: RaohaneTheme.text; font.pixelSize: 22; font.weight: Font.DemiBold }
                    Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("A complete semantic color system for the whole shell."); color: RaohaneTheme.textMuted; font.pixelSize: 12 }
                }
                Controls.Button {
                    Layout.alignment: studioHeader.compact ? Qt.AlignLeft : Qt.AlignRight
                    text: qsTr("Reset overrides")
                    enabled: Object.keys(root.overrides()).length > 0
                    onClicked: root.writeOverrides({})
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: 20
                Layout.rightMargin: 20
                radius: 18
                color: RaohaneTheme.surfaceRaised
                border.color: RaohaneTheme.border
                implicitHeight: sourcePanel.implicitHeight + 28
                ColumnLayout {
                    id: sourcePanel
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 8
                    RowLayout {
                        Layout.fillWidth: true
                        Text { Layout.fillWidth: true; text: qsTr("Color source"); color: RaohaneTheme.text; font.pixelSize: 14; font.weight: Font.DemiBold }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: qsTr("MATUGEN")
                            color: RaohaneTheme.accent
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                        }
                    }
                    Controls.Switch {
                        Layout.fillWidth: true
                        text: qsTr("Wallpaper adaptive theme")
                        checked: RaohaneConfig.wallpaperAdaptiveTheme
                        onToggled: RaohaneConfig.wallpaperAdaptiveTheme = checked
                    }
                    Text {
                        Layout.fillWidth: true
                        text: RaohaneConfig.wallpaperAdaptiveTheme
                            ? qsTr("Matugen generates the full dark and light Material You schemes from your wallpaper. Manual role overrides have priority.")
                            : qsTr("Enable adaptive colors to let Matugen apply wallpaper-derived semantic roles across Raohane.")
                        color: RaohaneTheme.textMuted
                        font.pixelSize: 11
                        wrapMode: Text.WordWrap
                    }
                }
            }

            RaohaneShellColors {
                Layout.fillWidth: true
                Layout.leftMargin: 20
                Layout.rightMargin: 20
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: 20
                Layout.rightMargin: 20
                radius: 20
                color: RaohaneTheme.surfaceRaised
                border.color: RaohaneTheme.border
                implicitHeight: preview.implicitHeight + 28
                ColumnLayout {
                    id: preview
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10
                    GridLayout {
                        id: previewHeader
                        readonly property bool compact: width < 330
                        columns: compact ? 2 : 3
                        columnSpacing: 6
                        Layout.fillWidth: true
                        Text {
                            Layout.fillWidth: true
                            Layout.columnSpan: previewHeader.compact ? 2 : 1
                            text: qsTr("Live preview")
                            color: RaohaneTheme.text
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                            wrapMode: Text.WordWrap
                        }
                        Controls.Button {
                            Layout.fillWidth: previewHeader.compact
                            Layout.minimumWidth: 0
                            text: qsTr("Dark")
                            checkable: true
                            checked: root.selectedMode === "dark"
                            onClicked: root.selectedMode = "dark"
                        }
                        Controls.Button {
                            Layout.fillWidth: previewHeader.compact
                            Layout.minimumWidth: 0
                            text: qsTr("Light")
                            checkable: true
                            checked: root.selectedMode === "light"
                            onClicked: root.selectedMode = "light"
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 126
                        radius: 16
                        color: root.colorFor("surface")
                        border.color: root.colorFor("outline_variant")
                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 12
                            Rectangle {
                                visible: preview.width >= 390
                                Layout.preferredWidth: 82
                                Layout.fillHeight: true
                                radius: 13
                                color: root.colorFor("primary_container")
                                Column {
                                    anchors.centerIn: parent
                                    spacing: 5
                                    Rectangle { width: 30; height: 5; radius: 3; color: root.colorFor("on_primary_container") }
                                    Rectangle { width: 42; height: 5; radius: 3; color: root.colorFor("on_primary_container"); opacity: 0.55 }
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Your color system"); color: root.colorFor("on_surface"); font.pixelSize: 15; font.weight: Font.DemiBold }
                                Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Surfaces, hierarchy and semantic accents"); color: root.colorFor("on_surface_variant"); font.pixelSize: 11 }
                                RowLayout {
                                    spacing: 6
                                    Repeater {
                                        model: ["primary", "secondary", "tertiary", "error"]
                                        delegate: Rectangle {
                                            required property string modelData
                                            Layout.preferredWidth: preview.width < 390 ? 24 : 30
                                            Layout.preferredHeight: 20
                                            radius: 7
                                            color: root.colorFor(modelData)
                                        }
                                    }
                                }
                            }
                            Rectangle {
                                Layout.preferredWidth: 82
                                Layout.preferredHeight: 36
                                radius: 11
                                color: root.colorFor("primary")
                                Text { anchors.centerIn: parent; text: qsTr("Aa"); color: root.colorFor("on_primary"); font.pixelSize: 11; font.weight: Font.DemiBold }
                            }
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Changes are saved to native.json and immediately update components using the shared theme roles.")
                        color: RaohaneTheme.textFaint
                        font.pixelSize: 10
                        wrapMode: Text.WordWrap
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 20
                Layout.rightMargin: 20
                spacing: 12
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: qsTr("Semantic color roles"); color: RaohaneTheme.text; font.pixelSize: 16; font.weight: Font.DemiBold }
                    Item { Layout.fillWidth: true }
                    Text { text: qsTr("%1 custom").arg(Object.keys(root.overrides()).length); color: RaohaneTheme.textMuted; font.pixelSize: 11 }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Controls.TextField {
                        id: roleSearch
                        Layout.fillWidth: true
                        placeholderText: qsTr("Search semantic roles")
                        text: root.roleFilter
                        selectByMouse: true
                        onTextChanged: root.roleFilter = text
                    }
                    Controls.ToolButton {
                        visible: root.roleFilter.length > 0
                        text: qsTr("Clear")
                        onClicked: { roleSearch.clear(); roleSearch.forceActiveFocus() }
                    }
                }
                Repeater {
                    model: root.groups
                    delegate: ColumnLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        visible: root.filteredRoles(modelData.roles).length > 0
                        spacing: 8
                        Text { text: modelData.title; color: RaohaneTheme.textMuted; font.pixelSize: 11; font.weight: Font.DemiBold }
                        GridLayout {
                            Layout.fillWidth: true
                            columns: root.width < 760 ? 1 : 2
                            columnSpacing: 10
                            rowSpacing: 8
                            Repeater {
                                model: root.filteredRoles(modelData.roles)
                                delegate: Rectangle {
                                    required property string modelData
                                    Layout.fillWidth: true
                                    implicitHeight: 54
                                    radius: 12
                                    color: RaohaneTheme.surface
                                    border.color: root.overrides()[modelData] ? RaohaneTheme.accent : RaohaneTheme.borderFaint
                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.margins: 8
                                        spacing: 8
                                        Rectangle {
                                            Layout.preferredWidth: 34
                                            Layout.preferredHeight: 34
                                            radius: 9
                                            color: root.colorFor(modelData)
                                            border.color: RaohaneTheme.border
                                        }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1
                                            Text { text: modelData.replace(/_/g, " "); color: RaohaneTheme.text; font.pixelSize: 11; font.weight: Font.Medium }
                                            Text { text: root.overrides()[modelData] ? qsTr("Custom override") : qsTr("Generated / preset"); color: RaohaneTheme.textFaint; font.pixelSize: 9 }
                                        }
                                        Controls.ToolButton {
                                            text: qsTr("Edit")
                                            onClicked: { root.selectedRole = modelData; picker.open() }
                                        }
                                        Controls.ToolButton {
                                            visible: Boolean(root.overrides()[modelData])
                                            text: qsTr("Reset")
                                            onClicked: root.clearRoleColor(modelData)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
