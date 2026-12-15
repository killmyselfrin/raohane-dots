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
                    text: qsTr("Notifications")
                    color: RaohaneTheme.text
                    font.pixelSize: RaohaneTheme.typeClock
                    font.weight: Font.DemiBold
                    font.letterSpacing: -0.1
                }

                Text {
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

                Canvas {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 144
                    height: 88
                    visible: parent.parent.height >= 136
                    readonly property color fur: RaohaneTheme.accent
                    readonly property color ink: RaohaneTheme.onAccent
                    readonly property color light: RaohaneTheme.accentSecondary
                    onFurChanged: requestPaint()
                    onInkChanged: requestPaint()
                    onLightChanged: requestPaint()
                    onPaint: {
                        const c = getContext("2d")
                        c.reset()
                        function oval(x, y, w, h, color) {
                            c.beginPath()
                            c.fillStyle = color
                            c.ellipse(x, y, w, h)
                            c.fill()
                        }
                        // A curled cat on a crescent cushion.
                        oval(12, 57, 120, 26, light)
                        oval(56, 27, 62, 43, fur)
                        c.fillStyle = fur
                        c.beginPath()
                        c.moveTo(29, 48)
                        c.lineTo(32, 23)
                        c.lineTo(47, 35)
                        c.lineTo(63, 35)
                        c.lineTo(80, 23)
                        c.lineTo(81, 50)
                        c.fill()
                        oval(28, 33, 54, 35, fur)
                        c.strokeStyle = ink
                        c.lineWidth = 2
                        c.lineCap = "round"
                        for (const x of [39, 61]) {
                            c.beginPath()
                            c.moveTo(x, 50)
                            c.quadraticCurveTo(x + 5, 55, x + 10, 50)
                            c.stroke()
                        }
                        oval(53, 55, 4, 3, ink)
                        c.strokeStyle = Qt.darker(fur, 1.18)
                        c.lineWidth = 11
                        c.beginPath()
                        c.moveTo(114, 51)
                        c.bezierCurveTo(120, 71, 94, 72, 75, 66)
                        c.stroke()
                        c.fillStyle = light
                        c.font = "bold 12px sans-serif"
                        c.fillText("z", 85, 23)
                        c.font = "bold 16px sans-serif"
                        c.fillText("Z", 95, 16)
                    }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("No notifications")
                    color: RaohaneTheme.textMuted
                    font.pixelSize: RaohaneTheme.typeLabel
                    font.weight: Font.DemiBold
                }

                Text {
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
