pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls

import qs.modules.raohane.services

RaohaneSurface {
    id: root

    readonly property var notifications: RaohaneNotifications.list.slice().reverse()

    implicitHeight: 320
    // Match Raohane Flow's shared quiet glass on the notification rail.
    surfaceRadius: RaohaneTheme.radiusHero
    raised: false
    showSheen: true
    showInnerRim: true
    idleColor: RaohaneTheme.surfaceSubtle
    idleBorderColor: RaohaneTheme.borderFaint
    clip: true
    showStateRail: false
    stateRailColor: RaohaneNotifications.silent ? RaohaneTheme.textFaint : RaohaneTheme.accent
    stateRailOpacity: 0
    stateRailWidth: 2
    stateRailLength: 30

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: RaohaneTheme.spacing
        spacing: RaohaneTheme.spacingSmall

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            spacing: RaohaneTheme.spacingSmall

            RaohaneSurface {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                Layout.alignment: Qt.AlignVCenter
                surfaceRadius: RaohaneTheme.radiusSmall
                active: RaohaneNotifications.unread > 0 && !RaohaneNotifications.silent
                raised: false
                showSheen: false
                showInnerRim: false
                idleColor: RaohaneTheme.surfaceDeep
                idleBorderColor: "transparent"

                RaohaneIcon {
                    anchors.centerIn: parent
                    text: RaohaneNotifications.silent ? "notifications_off" : "notifications"
                    iconSize: 16
                    fill: RaohaneNotifications.unread > 0 && !RaohaneNotifications.silent ? 1 : 0
                    symbolWeight: RaohaneNotifications.unread > 0 ? 540 : 420
                    color: RaohaneNotifications.silent ? RaohaneTheme.textFaint
                        : RaohaneNotifications.unread > 0 ? RaohaneTheme.accent : RaohaneTheme.textMuted
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.max(1, RaohaneTheme.spacingTiny - 2)

                Text {
                    font.family: RaohaneTheme.interfaceFont
                    text: qsTr("Notifications")
                    color: RaohaneTheme.text
                    font.pixelSize: RaohaneTheme.typeClock
                    font.weight: Font.DemiBold
                    font.letterSpacing: -0.1
                }

                Text {
                    font.family: RaohaneTheme.interfaceFont
                    text: RaohaneNotifications.unread > 0
                        ? qsTr("%1 unread").arg(RaohaneNotifications.unread)
                        : qsTr("You're all caught up")
                    color: RaohaneTheme.textMuted
                    font.pixelSize: RaohaneTheme.typeMicro
                }
            }

            RaohaneSurface {
                visible: RaohaneNotifications.unread > 0
                implicitWidth: unreadText.implicitWidth + RaohaneTheme.spacing
                implicitHeight: 22
                surfaceRadius: RaohaneTheme.radius
                active: true
                showSheen: false
                showInnerRim: false

                Text {
                    font.family: RaohaneTheme.interfaceFont
                    id: unreadText
                    anchors.centerIn: parent
                    text: String(RaohaneNotifications.unread)
                    color: RaohaneTheme.accent
                    font.pixelSize: RaohaneTheme.typeMicro
                    font.weight: Font.DemiBold
                }
            }

            Item { Layout.fillWidth: true }

            ActionButton {
                icon: RaohaneNotifications.silent ? "notifications_off" : "notifications_active"
                active: RaohaneNotifications.silent
                tooltip: RaohaneNotifications.silent
                    ? qsTr("Resume notification popups")
                    : qsTr("Pause notification popups")
                onTriggered: RaohaneNotifications.silent = !RaohaneNotifications.silent
            }

            ActionButton {
                visible: enabled
                icon: "done_all"
                tooltip: qsTr("Mark all read")
                enabled: RaohaneNotifications.unread > 0
                onTriggered: RaohaneNotifications.markAllRead()
            }

            ActionButton {
                visible: enabled
                icon: "delete_sweep"
                tooltip: qsTr("Clear all notifications")
                enabled: RaohaneNotifications.list.length > 0
                onTriggered: RaohaneNotifications.discardAllNotifications()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: RaohaneTheme.divider
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ListView {
                id: listView
                anchors.fill: parent
                clip: true
                spacing: RaohaneTheme.spacingSmall
                model: root.notifications
                boundsBehavior: Flickable.StopAtBounds
                flickDeceleration: 2400

                delegate: Item {
                    id: centerEntry
                    required property var modelData
                    property bool entered: false

                    width: listView.width
                    height: card.implicitHeight
                    opacity: entered || !RaohaneMotion.panelMotionEnabled || !root.visible ? 1 : 0

                    Component.onCompleted: entered = true

                    Behavior on opacity {
                        enabled: RaohaneMotion.panelMotionEnabled && root.visible
                        NumberAnimation { duration: RaohaneMotion.standard; easing.type: RaohaneMotion.easeStandard }
                    }

                    RaohaneNotificationCard {
                        id: card
                        width: parent.width
                        notification: centerEntry.modelData
                        compact: true
                    }
                }
            }

            Column {
                anchors.centerIn: parent
                spacing: RaohaneTheme.spacingSmall
                visible: RaohaneNotifications.list.length === 0

                Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 144
                    height: Math.max(0, Math.min(96, parent.parent.height - 52))
                    visible: height >= 32
                    RaohaneDesktopVelaWidget {
                        anchors.centerIn: parent
                        width: 154
                        height: 138
                        scale: parent.height / 150
                        id: restingVela
                        flutter: true
                        rotation: -9
                        SequentialAnimation on rotation {
                            running: restingVela.visible && RaohaneMotion.transformMotionEnabled
                            loops: Animation.Infinite
                            NumberAnimation { to: 9; duration: 1700; easing.type: Easing.InOutSine }
                            NumberAnimation { to: -9; duration: 1700; easing.type: Easing.InOutSine }
                        }
                    }
                }
                Text {
                    font.family: RaohaneTheme.interfaceFont
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("No notifications")
                    color: RaohaneTheme.textMuted
                    font.pixelSize: RaohaneTheme.typeLabel
                    font.weight: Font.DemiBold
                }

                Text {
                    font.family: RaohaneTheme.interfaceFont
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("New activity will appear here")
                    color: RaohaneTheme.textFaint
                    font.pixelSize: RaohaneTheme.typeMicro
                }
            }
        }
    }

    component ActionButton: RaohaneIconButton {
        id: action

        property string tooltip: ""
        Accessible.name: tooltip
        Controls.ToolTip.visible: hovered || activeFocus
        Controls.ToolTip.text: tooltip
        signal triggered()

        buttonSize: 28
        iconSize: 14
        emphasized: active
        transparentIdle: !active
        showSheen: false
        hoverScale: 1
        pressedScale: 1
        onClicked: action.triggered()
    }
}
