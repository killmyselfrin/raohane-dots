pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell

import qs.modules.valora.config
import qs.modules.valora.services

ValoraSurface {
    id: root

    required property var notification
    property bool compact: false

    readonly property var styleConfig: ValoraConfig.style ?? ({})
    readonly property bool effectiveCompact: compact || Boolean(styleConfig.notificationCompact ?? false)
    readonly property real notificationScale: Number(styleConfig.notificationScale ?? 1.0)
    readonly property int styleBodyLines: Math.max(1, Math.min(6, Number(styleConfig.notificationBodyLines ?? 4)))
    property int bodyLineLimit: effectiveCompact ? Math.min(2, styleBodyLines) : styleBodyLines
    readonly property bool criticalNotification: notification.urgency === "critical"
    readonly property string notificationIconSource: String(notification.image ?? "").length > 0
        ? String(notification.image)
        : String(notification.appIcon ?? "")

    implicitHeight: Math.round(Math.max(effectiveCompact ? 84 : 98, content.implicitHeight + 24) * notificationScale)
    surfaceRadius: Math.round((effectiveCompact ? 12 : 14) * notificationScale)
    raised: false
    showSheen: false
    border.color: criticalNotification
        ? ValoraTheme.critical
        : ValoraTheme.borderFaint
    color: criticalNotification
        ? Qt.rgba(ValoraTheme.critical.r, ValoraTheme.critical.g, ValoraTheme.critical.b, 0.06)
        : ValoraTheme.surfaceDeep
    clip: true

    Rectangle {
        anchors {
            left: parent.left
            top: parent.top
            bottom: parent.bottom
            leftMargin: 2
            topMargin: 10
            bottomMargin: 10
        }
        width: 3
        radius: 2
        color: root.criticalNotification ? ValoraTheme.critical : ValoraTheme.accent
        opacity: root.criticalNotification ? 1 : 0.50
    }

    ColumnLayout {
        id: content
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: root.effectiveCompact ? 10 : 12
        }
        spacing: root.effectiveCompact ? 5 : 7

        RowLayout {
            Layout.fillWidth: true
            spacing: root.effectiveCompact ? 8 : 10

            Rectangle {
                width: root.effectiveCompact ? 32 : 36
                height: width
                radius: root.effectiveCompact ? 9 : 10
                color: ValoraTheme.surfaceRaised
                border.width: 1
                border.color: root.criticalNotification ? ValoraTheme.critical : ValoraTheme.borderFaint
                clip: true

                ValoraAdaptiveIcon {
                    id: appIcon
                    anchors.centerIn: parent
                    iconSource: root.notificationIconSource
                    iconSize: root.effectiveCompact ? 20 : 22
                    fallbackColor: root.criticalNotification ? ValoraTheme.critical : ValoraTheme.textFaint
                    visible: root.notificationIconSource.length > 0
                }

                ValoraIcon {
                    anchors.centerIn: parent
                    visible: !appIcon.visible
                    text: root.criticalNotification ? "warning" : "notifications"
                    iconSize: root.effectiveCompact ? 17 : 19
                    fill: root.criticalNotification ? 1 : 0
                    symbolWeight: root.criticalNotification ? 560 : 390
                    color: root.criticalNotification ? ValoraTheme.critical : ValoraTheme.textFaint
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        Layout.fillWidth: true
                        text: root.notification.appName || qsTr("Notification")
                        color: ValoraTheme.textFaint
                        font.pixelSize: 8
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }

                    Text {
                        visible: root.criticalNotification
                        text: qsTr("Urgent")
                        color: ValoraTheme.critical
                        font.pixelSize: 7
                        font.weight: Font.DemiBold
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: root.notification.summary || qsTr("Notification")
                    color: ValoraTheme.text
                    font.pixelSize: root.effectiveCompact ? 10 : 11
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
            }

            ValoraIconButton {
                buttonSize: root.effectiveCompact ? 27 : 29
                iconSize: 14
                icon: "close"
                transparentIdle: true
                showSheen: false
                hoverScale: 1
                pressedScale: 1
                onClicked: ValoraNotifications.discardNotification(root.notification.notificationId)
            }
        }

        Text {
            Layout.fillWidth: true
            visible: text.length > 0
            text: root.notification.body
            textFormat: Text.PlainText
            color: ValoraTheme.textMuted
            font.pixelSize: root.effectiveCompact ? 9 : 10
            lineHeight: 1.10
            wrapMode: Text.Wrap
            maximumLineCount: root.bodyLineLimit
            elide: Text.ElideRight
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root.notification.actions.length > 0
            spacing: 6

            Item { Layout.fillWidth: true }

            Repeater {
                model: root.notification.actions.slice(0, root.effectiveCompact ? 1 : 2)

                delegate: ValoraSurface {
                    id: actionButton
                    required property var modelData

                    width: Math.max(72, actionLabel.implicitWidth + 20)
                    height: root.effectiveCompact ? 27 : 30
                    surfaceRadius: 8
                    raised: false
                    showSheen: false
                    interactive: true
                    hovered: actionMouse.containsMouse || activeFocus
                    pressed: actionMouse.pressed
                    hoverScale: 1
                    pressedScale: 1
                    activeFocusOnTab: true
                    border.color: hovered ? ValoraTheme.borderStrong : ValoraTheme.borderFaint
                    color: hovered ? ValoraTheme.surfaceRaised : ValoraTheme.surfaceSubtle

                    Text {
                        id: actionLabel
                        anchors.centerIn: parent
                        text: actionButton.modelData.text
                        color: actionButton.pressed || actionButton.hovered
                            ? ValoraTheme.text
                            : ValoraTheme.textMuted
                        font.pixelSize: 8
                        font.weight: Font.Medium

                        Behavior on color { ColorAnimation { duration: ValoraMotion.micro } }
                    }

                    MouseArea {
                        id: actionMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPressed: actionButton.forceActiveFocus()
                        onClicked: ValoraNotifications.attemptInvokeAction(
                            root.notification.notificationId,
                            actionButton.modelData.identifier
                        )
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            ValoraNotifications.attemptInvokeAction(
                                root.notification.notificationId,
                                actionButton.modelData.identifier
                            )
                            event.accepted = true
                        }
                    }
                }
            }
        }
    }
}
