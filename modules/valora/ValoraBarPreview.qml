pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import qs.modules.valora.config

ValoraSurface {
    id: root

    property string orientation: ValoraConfig.barVertical ? "vertical" : "horizontal"

    readonly property bool vertical: orientation === "vertical"
    readonly property var sourceLayout: vertical
        ? ValoraConfig.barVerticalModuleLayout
        : ValoraConfig.barModuleLayout
    readonly property var layout: ValoraBarModuleRegistry.sanitizeLayout(sourceLayout, orientation)

    implicitHeight: vertical ? 220 : 76
    surfaceRadius: ValoraTheme.radiusLarge
    raised: false
    transparentIdle: true
    showSheen: false
    showInnerRim: false
    border.color: "transparent"
    clip: true

    Item {
        anchors.fill: parent
        anchors.margins: root.vertical ? 14 : 6

        ValoraSurface {
            id: horizontalBar
            visible: !root.vertical
            anchors {
                left: parent.left
                right: parent.right
                top: !ValoraConfig.barBottom ? parent.top : undefined
                bottom: ValoraConfig.barBottom ? parent.bottom : undefined
                topMargin: 0
                bottomMargin: 0
            }
            height: Math.max(42, Math.min(64, ValoraConfig.barHeight + 10))
            surfaceRadius: Math.max(0, Math.min(ValoraConfig.barRadius, height / 2))
            opacity: ValoraConfig.barOpacity
            raised: ValoraConfig.barShadow
            transparentIdle: !ValoraConfig.barShowBackground
                || !(ValoraConfig.barSurfaceStyle === "panel" || ["halo", "orbit"].includes(ValoraConfig.barStylePreset))
            showSheen: false
            border.color: "transparent"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: Math.max(2, ValoraConfig.barModuleSpacing + 4)

                PreviewZone {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    items: root.layout.left ?? []
                    alignment: Qt.AlignLeft
                }

                PreviewZone {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    items: root.layout.center ?? []
                    alignment: Qt.AlignHCenter
                }

                PreviewZone {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    items: root.layout.right ?? []
                    alignment: Qt.AlignRight
                }
            }
        }

        ValoraSurface {
            id: verticalBar
            visible: root.vertical
            width: 68
            anchors {
                top: parent.top
                bottom: parent.bottom
                left: !ValoraConfig.barRight ? parent.left : undefined
                right: ValoraConfig.barRight ? parent.right : undefined
                leftMargin: ValoraConfig.barRight ? 0 : 12
                rightMargin: ValoraConfig.barRight ? 12 : 0
            }
            surfaceRadius: Math.max(0, Math.min(ValoraConfig.barRadius, width / 2))
            opacity: ValoraConfig.barOpacity
            raised: ValoraConfig.barShadow
            transparentIdle: !ValoraConfig.barShowBackground
                || ValoraConfig.barGroupStyle !== "pills"
            showSheen: false
            border.color: "transparent"

            ColumnLayout {
                anchors.fill: parent
                anchors.topMargin: 10
                anchors.bottomMargin: 10
                spacing: Math.max(2, ValoraConfig.barModuleSpacing + 2)

                VerticalPreviewZone {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    items: root.layout.left ?? []
                    alignment: Qt.AlignTop
                }

                VerticalPreviewZone {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    items: root.layout.center ?? []
                    alignment: Qt.AlignVCenter
                }

                VerticalPreviewZone {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    items: root.layout.right ?? []
                    alignment: Qt.AlignBottom
                }
            }
        }
    }

    component PreviewZone: Item {
        id: zone

        required property var items
        property int alignment: Qt.AlignLeft

        Rectangle {
            anchors.fill: previewRow
            anchors.margins: -5
            radius: Math.min(ValoraConfig.barRadius, height / 2)
            color: ValoraTheme.surface
            visible: zone.items.length > 0 && ValoraConfig.barShowBackground
                && ValoraConfig.barSurfaceStyle !== "panel"
                && !["halo", "orbit"].includes(ValoraConfig.barStylePreset)
                && ValoraConfig.barGroupStyle === "pills"
        }
        Row {
            id: previewRow
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: zone.alignment === Qt.AlignLeft ? parent.left : undefined
            anchors.right: zone.alignment === Qt.AlignRight ? parent.right : undefined
            anchors.horizontalCenter: zone.alignment === Qt.AlignHCenter ? parent.horizontalCenter : undefined
            spacing: 5

            Repeater {
                model: zone.items

                delegate: ModuleGlyph {
                    required property var modelData
                    moduleId: String(modelData)
                    verticalPreview: false
                }
            }
        }
    }

    component VerticalPreviewZone: Item {
        id: zone

        required property var items
        property int alignment: Qt.AlignTop

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: zone.alignment === Qt.AlignTop ? parent.top : undefined
            anchors.bottom: zone.alignment === Qt.AlignBottom ? parent.bottom : undefined
            anchors.verticalCenter: zone.alignment === Qt.AlignVCenter ? parent.verticalCenter : undefined
            spacing: 4

            Repeater {
                model: zone.items

                delegate: ModuleGlyph {
                    required property var modelData
                    moduleId: String(modelData)
                    verticalPreview: true
                }
            }
        }
    }

    component ModuleGlyph: Item {
        id: glyph

        required property string moduleId
        property bool verticalPreview: false
        readonly property bool separator: moduleId === "separator"
        readonly property var definition: ValoraBarModuleRegistry.definition(moduleId)

        width: separator
            ? (verticalPreview ? 26 : (ValoraConfig.barDividerStyle === "space" ? Math.max(9, ValoraConfig.barDividerSpacing) : 9))
            : verticalPreview ? 30
            : moduleId === "workspaces"
                ? Math.min(124, Math.max(34, ValoraConfig.barWorkspaceCount * (ValoraConfig.barWorkspaceStyle === "minimal" ? 12 : 16) + 8))
            : moduleId === "clock"
                ? (ValoraConfig.barShowDate ? 88 : (ValoraConfig.barClockShowSeconds ? 62 : 48))
            : moduleId === "context" ? 58
            : 30
        height: separator
            ? (verticalPreview ? (ValoraConfig.barDividerStyle === "space" ? Math.max(7, ValoraConfig.barDividerSpacing) : 7) : 26)
            : 30

        Rectangle {
            visible: glyph.separator && ValoraConfig.barDividerStyle !== "space"
            anchors.centerIn: parent
            width: ValoraConfig.barDividerStyle === "dot"
                ? 5
                : glyph.verticalPreview ? 22 : 1
            height: ValoraConfig.barDividerStyle === "dot"
                ? 5
                : glyph.verticalPreview ? 1 : 22
            radius: Math.max(1, Math.min(width, height) / 2)
            color: ValoraTheme.borderStrong
            opacity: 0.66
        }

        ValoraSurface {
            visible: !glyph.separator
            anchors.fill: parent
            surfaceRadius: ValoraConfig.barGroupStyle === "segmented" ? 6 : 10
            raised: ValoraConfig.barGroupStyle === "separated" && ValoraConfig.barShadow
            transparentIdle: !ValoraConfig.barShowBackground || ["transparent", "pills"].includes(ValoraConfig.barGroupStyle)
            showSheen: false
            border.color: "transparent"
            color: glyph.moduleId === "context"
                ? ValoraTheme.accentSoft
                : ValoraTheme.surfaceSubtle

            ValoraIcon {
                visible: glyph.verticalPreview || (glyph.moduleId !== "workspaces" && glyph.moduleId !== "clock")
                anchors.centerIn: parent
                text: glyph.definition?.icon ?? "widgets"
                iconSize: 14
                fill: glyph.moduleId === "context" ? 1 : 0
                symbolWeight: glyph.moduleId === "context" ? 540 : 430
                color: glyph.moduleId === "context"
                    ? ValoraTheme.accent
                    : ValoraTheme.textMuted
            }

            Row {
                visible: !glyph.verticalPreview && glyph.moduleId === "workspaces"
                anchors.centerIn: parent
                spacing: ValoraConfig.barWorkspaceStyle === "minimal" ? 4 : 5

                Repeater {
                    model: Math.min(10, ValoraConfig.barWorkspaceCount)

                    delegate: Item {
                        required property int index
                        width: ValoraConfig.barWorkspaceStyle === "numbers" ? 11 : 8
                        height: 14

                        Text {
                            visible: ValoraConfig.barWorkspaceStyle === "numbers"
                            anchors.centerIn: parent
                            text: String(parent.index + 1)
                            color: parent.index === 0 ? ValoraTheme.accent : ValoraTheme.textFaint
                            font.pixelSize: 7
                            font.weight: parent.index === 0 ? Font.DemiBold : Font.Medium
                        }

                        Rectangle {
                            visible: ValoraConfig.barWorkspaceStyle !== "numbers"
                            anchors.centerIn: parent
                            width: parent.index === 0
                                ? (ValoraConfig.barWorkspaceStyle === "minimal" ? 9 : 7)
                                : 4
                            height: ValoraConfig.barWorkspaceStyle === "minimal" ? 2 : 4
                            radius: height / 2
                            color: parent.index === 0 ? ValoraTheme.accent : ValoraTheme.textFaint
                        }
                    }
                }
            }

            Text {
                visible: !glyph.verticalPreview && glyph.moduleId === "clock"
                anchors.centerIn: parent
                text: ValoraConfig.barClock24Hour
                    ? (ValoraConfig.barClockShowSeconds ? "18:42:15" : "18:42")
                    : (ValoraConfig.barClockShowSeconds ? "6:42:15 PM" : "6:42 PM")
                color: ValoraTheme.text
                font.pixelSize: 7
                font.weight: Font.DemiBold
            }
        }
    }
}
