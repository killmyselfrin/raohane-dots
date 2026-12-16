pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

ValoraSurface {
    id: root

    required property string networkIcon
    required property string networkValue
    property bool networkActive: false

    required property string bluetoothIcon
    required property string bluetoothValue
    property bool bluetoothActive: false

    required property string audioIcon
    required property string audioValue
    property bool audioActive: false

    required property string privacyValue
    property bool privacyActive: false

    signal networkRequested()
    signal bluetoothRequested()
    signal audioRequested()

    // Preserve all four status actions when the middle dashboard column is
    // narrow; 2x2 cards give labels room to breathe on compact layouts.
    readonly property bool compact: root.width < 480

    implicitHeight: root.compact ? 122 : 60
    surfaceRadius: ValoraTheme.radiusLarge
    raised: false
    showSheen: false
    showInnerRim: false
    transparentIdle: true
    idleBorderColor: "transparent"
    showStateRail: false
    clip: true

    GridLayout {
        anchors.fill: parent
        columns: root.compact ? 2 : 4
        columnSpacing: ValoraTheme.spacingSmall
        rowSpacing: root.compact ? ValoraTheme.spacingSmall : 0

        StatusCell {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: 0
            icon: root.networkIcon
            label: qsTr("Network")
            value: root.networkValue
            statusActive: root.networkActive
            clickable: true
            onTriggered: root.networkRequested()
        }

        StatusCell {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: 0
            icon: root.bluetoothIcon
            label: qsTr("Bluetooth")
            value: root.bluetoothValue
            statusActive: root.bluetoothActive
            clickable: true
            onTriggered: root.bluetoothRequested()
        }

        StatusCell {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: 0
            icon: root.audioIcon
            label: qsTr("Audio")
            value: root.audioValue
            statusActive: root.audioActive
            clickable: true
            onTriggered: root.audioRequested()
        }

        StatusCell {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: 0
            icon: root.privacyActive ? "shield_person" : "verified_user"
            label: qsTr("Privacy")
            value: root.privacyValue
            statusActive: root.privacyActive
            critical: root.privacyActive
        }
    }

    component StatusCell: ValoraSurface {
        id: status

        required property string icon
        required property string label
        required property string value
        property bool statusActive: false
        property bool critical: false
        property bool clickable: false
        signal triggered()

        surfaceRadius: ValoraTheme.radiusLarge
        raised: false
        showSheen: true
        showInnerRim: true
        interactive: status.clickable
        hovered: status.clickable && (statusMouse.containsMouse || activeFocus)
        pressed: status.clickable && statusMouse.pressed
        activeFocusOnTab: status.clickable
        hoverScale: 1
        pressedScale: 1
        idleColor: ValoraTheme.surfaceSubtle
        idleBorderColor: ValoraTheme.borderFaint
        hoverColor: ValoraTheme.surfaceHover
        hoverBorderColor: ValoraTheme.borderStrong
        active: status.statusActive
        activeColor: status.critical
            ? Qt.rgba(ValoraTheme.critical.r, ValoraTheme.critical.g, ValoraTheme.critical.b, 0.10)
            : ValoraTheme.accentSoft
        activeBorderColor: status.critical
            ? Qt.rgba(ValoraTheme.critical.r, ValoraTheme.critical.g, ValoraTheme.critical.b, 0.28)
            : ValoraTheme.accentBorder

        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: ValoraTheme.spacing
            anchors.rightMargin: ValoraTheme.spacing
            anchors.topMargin: ValoraTheme.spacingSmall
            anchors.bottomMargin: ValoraTheme.spacingSmall
            spacing: 1

            RowLayout {
                Layout.fillWidth: true
                spacing: ValoraTheme.spacingSmall

                ValoraIcon {
                    text: status.icon
                    iconSize: 15
                    fill: status.statusActive ? 1 : status.hovered ? 0.35 : 0
                    color: status.critical ? ValoraTheme.critical
                        : status.statusActive || status.hovered ? ValoraTheme.accent : ValoraTheme.textMuted
                }

                Text {
                    Layout.fillWidth: true
                    text: status.label
                    color: status.statusActive || status.hovered ? ValoraTheme.textMuted : ValoraTheme.textFaint
                    font.pixelSize: ValoraTheme.typeMicro
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
            }

            Text {
                Layout.fillWidth: true
                text: status.value
                color: status.critical ? ValoraTheme.critical : ValoraTheme.text
                font.pixelSize: ValoraTheme.typeCaption
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
        }

        MouseArea {
            id: statusMouse
            anchors.fill: parent
            enabled: status.clickable
            hoverEnabled: status.clickable
            cursorShape: status.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
            onPressed: status.forceActiveFocus()
            onClicked: status.triggered()
        }

        Keys.onPressed: event => {
            if (!status.clickable)
                return
            if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                status.triggered()
                event.accepted = true
            }
        }
    }
}
