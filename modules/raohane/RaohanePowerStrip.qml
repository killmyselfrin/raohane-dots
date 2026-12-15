pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property bool warning: false
    property int pending: -1
    property int highlighted: -1
    readonly property var actions: [
        { key: "lock", title: qsTr("Lock"), icon: "lock", ms: 550 },
        { key: "sleep", title: qsTr("Sleep"), icon: "bedtime", ms: 1100 },
        { key: "hibernate", title: qsTr("Hibernate"), icon: "downloading", ms: 825 },
        { key: "logout", title: qsTr("Logout"), icon: "logout", ms: 1375, danger: true },
        { key: "reboot", title: qsTr("Reboot"), icon: "restart_alt", ms: 1375, danger: true },
        { key: "shutdown", title: qsTr("Shutdown"), icon: "power_settings_new", ms: 2000, danger: true }
    ]
    readonly property var selected: actions[pending >= 0 ? pending : highlighted] ?? null
    signal execute(string key)
    implicitHeight: 78

    function cancel(): void {
        timeout.stop()
        pending = -1
        highlighted = -1
    }
    function focusActions(): void {
        if (pending >= 0)
            cancelButton.forceActiveFocus()
        else
            buttons.itemAt(0).focusButton()
    }
    function request(index: int): void {
        if (!enabled || pending >= 0) return
        const action = actions[index]
        if (action.danger) {
            pending = index
            timeout.restart()
            cancelButton.forceActiveFocus()
        } else {
            execute(action.key)
        }
    }
    onEnabledChanged: if (!enabled) cancel()
    Timer { id: timeout; interval: 8000; onTriggered: root.cancel() }

    Rectangle {
        width: parent.width
        height: 1
        color: RaohaneTheme.borderFaint
    }
    Text {
        anchors.top: parent.top
        anchors.topMargin: 5
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        color: root.pending >= 0 ? RaohaneTheme.critical : RaohaneTheme.textMuted
        font.pixelSize: 11
        text: root.pending >= 0
            ? (root.warning ? qsTr("Updates or downloads in progress") : qsTr("Confirm %1").arg(root.selected?.title ?? ""))
            : root.selected ? root.selected.title + " · " + qsTr("Hold for %1 s").arg(root.selected.ms / 1000)
            : qsTr("Hold a power button to activate")
    }
    RowLayout {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 50
        spacing: 6
        visible: root.pending < 0
        Repeater {
            id: buttons
            model: root.actions
            delegate: RaohaneSurface {
                id: tile
                required property var modelData
                required property int index
                function focusButton(): void { input.forceActiveFocus(Qt.TabFocusReason) }
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.minimumWidth: 0
                Layout.fillHeight: true
                surfaceRadius: RaohaneTheme.radiusSmall
                hovered: input.containsMouse || input.activeFocus
                pressed: input.charging
                showSheen: false
                idleColor: RaohaneTheme.surfaceSubtle
                RaohaneIcon {
                    anchors.centerIn: parent
                    iconSize: 19
                    text: tile.modelData.icon
                    color: tile.modelData.danger ? RaohaneTheme.critical : RaohaneTheme.text
                }
                RaohaneHoldArea {
                    id: input
                    anchors.fill: parent
                    corner: tile.surfaceRadius
                    holdMs: tile.modelData.ms
                    ink: tile.modelData.danger ? RaohaneTheme.critical : RaohaneTheme.accent
                    animateFill: RaohaneMotion.panelTransformEnabled
                    activeFocusOnTab: true
                    Accessible.role: Accessible.Button
                    Accessible.name: tile.modelData.title + " · " + qsTr("Hold for %1 s").arg(holdMs / 1000)
                    onEntered: root.highlighted = tile.index
                    onExited: if (!activeFocus && root.highlighted === tile.index) root.highlighted = -1
                    onActiveFocusChanged: {
                        if (activeFocus) root.highlighted = tile.index
                        else if (!containsMouse && root.highlighted === tile.index) root.highlighted = -1
                    }
                    onCommitted: root.request(tile.index)
                }
            }
        }
    }
    RowLayout {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 50
        spacing: 8
        visible: root.pending >= 0
        Decision {
            id: cancelButton
            label: qsTr("Cancel")
            onChosen: root.cancel()
        }
        Decision {
            label: root.selected?.title ?? ""
            danger: true
            onChosen: {
                if (!root.enabled || root.pending < 0) return
                const key = root.selected.key
                root.cancel()
                root.execute(key)
            }
        }
    }
    component Decision: RaohaneSurface {
        id: decision
        required property string label
        property bool danger: false
        signal chosen()
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.fillHeight: true
        activeFocusOnTab: true
        surfaceRadius: RaohaneTheme.radiusSmall
        hovered: mouse.containsMouse || activeFocus
        Accessible.role: Accessible.Button
        Accessible.name: label
        Accessible.onPressAction: chosen()
        Keys.onPressed: event => {
            if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) {
                event.accepted = true
                if (!event.isAutoRepeat) decision.chosen()
            }
        }
        Text {
            anchors.centerIn: parent
            text: decision.label
            font.pixelSize: 12
            font.weight: Font.DemiBold
            color: decision.danger ? RaohaneTheme.critical : RaohaneTheme.text
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: decision.chosen()
        }
    }
}
