pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.raohane.config
import qs.modules.raohane.services

RaohaneSurface {
    id: root

    property bool showEditorLink: false
    property bool embedded: false
    readonly property int padding: embedded ? 0 : RaohaneTheme.spacingLarge
    readonly property bool adaptive: RaohaneConfig.wallpaperAdaptiveTheme
    readonly property bool waiting: adaptive && RaohaneWallpapers.palettePending
    readonly property bool failed: adaptive && !waiting && RaohaneWallpapers.paletteFailed
    readonly property bool fallback: adaptive && !waiting && !RaohaneTheme.wallpaperAdaptiveThemeActive
    readonly property bool compact: width < 440

    implicitHeight: content.implicitHeight + 2 * padding
    surfaceRadius: RaohaneTheme.radiusLarge
    transparentIdle: embedded
    showInnerRim: !embedded
    idleColor: embedded ? "transparent" : RaohaneTheme.surfaceSubtle
    idleBorderColor: RaohaneTheme.borderFaint
    showSheen: false

    ColumnLayout {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: root.padding
        spacing: RaohaneTheme.spacing

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: qsTr("Active shell colors")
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

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                wrapMode: Text.WordWrap
                font.pixelSize: RaohaneTheme.typeLabel
                color: RaohaneTheme.textMuted
                text: !root.adaptive ? qsTr("Using the base theme and your manual colors.")
                    : root.waiting ? qsTr("Reading wallpaper colors…")
                    : root.failed ? qsTr("Could not read the wallpaper. Keeping the last colors.")
                    : root.fallback ? qsTr("No palette for this theme. Check Matugen and the wallpaper, then retry.")
                    : qsTr("Material You follows your wallpaper. Manual colors take priority.")
            }
            RaohaneIconButton {
                visible: root.fallback || root.failed
                icon: "refresh"
                Accessible.name: qsTr("Retry palette extraction")
                onClicked: RaohaneWallpapers.queueWallpaperPalette()
            }
            RaohaneIconButton {
                visible: root.showEditorLink
                icon: "palette"
                Accessible.name: qsTr("Edit Material You colors")
                onClicked: RaohaneSettingsRouter.request("themes", "")
            }
        }
    }
}
