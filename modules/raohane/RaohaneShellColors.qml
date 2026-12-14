pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.raohane.config
import qs.modules.raohane.services

RaohaneSurface {
    id: root

    readonly property string mode: RaohaneWallpapers.colorMode
    readonly property bool material: mode === "material"
    readonly property bool waiting: RaohaneWallpapers.palettePending
    readonly property bool failed: mode !== "preset" && !waiting && RaohaneWallpapers.paletteFailed
    readonly property bool fallback: failed || (material && !waiting && !RaohaneTheme.wallpaperAdaptiveThemeActive)
    readonly property bool compact: width < 440

    implicitHeight: content.implicitHeight + 2 * RaohaneTheme.spacingLarge
    surfaceRadius: RaohaneTheme.radiusLarge
    idleColor: RaohaneTheme.surfaceSubtle
    idleBorderColor: RaohaneTheme.borderFaint
    showSheen: false

    ColumnLayout {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: RaohaneTheme.spacingLarge
        spacing: RaohaneTheme.spacing

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: qsTr("Shell colors")
                font.pixelSize: RaohaneTheme.typeBody
                font.weight: Font.DemiBold
                color: RaohaneTheme.text
                elide: Text.ElideRight
            }
            Row {
                spacing: 3
                Repeater {
                    model: [RaohaneTheme.background, RaohaneTheme.surfaceRaised, RaohaneTheme.accent,
                            RaohaneTheme.accentSecondary, RaohaneTheme.accentBlue, RaohaneTheme.text]
                    delegate: Rectangle {
                        required property color modelData
                        width: root.compact ? 14 : 22
                        height: 18
                        radius: 6
                        color: modelData
                        border.color: RaohaneTheme.borderStrong
                    }
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: root.compact ? 1 : 3
            rowSpacing: RaohaneTheme.spacingSmall
            columnSpacing: RaohaneTheme.spacingSmall
            Repeater {
                model: [
                    { key: "preset", label: qsTr("Theme"), icon: "palette" },
                    { key: "accent", label: qsTr("Wallpaper tint"), icon: "wallpaper" },
                    { key: "material", label: qsTr("Material You"), icon: "auto_awesome" }
                ]
                delegate: RaohaneSurface {
                    id: choice
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.minimumWidth: 0
                    Layout.preferredHeight: root.compact ? 36 : 44
                    active: root.mode === modelData.key
                    activeColor: RaohaneTheme.accent
                    pressedColor: active ? activeColor : RaohaneTheme.surfacePressed
                    activeBorderColor: activeFocus ? RaohaneTheme.onAccent : "transparent"
                    hoverBorderColor: RaohaneTheme.accent
                    surfaceRadius: RaohaneTheme.radiusLarge
                    interactive: true
                    showInnerRim: false
                    showSheen: false
                    hovered: mouse.containsMouse || activeFocus
                    pressed: mouse.pressed
                    activeFocusOnTab: true
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: modelData.label
                    Accessible.checked: active
                    Accessible.onPressAction: choose()
                    function choose(): void {
                        RaohaneWallpapers.selectColorMode(modelData.key)
                    }
                    Keys.onSpacePressed: choose()
                    Keys.onReturnPressed: choose()
                    Keys.onEnterPressed: choose()

                    RowLayout {
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, Math.max(1, parent.width - 12))
                        spacing: RaohaneTheme.spacingSmall
                        RaohaneIcon {
                            text: choice.active ? "check" : choice.modelData.icon
                            iconSize: 16
                            color: choice.active ? RaohaneTheme.onAccent : RaohaneTheme.textMuted
                        }
                        Text {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            text: choice.modelData.label
                            color: choice.active ? RaohaneTheme.onAccent : RaohaneTheme.text
                            font.pixelSize: RaohaneTheme.typeLabel
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                    }
                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: choice.choose()
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: !root.material && (root.mode === "accent" || RaohaneConfig.barChromaticFlow)
            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: root.mode === "accent" ? qsTr("Tint source") : qsTr("Bar gradient source")
                elide: Text.ElideRight
                color: RaohaneTheme.textMuted
                font.pixelSize: RaohaneTheme.typeLabel
            }
            Repeater {
                model: ["builtin", "matugen"]
                delegate: RaohaneSurface {
                    id: provider
                    required property string modelData
                    Layout.preferredWidth: 76
                    Layout.preferredHeight: 30
                    active: RaohaneConfig.wallpaperPaletteProvider === modelData
                    activeFocusOnTab: true
                    hovered: providerMouse.containsMouse || activeFocus
                    hoverBorderColor: RaohaneTheme.accent
                    activeBorderColor: activeFocus ? RaohaneTheme.accent : RaohaneTheme.accentBorder
                    Accessible.role: Accessible.RadioButton
                    Accessible.checked: active
                    Accessible.name: providerLabel.text
                    Accessible.onPressAction: chooseProvider()
                    function chooseProvider(): void {
                        if (!root.material)
                            RaohaneConfig.wallpaperPaletteProvider = modelData
                    }
                    Keys.onSpacePressed: chooseProvider()
                    Keys.onReturnPressed: chooseProvider()
                    Keys.onEnterPressed: chooseProvider()
                    Text {
                        id: providerLabel
                        anchors.centerIn: parent
                        text: provider.modelData === "builtin" ? qsTr("Built-in") : "Matugen"
                        color: RaohaneTheme.text
                        font.pixelSize: RaohaneTheme.typeLabel
                    }
                    MouseArea {
                        id: providerMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: provider.chooseProvider()
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                wrapMode: Text.WordWrap
                font.pixelSize: RaohaneTheme.typeLabel
                color: RaohaneTheme.textMuted
                text: root.mode === "preset" ? qsTr("Using %1 and your saved accent.").arg(RaohaneTheme.presetName)
                    : root.waiting ? qsTr("Reading wallpaper colors…")
                    : root.failed ? qsTr("Could not read the wallpaper. Keeping the last colors.")
                    : root.fallback ? qsTr("No Material You palette for this theme. Check Matugen and the wallpaper, then retry.")
                    : root.material ? qsTr("Matugen · Material You colors are active across the shell.")
                    : qsTr("Wallpaper colors tint the accent and glass. Text keeps the theme contrast.")
            }
            RaohaneIconButton {
                visible: root.fallback
                icon: "refresh"
                Accessible.name: qsTr("Retry palette extraction")
                onClicked: RaohaneWallpapers.queueAdaptiveAccent()
            }
        }
    }
}
