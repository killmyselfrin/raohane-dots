import QtQuick

Item {
    function goTo(key: string): void {
        if (key === "fish") Qt.callLater(catalog.showFish)
    }

    ValoraThemeCatalog {
        id: catalog
        anchors.fill: parent
        appearanceOnly: true
    }
}
