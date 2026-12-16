pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts

import qs.modules.valora.config
import qs.modules.valora.services

Item {
    id: root

    readonly property string currentPath: ValoraConfig.wallpaperPath.length > 0
        ? ValoraConfig.wallpaperPath : ValoraPaths.defaultWallpaperPath
    readonly property bool currentIsVideo: ValoraWallpapers.isVideo(root.currentPath)
    readonly property string currentPreviewSource: root.currentIsVideo
        ? ValoraWallpapers.generatedVideoPosterUrl(root.currentPath)
        : ValoraPaths.fileUrl(root.currentPath)
    readonly property var transitionEffects: [
        { id: "wave", title: qsTr("Silk wave"), detail: qsTr("A flowing edge") },
        { id: "lens", title: qsTr("Lens"), detail: qsTr("A ring of refracted light") },
        { id: "blinds", title: qsTr("Glass blinds"), detail: qsTr("Staggered vertical strips") },
        { id: "swipe", title: qsTr("Diagonal"), detail: qsTr("Diagonal") },
        { id: "paint", title: qsTr("Brush"), detail: qsTr("Brush") },
        { id: "clock", title: qsTr("Clock"), detail: qsTr("Clock") },
        { id: "hex", title: qsTr("Honeycomb"), detail: qsTr("Honeycomb") },
        { id: "ink", title: qsTr("Ink"), detail: qsTr("Ink") },
        { id: "spiral", title: qsTr("Spiral"), detail: qsTr("Spiral") },
        { id: "curtain", title: qsTr("Curtains"), detail: qsTr("Curtains") },
        { id: "diamond", title: qsTr("Diamond"), detail: qsTr("Diamond") },
        { id: "tide", title: qsTr("Tide"), detail: qsTr("Tide") },
        { id: "petals", title: qsTr("Petals"), detail: qsTr("Petals") },
        { id: "prism", title: qsTr("Prism"), detail: qsTr("Prism") },
        { id: "ripple", title: qsTr("Ripples"), detail: qsTr("Ripples") },
        { id: "shutter", title: qsTr("Shutter"), detail: qsTr("Shutter") },
        { id: "rain", title: qsTr("Rain"), detail: qsTr("Rain") },
        { id: "zoom", title: qsTr("Zoom"), detail: qsTr("Gentle camera movement") },
        { id: "fade", title: qsTr("Fade"), detail: qsTr("A quiet crossfade") },
        { id: "wipe", title: qsTr("Wipe"), detail: qsTr("Reveal from left to right") },
        { id: "circle", title: qsTr("Circle"), detail: qsTr("Expand from the center") },
        { id: "dissolve", title: qsTr("Dissolve"), detail: qsTr("Break into soft pixel blocks") }
    ]
    property bool directoryDialogOpen: false

    implicitHeight: Math.max(640, studioColumn.implicitHeight + 32)

    function chooseWallpaper(): void {
        ValoraState.wallpaperSelectorTarget = "wallpaper"
        ValoraState.setPrimaryOpen("wallpaper", true)
    }

    function chooseDirectory(): void {
        directoryDialog.open()
    }

    function selectEffect(effectId: string): void {
        ValoraConfig.wallpaperTransitionEffect = effectId
        ValoraConfig.wallpaperTransitionMode = "custom"
    }

    FolderDialog {
        id: directoryDialog
        title: qsTr("Choose wallpaper directory")
        onAccepted: ValoraWallpapers.setDirectory(ValoraWallpapers.cleanPath(selectedFolder))
    }

    function goTo(control: string): void {
        transitions = ["transition", "wallpaperTransitionMode", "wallpaperTransitionDuration",
            "wallpaperTransitionEffect", "wallpaperTransitionStrength"].includes(control)
    }

    property bool transitions: false
    onTransitionsChanged: scroller.contentY = 0

    RowLayout {
        id: tabs
        anchors.horizontalCenter: parent.horizontalCenter
        y: 10
        width: Math.min(484, parent.width - 32)
        spacing: 5
        Repeater {
            model: [qsTr("Wallpapers"), qsTr("Transition")]
            delegate: Button {
                id: tab
                required property int index
                required property string modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 36
                text: modelData
                checked: root.transitions === (index === 1)
                onClicked: root.transitions = index === 1
                background: Rectangle {
                    radius: ValoraTheme.radiusSmall
                    color: tab.checked ? ValoraTheme.accentSoft : tab.hovered ? ValoraTheme.surfaceHover : ValoraTheme.surfaceDeep
                    border.width: tab.activeFocus || tab.checked ? 1 : 0
                    border.color: ValoraTheme.accentBorder
                }
                contentItem: Text {
                    text: tab.text
                    color: tab.checked ? ValoraTheme.accent : ValoraTheme.text
                    font.pixelSize: ValoraTheme.typeBody
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }

    Flickable {
        id: scroller
        anchors.fill: parent
        anchors.topMargin: tabs.y + tabs.height
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
        contentWidth: width
        contentHeight: studioColumn.implicitHeight + 32
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: studioColumn
            width: Math.max(1, Math.min(parent.width - 36, 1080))
            anchors.horizontalCenter: parent.horizontalCenter
            y: 16
            spacing: 12

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6
                visible: !root.transitions
                ValoraWallpaperHero {
                    Layout.fillWidth: true
                    Layout.preferredHeight: implicitHeight
                    wallpaperName: root.currentPath.split("/").pop() ?? ""
                    previewSource: root.currentPreviewSource
                    video: root.currentIsVideo
                    onChooseRequested: root.chooseWallpaper()
                    onEditColorsRequested: ValoraSettingsRouter.request("themes", "")
                }

                ValoraSurface {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 58
                    surfaceRadius: 12
                    showSheen: false
                    idleColor: ValoraTheme.surfaceSubtle

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 10
                        spacing: 10

                        ValoraIcon { text: "folder_open"; iconSize: 18; color: ValoraTheme.textMuted }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text { text: qsTr("Wallpaper directory"); color: ValoraTheme.text; font.pixelSize: ValoraTheme.typeMicro; font.weight: Font.DemiBold }
                            Text { Layout.fillWidth: true; text: ValoraWallpapers.effectiveDirectory; color: ValoraTheme.textMuted; font.pixelSize: root.width < 540 ? ValoraTheme.typeTiny : ValoraTheme.typeCaption; elide: Text.ElideMiddle }
                        }

                        ValoraSurface {
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 32
                            surfaceRadius: 9
                            interactive: true
                            showSheen: false
                            hovered: folderButtonMouse.containsMouse
                            ValoraIcon { anchors.centerIn: parent; text: "folder"; iconSize: 15; color: ValoraTheme.text }
                            MouseArea { id: folderButtonMouse; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.chooseDirectory() }
                        }

                        ValoraSurface {
                            Layout.preferredWidth: Math.min(230, studioColumn.width * 0.34)
                            Layout.preferredHeight: 32
                            surfaceRadius: 9
                            interactive: true
                            showSheen: false
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 9
                                anchors.rightMargin: 8
                                Text { Layout.fillWidth: true; text: ValoraWallpapers.effectiveDirectory.split("/").pop() || qsTr("Choose folder"); color: ValoraTheme.text; font.pixelSize: ValoraTheme.typeLabel; elide: Text.ElideMiddle }
                                ValoraIcon { text: "expand_more"; iconSize: 14; color: ValoraTheme.textMuted }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.chooseDirectory() }
                        }
                    }
                }


                Text {
                    text: qsTr("Wallpaper picker")
                    font.pixelSize: ValoraTheme.typeTitle
                    font.weight: Font.DemiBold
                    color: ValoraTheme.text
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: [qsTr("Classic"), qsTr("Grid"), qsTr("Gallery")]
                        delegate: ValoraSurface {
                            id: styleCard
                            required property int index
                            required property string modelData
                            readonly property string styleKey: ["classic", "grid", "gallery"][index]
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.preferredHeight: Math.min(154, Math.max(108, root.width * 0.18))
                            surfaceRadius: ValoraTheme.radiusSmall
                            active: ValoraConfig.wallpaperPickerStyle === styleKey
                            hovered: styleMouse.containsMouse || activeFocus
                            activeFocusOnTab: true
                            Accessible.role: Accessible.RadioButton
                            Accessible.name: modelData
                            Accessible.checked: active
                            function choose(): void { ValoraConfig.wallpaperPickerStyle = styleKey }
                            Keys.onSpacePressed: choose()
                            Keys.onReturnPressed: choose()
                            Accessible.onPressAction: choose()
                            Rectangle {
                                id: sample
                                anchors { fill: parent; margins: 6; bottomMargin: 30 }
                                color: ValoraTheme.surfaceDeep
                                radius: 8
                                clip: true
                                readonly property bool gridMode: styleCard.index === 1
                                readonly property bool classicMode: styleCard.index === 0
                                Repeater {
                                    model: sample.gridMode ? 12 : 5
                                    delegate: Rectangle {
                                        required property int index
                                        id: miniTile
                                        readonly property int distance: Math.abs(index - 2)
                                        readonly property real slotWidth: sample.width / 5
                                        width: sample.gridMode ? sample.width / 4 - 4
                                            : slotWidth * (index === 2 ? 1.52 : 0.94)
                                        height: sample.gridMode ? sample.height / 3 - 4
                                            : sample.height * (0.88 - distance * 0.14)
                                        x: sample.gridMode ? index % 4 * sample.width / 4 + 2
                                            : (index + 0.5) * slotWidth - width / 2
                                        y: sample.gridMode ? Math.floor(index / 4) * sample.height / 3 + 2
                                            : (sample.height - height) / 2
                                        z: sample.gridMode ? 0 : 3 - distance
                                        radius: 3
                                        transform: Shear { xFactor: sample.classicMode ? -0.28 : 0; origin.y: miniTile.height / 2 }
                                        gradient: Gradient {
                                            GradientStop { position: 0; color: styleCard.active ? ValoraTheme.accent : ValoraTheme.textMuted }
                                            GradientStop { position: 1; color: styleCard.active ? ValoraTheme.accentSecondary : ValoraTheme.surfaceBright }
                                        }
                                        opacity: sample.gridMode ? 0.8 : 1 - distance * 0.24
                                    }
                                }
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 8
                                text: styleCard.modelData
                                font.pixelSize: ValoraTheme.typeClock
                                color: ValoraTheme.text
                            }
                            MouseArea {
                                id: styleMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: styleCard.choose()
                            }
                        }
                    }
                }

            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 10
                visible: root.transitions
                // Transition header and Random / Custom set segmented switch
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: qsTr("Transition"); color: ValoraTheme.text; font.pixelSize: ValoraTheme.typeBody; font.weight: Font.DemiBold }
                        Text { text: qsTr("Choose how the next wallpaper is revealed"); color: ValoraTheme.textMuted; font.pixelSize: ValoraTheme.typeLabel }
                    }

                    ValoraSurface {
                        Layout.preferredWidth: 210
                        Layout.preferredHeight: 34
                        surfaceRadius: 17
                        showSheen: false
                        idleColor: ValoraTheme.surfaceSubtle

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 3
                            spacing: 2
                            Repeater {
                                model: [{ id: "random", title: qsTr("Random") }, { id: "custom", title: qsTr("Custom set") }]
                                delegate: ValoraSurface {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    surfaceRadius: 14
                                    active: ValoraConfig.wallpaperTransitionMode === modelData.id
                                    showSheen: false
                                    activeColor: ValoraTheme.accent
                                    activeBorderColor: "transparent"
                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.title
                                        color: parent.active ? ValoraTheme.onAccent : ValoraTheme.textMuted
                                        font.pixelSize: ValoraTheme.typeLabel
                                        font.weight: parent.active ? Font.DemiBold : Font.Normal
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ValoraConfig.wallpaperTransitionMode = modelData.id
                                    }
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    enabled: ValoraConfig.wallpaperTransitionMode === "random"
                        || ["zoom", "lens", "wave", "blinds", "swipe", "paint", "clock", "hex", "ink", "spiral", "curtain", "diamond", "tide", "petals", "prism", "ripple", "shutter", "rain"].includes(ValoraConfig.wallpaperTransitionEffect)
                    opacity: enabled ? 1 : 0.5
                    Text { text: qsTr("Effect strength"); color: ValoraTheme.text; font.pixelSize: ValoraTheme.typeBody }
                    ValoraSlider {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        from: 0
                        to: 1
                        stepSize: 0.01
                        value: ValoraConfig.wallpaperTransitionStrength
                        onMoved: value => ValoraConfig.wallpaperTransitionStrength = value
                    }
                    Text {
                        text: Math.round(ValoraConfig.wallpaperTransitionStrength * 100) + "%"
                        color: ValoraTheme.textMuted
                        font.pixelSize: ValoraTheme.typeClock
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Transition duration")
                        color: ValoraTheme.textMuted
                        font.pixelSize: ValoraTheme.typeLabel
                    }

                    ValoraSlider {
                        Layout.preferredWidth: 190
                        Layout.preferredHeight: 30
                        from: 0
                        to: 3000
                        stepSize: 100
                        value: ValoraConfig.wallpaperTransitionDuration
                        onMoved: value => ValoraConfig.wallpaperTransitionDuration = Math.round(value / 100) * 100
                    }

                    Text {
                        text: qsTr("%1 ms").arg(ValoraConfig.wallpaperTransitionDuration)
                        color: ValoraTheme.text
                        font.pixelSize: ValoraTheme.typeLabel
                    }
                }
                GridLayout {
                    Layout.fillWidth: true
                    columns: studioColumn.width >= 820 ? 4 : studioColumn.width >= 690 ? 3 : studioColumn.width >= 430 ? 2 : 1
                    columnSpacing: 10
                    rowSpacing: 10

                    Repeater {
                        model: root.transitionEffects
                        delegate: ValoraSurface {
                            id: effectCard
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.preferredHeight: 142
                            surfaceRadius: 12
                            showSheen: false
                            clip: true
                            active: ValoraConfig.wallpaperTransitionMode === "custom"
                                && ValoraConfig.wallpaperTransitionEffect === modelData.id
                            activeColor: ValoraTheme.surfaceHover
                            activeBorderColor: ValoraTheme.accentBorder

                            readonly property bool hoveredCard: effectMouse.containsMouse
                            activeFocusOnTab: true
                            Accessible.role: Accessible.RadioButton
                            Accessible.name: modelData.title
                            Accessible.checked: active
                            Accessible.onPressAction: root.selectEffect(modelData.id)
                            Keys.onReturnPressed: root.selectEffect(modelData.id)
                            Keys.onSpacePressed: root.selectEffect(modelData.id)
                            hovered: hoveredCard || activeFocus
                            property real previewProgress: 1

                            Rectangle {
                                anchors.fill: parent
                                gradient: Gradient {
                                    GradientStop { position: 0; color: ValoraTheme.accentSecondary }
                                    GradientStop { position: 1; color: ValoraTheme.surfaceDeep }
                                }
                                radius: ValoraTheme.radiusSmall
                            }

                            ValoraWallpaperTransitionEffect {
                                anchors.fill: parent
                                anchors.margins: 2
                                source: root.transitions ? root.currentPreviewSource : ""
                                effectType: effectCard.modelData.id
                                strength: ValoraConfig.wallpaperTransitionStrength
                                progress: effectCard.hoveredCard ? effectCard.previewProgress
                                    : root.transitions && ValoraMotion.transformMotionEnabled
                                        && ValoraConfig.wallpaperTransitionDuration > 0 && effectCard.modelData.id !== "circle" ? 0.61 : 1
                            }

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                height: 42
                                gradient: Gradient {
                                    GradientStop { position: 0; color: "#00000000" }
                                    GradientStop { position: 1; color: "#dc080a12" }
                                }
                            }

                            ColumnLayout {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.margins: 10
                                spacing: 2
                                Text { text: effectCard.modelData.title; color: "#ffffff"; font.pixelSize: ValoraTheme.typeBody; font.weight: Font.DemiBold }
                                Text { visible: effectCard.modelData.detail !== effectCard.modelData.title; text: effectCard.modelData.detail; color: "#c7c9d2"; font.pixelSize: ValoraTheme.typeCaption }
                            }

                            MouseArea {
                                id: effectMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.selectEffect(effectCard.modelData.id)
                                onEntered: effectCard.previewProgress = ValoraMotion.transformMotionEnabled && ValoraConfig.wallpaperTransitionDuration > 0 ? 0 : 1
                                onExited: effectCard.previewProgress = 1
                            }

                            NumberAnimation on previewProgress {
                                running: root.transitions && effectCard.hoveredCard && ValoraMotion.transformMotionEnabled && ValoraConfig.wallpaperTransitionDuration > 0
                                from: 0
                                to: 1
                                duration: Math.max(150, ValoraConfig.wallpaperTransitionDuration)
                                easing.type: Easing.InOutCubic
                                loops: Animation.Infinite
                            }
                        }
                    }
                }


            }



        }
    }
}
