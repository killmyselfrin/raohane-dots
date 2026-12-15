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
    property bool gridVisible: false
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

    property int category: 0
    readonly property var categories: [
        { title: qsTr("Time and date"), icon: "schedule", ids: ["clock", "calendar", "timer"] },
        { title: qsTr("Personal"), icon: "spa", ids: ["vela", "motto", "context"] },
        { title: qsTr("System"), icon: "tune", ids: ["system", "weather"] }
    ]

    RaohaneSurface {
        anchors.bottom: toolbar.top
        anchors.bottomMargin: 6
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(root.width - 24, 348)
        height: 94
        scale: visible ? 1 : 0.85
        transformOrigin: Item.Bottom
        Behavior on scale {
            enabled: RaohaneMotion.transformMotionEnabled
            NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
        }
        visible: root.category >= 0
        idleColor: RaohaneTheme.surfaceRaised
        surfaceRadius: RaohaneTheme.radiusLarge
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

                    visible: root.categories[root.category]?.ids.includes(widgetId) ?? false
                    Layout.fillWidth: true
                    Layout.preferredWidth: 110
                    Layout.minimumWidth: 26
                    Layout.preferredHeight: 76
                    radius: 10
                    color: selected ? RaohaneTheme.accentSoft : RaohaneTheme.surfaceDeep
                    border.width: selected ? 2 : 1
                    border.color: selected ? RaohaneTheme.accentBorder : RaohaneTheme.borderFaint
                    opacity: enabledWidget ? 1 : 0.6

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.topMargin: 8
                        anchors.bottomMargin: 8
                        anchors.leftMargin: root.compact ? 0 : 7
                        anchors.rightMargin: root.compact ? 0 : 7
                        spacing: 5
                        RaohaneIcon {
                            Layout.alignment: Qt.AlignCenter
                            text: typeChip.modelData.icon
                            iconSize: 28
                            color: typeChip.selected ? RaohaneTheme.accent : RaohaneTheme.textMuted
                        }
                        Text {
                            font.family: RaohaneTheme.interfaceFont
                            horizontalAlignment: Text.AlignHCenter
                            visible: typeChip.width > 55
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

        }
    }

    RaohaneSurface {
        id: toolbar
        width: Math.min(Math.max(1, root.width - 24), 840)
        height: 54
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        z: 40
        surfaceRadius: RaohaneTheme.radiusLarge
        idleColor: RaohaneTheme.surfaceRaised
        showSheen: false
        RowLayout {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 5
            Repeater {
                model: root.categories
                delegate: ToolAction {
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    Layout.preferredWidth: root.compact ? 34 : 114
                    label: modelData.title
                    icon: modelData.icon
                    emphasized: root.category === index
                    onTriggered: root.category = root.category === index ? -1 : index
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
        font.family: RaohaneTheme.interfaceFont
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

        Layout.preferredWidth: root.compact ? 32 : 82
        Accessible.name: action.label
        Accessible.role: Accessible.Button
        Accessible.onPressAction: action.triggered()
        activeFocusOnTab: true
        Keys.onSpacePressed: triggered()
        Keys.onReturnPressed: triggered()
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
                font.family: RaohaneTheme.interfaceFont
                visible: !root.compact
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
