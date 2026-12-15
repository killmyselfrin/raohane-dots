pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

Item {
    id: root

    required property string identityText
    required property string timeText
    required property string dateText

    property bool expanded: false
    signal layoutRequested()
    signal launcherRequested()
    signal settingsRequested()
    signal powerRequested()

    property bool drawer: false
    readonly property bool singleRow: drawer && width >= 340
    readonly property bool compactHeader: !singleRow && width < 780
    readonly property bool iconSearch: singleRow || width < 300

    implicitHeight: headerLayout.implicitHeight + 2 * headerLayout.anchors.margins

    RaohaneSurface {
        anchors.fill: parent
        surfaceRadius: RaohaneTheme.radiusLarge
        raised: true
        idleColor: RaohaneTheme.surfaceRaised
        idleBorderColor: RaohaneTheme.borderFaint
    }

    GridLayout {
        id: headerLayout
        anchors.fill: parent
        anchors.margins: root.singleRow ? 7 : RaohaneTheme.spacing
        columnSpacing: RaohaneTheme.spacingSmall
        rowSpacing: RaohaneTheme.spacing
        columns: root.compactHeader ? 2 : 3

        RowLayout {
            Layout.row: 0
            Layout.column: 0
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: RaohaneTheme.spacingSmall

            RaohaneSurface {
                Layout.preferredWidth: 38
                Layout.preferredHeight: 38
                visible: root.width >= 270
                surfaceRadius: RaohaneTheme.radius
                active: true
                showSheen: false
                showInnerRim: false

                RaohaneIcon {
                    anchors.centerIn: parent
                    text: "spa"
                    iconSize: 20
                    color: RaohaneTheme.accent
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 2

                Text {
                    font.family: RaohaneTheme.interfaceFont
                    Layout.fillWidth: true
                    text: root.singleRow && root.identityText ? root.identityText : qsTr("Control Center")
                    textFormat: Text.PlainText
                    color: RaohaneTheme.text
                    font.pixelSize: RaohaneTheme.typeTitle
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    font.family: RaohaneTheme.interfaceFont
                    Layout.fillWidth: true
                    text: root.singleRow ? root.dateText : root.identityText
                    textFormat: Text.PlainText
                    visible: text.length > 0
                    color: RaohaneTheme.textMuted
                    font.pixelSize: RaohaneTheme.typeLabel
                    elide: Text.ElideMiddle
                }
            }
        }

        ColumnLayout {
            visible: !root.singleRow
            Layout.row: 0
            Layout.column: 1
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            Layout.maximumWidth: Math.max(0, root.width * 0.44)
            spacing: 0

            Text {
                font.family: RaohaneTheme.interfaceFont
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideRight
                text: root.timeText
                color: RaohaneTheme.text
                font.pixelSize: RaohaneTheme.typeDisplay + (root.compactHeader ? 9 : 2)
                font.weight: Font.DemiBold
            }

            Text {
                font.family: RaohaneTheme.interfaceFont
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideRight
                text: root.dateText
                color: RaohaneTheme.textMuted
                font.pixelSize: RaohaneTheme.typeLabel
            }
        }

        RowLayout {
            objectName: "controlCenterActions"
            Layout.row: root.compactHeader ? 1 : 0
            Layout.column: root.compactHeader ? 0 : 2
            Layout.columnSpan: root.compactHeader ? 2 : 1
            Layout.fillWidth: root.compactHeader
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            spacing: RaohaneTheme.spacingSmall

            RaohaneSurface {
                id: searchButton
                objectName: "controlCenterSearch"
                Layout.fillWidth: root.compactHeader
                Layout.minimumWidth: 36
                Layout.preferredWidth: root.compactHeader || root.singleRow ? 36 : 210
                Layout.preferredHeight: 36
                surfaceRadius: RaohaneTheme.radius
                interactive: true
                Accessible.role: Accessible.Button
                Accessible.name: qsTr("Search")
                Accessible.onPressAction: root.launcherRequested()
                hovered: searchMouse.containsMouse || activeFocus
                pressed: searchMouse.pressed
                activeFocusOnTab: true
                idleColor: RaohaneTheme.surfaceSubtle
                idleBorderColor: RaohaneTheme.borderFaint
                hoverBorderColor: RaohaneTheme.borderStrong

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: RaohaneTheme.spacing
                    anchors.rightMargin: RaohaneTheme.spacing
                    spacing: RaohaneTheme.spacingSmall

                    RaohaneIcon {
                        Layout.fillWidth: root.iconSearch
                        text: "search"
                        iconSize: 16
                        color: searchButton.hovered ? RaohaneTheme.accent : RaohaneTheme.textMuted
                    }

                    Text {
                        font.family: RaohaneTheme.interfaceFont
                        visible: !root.iconSearch
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        text: qsTr("Search")
                        color: RaohaneTheme.text
                        font.pixelSize: RaohaneTheme.typeBody
                        elide: Text.ElideRight
                    }

                    Text {
                        font.family: RaohaneTheme.interfaceFont
                        visible: !root.compactHeader && !root.singleRow
                        text: "SUPER + R"
                        color: RaohaneTheme.textFaint
                        font.pixelSize: RaohaneTheme.typeCaption
                    }
                }

                MouseArea {
                    id: searchMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPressed: searchButton.forceActiveFocus()
                    onClicked: root.launcherRequested()
                }

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                        root.launcherRequested()
                        event.accepted = true
                    }
                }
            }

            HeaderButton {
                objectName: "controlCenterLayout"
                icon: root.expanded ? "close_fullscreen" : "open_in_full"
                Accessible.name: root.expanded ? qsTr("Compact controls") : qsTr("Expand controls")
                onClicked: root.layoutRequested()
            }

            HeaderButton {
                objectName: "controlCenterSettings"
                icon: "settings"
                Accessible.name: qsTr("Settings")
                onClicked: root.settingsRequested()
            }

            HeaderButton {
                objectName: "controlCenterPower"
                icon: "power_settings_new"
                emphasized: true
                Accessible.name: qsTr("Power")
                onClicked: root.powerRequested()
            }
        }
    }

    component HeaderButton: RaohaneIconButton {
        Layout.preferredWidth: 36
        Layout.preferredHeight: 36
        buttonSize: 36
        iconSize: 17
        showSheen: false
        Accessible.role: Accessible.Button
        Accessible.onPressAction: clicked()
    }
}
