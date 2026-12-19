import QtQuick

Item {
    function goTo(key: string): void {
        if (key === "fish" || key === "cursor") Qt.callLater(() => catalog.showIntegration(key))
    }

    ValoraThemeCatalog {
        id: catalog
        anchors.fill: parent
        appearanceOnly: true
    }
}
