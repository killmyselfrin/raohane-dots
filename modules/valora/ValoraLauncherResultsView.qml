pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

Flickable {
    id: root

    property var results: []
    property int selectedIndex: -1

    signal selectionHovered(int index)
    signal activateRequested(int index)

    implicitHeight: resultsColumn.implicitHeight
    contentHeight: resultsColumn.height
    contentWidth: width
    clip: true
    flickableDirection: Flickable.VerticalFlick
    boundsBehavior: Flickable.StopAtBounds

    function reveal(index: int): void {
        const row = rows.itemAt(index);
        if (!row || height <= 0)
            return;
        const top = row.mapToItem(contentItem, 0, 0).y;
        const bottom = top + row.height;
        if (top < contentY || row.height > height)
            contentY = Math.max(0, Math.min(top, contentHeight - height));
        else if (bottom > contentY + height)
            contentY = Math.max(0, Math.min(bottom - height, contentHeight - height));
    }

    function revealSelected(): void {
        reveal(selectedIndex)
    }

    onHeightChanged: Qt.callLater(root.revealSelected)
    onResultsChanged: contentY = 0

    ColumnLayout {
        id: resultsColumn
        width: root.width
        spacing: ValoraTheme.spacingSmall - 1

        Repeater {
            id: rows
            model: root.results

            delegate: ResultRow {
                required property var modelData
                required property int index

                Layout.fillWidth: true
                resultData: modelData
                rowIndex: index
                selected: index === root.selectedIndex
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 100
            visible: root.results.length === 0

            Column {
                anchors.centerIn: parent
                spacing: ValoraTheme.spacingSmall

                ValoraSurface {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 40
                    height: 40
                    surfaceRadius: ValoraTheme.radiusLarge
                    raised: false
                    showSheen: false
                    showInnerRim: false
                    idleColor: ValoraTheme.surfaceSubtle
                    idleBorderColor: ValoraTheme.borderFaint

                    ValoraIcon {
                        anchors.centerIn: parent
                        text: "search_off"
                        iconSize: 20
                        color: ValoraTheme.textFaint
                    }
                }

                Text {
                    font.family: ValoraTheme.interfaceFont
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("No results")
                    color: ValoraTheme.text
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }

                Text {
                    font.family: ValoraTheme.interfaceFont
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("/ actions    > commands    = math    : clipboard")
                    color: ValoraTheme.textFaint
                    font.pixelSize: 8
                }
            }
        }
    }

    component ResultRow: ValoraSurface {
        id: row

        required property var resultData
        required property int rowIndex
        property bool revealed: false
        Component.onCompleted: Qt.callLater(() => row.revealed = true)
        opacity: revealed || !ValoraMotion.panelMotionEnabled ? 1 : 0
        Behavior on opacity {
            enabled: ValoraMotion.panelMotionEnabled
            SequentialAnimation {
                PauseAnimation { duration: Math.min(5, row.rowIndex) * 18 }
                NumberAnimation { duration: ValoraMotion.shortDuration; easing.type: Easing.OutQuad }
            }
        }
        property bool selected: false

        Layout.preferredHeight: 48
        activeColor: ValoraTheme.accent
        surfaceRadius: ValoraTheme.radiusLarge
        active: selected
        hovered: resultMouse.containsMouse || activeFocus
        pressed: resultMouse.pressed
        interactive: true
        transparentIdle: !selected && !hovered
        showSheen: false
        showInnerRim: selected
        hoverScale: 1
        pressedScale: 1
        activeFocusOnTab: true
        showStateRail: false
        stateRailWidth: 3
        stateRailLength: 24
        stateRailOpacity: 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: ValoraTheme.spacing + 2
            anchors.rightMargin: ValoraTheme.panelPadding
            spacing: ValoraTheme.spacing + 1

            ValoraSurface {
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                surfaceRadius: ValoraTheme.radius
                active: row.selected
                showSheen: false
                showInnerRim: false

                Loader {
                    anchors.centerIn: parent
                    width: 28
                    height: 28
                    sourceComponent: {
                        if (row.resultData?.iconType === "system")
                            return systemIcon;
                        if (row.resultData?.iconType === "material")
                            return materialIcon;
                        if (row.resultData?.iconType === "text")
                            return textIcon;
                        return fallbackIcon;
                    }
                }

                Component {
                    id: systemIcon
                    ValoraAdaptiveIcon {
                        anchors.centerIn: parent
                        iconSource: String(row.resultData?.iconName ?? "")
                        iconSize: 25
                        fallbackColor: row.selected ? ValoraTheme.accent : ValoraTheme.textMuted
                    }
                }

                Component {
                    id: materialIcon
                    ValoraIcon {
                        anchors.centerIn: parent
                        text: String(row.resultData?.iconName ?? "apps")
                        iconSize: 18
                        fill: row.selected ? 1 : 0
                        symbolWeight: row.selected ? 540 : 430
                        color: row.selected ? ValoraTheme.accent : ValoraTheme.textMuted
                    }
                }

                Component {
                    id: textIcon
                    Text {
                        font.family: ValoraTheme.interfaceFont
                        anchors.centerIn: parent
                        text: String(row.resultData?.iconName ?? "")
                        color: row.selected ? ValoraTheme.accent : ValoraTheme.text
                        font.pixelSize: 15
                    }
                }

                Component {
                    id: fallbackIcon
                    ValoraIcon {
                        anchors.centerIn: parent
                        text: "apps"
                        iconSize: 17
                        color: ValoraTheme.textMuted
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.max(1, ValoraTheme.spacingTiny - 2)

                Text {
                    font.family: ValoraTheme.interfaceFont
                    Layout.fillWidth: true
                    text: String(row.resultData?.name ?? "")
                    color: row.selected ? ValoraTheme.onAccent : ValoraTheme.text
                    font.pixelSize: 13
                    font.weight: row.selected ? Font.DemiBold : Font.Medium
                    elide: Text.ElideRight
                }

                Text {
                    font.family: ValoraTheme.interfaceFont
                    Layout.fillWidth: true
                    text: String(row.resultData?.comment || row.resultData?.type || "")
                    color: row.selected ? ValoraTheme.onAccent : ValoraTheme.textMuted
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }
            }

            Text {
                font.family: ValoraTheme.interfaceFont
                text: String(row.resultData?.verb ?? "")
                color: row.selected ? ValoraTheme.onAccent : ValoraTheme.textFaint
                font.pixelSize: 11
                font.weight: Font.DemiBold
                font.letterSpacing: 0.4
            }
        }

        MouseArea {
            id: resultMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: row.forceActiveFocus()
            onEntered: root.selectionHovered(row.rowIndex)
            onClicked: root.activateRequested(row.rowIndex)
        }

        onActiveFocusChanged: if (activeFocus)
                                  root.reveal(rowIndex)

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                root.activateRequested(row.rowIndex);
                event.accepted = true;
            }
        }
    }
}
