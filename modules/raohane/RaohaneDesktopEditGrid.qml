pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import qs.modules.raohane.config

// The grid is drawn on the actual wallpaper, behind real desktop widget faces.
// No miniature canvas, gallery, extra Quickshell process or persisted edit flag.
Item {
    id: root

    // This QML file is loaded only while the on-desktop editor is active.
    property bool editing: true
    property string monitorName: ""
    readonly property int gridStep: 32
    property bool gridVisible: true
    readonly property bool compact: width < 790

    signal doneRequested()

    visible: editing

    Repeater {
        model: !root.gridVisible ? 0 : Math.max(0, Math.ceil(root.width / root.gridStep) - 1)
        delegate: Rectangle {
            required property int index
            x: (index + 1) * root.gridStep
            width: 1
            height: root.height
            color: RaohaneTheme.accent
            opacity: 0.16
        }
    }

    Repeater {
        model: !root.gridVisible ? 0 : Math.max(0, Math.ceil(root.height / root.gridStep) - 1)
        delegate: Rectangle {
            required property int index
            x: 0
            y: (index + 1) * root.gridStep
            width: root.width
            height: 1
            color: RaohaneTheme.accent
            opacity: 0.16
        }
    }

    // The only permanent editing chrome is a compact floating toolbar.
    // All movement and resize handles are attached to the REAL widgets.
    RaohaneSurface {
        id: toolbar
        width: Math.min(Math.max(1, root.width - 24), 810)
        height: 56
        anchors.horizontalCenter: parent.horizontalCenter
        y: 48
        z: 40
        surfaceRadius: 16
        raised: true
        showSheen: false
        border.color: RaohaneTheme.accentBorder

        RowLayout {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 5

            // Clicking a hidden type enables it. Clicking a visible type
            // selects it, without opening another catalog window.
            Repeater {
                model: RaohaneDesktopWidgetRegistry.definitions()

                delegate: Rectangle {
                    id: typeChip
                    required property var modelData
                    readonly property string widgetId: String(modelData.id)
                    readonly property bool enabledWidget: Boolean(RaohaneConfig[modelData.key])
                    readonly property bool selected: RaohaneState.desktopWidgetEditWidgetId === widgetId

                    Layout.fillWidth: true
                    Layout.preferredWidth: root.compact ? 35 : 110
                    Layout.minimumWidth: 26
                    Layout.preferredHeight: 35
                    radius: 10
                    color: selected ? RaohaneTheme.accentSoft : RaohaneTheme.surfaceDeep
                    border.width: selected ? 2 : 1
                    border.color: selected ? RaohaneTheme.accentBorder : RaohaneTheme.borderFaint
                    opacity: enabledWidget ? 1 : 0.6

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: root.compact ? 0 : 7
                        anchors.rightMargin: root.compact ? 0 : 7
                        spacing: 5
                        RaohaneIcon {
                            Layout.alignment: Qt.AlignCenter
                            text: typeChip.modelData.icon
                            iconSize: 17
                            color: typeChip.selected ? RaohaneTheme.accent : RaohaneTheme.textMuted
                        }
                        Text {
                            visible: !root.compact
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            text: typeChip.modelData.title
                            color: RaohaneTheme.text
                            font.pixelSize: RaohaneTheme.typeLabel
                            elide: Text.ElideRight
                        }
                    }
                    Accessible.name: modelData.title
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!typeChip.enabledWidget)
                                RaohaneConfig[typeChip.modelData.key] = true
                            RaohaneState.desktopWidgetEditWidgetId = typeChip.widgetId
                        }
                    }
                }
            }

            ToolAction {
                icon: root.gridVisible ? "grid_on" : "grid_off"
                label: qsTr("Grid")
                onTriggered: root.gridVisible = !root.gridVisible
            }

            ToolAction {
                icon: "palette"
                label: qsTr("Style")
                enabled: ["clock", "context", "system"].includes(RaohaneState.desktopWidgetEditWidgetId)
                opacity: enabled ? 1 : 0.35
                onTriggered: {
                    const id = RaohaneState.desktopWidgetEditWidgetId
                    const styles = ["classic", "minimal", "aurora"]
                    const current = RaohaneConfig.desktopWidgetStyle(id)
                    const next = styles[(styles.indexOf(current) + 1) % styles.length]
                    RaohaneConfig.setDesktopWidgetStyle(id, next)
                }
            }

            ToolAction {
                icon: "restart_alt"
                label: qsTr("Reset")
                onTriggered: {
                    const id = RaohaneState.desktopWidgetEditWidgetId
                    const p = RaohaneConfig.defaultDesktopWidgetFreePlacements()[id]
                    if (p)
                        RaohaneConfig.setDesktopWidgetPlacement(root.monitorName, id, p.x, p.y, p.size)
                }
            }

            ToolAction {
                icon: "visibility_off"
                label: qsTr("Hide")
                onTriggered: {
                    const def = RaohaneDesktopWidgetRegistry.definition(RaohaneState.desktopWidgetEditWidgetId)
                    if (def?.key)
                        RaohaneConfig[def.key] = false
                }
            }

            ToolAction {
                icon: "check"
                label: qsTr("Done")
                emphasized: true
                onTriggered: root.doneRequested()
            }
        }
    }

    Text {
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
            bottomMargin: 30
        }
        text: qsTr("Drag widgets to move · Drag the corner to resize · Esc to finish")
        color: RaohaneTheme.textMuted
        font.pixelSize: 11
        style: Text.Outline
        styleColor: RaohaneTheme.background
    }

    component ToolAction: Rectangle {
        id: action
        required property string icon
        required property string label
        property bool emphasized: false
        signal triggered()

        Layout.preferredWidth: action.emphasized ? 82 : root.compact ? 32 : 68
        Accessible.name: action.label
        Layout.preferredHeight: 35
        radius: 10
        color: emphasized ? RaohaneTheme.accent
            : actionMouse.containsMouse ? RaohaneTheme.surfaceHover : RaohaneTheme.surfaceDeep
        border.color: emphasized ? RaohaneTheme.accentBorder : RaohaneTheme.borderFaint

        Row {
            anchors.centerIn: parent
            spacing: 4

            RaohaneIcon {
                text: action.icon
                iconSize: 14
                color: action.emphasized ? RaohaneTheme.onAccent : RaohaneTheme.textMuted
            }

            Text {
                visible: action.emphasized || !root.compact
                text: action.label
                font.pixelSize: 10
                font.weight: Font.DemiBold
                color: action.emphasized ? RaohaneTheme.onAccent : RaohaneTheme.text
            }
        }

        MouseArea {
            id: actionMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: action.triggered()
        }
    }
}
