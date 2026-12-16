pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import qs.modules.valora.config

Item {
    id: root

    readonly property var widgets: ValoraDesktopWidgetRegistry.definitions()
    readonly property var layouts: ValoraDesktopWidgetRegistry.layouts

    Flickable {
        anchors.fill: parent
        contentWidth: width
        contentHeight: studioColumn.implicitHeight + 40
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickDeceleration: 2600

        ScrollBar.vertical: ScrollBar {
            policy: ScrollBar.AsNeeded
            width: 4
            contentItem: Rectangle {
                implicitWidth: 4
                radius: 2
                color: ValoraTheme.accent
                opacity: 0.42
            }
        }

        Column {
            id: studioColumn

            y: 16
            width: Math.min(parent.width - 40, 900)
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 12

            ValoraSurface {
                width: parent.width
                height: 214 + Math.max(0, Math.ceil(root.widgets.filter(entry => Boolean(ValoraConfig[entry.key])).length / previewGrid.columns) - 1) * 70
                surfaceRadius: 15
                raised: false
                showSheen: false
                clip: true
                border.color: ValoraTheme.borderFaint

                Rectangle {
                    anchors.fill: parent
                    color: ValoraTheme.background
                    opacity: 0.46
                }

                Rectangle {
                    anchors {
                        left: parent.left
                        top: parent.top
                        bottom: parent.bottom
                        topMargin: 16
                        bottomMargin: 16
                    }
                    width: 3
                    radius: 2
                    color: ValoraTheme.accent
                    opacity: 0.78
                }

                ColumnLayout {
                    anchors {
                        left: parent.left
                        top: parent.top
                        leftMargin: 21
                        topMargin: 18
                    }
                    spacing: 2

                    Text {
                        text: "VALORA  ·  WIDGET STUDIO"
                        color: ValoraTheme.textMuted
                        font.pixelSize: 9
                        font.letterSpacing: 1.05
                    }

                    Text {
                        text: qsTr("Your desktop, composed quietly")
                        color: ValoraTheme.text
                        font.pixelSize: 18
                        font.weight: Font.DemiBold
                    }

                    Text {
                        text: qsTr("Changes appear on the desktop immediately and persist after restart.")
                        color: ValoraTheme.textMuted
                        font.pixelSize: 9
                    }
                }

                GridLayout {
                    id: previewGrid
                    columns: Math.max(1, Math.min(4, Math.floor(width / 160)))
                    anchors {
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                        leftMargin: 21
                        rightMargin: 21
                        bottomMargin: 18
                    }
                    columnSpacing: 9
                    rowSpacing: 4

                    Repeater {
                        model: root.widgets

                        delegate: PreviewCard {
                            required property var modelData

                            visible: Boolean(ValoraConfig[modelData.key])
                            Layout.fillWidth: true
                            icon: modelData.icon
                            title: modelData.title
                            detail: modelData.detail
                        }
                    }
                }
            }

            RowLayout {
                width: parent.width
                spacing: 10

                ToggleRow {
                    Layout.fillWidth: true
                    icon: "widgets"
                    title: qsTr("Desktop widget layer")
                    detail: qsTr("Show all enabled widgets above the wallpaper")
                    checked: ValoraConfig.desktopWidgetsEnabled
                    onTriggered: ValoraConfig.desktopWidgetsEnabled = !ValoraConfig.desktopWidgetsEnabled
                }

                ToggleRow {
                    Layout.preferredWidth: 218
                    icon: "compress"
                    title: qsTr("Compact")
                    detail: qsTr("Smaller spacing")
                    checked: ValoraConfig.desktopWidgetsCompact
                    onTriggered: ValoraConfig.desktopWidgetsCompact = !ValoraConfig.desktopWidgetsCompact
                }
            }

            Column {
                width: parent.width
                spacing: 9

                Text {
                    text: qsTr("COMPOSITION")
                    color: ValoraTheme.textFaint
                    font.pixelSize: 9
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.2
                }

                RowLayout {
                    width: parent.width
                    spacing: 9

                    Repeater {
                        model: root.layouts

                        delegate: ValoraSurface {
                            id: layoutOption

                            required property var modelData

                            Layout.fillWidth: true
                            Layout.preferredHeight: 62
                            surfaceRadius: 11
                            active: ValoraConfig.desktopWidgetsLayout === modelData.key
                            interactive: true
                            hovered: layoutMouse.containsMouse
                            pressed: layoutMouse.pressed
                            showSheen: false
                            hoverScale: 1
                            pressedScale: 1
                            border.color: layoutOption.active
                                ? ValoraTheme.accentBorder
                                : layoutOption.hovered ? ValoraTheme.borderStrong : ValoraTheme.borderFaint

                            Rectangle {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                width: 3
                                height: layoutOption.active ? 26 : layoutOption.hovered ? 15 : 8
                                radius: 2
                                color: ValoraTheme.accent
                                opacity: layoutOption.active ? 1 : layoutOption.hovered ? 0.42 : 0
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 13
                                anchors.rightMargin: 12
                                spacing: 10

                                ValoraIcon {
                                    text: layoutOption.modelData.icon
                                    iconSize: 17
                                    fill: layoutOption.active ? 1 : 0
                                    color: layoutOption.active ? ValoraTheme.accent : ValoraTheme.textMuted
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        Layout.fillWidth: true
                                        text: layoutOption.modelData.title
                                        color: ValoraTheme.text
                                        font.pixelSize: 10
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: layoutOption.modelData.detail
                                        color: ValoraTheme.textMuted
                                        font.pixelSize: 8
                                        elide: Text.ElideRight
                                    }
                                }
                            }

                            MouseArea {
                                id: layoutMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ValoraConfig.desktopWidgetsLayout = layoutOption.modelData.key
                            }
                        }
                    }
                }
            }

            ValoraDesktopWidgetLayoutStudio {
                width: parent.width
                visible: ValoraConfig.desktopWidgetsLayout !== "free"
            }

            ValoraFreeWidgetStudio {
                width: parent.width
                visible: ValoraConfig.desktopWidgetsLayout === "free"
            }

            ValoraDesktopWidgetStyleStudio {
                width: parent.width
                height: implicitHeight
            }

            RowLayout {
                width: parent.width
                spacing: 10

                StudioSlider {
                    Layout.fillWidth: true
                    title: qsTr("Widget scale")
                    detail: qsTr("Resize the complete desktop composition")
                    value: ValoraConfig.desktopWidgetsScale
                    minimum: 0.75
                    maximum: 1.25
                    step: 0.05
                    onUserChanged: value => ValoraConfig.desktopWidgetsScale = value
                }

                StudioSlider {
                    Layout.fillWidth: true
                    title: qsTr("Surface opacity")
                    detail: qsTr("Blend widgets softly into the wallpaper")
                    value: ValoraConfig.desktopWidgetsOpacity
                    minimum: 0.45
                    maximum: 1.0
                    step: 0.05
                    onUserChanged: value => ValoraConfig.desktopWidgetsOpacity = value
                }
            }

            GridLayout {
                width: parent.width
                columns: width < 680 ? 1 : 2
                columnSpacing: 10
                rowSpacing: 10

                Repeater {
                    model: root.widgets

                    delegate: ValoraSurface {
                        id: widgetOption

                        required property var modelData
                        readonly property bool enabledState: Boolean(ValoraConfig[modelData.key])

                        Layout.fillWidth: true
                        Layout.preferredHeight: 72
                        surfaceRadius: 12
                        active: enabledState
                        interactive: true
                        hovered: optionMouse.containsMouse
                        pressed: optionMouse.pressed
                        showSheen: false
                        hoverScale: 1
                        pressedScale: 1
                        border.color: widgetOption.enabledState
                            ? ValoraTheme.accentBorder
                            : widgetOption.hovered ? ValoraTheme.borderStrong : ValoraTheme.borderFaint

                        Rectangle {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width: 3
                            height: widgetOption.enabledState ? 30 : widgetOption.hovered ? 17 : 9
                            radius: 2
                            color: ValoraTheme.accent
                            opacity: widgetOption.enabledState ? 1 : widgetOption.hovered ? 0.38 : 0
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 12
                            spacing: 10

                            ValoraIcon {
                                text: widgetOption.modelData.icon
                                iconSize: 19
                                fill: widgetOption.enabledState ? 1 : 0
                                color: widgetOption.enabledState ? ValoraTheme.accent : ValoraTheme.textMuted
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    Layout.fillWidth: true
                                    text: widgetOption.modelData.title
                                    color: ValoraTheme.text
                                    font.pixelSize: 10
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: widgetOption.modelData.detail
                                    color: ValoraTheme.textMuted
                                    font.pixelSize: 8
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                }
                            }

                            ValoraSwitch {
                                checked: widgetOption.enabledState
                                enabled: false
                                opacity: 1
                            }
                        }

                        MouseArea {
                            id: optionMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ValoraConfig[widgetOption.modelData.key] = !Boolean(ValoraConfig[widgetOption.modelData.key])
                        }
                    }
                }
            }
        }
    }

    component PreviewCard: ValoraSurface {
        id: previewCard

        required property string icon
        required property string title
        required property string detail

        Layout.preferredHeight: 66
        surfaceRadius: 11
        raised: false
        showSheen: false
        border.color: ValoraTheme.borderFaint

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 11
            anchors.rightMargin: 11
            spacing: 8

            ValoraIcon {
                text: previewCard.icon
                iconSize: 16
                color: ValoraTheme.accent
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: previewCard.title
                    color: ValoraTheme.text
                    font.pixelSize: 9
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: previewCard.detail
                    color: ValoraTheme.textMuted
                    font.pixelSize: 8
                    elide: Text.ElideRight
                }
            }
        }
    }

    component ToggleRow: ValoraSurface {
        id: toggleRow

        required property string icon
        required property string title
        required property string detail
        required property bool checked
        signal triggered()

        Layout.preferredHeight: 58
        surfaceRadius: 11
        active: checked
        interactive: true
        hovered: toggleMouse.containsMouse
        pressed: toggleMouse.pressed
        showSheen: false
        hoverScale: 1
        pressedScale: 1
        border.color: checked
            ? ValoraTheme.accentBorder
            : hovered ? ValoraTheme.borderStrong : ValoraTheme.borderFaint

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 13
            anchors.rightMargin: 11
            spacing: 9

            Rectangle {
                Layout.preferredWidth: 3
                Layout.preferredHeight: toggleRow.checked ? 24 : 10
                radius: 2
                color: ValoraTheme.accent
                opacity: toggleRow.checked ? 1 : 0.18
            }

            ValoraIcon {
                text: toggleRow.icon
                iconSize: 17
                fill: toggleRow.checked ? 1 : 0
                color: toggleRow.checked ? ValoraTheme.accent : ValoraTheme.textMuted
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    text: toggleRow.title
                    color: ValoraTheme.text
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                }

                Text {
                    text: toggleRow.detail
                    color: ValoraTheme.textMuted
                    font.pixelSize: 8
                }
            }

            ValoraSwitch {
                checked: toggleRow.checked
                enabled: false
                opacity: 1
            }
        }

        MouseArea {
            id: toggleMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: toggleRow.triggered()
        }
    }

    component StudioSlider: ValoraSurface {
        id: sliderCard

        required property string title
        required property string detail
        required property real value
        required property real minimum
        required property real maximum
        required property real step

        signal userChanged(real value)

        Layout.preferredHeight: 76
        surfaceRadius: 12
        raised: false
        showSheen: false
        border.color: studioSlider.hovered || studioSlider.activeFocus ? ValoraTheme.borderStrong : ValoraTheme.borderFaint

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 11
            spacing: 6

            RowLayout {
                Layout.fillWidth: true

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        text: sliderCard.title
                        color: ValoraTheme.text
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }

                    Text {
                        text: sliderCard.detail
                        color: ValoraTheme.textMuted
                        font.pixelSize: 8
                    }
                }

                ValoraSurface {
                    implicitWidth: valueLabel.implicitWidth + 16
                    implicitHeight: 24
                    surfaceRadius: 8
                    raised: false
                    showSheen: false
                    border.color: ValoraTheme.borderFaint

                    Text {
                        id: valueLabel
                        anchors.centerIn: parent
                        text: Math.round(sliderCard.value * 100) + "%"
                        color: ValoraTheme.accent
                        font.pixelSize: 9
                        font.weight: Font.DemiBold
                    }
                }
            }

            ValoraSlider {
                id: studioSlider
                Layout.fillWidth: true
                Layout.preferredHeight: 20
                from: sliderCard.minimum
                to: sliderCard.maximum
                value: sliderCard.value
                stepSize: sliderCard.step
                onMoved: nextValue => sliderCard.userChanged(Number(nextValue.toFixed(2)))
            }
        }
    }
}
