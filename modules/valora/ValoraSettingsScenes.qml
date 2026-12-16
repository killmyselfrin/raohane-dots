pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import qs.modules.valora.services

Item {
    id: root

    property string rulePattern: ""
    property string ruleScene: "gaming"
    property string ruleMatch: "exact"
    property string behaviorScene: "gaming"

    readonly property bool compactLayout: width < 760
    readonly property var scenes: [
        { id: "balanced", label: qsTr("Balanced"), icon: "tune", detail: qsTr("Restore the normal desktop policy") },
        { id: "gaming", label: qsTr("Gaming"), icon: "sports_esports", detail: qsTr("DND, Keep Awake and Game Mode") },
        { id: "focus", label: qsTr("Focus"), icon: "center_focus_strong", detail: qsTr("Quiet notifications and reduce distractions") },
        { id: "work", label: qsTr("Work"), icon: "work", detail: qsTr("Keep the session awake for long work") }
    ]
    readonly property var behaviorScenes: root.scenes.filter(scene => scene.id !== "balanced")
    readonly property var matchChoices: [
        { id: "exact", label: qsTr("Exact appId"), icon: "target" },
        { id: "prefix", label: qsTr("Starts with"), icon: "first_page" },
        { id: "contains", label: qsTr("Contains text"), icon: "manage_search" }
    ]
    readonly property var motionChoices: [
        { id: "balanced", label: qsTr("Balanced motion"), icon: "motion_mode" },
        { id: "fast", label: qsTr("Fast motion"), icon: "speed" },
        { id: "quiet", label: qsTr("Quiet motion"), icon: "slow_motion_video" }
    ]
    readonly property var activeMatchRule: ValoraScenes.matchingRuleFor(ValoraScenes.activeAppId)

    function sceneLabel(sceneId): string {
        const scene = root.scenes.find(item => item.id === String(sceneId ?? ""))
        return scene ? scene.label : qsTr("Balanced")
    }

    function sceneIcon(sceneId): string {
        const scene = root.scenes.find(item => item.id === String(sceneId ?? ""))
        return scene ? scene.icon : "tune"
    }

    function matchLabel(matchId): string {
        const mode = root.matchChoices.find(item => item.id === String(matchId ?? ""))
        return mode ? mode.label : qsTr("Exact appId")
    }

    function useCurrentApp(): void {
        if (ValoraScenes.activeAppId.length > 0) {
            root.rulePattern = ValoraScenes.activeAppId
            root.ruleMatch = "exact"
        }
    }

    function saveRule(): void {
        const pattern = root.rulePattern.trim().toLowerCase()
        if (pattern.length === 0)
            return
        if (ValoraScenes.setRule(pattern, root.ruleMatch, root.ruleScene))
            root.rulePattern = ""
    }

    function setBehaviorToggle(policyKey: string, checked: bool): void {
        if (policyKey === "notificationPolicy")
            ValoraScenes.setPolicyValue(root.behaviorScene, policyKey, checked ? "dnd" : "inherit")
        else if (policyKey === "dockPolicy")
            ValoraScenes.setPolicyValue(root.behaviorScene, policyKey, checked ? "hide" : "inherit")
        else
            ValoraScenes.setPolicyValue(root.behaviorScene, policyKey, checked)
    }

    Flickable {
        id: sceneFlick
        anchors.fill: parent
        contentWidth: width
        contentHeight: contentColumn.implicitHeight + ValoraTheme.panelPadding * 3
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickDeceleration: 2600

        ScrollBar.vertical: ScrollBar {
            policy: ScrollBar.AsNeeded
            width: 4
            anchors.right: parent.right
            anchors.rightMargin: ValoraTheme.spacingTiny
            contentItem: Rectangle {
                implicitWidth: 4
                radius: 2
                color: ValoraTheme.accent
                opacity: 0.42
            }
        }

        ColumnLayout {
            id: contentColumn

            width: Math.min(
                Math.max(0, parent.width - (root.compactLayout ? ValoraTheme.panelPadding * 2 : 40)),
                880
            )
            anchors.top: parent.top
            anchors.topMargin: ValoraTheme.spacingLarge
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: ValoraTheme.spacingLarge

            ValoraSurface {
                Layout.fillWidth: true
                Layout.preferredHeight: 108
                surfaceRadius: ValoraTheme.radiusLarge
                raised: false
                showSheen: false
                border.color: ValoraScenes.autoSceneActive ? ValoraTheme.accentBorder : ValoraTheme.borderFaint
                showStateRail: true
                stateRailColor: ValoraTheme.accent
                stateRailOpacity: ValoraScenes.autoSceneActive ? 0.76 : 0.42
                stateRailWidth: 3
                stateRailLength: Math.max(38, height - ValoraTheme.panelPadding * 3)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: ValoraTheme.panelPadding + ValoraTheme.spacingSmall
                    anchors.rightMargin: ValoraTheme.panelPadding
                    spacing: ValoraTheme.spacingLarge

                    ValoraSurface {
                        Layout.preferredWidth: 46
                        Layout.preferredHeight: 46
                        surfaceRadius: ValoraTheme.radiusSmall
                        raised: false
                        active: true
                        showSheen: false

                        ValoraIcon {
                            anchors.centerIn: parent
                            text: root.sceneIcon(ValoraScenes.activeSceneId)
                            iconSize: 24
                            fill: 1
                            color: ValoraTheme.accent
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: ValoraTheme.spacingTiny

                        Text {
                            text: qsTr("Contextual Scenes")
                            color: ValoraTheme.text
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                        }

                        Text {
                            Layout.fillWidth: true
                            text: qsTr("Scenes apply temporary runtime policies without overwriting your base Valora settings.")
                            color: ValoraTheme.textMuted
                            font.pixelSize: 9
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }

                        Text {
                            text: qsTr("Selected %1 · active %2 · %3")
                                .arg(root.sceneLabel(ValoraScenes.selectedSceneId))
                                .arg(root.sceneLabel(ValoraScenes.activeSceneId))
                                .arg(ValoraScenes.autoSceneActive ? qsTr("AUTO") : qsTr("MANUAL"))
                            color: ValoraTheme.accent
                            font.pixelSize: 8
                            font.weight: Font.DemiBold
                        }
                    }

                    ValoraSurface {
                        implicitWidth: statusLabel.implicitWidth + 20
                        implicitHeight: 28
                        surfaceRadius: ValoraTheme.radiusSmall
                        raised: false
                        active: ValoraScenes.autoSceneActive
                        showSheen: false
                        border.color: ValoraScenes.autoSceneActive ? ValoraTheme.accentBorder : ValoraTheme.borderFaint

                        Text {
                            id: statusLabel
                            anchors.centerIn: parent
                            text: ValoraScenes.autoSceneActive ? qsTr("AUTO ACTIVE") : qsTr("MANUAL")
                            color: ValoraScenes.autoSceneActive ? ValoraTheme.accent : ValoraTheme.textMuted
                            font.pixelSize: 8
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }

            Text {
                Layout.leftMargin: ValoraTheme.spacingTiny
                text: qsTr("SCENE")
                color: ValoraTheme.textFaint
                font.pixelSize: 9
                font.weight: Font.DemiBold
                font.letterSpacing: 1.1
            }

            GridLayout {
                Layout.fillWidth: true
                columns: width >= 760 ? 4 : 2
                columnSpacing: ValoraTheme.spacing
                rowSpacing: ValoraTheme.spacing

                Repeater {
                    model: root.scenes

                    delegate: ValoraSurface {
                        id: sceneCard
                        required property var modelData

                        readonly property bool activeScene: ValoraScenes.activeSceneId === modelData.id
                        readonly property bool selectedScene: ValoraScenes.selectedSceneId === modelData.id

                        Layout.fillWidth: true
                        Layout.preferredHeight: 88
                        surfaceRadius: ValoraTheme.radiusSmall
                        raised: false
                        active: activeScene
                        hovered: sceneMouse.containsMouse || activeFocus
                        pressed: sceneMouse.pressed
                        interactive: true
                        showSheen: false
                        hoverScale: 1
                        pressedScale: 1
                        activeFocusOnTab: true
                        border.color: activeScene ? ValoraTheme.accentBorder
                            : selectedScene ? ValoraTheme.borderStrong : ValoraTheme.borderFaint
                        showStateRail: activeScene || selectedScene
                        stateRailColor: ValoraTheme.accent
                        stateRailOpacity: activeScene ? 0.78 : 0.38
                        stateRailWidth: 2
                        stateRailLength: Math.max(22, height - ValoraTheme.panelPadding * 2)

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: ValoraTheme.spacing
                            spacing: ValoraTheme.spacingTiny

                            RowLayout {
                                Layout.fillWidth: true

                                ValoraIcon {
                                    text: sceneCard.modelData.icon
                                    iconSize: 19
                                    fill: sceneCard.activeScene ? 1 : 0
                                    color: sceneCard.activeScene ? ValoraTheme.accent : ValoraTheme.textMuted
                                }

                                Item { Layout.fillWidth: true }

                                Text {
                                    visible: sceneCard.selectedScene
                                    text: sceneCard.activeScene ? qsTr("ACTIVE") : qsTr("SELECTED")
                                    color: sceneCard.activeScene ? ValoraTheme.accent : ValoraTheme.textFaint
                                    font.pixelSize: 7
                                    font.weight: Font.DemiBold
                                    font.letterSpacing: 0.6
                                }
                            }

                            Text {
                                text: sceneCard.modelData.label
                                color: ValoraTheme.text
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }

                            Text {
                                Layout.fillWidth: true
                                text: sceneCard.modelData.detail
                                color: ValoraTheme.textMuted
                                font.pixelSize: 8
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: sceneMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: sceneCard.forceActiveFocus()
                            onClicked: ValoraScenes.activate(sceneCard.modelData.id, "settings")
                        }

                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                ValoraScenes.activate(sceneCard.modelData.id, "settings")
                                event.accepted = true
                            }
                        }
                    }
                }
            }

            Text {
                Layout.leftMargin: ValoraTheme.spacingTiny
                Layout.topMargin: ValoraTheme.spacingTiny
                text: qsTr("SCENE BEHAVIOR")
                color: ValoraTheme.textFaint
                font.pixelSize: 9
                font.weight: Font.DemiBold
                font.letterSpacing: 1.1
            }

            ValoraSurface {
                Layout.fillWidth: true
                Layout.preferredHeight: 292
                surfaceRadius: ValoraTheme.radiusLarge
                raised: false
                showSheen: false
                border.color: ValoraScenes.hasPolicyOverride(root.behaviorScene) ? ValoraTheme.accentBorder : ValoraTheme.borderFaint
                showStateRail: ValoraScenes.hasPolicyOverride(root.behaviorScene)
                stateRailColor: ValoraTheme.accent
                stateRailOpacity: 0.5
                stateRailWidth: 2
                stateRailLength: Math.max(30, height - ValoraTheme.panelPadding * 3)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: ValoraTheme.panelPadding
                    spacing: ValoraTheme.spacing

                    RowLayout {
                        Layout.fillWidth: true

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: ValoraTheme.spacingTiny

                            Text {
                                text: qsTr("Runtime policy")
                                color: ValoraTheme.text
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }

                            Text {
                                text: qsTr("Customize temporary behavior without changing your base Valora settings.")
                                color: ValoraTheme.textMuted
                                font.pixelSize: 8
                            }
                        }

                        ActionButton {
                            icon: "restart_alt"
                            label: qsTr("Reset defaults")
                            enabled: ValoraScenes.hasPolicyOverride(root.behaviorScene)
                            onClicked: ValoraScenes.resetScenePolicy(root.behaviorScene)
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: ValoraTheme.spacingSmall

                        Repeater {
                            model: root.behaviorScenes

                            delegate: SceneChoice {
                                required property var modelData
                                Layout.fillWidth: true
                                sceneId: modelData.id
                                label: modelData.label
                                icon: modelData.icon
                                selected: root.behaviorScene === modelData.id
                                onChosen: root.behaviorScene = modelData.id
                            }
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: ValoraTheme.spacingSmall
                        rowSpacing: ValoraTheme.spacingSmall

                        BehaviorToggle {
                            Layout.fillWidth: true
                            policyKey: "notificationPolicy"
                            icon: "notifications_off"
                            label: qsTr("Do Not Disturb")
                            detail: qsTr("Pause notification popups while this Scene is active")
                            checked: ValoraScenes.policyFor(root.behaviorScene).notificationPolicy === "dnd"
                            onChanged: checked => root.setBehaviorToggle(policyKey, checked)
                        }

                        BehaviorToggle {
                            Layout.fillWidth: true
                            policyKey: "keepAwake"
                            icon: "coffee"
                            label: qsTr("Keep Awake")
                            detail: qsTr("Temporarily inhibit idle and sleep")
                            checked: Boolean(ValoraScenes.policyFor(root.behaviorScene).keepAwake)
                            onChanged: checked => root.setBehaviorToggle(policyKey, checked)
                        }

                        BehaviorToggle {
                            Layout.fillWidth: true
                            policyKey: "gameMode"
                            icon: "speed"
                            label: qsTr("Game Mode")
                            detail: qsTr("Use the low-latency Hyprland profile")
                            checked: Boolean(ValoraScenes.policyFor(root.behaviorScene).gameMode)
                            onChanged: checked => root.setBehaviorToggle(policyKey, checked)
                        }

                        BehaviorToggle {
                            Layout.fillWidth: true
                            policyKey: "dockPolicy"
                            icon: "dock_to_bottom"
                            label: qsTr("Hide Dock")
                            detail: qsTr("Keep the Dock hidden unless you reveal it")
                            checked: ValoraScenes.policyFor(root.behaviorScene).dockPolicy === "hide"
                            onChanged: checked => root.setBehaviorToggle(policyKey, checked)
                        }
                    }

                    Text {
                        text: qsTr("Motion cadence")
                        color: ValoraTheme.textMuted
                        font.pixelSize: 8
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: ValoraTheme.spacingSmall

                        Repeater {
                            model: root.motionChoices

                            delegate: MatchChoice {
                                required property var modelData
                                Layout.fillWidth: true
                                matchId: modelData.id
                                label: modelData.label
                                icon: modelData.icon
                                selected: ValoraScenes.policyFor(root.behaviorScene).motionHint === modelData.id
                                onChosen: ValoraScenes.setPolicyValue(root.behaviorScene, "motionHint", modelData.id)
                            }
                        }
                    }
                }
            }

            ValoraSurface {
                Layout.fillWidth: true
                Layout.preferredHeight: 72
                surfaceRadius: ValoraTheme.radiusSmall
                raised: false
                showSheen: false
                border.color: ValoraTheme.borderFaint

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: ValoraTheme.panelPadding
                    anchors.rightMargin: ValoraTheme.panelPadding
                    spacing: ValoraTheme.spacingLarge

                    ValoraIcon {
                        text: "auto_awesome"
                        iconSize: 20
                        color: ValoraScenes.autoSwitchEnabled ? ValoraTheme.accent : ValoraTheme.textMuted
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: ValoraTheme.spacingTiny

                        Text {
                            text: qsTr("Automatic scene switching")
                            color: ValoraTheme.text
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }

                        Text {
                            Layout.fillWidth: true
                            text: qsTr("Match the active Wayland appId against your rules. Manual choices win until the active application changes.")
                            color: ValoraTheme.textMuted
                            font.pixelSize: 8
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }
                    }

                    ValoraSwitch {
                        checked: ValoraScenes.autoSwitchEnabled
                        onToggled: checked => ValoraScenes.setAutoSwitch(checked)
                    }
                }
            }

            Text {
                Layout.leftMargin: ValoraTheme.spacingTiny
                Layout.topMargin: ValoraTheme.spacingTiny
                text: qsTr("ACTIVE APPLICATION")
                color: ValoraTheme.textFaint
                font.pixelSize: 9
                font.weight: Font.DemiBold
                font.letterSpacing: 1.1
            }

            ValoraSurface {
                Layout.fillWidth: true
                Layout.preferredHeight: 82
                surfaceRadius: ValoraTheme.radiusSmall
                raised: false
                showSheen: false
                border.color: root.activeMatchRule ? ValoraTheme.accentBorder : ValoraTheme.borderFaint
                showStateRail: Boolean(root.activeMatchRule)
                stateRailColor: ValoraTheme.accent
                stateRailOpacity: 0.56
                stateRailWidth: 2
                stateRailLength: Math.max(22, height - ValoraTheme.panelPadding * 2)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: ValoraTheme.panelPadding
                    anchors.rightMargin: ValoraTheme.panelPadding
                    spacing: ValoraTheme.spacingLarge

                    ValoraSurface {
                        Layout.preferredWidth: 38
                        Layout.preferredHeight: 38
                        surfaceRadius: ValoraTheme.radiusSmall
                        raised: false
                        active: ValoraScenes.activeAppId.length > 0
                        showSheen: false

                        ValoraIcon {
                            anchors.centerIn: parent
                            text: "web_asset"
                            iconSize: 19
                            color: ValoraTheme.accent
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: ValoraTheme.spacingTiny

                        Text {
                            text: ValoraScenes.activeAppId.length > 0 ? ValoraScenes.activeAppId : qsTr("No active appId")
                            color: ValoraTheme.text
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        Text {
                            text: root.activeMatchRule
                                ? qsTr("%1 · %2 rule · %3")
                                    .arg(root.sceneLabel(root.activeMatchRule.scene))
                                    .arg(root.matchLabel(root.activeMatchRule.match))
                                    .arg(root.activeMatchRule.builtin ? qsTr("built-in") : qsTr("custom"))
                                : qsTr("No scene rule matches this application")
                            color: root.activeMatchRule ? ValoraTheme.accent : ValoraTheme.textMuted
                            font.pixelSize: 8
                            elide: Text.ElideRight
                        }
                    }

                    ActionButton {
                        icon: "add_link"
                        label: qsTr("Use current app")
                        enabled: ValoraScenes.activeAppId.length > 0
                        onClicked: root.useCurrentApp()
                    }
                }
            }

            Text {
                Layout.leftMargin: ValoraTheme.spacingTiny
                Layout.topMargin: ValoraTheme.spacingTiny
                text: qsTr("APPLICATION RULES")
                color: ValoraTheme.textFaint
                font.pixelSize: 9
                font.weight: Font.DemiBold
                font.letterSpacing: 1.1
            }

            ValoraSurface {
                Layout.fillWidth: true
                Layout.preferredHeight: 205
                surfaceRadius: ValoraTheme.radiusLarge
                raised: false
                showSheen: false
                border.color: ValoraTheme.borderFaint

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: ValoraTheme.panelPadding
                    spacing: ValoraTheme.spacingSmall

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: ValoraTheme.spacing

                        ValoraSurface {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 36
                            surfaceRadius: ValoraTheme.radiusSmall
                            raised: false
                            showSheen: false
                            border.color: ruleField.activeFocus ? ValoraTheme.accentBorder : ValoraTheme.borderFaint

                            TextField {
                                id: ruleField
                                anchors.fill: parent
                                anchors.leftMargin: ValoraTheme.spacing
                                anchors.rightMargin: ValoraTheme.spacing
                                text: root.rulePattern
                                placeholderText: qsTr("appId or match pattern")
                                color: ValoraTheme.text
                                placeholderTextColor: ValoraTheme.textFaint
                                font.pixelSize: 9
                                selectByMouse: true
                                background: null
                                onTextEdited: root.rulePattern = text
                                Keys.onReturnPressed: root.saveRule()
                                Keys.onEnterPressed: root.saveRule()
                            }
                        }

                        ActionButton {
                            icon: "add"
                            label: qsTr("Add rule")
                            emphasized: true
                            enabled: root.rulePattern.trim().length > 0
                            onClicked: root.saveRule()
                        }
                    }

                    Text {
                        text: qsTr("Match mode")
                        color: ValoraTheme.textMuted
                        font.pixelSize: 8
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: ValoraTheme.spacingSmall

                        Repeater {
                            model: root.matchChoices

                            delegate: MatchChoice {
                                required property var modelData
                                Layout.fillWidth: true
                                matchId: modelData.id
                                label: modelData.label
                                icon: modelData.icon
                                selected: root.ruleMatch === modelData.id
                                onChosen: root.ruleMatch = modelData.id
                            }
                        }
                    }

                    Text {
                        text: qsTr("Switch matching applications to")
                        color: ValoraTheme.textMuted
                        font.pixelSize: 8
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: ValoraTheme.spacingSmall

                        Repeater {
                            model: root.scenes

                            delegate: SceneChoice {
                                required property var modelData
                                Layout.fillWidth: true
                                sceneId: modelData.id
                                label: modelData.label
                                icon: modelData.icon
                                selected: root.ruleScene === modelData.id
                                onChosen: root.ruleScene = modelData.id
                            }
                        }
                    }
                }
            }

            Text {
                visible: ValoraScenes.appRules.length > 0
                Layout.leftMargin: ValoraTheme.spacingTiny
                text: qsTr("CUSTOM RULES")
                color: ValoraTheme.textFaint
                font.pixelSize: 9
                font.weight: Font.DemiBold
                font.letterSpacing: 1.1
            }

            Repeater {
                model: ValoraScenes.appRules

                delegate: ValoraSurface {
                    id: ruleCard
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.preferredHeight: 60
                    surfaceRadius: ValoraTheme.radiusSmall
                    raised: false
                    showSheen: false
                    border.color: root.activeMatchRule
                            && root.activeMatchRule.pattern === ruleCard.modelData.pattern
                            && root.activeMatchRule.match === ruleCard.modelData.match
                        ? ValoraTheme.accentBorder
                        : ValoraTheme.borderFaint
                    showStateRail: Boolean(root.activeMatchRule
                        && root.activeMatchRule.pattern === ruleCard.modelData.pattern
                        && root.activeMatchRule.match === ruleCard.modelData.match)
                    stateRailColor: ValoraTheme.accent
                    stateRailOpacity: 0.56
                    stateRailWidth: 2
                    stateRailLength: Math.max(18, height - ValoraTheme.spacingLarge * 2)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: ValoraTheme.panelPadding
                        anchors.rightMargin: ValoraTheme.spacing
                        spacing: ValoraTheme.spacing

                        ValoraIcon {
                            text: root.sceneIcon(ruleCard.modelData.scene)
                            iconSize: 18
                            color: ValoraTheme.accent
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                Layout.fillWidth: true
                                text: ruleCard.modelData.pattern
                                color: ValoraTheme.text
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            Text {
                                text: qsTr("%1 · %2").arg(root.matchLabel(ruleCard.modelData.match)).arg(root.sceneLabel(ruleCard.modelData.scene))
                                color: ValoraTheme.textMuted
                                font.pixelSize: 8
                            }
                        }

                        ActionButton {
                            icon: "delete"
                            label: qsTr("Remove")
                            onClicked: ValoraScenes.removeRule(ruleCard.modelData.pattern, ruleCard.modelData.match)
                        }
                    }
                }
            }

            Text {
                Layout.leftMargin: ValoraTheme.spacingTiny
                Layout.topMargin: ValoraTheme.spacingTiny
                text: qsTr("BUILT-IN RULES")
                color: ValoraTheme.textFaint
                font.pixelSize: 9
                font.weight: Font.DemiBold
                font.letterSpacing: 1.1
            }

            Repeater {
                model: ValoraScenes.defaultRules()

                delegate: ValoraSurface {
                    id: builtinCard
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.preferredHeight: 56
                    surfaceRadius: ValoraTheme.radiusSmall
                    raised: false
                    showSheen: false
                    border.color: root.activeMatchRule
                            && root.activeMatchRule.builtin
                            && root.activeMatchRule.pattern === builtinCard.modelData.pattern
                            && root.activeMatchRule.match === builtinCard.modelData.match
                        ? ValoraTheme.accentBorder
                        : ValoraTheme.borderFaint
                    showStateRail: Boolean(root.activeMatchRule
                        && root.activeMatchRule.builtin
                        && root.activeMatchRule.pattern === builtinCard.modelData.pattern
                        && root.activeMatchRule.match === builtinCard.modelData.match)
                    stateRailColor: ValoraTheme.accent
                    stateRailOpacity: 0.44
                    stateRailWidth: 2
                    stateRailLength: Math.max(18, height - ValoraTheme.spacingLarge * 2)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: ValoraTheme.panelPadding
                        anchors.rightMargin: ValoraTheme.panelPadding
                        spacing: ValoraTheme.spacing

                        ValoraIcon {
                            text: "verified"
                            iconSize: 17
                            color: ValoraTheme.textMuted
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                text: builtinCard.modelData.pattern
                                color: ValoraTheme.text
                                font.pixelSize: 9
                                font.weight: Font.DemiBold
                            }

                            Text {
                                text: qsTr("%1 · %2 · protected default")
                                    .arg(root.matchLabel(builtinCard.modelData.match))
                                    .arg(root.sceneLabel(builtinCard.modelData.scene))
                                color: ValoraTheme.textMuted
                                font.pixelSize: 8
                            }
                        }
                    }
                }
            }
        }
    }

    component SceneChoice: FocusScope {
        id: choice

        required property string sceneId
        required property string label
        required property string icon
        property bool selected: false
        signal chosen()

        implicitHeight: 38
        activeFocusOnTab: true

        ValoraSurface {
            anchors.fill: parent
            surfaceRadius: ValoraTheme.radiusSmall
            raised: false
            active: choice.selected
            hovered: choiceMouse.containsMouse || choice.activeFocus
            pressed: choiceMouse.pressed
            interactive: true
            transparentIdle: !choice.selected && !hovered
            hoverScale: 1
            pressedScale: 1
            showSheen: false
            border.color: choice.selected ? ValoraTheme.accentBorder : ValoraTheme.borderFaint

            RowLayout {
                anchors.centerIn: parent
                spacing: ValoraTheme.spacingTiny

                ValoraIcon {
                    text: choice.icon
                    iconSize: 13
                    color: choice.selected ? ValoraTheme.accent : ValoraTheme.textMuted
                }

                Text {
                    text: choice.label
                    color: choice.selected ? ValoraTheme.text : ValoraTheme.textMuted
                    font.pixelSize: 8
                    font.weight: choice.selected ? Font.DemiBold : Font.Medium
                }
            }
        }

        MouseArea {
            id: choiceMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: choice.forceActiveFocus()
            onClicked: choice.chosen()
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                choice.chosen()
                event.accepted = true
            }
        }
    }

    component MatchChoice: FocusScope {
        id: choice

        required property string matchId
        required property string label
        required property string icon
        property bool selected: false
        signal chosen()

        implicitHeight: 34
        activeFocusOnTab: true

        ValoraSurface {
            anchors.fill: parent
            surfaceRadius: ValoraTheme.radiusSmall
            raised: false
            active: choice.selected
            hovered: choiceMouse.containsMouse || choice.activeFocus
            pressed: choiceMouse.pressed
            interactive: true
            transparentIdle: !choice.selected && !hovered
            hoverScale: 1
            pressedScale: 1
            showSheen: false
            border.color: choice.selected ? ValoraTheme.accentBorder : ValoraTheme.borderFaint

            RowLayout {
                anchors.centerIn: parent
                spacing: ValoraTheme.spacingTiny

                ValoraIcon {
                    text: choice.icon
                    iconSize: 12
                    color: choice.selected ? ValoraTheme.accent : ValoraTheme.textMuted
                }

                Text {
                    text: choice.label
                    color: choice.selected ? ValoraTheme.text : ValoraTheme.textMuted
                    font.pixelSize: 8
                    font.weight: choice.selected ? Font.DemiBold : Font.Medium
                }
            }
        }

        MouseArea {
            id: choiceMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: choice.forceActiveFocus()
            onClicked: choice.chosen()
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                choice.chosen()
                event.accepted = true
            }
        }
    }

    component BehaviorToggle: ValoraSurface {
        id: behavior

        required property string policyKey
        required property string icon
        required property string label
        required property string detail
        property bool checked: false
        signal changed(bool checked)

        Layout.preferredHeight: 56
        surfaceRadius: ValoraTheme.radiusSmall
        raised: false
        showSheen: false
        border.color: ValoraTheme.borderFaint

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: ValoraTheme.spacing
            anchors.rightMargin: ValoraTheme.spacing
            spacing: ValoraTheme.spacingSmall

            ValoraIcon {
                text: behavior.icon
                iconSize: 16
                color: behavior.checked ? ValoraTheme.accent : ValoraTheme.textMuted
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    text: behavior.label
                    color: ValoraTheme.text
                    font.pixelSize: 9
                    font.weight: Font.DemiBold
                }

                Text {
                    Layout.fillWidth: true
                    text: behavior.detail
                    color: ValoraTheme.textFaint
                    font.pixelSize: 7
                    elide: Text.ElideRight
                }
            }

            ValoraSwitch {
                checked: behavior.checked
                onToggled: checked => behavior.changed(checked)
            }
        }
    }

    component ActionButton: FocusScope {
        id: action

        required property string icon
        required property string label
        property bool emphasized: false
        signal clicked()

        implicitWidth: actionRow.implicitWidth + 22
        implicitHeight: 34
        activeFocusOnTab: enabled
        opacity: enabled ? 1 : ValoraMotion.disabledOpacity

        ValoraSurface {
            anchors.fill: parent
            surfaceRadius: ValoraTheme.radiusSmall
            raised: false
            active: action.emphasized
            hovered: actionMouse.containsMouse || action.activeFocus
            pressed: actionMouse.pressed
            interactive: true
            transparentIdle: !action.emphasized && !hovered
            hoverScale: 1
            pressedScale: 1
            showSheen: false
            border.color: action.emphasized ? ValoraTheme.accentBorder : hovered ? ValoraTheme.borderStrong : ValoraTheme.borderFaint

            RowLayout {
                id: actionRow
                anchors.centerIn: parent
                spacing: ValoraTheme.spacingSmall

                ValoraIcon {
                    text: action.icon
                    iconSize: 13
                    color: action.emphasized ? ValoraTheme.accent : ValoraTheme.textMuted
                }

                Text {
                    text: action.label
                    color: action.emphasized ? ValoraTheme.text : ValoraTheme.textMuted
                    font.pixelSize: 8
                    font.weight: Font.DemiBold
                }
            }
        }

        MouseArea {
            id: actionMouse
            anchors.fill: parent
            enabled: action.enabled
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: action.forceActiveFocus()
            onClicked: action.clicked()
        }

        Keys.onPressed: event => {
            if (action.enabled && (event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
                action.clicked()
                event.accepted = true
            }
        }
    }
}
