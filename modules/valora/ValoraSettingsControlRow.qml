pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

import qs.modules.valora.config

ValoraSurface {
    id: root

    property var entry: null
    property bool lastRow: false
    property bool highlighted: false

    readonly property bool toggleRow: root.entry?.type === "toggle"
    readonly property bool numberRow: root.entry?.type === "number"
    readonly property bool textRow: root.entry?.type === "text"
    readonly property bool choiceRow: root.entry?.type === "choice"
    readonly property var choiceOptions: root.entry?.options ?? []
    readonly property bool rowHovered: rowHover.hovered || activeFocus
    readonly property bool compactRow: width < 620

    height: root.numberRow && root.compactRow ? 80 : root.textRow ? 64 : 56
    activeFocusOnTab: root.toggleRow || root.numberRow || root.choiceRow
    surfaceRadius: ValoraTheme.radiusSmall
    active: root.highlighted
    idleColor: ValoraTheme.surfaceDeep
    showSheen: false
    showInnerRim: false
    hovered: root.rowHovered
    hoverColor: ValoraTheme.surfaceHover
    activeColor: ValoraTheme.accentSoft
    activeBorderColor: "transparent"
    border.width: 0
    showStateRail: false

    readonly property var currentValue: !entry ? undefined
        : entry.style ? ValoraConfig.style[entry.key] : ValoraConfig[entry.key]

    function writeValue(value): void {
        if (!entry || value === root.currentValue) return
        const prior = ValoraConfig.lastControlEdit
        const now = Date.now()
        const sameGesture = entry.type === "number" && prior?.key === entry.key
            && prior.after === root.currentValue && now - prior.time < 450
        ValoraConfig.lastControlEdit = {
            key: entry.key, style: Boolean(entry.style), time: now,
            before: sameGesture ? prior.before : root.currentValue, after: value
        }
        if (entry.style) {
            const next = Object.assign({}, ValoraConfig.style)
            next[entry.key] = value
            ValoraConfig.style = ValoraConfig.sanitizeStyle(next)
        } else {
            ValoraConfig[root.entry.key] = value
        }
    }

    function changeNumber(delta: real): void {
        if (!root.entry)
            return
        const current = Number(root.currentValue ?? 0)
        const minimum = Number(root.entry.min)
        const maximum = Number(root.entry.max)
        root.writeValue(Math.max(minimum, Math.min(maximum, current + delta)))
    }

    function numberText(): string {
        if (!root.entry)
            return ""
        const value = Number(root.currentValue ?? 0)
        const step = Number(root.entry.step ?? 1)
        if (step > 0 && step < 0.1)
            return value.toFixed(2)
        if (step > 0 && step < 1)
            return value.toFixed(1)
        return String(Math.round(value))
    }

    function currentChoiceIndex(): int {
        if (!root.entry || root.choiceOptions.length === 0)
            return -1
        const current = String(ValoraConfig[root.entry.key] ?? "")
        for (let i = 0; i < root.choiceOptions.length; ++i) {
            const option = root.choiceOptions[i]
            if (String(option.value) === current || (option.aliases ?? []).includes(current))
                return i
        }
        return 0
    }

    function currentChoice(): var {
        const index = root.currentChoiceIndex()
        return index >= 0 && index < root.choiceOptions.length ? root.choiceOptions[index] : null
    }

    function setChoice(index: int): void {
        if (!root.entry || index < 0 || index >= root.choiceOptions.length)
            return
        const optionValue = root.choiceOptions[index].value
        ValoraConfig[root.entry.key] = typeof optionValue === "number"
            ? Number(optionValue)
            : String(optionValue)
    }

    function changeChoice(delta: int): void {
        if (!root.entry || root.choiceOptions.length === 0)
            return
        const current = Math.max(0, root.currentChoiceIndex())
        root.setChoice((current + delta + root.choiceOptions.length) % root.choiceOptions.length)
    }

    readonly property string rowIcon: {
        const key = String(entry?.key ?? "").toLowerCase()
        if (key.includes("volume")) return "volume_up"
        if (key.includes("mic")) return "mic"
        if (key.includes("brightness")) return "brightness_6"
        if (key.includes("night") || key.includes("temperature")) return "nightlight"
        if (key.includes("wallpaper")) return "wallpaper"
        if (key.includes("dock")) return "dock_to_bottom"
        if (key.includes("notification")) return "notifications"
        if (key.includes("capture")) return "screenshot"
        if (key.includes("awake")) return "bedtime"
        if (key.includes("launcher")) return "search"
        if (key.includes("media")) return "music_note"
        if (key.includes("profile")) return "person"
        return numberRow ? "tune" : textRow ? "edit" : "settings"
    }

    RowLayout {
        id: standardRow
        visible: !root.numberRow
        anchors.fill: parent
        anchors.leftMargin: ValoraTheme.panelPadding
        anchors.rightMargin: ValoraTheme.panelPadding
        spacing: root.compactRow ? ValoraTheme.spacing : ValoraTheme.spacing + ValoraTheme.spacingSmall

        ValoraIcon {
            visible: !root.compactRow
            text: root.rowIcon
            iconSize: 18
            color: root.highlighted ? ValoraTheme.accent : ValoraTheme.textMuted
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 2

            Text {
                font.family: ValoraTheme.interfaceFont
                Layout.fillWidth: true
                text: root.entry?.label ?? ""
                color: ValoraTheme.text
                font.pixelSize: 13
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            Text {
                font.family: ValoraTheme.interfaceFont
                Layout.fillWidth: true
                text: root.entry?.detail ?? ""
                color: ValoraTheme.textMuted
                font.pixelSize: 11
                lineHeight: 1.16
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
        }

        ValoraSwitch {
            visible: root.toggleRow
            Layout.preferredWidth: 44
            Layout.preferredHeight: 26
            checked: root.entry ? Boolean(root.currentValue) : false
            enabled: false
            opacity: 1
        }

        Controls.ComboBox {
            id: choiceCombo
            visible: root.choiceRow
            Layout.preferredWidth: root.compactRow ? Math.max(168, root.width * 0.36) : 210
            Layout.preferredHeight: 36
            model: root.choiceOptions
            currentIndex: root.currentChoiceIndex()
            textRole: "label"
            hoverEnabled: true
            leftPadding: 12
            rightPadding: 34
            topPadding: 0
            bottomPadding: 0

            onActivated: index => root.setChoice(index)

            background: Rectangle {
                radius: ValoraTheme.radiusSmall
                color: choiceCombo.popup.visible || choiceCombo.activeFocus
                    ? ValoraTheme.surfaceHover
                    : ValoraTheme.surfaceDeep
                border.width: 1
                border.color: choiceCombo.popup.visible || choiceCombo.activeFocus
                    ? ValoraTheme.accentBorder
                    : choiceCombo.hovered ? ValoraTheme.borderStrong : ValoraTheme.borderFaint

                Behavior on color { ColorAnimation { duration: ValoraMotion.micro } }
                Behavior on border.color { ColorAnimation { duration: ValoraMotion.micro } }
            }

            contentItem: RowLayout {
                spacing: ValoraTheme.spacingSmall

                Rectangle {
                    visible: String(root.currentChoice()?.color ?? "").length > 0
                    Layout.preferredWidth: 14
                    Layout.preferredHeight: 14
                    radius: 7
                    color: root.currentChoice()?.color ?? "transparent"
                    border.width: 1
                    border.color: ValoraTheme.borderStrong
                }

                ValoraIcon {
                    visible: String(root.currentChoice()?.icon ?? "").length > 0
                    text: root.currentChoice()?.icon ?? "tune"
                    iconSize: 14
                    color: ValoraTheme.accent
                }

                Text {
                    font.family: ValoraTheme.interfaceFont
                    Layout.fillWidth: true
                    text: choiceCombo.displayText
                    color: ValoraTheme.text
                    font.pixelSize: 13
                    font.weight: Font.Medium
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }
            }

            indicator: ValoraIcon {
                x: choiceCombo.width - width - 11
                y: (choiceCombo.height - height) / 2
                text: choiceCombo.popup.visible ? "expand_less" : "expand_more"
                iconSize: 14
                color: choiceCombo.popup.visible ? ValoraTheme.accent : ValoraTheme.textMuted
            }

            delegate: Controls.ItemDelegate {
                id: optionDelegate
                required property var modelData
                required property int index

                width: choiceCombo.width - 8
                height: 38
                leftPadding: 10
                rightPadding: 10
                highlighted: choiceCombo.highlightedIndex === index

                background: Rectangle {
                    radius: ValoraTheme.radiusSmall
                    color: optionDelegate.highlighted
                        ? ValoraTheme.surfaceHover
                        : optionDelegate.index === root.currentChoiceIndex()
                            ? ValoraTheme.accentSoft
                            : "transparent"
                }

                contentItem: RowLayout {
                    spacing: ValoraTheme.spacingSmall

                    Rectangle {
                        visible: String(optionDelegate.modelData?.color ?? "").length > 0
                        Layout.preferredWidth: 14
                        Layout.preferredHeight: 14
                        radius: 7
                        color: optionDelegate.modelData?.color ?? "transparent"
                        border.width: 1
                        border.color: ValoraTheme.borderStrong
                    }

                    ValoraIcon {
                        visible: String(optionDelegate.modelData?.icon ?? "").length > 0
                        text: optionDelegate.modelData?.icon ?? "tune"
                        iconSize: 14
                        color: optionDelegate.index === root.currentChoiceIndex()
                            ? ValoraTheme.accent : ValoraTheme.textMuted
                    }

                    Text {
                        font.family: ValoraTheme.interfaceFont
                        Layout.fillWidth: true
                        text: String(optionDelegate.modelData?.label ?? "")
                        color: ValoraTheme.text
                        font.pixelSize: 12
                        font.weight: optionDelegate.index === root.currentChoiceIndex()
                            ? Font.DemiBold : Font.Normal
                        elide: Text.ElideRight
                    }

                    ValoraIcon {
                        visible: optionDelegate.index === root.currentChoiceIndex()
                        text: "check"
                        iconSize: 13
                        fill: 1
                        color: ValoraTheme.accent
                    }
                }
            }

            popup: Controls.Popup {
                y: choiceCombo.height + 4
                width: choiceCombo.width
                padding: 4
                implicitHeight: Math.min(contentItem.implicitHeight + 8, 260)

                background: Rectangle {
                    radius: ValoraTheme.radius
                    color: ValoraTheme.surfaceRaised
                    border.width: 1
                    border.color: ValoraTheme.accentBorder
                }

                contentItem: ListView {
                    clip: true
                    implicitHeight: contentHeight
                    model: choiceCombo.popup.visible ? choiceCombo.delegateModel : null
                    currentIndex: choiceCombo.highlightedIndex
                    spacing: 2
                    boundsBehavior: Flickable.StopAtBounds
                    Controls.ScrollIndicator.vertical: Controls.ScrollIndicator {}
                }
            }
        }

        ValoraSurface {
            visible: root.textRow
            Layout.preferredWidth: root.compactRow ? Math.max(180, root.width * 0.40) : Math.min(320, root.width * 0.44)
            Layout.preferredHeight: 36
            surfaceRadius: ValoraTheme.radiusSmall
            raised: false
            active: field.activeFocus
            showSheen: false
            showInnerRim: false
            idleColor: ValoraTheme.surfaceDeep
            activeColor: ValoraTheme.surfaceHover
            idleBorderColor: ValoraTheme.borderFaint
            activeBorderColor: ValoraTheme.accentBorder

            TextInput {
                id: field
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                verticalAlignment: TextInput.AlignVCenter
                text: root.entry ? String(ValoraConfig[root.entry.key] ?? "") : ""
                color: ValoraTheme.text
                selectionColor: ValoraTheme.accentSoft
                selectedTextColor: ValoraTheme.text
                font.pixelSize: 12
                clip: true
                onEditingFinished: {
                    if (root.entry)
                        ValoraConfig[root.entry.key] = text
                }
            }
        }
    }

    GridLayout {
        id: numberRowLayout
        columns: root.compactRow ? 1 : 2
        visible: root.numberRow
        anchors.fill: parent
        anchors.leftMargin: ValoraTheme.panelPadding
        anchors.rightMargin: ValoraTheme.panelPadding
        anchors.topMargin: 7
        anchors.bottomMargin: 7
        columnSpacing: 14
        rowSpacing: 3

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            ValoraIcon {
                visible: !root.compactRow
                text: root.rowIcon
                iconSize: 18
                color: root.highlighted ? ValoraTheme.accent : ValoraTheme.textMuted
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 1

                Text {
                    font.family: ValoraTheme.interfaceFont
                    Layout.fillWidth: true
                    text: root.entry?.label ?? ""
                    color: ValoraTheme.text
                    font.pixelSize: 13
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }

                Text {
                    font.family: ValoraTheme.interfaceFont
                    Layout.fillWidth: true
                    text: root.entry?.detail ?? ""
                    color: ValoraTheme.textMuted
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }
            }

            ValoraSurface {
                Layout.preferredWidth: Math.max(50, numberValue.implicitWidth + 18)
                Layout.preferredHeight: 24
                surfaceRadius: ValoraTheme.radiusSmall
                raised: false
                showSheen: false
                showInnerRim: false
                idleColor: ValoraTheme.surfaceDeep
                idleBorderColor: "transparent"

                Text {
                    font.family: ValoraTheme.interfaceFont
                    id: numberValue
                    anchors.centerIn: parent
                    text: root.numberText()
                    color: ValoraTheme.textMuted
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }
            }
        }

        ValoraSlider {
            Layout.fillWidth: root.compactRow
            Layout.preferredWidth: root.compactRow ? -1 : Math.min(256, root.width * 0.32)
            Layout.preferredHeight: 24
            from: Number(root.entry?.min ?? 0)
            to: Number(root.entry?.max ?? 1)
            stepSize: Number(root.entry?.step ?? 1)
            value: root.entry ? Number(root.currentValue ?? 0) : 0
            trackHeight: 12
            onMoved: value => {
                if (root.entry)
                    root.writeValue(value)
            }
        }
    }

    ValoraDivider {
        visible: !root.lastRow && !ValoraTheme.mattePreset
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            leftMargin: ValoraTheme.panelPadding
            rightMargin: ValoraTheme.panelPadding
        }
        height: 1
        color: ValoraTheme.borderFaint
        opacity: 0.62
    }

    HoverHandler {
        id: rowHover
    }

    MouseArea {
        id: settingMouse
        anchors.fill: parent
        enabled: root.toggleRow
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.PointingHandCursor
        onPressed: root.forceActiveFocus()
        onClicked: {
            if (root.entry)
                root.writeValue(!Boolean(root.currentValue))
        }
    }

    Keys.onPressed: event => {
        if (!root.entry)
            return
        if (root.toggleRow && (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
            root.writeValue(!Boolean(root.currentValue))
            event.accepted = true
        } else if (root.numberRow && event.key === Qt.Key_Left) {
            root.changeNumber(-Number(root.entry?.step ?? 0))
            event.accepted = true
        } else if (root.numberRow && event.key === Qt.Key_Right) {
            root.changeNumber(Number(root.entry?.step ?? 0))
            event.accepted = true
        } else if (root.choiceRow && event.key === Qt.Key_Left) {
            root.changeChoice(-1)
            event.accepted = true
        } else if (root.choiceRow && event.key === Qt.Key_Right) {
            root.changeChoice(1)
            event.accepted = true
        }
    }
}
