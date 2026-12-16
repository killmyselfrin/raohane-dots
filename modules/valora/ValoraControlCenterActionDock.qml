pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

ValoraSurface {
    id: root

    signal screenshotRequested()
    signal translatorRequested()
    signal oskRequested()
    signal wallpaperRequested()
    signal powerRequested()

    // Five actions fit in three rows normally. On narrow panels give them
    // dedicated rows, and size the surface from the actual row geometry.
    // A fixed 154px card used to clip its third row at default spacing.
    readonly property bool singleColumn: root.width < 224
    readonly property int actionRows: root.singleColumn ? 5 : 3
    readonly property int actionHeight: 40
    readonly property int headerHeight: 24

    implicitHeight: 2 * ValoraTheme.spacing + root.headerHeight
        + ValoraTheme.spacingSmall
        + root.actionRows * root.actionHeight
        + (root.actionRows - 1) * ValoraTheme.spacingSmall
    surfaceRadius: ValoraTheme.radiusHero
    raised: false
    showSheen: true
    showInnerRim: true
    idleColor: ValoraTheme.surfaceSubtle
    idleBorderColor: ValoraTheme.borderFaint

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: ValoraTheme.spacing
        spacing: ValoraTheme.spacingSmall

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: root.headerHeight

            Text {
                text: qsTr("Shortcuts")
                color: ValoraTheme.text
                font.pixelSize: ValoraTheme.typeLabel
                font.weight: Font.DemiBold
            }

            Item { Layout.fillWidth: true }

            ValoraIcon {
                text: "grid_view"
                iconSize: 13
                color: ValoraTheme.textFaint
            }
        }

        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: root.singleColumn ? 1 : 2
            columnSpacing: ValoraTheme.spacingSmall
            rowSpacing: ValoraTheme.spacingSmall

            ActionButton {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                actionHeight: root.actionHeight
                icon: "screenshot_region"
                label: qsTr("Screenshot")
                onTriggered: root.screenshotRequested()
            }

            ActionButton {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                actionHeight: root.actionHeight
                icon: "translate"
                label: qsTr("Translate")
                onTriggered: root.translatorRequested()
            }

            ActionButton {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                actionHeight: root.actionHeight
                icon: "keyboard"
                label: qsTr("Keyboard")
                onTriggered: root.oskRequested()
            }

            ActionButton {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                actionHeight: root.actionHeight
                icon: "wallpaper"
                label: qsTr("Wallpaper")
                onTriggered: root.wallpaperRequested()
            }

            ActionButton {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.columnSpan: root.singleColumn ? 1 : 2
                actionHeight: root.actionHeight
                icon: "power_settings_new"
                label: qsTr("Power")
                accent: true
                onTriggered: root.powerRequested()
            }
        }
    }

    component ActionButton: ValoraSurface {
        id: action

        required property string icon
        required property string label
        required property int actionHeight
        property bool accent: false
        signal triggered()

        Layout.preferredHeight: action.actionHeight
        surfaceRadius: ValoraTheme.radiusLarge
        raised: false
        showSheen: false
        showInnerRim: true
        interactive: true
        hovered: actionMouse.containsMouse || activeFocus
        pressed: actionMouse.pressed
        active: action.accent
        hoverScale: 1
        pressedScale: 1
        activeFocusOnTab: true
        transparentIdle: !action.accent
        idleBorderColor: "transparent"
        hoverColor: ValoraTheme.surfaceHover
        hoverBorderColor: ValoraTheme.borderStrong
        activeColor: ValoraTheme.accentSoft
        activeBorderColor: ValoraTheme.accentBorder

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: ValoraTheme.spacing
            anchors.rightMargin: ValoraTheme.spacing
            spacing: ValoraTheme.spacingSmall

            ValoraIcon {
                text: action.icon
                iconSize: 15
                fill: action.accent ? 1 : action.hovered ? 0.35 : 0
                symbolWeight: action.accent ? 560 : 440
                color: action.accent || action.hovered ? ValoraTheme.accent : ValoraTheme.textMuted
            }

            Text {
                Layout.fillWidth: true
                text: action.label
                color: action.accent || action.hovered ? ValoraTheme.text : ValoraTheme.textMuted
                font.pixelSize: ValoraTheme.typeMicro
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            ValoraIcon {
                visible: action.accent
                text: "chevron_right"
                iconSize: 12
                color: ValoraTheme.accent
            }
        }

        MouseArea {
            id: actionMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: action.forceActiveFocus()
            onClicked: action.triggered()
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                action.triggered()
                event.accepted = true
            }
        }
    }
}
