pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtMultimedia
import Quickshell.Hyprland
import Quickshell.Io

import qs.modules.valora.config
import qs.modules.valora.services

Item {
    id: root

    required property var context
    property date now: new Date()
    property bool entered: false

    readonly property bool cinema: ValoraConfig.lockStyle === "cinematic"
    readonly property bool minimal: ValoraConfig.lockStyle === "minimal"
    readonly property bool privateMode: ValoraConfig.lockPrivate || minimal
    readonly property bool compact: privateMode || cinema || width < 920 || height < 650
    readonly property bool motionAllowed: ValoraMotion.transformMotionEnabled
        && !ValoraPerformance.gameModeActive
    property string outputName: ""
    readonly property string wallpaperSource: ValoraConfig.wallpaperPathForScreen(outputName) || ValoraPaths.defaultWallpaperPath
    readonly property string displayName: ValoraConfig.profileDisplayName.length > 0
        ? ValoraConfig.profileDisplayName
        : (ValoraPaths.username.length > 0 ? ValoraPaths.username : qsTr("User"))

    property string layoutName: ""
    Process {
        id: keyboard
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const devices = JSON.parse(text).keyboards ?? []
                    const device = devices.find(item => item.main) ?? devices[0]
                    root.layoutName = device?.active_keymap ?? ""
                } catch (error) { root.layoutName = "" }
            }
        }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event): void {
            if (event.name === "activelayout")
                keyboard.running = true
        }
    }
    Component.onCompleted: {
        Qt.callLater(() => root.entered = root.visible)
        keyboard.running = true
    }

    onVisibleChanged: entered = visible
    Timer {
        interval: 1000
        repeat: true
        running: root.visible
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    Rectangle { anchors.fill: parent; color: ValoraTheme.surfaceDeep }
    readonly property bool videoWallpaper: ValoraWallpapers.isVideo(wallpaperSource)
    readonly property string poster: videoWallpaper ? ValoraWallpapers.generatedVideoPosterUrl(wallpaperSource) : ""
    Image {
        anchors.fill: parent
        layer.enabled: !ValoraPerformance.gameModeActive && GraphicsInfo.api !== GraphicsInfo.Software
        layer.effect: MultiEffect { blurEnabled: true; blur: root.cinema ? 0.12 : 0.46; blurMax: 36 }
        source: root.videoWallpaper ? root.poster : ValoraPaths.fileUrl(root.wallpaperSource)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        scale: (root.entered && status === Image.Ready) || !root.motionAllowed ? 1 : 1.07
        Behavior on scale {
            enabled: root.motionAllowed && root.visible
            NumberAnimation { duration: 850; easing.type: Easing.OutCubic }
        }
    }

    // A monitor can use a video that has never been opened in the picker.
    // Decode one still from that file without an audio output or a loop.
    Loader {
        anchors.fill: parent
        active: root.videoWallpaper && !root.poster && root.visible
        sourceComponent: VideoOutput {
            id: still
            fillMode: VideoOutput.PreserveAspectCrop
            MediaPlayer {
                source: ValoraPaths.fileUrl(root.wallpaperSource)
                videoOutput: still
                activeAudioTrack: -1
                onTracksChanged: activeAudioTrack = -1
                autoPlay: true
                onPositionChanged: value => {
                    if (value > 0 && playing)
                        pause()
                }
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(0.03, 0.04, 0.08, ValoraConfig.lockWallpaperDim * 0.65) }
            GradientStop { position: 0.45; color: Qt.rgba(0.03, 0.04, 0.08, ValoraConfig.lockWallpaperDim) }
            GradientStop { position: 1; color: Qt.rgba(0.03, 0.04, 0.08, Math.max(0.35, ValoraConfig.lockWallpaperDim)) }
        }
        opacity: root.entered ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: ValoraMotion.shortDuration; easing.type: ValoraMotion.easeStandard }
        }
    }

    component Caption: Text {
        font.family: ValoraTheme.interfaceFont
        font.pixelSize: 13
        color: ValoraTheme.text
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }

    component Tile: Rectangle {
        radius: 17
        color: ValoraTheme.surfaceRaised
        border.color: ValoraTheme.borderFaint
    }

    component Meter: Tile {
        id: meter
        required property string title
        required property string symbol
        required property string value
        required property real level
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredWidth: 1
        Layout.preferredHeight: 1
        Rectangle {
            anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 4 }
            height: (parent.height - 8) * Math.max(0, Math.min(1, meter.level / 100))
            radius: Math.min(13, height / 2)
            color: ValoraTheme.accent
            opacity: 0.21
            Behavior on height { NumberAnimation { duration: ValoraMotion.shortDuration } }
        }
        Row {
            x: 14; y: 13; spacing: 7
            ValoraIcon { text: meter.symbol; iconSize: 17; color: ValoraTheme.accent }
            Caption { text: meter.title; color: ValoraTheme.textMuted }
        }
        Caption {
            anchors { right: parent.right; bottom: parent.bottom; margins: 14 }
            text: meter.value
            font.pixelSize: 24
            font.weight: Font.DemiBold
        }
    }

    Rectangle {
        id: stage
        anchors.centerIn: parent
        width: Math.min(root.width - 36, root.compact ? 410 : 1216)
        height: root.compact ? Math.max(168, Math.min(root.minimal ? 298 : 460, root.height - 112)) : Math.min(520, root.height - 132)
        radius: 28
        color: Qt.alpha(ValoraTheme.surfaceDeep, root.cinema ? 0.75 : 0.94)
        border.color: ValoraTheme.borderStrong
        opacity: root.entered ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: ValoraMotion.mediumDuration } }
        scale: root.entered || !root.motionAllowed ? 1 : 0.955
        anchors.verticalCenterOffset: root.entered || !root.motionAllowed ? 0 : 24
        Behavior on scale { enabled: root.visible; NumberAnimation { duration: 490; easing.type: Easing.OutCubic } }
        Behavior on anchors.verticalCenterOffset { enabled: root.visible; NumberAnimation { duration: 430; easing.type: Easing.OutCubic } }

        Loader {
            active: !root.compact
            x: 22; y: 22
            width: (stage.width - 100) / 3
            height: stage.height - 44
            sourceComponent: ColumnLayout {
                id: left
                spacing: 14
                readonly property var stats: ValoraSystemInfo.lockStats
                readonly property var weather: ValoraWeather.result
                readonly property var hours: weather.hourly
                readonly property int hour: hours?.time?.indexOf(new Date(root.now.getTime()
                    + (weather.offset ?? 0) * 1000).toISOString().slice(0, 13) + ":00") ?? -1
                Component.onCompleted: ValoraSystemInfo.lockReaders++
                Component.onDestruction: ValoraSystemInfo.lockReaders--
                function icon(code) {
                    if (code == null) return "cloud_off"
                    if (code === 0) return "sunny"
                    if (code <= 3) return "partly_cloudy_day"
                    if (code <= 48) return "foggy"
                    if ((code >= 71 && code <= 77) || code === 85 || code === 86) return "weather_snowy"
                    return code >= 95 ? "thunderstorm" : "rainy"
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 135
                    spacing: 6
                    Column {
                        spacing: 5
                        ValoraIcon { text: left.icon(left.hours?.weather_code?.[left.hour]); iconSize: 36; color: ValoraTheme.accent }
                        Caption { text: ValoraWeather.temperature || "—"; font.pixelSize: 32; font.weight: Font.DemiBold }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 15
                        Caption {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignRight
                            text: left.weather.city || ValoraWeather.city || qsTr("Weather")
                            font.weight: Font.DemiBold
                            font.pixelSize: 16
                        }
                        Row {
                            Layout.alignment: Qt.AlignRight
                            spacing: 5
                            Repeater {
                                model: left.hour < 0 ? 0 : (stage.width < 1100 ? 3 : 4)
                                delegate: Column {
                                    required property int index
                                    readonly property int slot: left.hour + (index + 1) * 3
                                    visible: !!left.hours?.time?.[slot]
                                    spacing: 6
                                    width: 43
                                    Caption { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 11; text: ValoraWeather.formatTemperature(left.hours?.temperature_2m?.[parent.slot]) }
                                    ValoraIcon { anchors.horizontalCenter: parent.horizontalCenter; iconSize: 18; color: ValoraTheme.accent; text: left.icon(left.hours?.weather_code?.[parent.slot]) }
                                    Caption { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 10; color: ValoraTheme.textMuted; text: left.hours?.time?.[parent.slot]?.slice(-5) ?? "" }
                                }
                            }
                        }
                        Caption {
                            visible: left.hour < 0
                            Layout.alignment: Qt.AlignRight
                            color: ValoraTheme.textMuted
                            text: ValoraWeather.city ? qsTr("Forecast unavailable") : qsTr("Choose a city")
                        }
                    }
                }
                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    columns: 2; columnSpacing: 10; rowSpacing: 10
                    Meter { title: qsTr("CPU"); symbol: "memory"; level: left.stats.cpu ?? 0; value: left.stats.cpu == null ? "—" : level + "%" }
                    Meter { title: qsTr("RAM"); symbol: "memory_alt"; level: left.stats.ram ?? 0; value: left.stats.memory == null ? "—" : left.stats.memory + " GiB" }
                    Meter { title: qsTr("Temperature"); symbol: "thermostat"; level: left.stats.temp ?? 0; value: left.stats.temp == null ? "—" : level + "°" }
                    Meter { title: qsTr("Disk"); symbol: "hard_drive"; level: left.stats.disk ?? 0; value: left.stats.disk == null ? "—" : level + "%" }
                }
            }
        }

        Loader {
            active: !root.compact
            width: (stage.width - 100) / 3
            height: stage.height - 44
            x: stage.width - width - 22; y: 22
            sourceComponent: ColumnLayout {
                spacing: 12
                Tile {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 10
                        RowLayout {
                            Caption { Layout.fillWidth: true; text: qsTr("Notifications"); font.weight: Font.DemiBold }
                            ValoraIcon { text: "lock"; iconSize: 16; color: ValoraTheme.accent }
                            Caption { text: ValoraNotifications.list.length }
                        }
                        Rectangle { Layout.fillWidth: true; height: 1; color: ValoraTheme.border }
                        Repeater {
                            model: ValoraNotifications.appNameList.slice(0, 4)
                            delegate: RowLayout {
                                required property string modelData
                                Layout.preferredHeight: 44
                                ValoraIcon { text: "notifications"; color: ValoraTheme.accent; iconSize: 19 }
                                Caption { Layout.fillWidth: true; text: parent.modelData }
                                Caption { text: ValoraNotifications.groupsByAppName[parent.modelData]?.notifications?.length ?? 0 }
                            }
                        }
                        Item { Layout.fillHeight: true }
                        ValoraIcon {
                            visible: !ValoraNotifications.list.length
                            Layout.alignment: Qt.AlignHCenter
                            text: "notifications_none"; iconSize: 34; color: ValoraTheme.textMuted
                        }
                        Caption {
                            Layout.alignment: Qt.AlignHCenter
                            color: ValoraTheme.textMuted
                            text: ValoraNotifications.list.length ? qsTr("Unlock to read") : qsTr("No notifications")
                        }
                        Item { Layout.fillHeight: true }
                    }
                }
                RowLayout {
                    spacing: 12
                    Tile {
                        Layout.preferredWidth: 74; Layout.preferredHeight: 74
                        ValoraIcon { anchors.centerIn: parent; text: "music_note"; iconSize: 28; color: ValoraTheme.accent }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Caption { Layout.fillWidth: true; text: ValoraMedia.title || qsTr("Nothing playing"); font.weight: Font.DemiBold }
                        Row {
                            ValoraIconButton { icon: "skip_previous"; buttonSize: 34; enabled: ValoraMedia.canGoPrevious; onClicked: ValoraMedia.previous() }
                            ValoraIconButton { icon: ValoraMedia.isPlaying ? "pause" : "play_arrow"; buttonSize: 34; emphasized: true; enabled: ValoraMedia.canTogglePlaying; onClicked: ValoraMedia.togglePlaying() }
                            ValoraIconButton { icon: "skip_next"; buttonSize: 34; enabled: ValoraMedia.canGoNext; onClicked: ValoraMedia.next() }
                        }
                    }
                }
            }
        }

        ColumnLayout {
            id: credentials
            anchors.centerIn: parent
            width: root.compact ? stage.width - 36 : (stage.width - 100) / 3
            spacing: 12
            Rectangle {
                visible: stage.height >= 368 && !root.minimal
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: Math.min(142, stage.height - 263)
                Layout.preferredHeight: Layout.preferredWidth
                radius: width / 2
                color: ValoraTheme.accentSoft
                border.color: ValoraTheme.accentBorder
                Image {
                    id: avatar
                    anchors.fill: parent
                    anchors.margins: 4
                    source: root.privateMode ? "" : ValoraPaths.fileUrl(ValoraConfig.profileAvatarPath)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    layer.enabled: status === Image.Ready
                    layer.effect: MultiEffect { maskEnabled: true; maskSource: avatarMask }
                }
                Rectangle { id: avatarMask; anchors.fill: avatar; radius: width / 2; visible: false; layer.enabled: avatar.status === Image.Ready }
                ValoraDesktopVelaWidget {
                    anchors.centerIn: parent
                    visible: avatar.status !== Image.Ready
                    width: 154
                    height: 138
                    scale: parent.width / 212
                    flutter: arrival.running || (root.motionAllowed && root.context.currentText.length > 0)
                    Timer {
                        id: arrival
                        running: root.entered && root.motionAllowed && avatar.status !== Image.Ready
                        interval: 3800
                    }
                }
            }
            Caption {
                Layout.alignment: Qt.AlignHCenter
                visible: stage.height >= 240
                text: Qt.formatTime(root.now, "HH:mm")
                font.pixelSize: root.cinema && stage.height >= 420 ? 66 : 42; font.weight: root.cinema ? Font.Light : Font.DemiBold
            }
            Caption {
                visible: stage.height >= 280
                Layout.alignment: Qt.AlignHCenter
                text: Qt.locale(ValoraI18n.language).toString(root.now, "dddd, d MMMM")
                color: ValoraTheme.textMuted
            }
            RowLayout {
                visible: !root.privateMode
                Layout.fillWidth: true
                Tile {
                    Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.preferredHeight: 38
                    Caption { anchors.fill: parent; anchors.margins: 6; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter; text: root.displayName }
                }
                Tile {
                    Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.preferredHeight: 38
                    Caption { anchors.centerIn: parent; text: qsTr("Password"); color: ValoraTheme.textMuted }
                }
            }

            ValoraSurface {
                id: passwordBox
                Layout.fillWidth: true
                Layout.preferredHeight: 52
                surfaceRadius: 14
                raised: false
                hovered: passwordInput.activeFocus
                showSheen: false
                border.color: root.context.showFailure ? ValoraTheme.critical
                    : passwordInput.activeFocus ? ValoraTheme.accentBorder : ValoraTheme.border
                transform: Translate { id: failureTranslate; x: 0 }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 15
                    anchors.rightMargin: 7
                    spacing: 9
                    ValoraIcon {
                        text: root.context.showFailure ? "lock_reset" : "password"
                        iconSize: 18
                        fill: root.context.showFailure ? 1 : 0
                        symbolWeight: root.context.showFailure ? 560 : 430
                        color: root.context.showFailure ? ValoraTheme.critical : ValoraTheme.textMuted
                        Behavior on color { ColorAnimation { duration: ValoraMotion.micro } }
                    }
                    TextInput {
                        id: passwordInput
                        Layout.fillWidth: true
                        text: root.context.currentText
                        color: ValoraTheme.text
                        selectionColor: ValoraTheme.accentSoft
                        selectedTextColor: ValoraTheme.text
                        echoMode: TextInput.Password
                        passwordCharacter: "●"
                        font.pixelSize: 15
                        clip: true
                        enabled: !root.context.unlockInProgress
                        onTextEdited: root.context.currentText = text
                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                root.context.tryUnlock()
                                event.accepted = true
                            }
                        }
                        Component.onCompleted: forceActiveFocus()
                    }
                    Caption {
                        visible: root.layoutName.length > 0
                        Layout.maximumWidth: 74
                        text: root.layoutName
                        font.pixelSize: 11
                        color: ValoraTheme.textMuted
                    }
                    ValoraIconButton {
                        buttonSize: 39
                        iconSize: 18
                        icon: root.context.unlockInProgress ? "hourglass_top" : "arrow_forward"
                        emphasized: !root.context.unlockInProgress && root.context.currentText.length > 0
                        transparentIdle: !emphasized
                        showSheen: false
                        enabled: !root.context.unlockInProgress && root.context.currentText.length > 0
                        onClicked: root.context.tryUnlock()
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                ValoraIcon {
                    text: root.context.showFailure ? "error" : root.context.fingerprintsConfigured ? "fingerprint" : "shield_lock"
                    iconSize: 16
                    fill: root.context.showFailure ? 1 : 0
                    symbolWeight: 500
                    color: root.context.showFailure ? ValoraTheme.critical
                        : root.context.fingerprintsConfigured ? ValoraTheme.accent : ValoraTheme.textMuted
                }
                Text {
                    Layout.fillWidth: true
                    text: root.context.showFailure
                        ? qsTr("Authentication failed. Check your password and try again.")
                        : root.context.unlockInProgress
                            ? qsTr("Checking your credentials…")
                            : root.context.fingerprintsConfigured
                                ? qsTr("Fingerprint sensor is ready")
                                : qsTr("System authentication is ready")
                    color: root.context.showFailure ? ValoraTheme.critical : ValoraTheme.textMuted
                    font.pixelSize: 11
                    wrapMode: Text.WordWrap
                    Behavior on color { ColorAnimation { duration: ValoraMotion.micro } }
                }
            }
        }
    }

    Row {
        visible: root.height >= 270
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 16
        spacing: 6
        Text {
            visible: root.width > 550
            anchors.verticalCenter: parent.verticalCenter
            text: qsTr("Hold a power button to activate")
            font.family: ValoraTheme.interfaceFont
            color: "#fafafa"
            font.pixelSize: 12
            style: Text.Raised
            styleColor: "#66101218"
        }
        SystemButton {
            holdMs: 1100
            label: qsTr("Sleep")
            icon: "bedtime"
            onTriggered: ValoraSession.suspend()
        }
        SystemButton {
            holdMs: 1375
            label: qsTr("Reboot")
            icon: "restart_alt"
            danger: true
            onTriggered: ValoraSession.reboot()
        }
        SystemButton {
            holdMs: 2000
            label: qsTr("Shutdown")
            icon: "power_settings_new"
            danger: true
            onTriggered: ValoraSession.poweroff()
        }
    }

    Connections {
        target: root.context

        function onShouldRefocus(): void {
            passwordInput.forceActiveFocus()
        }

        function onShowFailureChanged(): void {
            if (!root.context.showFailure)
                return
            if (root.motionAllowed)
                failureAnimation.restart()
            else
                failureTranslate.x = 0
        }
    }

    SequentialAnimation {
        id: failureAnimation
        running: false
        NumberAnimation { target: failureTranslate; property: "x"; to: -7; duration: 55 }
        NumberAnimation { target: failureTranslate; property: "x"; to: 7; duration: 70 }
        NumberAnimation { target: failureTranslate; property: "x"; to: -4; duration: 60 }
        NumberAnimation { target: failureTranslate; property: "x"; to: 4; duration: 55 }
        NumberAnimation { target: failureTranslate; property: "x"; to: 0; duration: 50 }
    }

    component SystemButton: ValoraSurface {
        id: control
        required property string icon
        required property int holdMs
        required property string label
        property bool danger: false
        signal triggered()

        width: 40
        height: 40
        surfaceRadius: 12
        idleColor: ValoraTheme.surfaceRaised
        showSheen: false
        interactive: true
        feedback: danger ? "confirm" : "tap"
        hovered: pointer.containsMouse || pointer.activeFocus
        pressed: pointer.pressed || pointer.charging
        hoverScale: 1
        pressedScale: 1
        activeFocusOnTab: false
        border.color: control.danger && control.hovered ? ValoraTheme.critical
            : control.hovered || control.pressed ? ValoraTheme.borderStrong : ValoraTheme.border

        ValoraIcon {
            anchors.centerIn: parent
            text: control.icon
            iconSize: 18
            fill: control.hovered || control.activeFocus ? 1 : 0
            symbolWeight: control.pressed ? 560 : control.hovered || control.activeFocus ? 520 : 430
            color: control.danger && (control.hovered || control.activeFocus)
                ? ValoraTheme.critical
                : control.hovered || control.activeFocus ? ValoraTheme.text : ValoraTheme.textMuted

            Behavior on color { ColorAnimation { duration: ValoraMotion.micro } }
        }

        ValoraHoldArea {
            id: pointer
            anchors.fill: parent
            holdMs: control.holdMs
            ink: control.danger ? ValoraTheme.critical : ValoraTheme.accent
            animateFill: ValoraMotion.transformMotionEnabled
            corner: control.surfaceRadius
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: control.label + " · " + qsTr("Hold for %1 s").arg(holdMs / 1000)
            onCommitted: control.triggered()
        }
    }
}
