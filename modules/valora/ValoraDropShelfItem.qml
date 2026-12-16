pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

ValoraSurface {
    id: root

    required property string entryPath
    required property int itemIndex

    readonly property bool imageLike: /\.(png|jpe?g|webp|bmp|gif)$/i.test(root.entryPath)
    readonly property string fileName: root.entryPath.split("/").pop() || root.entryPath

    signal openRequested(string path)
    signal revealRequested(string path)
    signal removeRequested(int index)
    signal copyRequested(string path)

    width: 126
    height: 136
    surfaceRadius: ValoraTheme.radiusLarge
    raised: false
    active: root.Drag.active
    interactive: true
    hovered: dragMouse.containsMouse || actionRow.hovered
    pressed: dragMouse.pressed
    showSheen: false
    hoverScale: 1
    pressedScale: 1
    idleColor: ValoraTheme.surfaceDeep
    hoverColor: ValoraTheme.surfaceRaised
    pressedColor: ValoraTheme.surfacePressed
    activeColor: ValoraTheme.surfaceRaised
    idleBorderColor: ValoraTheme.borderFaint
    hoverBorderColor: ValoraTheme.borderStrong
    pressedBorderColor: ValoraTheme.borderStrong
    activeBorderColor: ValoraTheme.accentBorder
    showStateRail: true
    stateRailColor: ValoraTheme.accent
    stateRailOpacity: root.Drag.active ? 1 : root.hovered ? 0.42 : 0.16
    stateRailWidth: 2
    stateRailLength: Math.max(34, height - 2 * ValoraTheme.spacing)

    Drag.active: dragMouse.drag.active
    Drag.dragType: Drag.Automatic
    Drag.mimeData: ({ "text/uri-list": "file://" + root.entryPath })
    Drag.supportedActions: Qt.CopyAction

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: ValoraTheme.spacingSmall + 2
        spacing: ValoraTheme.spacingSmall - 1

        ValoraSurface {
            id: preview

            Layout.fillWidth: true
            Layout.preferredHeight: 82
            surfaceRadius: ValoraTheme.radiusSmall
            active: dragMouse.drag.active
            raised: false
            showSheen: false
            showInnerRim: false
            idleColor: ValoraTheme.surfaceSubtle
            activeColor: ValoraTheme.surfaceSubtle
            idleBorderColor: ValoraTheme.borderFaint
            activeBorderColor: ValoraTheme.accentBorder
            clip: true

            Image {
                id: previewImage

                anchors.fill: parent
                source: root.imageLike ? "file://" + root.entryPath : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                visible: root.imageLike && status === Image.Ready
            }

            ValoraIcon {
                anchors.centerIn: parent
                visible: !previewImage.visible
                text: root.entryPath.endsWith("/") ? "folder" : "draft"
                iconSize: 24
                fill: dragMouse.containsMouse ? 1 : 0
                symbolWeight: dragMouse.containsMouse ? 520 : 430
                color: dragMouse.containsMouse ? ValoraTheme.accent : ValoraTheme.textMuted

                Behavior on color {
                    ColorAnimation { duration: ValoraMotion.micro }
                }
            }

            MouseArea {
                id: dragMouse

                anchors.fill: parent
                hoverEnabled: true
                drag.target: root
                acceptedButtons: Qt.LeftButton
                cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                onDoubleClicked: root.openRequested(root.entryPath)
                onReleased: {
                    if (root.Drag.active)
                        root.Drag.drop()
                    root.x = 0
                    root.y = 0
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: root.fileName
            color: ValoraTheme.text
            font.pixelSize: 8
            font.weight: Font.Medium
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideMiddle
        }

        RowLayout {
            id: actionRow
            property bool hovered: openButton.hovered || revealButton.hovered || copyButton.hovered || removeButton.hovered

            Layout.fillWidth: true
            Layout.preferredHeight: 26
            spacing: 0

            ValoraIconButton {
                id: openButton
                Layout.fillWidth: true
                buttonSize: 26
                iconSize: 12
                icon: "open_in_new"
                transparentIdle: true
                showSheen: false
                hoverScale: 1
                pressedScale: 1
                onClicked: root.openRequested(root.entryPath)
            }

            ValoraIconButton {
                id: revealButton
                Layout.fillWidth: true
                buttonSize: 26
                iconSize: 12
                icon: "folder_open"
                transparentIdle: true
                showSheen: false
                hoverScale: 1
                pressedScale: 1
                onClicked: root.revealRequested(root.entryPath)
            }

            ValoraIconButton {
                id: copyButton
                Layout.fillWidth: true
                buttonSize: 26
                iconSize: 12
                icon: "content_copy"
                transparentIdle: true
                showSheen: false
                hoverScale: 1
                pressedScale: 1
                onClicked: root.copyRequested(root.entryPath)
            }

            ValoraIconButton {
                id: removeButton
                Layout.fillWidth: true
                buttonSize: 26
                iconSize: 12
                icon: "close"
                transparentIdle: true
                showSheen: false
                hoverScale: 1
                pressedScale: 1
                onClicked: root.removeRequested(root.itemIndex)
            }
        }
    }
}
