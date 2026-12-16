pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.valora.config
import qs.modules.valora.services

ValoraSurface {
    id: root

    property bool showEditorLink: false
    property bool embedded: false
    readonly property int padding: embedded ? 0 : ValoraTheme.spacingLarge
    readonly property bool adaptive: ValoraConfig.wallpaperAdaptiveTheme
    readonly property bool waiting: adaptive && ValoraWallpapers.palettePending
    readonly property bool failed: adaptive && !waiting && ValoraWallpapers.paletteFailed
    readonly property bool fallback: adaptive && !waiting && !ValoraTheme.wallpaperAdaptiveThemeActive
    readonly property bool compact: width < 440

    implicitHeight: content.implicitHeight + 2 * padding
    surfaceRadius: ValoraTheme.radiusLarge
    transparentIdle: embedded
    showInnerRim: !embedded
    idleColor: embedded ? "transparent" : ValoraTheme.surfaceSubtle
    idleBorderColor: ValoraTheme.borderFaint
    showSheen: false

    ColumnLayout {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: root.padding
        spacing: ValoraTheme.spacing

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: qsTr("Active shell colors")
                font.pixelSize: ValoraTheme.typeBody
                font.weight: Font.DemiBold
                color: ValoraTheme.text
                elide: Text.ElideRight
            }
            Row {
                spacing: 3
                Repeater {
                    model: [ValoraTheme.background, ValoraTheme.surfaceRaised, ValoraTheme.accent,
                            ValoraTheme.accentSecondary, ValoraTheme.accentBlue, ValoraTheme.text]
                    delegate: Rectangle {
                        required property color modelData
                        width: root.compact ? 14 : 22
                        height: 18
                        radius: 6
                        color: modelData
                        border.color: ValoraTheme.borderStrong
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
                font.pixelSize: ValoraTheme.typeLabel
                color: ValoraTheme.textMuted
                text: !root.adaptive ? qsTr("Using the base theme and your manual colors.")
                    : root.waiting ? qsTr("Reading wallpaper colors…")
                    : root.failed ? qsTr("Could not read the wallpaper. Keeping the last colors.")
                    : root.fallback ? qsTr("No palette for this theme. Check Matugen and the wallpaper, then retry.")
                    : qsTr("Material You follows your wallpaper. Manual colors take priority.")
            }
            ValoraIconButton {
                visible: root.fallback || root.failed
                icon: "refresh"
                Accessible.name: qsTr("Retry palette extraction")
                onClicked: ValoraWallpapers.queueWallpaperPalette()
            }
            ValoraIconButton {
                visible: root.showEditorLink
                icon: "palette"
                Accessible.name: qsTr("Edit Material You colors")
                onClicked: ValoraSettingsRouter.request("themes", "")
            }
        }
    }
}
