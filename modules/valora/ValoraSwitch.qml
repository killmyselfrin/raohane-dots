import QtQuick

import qs.modules.valora.services

FocusScope {
    id: root

    property bool checked: false
    signal toggled(bool checked)

    implicitWidth: 44
    implicitHeight: 26
    activeFocusOnTab: enabled
    opacity: enabled ? 1 : ValoraMotion.disabledOpacity

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? ValoraTheme.accent : ValoraTheme.surfaceHover
        border.width: 1
        border.color: root.checked
            ? ValoraTheme.accentBorder
            : root.activeFocus || pointer.containsMouse
                ? ValoraTheme.borderStrong
                : ValoraTheme.borderFaint

        Behavior on color { ColorAnimation { duration: ValoraMotion.micro } }
        Behavior on border.color { ColorAnimation { duration: ValoraMotion.micro } }
    }

    Rectangle {
        id: thumb
        width: 20
        height: 20
        radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? root.width - width - 3 : 3
        color: root.checked ? ValoraTheme.onAccent : ValoraTheme.textMuted
        border.width: 0

        ValoraIcon {
            anchors.centerIn: parent
            visible: root.checked
            text: "check"
            iconSize: 11
            fill: 1
            symbolWeight: 650
            color: ValoraTheme.accent
        }

        Behavior on x {
            enabled: ValoraMotion.transformMotionEnabled && !ValoraPerformance.gameModeActive
            NumberAnimation { duration: ValoraMotion.standard; easing.type: ValoraMotion.easeEmphasized }
        }
        Behavior on color { ColorAnimation { duration: ValoraMotion.micro } }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: root.forceActiveFocus()
        onClicked: root.toggled(!root.checked)
    }

    Keys.onPressed: event => {
        if (!root.enabled)
            return
        if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.toggled(!root.checked)
            event.accepted = true
        }
    }

    Behavior on opacity {
        NumberAnimation { duration: ValoraMotion.micro; easing.type: ValoraMotion.easeStandard }
    }
}
