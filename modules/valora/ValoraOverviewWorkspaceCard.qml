pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Wayland
import qs.modules.valora.services

ValoraSurface {
    id: root

    required property int workspaceId
    property var workspaceObject: null
    property int cardIndex: -1
    property bool activeWorkspace: false
    property bool selected: false
    property string shortcutLabel: ""
    property bool presented: false
    property bool revealed: false
    property bool previewEnabled: false
    property Item dragCanvas: null
    readonly property var previewWindow: root.focusedWindow
        ?? root.windows.find(window => Boolean(window?.wayland)) ?? null

    onPresentedChanged: {
        if (presented)
            Qt.callLater(() => { if (root.presented) root.revealed = true })
        else
            revealed = false
    }
    Component.onCompleted: {
        if (presented)
            Qt.callLater(() => { if (root.presented) root.revealed = true })
    }
    readonly property var windows: root.workspaceObject?.toplevels?.values ?? []
    readonly property bool urgent: root.windows.some(toplevel => Boolean(toplevel?.urgent))
    readonly property var focusedWindow: root.windows.find(toplevel => Boolean(toplevel?.activated)) ?? null
    readonly property string focusedTitle: String(root.focusedWindow?.title ?? "")
    // Named Hyprland workspaces are shown without changing the normal
    // numeric workspace layout or requiring another settings database.
    readonly property string workspaceName: {
        const name = String(root.workspaceObject?.name ?? "").trim()
        return name.length > 0 && name !== String(root.workspaceId) ? name : ""
    }

    signal hoveredIndex(int index)
    signal workspaceActivated(int workspaceId)
    signal windowActivated(var toplevel)
    signal windowDropped(var toplevel, int workspaceId)
    signal windowDragStarted(var toplevel, real x, real y)
    signal windowDragMoved(real x, real y)
    signal windowDragFinished()
    signal windowDragCanceled()

    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.minimumHeight: 148
    opacity: root.revealed ? 1 : 0
    transform: Translate {
        y: root.revealed || !ValoraMotion.transformMotionEnabled
            || ValoraPerformance.gameModeActive ? 0 : 12
        Behavior on y {
            enabled: ValoraMotion.transformMotionEnabled && !ValoraPerformance.gameModeActive
            NumberAnimation { duration: ValoraMotion.standard; easing.type: ValoraMotion.easeEmphasized }
        }
    }
    Behavior on opacity {
        enabled: ValoraMotion.enabled && !ValoraPerformance.gameModeActive
        SequentialAnimation {
            PauseAnimation {
                duration: root.revealed ? Math.max(0, root.cardIndex) * ValoraMotion.staggerStep : 0
            }
            NumberAnimation { duration: ValoraMotion.standard; easing.type: ValoraMotion.easeStandard }
        }
    }
    surfaceRadius: ValoraTheme.radiusHero
    raised: false
    active: root.activeWorkspace || root.selected || root.urgent
    hovered: workspaceMouse.containsMouse || activeFocus
    pressed: workspaceMouse.pressed
    interactive: true
    showSheen: false
    showInnerRim: root.activeWorkspace || root.urgent
    hoverScale: 1
    pressedScale: 1
    activeFocusOnTab: true
    idleColor: ValoraTheme.surfaceDeep
    hoverColor: ValoraTheme.surfaceRaised
    pressedColor: ValoraTheme.surfacePressed
    activeColor: root.urgent
        ? Qt.rgba(ValoraTheme.critical.r, ValoraTheme.critical.g, ValoraTheme.critical.b, 0.06)
        : root.activeWorkspace
            ? Qt.rgba(ValoraTheme.accent.r, ValoraTheme.accent.g, ValoraTheme.accent.b, 0.08)
            : ValoraTheme.surfaceRaised
    idleBorderColor: ValoraTheme.borderFaint
    hoverBorderColor: ValoraTheme.borderStrong
    pressedBorderColor: ValoraTheme.borderStrong
    activeBorderColor: root.urgent
        ? ValoraTheme.critical
        : root.activeWorkspace ? ValoraTheme.accentBorder : ValoraTheme.borderStrong
    showStateRail: root.activeWorkspace || root.urgent || root.selected
    stateRailColor: root.urgent ? ValoraTheme.critical : ValoraTheme.accent
    stateRailOpacity: root.urgent || root.activeWorkspace ? 1 : 0.46
    stateRailWidth: 3
    stateRailLength: Math.max(30, height - 2 * ValoraTheme.panelPadding)

    ColumnLayout {
        z: 1
        anchors.fill: parent
        anchors.margins: ValoraTheme.panelPadding + 1
        spacing: ValoraTheme.spacingSmall + 2

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 46
            spacing: ValoraTheme.spacingSmall + 2

            Text {
                text: String(root.workspaceId).padStart(2, "0")
                color: root.urgent ? ValoraTheme.critical
                    : root.activeWorkspace ? ValoraTheme.accent : ValoraTheme.text
                font.pixelSize: 25
                font.weight: Font.Medium
                font.letterSpacing: -0.7

                Behavior on color { ColorAnimation { duration: ValoraMotion.micro } }
            }

            Rectangle {
                width: 1
                height: 28
                color: ValoraTheme.borderFaint
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.max(1, ValoraTheme.spacingTiny - 2)

                Text {
                    Layout.fillWidth: true
                    text: root.workspaceName.length > 0
                        ? root.workspaceName
                        : root.focusedTitle.length > 0
                            ? root.focusedTitle
                            : (root.activeWorkspace ? qsTr("Active") : qsTr("Empty workspace"))
                    color: root.workspaceName.length > 0 || root.focusedTitle.length > 0
                        ? ValoraTheme.text : ValoraTheme.textFaint
                    font.pixelSize: 9
                    font.weight: root.workspaceName.length > 0 || root.focusedTitle.length > 0 ? Font.DemiBold : Font.Normal
                    elide: Text.ElideRight
                }

                Text {
                    text: qsTr("%1 windows").arg(root.windows.length)
                    color: root.urgent ? ValoraTheme.critical : ValoraTheme.textFaint
                    font.pixelSize: 7
                    font.weight: Font.Medium
                }
            }

            ValoraIcon {
                visible: root.urgent
                text: "priority_high"
                iconSize: 15
                fill: 1
                color: ValoraTheme.critical
            }

            ValoraSurface {
                visible: root.shortcutLabel.length > 0
                implicitWidth: 24
                implicitHeight: 24
                surfaceRadius: ValoraTheme.radiusTiny
                transparentIdle: !root.selected
                active: root.selected
                showSheen: false
                showInnerRim: false
                idleBorderColor: ValoraTheme.borderFaint
                activeBorderColor: ValoraTheme.accentBorder

                Text {
                    anchors.centerIn: parent
                    text: root.shortcutLabel
                    color: root.selected ? ValoraTheme.accent : ValoraTheme.textFaint
                    font.pixelSize: 8
                    font.weight: Font.DemiBold
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: root.urgent ? ValoraTheme.critical : ValoraTheme.borderFaint
            opacity: root.urgent ? 0.38 : 1

            Behavior on color { ColorAnimation { duration: ValoraMotion.micro } }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            // Only the selected card captures a single frame. No streaming,
            // CPU polling or GPU buffers remain in hidden/unselected cards.
            Loader {
                id: previewLoader
                anchors.fill: parent
                active: root.previewEnabled && !!root.previewWindow?.wayland
                sourceComponent: ScreencopyView {
                    anchors.fill: parent
                    captureSource: root.previewWindow?.wayland ?? null
                    live: false
                    paintCursor: false
                    opacity: hasContent ? 0.30 : 0
                    Behavior on opacity {
                        enabled: ValoraMotion.enabled && !ValoraPerformance.gameModeActive
                        NumberAnimation { duration: ValoraMotion.standard }
                    }
                }
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: ValoraTheme.spacingSmall - 1

                Repeater {
                    model: root.windows.slice(0, 4)

                    delegate: ValoraOverviewWindowRow {
                        required property var modelData
                        toplevel: modelData
                        dragCanvas: root.dragCanvas
                        onWindowDragStarted: (toplevel, x, y) => root.windowDragStarted(toplevel, x, y)
                        onWindowDragMoved: (x, y) => root.windowDragMoved(x, y)
                        onWindowDragFinished: root.windowDragFinished()
                        onWindowDragCanceled: root.windowDragCanceled()
                        onHoveredChanged: {
                            if (hovered)
                                root.hoveredIndex(root.cardIndex)
                        }
                        onActivated: toplevel => root.windowActivated(toplevel)
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: root.windows.length === 0

                    Column {
                        anchors.centerIn: parent
                        spacing: ValoraTheme.spacingSmall

                        ValoraIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "crop_square"
                            iconSize: 21
                            symbolWeight: 320
                            color: ValoraTheme.textFaint
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: qsTr("Empty workspace")
                            color: ValoraTheme.textFaint
                            font.pixelSize: 8
                        }
                    }
                }

                Item { Layout.fillHeight: root.windows.length > 0 }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 18
            spacing: ValoraTheme.spacingSmall

            Rectangle {
                width: root.activeWorkspace ? 16 : root.selected ? 12 : 6
                height: 4
                radius: 2
                color: root.urgent ? ValoraTheme.critical
                    : root.activeWorkspace || root.selected ? ValoraTheme.accent : ValoraTheme.textFaint
                opacity: root.activeWorkspace || root.urgent || root.selected ? 1 : 0.42

                Behavior on width {
                    enabled: ValoraMotion.enabled && !ValoraPerformance.gameModeActive
                    NumberAnimation { duration: ValoraMotion.selectionTravel; easing.type: ValoraMotion.easeEmphasized }
                }
                Behavior on opacity {
                    enabled: ValoraMotion.enabled && !ValoraPerformance.gameModeActive
                    NumberAnimation { duration: ValoraMotion.micro }
                }
            }

            Text {
                visible: root.activeWorkspace
                text: qsTr("Active")
                color: ValoraTheme.accent
                font.pixelSize: 7
                font.weight: Font.DemiBold
            }

            Item { Layout.fillWidth: true }

            Text {
                visible: root.windows.length > 4
                text: "+" + (root.windows.length - 4)
                color: ValoraTheme.textMuted
                font.pixelSize: 8
                font.weight: Font.DemiBold
            }
        }
    }

    // Accept drops on the whole workspace card, even when it is empty.
    // Moving is delegated to Overview, which validates the exact window
    // address and target id before dispatching anything to Hyprland.
    DropArea {
        id: dropZone
        anchors.fill: parent
        z: 3
        keys: ["valora-overview-window"]
        onDropped: drop => {
            const dragged = drop.source
            if (dragged?.toplevel && dragged.originWorkspaceId !== root.workspaceId) {
                root.windowDropped(dragged.toplevel, root.workspaceId)
                drop.accept(Qt.MoveAction)
            }
        }
    }

    Rectangle {
        z: 2
        anchors.fill: parent
        radius: root.surfaceRadius
        color: "transparent"
        border.width: 2
        border.color: ValoraTheme.accent
        visible: dropZone.containsDrag
            && dropZone.drag.source?.originWorkspaceId !== root.workspaceId
        opacity: 0.8
    }

    MouseArea {
        id: workspaceMouse
        anchors.fill: parent
        z: 0
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton
        onPressed: root.forceActiveFocus()
        onEntered: root.hoveredIndex(root.cardIndex)
        onClicked: root.workspaceActivated(root.workspaceId)
    }
}
