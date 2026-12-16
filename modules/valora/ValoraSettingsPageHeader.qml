pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property var pageInfo: null
    property var displayedPageInfo: null
    property bool compact: false
    property int direction: 1

    implicitHeight: 56

    function syncImmediately(): void {
        headerSwap.stop()
        root.displayedPageInfo = root.pageInfo
        headerContent.opacity = 1
        headerTranslate.x = 0
    }

    onPageInfoChanged: {
        if (!root.displayedPageInfo || !ValoraMotion.enabled) {
            root.syncImmediately()
            return
        }
        headerSwap.restart()
    }

    Component.onCompleted: root.syncImmediately()

    Item {
        id: headerContent
        anchors.fill: parent
        opacity: 1

        transform: Translate {
            id: headerTranslate
            x: 0
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: ValoraTheme.panelPadding + 2
            anchors.rightMargin: ValoraTheme.panelPadding + 2
            spacing: ValoraTheme.spacing

            ValoraSurface {
                Layout.preferredWidth: 26
                Layout.preferredHeight: 26
                surfaceRadius: ValoraTheme.radiusLarge
                active: false
                raised: false
                transparentIdle: true
                showSheen: false
                showInnerRim: false
                idleBorderColor: "transparent"

                ValoraIcon {
                    anchors.centerIn: parent
                    text: root.displayedPageInfo?.icon ?? "settings"
                    iconSize: 16
                    fill: 1
                    symbolWeight: 550
                    grade: 30
                    color: ValoraTheme.accent
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: ValoraTheme.spacingTiny / 3

                Text {
                    font.family: ValoraTheme.interfaceFont
                    Layout.fillWidth: true
                    text: root.displayedPageInfo?.name ?? qsTr("Settings")
                    color: ValoraTheme.text
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    font.family: ValoraTheme.interfaceFont
                    Layout.fillWidth: true
                    text: root.displayedPageInfo?.subtitle ?? ""
                    color: ValoraTheme.textMuted
                    font.pixelSize: 8
                    elide: Text.ElideRight
                }
            }

            Item {
                Layout.preferredWidth: root.compact ? 36 : 360
                Layout.fillHeight: true
            }
        }
    }


    Rectangle {
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        height: 1
        color: ValoraTheme.borderFaint
    }

    SequentialAnimation {
        id: headerSwap

        ParallelAnimation {
            NumberAnimation {
                target: headerContent
                property: "opacity"
                to: 0
                duration: ValoraMotion.micro
                easing.type: ValoraMotion.easeExit
            }
            NumberAnimation {
                target: headerTranslate
                property: "x"
                to: ValoraMotion.transformMotionEnabled ? -root.direction * 5 : 0
                duration: ValoraMotion.micro
                easing.type: ValoraMotion.easeExit
            }
        }

        ScriptAction {
            script: {
                root.displayedPageInfo = root.pageInfo
                headerTranslate.x = ValoraMotion.transformMotionEnabled ? root.direction * 7 : 0
            }
        }

        ParallelAnimation {
            NumberAnimation {
                target: headerContent
                property: "opacity"
                to: 1
                duration: ValoraMotion.standard
                easing.type: ValoraMotion.easeStandard
            }
            NumberAnimation {
                target: headerTranslate
                property: "x"
                to: 0
                duration: ValoraMotion.standard
                easing.type: ValoraMotion.easeEmphasized
            }
        }
    }


}
