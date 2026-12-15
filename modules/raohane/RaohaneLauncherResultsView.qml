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
        spacing: RaohaneTheme.spacingSmall - 1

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
                spacing: RaohaneTheme.spacingSmall

                RaohaneSurface {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 40
                    height: 40
                    surfaceRadius: RaohaneTheme.radiusLarge
                    raised: false
                    showSheen: false
                    showInnerRim: false
                    idleColor: RaohaneTheme.surfaceSubtle
                    idleBorderColor: RaohaneTheme.borderFaint

                    RaohaneIcon {
                        anchors.centerIn: parent
                        text: "search_off"
                        iconSize: 20
                        color: RaohaneTheme.textFaint
                    }
                }

                Text {
                    font.family: RaohaneTheme.interfaceFont
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("No results")
                    color: RaohaneTheme.text
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }

                Text {
                    font.family: RaohaneTheme.interfaceFont
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("/ actions    > commands    = math    : clipboard")
                    color: RaohaneTheme.textFaint
                    font.pixelSize: 8
                }
            }
        }
    }

    component ResultRow: RaohaneSurface {
        id: row

        required property var resultData
        required property int rowIndex
        property bool selected: false

        Layout.preferredHeight: 48
        activeColor: RaohaneTheme.accent
        surfaceRadius: RaohaneTheme.radiusLarge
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
            anchors.leftMargin: RaohaneTheme.spacing + 2
            anchors.rightMargin: RaohaneTheme.panelPadding
            spacing: RaohaneTheme.spacing + 1

            RaohaneSurface {
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                surfaceRadius: RaohaneTheme.radius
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
                    RaohaneAdaptiveIcon {
                        anchors.centerIn: parent
                        iconSource: String(row.resultData?.iconName ?? "")
                        iconSize: 25
                        fallbackColor: row.selected ? RaohaneTheme.accent : RaohaneTheme.textMuted
                    }
                }

                Component {
                    id: materialIcon
                    RaohaneIcon {
                        anchors.centerIn: parent
                        text: String(row.resultData?.iconName ?? "apps")
                        iconSize: 18
                        fill: row.selected ? 1 : 0
                        symbolWeight: row.selected ? 540 : 430
                        color: row.selected ? RaohaneTheme.accent : RaohaneTheme.textMuted
                    }
                }

                Component {
                    id: textIcon
                    Text {
                        font.family: RaohaneTheme.interfaceFont
                        anchors.centerIn: parent
                        text: String(row.resultData?.iconName ?? "")
                        color: row.selected ? RaohaneTheme.accent : RaohaneTheme.text
                        font.pixelSize: 15
                    }
                }

                Component {
                    id: fallbackIcon
                    RaohaneIcon {
                        anchors.centerIn: parent
                        text: "apps"
                        iconSize: 17
                        color: RaohaneTheme.textMuted
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.max(1, RaohaneTheme.spacingTiny - 2)

                Text {
                    font.family: RaohaneTheme.interfaceFont
                    Layout.fillWidth: true
                    text: String(row.resultData?.name ?? "")
                    color: row.selected ? RaohaneTheme.onAccent : RaohaneTheme.text
                    font.pixelSize: 13
                    font.weight: row.selected ? Font.DemiBold : Font.Medium
                    elide: Text.ElideRight
                }

                Text {
                    font.family: RaohaneTheme.interfaceFont
                    Layout.fillWidth: true
                    text: String(row.resultData?.comment || row.resultData?.type || "")
                    color: row.selected ? RaohaneTheme.onAccent : RaohaneTheme.textMuted
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }
            }

            Text {
                font.family: RaohaneTheme.interfaceFont
                text: String(row.resultData?.verb ?? "")
                color: row.selected ? RaohaneTheme.onAccent : RaohaneTheme.textFaint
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
