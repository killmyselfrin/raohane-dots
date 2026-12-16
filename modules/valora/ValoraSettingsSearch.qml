pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    property string query: ""
    property int currentIndex: 0
    property real maximumResultsHeight: 340
    readonly property bool active: searchInput.activeFocus || root.query.length > 0
    readonly property var entries: ValoraSettingsPageRegistry.searchEntries()
    readonly property var filteredEntries: root.filtered(root.query)

    implicitWidth: 300
    implicitHeight: 32
    z: 100

    function filtered(value: string): var {
        return ValoraSettingsPageRegistry.rankedSearch(root.entries, value)
    }

    function selectResult(index: int): void {
        root.currentIndex = Math.max(0, Math.min(root.filteredEntries.length - 1, index))
        if (root.filteredEntries.length > 0)
            resultsList.positionViewAtIndex(root.currentIndex, ListView.Contain)
    }

    onFilteredEntriesChanged: {
        root.currentIndex = 0
        Qt.callLater(() => resultsList.positionViewAtBeginning())
    }

    function focusSearch(): void {
        searchInput.forceActiveFocus()
        searchInput.selectAll()
    }

    function clear(): void {
        root.query = ""
        root.currentIndex = 0
        searchInput.text = ""
    }

    function activate(index: int): void {
        if (root.filteredEntries.length === 0)
            return
        const safeIndex = Math.max(0, Math.min(root.filteredEntries.length - 1, index))
        const entry = root.filteredEntries[safeIndex]
        ValoraSettingsRouter.requestSearch(entry.section, entry.key)
        root.clear()
    }

    ValoraSurface {
        id: searchBox
        anchors.fill: parent
        surfaceRadius: ValoraTheme.radiusSmall
        raised: false
        active: searchInput.activeFocus
        hovered: searchHover.containsMouse
        showSheen: false
        showInnerRim: false
        idleColor: ValoraTheme.surfaceSubtle
        hoverColor: ValoraTheme.surfaceHover
        idleBorderColor: ValoraTheme.borderFaint
        hoverBorderColor: ValoraTheme.borderStrong
        activeBorderColor: ValoraTheme.accentBorder

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 11
            anchors.rightMargin: 8
            spacing: 8

            ValoraIcon {
                text: "search"
                iconSize: 14
                fill: searchInput.activeFocus ? 1 : 0
                color: searchInput.activeFocus ? ValoraTheme.accent : ValoraTheme.textMuted
                Behavior on color { ColorAnimation { duration: ValoraMotion.micro } }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                TextInput {
                    id: searchInput
                    anchors.fill: parent
                    verticalAlignment: TextInput.AlignVCenter
                    color: ValoraTheme.text
                    selectionColor: ValoraTheme.accentSoft
                    selectedTextColor: ValoraTheme.text
                    font.pixelSize: 10
                    clip: true
                    activeFocusOnTab: true
                    Accessible.name: qsTr("Search settings")
                    text: root.query

                    onTextChanged: {
                        if (root.query !== text)
                            root.query = text
                        root.currentIndex = 0
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Down && root.filteredEntries.length > 0) {
                            root.selectResult(root.currentIndex + 1)
                            event.accepted = true
                        } else if (event.key === Qt.Key_Up && root.filteredEntries.length > 0) {
                            root.selectResult(root.currentIndex - 1)
                            event.accepted = true
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            root.activate(root.currentIndex)
                            event.accepted = true
                        } else if (event.key === Qt.Key_Escape) {
                            root.clear()
                            focus = false
                            event.accepted = true
                        }
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.query.length === 0 && !searchInput.activeFocus
                    text: qsTr("Search settings")
                    color: ValoraTheme.textFaint
                    font.pixelSize: 9
                }
            }

            ValoraSurface {
                visible: root.query.length === 0
                Layout.preferredWidth: 40
                Layout.preferredHeight: 20
                surfaceRadius: ValoraTheme.radiusSmall
                raised: false
                showSheen: false
                showInnerRim: false
                idleColor: ValoraTheme.surfaceDeep
                idleBorderColor: "transparent"
                Text {
                    anchors.centerIn: parent
                    text: "Ctrl F"
                    color: ValoraTheme.textFaint
                    font.pixelSize: 8
                    font.weight: Font.Medium
                }
            }

            ValoraIconButton {
                visible: root.query.length > 0
                buttonSize: 26
                iconSize: 14
                icon: "close"
                onClicked: { root.clear(); searchInput.forceActiveFocus() }
            }
        }

        MouseArea {
            id: searchHover
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            hoverEnabled: true
        }
    }

    ValoraSurface {
        id: resultsPanel
        visible: root.query.length > 0
        anchors {
            top: searchBox.bottom
            topMargin: 7
            left: parent.left
            right: parent.right
        }
        height: Math.max(0, Math.min(root.maximumResultsHeight, root.filteredEntries.length > 0 ? resultsList.contentHeight + 14 : 50))
        surfaceRadius: ValoraTheme.radius
        raised: true
        showSheen: false
        showInnerRim: false
        idleColor: ValoraTheme.surfaceRaised
        border.color: ValoraTheme.borderFaint
        clip: true
        z: 101
        opacity: root.query.length > 0 ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: ValoraMotion.micro
                easing.type: ValoraMotion.easeStandard
            }
        }

        Text {
            visible: root.filteredEntries.length === 0
            anchors.centerIn: parent
            text: qsTr("No matching setting")
            color: ValoraTheme.textMuted
            font.pixelSize: 10
        }

        ListView {
            id: resultsList
            visible: root.filteredEntries.length > 0
            anchors.fill: parent
            anchors.margins: 7
            model: root.filteredEntries
            spacing: 3
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            currentIndex: root.currentIndex
            keyNavigationEnabled: false

            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            delegate: FocusScope {
                id: resultRow
                required property var modelData
                required property int index
                width: resultsList.width
                height: 38
                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: modelData.label + ", " + modelData.detail
                Accessible.onPressAction: root.activate(resultRow.index)
                onActiveFocusChanged: { if (activeFocus) root.selectResult(index) }

                ValoraSurface {
                    anchors.fill: parent
                    surfaceRadius: ValoraTheme.radiusSmall
                    raised: false
                    active: resultRow.index === root.currentIndex || resultRow.activeFocus
                    hovered: resultMouse.containsMouse
                    pressed: resultMouse.pressed
                    showSheen: false

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 9
                        anchors.rightMargin: 9
                        spacing: 9

                        ValoraIcon {
                            text: resultRow.modelData.icon ?? "tune"
                            iconSize: 14
                            fill: resultRow.index === root.currentIndex ? 1 : 0
                            color: resultRow.index === root.currentIndex ? ValoraTheme.accent : ValoraTheme.textMuted
                        }

                        Text {
                            Layout.fillWidth: true
                            text: resultRow.modelData.label
                            color: ValoraTheme.text
                            font.pixelSize: 9
                            font.weight: resultRow.index === root.currentIndex ? Font.DemiBold : Font.Medium
                            elide: Text.ElideRight
                        }

                        Text {
                            text: resultRow.modelData.detail
                            color: ValoraTheme.textFaint
                            font.pixelSize: 8
                        }

                        ValoraIcon {
                            text: "arrow_forward"
                            iconSize: 14
                            color: resultRow.index === root.currentIndex ? ValoraTheme.accent : ValoraTheme.textFaint
                            opacity: resultRow.index === root.currentIndex || resultMouse.containsMouse ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: ValoraMotion.micro } }
                        }
                    }
                }

                MouseArea {
                    id: resultMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.selectResult(resultRow.index)
                    onPressed: resultRow.forceActiveFocus()
                    onClicked: root.activate(resultRow.index)
                }

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                        root.activate(resultRow.index)
                        event.accepted = true
                    }
                }
            }
        }
    }
}
