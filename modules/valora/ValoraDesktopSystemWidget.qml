pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import qs.modules.valora.services

// The desktop status deck is read-only; live values belong to the existing
// network, audio and system-info services, not another polling process.
ValoraSurface {
    id: root

    property bool compact: false

    implicitHeight: root.compact ? 122 : 142
    surfaceRadius: ValoraTheme.radiusHero
    raised: true
    showSheen: true
    showInnerRim: true
    idleColor: ValoraTheme.surfaceRaised
    idleBorderColor: ValoraTheme.borderFaint
    clip: true

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.compact ? 11 : 14
        spacing: ValoraTheme.spacingSmall

        RowLayout {
            Layout.fillWidth: true
            spacing: 7

            ValoraIcon {
                text: "monitor_heart"
                iconSize: 14
                color: ValoraTheme.accent
            }

            Text {
                font.family: ValoraTheme.interfaceFont
                text: qsTr("SYSTEM")
                color: ValoraTheme.textMuted
                font.pixelSize: 10
                font.weight: Font.DemiBold
                font.letterSpacing: 1.1
            }

            Item { Layout.fillWidth: true }

            Text {
                font.family: ValoraTheme.interfaceFont
                Layout.maximumWidth: root.compact ? 100 : 145
                text: ValoraSystemInfo.hostname
                color: ValoraTheme.textFaint
                font.pixelSize: 9
                elide: Text.ElideRight
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: ValoraTheme.spacingSmall

            StatusTile {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                icon: ValoraNetwork.materialSymbol
                label: qsTr("Network")
                value: ValoraNetwork.networkName
                    || (ValoraNetwork.ethernet ? qsTr("Ethernet") : qsTr("Offline"))
                statusActive: ValoraNetwork.wifiConnected || ValoraNetwork.ethernet
            }

            StatusTile {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                icon: ValoraAudio.muted ? "volume_off" : "volume_up"
                label: qsTr("Audio")
                value: ValoraAudio.muted
                    ? qsTr("Muted") : Math.round(ValoraAudio.volume * 100) + "%"
                statusActive: !ValoraAudio.muted
            }
        }
    }

    component StatusTile: ValoraSurface {
        id: tile

        required property string icon
        required property string label
        required property string value
        required property bool statusActive

        Layout.fillHeight: true
        surfaceRadius: ValoraTheme.radiusLarge
        raised: false
        showSheen: false
        showInnerRim: true
        idleColor: ValoraTheme.surfaceSubtle
        idleBorderColor: ValoraTheme.borderFaint

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 3

            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                ValoraIcon {
                    text: tile.icon
                    iconSize: 14
                    fill: tile.statusActive ? 1 : 0
                    color: tile.statusActive ? ValoraTheme.accent : ValoraTheme.textFaint
                }

                Text {
                    font.family: ValoraTheme.interfaceFont
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: tile.label
                    color: ValoraTheme.textFaint
                    font.pixelSize: 9
                    elide: Text.ElideRight
                }
            }

            Item { Layout.fillHeight: true }

            Text {
                font.family: ValoraTheme.interfaceFont
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: tile.value
                color: ValoraTheme.text
                font.pixelSize: 11
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
        }
    }
}
