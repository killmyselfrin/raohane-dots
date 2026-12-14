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

    // Below 780 logical pixels the search affordance becomes an icon, while
    // the active profile and time remain visible. Keep all original actions.
    readonly property bool compactHeader: root.width < 780

    implicitHeight: 56

    RowLayout {
        anchors.fill: parent
        spacing: RaohaneTheme.spacing

        RaohaneSurface {
            Layout.preferredWidth: 36
            Layout.preferredHeight: 36
            Layout.alignment: Qt.AlignVCenter
            surfaceRadius: 18
            raised: false
            active: false
            showSheen: false
            showInnerRim: false
            idleColor: RaohaneTheme.accent
            idleBorderColor: "transparent"

            RaohaneIcon {
                anchors.centerIn: parent
                text: "spa"
                iconSize: 19
                fill: 1
                symbolWeight: 560
                grade: 40
                color: RaohaneTheme.onAccent
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 0

            Text {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: root.expanded ? "Raohane" : root.identityText
                color: RaohaneTheme.text
                font.pixelSize: RaohaneTheme.typeTitle
                font.weight: Font.DemiBold
                font.letterSpacing: 0.2
            }

            Text {
                Layout.fillWidth: true
                text: root.expanded ? root.identityText : root.dateText
                color: RaohaneTheme.textFaint
                font.pixelSize: RaohaneTheme.typeLabel
                elide: Text.ElideRight
            }
        }

        RaohaneSurface {
            id: searchButton
            Layout.preferredWidth: root.compactHeader ? 36 : 210
            Layout.preferredHeight: 32
            Layout.alignment: Qt.AlignVCenter
            surfaceRadius: RaohaneTheme.radiusLarge
            raised: false
            showSheen: true
            showInnerRim: true
            interactive: true
            Accessible.role: Accessible.Button
            Accessible.name: qsTr("Search")
            Accessible.onPressAction: root.launcherRequested()
            hovered: searchMouse.containsMouse || activeFocus
            pressed: searchMouse.pressed
            activeFocusOnTab: true
            idleColor: RaohaneTheme.surfaceSubtle
            idleBorderColor: RaohaneTheme.borderFaint
            hoverColor: RaohaneTheme.surfaceHover
            hoverBorderColor: RaohaneTheme.borderStrong
            hoverScale: 1
            pressedScale: 1

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: RaohaneTheme.spacing
                anchors.rightMargin: RaohaneTheme.spacing
                spacing: RaohaneTheme.spacingSmall

                RaohaneIcon {
                    text: "search"
                    iconSize: 14
                    color: searchButton.hovered ? RaohaneTheme.accent : RaohaneTheme.textMuted
                }

                Text {
                    visible: !root.compactHeader
                    Layout.fillWidth: true
                    text: qsTr("Search")
                    color: RaohaneTheme.textMuted
                    font.pixelSize: RaohaneTheme.typeLabel
                }

                Text {
                    visible: !root.compactHeader
                    text: "SUPER + R"
                    color: RaohaneTheme.textFaint
                    font.pixelSize: RaohaneTheme.typeTiny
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

        ColumnLayout {
            spacing: 0

            Text {
                Layout.alignment: Qt.AlignRight
                text: root.timeText
                color: RaohaneTheme.text
                font.pixelSize: RaohaneTheme.typeDisplay
                font.weight: Font.DemiBold
            }

            Text {
                visible: !root.compactHeader
                Layout.alignment: Qt.AlignRight
                text: root.dateText
                color: RaohaneTheme.textFaint
                font.pixelSize: RaohaneTheme.typeLabel
            }
        }

        HeaderButton {
            icon: root.expanded ? "close_fullscreen" : "open_in_full"
            Accessible.name: root.expanded ? qsTr("Compact controls") : qsTr("Expand controls")
            onClicked: root.layoutRequested()
        }

        HeaderButton {
            icon: "settings"
            onClicked: root.settingsRequested()
        }

        HeaderButton {
            icon: "power_settings_new"
            emphasized: true
            onClicked: root.powerRequested()
        }
    }

    component HeaderButton: RaohaneIconButton {
        Layout.preferredWidth: 32
        Layout.preferredHeight: 32
        buttonSize: 30
        iconSize: 14
        transparentIdle: !emphasized
        showSheen: false
        hoverScale: 1
        pressedScale: 1
    }
}
