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
    readonly property bool compact: width < 600

    signal doneRequested()

    visible: editing
    Component.onCompleted: if (!currentId) category = 0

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

    property int category: -1
    readonly property var categories: [
        { title: qsTr("Time and date"), icon: "schedule", ids: ["clock", "calendar", "timer"] },
        { title: qsTr("Personal"), icon: "spa", ids: ["vela", "motto", "context"] },
        { title: qsTr("System"), icon: "tune", ids: ["system", "weather"] }
    ]

    property Item selectedItem: null
    readonly property string currentId: RaohaneState.desktopWidgetEditWidgetId
    onCurrentIdChanged: if (currentId) category = -1
    readonly property var definition: RaohaneDesktopWidgetRegistry.definition(currentId)
    readonly property bool canStyle: ["clock", "context", "system"].includes(currentId)
    readonly property var placement: RaohaneConfig.desktopWidgetPlacement(monitorName, currentId)

    function resizeBy(delta) {
        const p = placement
        if (p) RaohaneConfig.setDesktopWidgetPlacement(monitorName, currentId, p.x, p.y, p.size + delta)
    }

    // Only the active widget gets a contextual strip. Flip above near the shelf.
    Rectangle {
        id: inspector
        readonly property Item target: root.selectedItem
        visible: root.category < 0 && !!target && target.height > 0 && !target.editingInteraction && !!root.definition
        width: Math.min(root.width - 16, controls.implicitWidth + 12)
        height: 46
        x: !target ? 0 : Math.max(8, Math.min(root.width - width - 8,
            target.x + (target.width * target.scale - width) / 2))
        y: {
            if (!target) return 0
            const below = target.y + target.height * target.scale + 10
            const limit = (shelf.visible ? shelf.y : toolbar.y) - height - 12
            if (below <= limit) return below
            return Math.max(10, Math.min(limit, target.y - height - 10))
        }
        color: RaohaneTheme.background
        radius: 15
        border.color: RaohaneTheme.borderStrong
        Row {
            id: controls
            anchors.centerIn: parent
            spacing: 4
            Action { icon: "remove"; label: qsTr("Smaller"); enabled: root.placement?.size > 0.65; onTriggered: root.resizeBy(-0.05) }
            Text {
                width: 52; height: 34
                text: Math.round((root.placement?.size ?? 1) * 100) + "%"
                font.family: RaohaneTheme.interfaceFont
                font.pixelSize: 13
                color: RaohaneTheme.text
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
            Action { icon: "add"; label: qsTr("Larger"); enabled: root.placement?.size < 1.4; onTriggered: root.resizeBy(0.05) }
            Action {
                visible: root.canStyle
                icon: "palette"
                label: qsTr("Style")
                onTriggered: {
                    const styles = RaohaneDesktopWidgetRegistry.faceStyles.map(face => face.key)
                    const i = styles.indexOf(RaohaneConfig.desktopWidgetStyle(root.currentId))
                    RaohaneConfig.setDesktopWidgetStyle(root.currentId, styles[(i + 1) % styles.length])
                }
            }
            Action {
                icon: "restart_alt"
                label: qsTr("Reset")
                onTriggered: {
                    const p = RaohaneConfig.defaultDesktopWidgetFreePlacements()[root.currentId]
                    if (p) RaohaneConfig.setDesktopWidgetPlacement(root.monitorName, root.currentId, p.x, p.y, p.size)
                }
            }
            Action {
                icon: "visibility_off"
                label: qsTr("Hide")
                onTriggered: {
                    if (root.definition) RaohaneConfig[root.definition.key] = false
                    RaohaneState.desktopWidgetEditWidgetId = ""
                }
            }
        }
    }

    Rectangle {
        id: shelf
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: toolbar.top
        anchors.bottomMargin: 12
        visible: root.category >= 0
        width: cards.implicitWidth + 14
        height: 94
        radius: 20
        color: RaohaneTheme.background
        border.color: RaohaneTheme.borderFaint
        transformOrigin: Item.Bottom
        onVisibleChanged: if (visible && RaohaneMotion.transformMotionEnabled) reveal.restart()
        NumberAnimation { id: reveal; target: shelf; property: "scale"; from: 0.92; to: 1; duration: 200; easing.type: Easing.OutCubic }
        Row {
            id: cards
            anchors.centerIn: parent
            spacing: 6
            Repeater {
                model: RaohaneDesktopWidgetRegistry.definitions()
                delegate: Rectangle {
                    id: card
                    required property var modelData
                    readonly property bool selected: root.currentId === modelData.id
                    readonly property bool present: Boolean(RaohaneConfig[modelData.key])
                    visible: root.categories[root.category]?.ids.includes(modelData.id) ?? false
                    width: Math.min(108, Math.floor((root.width - 48) / 3))
                    height: 80
                    radius: 14
                    color: selected ? RaohaneTheme.accentSoft : hover.containsMouse ? RaohaneTheme.surfaceHover : RaohaneTheme.surfaceRaised
                    border.color: selected || activeFocus ? RaohaneTheme.accent : "transparent"
                    function selectWidget() {
                        RaohaneConfig[modelData.key] = true
                        RaohaneState.desktopWidgetEditWidgetId = modelData.id
                        root.category = -1
                    }
                    activeFocusOnTab: true
                    Accessible.role: Accessible.Button
                    Accessible.name: modelData.title
                    Accessible.onPressAction: selectWidget()
                    Keys.onReturnPressed: selectWidget()
                    Keys.onSpacePressed: selectWidget()
                    RaohaneIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 9
                        text: card.modelData.icon
                        iconSize: 26
                        color: card.present ? RaohaneTheme.accent : RaohaneTheme.text
                    }
                    Rectangle {
                        anchors { right: parent.right; top: parent.top; margins: 9 }
                        radius: 3; width: 6; height: 6
                        color: RaohaneTheme.accent
                        visible: card.present
                    }
                    Text {
                        x: 4; y: 40; width: parent.width - 8; height: 34
                        font.family: RaohaneTheme.interfaceFont
                        text: card.modelData.title
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        font.pixelSize: 12
                        color: RaohaneTheme.text
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    MouseArea {
                        id: hover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: card.selectWidget()
                    }
                }
            }
        }
    }

    Rectangle {
        id: toolbar
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 22
        width: strip.implicitWidth + 16
        height: 50
        radius: 18
        color: RaohaneTheme.background
        border.color: RaohaneTheme.borderStrong
        Row {
            id: strip
            anchors.centerIn: parent
            spacing: 5
            Repeater {
                model: root.categories
                delegate: Action {
                    required property var modelData
                    required property int index
                    label: modelData.title
                    icon: modelData.icon
                    showLabel: !root.compact
                    emphasized: root.category === index
                    onTriggered: root.category = emphasized ? -1 : index
                }
            }
            Rectangle { width: 1; height: 20; y: 7; color: RaohaneTheme.borderStrong }
            Action { icon: "grid_on"; label: qsTr("Grid"); emphasized: root.gridVisible; onTriggered: root.gridVisible = !root.gridVisible }
            Action { icon: "check"; label: qsTr("Done"); emphasized: true; showLabel: root.width > 330; onTriggered: root.doneRequested() }
        }
    }

    component Action: Rectangle {
        id: action
        required property string icon
        required property string label
        property bool showLabel: false
        property bool emphasized: false
        signal triggered()
        height: 34
        width: showLabel ? line.implicitWidth + 24 : 34
        radius: 11
        opacity: enabled ? 1 : 0.36
        activeFocusOnTab: true
        Accessible.name: label
        Accessible.role: Accessible.Button
        Accessible.onPressAction: triggered()
        Keys.onSpacePressed: triggered()
        Keys.onReturnPressed: triggered()
        color: emphasized ? RaohaneTheme.accent : hit.containsMouse || activeFocus ? RaohaneTheme.surfaceHover : "transparent"
        Row {
            id: line
            anchors.centerIn: parent
            spacing: 6
            RaohaneIcon {
                text: action.icon
                iconSize: 17
                color: action.emphasized ? RaohaneTheme.onAccent : RaohaneTheme.textMuted
            }
            Text {
                visible: action.showLabel
                text: action.label
                font.family: RaohaneTheme.interfaceFont
                font.pixelSize: 13
                color: action.emphasized ? RaohaneTheme.onAccent : RaohaneTheme.text
            }
        }
        MouseArea {
            id: hit
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: action.triggered()
        }
        Rectangle {
            visible: !action.showLabel && hit.containsMouse
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.top
            anchors.bottomMargin: 10
            width: caption.implicitWidth + 18
            height: 28
            color: RaohaneTheme.background
            radius: 9
            Text { id: caption; anchors.centerIn: parent; text: action.label; color: RaohaneTheme.text; font.pixelSize: 12 }
        }
    }
}
