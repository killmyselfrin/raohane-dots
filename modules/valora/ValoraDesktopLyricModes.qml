pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.modules.valora.config

RowLayout {
    id: root
    spacing: 5
    readonly property var options: [
        { key: "flow", icon: "view_stream", title: qsTr("Flow"),
          detail: qsTr("Scroll with the song. Click a line to jump to it.") },
        { key: "focus", icon: "center_focus_strong", title: qsTr("Focus"),
          detail: qsTr("Show one large line at a time.") },
        { key: "karaoke", icon: "mic", title: qsTr("Karaoke"),
          detail: qsTr("Highlight words using their timestamps or estimate them from the line duration.") }
    ]
    readonly property var selected: options.find(option => option.key === ValoraConfig.widgetLyricMode) ?? options[0]
    readonly property string currentTitle: selected.title
    readonly property string description: selected.detail

    Repeater {
        model: root.options
        delegate: ValoraIconButton {
            required property var modelData
            icon: modelData.icon
            buttonSize: 28
            emphasized: ValoraConfig.widgetLyricMode === modelData.key
            Accessible.role: Accessible.RadioButton
            Accessible.name: modelData.title
            Accessible.description: modelData.detail
            Accessible.checked: emphasized
            Accessible.onPressAction: clicked()
            ToolTip.visible: hovered
            ToolTip.delay: 450
            ToolTip.text: modelData.title
            onClicked: ValoraConfig.widgetLyricMode = modelData.key
        }
    }
}
