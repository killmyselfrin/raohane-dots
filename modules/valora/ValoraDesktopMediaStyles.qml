pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import qs.modules.valora.services

// Interactive Minimal and Aurora MPRIS cards. Both reuse the existing
// ValoraMedia singleton; no duplicate players, probes, polling or processes.
ValoraSurface {
    id: root

    property bool compact: false
    property string faceStyle: "minimal"

    readonly property bool tight: width < 375
    readonly property bool aurora: faceStyle === "aurora"
    readonly property bool miniLyrics: root.hasMedia && ValoraLyrics.syncedAvailable
    readonly property bool hasMedia: ValoraMedia.available
    readonly property string artwork: hasMedia ? String(ValoraMedia.artUrl ?? "") : ""

    implicitHeight: compact ? 146 : 164
    surfaceRadius: aurora ? 20 : 12
    raised: aurora
    showSheen: aurora
    idleColor: aurora ? ValoraTheme.surfaceRaised : ValoraTheme.surfaceDeep
    idleBorderColor: aurora ? ValoraTheme.accentBorder : ValoraTheme.borderFaint
    clip: true

    Rectangle {
        anchors.fill: parent
        visible: root.aurora
        radius: root.surfaceRadius
        color: ValoraTheme.accentSoft
        opacity: 0.28
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: root.compact ? 12 : 16
        spacing: root.compact ? 9 : 13

        Rectangle {
            Layout.preferredWidth: root.aurora ? Math.min(root.width * 0.26, root.compact ? 80 : 100) : 4
            Layout.fillHeight: true
            radius: root.aurora ? 12 : 2
            color: root.aurora ? ValoraTheme.surfaceDeep : ValoraTheme.accent
            border.width: root.aurora ? 1 : 0
            border.color: ValoraTheme.accentBorder
            clip: true

            Image {
                id: coverImage
                anchors.fill: parent
                visible: root.aurora && root.hasMedia && status === Image.Ready
                source: root.aurora && root.visible && root.hasMedia ? root.artwork : ""
                asynchronous: true
                sourceSize.width: 200
                sourceSize.height: 200
                fillMode: Image.PreserveAspectCrop
            }

            ValoraIcon {
                visible: root.aurora && !coverImage.visible
                anchors.centerIn: parent
                text: root.hasMedia ? "album" : "music_note"
                iconSize: 34
                color: ValoraTheme.accent
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: 0
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                ValoraIcon {
                    text: "graphic_eq"
                    color: ValoraTheme.accent
                    iconSize: 14
                }

                Text {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    elide: Text.ElideRight
                    text: root.aurora && !root.tight ? qsTr("AURORA / NOW PLAYING") : qsTr("NOW PLAYING")
                    color: ValoraTheme.textMuted
                    font.pixelSize: 9
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1
                }

                Item { Layout.fillWidth: true }

                Text {
                    visible: !root.tight
                    textFormat: Text.PlainText
                    text: root.hasMedia ? (ValoraMedia.playerName || qsTr("Player")) : qsTr("No media")
                    color: ValoraTheme.textFaint
                    font.pixelSize: 8
                    elide: Text.ElideRight
                    Layout.maximumWidth: 95
                }
            }

            Item { Layout.fillHeight: true }

            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                textFormat: Text.PlainText
                text: root.hasMedia ? (ValoraMedia.title || qsTr("Unknown track")) : qsTr("Ready for your music")
                color: ValoraTheme.text
                font.pixelSize: root.aurora ? (root.compact ? 13 : 16) : 15
                font.weight: Font.DemiBold
                maximumLineCount: root.miniLyrics ? 1 : 2
                wrapMode: Text.WordWrap
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                textFormat: Text.PlainText
                text: root.hasMedia ? (ValoraMedia.artist || ValoraMedia.album || qsTr("Unknown artist"))
                    : qsTr("Start playback in any MPRIS player")
                color: root.aurora ? ValoraTheme.accent : ValoraTheme.textMuted
                font.pixelSize: 10
                elide: Text.ElideRight
            }

            Loader {
                Layout.fillWidth: true
                Layout.preferredHeight: 18
                active: root.miniLyrics && root.visible
                visible: active
                sourceComponent: ValoraDesktopLyrics { singleLine: true }
            }
            Item { Layout.fillHeight: true }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 4
                radius: 2
                color: ValoraTheme.borderFaint

                Rectangle {
                    width: parent.width * (root.hasMedia ? ValoraMedia.progress : 0)
                    height: parent.height
                    radius: 2
                    color: ValoraTheme.accent
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: root.tight ? 3 : 7

                Text {
                    text: root.hasMedia ? ValoraMedia.formatTime(ValoraMedia.position) : "0:00"
                    font.pixelSize: 9
                    color: ValoraTheme.textFaint
                }

                Item { Layout.fillWidth: true }

                MediaAction {
                    glyph: "skip_previous"
                    canUse: root.hasMedia && ValoraMedia.canGoPrevious
                    onTriggered: ValoraMedia.previous()
                }
                MediaAction {
                    glyph: ValoraMedia.isPlaying ? "pause" : "play_arrow"
                    canUse: root.hasMedia && ValoraMedia.canTogglePlaying
                    highlighted: true
                    onTriggered: ValoraMedia.togglePlaying()
                }
                MediaAction {
                    glyph: "skip_next"
                    canUse: root.hasMedia && ValoraMedia.canGoNext
                    onTriggered: ValoraMedia.next()
                }

                Item { Layout.fillWidth: true }

                Text {
                    visible: parent.width >= 170
                    text: root.hasMedia ? ValoraMedia.formatTime(ValoraMedia.length) : "0:00"
                    font.pixelSize: 9
                    color: ValoraTheme.textFaint
                }
            }
        }
    }

    component MediaAction: Rectangle {
        id: control
        required property string glyph
        property bool canUse: false
        property bool highlighted: false
        signal triggered()

        Layout.preferredWidth: highlighted ? 29 : 25
        Layout.preferredHeight: highlighted ? 29 : 25
        radius: 9
        opacity: canUse ? 1 : 0.4
        color: highlighted ? ValoraTheme.accentSoft : "transparent"
        border.width: highlighted ? 1 : 0
        border.color: ValoraTheme.accentBorder

        ValoraIcon {
            anchors.centerIn: parent
            text: control.glyph
            iconSize: control.highlighted ? 19 : 17
            color: ValoraTheme.accent
        }

        MouseArea {
            anchors.fill: parent
            enabled: control.canUse && !ValoraState.desktopWidgetEditMode
            cursorShape: Qt.PointingHandCursor
            onClicked: control.triggered()
        }
    }
}
