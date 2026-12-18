pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property real playbackPosition: 0
    property bool focusMode: false
    property url artUrl: ""
    property color accent: ValoraTheme.accent
    property string title: qsTr("Lyrics")
    property string subtitle: ""
    property bool mediaAvailable: false
    property bool lyricsLoading: false
    property bool lyricsAvailable: false
    property bool instrumental: false
    property string errorText: ""
    property var lines: []
    property bool syncedAvailable: false
    property int syncedIndex: -1
    property bool canSeek: false
    property bool lyricEffectActive: false
    property string lyricEffectMode: "off"
    property color focusActive: ValoraTheme.text
    property color focusSecondary: ValoraTheme.textMuted
    property color focusHalo: "transparent"

    signal backRequested()
    signal refreshRequested()
    signal focusRequested()
    signal closeRequested()
    signal seekRequested(real time)
    signal effectModeRequested()

    function centerCurrentLine(animated: bool): void {
        lyricsViewport.centerCurrentLine(animated)
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        ValoraMediaLyricsHeader {
            Layout.fillWidth: true
            Layout.preferredHeight: root.focusMode ? 0 : implicitHeight
            visible: !root.focusMode

            artUrl: root.artUrl
            accent: root.accent
            title: root.title
            subtitle: root.subtitle
            mediaAvailable: root.mediaAvailable
            lyricsLoading: root.lyricsLoading
            lyricsAvailable: root.lyricsAvailable
            lyricEffectMode: root.lyricEffectMode

            onBackRequested: root.backRequested()
            onRefreshRequested: root.refreshRequested()
            onFocusRequested: root.focusRequested()
            onCloseRequested: root.closeRequested()
            onEffectModeRequested: root.effectModeRequested()
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: root.focusMode ? 0 : 1
            visible: !root.focusMode
            color: ValoraTheme.borderFaint
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ValoraMediaLyricsStatus {
                anchors.fill: parent
                loading: root.lyricsLoading
                instrumental: root.instrumental
                available: root.lyricsAvailable
                errorText: root.errorText
                accent: root.accent
            }

            ValoraMediaLyricsViewport {
                id: lyricsViewport
                anchors.fill: parent
                anchors.topMargin: root.focusMode ? 0 : 7
                anchors.bottomMargin: root.focusMode ? 0 : 7
                visible: !root.lyricsLoading && root.lyricsAvailable && !root.instrumental

                lines: root.lines
                playbackPosition: root.playbackPosition
                focusMode: root.focusMode
                syncedAvailable: root.syncedAvailable
                syncedIndex: root.syncedIndex
                canSeek: root.canSeek
                accent: root.accent
                focusActive: root.focusActive
                focusSecondary: root.focusSecondary
                focusHalo: root.focusHalo
                lyricEffectActive: root.lyricEffectActive
                lyricEffectMode: root.lyricEffectMode
                onSeekRequested: time => root.seekRequested(time)
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        z: 200
        visible: root.focusMode
        acceptedButtons: Qt.RightButton
        onClicked: root.focusRequested()
    }
}
