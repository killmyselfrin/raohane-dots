pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.SystemTray

Item {
    id: root

    property var parentWindow: null

    visible: SystemTray.items.values.length > 0
    implicitWidth: trayRow.implicitWidth
    implicitHeight: 30

    RowLayout {
        id: trayRow
        anchors.centerIn: parent
        spacing: ValoraTheme.spacingTiny

        Repeater {
            model: SystemTray.items

            delegate: ValoraSurface {
                id: trayButton

                required property SystemTrayItem modelData
                readonly property var trayItem: modelData ?? null

                Layout.preferredWidth: 27
                Layout.preferredHeight: 27
                surfaceRadius: ValoraTheme.radiusSmall
                raised: false
                transparentIdle: true
                hovered: trayMouse.containsMouse
                pressed: trayMouse.pressed
                interactive: trayItem !== null
                hoverScale: 1
                pressedScale: 1
                // Keep icons transparent at rest; a single subtle glass wash
                // and soft inner rim reveal click targets only on hover.
                showSheen: false
                showInnerRim: true
                hoverColor: ValoraTheme.surfaceSubtle
                idleBorderColor: "transparent"
                hoverBorderColor: ValoraTheme.border
                pressedBorderColor: ValoraTheme.borderStrong

                ValoraAdaptiveIcon {
                    anchors.centerIn: parent
                    iconSource: String(trayButton.trayItem?.icon ?? "")
                    iconSize: 17
                    fallbackColor: trayButton.hovered ? ValoraTheme.text : ValoraTheme.textMuted
                    imageScale: trayButton.transformMotionAllowed && trayMouse.pressed ? 0.92 : 1

                    Behavior on imageScale {
                        enabled: trayButton.transformMotionAllowed
                        NumberAnimation { duration: ValoraMotion.micro; easing.type: ValoraMotion.easeStandard }
                    }
                }

                function showMenu(): void {
                    const item = trayButton.trayItem
                    if (!root.parentWindow || !item || !item.hasMenu)
                        return
                    const point = trayButton.mapToItem(null, 0, trayButton.height)
                    item.display(root.parentWindow, Math.round(point.x), Math.round(point.y))
                }

                MouseArea {
                    id: trayMouse
                    anchors.fill: parent
                    enabled: trayButton.trayItem !== null
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

                    onClicked: mouse => {
                        const item = trayButton.trayItem
                        if (!item)
                            return

                        if (mouse.button === Qt.MiddleButton) {
                            item.secondaryActivate()
                            return
                        }

                        if (mouse.button === Qt.RightButton || item.onlyMenu) {
                            trayButton.showMenu()
                            return
                        }

                        item.activate()
                    }

                    onWheel: wheel => {
                        const item = trayButton.trayItem
                        if (!item)
                            return
                        const delta = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x
                        if (delta === 0)
                            return
                        item.scroll(delta, wheel.angleDelta.x !== 0 && wheel.angleDelta.y === 0)
                        wheel.accepted = true
                    }
                }
            }
        }
    }
}
