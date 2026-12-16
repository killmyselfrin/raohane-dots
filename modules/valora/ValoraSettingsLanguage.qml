pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    readonly property bool compactLayout: width < 700

    Flickable {
        id: languageFlick
        anchors.fill: parent
        contentWidth: width
        contentHeight: languageColumn.implicitHeight + ValoraTheme.panelPadding * 3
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

        Column {
            id: languageColumn

            y: ValoraTheme.spacingLarge
            width: Math.min(
                Math.max(0, parent.width - (root.compactLayout ? ValoraTheme.panelPadding * 2 : 44)),
                760
            )
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: ValoraTheme.spacing

            ValoraSurface {
                width: parent.width
                height: 86
                surfaceRadius: ValoraTheme.radiusLarge
                raised: false
                showSheen: false
                border.color: ValoraTheme.borderFaint
                showStateRail: true
                stateRailColor: ValoraTheme.accent
                stateRailOpacity: 0.62
                stateRailWidth: 3
                stateRailLength: 42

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
                            text: "translate"
                            iconSize: 22
                            fill: 1
                            color: ValoraTheme.accent
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: ValoraTheme.spacingTiny

                        Text {
                            text: qsTr("Interface language")
                            color: ValoraTheme.text
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }

                        Text {
                            Layout.fillWidth: true
                            text: qsTr("Choose the language used by Valora. The shell restarts automatically when a new runtime catalog needs to be applied.")
                            color: ValoraTheme.textMuted
                            font.pixelSize: 9
                            lineHeight: 1.16
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            Repeater {
                model: ValoraI18n.supportedLanguages

                delegate: ValoraSurface {
                    id: languageCard

                    required property var modelData
                    readonly property bool selected: ValoraI18n.language === modelData.code

                    width: languageColumn.width
                    height: 62
                    surfaceRadius: ValoraTheme.radiusSmall
                    raised: false
                    active: selected
                    hovered: languageMouse.containsMouse || activeFocus
                    pressed: languageMouse.pressed
                    interactive: true
                    showSheen: false
                    hoverScale: 1
                    pressedScale: 1
                    activeFocusOnTab: true
                    color: selected ? ValoraTheme.surfaceRaised
                        : hovered ? ValoraTheme.surfaceSubtle : ValoraTheme.surfaceDeep
                    border.color: selected
                        ? ValoraTheme.accentBorder
                        : hovered ? ValoraTheme.borderStrong : ValoraTheme.borderFaint
                    showStateRail: selected || hovered
                    stateRailColor: ValoraTheme.accent
                    stateRailOpacity: selected ? 0.84 : 0.38
                    stateRailWidth: 3
                    stateRailLength: selected ? 30 : 18

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: ValoraTheme.panelPadding
                        anchors.rightMargin: ValoraTheme.panelPadding
                        spacing: ValoraTheme.spacing

                        ValoraSurface {
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34
                            surfaceRadius: ValoraTheme.radiusSmall
                            raised: false
                            active: languageCard.selected
                            showSheen: false

                            ValoraIcon {
                                anchors.centerIn: parent
                                text: languageCard.selected ? "check_circle" : "language"
                                iconSize: 18
                                fill: languageCard.selected ? 1 : 0
                                color: languageCard.selected ? ValoraTheme.accent : ValoraTheme.textMuted
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                text: languageCard.modelData.nativeName
                                color: ValoraTheme.text
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }

                            Text {
                                text: languageCard.modelData.name + " · " + languageCard.modelData.code
                                color: ValoraTheme.textMuted
                                font.pixelSize: 8
                            }
                        }

                        ValoraSurface {
                            visible: languageCard.selected
                            implicitWidth: currentLabel.implicitWidth + 18
                            implicitHeight: 26
                            surfaceRadius: ValoraTheme.radiusSmall
                            raised: false
                            active: true
                            showSheen: false
                            border.color: ValoraTheme.accentBorder

                            Text {
                                id: currentLabel
                                anchors.centerIn: parent
                                text: qsTr("Current")
                                color: ValoraTheme.accent
                                font.pixelSize: 8
                                font.weight: Font.DemiBold
                            }
                        }
                    }

                    MouseArea {
                        id: languageMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPressed: languageCard.forceActiveFocus()
                        onClicked: {
                            if (!languageCard.selected)
                                ValoraI18n.setLanguage(languageCard.modelData.code)
                        }
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            if (!languageCard.selected)
                                ValoraI18n.setLanguage(languageCard.modelData.code)
                            event.accepted = true
                        }
                    }
                }
            }
        }
    }
}
