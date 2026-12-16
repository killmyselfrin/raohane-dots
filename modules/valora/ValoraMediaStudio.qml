pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import qs.modules.valora.config
import qs.modules.valora.services

Item {
    id: root

    implicitHeight: studioColumn.implicitHeight

    readonly property bool gamingActive: ValoraScenes.gaming
    readonly property var positionOptions: [
        { value: "top-left", label: qsTr("Top left"), icon: "north_west" },
        { value: "top-right", label: qsTr("Top right"), icon: "north_east" },
        { value: "bottom-left", label: qsTr("Bottom left"), icon: "south_west" },
        { value: "bottom-right", label: qsTr("Bottom right"), icon: "south_east" }
    ]
    readonly property var autoHideOptions: [
        { value: 0, label: qsTr("Off") },
        { value: 4, label: "4s" },
        { value: 8, label: "8s" },
        { value: 15, label: "15s" }
    ]
    readonly property var lyricEffectOptions: [
        { value: "off", label: qsTr("Off") },
        { value: "gentle", label: qsTr("Gentle") },
        { value: "expressive", label: qsTr("Expressive") }
    ]

    function previewPlayer(): void {
        ValoraState.mediaOverlayOpen = true
    }

    ColumnLayout {
        id: studioColumn
        width: parent.width
        spacing: ValoraTheme.spacing

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: ValoraTheme.spacingTiny
            Layout.rightMargin: ValoraTheme.spacingTiny
            spacing: ValoraTheme.spacing

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    text: qsTr("Player position")
                    color: ValoraTheme.text
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }

                Text {
                    Layout.fillWidth: true
                    text: qsTr("Choose where the compact media player appears in normal and Gaming scenes.")
                    color: ValoraTheme.textMuted
                    font.pixelSize: 9
                    wrapMode: Text.WordWrap
                }
            }

            Text {
                text: root.gamingActive ? qsTr("Gaming active") : qsTr("Desktop active")
                color: ValoraTheme.accent
                font.pixelSize: 8
                font.weight: Font.DemiBold
            }

            ValoraIconButton {
                buttonSize: 28
                iconSize: 14
                icon: "visibility"
                transparentIdle: true
                showSheen: false
                hoverScale: 1
                pressedScale: 1
                onClicked: root.previewPlayer()
            }
        }

        ValoraSurface {
            Layout.fillWidth: true
            Layout.preferredHeight: placementRows.implicitHeight
            surfaceRadius: ValoraTheme.radiusLarge
            raised: false
            showSheen: false
            showInnerRim: false
            idleColor: ValoraTheme.surfaceSubtle
            border.color: ValoraTheme.borderFaint
            clip: true

            Column {
                id: placementRows
                width: parent.width
                spacing: 0

                PositionRow {
                    width: parent.width
                    title: qsTr("Desktop")
                    detail: qsTr("Default position outside Gaming Scene")
                    value: ValoraConfig.mediaOverlayPosition
                    activePolicy: !root.gamingActive
                    positions: root.positionOptions
                    onSelected: position => ValoraConfig.mediaOverlayPosition = position
                }

                ValoraDivider {
                    width: parent.width - ValoraTheme.panelPadding * 2
                    x: ValoraTheme.panelPadding
                    color: ValoraTheme.borderFaint
                }

                PositionRow {
                    width: parent.width
                    title: qsTr("Gaming")
                    detail: qsTr("Position used automatically while Gaming Scene is active")
                    value: ValoraConfig.mediaOverlayGamingPosition
                    activePolicy: root.gamingActive
                    positions: root.positionOptions
                    onSelected: position => ValoraConfig.mediaOverlayGamingPosition = position
                }

                ValoraDivider {
                    width: parent.width - ValoraTheme.panelPadding * 2
                    x: ValoraTheme.panelPadding
                    color: ValoraTheme.borderFaint
                }

                Item {
                    width: parent.width
                    height: 68

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: ValoraTheme.panelPadding
                        anchors.rightMargin: ValoraTheme.panelPadding
                        spacing: ValoraTheme.spacingLarge

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                Layout.fillWidth: true
                                text: qsTr("Gaming auto-hide")
                                color: ValoraTheme.text
                                font.pixelSize: 10
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: qsTr("Close the compact player automatically after interaction")
                                color: ValoraTheme.textMuted
                                font.pixelSize: 8
                                elide: Text.ElideRight
                            }
                        }

                        RowLayout {
                            spacing: 4

                            Repeater {
                                model: root.autoHideOptions

                                delegate: ValoraSurface {
                                    id: hideChoice
                                    required property var modelData

                                    readonly property int optionValue: Number(modelData.value)
                                    readonly property bool selected: ValoraConfig.mediaOverlayGamingAutoHideSeconds === optionValue

                                    width: optionValue === 0 ? 48 : 42
                                    height: 30
                                    surfaceRadius: ValoraTheme.radiusSmall
                                    active: selected
                                    raised: false
                                    showSheen: false
                                    showInnerRim: false
                                    interactive: true
                                    hovered: hideMouse.containsMouse || activeFocus
                                    pressed: hideMouse.pressed
                                    hoverScale: 1
                                    pressedScale: 1
                                    activeFocusOnTab: true
                                    transparentIdle: !selected
                                    hoverColor: ValoraTheme.surfaceHover
                                    activeColor: ValoraTheme.accentSoft
                                    idleBorderColor: "transparent"
                                    hoverBorderColor: "transparent"
                                    activeBorderColor: "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: String(hideChoice.modelData.label)
                                        color: hideChoice.selected ? ValoraTheme.accent : ValoraTheme.textMuted
                                        font.pixelSize: 8
                                        font.weight: hideChoice.selected ? Font.DemiBold : Font.Medium
                                    }

                                    MouseArea {
                                        id: hideMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onPressed: hideChoice.forceActiveFocus()
                                        onClicked: ValoraConfig.mediaOverlayGamingAutoHideSeconds = hideChoice.optionValue
                                    }

                                    Keys.onPressed: event => {
                                        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                            ValoraConfig.mediaOverlayGamingAutoHideSeconds = hideChoice.optionValue
                                            event.accepted = true
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        ValoraSurface {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(70, widgetModeRow.implicitHeight + 20)
            surfaceRadius: ValoraTheme.radiusLarge
            showSheen: false
            idleColor: ValoraTheme.surfaceSubtle
            RowLayout {
                id: widgetModeRow
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10
                ColumnLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Desktop lyrics · %1").arg(widgetModes.currentTitle)
                        font.family: ValoraTheme.interfaceFont
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        wrapMode: Text.Wrap
                        color: ValoraTheme.text
                    }
                    Text {
                        Layout.fillWidth: true
                        text: widgetModes.description
                        font.family: ValoraTheme.interfaceFont
                        font.pixelSize: 11
                        wrapMode: Text.Wrap
                        color: ValoraTheme.textMuted
                    }
                }
                ValoraDesktopLyricModes { id: widgetModes }
            }
        }

        ValoraSurface {
            Layout.fillWidth: true
            Layout.preferredHeight: 72
            surfaceRadius: ValoraTheme.radiusLarge
            raised: false
            showSheen: false
            showInnerRim: false
            idleColor: ValoraTheme.surfaceSubtle
            idleBorderColor: ValoraTheme.borderFaint

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: ValoraTheme.panelPadding
                anchors.rightMargin: ValoraTheme.panelPadding
                spacing: ValoraTheme.spacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: qsTr("Lyric effects")
                        color: ValoraTheme.text
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("One quiet effect near a meaningful word. Disabled while paused or gaming.")
                        color: ValoraTheme.textMuted
                        font.pixelSize: 8
                        wrapMode: Text.WordWrap
                    }
                }

                RowLayout {
                    spacing: 4

                    Repeater {
                        model: root.lyricEffectOptions

                        delegate: ValoraSurface {
                            id: effectChoice
                            required property var modelData
                            readonly property string optionValue: String(modelData.value)
                            readonly property bool selected: ValoraConfig.lyricEffectMode === optionValue

                            Layout.preferredWidth: optionValue === "expressive" ? 80 : 58
                            Layout.preferredHeight: 30
                            surfaceRadius: ValoraTheme.radiusSmall
                            raised: false
                            active: selected
                            interactive: true
                            transparentIdle: !selected
                            activeFocusOnTab: true
                            hoverScale: 1
                            pressedScale: 1
                            showSheen: false
                            showInnerRim: false
                            hovered: effectMouse.containsMouse || activeFocus
                            pressed: effectMouse.pressed
                            hoverColor: ValoraTheme.surfaceHover
                            activeColor: ValoraTheme.accentSoft
                            idleBorderColor: "transparent"
                            hoverBorderColor: "transparent"
                            activeBorderColor: "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: String(effectChoice.modelData.label)
                                color: effectChoice.selected ? ValoraTheme.accent : ValoraTheme.textMuted
                                font.pixelSize: 8
                                font.weight: effectChoice.selected ? Font.DemiBold : Font.Medium
                            }

                            MouseArea {
                                id: effectMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onPressed: effectChoice.forceActiveFocus()
                                onClicked: ValoraConfig.lyricEffectMode = effectChoice.optionValue
                            }

                            Keys.onPressed: event => {
                                if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                    ValoraConfig.lyricEffectMode = effectChoice.optionValue
                                    event.accepted = true
                                }
                            }
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: ValoraTheme.spacingTiny
            Layout.rightMargin: ValoraTheme.spacingTiny
            spacing: ValoraTheme.spacingSmall

            ValoraIcon {
                text: "info"
                iconSize: 12
                color: ValoraTheme.textFaint
            }

            Text {
                Layout.fillWidth: true
                text: qsTr("Changes apply immediately. Preview opens the real player using the current Scene policy.")
                color: ValoraTheme.textFaint
                font.pixelSize: 8
                wrapMode: Text.WordWrap
            }
        }
    }

    component PositionRow: Item {
        id: row

        required property string title
        required property string detail
        required property string value
        required property bool activePolicy
        required property var positions
        signal selected(string position)

        height: 72

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: ValoraTheme.panelPadding
            anchors.rightMargin: ValoraTheme.panelPadding
            spacing: ValoraTheme.spacingLarge

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true
                    spacing: ValoraTheme.spacingSmall

                    Text {
                        text: row.title
                        color: ValoraTheme.text
                        font.pixelSize: 10
                        font.weight: Font.Medium
                    }

                    Text {
                        visible: row.activePolicy
                        text: qsTr("Active")
                        color: ValoraTheme.accent
                        font.pixelSize: 7
                        font.weight: Font.DemiBold
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: row.detail
                    color: ValoraTheme.textMuted
                    font.pixelSize: 8
                    elide: Text.ElideRight
                }
            }

            RowLayout {
                spacing: 4

                Repeater {
                    model: row.positions

                    delegate: ValoraSurface {
                        id: positionChoice
                        required property var modelData

                        readonly property bool selected: row.value === String(modelData.value)

                        width: 38
                        height: 32
                        surfaceRadius: ValoraTheme.radiusSmall
                        active: selected
                        raised: false
                        showSheen: false
                        showInnerRim: false
                        interactive: true
                        hovered: positionMouse.containsMouse || activeFocus
                        pressed: positionMouse.pressed
                        hoverScale: 1
                        pressedScale: 1
                        activeFocusOnTab: true
                        transparentIdle: !selected
                        hoverColor: ValoraTheme.surfaceHover
                        activeColor: ValoraTheme.accentSoft
                        idleBorderColor: "transparent"
                        hoverBorderColor: "transparent"
                        activeBorderColor: "transparent"

                        ValoraIcon {
                            anchors.centerIn: parent
                            text: String(positionChoice.modelData.icon)
                            iconSize: 15
                            fill: positionChoice.selected ? 1 : 0
                            color: positionChoice.selected ? ValoraTheme.accent : ValoraTheme.textMuted
                        }

                        MouseArea {
                            id: positionMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: positionChoice.forceActiveFocus()
                            onClicked: row.selected(String(positionChoice.modelData.value))
                        }

                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                row.selected(String(positionChoice.modelData.value))
                                event.accepted = true
                            }
                        }
                    }
                }
            }
        }
    }
}
