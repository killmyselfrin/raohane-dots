pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import qs.modules.valora.config

Item {
    id: root

    readonly property var layout: ValoraQuickControlRegistry.sanitizeLayout(ValoraConfig.quickControlTiles)
    readonly property var availableTiles: ValoraQuickControlRegistry.tileIds.filter(id => root.layout.indexOf(id) < 0)
    readonly property int sliderCount: Number(ValoraConfig.quickSliderBrightness)
        + Number(ValoraConfig.quickSliderVolume)
        + Number(ValoraConfig.quickSliderMic)

    implicitHeight: studioColumn.implicitHeight

    function commit(items): void {
        const sanitized = ValoraQuickControlRegistry.sanitizeLayout(items)
        ValoraConfig.quickControlTiles = sanitized.slice()
    }

    function addTile(id: string): void {
        if (!ValoraQuickControlRegistry.isKnown(id) || root.layout.indexOf(id) >= 0)
            return
        const next = root.layout.slice()
        next.push(id)
        root.commit(next)
    }

    function removeAt(index: int): void {
        if (index < 0 || index >= root.layout.length)
            return
        const next = root.layout.slice()
        next.splice(index, 1)
        root.commit(next)
    }

    function move(index: int, delta: int): void {
        const target = index + delta
        if (index < 0 || index >= root.layout.length || target < 0 || target >= root.layout.length)
            return
        const next = root.layout.slice()
        const item = next.splice(index, 1)[0]
        next.splice(target, 0, item)
        root.commit(next)
    }

    function resetLayout(): void {
        root.commit(ValoraQuickControlRegistry.defaultLayout)
    }

    ColumnLayout {
        id: studioColumn
        width: parent.width
        spacing: 12

        ValoraSurface {
            Layout.fillWidth: true
            Layout.preferredHeight: previewColumn.implicitHeight + 28
            surfaceRadius: ValoraTheme.radiusLarge
            raised: false
            showSheen: false
            showInnerRim: false
            idleColor: ValoraTheme.surfaceSubtle
            border.color: "transparent"
            clip: true

            ColumnLayout {
                id: previewColumn
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: 14
                }
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 9

                    ValoraIcon {
                        text: "dashboard_customize"
                        iconSize: 17
                        fill: 1
                        color: ValoraTheme.accent
                    }

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Active tiles")
                        color: ValoraTheme.text
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }

                    ValoraSurface {
                        Layout.preferredWidth: previewCount.implicitWidth + 18
                        Layout.preferredHeight: 26
                        surfaceRadius: ValoraTheme.radiusSmall
                        raised: false
                        showSheen: false
                        showInnerRim: false
                        idleColor: ValoraTheme.surfaceDeep
                        idleBorderColor: "transparent"

                        Text {
                            id: previewCount
                            anchors.centerIn: parent
                            text: qsTr("%1 tiles").arg(root.layout.length)
                            color: ValoraTheme.accent
                            font.pixelSize: 8
                            font.weight: Font.DemiBold
                        }
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    Repeater {
                        model: root.layout

                        delegate: ValoraSurface {
                            id: previewTile
                            required property var modelData

                            readonly property string tileId: String(modelData)

                            Layout.fillWidth: true
                            Layout.preferredHeight: 46
                            surfaceRadius: ValoraTheme.radius
                            raised: false
                            showSheen: false
                            showInnerRim: false
                            idleColor: ValoraTheme.surfaceDeep
                            idleBorderColor: "transparent"

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 11
                                anchors.rightMargin: 11
                                spacing: 8

                                ValoraIcon {
                                    text: ValoraQuickControlRegistry.definition(previewTile.tileId)?.icon ?? "toggle_on"
                                    iconSize: 16
                                    fill: 0.25
                                    color: ValoraTheme.accent
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: ValoraQuickControlRegistry.label(previewTile.tileId)
                                    color: ValoraTheme.text
                                    font.pixelSize: 9
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                Rectangle {
                                    Layout.preferredWidth: 6
                                    Layout.preferredHeight: 6
                                    radius: 3
                                    color: ValoraTheme.accent
                                    opacity: 0.58
                                }
                            }
                        }
                    }
                }

                ValoraSurface {
                    visible: root.sliderCount > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: visible ? sliderPreviewRow.implicitHeight + 12 : 0
                    surfaceRadius: ValoraTheme.radius
                    raised: false
                    showSheen: false
                    showInnerRim: false
                    idleColor: ValoraTheme.surfaceDeep
                    idleBorderColor: "transparent"

                    RowLayout {
                        id: sliderPreviewRow
                        anchors {
                            left: parent.left
                            right: parent.right
                            verticalCenter: parent.verticalCenter
                            leftMargin: 10
                            rightMargin: 10
                        }
                        spacing: 10

                        SliderPreview {
                            visible: ValoraConfig.quickSliderBrightness
                            Layout.fillWidth: true
                            icon: "brightness_medium"
                            label: qsTr("Brightness")
                            value: 0.72
                        }

                        SliderPreview {
                            visible: ValoraConfig.quickSliderVolume
                            Layout.fillWidth: true
                            icon: "volume_up"
                            label: qsTr("Volume")
                            value: 0.58
                        }

                        SliderPreview {
                            visible: ValoraConfig.quickSliderMic
                            Layout.fillWidth: true
                            icon: "mic"
                            label: qsTr("Microphone")
                            value: 0.44
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            spacing: 12

            ValoraSurface {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                Layout.preferredHeight: activeColumn.implicitHeight + 26
                surfaceRadius: ValoraTheme.radiusLarge
                raised: false
                showSheen: false
                showInnerRim: false
                idleColor: ValoraTheme.surfaceSubtle
                border.color: "transparent"

                ColumnLayout {
                    id: activeColumn
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        margins: 13
                    }
                    spacing: 9

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 9

                        ValoraIcon {
                            text: "view_agenda"
                            iconSize: 17
                            color: ValoraTheme.accent
                        }

                        Text {
                            Layout.fillWidth: true
                            text: qsTr("Active tiles")
                            color: ValoraTheme.text
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                        }

                        ValoraIconButton {
                            buttonSize: 28
                            iconSize: 13
                            icon: "restart_alt"
                            transparentIdle: true
                            showSheen: false
                            hoverScale: 1
                            pressedScale: 1
                            onClicked: root.resetLayout()
                        }
                    }

                    Repeater {
                        model: root.layout

                        delegate: ValoraSurface {
                            id: activeRow
                            required property var modelData
                            required property int index

                            readonly property string tileId: String(modelData)

                            Layout.fillWidth: true
                            Layout.preferredHeight: 50
                            surfaceRadius: ValoraTheme.radius
                            raised: false
                            showSheen: false
                            showInnerRim: false
                            transparentIdle: true
                            interactive: true
                            hovered: activeRowHover.hovered
                            pressed: false
                            hoverColor: ValoraTheme.surfaceHover
                            idleBorderColor: "transparent"
                            hoverBorderColor: "transparent"

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 11
                                anchors.rightMargin: 6
                                spacing: 8

                                ValoraIcon {
                                    text: ValoraQuickControlRegistry.definition(activeRow.tileId)?.icon ?? "toggle_on"
                                    iconSize: 16
                                    color: ValoraTheme.accent
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: ValoraQuickControlRegistry.label(activeRow.tileId)
                                    color: ValoraTheme.text
                                    font.pixelSize: 9
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                ValoraIconButton {
                                    enabled: activeRow.index > 0
                                    opacity: enabled ? 1 : 0.28
                                    buttonSize: 29
                                    iconSize: 13
                                    icon: "arrow_upward"
                                    transparentIdle: true
                                    showSheen: false
                                    hoverScale: 1
                                    pressedScale: 1
                                    onClicked: root.move(activeRow.index, -1)
                                }

                                ValoraIconButton {
                                    enabled: activeRow.index < root.layout.length - 1
                                    opacity: enabled ? 1 : 0.28
                                    buttonSize: 29
                                    iconSize: 13
                                    icon: "arrow_downward"
                                    transparentIdle: true
                                    showSheen: false
                                    hoverScale: 1
                                    pressedScale: 1
                                    onClicked: root.move(activeRow.index, 1)
                                }

                                ValoraIconButton {
                                    enabled: root.layout.length > 1
                                    opacity: enabled ? 1 : 0.28
                                    buttonSize: 29
                                    iconSize: 13
                                    icon: "close"
                                    transparentIdle: true
                                    showSheen: false
                                    hoverScale: 1
                                    pressedScale: 1
                                    onClicked: root.removeAt(activeRow.index)
                                }
                            }

                            HoverHandler {
                                id: activeRowHover
                            }
                        }
                    }
                }
            }

            ValoraSurface {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                Layout.preferredHeight: Math.max(82, availableColumn.implicitHeight + 26)
                surfaceRadius: ValoraTheme.radiusLarge
                raised: false
                showSheen: false
                showInnerRim: false
                idleColor: ValoraTheme.surfaceSubtle
                border.color: "transparent"

                ColumnLayout {
                    id: availableColumn
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        margins: 13
                    }
                    spacing: 9

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 9

                        ValoraIcon {
                            text: "add_circle"
                            iconSize: 17
                            color: ValoraTheme.textMuted
                        }

                        Text {
                            Layout.fillWidth: true
                            text: qsTr("Available tiles")
                            color: ValoraTheme.text
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                        }
                    }

                    Text {
                        visible: root.availableTiles.length === 0
                        Layout.fillWidth: true
                        text: qsTr("All Quick Control tiles are active.")
                        color: ValoraTheme.textFaint
                        font.pixelSize: 9
                        wrapMode: Text.WordWrap
                    }

                    Repeater {
                        model: root.availableTiles

                        delegate: ValoraSurface {
                            id: availableRow
                            required property var modelData

                            readonly property string tileId: String(modelData)

                            Layout.fillWidth: true
                            Layout.preferredHeight: 50
                            surfaceRadius: ValoraTheme.radius
                            raised: false
                            showSheen: false
                            showInnerRim: false
                            transparentIdle: true
                            interactive: true
                            hovered: availableRowHover.hovered
                            pressed: false
                            hoverColor: ValoraTheme.surfaceHover
                            idleBorderColor: "transparent"
                            hoverBorderColor: "transparent"

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 11
                                anchors.rightMargin: 7
                                spacing: 8

                                ValoraIcon {
                                    text: ValoraQuickControlRegistry.definition(availableRow.tileId)?.icon ?? "toggle_on"
                                    iconSize: 16
                                    color: ValoraTheme.textMuted
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: ValoraQuickControlRegistry.label(availableRow.tileId)
                                    color: ValoraTheme.text
                                    font.pixelSize: 9
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                ValoraIconButton {
                                    buttonSize: 29
                                    iconSize: 13
                                    icon: "add"
                                    transparentIdle: true
                                    showSheen: false
                                    hoverScale: 1
                                    pressedScale: 1
                                    onClicked: root.addTile(availableRow.tileId)
                                }
                            }

                            HoverHandler {
                                id: availableRowHover
                            }
                        }
                    }
                }
            }
        }
    }

    component SliderPreview: Item {
        id: sliderPreview

        required property string icon
        required property string label
        required property real value

        implicitHeight: 34

        RowLayout {
            anchors.fill: parent
            spacing: 6

            ValoraIcon {
                text: sliderPreview.icon
                iconSize: 13
                color: ValoraTheme.textMuted
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3

                Text {
                    Layout.fillWidth: true
                    text: sliderPreview.label
                    color: ValoraTheme.textMuted
                    font.pixelSize: 7
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 4
                    radius: 2
                    color: ValoraTheme.borderStrong

                    Rectangle {
                        width: parent.width * sliderPreview.value
                        height: parent.height
                        radius: parent.radius
                        color: ValoraTheme.accent
                    }
                }
            }
        }
    }
}
