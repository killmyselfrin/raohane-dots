pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: root

    readonly property var focusedScreen: Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]

    PanelWindow {
        id: panelWindow

        property bool entered: false

        visible: !ValoraStartupState.introVisible
            && ((ValoraState.welcomeOpen && !ValoraI18n.languageChosen) || ValoraI18n.pickerOpen)
        screen: root.focusedScreen
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.namespace: "quickshell:valora-language-welcome"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        onVisibleChanged: {
            panelWindow.entered = false
            if (visible) {
                Qt.callLater(() => {
                    panelWindow.entered = true
                    card.forceActiveFocus()
                })
            }
        }

        Rectangle {
            anchors.fill: parent
            color: ValoraTheme.dark ? Qt.rgba(0.02, 0.025, 0.024, 0.72) : Qt.rgba(0.32, 0.31, 0.28, 0.32)
            opacity: panelWindow.entered ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: ValoraMotion.standard; easing.type: ValoraMotion.easeStandard }
            }

            MouseArea {
                anchors.fill: parent
                enabled: ValoraI18n.languageChosen
                onClicked: ValoraI18n.closePicker()
            }
        }

        ValoraSurface {
            id: card

            width: Math.min(parent.width - 48, 500)
            height: 336
            anchors.centerIn: parent
            surfaceRadius: 12
            raised: true
            showSheen: false
            border.color: ValoraTheme.borderStrong
            opacity: panelWindow.entered ? 1 : 0
            focus: panelWindow.visible

            Behavior on opacity {
                NumberAnimation { duration: ValoraMotion.standard; easing.type: ValoraMotion.easeStandard }
            }

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.topMargin: 14
                anchors.bottomMargin: 14
                width: 2
                radius: 1
                color: ValoraTheme.accent
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 22
                anchors.rightMargin: 20
                anchors.topMargin: 18
                anchors.bottomMargin: 17
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 9

                    ValoraIcon {
                        text: "language"
                        iconSize: 18
                        fill: 1
                        color: ValoraTheme.accent
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Text {
                            text: "VALORA"
                            color: ValoraTheme.text
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            font.letterSpacing: 1.9
                        }

                        Text {
                            text: "はじめまして · First setup"
                            color: ValoraTheme.textFaint
                            font.pixelSize: 7
                        }
                    }

                    ValoraIconButton {
                        visible: ValoraI18n.languageChosen
                        buttonSize: 28
                        iconSize: 14
                        icon: "close"
                        transparentIdle: true
                        showSheen: false
                        hoverScale: 1
                        pressedScale: 1
                        onClicked: ValoraI18n.closePicker()
                    }
                }

                Item { Layout.preferredHeight: 20 }

                Text {
                    Layout.fillWidth: true
                    text: ValoraI18n.tr("Choose your language")
                    color: ValoraTheme.text
                    font.pixelSize: 22
                    font.weight: Font.DemiBold
                    font.letterSpacing: -0.4
                }

                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: 5
                    text: ValoraI18n.tr("This language will be used across the entire Valora shell.")
                    color: ValoraTheme.textMuted
                    font.pixelSize: 9
                    lineHeight: 1.2
                    wrapMode: Text.WordWrap
                }

                Item { Layout.preferredHeight: 18 }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    LanguageCard {
                        Layout.fillWidth: true
                        code: "en_US"
                        title: "English"
                        subtitle: "English (US)"
                        glyph: "EN"
                    }

                    LanguageCard {
                        Layout.fillWidth: true
                        code: "ru_RU"
                        title: "Русский"
                        subtitle: "Русский язык"
                        glyph: "RU"
                    }
                }

                Item { Layout.fillHeight: true }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: ValoraTheme.borderFaint
                }

                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: 10
                    text: ValoraI18n.tr("You can change it later in Settings.")
                    color: ValoraTheme.textFaint
                    font.pixelSize: 8
                    horizontalAlignment: Text.AlignHCenter
                }
            }

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape && ValoraI18n.languageChosen) {
                    ValoraI18n.closePicker()
                    event.accepted = true
                }
            }
        }

        IpcHandler {
            target: "language"
            function open(): void { ValoraI18n.openPicker() }
            function close(): void { ValoraI18n.closePicker() }
            function current(): string { return ValoraI18n.language }
            function set(code: string): void { ValoraI18n.setLanguage(code) }
        }
    }

    component LanguageCard: ValoraSurface {
        id: languageCard

        required property string code
        required property string title
        required property string subtitle
        required property string glyph
        readonly property bool selected: ValoraI18n.languageChosen && ValoraI18n.language === code

        Layout.preferredHeight: 92
        surfaceRadius: 9
        active: selected
        interactive: true
        hovered: pointer.containsMouse || activeFocus
        pressed: pointer.pressed
        showSheen: false
        activeFocusOnTab: true
        hoverScale: 1
        pressedScale: 1
        border.color: selected
            ? ValoraTheme.accentBorder
            : hovered ? ValoraTheme.borderStrong : ValoraTheme.borderFaint

        Rectangle {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: languageCard.selected ? 30 : languageCard.hovered ? 18 : 8
            radius: 1
            color: ValoraTheme.accent
            opacity: languageCard.selected ? 1 : languageCard.hovered ? 0.42 : 0
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 10
            spacing: 10

            Rectangle {
                Layout.preferredWidth: 38
                Layout.preferredHeight: 28
                radius: 7
                color: ValoraTheme.accentSoft
                border.width: 1
                border.color: ValoraTheme.accentBorder

                Text {
                    anchors.centerIn: parent
                    text: languageCard.glyph
                    color: ValoraTheme.accent
                    font.pixelSize: 9
                    font.weight: Font.Bold
                    font.letterSpacing: 0.7
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: languageCard.title
                    color: ValoraTheme.text
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }

                Text {
                    Layout.fillWidth: true
                    text: languageCard.subtitle
                    color: ValoraTheme.textMuted
                    font.pixelSize: 8
                }
            }

            ValoraIcon {
                visible: languageCard.selected
                text: "check_circle"
                iconSize: 16
                fill: 1
                color: ValoraTheme.accent
            }
        }

        MouseArea {
            id: pointer
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: languageCard.forceActiveFocus()
            onClicked: ValoraI18n.setLanguage(languageCard.code)
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                ValoraI18n.setLanguage(languageCard.code)
                event.accepted = true
            }
        }
    }
}
