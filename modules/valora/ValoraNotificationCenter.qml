pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls

import qs.modules.valora.services

ValoraSurface {
    id: root

    readonly property var notifications: ValoraNotifications.list.slice().reverse()

    implicitHeight: 320
    // Match Valora Flow's shared quiet glass on the notification rail.
    surfaceRadius: ValoraTheme.radiusHero
    raised: false
    showSheen: true
    showInnerRim: true
    idleColor: notifications.length ? ValoraTheme.surfaceSubtle : ValoraTheme.surfaceRaised
    idleBorderColor: ValoraTheme.borderFaint
    clip: true
    showStateRail: false
    stateRailColor: ValoraNotifications.silent ? ValoraTheme.textFaint : ValoraTheme.accent
    stateRailOpacity: 0
    stateRailWidth: 2
    stateRailLength: 30

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: ValoraTheme.spacing
        spacing: ValoraTheme.spacingSmall

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            spacing: ValoraTheme.spacingSmall

            ValoraSurface {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                Layout.alignment: Qt.AlignVCenter
                surfaceRadius: ValoraTheme.radiusSmall
                active: ValoraNotifications.unread > 0 && !ValoraNotifications.silent
                raised: false
                showSheen: false
                showInnerRim: false
                idleColor: ValoraTheme.surfaceDeep
                idleBorderColor: "transparent"

                ValoraIcon {
                    anchors.centerIn: parent
                    text: ValoraNotifications.silent ? "notifications_off" : "notifications"
                    iconSize: 16
                    fill: ValoraNotifications.unread > 0 && !ValoraNotifications.silent ? 1 : 0
                    symbolWeight: ValoraNotifications.unread > 0 ? 540 : 420
                    color: ValoraNotifications.silent ? ValoraTheme.textFaint
                        : ValoraNotifications.unread > 0 ? ValoraTheme.accent : ValoraTheme.textMuted
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.max(1, ValoraTheme.spacingTiny - 2)

                Text {
                    font.family: ValoraTheme.interfaceFont
                    text: qsTr("Notifications")
                    color: ValoraTheme.text
                    font.pixelSize: ValoraTheme.typeClock
                    font.weight: Font.DemiBold
                    font.letterSpacing: -0.1
                }

                Text {
                    font.family: ValoraTheme.interfaceFont
                    text: ValoraNotifications.unread > 0
                        ? qsTr("%1 unread").arg(ValoraNotifications.unread)
                        : qsTr("You're all caught up")
                    color: ValoraTheme.textMuted
                    font.pixelSize: ValoraTheme.typeMicro
                }
            }

            ValoraSurface {
                visible: ValoraNotifications.unread > 0
                implicitWidth: unreadText.implicitWidth + ValoraTheme.spacing
                implicitHeight: 22
                surfaceRadius: ValoraTheme.radius
                active: true
                showSheen: false
                showInnerRim: false

                Text {
                    font.family: ValoraTheme.interfaceFont
                    id: unreadText
                    anchors.centerIn: parent
                    text: String(ValoraNotifications.unread)
                    color: ValoraTheme.accent
                    font.pixelSize: ValoraTheme.typeMicro
                    font.weight: Font.DemiBold
                }
            }

            Item { Layout.fillWidth: true }

            ActionButton {
                icon: active ? "timer_off" : "timer"
                active: ValoraNotifications.focusActive
                tooltip: active ? qsTr("End focus") : qsTr("Focus for 25 minutes")
                onTriggered: {
                    ValoraState.focusRemaining = 1500
                    ValoraState.focusDeadline = active ? 0 : Date.now() + 1500000
                }
            }

            ActionButton {
                icon: ValoraNotifications.silent ? "notifications_off" : "notifications_active"
                active: ValoraNotifications.silent
                tooltip: ValoraNotifications.silent
                    ? qsTr("Resume notification popups")
                    : qsTr("Pause notification popups")
                onTriggered: ValoraNotifications.silent = !ValoraNotifications.silent
            }

            ActionButton {
                visible: enabled
                icon: "done_all"
                tooltip: qsTr("Mark all read")
                enabled: ValoraNotifications.unread > 0
                onTriggered: ValoraNotifications.markAllRead()
            }

            ActionButton {
                visible: enabled
                icon: "delete_sweep"
                tooltip: qsTr("Clear all notifications")
                enabled: ValoraNotifications.list.length > 0
                onTriggered: ValoraNotifications.discardAllNotifications()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: ValoraTheme.divider
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ListView {
                id: listView
                anchors.fill: parent
                clip: true
                spacing: ValoraTheme.spacingSmall
                model: root.notifications
                boundsBehavior: Flickable.StopAtBounds
                flickDeceleration: 2400

                delegate: Item {
                    id: centerEntry
                    required property var modelData
                    property bool entered: false

                    width: listView.width
                    height: card.implicitHeight
                    opacity: entered || !ValoraMotion.panelMotionEnabled || !root.visible ? 1 : 0

                    Component.onCompleted: entered = true

                    Behavior on opacity {
                        enabled: ValoraMotion.panelMotionEnabled && root.visible
                        NumberAnimation { duration: ValoraMotion.standard; easing.type: ValoraMotion.easeStandard }
                    }

                    ValoraNotificationCard {
                        id: card
                        width: parent.width
                        notification: centerEntry.modelData
                        compact: true
                    }
                }
            }

            Column {
                anchors.centerIn: parent
                spacing: ValoraTheme.spacingSmall
                visible: ValoraNotifications.list.length === 0

                Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 144
                    height: Math.max(0, Math.min(96, parent.parent.height - 52))
                    visible: height >= 32
                    ValoraDesktopVelaWidget {
                        anchors.centerIn: parent
                        width: 154
                        height: 138
                        scale: parent.height / 150
                        id: restingVela
                        flutter: true
                        rotation: -9
                        SequentialAnimation on rotation {
                            running: restingVela.visible && ValoraMotion.transformMotionEnabled
                            loops: Animation.Infinite
                            NumberAnimation { to: 9; duration: 1700; easing.type: Easing.InOutSine }
                            NumberAnimation { to: -9; duration: 1700; easing.type: Easing.InOutSine }
                        }
                    }
                }
                Text {
                    font.family: ValoraTheme.interfaceFont
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("No notifications")
                    color: ValoraTheme.textMuted
                    font.pixelSize: ValoraTheme.typeLabel
                    font.weight: Font.DemiBold
                }

                Text {
                    font.family: ValoraTheme.interfaceFont
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: parent.parent.height >= 48
                    text: qsTr("New activity will appear here")
                    color: ValoraTheme.textFaint
                    font.pixelSize: ValoraTheme.typeMicro
                }
            }
        }
    }

    component ActionButton: ValoraIconButton {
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
