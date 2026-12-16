pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import qs.modules.raohane.config
import qs.modules.raohane.services

// Shared renderer for horizontal and vertical registered bar modules. Geometry
// stays in the host bars; this component owns orientation-specific presentation
// and native service interaction for each stable module id.
Item {
    id: root

    required property string moduleId
    property string orientation: "horizontal"
    property var screen: null
    property var parentWindow: null
    property bool hostActive: true
    property bool showDate: RaohaneConfig.barShowDate
    property string densityMode: "full"
    property bool compactClock: false
    property bool compactWorkspaces: false
    property bool minimalWorkspaces: false
    property bool canShow: true
    property string groupStyle: RaohaneConfig.barGroupStyle
    property bool showBackground: RaohaneConfig.barShowBackground
    property var primaryAction: null
    property var transientAction: null

    readonly property bool mosaic: !root.vertical && RaohaneConfig.barStylePreset === "mosaic"
    readonly property bool showReadout: root.mosaic && root.densityMode === "full"
        && (root.screen?.width ?? 0) >= 1180
    readonly property bool vertical: orientation === "vertical"
    readonly property bool known: RaohaneBarModuleRegistry.supports(moduleId, orientation)
    readonly property bool chromaticBackground: !root.vertical
        && root.showBackground && RaohaneConfig.barChromaticFlow
    readonly property bool individualSurface: root.showBackground
        // Context owns its interactive background and privacy/event state.
        // A second module surface behind it looks like nested pills.
        && root.moduleId !== "separator" && root.moduleId !== "context"
        && (root.groupStyle === "separated" || root.groupStyle === "segmented")
    readonly property int individualPadding: root.individualSurface
        ? (root.groupStyle === "segmented" ? 2 : 4)
        : 0
    // Read only implicit geometry from the loaded component. Reading item.width
    // here while the Loader is sized by this host creates a circular dependency
    // that can leave the Loader at 0x0 even though the surrounding bar island is
    // visible. The fallback keeps first-frame geometry stable until loading ends.
    readonly property real loadedWidth: Number(contentLoader.item?.implicitWidth ?? 0)
    readonly property real loadedHeight: Number(contentLoader.item?.implicitHeight ?? 0)

    function fallbackWidth(id: string): real {
        if (root.vertical)
            return 36
        switch (id) {
        case "launcher": return 30
        case "workspaces": return root.compactWorkspaces ? 85
            : Math.max(28, Math.min(260, RaohaneConfig.overviewWorkspaceCount * 23 + 4))
        case "context": return root.densityMode === "icon" ? 42
            : root.densityMode === "compact" ? 154 : 188
        case "tray": return 0
        case "system": return 54
        case "clock": return root.compactClock || !root.showDate ? 48 : 98
        case "control": return 30
        case "separator": return 1
        default: return 0
        }
    }

    function fallbackHeight(id: string): real {
        if (root.vertical)
            return id === "separator" ? 1 : 36
        switch (id) {
        case "context": return 38
        case "separator": return 15
        case "workspaces": return 28
        default: return 30
        }
    }

    implicitWidth: Math.max(root.loadedWidth, root.fallbackWidth(root.moduleId)) + root.individualPadding * 2
    implicitHeight: Math.max(root.loadedHeight, root.fallbackHeight(root.moduleId)) + root.individualPadding * 2
    width: implicitWidth
    height: implicitHeight
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: !root.vertical && RaohaneConfig.barStylePreset === "mosaic" ? 40 : implicitHeight
    // Item.visible inherits the host visibility. Reading it back here can
    // permanently hide a loaded module after the bar has been hidden.
    visible: root.canShow && root.known
        && contentLoader.status !== Loader.Error
        && (moduleId !== "bluetooth" || RaohaneBluetooth.available)
        && (moduleId !== "tray" || loadedWidth > 0)

    function requestPrimary(surfaceId: string): void {
        if (typeof root.primaryAction === "function") {
            root.primaryAction(surfaceId)
            return
        }
        RaohaneState.togglePrimary(surfaceId)
    }

    function requestRadioPanel(mode: string): void {
        // Layer-shell already reserves the normal bar area. Only compensate
        // for its thickness in modes where the bar does not reserve space.
        const host = root.parentWindow
        const inset = host && host.exclusiveZone <= 0
            ? Math.round(root.vertical ? host.width : host.height) : 0
        RaohaneState.showRadioPicker(mode, root.screen?.name ?? "", inset)
    }

    function requestControlCenter(): void {
        root.requestPrimary("controlCenter")
    }

    function requestTransient(surfaceId: string): void {
        if (typeof root.transientAction === "function") {
            root.transientAction(surfaceId)
            return
        }
        RaohaneState.toggleSurface(surfaceId)
    }

    function activateContextPrimary(): void {
        switch (RaohaneContext.mode) {
        case "media":
            root.requestTransient("mediaOverlay")
            break
        case "window":
            root.requestPrimary("overview")
            break
        default:
            root.requestControlCenter()
            break
        }
    }

    function componentFor(id: string): Component {
        if (root.vertical) {
            switch (id) {
            case "launcher": return verticalLauncherComponent
            case "workspaces": return verticalWorkspacesComponent
            case "context": return verticalContextComponent
            case "network": return verticalNetworkComponent
            case "bluetooth": return verticalBluetoothComponent
            case "notifications": return verticalNotificationsComponent
            case "clock": return verticalClockComponent
            case "audio": return verticalAudioComponent
            case "control": return verticalControlComponent
            case "session": return verticalSessionComponent
            case "separator": return verticalSeparatorComponent
            default: return null
            }
        }

        switch (id) {
        case "settings": return settingsComponent
        case "network": return verticalNetworkComponent
        case "bluetooth": return verticalBluetoothComponent
        case "notifications": return verticalNotificationsComponent
        case "audio": return verticalAudioComponent
        case "session": return verticalSessionComponent
        case "launcher": return launcherComponent
        case "workspaces": return workspacesComponent
        case "context": return RaohaneConfig.barStylePreset === "mosaic" && root.densityMode !== "icon"
            && ["idle", "media", "window"].includes(RaohaneContext.mode) ? mosaicPlayer : contextComponent
        case "tray": return trayComponent
        case "system": return systemComponent
        case "clock": return clockComponent
        case "control": return controlComponent
        case "separator": return separatorComponent
        default: return null
        }
    }

    RaohaneSurface {
        anchors.fill: parent
        visible: root.individualSurface || (root.moduleId === "context" && root.showBackground
            && contentLoader.sourceComponent === mosaicPlayer)
        surfaceRadius: root.groupStyle === "segmented"
            ? Math.min(7, height / 2)
            : Math.min(Math.max(10, RaohaneConfig.barRadius), height / 2)
        raised: RaohaneConfig.barShadow
        showSheen: false
        border.color: RaohaneTheme.borderFaint
        opacity: RaohaneConfig.barOpacity
        // Do not stack a neutral semi-opaque rectangle over a chromatic
        // island. Hover and active controls retain their own local feedback.
        idleColor: root.chromaticBackground ? "transparent"
            : root.mosaic ? (["clock", "workspaces", "context"].includes(root.moduleId)
                ? "transparent" : RaohaneTheme.surfaceBright)
            : (RaohaneConfig.barShadow ? RaohaneTheme.surfaceRaised : RaohaneTheme.surface)
        showInnerRim: !root.mosaic && !root.chromaticBackground
        border.width: root.mosaic || root.chromaticBackground ? 0 : 1
    }

    Loader {
        id: contentLoader
        anchors.fill: parent
        anchors.margins: root.individualPadding
        active: root.known
        sourceComponent: root.componentFor(root.moduleId)
    }

    Component {
        id: settingsComponent
        RaohaneIconButton {
            buttonSize: 34
            iconSize: 18
            icon: "settings"
            transparentIdle: true
            Accessible.name: qsTr("Settings")
            onClicked: RaohaneSettingsRouter.request("home", "")
        }
    }

    Component {
        id: launcherComponent

        RaohaneIconButton {
            implicitWidth: 30
            implicitHeight: 30
            buttonSize: 30
            iconSize: 17
            icon: RaohaneConfig.barStylePreset === "mosaic" ? "search" : ""
            Accessible.name: qsTr("Open launcher")
            Image {
                visible: RaohaneConfig.barStylePreset !== "mosaic"
                anchors.centerIn: parent
                width: 22; height: 22
                source: RaohanePaths.fileUrl(RaohanePaths.join(RaohanePaths.assetsPath, "icons/raohane-logo.svg"))
                sourceSize: Qt.size(44, 44)
            }
            transparentIdle: true
            emphasized: RaohaneState.launcherOpen
            onClicked: root.requestPrimary("launcher")
        }
    }

    Component {
        id: workspacesComponent

        RaohaneWorkspaces {
            screen: root.screen
            orientation: "horizontal"
            compactMode: root.compactWorkspaces
            minimalMode: root.minimalWorkspaces
        }
    }

    Component {
        id: mosaicPlayer
        RowLayout {
            spacing: 3
            RaohaneIconButton {
                buttonSize: 28
                iconSize: 16
                icon: "music_note"
                onClicked: root.activateContextPrimary()
            }
            Text {
                font.family: RaohaneTheme.interfaceFont
                Layout.preferredWidth: root.densityMode === "compact" ? 64 : 106
                text: RaohaneMedia.title || qsTr("Nothing is playing")
                elide: Text.ElideRight
                color: RaohaneTheme.text
                font.pixelSize: 11
                font.weight: Font.DemiBold
            }
            RaohaneIconButton {
                visible: root.densityMode !== "compact"
                buttonSize: 26
                iconSize: 16
                icon: "skip_previous"
                onClicked: RaohaneMedia.previous()
            }
            RaohaneIconButton {
                buttonSize: 28
                iconSize: 17
                icon: RaohaneMedia.isPlaying ? "pause" : "play_arrow"
                onClicked: RaohaneMedia.togglePlaying()
            }
            RaohaneIconButton {
                visible: root.densityMode !== "compact"
                buttonSize: 26
                iconSize: 16
                icon: "skip_next"
                onClicked: RaohaneMedia.next()
            }
        }
    }

    Component {
        id: contextComponent

        RaohaneContextIsland {
            densityMode: root.densityMode
            chromaticBackground: root.chromaticBackground
            integratedBackground: !root.showBackground || RaohaneConfig.barSurfaceStyle === "panel"
                || RaohaneConfig.barStylePreset === "orbit"
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor

                onClicked: mouse => {
                    if (mouse.button === Qt.LeftButton) {
                        root.activateContextPrimary()
                        return
                    }

                    if (RaohaneContext.mode !== "media")
                        return

                    if (mouse.button === Qt.MiddleButton)
                        RaohaneMedia.togglePlaying()
                    else if (mouse.button === Qt.RightButton)
                        RaohaneMedia.cyclePlayer(1)
                }

                onWheel: wheel => {
                    if (RaohaneContext.mode !== "media" || !RaohaneMedia.volumeSupported)
                        return
                    const step = wheel.angleDelta.y >= 0 ? 0.04 : -0.04
                    RaohaneMedia.setVolume(RaohaneMedia.volume + step)
                    wheel.accepted = true
                }
            }
        }
    }

    Component {
        id: trayComponent

        RaohaneSysTray {
            parentWindow: root.parentWindow
        }
    }

    Component {
        id: systemComponent

        RaohaneSystemIcons {
            compact: root.densityMode !== "full" || root.compactWorkspaces
            openRadio: RaohaneState.radioPanelOpen && RaohaneState.radioPanelOutput === root.screen?.name
                ? RaohaneState.radioPanelMode : ""
            onRadioRequested: mode => root.requestRadioPanel(mode)
            onActivated: root.requestControlCenter()
        }
    }

    Component {
        id: clockComponent

        RowLayout {
            spacing: 6
            RaohaneClock {
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.requestPrimary("calendar")
                }
                showDate: root.showDate
                compactMode: root.compactClock
                active: root.hostActive
            }

            RaohaneIconButton {
                visible: !root.vertical && !root.compactClock && RaohaneConfig.barStylePreset === "mosaic"
                icon: "partly_cloudy_day"
                buttonSize: 28
                iconSize: 18
                transparentIdle: true
                Accessible.name: qsTr("Weather")
                onClicked: RaohaneSettingsRouter.request("weather", "")
            }
            Text {
                visible: !root.vertical && !root.compactClock && RaohaneConfig.barStylePreset === "mosaic"
                    && RaohaneConfig.weatherEnabled && RaohaneWeather.available
                text: RaohaneWeather.temperature
                font.family: RaohaneTheme.interfaceFont
                font.pixelSize: 12
                color: RaohaneTheme.text
            }
        }
    }

    Component {
        id: controlComponent

        RaohaneIconButton {
            implicitWidth: 30
            implicitHeight: 30
            buttonSize: 30
            iconSize: 16
            icon: "tune"
            transparentIdle: true
            emphasized: RaohaneState.controlCenterOpen
            onClicked: root.requestControlCenter()
        }
    }

    Component {
        id: separatorComponent

        Item {
            implicitWidth: RaohaneConfig.barDividerStyle === "space"
                ? RaohaneConfig.barDividerSpacing
                : RaohaneConfig.barDividerStyle === "dot" ? 7 : 1
            implicitHeight: 15

            Rectangle {
                visible: RaohaneConfig.barDividerStyle !== "space"
                anchors.centerIn: parent
                width: RaohaneConfig.barDividerStyle === "dot" ? 5 : 1
                height: RaohaneConfig.barDividerStyle === "dot" ? 5 : 15
                radius: width / 2
                color: RaohaneTheme.borderStrong
            }
        }
    }

    Component {
        id: verticalLauncherComponent

        VerticalButton {
            icon: "apps"
            emphasized: RaohaneState.launcherOpen
            onTriggered: root.requestPrimary("launcher")
        }
    }

    Component {
        id: verticalWorkspacesComponent

        RaohaneWorkspaces {
            screen: root.screen
            orientation: "vertical"
        }
    }

    Component {
        id: verticalContextComponent

        VerticalButton {
            icon: RaohaneContext.icon
            emphasisColor: RaohaneTheme.contextColor(RaohaneContext.mode, RaohaneContext.eventTone, RaohaneScenes.activeSceneId)
            activeColor: Qt.rgba(emphasisColor.r, emphasisColor.g, emphasisColor.b, 0.16)
            activeBorderColor: Qt.rgba(emphasisColor.r, emphasisColor.g, emphasisColor.b, 0.42)
            emphasized: RaohaneContext.mode === "recording"
                || RaohaneContext.mode === "privacy"
                || RaohaneContext.mode === "media"
                || RaohaneContext.mode === "event"
                || RaohaneContext.mode === "scene"
            onTriggered: root.activateContextPrimary()
        }
    }

    Component {
        id: verticalNetworkComponent

        VerticalButton {
            readout: root.showReadout ? (RaohaneNetwork.ethernet ? qsTr("Ethernet")
                : RaohaneNetwork.wifiConnected ? RaohaneNetwork.networkName : qsTr("Offline")) : ""
            icon: RaohaneNetwork.materialSymbol
            emphasized: RaohaneNetwork.wifiConnected || RaohaneNetwork.ethernet
            onTriggered: root.requestRadioPanel("wifi")
        }
    }

    Component {
        id: verticalBluetoothComponent

        Item {
            visible: RaohaneBluetooth.available
            implicitWidth: visible ? 36 : 0
            implicitHeight: visible ? 36 : 0

            VerticalButton {
                anchors.centerIn: parent
                icon: RaohaneBluetooth.connected
                    ? "bluetooth_connected"
                    : (RaohaneBluetooth.enabled ? "bluetooth" : "bluetooth_disabled")
                emphasized: RaohaneBluetooth.connected
                onTriggered: root.requestRadioPanel("bluetooth")
            }
        }
    }

    Component {
        id: verticalNotificationsComponent

        VerticalButton {
            icon: RaohaneNotifications.silent ? "notifications_off" : "notifications"
            emphasized: RaohaneNotifications.unread > 0
            badgeCount: RaohaneNotifications.unread
            onTriggered: root.requestControlCenter()
        }
    }

    Component {
        id: verticalClockComponent

        Item {
            id: verticalClock
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.requestPrimary("calendar")
            }
            property date now: new Date()

            implicitWidth: 38
            implicitHeight: root.showDate ? 48 : 36

            Timer {
                interval: 1000
                repeat: true
                running: root.hostActive
                triggeredOnStart: true
                onTriggered: verticalClock.now = new Date()
            }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: -2

                Text {
                    font.family: RaohaneTheme.interfaceFont
                    Layout.alignment: Qt.AlignHCenter
                    text: Qt.formatTime(verticalClock.now, "HH")
                    color: RaohaneTheme.text
                    font.pixelSize: RaohaneTheme.typeCaption
                    font.weight: Font.DemiBold
                }

                Text {
                    font.family: RaohaneTheme.interfaceFont
                    Layout.alignment: Qt.AlignHCenter
                    text: Qt.formatTime(verticalClock.now, "mm")
                    color: RaohaneTheme.text
                    font.pixelSize: RaohaneTheme.typeCaption
                    font.weight: Font.DemiBold
                }

                Text {
                    font.family: RaohaneTheme.interfaceFont
                    visible: root.showDate
                    Layout.alignment: Qt.AlignHCenter
                    text: Qt.formatDate(verticalClock.now, "dd")
                    color: RaohaneTheme.textMuted
                    font.pixelSize: RaohaneTheme.typeTiny
                }
            }
        }
    }

    Component {
        id: verticalAudioComponent

        VerticalButton {
            readout: root.showReadout ? Math.round(RaohaneAudio.volume * 100) + "%" : ""
            icon: RaohaneAudio.muted ? "volume_off"
                : (RaohaneAudio.volume > 0.66 ? "volume_up"
                    : RaohaneAudio.volume > 0.05 ? "volume_down" : "volume_mute")
            emphasized: !RaohaneAudio.muted && RaohaneAudio.volume > 0
            onTriggered: RaohaneAudio.toggleMute()
        }
    }

    Component {
        id: verticalControlComponent

        VerticalButton {
            icon: "tune"
            emphasized: RaohaneState.controlCenterOpen
            onTriggered: root.requestControlCenter()
        }
    }

    Component {
        id: verticalSessionComponent

        VerticalButton {
            icon: "power_settings_new"
            onTriggered: {
                if (root.vertical) {
                    RaohaneState.setPrimaryOpen("session", true)
                } else {
                    RaohaneState.setPrimaryOpen("controlCenter", true)
                    RaohaneState.focusPowerActions()
                }
            }
        }
    }

    Component {
        id: verticalSeparatorComponent

        Item {
            implicitWidth: 36
            implicitHeight: RaohaneConfig.barDividerStyle === "space"
                ? RaohaneConfig.barDividerSpacing
                : RaohaneConfig.barDividerStyle === "dot" ? 7 : 1

            Rectangle {
                visible: RaohaneConfig.barDividerStyle !== "space"
                anchors.centerIn: parent
                width: RaohaneConfig.barDividerStyle === "dot" ? 5 : 22
                height: RaohaneConfig.barDividerStyle === "dot" ? 5 : 1
                radius: height / 2
                color: RaohaneTheme.borderStrong
            }
        }
    }

    component VerticalButton: RaohaneIconButton {
        id: button

        property int badgeCount: 0
        property string readout: ""
        signal triggered()

        iconOffset: -caption.width / 2
        implicitWidth: 36 + caption.width
        Text {
            id: caption
            anchors.right: parent.right
            anchors.rightMargin: 7
            anchors.verticalCenter: parent.verticalCenter
            text: button.readout
            textFormat: Text.PlainText
            font.family: RaohaneTheme.interfaceFont
            font.pixelSize: 12
            font.weight: Font.DemiBold
            width: Math.min(78, implicitWidth)
            elide: Text.ElideRight
            color: RaohaneTheme.text
        }
        implicitHeight: 36
        buttonSize: 36
        iconSize: 16
        transparentIdle: true
        onClicked: button.triggered()

        Rectangle {
            anchors {
                right: parent.right
                top: parent.top
                rightMargin: 1
                topMargin: 1
            }
            width: 16
            height: 16
            radius: 8
            color: RaohaneTheme.accent
            opacity: button.badgeCount > 0 ? 1 : 0
            scale: button.badgeCount > 0 ? 1 : 0.45

            Text {
                font.family: RaohaneTheme.interfaceFont
                anchors.centerIn: parent
                text: Math.min(9, button.badgeCount) + (button.badgeCount > 9 ? "+" : "")
                color: RaohaneTheme.onAccent
                font.pixelSize: RaohaneTheme.typeTiny
                font.weight: Font.Bold
            }

            Behavior on opacity { enabled: button.transformMotionAllowed; NumberAnimation { duration: RaohaneMotion.micro } }
            Behavior on scale {
                enabled: button.transformMotionAllowed
                NumberAnimation { duration: RaohaneMotion.standard; easing.type: RaohaneMotion.easeEmphasized }
            }
        }
    }
}
