pragma ComponentBehavior: Bound

import QtQuick

ValoraSurface {
    id: root

    required property var lineData
    property bool current: false
    property bool focusMode: false
    property int lineSize: 10
    property bool seekEnabled: false
    property bool lyricEffectActive: false
    property string lyricEffectMode: "off"
    property color accent: ValoraTheme.accent
    property color focusActive: ValoraTheme.text
    property color focusSecondary: ValoraTheme.textMuted
    property color focusHalo: "transparent"

    signal seekRequested(real time)

    height: lyricText.implicitHeight + (root.focusMode ? 28 : 16)
    surfaceRadius: ValoraTheme.radius
    raised: false
    active: root.current && !root.focusMode
    transparentIdle: true
    showSheen: false
    showInnerRim: false
    showStateRail: root.current && !root.focusMode
    stateRailColor: root.accent
    stateRailOpacity: 1
    stateRailLength: Math.min(root.height - 16, 28)
    idleBorderColor: "transparent"
    activeBorderColor: "transparent"

    // Only the current, playing line instantiates the text-layout probe and
    // decorations. Offscreen ListView delegates stay as cheap static Text.
    Loader {
        anchors.fill: lyricText
        active: root.current && root.lyricEffectActive && root.lyricEffectMode !== "off"
        sourceComponent: lyricEffectComponent
    }

    Component {
        id: lyricEffectComponent

        ValoraMediaLyricEffect {
            anchors.fill: parent
            lineText: lyricText.text
            lyricFont: lyricText.font
            active: root.current && root.lyricEffectActive
            focusMode: root.focusMode
            mode: root.lyricEffectMode
            accent: root.accent
        }
    }

    Text {
        id: lyricText
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: root.focusMode ? 24 : 14
            rightMargin: root.focusMode ? 24 : 14
        }
        textFormat: Text.PlainText
        text: String(root.lineData?.text ?? "")
        color: root.focusMode
            ? (root.current ? root.focusActive : root.focusSecondary)
            : (root.current ? ValoraTheme.text : ValoraTheme.textMuted)
        font.pixelSize: root.focusMode ? 15 : root.lineSize
        font.weight: root.current ? Font.DemiBold : root.focusMode ? Font.Medium : Font.Normal
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
        style: root.focusMode ? Text.Outline : Text.Normal
        styleColor: root.focusMode ? root.focusHalo : "transparent"
        z: 1
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.seekEnabled
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.seekRequested(Number(root.lineData?.time ?? -1))
    }
}
