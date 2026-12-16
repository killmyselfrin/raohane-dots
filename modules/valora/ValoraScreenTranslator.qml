pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.modules.valora.services

// On-demand presentation for the resident ValoraScreenTranslation transaction
// service. OCR/translation continues after this component is destroyed and the
// resident surface router reopens the presentation when a result is ready.
Scope {
    id: root

    property bool copied: false

    readonly property var focusedScreen: Quickshell.screens.find(candidate => candidate.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0]

    function close(): void {
        ValoraState.setPrimaryOpen("screenTranslator", false)
    }

    function startTranslation(): void {
        if (!ValoraScreenTranslation.start())
            return
        root.close()
    }

    Timer {
        id: copiedTimer
        interval: 1200
        repeat: false
        onTriggered: root.copied = false
    }

    PanelWindow {
        id: translatorWindow

        visible: ValoraState.screenTranslatorOpen
        screen: root.focusedScreen
        color: "black"
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        WlrLayershell.namespace: "quickshell:valora-screen-translator"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        onVisibleChanged: {
            if (visible) {
                translatorPanel.entered = false
                Qt.callLater(() => {
                    translatorPanel.entered = true
                    translatorPanel.forceActiveFocus()
                })
            } else {
                translatorPanel.entered = false
            }
        }

        FocusScope {
            anchors.fill: parent
            focus: translatorWindow.visible

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    root.close()
                    event.accepted = true
                }
            }

            ScreencopyView {
                anchors.fill: parent
                captureSource: translatorWindow.screen
                live: false
            }

            Rectangle {
                anchors.fill: parent
                color: ValoraTheme.dark
                    ? Qt.rgba(0.005, 0.008, 0.018, 0.72)
                    : Qt.rgba(0.18, 0.17, 0.15, 0.26)
                opacity: translatorPanel.entered ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: ValoraMotion.standard
                        easing.type: translatorPanel.entered ? ValoraMotion.easeStandard : ValoraMotion.easeExit
                    }
                }
            }

            ValoraSurface {
                id: translatorPanel
                property bool entered: false

                anchors.centerIn: parent
                width: Math.min(parent.width - 80, 840)
                height: Math.min(parent.height - 96, 520)
                surfaceRadius: ValoraTheme.radiusHero
                raised: true
                showSheen: false
                showInnerRim: false
                border.color: ValoraTheme.borderStrong
                clip: true
                opacity: entered ? 1 : 0
                focus: translatorWindow.visible

                transform: Translate {
                    y: translatorPanel.entered || !ValoraMotion.transformMotionEnabled ? 0 : 8
                    Behavior on y {
                        NumberAnimation {
                            duration: ValoraMotion.relaxed
                            easing.type: translatorPanel.entered ? ValoraMotion.easeEmphasized : ValoraMotion.easeExit
                        }
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: ValoraMotion.standard
                        easing.type: translatorPanel.entered ? ValoraMotion.easeStandard : ValoraMotion.easeExit
                    }
                }

                Rectangle {
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        leftMargin: ValoraTheme.panelPadding
                        rightMargin: ValoraTheme.panelPadding
                    }
                    height: 2
                    color: ValoraTheme.accent
                    opacity: translatorPanel.entered ? 0.54 : 0

                    Behavior on opacity { NumberAnimation { duration: ValoraMotion.standard } }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: ValoraTheme.panelPadding
                    spacing: ValoraTheme.spacing + 1

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 48
                        spacing: ValoraTheme.spacing + 1

                        ValoraSurface {
                            Layout.preferredWidth: 38
                            Layout.preferredHeight: 38
                            surfaceRadius: ValoraTheme.radiusLarge
                            active: true
                            raised: false
                            showSheen: false
                            showInnerRim: false

                            ValoraIcon {
                                anchors.centerIn: parent
                                text: "translate"
                                iconSize: 19
                                fill: 1
                                symbolWeight: 560
                                color: ValoraTheme.accent
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                text: qsTr("Screen Translator")
                                color: ValoraTheme.text
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                                font.letterSpacing: -0.2
                            }

                            Text {
                                Layout.fillWidth: true
                                text: ValoraScreenTranslation.errorText.length > 0
                                    ? ValoraScreenTranslation.errorText
                                    : ValoraScreenTranslation.busy
                                        ? qsTr("Capturing and translating…")
                                        : qsTr("Capture a region and translate recognized text")
                                color: ValoraScreenTranslation.errorText.length > 0
                                    ? ValoraTheme.critical
                                    : ValoraScreenTranslation.busy
                                        ? ValoraTheme.accent
                                        : ValoraTheme.textFaint
                                font.pixelSize: 8
                                elide: Text.ElideRight
                            }
                        }

                        ValoraSurface {
                            id: languageButton
                            Layout.preferredWidth: 78
                            Layout.preferredHeight: 32
                            surfaceRadius: ValoraTheme.radius
                            active: true
                            raised: false
                            showSheen: false
                            showInnerRim: false
                            interactive: true
                            enabled: !ValoraScreenTranslation.busy
                            hovered: languageMouse.containsMouse || activeFocus
                            pressed: languageMouse.pressed
                            activeFocusOnTab: enabled
                            hoverScale: 1
                            pressedScale: 1
                            opacity: enabled ? 1 : ValoraMotion.disabledOpacity
                            border.color: hovered ? ValoraTheme.accentBorder : ValoraTheme.borderFaint

                            Row {
                                anchors.centerIn: parent
                                spacing: 5

                                Text {
                                    text: ValoraScreenTranslation.targetLanguage === "ru" ? "EN" : "RU"
                                    color: ValoraTheme.textFaint
                                    font.pixelSize: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                ValoraIcon {
                                    text: "arrow_forward"
                                    iconSize: 11
                                    color: ValoraTheme.accent
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    text: ValoraScreenTranslation.targetLanguage.toUpperCase()
                                    color: ValoraTheme.text
                                    font.pixelSize: 8
                                    font.weight: Font.DemiBold
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            MouseArea {
                                id: languageMouse
                                anchors.fill: parent
                                enabled: languageButton.enabled
                                hoverEnabled: true
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onPressed: languageButton.forceActiveFocus()
                                onClicked: ValoraScreenTranslation.toggleTargetLanguage()
                            }

                            Keys.onPressed: event => {
                                if (!languageButton.enabled)
                                    return
                                if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                    ValoraScreenTranslation.toggleTargetLanguage()
                                    event.accepted = true
                                }
                            }
                        }

                        ValoraIconButton {
                            buttonSize: 32
                            iconSize: 15
                            icon: "close"
                            transparentIdle: true
                            showSheen: false
                            hoverScale: 1
                            pressedScale: 1
                            onClicked: root.close()
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: ValoraTheme.borderFaint
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: ValoraTheme.spacing

                        TextPanel {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            title: qsTr("Recognized text")
                            icon: "document_scanner"
                            value: ValoraScreenTranslation.sourceText.length > 0
                                ? ValoraScreenTranslation.sourceText
                                : qsTr("No capture yet. Press Capture area to begin.")
                            empty: ValoraScreenTranslation.sourceText.length === 0
                        }

                        TextPanel {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            title: ValoraScreenTranslation.targetLanguage === "ru"
                                ? qsTr("Translation · Russian")
                                : qsTr("Translation · English")
                            icon: "translate"
                            value: ValoraScreenTranslation.translatedText.length > 0
                                ? ValoraScreenTranslation.translatedText
                                : qsTr("The translated text will appear here.")
                            empty: ValoraScreenTranslation.translatedText.length === 0
                            highlighted: ValoraScreenTranslation.translatedText.length > 0
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: ValoraTheme.borderFaint
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        spacing: ValoraTheme.spacingSmall + 1

                        Text {
                            Layout.fillWidth: true
                            text: ValoraScreenTranslation.busy
                                ? qsTr("Working in background…")
                                : qsTr("Select a region of the current screen")
                            color: ValoraScreenTranslation.busy ? ValoraTheme.accent : ValoraTheme.textFaint
                            font.pixelSize: 8
                            elide: Text.ElideRight
                        }

                        ActionButton {
                            Layout.preferredWidth: 150
                            icon: root.copied ? "check_circle" : "content_copy"
                            title: root.copied ? qsTr("Copied") : qsTr("Copy translation")
                            enabled: ValoraScreenTranslation.translatedText.length > 0
                            onTriggered: {
                                Quickshell.clipboardText = ValoraScreenTranslation.translatedText
                                root.copied = true
                                copiedTimer.restart()
                            }
                        }

                        ActionButton {
                            Layout.preferredWidth: 150
                            icon: "crop_free"
                            title: ValoraScreenTranslation.busy ? qsTr("Working…") : qsTr("Capture area")
                            primary: true
                            enabled: !ValoraScreenTranslation.busy
                            onTriggered: root.startTranslation()
                        }
                    }
                }
            }
        }
    }

    component TextPanel: ValoraSurface {
        id: panel

        required property string title
        required property string icon
        required property string value
        property bool empty: false
        property bool highlighted: false

        surfaceRadius: ValoraTheme.radiusLarge
        raised: false
        showSheen: false
        showInnerRim: false
        color: ValoraTheme.surfaceDeep
        border.color: highlighted ? ValoraTheme.accentBorder : ValoraTheme.borderFaint

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: ValoraTheme.spacing + 2
            spacing: ValoraTheme.spacingSmall

            RowLayout {
                Layout.fillWidth: true
                spacing: ValoraTheme.spacingSmall

                ValoraIcon {
                    text: panel.icon
                    iconSize: 14
                    fill: panel.highlighted ? 1 : 0
                    color: panel.highlighted ? ValoraTheme.accent : ValoraTheme.textFaint
                }

                Text {
                    Layout.fillWidth: true
                    text: panel.title
                    color: panel.highlighted ? ValoraTheme.accent : ValoraTheme.textMuted
                    font.pixelSize: 8
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: ValoraTheme.borderFaint
            }

            TextEdit {
                Layout.fillWidth: true
                Layout.fillHeight: true
                readOnly: true
                selectByMouse: true
                text: panel.value
                color: panel.empty ? ValoraTheme.textFaint : ValoraTheme.text
                selectionColor: ValoraTheme.accentSoft
                selectedTextColor: ValoraTheme.text
                font.pixelSize: panel.highlighted ? 11 : 10
                font.weight: panel.highlighted ? Font.Medium : Font.Normal
                wrapMode: TextEdit.Wrap
                clip: true
            }
        }
    }

    component ActionButton: ValoraSurface {
        id: button

        required property string icon
        required property string title
        property bool primary: false
        signal triggered()

        Layout.preferredHeight: 34
        surfaceRadius: ValoraTheme.radius
        active: primary
        transparentIdle: !primary && !hovered
        raised: false
        showSheen: false
        showInnerRim: false
        interactive: true
        hovered: pointer.containsMouse || activeFocus
        pressed: pointer.pressed
        hoverScale: 1
        pressedScale: 1
        activeFocusOnTab: enabled
        opacity: enabled ? 1 : ValoraMotion.disabledOpacity
        border.color: primary ? ValoraTheme.accentBorder
            : hovered ? ValoraTheme.borderStrong : ValoraTheme.borderFaint

        Row {
            anchors.centerIn: parent
            spacing: 6

            ValoraIcon {
                text: button.icon
                iconSize: 13
                fill: button.primary || button.hovered ? 1 : 0
                symbolWeight: button.primary ? 550 : button.hovered ? 500 : 420
                color: button.primary ? ValoraTheme.accent
                    : button.hovered ? ValoraTheme.text : ValoraTheme.textMuted
            }

            Text {
                text: button.title
                color: button.primary ? ValoraTheme.accent : ValoraTheme.text
                font.pixelSize: 8
                font.weight: Font.DemiBold
            }
        }

        MouseArea {
            id: pointer
            anchors.fill: parent
            enabled: button.enabled
            hoverEnabled: true
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onPressed: button.forceActiveFocus()
            onClicked: button.triggered()
        }

        Keys.onPressed: event => {
            if (!button.enabled)
                return
            if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                button.triggered()
                event.accepted = true
            }
        }

        Behavior on opacity {
            NumberAnimation { duration: ValoraMotion.micro; easing.type: ValoraMotion.easeStandard }
        }
    }
}
