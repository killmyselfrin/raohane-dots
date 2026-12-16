pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import qs.modules.valora.config
import qs.modules.valora.services

// Configuration preview only: no compositor capture, video player or polling.
Item {
    id: root

    readonly property string wallpaperPath: ValoraConfig.wallpaperPath
    readonly property bool videoWallpaper: ValoraWallpapers.isVideo(root.wallpaperPath)
    readonly property int workspaceCount: Math.max(2, Math.min(12, ValoraConfig.overviewWorkspaceCount))
    readonly property int workspaceColumns: Math.max(1, Math.min(ValoraConfig.overviewColumns, root.workspaceCount))

    implicitHeight: previewColumn.implicitHeight

    ColumnLayout {
        id: previewColumn
        width: parent.width
        spacing: 10

        GridLayout {
            Layout.fillWidth: true
            columns: width >= 600 ? 2 : 1
            columnSpacing: 10
            rowSpacing: 10

            ValoraSurface {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 222
                surfaceRadius: ValoraTheme.radiusLarge
                showSheen: false
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    Text {
                        text: qsTr("Wallpaper preview")
                        color: ValoraTheme.text
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        color: ValoraTheme.surfaceSubtle
                        radius: 8
                        clip: true

                        Image {
                            id: wallpaperImage
                            anchors.fill: parent
                            source: root.videoWallpaper ? "" : ValoraPaths.fileUrl(root.wallpaperPath)
                            sourceSize: Qt.size(640, 360)
                            asynchronous: true
                            fillMode: Image.PreserveAspectCrop
                            visible: status === Image.Ready
                        }

                        ColumnLayout {
                            anchors.centerIn: parent
                            width: Math.max(0, parent.width - 24)
                            visible: wallpaperImage.status !== Image.Ready
                            spacing: 6

                            ValoraIcon {
                                Layout.alignment: Qt.AlignHCenter
                                text: root.videoWallpaper ? "movie" : "wallpaper"
                                iconSize: 24
                                color: ValoraTheme.textMuted
                            }

                            Text {
                                Layout.fillWidth: true
                                text: root.videoWallpaper ? qsTr("Video wallpaper")
                                    : wallpaperImage.status === Image.Loading ? qsTr("Loading preview…")
                                    : root.wallpaperPath.length > 0 ? qsTr("Preview unavailable")
                                    : qsTr("No wallpaper selected")
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.WordWrap
                                color: ValoraTheme.textMuted
                                font.pixelSize: 9
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.wallpaperPath.length > 0
                            ? ValoraPaths.cleanPath(root.wallpaperPath).split("/").pop()
                            : qsTr("Choose a wallpaper to begin")
                        elide: Text.ElideMiddle
                        color: ValoraTheme.textMuted
                        font.pixelSize: 8
                    }
                }
            }

            ValoraSurface {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 222
                surfaceRadius: ValoraTheme.radiusLarge
                showSheen: false
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    Text {
                        text: qsTr("Spaces layout preview")
                        color: ValoraTheme.text
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        Grid {
                            id: spacesGrid
                            readonly property int rowCount: Math.ceil(root.workspaceCount / columns)
                            readonly property real cellWidth: Math.max(1, Math.min(
                                (parent.width - (columns - 1) * spacing) / columns,
                                (parent.height - (rowCount - 1) * spacing) / rowCount * 16 / 9))
                            anchors.centerIn: parent
                            columns: root.workspaceColumns
                            spacing: 4

                            Repeater {
                                model: root.workspaceCount

                                delegate: Rectangle {
                                    required property int index
                                    width: spacesGrid.cellWidth
                                    height: width * 9 / 16
                                    radius: Math.min(6, height / 4)
                                    color: ValoraTheme.surfaceSubtle
                                    border.width: 1
                                    border.color: ValoraTheme.borderStrong

                                    Text {
                                        anchors.centerIn: parent
                                        text: String(parent.index + 1)
                                        color: ValoraTheme.textMuted
                                        font.pixelSize: Math.max(5, Math.min(10, parent.height * 0.6))
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("%1 workspaces · %2 columns").arg(root.workspaceCount).arg(root.workspaceColumns)
                        color: ValoraTheme.textMuted
                        font.pixelSize: 8
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: width >= 420 ? 3 : 1
            columnSpacing: 8
            rowSpacing: 8

            PreviewAction {
                label: qsTr("Choose wallpaper")
                icon: "wallpaper"
                onTriggered: {
                    ValoraState.wallpaperSelectorTarget = "wallpaper"
                    ValoraState.setPrimaryOpen("wallpaper", true)
                }
            }

            PreviewAction {
                label: qsTr("Open Spaces")
                icon: "view_quilt"
                onTriggered: ValoraState.setPrimaryOpen("overview", true)
            }

            PreviewAction {
                label: qsTr("Desktop Widgets")
                icon: "widgets"
                onTriggered: ValoraSettingsRouter.request("widgets", "")
            }
        }
    }

    component PreviewAction: ValoraSurface {
        id: action
        required property string label
        required property string icon
        signal triggered()

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.preferredHeight: 36
        surfaceRadius: 10
        interactive: true
        transformMotion: false
        hovered: actionMouse.containsMouse || activeFocus
        pressed: actionMouse.pressed
        showSheen: false
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: action.label
        Accessible.onPressAction: action.triggered()

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 6

            ValoraIcon {
                text: action.icon
                iconSize: 14
                color: ValoraTheme.accent
            }

            Text {
                Layout.fillWidth: true
                text: action.label
                color: ValoraTheme.text
                font.pixelSize: 8
                elide: Text.ElideRight
            }
        }

        MouseArea {
            id: actionMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: action.triggered()
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                action.triggered()
                event.accepted = true
            }
        }
    }
}
