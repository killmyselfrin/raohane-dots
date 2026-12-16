pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

// The chosen wallpaper and the colors it actually drives are one visual
// unit. Inputs are supplied by Wallpaper Studio; this component writes no
// state and delegates the two actions back to the existing routes.
RaohaneSurface {
    id: root

    required property string wallpaperName
    required property string previewSource
    property bool video: false
    signal chooseRequested()
    signal editColorsRequested()

    readonly property bool compact: width < 500
    readonly property bool previewReady: preview.status === Image.Ready
    readonly property bool previewUnavailable: preview.status === Image.Error || previewSource.length === 0

    implicitHeight: content.implicitHeight + 2 * RaohaneTheme.spacing
    surfaceRadius: RaohaneTheme.radiusHero
    idleColor: RaohaneTheme.surface
    idleBorderColor: RaohaneTheme.borderFaint
    showSheen: true

    ColumnLayout {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: RaohaneTheme.spacing
        spacing: RaohaneTheme.spacing

        Rectangle {
            objectName: "wallpaperPreview"
            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(144, Math.min(190, Math.round(width * 0.18)))
            color: RaohaneTheme.backgroundElevated
            clip: true

            Image {
                id: preview
                anchors.fill: parent
                source: root.previewSource
                sourceSize: Qt.size(1440, 620)
                asynchronous: true
                cache: true
                smooth: true
                fillMode: Image.PreserveAspectCrop
                visible: root.previewReady
            }

            Rectangle {
                anchors.fill: parent
                visible: root.previewReady
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.75; color: "transparent" }
                    GradientStop { position: 1.0; color: "#2b080a12" }
                }
            }

            ColumnLayout {
                anchors.centerIn: parent
                width: Math.max(1, parent.width - RaohaneTheme.spacingLarge * 2)
                visible: root.previewUnavailable
                spacing: RaohaneTheme.spacingSmall
                RaohaneIcon {
                    Layout.alignment: Qt.AlignHCenter
                    text: "wallpaper"
                    iconSize: 28
                    color: RaohaneTheme.accent
                }
                Text {
                    Layout.fillWidth: true
                    text: qsTr("Wallpaper preview unavailable")
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    color: RaohaneTheme.textMuted
                    font.pixelSize: RaohaneTheme.typeLabel
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: RaohaneTheme.borderFaint
        }

        RaohaneShellColors {
            objectName: "wallpaperPalette"
            Layout.fillWidth: true
            Layout.preferredHeight: implicitHeight
            embedded: true
        }

        GridLayout {
            objectName: "wallpaperHeroFooter"
            Layout.fillWidth: true
            columns: root.compact ? 1 : 2
            columnSpacing: RaohaneTheme.spacing
            rowSpacing: RaohaneTheme.spacingSmall

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 2

                Text {
                    text: root.video ? qsTr("Video wallpaper") : qsTr("Wallpaper")
                    color: RaohaneTheme.textMuted
                    font.pixelSize: RaohaneTheme.typeCaption
                }

                Text {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: root.wallpaperName.length ? root.wallpaperName : qsTr("No wallpaper selected")
                    textFormat: Text.PlainText
                    color: RaohaneTheme.text
                    font.pixelSize: RaohaneTheme.typeTitle
                    font.weight: Font.DemiBold
                    elide: Text.ElideMiddle
                }
            }

            RowLayout {
                objectName: "wallpaperHeroActions"
                Layout.fillWidth: root.compact
                Layout.alignment: root.compact ? Qt.AlignLeft : Qt.AlignRight
                spacing: RaohaneTheme.spacingSmall

                HeroAction {
                    objectName: "chooseWallpaper"
                    Layout.fillWidth: root.compact
                    primary: true
                    icon: "wallpaper"
                    label: qsTr("Select wallpaper")
                    onTriggered: root.chooseRequested()
                }

                HeroAction {
                    objectName: "editMaterialYou"
                    Layout.fillWidth: root.compact
                    icon: "palette"
                    label: qsTr("Material You")
                    accessibleLabel: qsTr("Edit Material You colors")
                    onTriggered: root.editColorsRequested()
                }
            }
        }
    }

    component HeroAction: RaohaneSurface {
        id: button
        required property string label
        required property string icon
        property string accessibleLabel: label
        property bool primary: false
        signal triggered()

        implicitWidth: Math.min(218, Math.max(104, actionLabel.implicitWidth + 44))
        implicitHeight: 36
        Layout.minimumWidth: 40
        Layout.preferredWidth: implicitWidth
        Layout.preferredHeight: implicitHeight
        surfaceRadius: RaohaneTheme.radius
        active: primary
        activeColor: RaohaneTheme.accent
        activeBorderColor: "transparent"
        showSheen: false
        interactive: true
        hovered: pointer.containsMouse || activeFocus
        pressed: pointer.pressed
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: accessibleLabel
        Accessible.onPressAction: triggered()
        Keys.onReturnPressed: triggered()
        Keys.onSpacePressed: triggered()

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 5
            RaohaneIcon {
                text: button.icon
                iconSize: 15
                color: button.primary ? RaohaneTheme.onAccent : RaohaneTheme.accent
            }
            Text {
                id: actionLabel
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: button.label
                elide: Text.ElideRight
                color: button.primary ? RaohaneTheme.onAccent : RaohaneTheme.text
                font.pixelSize: RaohaneTheme.typeLabel
                font.weight: Font.DemiBold
            }
        }

        MouseArea {
            id: pointer
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: button.forceActiveFocus()
            onClicked: button.triggered()
        }
    }
}
