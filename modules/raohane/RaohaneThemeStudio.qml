import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

Item {
    id: root
    property int activeSection: 0

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 20
            Layout.topMargin: 12
            spacing: 8

            Controls.Button {
                text: qsTr("Material You")
                checkable: true
                checked: root.activeSection === 0
                onClicked: root.activeSection = 0
            }
            Controls.Button {
                text: qsTr("Theme presets")
                checkable: true
                checked: root.activeSection === 1
                onClicked: root.activeSection = 1
            }
            Item { Layout.fillWidth: true }
        }

        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: root.activeSection

            RaohaneMaterialYouEditor {
                Layout.fillWidth: true
                Layout.fillHeight: true
            }

            RaohaneThemeCatalog {
                Layout.fillWidth: true
                Layout.fillHeight: true
            }
        }
    }
}
