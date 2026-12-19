pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.modules.valora.config

ValoraSurface {
    id: card

    readonly property string current: ValoraConfig.cursorTheme
    implicitHeight: body.implicitHeight + 28
    Layout.preferredHeight: implicitHeight
    surfaceRadius: ValoraTheme.radiusSmall
    idleColor: ValoraTheme.surfaceSubtle
    border.color: activeFocus ? ValoraTheme.accent : ValoraTheme.borderFaint

    ColumnLayout {
        id: body
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 14 }
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            ValoraIcon { text: "mouse"; iconSize: 20; color: ValoraTheme.accent }
            Text {
                Layout.fillWidth: true
                text: qsTr("Mouse cursor")
                font.family: ValoraTheme.interfaceFont
                font.pixelSize: ValoraTheme.typeBody
                font.weight: Font.DemiBold
                color: ValoraTheme.text
                wrapMode: Text.WordWrap
            }
            RowLayout {
                visible: card.current !== "system"
                spacing: 4
                Repeater {
                    model: [24, 32, 40, 48]
                    delegate: Choice {
                        required property int modelData
                        selected: modelData === ValoraConfig.cursorSize
                        text: String(modelData)
                        Accessible.name: qsTr("Cursor size") + " " + text
                        implicitWidth: 37
                        implicitHeight: 29
                        onClicked: ValoraDesktopStyle.choose(card.current, modelData)
                    }
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: width < 410 ? 2 : 4
            columnSpacing: 6
            rowSpacing: 6
            Repeater {
                model: ["system", "Iris", "Frost", "Ink"]
                delegate: Choice {
                    id: option
                    required property string modelData
                    readonly property bool system: modelData === "system"
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: 82
                    selected: card.current === modelData
                    text: system ? qsTr("System cursor") : modelData
                    onClicked: ValoraDesktopStyle.choose(modelData, ValoraConfig.cursorSize)
                    contentItem: ColumnLayout {
                        spacing: 3
                        ValoraIcon {
                            visible: option.system
                            Layout.alignment: Qt.AlignHCenter
                            iconSize: 28
                            text: "settings_backup_restore"
                            color: ValoraTheme.accent
                        }
                        Image {
                            visible: !option.system
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: 38
                            Layout.preferredHeight: 38
                            sourceSize: Qt.size(76, 76)
                            source: option.system ? "" : ValoraPaths.fileUrl(ValoraPaths.join(
                                ValoraPaths.assetsPath, "cursors/Valora-" + option.modelData + "/preview.svg"))
                        }
                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            color: option.selected ? ValoraTheme.accent : ValoraTheme.text
                            font.family: ValoraTheme.interfaceFont
                            font.pixelSize: ValoraTheme.typeBody
                            text: option.text
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
        Text {
            visible: ValoraDesktopStyle.failed
            Layout.fillWidth: true
            text: qsTr("Could not apply the cursor. Check Hyprland and the theme links in ~/.icons.")
            font.pixelSize: ValoraTheme.typeLabel
            font.family: ValoraTheme.interfaceFont
            color: ValoraTheme.error
            wrapMode: Text.WordWrap
        }
    }

    component Choice: Button {
        id: button
        required property bool selected
        enabled: !ValoraDesktopStyle.busy
        Accessible.name: text
        Accessible.checkable: true
        Accessible.checked: selected
        contentItem: Text {
            text: button.text
            color: button.selected ? ValoraTheme.accent : ValoraTheme.text
            font.family: ValoraTheme.interfaceFont
            font.pixelSize: ValoraTheme.typeBody
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: ValoraTheme.radiusSmall
            color: button.selected ? ValoraTheme.accentSoft : button.hovered ? ValoraTheme.surfaceHover : ValoraTheme.surfaceDeep
            border.color: button.selected || button.visualFocus ? ValoraTheme.accent : ValoraTheme.borderFaint
            Behavior on color { ColorAnimation { duration: ValoraMotion.micro } }
        }
    }
}
