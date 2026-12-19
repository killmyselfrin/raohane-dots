pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.modules.valora.config

ValoraSurface {
    id: card

    // status returns 0 (enabled), 2 (disabled), 3 (missing Fish), 4 (foreign file).
    property int stateCode: -1
    property bool changed: false
    readonly property string title: qsTr("Fish terminal theme")
    readonly property string detail: {
        if (stateCode === -1) return "Valora Nocturne"
        if (stateCode === 3) return qsTr("Install Fish to use this theme. On Arch run sudo pacman -S fish.")
        if (stateCode === 4) return qsTr("A different valora-nocturne.fish file already exists in conf.d.")
        if (stateCode !== 0 && stateCode !== 2) return qsTr("Could not change the Fish theme. Check your Fish configuration.")
        if (changed) return qsTr("Open a new Fish session to see the change.")
        return qsTr("Valora Nocturne · Git branch, command duration and errors")
    }
    implicitHeight: body.implicitHeight + 24
    Layout.preferredHeight: implicitHeight
    surfaceRadius: ValoraTheme.radiusSmall
    idleColor: ValoraTheme.surfaceSubtle
    border.color: activeFocus ? ValoraTheme.accent : ValoraTheme.borderFaint
    function run(action: string): void {
        if (helper.running) return
        helper.command = ["bash", ValoraPaths.join(ValoraPaths.scriptsPath, "fish-theme.sh"), action]
        helper.running = true
    }
    onVisibleChanged: if (visible) run("status")
    Component.onCompleted: if (visible) run("status")
    Process {
        id: helper
        onExited: (code, status) => {
            const action = command[2]
            card.changed = action !== "status" && code === 0
            card.stateCode = card.changed ? (action === "enable" ? 0 : 2) : code
        }
    }

    ColumnLayout {
        id: body
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 14 }
        spacing: 9
        RowLayout {
            Layout.fillWidth: true
            ValoraIcon { text: "terminal"; iconSize: 20; color: ValoraTheme.accent }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    Layout.fillWidth: true
                    text: card.title
                    font.family: ValoraTheme.interfaceFont
                    font.pixelSize: ValoraTheme.typeBody
                    font.weight: Font.DemiBold
                    color: ValoraTheme.text
                    wrapMode: Text.WordWrap
                }
                Text {
                    Layout.fillWidth: true
                    text: card.detail
                    font.family: ValoraTheme.interfaceFont
                    font.pixelSize: ValoraTheme.typeLabel
                    color: ValoraTheme.textMuted
                    wrapMode: Text.WordWrap
                }
            }
            ValoraSwitch {
                Accessible.name: card.title
                checked: card.stateCode === 0
                enabled: !helper.running && (card.stateCode === 0 || card.stateCode === 2)
                onToggled: value => card.run(value ? "enable" : "disable")
            }
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 108
            radius: 8
            color: ValoraTheme.surfaceDeep
            RowLayout {
                anchors { fill: parent; margins: 12 }
                spacing: 18
                Text {
                    visible: card.width > 330
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 15
                    color: ValoraTheme.accent
                    text: "⢀⣀⠀⠀⠀⠀⠀⠀⣀⡀\n⠸⣿⣿⣦⡀⢀⣴⣿⣿⠇\n⠀⠙⢿⣿⣷⣾⣿⡿⠋⠀\n⠀⢀⣾⡿⢹⡏⢿⣷⡀⠀\n⠀⠘⠋⠀⠀⠀⠀⠙⠃⠀"
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    Text {
                        color: ValoraTheme.text
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                        text: "  Fish      Linux"
                    }
                    Row {
                        spacing: 6
                        Repeater {
                            model: [ValoraTheme.accent, ValoraTheme.accentSecondary, ValoraTheme.success,
                                ValoraTheme.error, ValoraTheme.textMuted]
                            delegate: Rectangle {
                                required property color modelData
                                width: 10
                                height: width
                                radius: 5
                                color: modelData
                            }
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        color: ValoraTheme.text
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                        textFormat: Text.StyledText
                        elide: Text.ElideRight
                        text: '<font color="' + ValoraTheme.accent + '">  ~/Valora</font>   main<br><font color="'
                            + ValoraTheme.success + '">❯ git</font> status'
                    }
                }
            }
        }
    }
}
