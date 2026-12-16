pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import qs.modules.valora.config
import qs.modules.valora.services

Item {
    id: root

    required property var context
    property date now: new Date()
    property bool entered: false

    readonly property bool compact: width < 920 || height < 650
    readonly property bool failureMotionAllowed: ValoraMotion.transformMotionEnabled
        && !ValoraPerformance.gameModeActive
    readonly property string wallpaperSource: ValoraConfig.lockWallpaperPath.length > 0
        ? ValoraConfig.lockWallpaperPath
        : (ValoraConfig.wallpaperPath.length > 0 ? ValoraConfig.wallpaperPath : ValoraPaths.defaultWallpaperUrl)
    readonly property string displayName: ValoraConfig.profileDisplayName.length > 0
        ? ValoraConfig.profileDisplayName
        : (ValoraPaths.username.length > 0 ? ValoraPaths.username : qsTr("User"))

    Component.onCompleted: Qt.callLater(() => root.entered = true)

    Timer {
        interval: 1000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    Image {
        anchors.fill: parent
        source: ValoraWallpapers.isVideo(root.wallpaperSource)
            ? (ValoraWallpapers.generatedVideoPosterUrl(root.wallpaperSource) || ValoraPaths.defaultWallpaperUrl)
            : ValoraPaths.fileUrl(root.wallpaperSource)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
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

    Column {
        id: stage
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -Math.min(32, root.height * 0.045)
        width: Math.min(root.width - 32, 404)
        spacing: root.compact ? 14 : 32
        opacity: root.entered ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: ValoraMotion.mediumDuration } }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.height >= 380
            spacing: 0

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatTime(root.now, "HH:mm")
                font.family: ValoraTheme.interfaceFont
                font.pixelSize: Math.min(root.width * 0.23, root.height * 0.16, 148)
                font.weight: Font.DemiBold
                font.letterSpacing: -2
                color: "#fafafa"
                style: Text.Raised
                styleColor: "#4d101218"
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.locale(ValoraI18n.language).toString(root.now, "dddd, d MMMM")
                font.family: ValoraTheme.interfaceFont
                font.pixelSize: root.compact ? 14 : 19
                color: "#fafafa"
                style: Text.Raised
                styleColor: "#66101218"
            }
        }

        ValoraSurface {
            id: authCard
            width: parent.width
            height: credentials.implicitHeight + 36
            surfaceRadius: 26
            idleColor: ValoraTheme.surfaceRaised
            showSheen: false
            border.color: ValoraTheme.borderFaint

            ColumnLayout {
                id: credentials
                anchors.fill: parent
                anchors.margins: 18
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Item {
                        Layout.preferredWidth: 44
                        Layout.preferredHeight: 44

                        ValoraSurface {
                            anchors.fill: parent
                            surfaceRadius: 18
                            active: true
                            showSheen: false

                            Image {
                                anchors.fill: parent
                                anchors.margins: 3
                                visible: ValoraConfig.profileAvatarPath.length > 0
                                source: ValoraConfig.profileAvatarPath
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                mipmap: true
                                clip: true
                            }

                            ValoraIcon {
                                anchors.centerIn: parent
                                visible: ValoraConfig.profileAvatarPath.length === 0
                                text: "person"
                                iconSize: 27
                                fill: 1
                                symbolWeight: 520
                                color: ValoraTheme.accent
                            }
                        }

                        Rectangle {
                            width: 13
                            height: 13
                            radius: 7
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            color: ValoraTheme.accent
                            border.width: 3
                            border.color: ValoraTheme.surfaceRaised
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            Layout.fillWidth: true
                            text: root.displayName
                            color: ValoraTheme.text
                            font.pixelSize: 16
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: qsTr("Session locked")
                            color: ValoraTheme.textMuted
                            font.pixelSize: 9
                        }
                    }

                    ValoraSurface {
                        Layout.preferredWidth: 38
                        Layout.preferredHeight: 38
                        surfaceRadius: 12
                        active: true
                        showSheen: false

                        ValoraIcon {
                            anchors.centerIn: parent
                            text: "lock"
                            iconSize: 18
                            fill: 1
                            symbolWeight: 560
                            color: ValoraTheme.accent
                        }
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
    }

    Row {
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
            if (root.failureMotionAllowed)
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
