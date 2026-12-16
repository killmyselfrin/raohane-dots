pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root

    property var pinnedApps: []
    property var idleActions: []

    signal pinnedRequested(var entry)
    signal actionRequested(var action)
    signal focusRevealRequested(Item item)

    spacing: ValoraTheme.spacing + 1

    RowLayout {
        visible: root.pinnedApps.length > 0
        Layout.fillWidth: true
        Layout.leftMargin: ValoraTheme.spacingTiny
        Layout.rightMargin: ValoraTheme.spacingTiny

        Text {
            text: qsTr("Pinned")
            color: ValoraTheme.textMuted
            font.pixelSize: 8
            font.weight: Font.DemiBold
            font.letterSpacing: 0.6
        }

        Item { Layout.fillWidth: true }

        Text {
            text: qsTr("Dock apps")
            color: ValoraTheme.textFaint
            font.pixelSize: 7
        }
    }

    GridLayout {
        visible: root.pinnedApps.length > 0
        Layout.fillWidth: true
        columns: root.width < 430 ? 3 : 6
        columnSpacing: ValoraTheme.spacingSmall + 2
        rowSpacing: ValoraTheme.spacingSmall + 2

        Repeater {
            model: root.pinnedApps

            delegate: PinnedApp {
                required property var modelData
                Layout.fillWidth: true
                entry: modelData
            }
        }
    }

    Rectangle {
        visible: root.pinnedApps.length > 0
        Layout.fillWidth: true
        Layout.preferredHeight: 1
        Layout.topMargin: ValoraTheme.spacingTiny
        color: ValoraTheme.borderFaint
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: ValoraTheme.spacingTiny
        Layout.rightMargin: ValoraTheme.spacingTiny

        Text {
            text: qsTr("Quick access")
            color: ValoraTheme.textMuted
            font.pixelSize: 8
            font.weight: Font.DemiBold
            font.letterSpacing: 0.6
        }

        Item { Layout.fillWidth: true }

        Text {
            text: "/  >  =  :"
            color: ValoraTheme.textFaint
            font.pixelSize: 8
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: ValoraTheme.spacingSmall + 2
        rowSpacing: ValoraTheme.spacingSmall + 2

        Repeater {
            model: root.idleActions

            delegate: QuickAction {
                required property var modelData
                Layout.fillWidth: true
                actionData: modelData
            }
        }
    }

    component PinnedApp: ValoraSurface {
        id: app

        required property var entry

        Layout.preferredHeight: 76
        surfaceRadius: ValoraTheme.radiusLarge
        transparentIdle: !app.hovered
        showSheen: false
        showInnerRim: false
        interactive: true
        hovered: appMouse.containsMouse || activeFocus
        pressed: appMouse.pressed
        hoverScale: 1
        pressedScale: 1
        activeFocusOnTab: true
        onActiveFocusChanged: if (activeFocus) root.focusRevealRequested(app)
        idleBorderColor: "transparent"
        hoverBorderColor: ValoraTheme.borderStrong
        pressedBorderColor: ValoraTheme.borderStrong

        Column {
            anchors.centerIn: parent
            width: Math.max(50, app.width - 2 * ValoraTheme.spacingSmall)
            spacing: ValoraTheme.spacingSmall - 1

            ValoraSurface {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 40
                height: 40
                surfaceRadius: ValoraTheme.radiusLarge
                active: app.hovered
                showSheen: false
                showInnerRim: false

                ValoraAdaptiveIcon {
                    anchors.centerIn: parent
                    iconSource: String(app.entry?.icon ?? "")
                    iconSize: 29
                    fallbackColor: app.hovered ? ValoraTheme.accent : ValoraTheme.textMuted
                }
            }

            Text {
                width: parent.width
                text: String(app.entry?.name ?? qsTr("App"))
                color: app.hovered ? ValoraTheme.text : ValoraTheme.textMuted
                font.pixelSize: 7
                font.weight: Font.Medium
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }
        }

        MouseArea {
            id: appMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: app.forceActiveFocus()
            onClicked: root.pinnedRequested(app.entry)
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                root.pinnedRequested(app.entry)
                event.accepted = true
            }
        }
    }

    component QuickAction: ValoraSurface {
        id: actionCard

        required property var actionData

        Layout.preferredHeight: 58
        surfaceRadius: ValoraTheme.radiusLarge
        showSheen: false
        showInnerRim: false
        raised: false
        hovered: actionMouse.containsMouse || activeFocus
        pressed: actionMouse.pressed
        interactive: true
        hoverScale: 1
        pressedScale: 1
        activeFocusOnTab: true
        onActiveFocusChanged: if (activeFocus) root.focusRevealRequested(actionCard)
        idleBorderColor: ValoraTheme.borderFaint
        hoverBorderColor: ValoraTheme.borderStrong
        pressedBorderColor: ValoraTheme.borderStrong
        showStateRail: actionCard.hovered
        stateRailWidth: 3
        stateRailLength: 24
        stateRailOpacity: 0.72

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: ValoraTheme.spacing + 2
            anchors.rightMargin: ValoraTheme.spacing + 2
            spacing: ValoraTheme.spacing + 1

            ValoraSurface {
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                surfaceRadius: ValoraTheme.radius
                active: actionCard.hovered
                showSheen: false
                showInnerRim: false

                ValoraIcon {
                    anchors.centerIn: parent
                    text: actionCard.actionData?.iconName ?? "bolt"
                    iconSize: 17
                    fill: actionCard.hovered ? 1 : 0
                    symbolWeight: actionCard.hovered ? 540 : 430
                    color: actionCard.hovered ? ValoraTheme.accent : ValoraTheme.textMuted
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.max(1, ValoraTheme.spacingTiny - 2)

                Text {
                    Layout.fillWidth: true
                    text: String(actionCard.actionData?.name ?? "")
                    color: ValoraTheme.text
                    font.pixelSize: 9
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: String(actionCard.actionData?.type ?? "")
                    color: ValoraTheme.textFaint
                    font.pixelSize: 7
                    elide: Text.ElideRight
                }
            }

            ValoraIcon {
                text: "arrow_outward"
                iconSize: 12
                color: actionCard.hovered ? ValoraTheme.accent : ValoraTheme.textFaint
            }
        }

        MouseArea {
            id: actionMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: actionCard.forceActiveFocus()
            onClicked: root.actionRequested(actionCard.actionData)
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                root.actionRequested(actionCard.actionData)
                event.accepted = true
            }
        }
    }
}
