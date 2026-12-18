pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import qs.modules.valora.config

Item {
    id: root

    property var screen
    property bool shown: true

    readonly property bool compact: ValoraConfig.desktopWidgetsCompact || width < 1280
    readonly property int edge: compact ? 28 : 44
    readonly property int cardWidth: compact ? 226 : 278
    readonly property string layoutPreset: ValoraConfig.desktopWidgetsLayout
    readonly property string monitorName: String(root.screen?.name ?? "default")
    readonly property bool desktopEditActive: root.shown && !ValoraState.screenLocked
        && ValoraState.desktopWidgetEditMode
        && ValoraState.desktopWidgetEditScreenName === root.monitorName
    readonly property bool flying: root.shown && !ValoraState.screenLocked && ValoraConfig.desktopWidgetVela
        && !root.desktopEditActive && ValoraMotion.transformMotionEnabled
    Loader {
        active: root.flying
        z: 3
        anchors.fill: parent
        sourceComponent: Item {
            id: sky
            readonly property var home: ValoraConfig.desktopWidgetPlacement(root.monitorName, "vela")
            readonly property real margin: Math.min(width / 2, height / 2, 60 + 96 * insect.scale)
            property real px: width * (home?.x ?? 0.5)
            property real py: height * (home?.y ?? 0.4)
            property real vx: 0
            property real vy: 0
            property real destX: 0
            property real destY: 0
            property real heading: 0
            property real bank: 0
            property real elapsed: 0
            property real rest: 0
            property real glide: 0
            property real burst: 0
            property real speed: 170
            property bool seeking: false

            function fly(dt) {
                if (width <= 0 || height <= 0) return
                elapsed += dt
                rest = Math.max(0, rest - dt)
                glide = Math.max(0, glide - dt)
                burst -= dt
                if (!seeking && !rest) {
                    destX = margin + Math.random() * (width - 2 * margin)
                    destY = margin + Math.random() * (height - 2 * margin)
                    speed = Math.min(350, Math.max(140, width * 0.17)) * (0.72 + Math.random() * 0.58)
                    seeking = true
                    glide = 0
                    burst = 0.6
                }
                const dx = destX - px, dy = destY - py
                const distance = Math.hypot(dx, dy)
                if (seeking && distance < 24) {
                    seeking = false
                    rest = Math.random() < 0.38 ? 0.8 + Math.random() * 1.8 : 0
                }
                if (burst <= 0) {
                    glide = 0.14 + Math.random() * 0.28
                    burst = glide + 0.45 + Math.random() * 0.72
                }
                // Vary steering across the direction of travel, easing off near a landing.
                const turn = Math.min(1, distance / 140) * (0.48 * Math.sin(elapsed * 4.7) + 0.21 * Math.sin(elapsed * 8.3))
                const rate = seeking ? Math.min(speed, distance * 3.8) / Math.max(1, distance) : 0
                const response = 1 - Math.exp(-dt * (glide && seeking ? 2 : 7))
                vx += ((dx - dy * turn) * rate - vx) * response
                vy += ((dy + dx * turn) * rate + (glide && seeking ? 84 : 0) - vy) * response
                px = Math.max(margin, Math.min(width - margin, px + vx * dt))
                py = Math.max(margin, Math.min(height - margin, py + vy * dt))
                const angle = Math.atan2(vx, -vy) - heading
                const delta = Math.hypot(vx, vy) > 18 ? Math.atan2(Math.sin(angle), Math.cos(angle)) : 0
                heading += delta * (1 - Math.exp(-dt * 8))
                bank += (Math.max(-24, Math.min(24, delta * 32)) - bank) * response
            }

            FrameAnimation {
                running: sky.visible && !perch.running
                onTriggered: {
                    sky.fly(Math.min(0.05, frameTime))
                    if (sky.rest > 0 && Math.hypot(sky.vx, sky.vy) < 20)
                        perch.start()
                }
            }
            Timer {
                id: perch
                interval: 6000
                onTriggered: sky.rest = 0
            }
            ValoraDesktopVelaWidget {
                id: insect
                width: 154
                height: 138
                flutter: !perch.running
                airborne: true
                gliding: sky.glide > 0
                resting: sky.rest > 0
                effort: Math.min(1, Math.hypot(sky.vx, sky.vy) / 280)
                tilt: sky.bank
                scale: (0.5 + 0.07 * effort) * (sky.home?.size ?? 1)
                x: sky.px - width / 2
                y: sky.py - height / 2 - 3 * effort * Math.sin(beat)
                rotation: sky.heading * 180 / Math.PI
            }
        }
    }
    readonly property int editGridStep: 32

    Keys.onPressed: event => {
        if (root.desktopEditActive && event.key === Qt.Key_Escape) {
            ValoraState.desktopWidgetEditMode = false
            event.accepted = true
        }
    }

    readonly property var composition: ValoraConfig.sanitizeDesktopWidgetComposition(ValoraConfig.desktopWidgetComposition)
    readonly property var primaryWidgetIds: root.composition.primary
    readonly property var secondaryWidgetIds: root.composition.secondary

    // Expose exact input geometry to the desktop PanelWindow mask. The mask
    // covers only widgets, so empty wallpaper remains right-clickable.
    readonly property real railScale: ValoraConfig.desktopWidgetsScale
    readonly property real railOffsetX: (root.width - root.width * root.railScale) / 2
    readonly property real railOffsetY: (root.height - root.height * root.railScale) / 2
    readonly property rect primaryHitRect: Qt.rect(
        root.railOffsetX + primaryColumn.x * root.railScale,
        root.railOffsetY + primaryColumn.y * root.railScale,
        root.shown && root.layoutPreset !== "free" ? primaryColumn.width * root.railScale : 0,
        root.shown && root.layoutPreset !== "free" ? primaryColumn.height * root.railScale : 0)
    readonly property rect secondaryHitRect: Qt.rect(
        root.railOffsetX + secondaryColumn.x * root.railScale,
        root.railOffsetY + secondaryColumn.y * root.railScale,
        root.shown && root.layoutPreset !== "free" ? secondaryColumn.width * root.railScale : 0,
        root.shown && root.layoutPreset !== "free" ? secondaryColumn.height * root.railScale : 0)

    function freeHitRect(id: string): rect {
        if (!root.shown || root.layoutPreset !== "free" || (id === "vela" && root.flying))
            return Qt.rect(0, 0, 0, 0)
        const def = ValoraDesktopWidgetRegistry.definition(id)
        if (!def || !ValoraConfig[def.key])
            return Qt.rect(0, 0, 0, 0)
        const place = ValoraConfig.desktopWidgetPlacement(root.monitorName, id)
        const s = (place?.size ?? 1) * ValoraConfig.desktopWidgetsScale
        const faceWidth = Math.max(1, Math.min((root.width - 32) / Math.max(0.01, s),
            def.freeWidth ?? 280))
        const compactHeights = { clock: 154, context: 146, system: 122, motto: 40 }
        const faceHeight = root.compact ? (compactHeights[id] ?? def.freeHeight) : def.freeHeight
        const w = faceWidth * s
        const h = faceHeight * s
        return Qt.rect(
            Math.max(0, root.width - w) * (place?.x ?? 0),
            Math.max(0, root.height - h) * (place?.y ?? 0),
            w, h)
    }

    function openWidgetContext(widgetId: string, x: real, y: real): void {
        if (!root.shown || !root.screen || ValoraState.screenLocked)
            return
        ValoraState.desktopMenuScreen = root.screen
        ValoraState.desktopMenuX = x
        ValoraState.desktopMenuY = y
        ValoraState.desktopMenuWidgetId = widgetId
        ValoraState.desktopMenuWidgetMonitor = root.monitorName
        ValoraState.setPrimaryOpen("desktopMenu", true)
    }

    opacity: root.desktopEditActive ? 1 : (shown ? ValoraConfig.desktopWidgetsOpacity : 0)
    // In free mode the global scale is applied per widget, so coordinate
    // clamping still uses the physical monitor bounds, not a scaled canvas.
    scale: root.layoutPreset === "free" ? 1 : ValoraConfig.desktopWidgetsScale
    transformOrigin: Item.Center
    visible: opacity > 0

    Behavior on opacity {
        NumberAnimation {
            duration: ValoraMotion.standard
            easing.type: ValoraMotion.easeStandard
        }
    }

    // Free mode is additive. Keep the rail layout and its saved order intact
    // so returning to Balanced/Left/Right never changes previous preferences.
    Item {
        id: freeLayer
        anchors.fill: parent
        visible: root.layoutPreset === "free"

        Repeater {
            id: freeWidgets
            model: ValoraDesktopWidgetRegistry.widgetIds

            delegate: Item {
                id: placedWidget
                required property var modelData

                readonly property string widgetId: String(modelData)
                readonly property var definition: ValoraDesktopWidgetRegistry.definition(widgetId)
                readonly property var placement: ValoraConfig.desktopWidgetPlacement(root.monitorName, widgetId)
                readonly property real itemSize: placement?.size ?? 1
                property bool editingInteraction: false
                property real workingX: 0
                property real workingY: 0
                property real workingSize: 1
                property real pointerStartX: 0
                property real pointerStartY: 0
                property real originX: 0
                property real originY: 0
                property real originSize: 1
                property real resizeReferenceWidth: 1
                property real resizeReferenceHeight: 1

                readonly property bool editMode: root.desktopEditActive
                readonly property bool selected: ValoraState.desktopWidgetEditWidgetId === widgetId
                readonly property real renderedScale: (editingInteraction ? workingSize : itemSize)
                    * ValoraConfig.desktopWidgetsScale
                readonly property real travelX: Math.max(0, root.width - width * renderedScale)
                readonly property real travelY: Math.max(0, root.height - height * renderedScale)

                width: Math.max(1, Math.min(
                    (root.width - 32) / Math.max(0.01, renderedScale),
                    definition?.freeWidth ?? 280))
                height: widgetContent.implicitHeight
                scale: renderedScale
                transformOrigin: Item.TopLeft
                x: editingInteraction ? workingX : travelX * (placement?.x ?? 0)
                y: editingInteraction ? workingY : travelY * (placement?.y ?? 0)
                z: editMode && selected ? 5 : 1

                function beginInteraction(px: real, py: real): void {
                    if (editGridLoader.item) editGridLoader.item.category = -1
                    ValoraState.desktopWidgetEditWidgetId = widgetId
                    workingX = x
                    workingY = y
                    workingSize = itemSize
                    pointerStartX = px
                    pointerStartY = py
                    originX = x
                    originY = y
                    originSize = itemSize
                    resizeReferenceWidth = Math.max(1, width * renderedScale)
                    resizeReferenceHeight = Math.max(1, height * renderedScale)
                    editingInteraction = true
                    root.forceActiveFocus()
                }

                function moveTo(px: real, py: real): void {
                    if (!editingInteraction)
                        return
                    workingX = Math.max(0, Math.min(travelX, originX + px - pointerStartX))
                    workingY = Math.max(0, Math.min(travelY, originY + py - pointerStartY))
                }

                function resizeTo(px: real, py: real): void {
                    if (!editingInteraction)
                        return
                    const dx = (px - pointerStartX) / resizeReferenceWidth
                    const dy = (py - pointerStartY) / resizeReferenceHeight
                    const delta = Math.abs(dx) >= Math.abs(dy) ? dx : dy
                    workingSize = Math.max(0.65, Math.min(1.4, originSize * (1 + delta)))
                    workingX = Math.max(0, Math.min(travelX, originX))
                    workingY = Math.max(0, Math.min(travelY, originY))
                }

                function finishInteraction(): void {
                    if (!editingInteraction)
                        return
                    const snapX = !editGridLoader.item?.gridVisible ? workingX : Math.max(0, Math.min(travelX,
                        Math.round(workingX / root.editGridStep) * root.editGridStep))
                    const snapY = !editGridLoader.item?.gridVisible ? workingY : Math.max(0, Math.min(travelY,
                        Math.round(workingY / root.editGridStep) * root.editGridStep))
                    const xFraction = travelX > 0 ? snapX / travelX : 0
                    const yFraction = travelY > 0 ? snapY / travelY : 0
                    ValoraConfig.setDesktopWidgetPlacement(root.monitorName, widgetId,
                        xFraction, yFraction, workingSize)
                    editingInteraction = false
                }

                ValoraDesktopWidgetHost {
                    id: widgetContent
                    anchors.left: parent.left
                    anchors.right: parent.right
                    widgetId: placedWidget.widgetId
                    compact: root.compact
                    shown: root.shown && root.layoutPreset === "free" && !(root.flying && placedWidget.widgetId === "vela")
                    onWidgetMenuRequested: (id, px, py) => root.openWidgetContext(id, px, py)
                }

                // The edit handles belong to the actual widget, never a proxy
                // in a settings or gallery window.
                Rectangle {
                    anchors.fill: parent
                    visible: placedWidget.editMode && widgetContent.visible
                    radius: 12
                    color: "transparent"
                    border.width: placedWidget.selected ? 2 : 0
                    border.color: placedWidget.selected ? ValoraTheme.accent : ValoraTheme.accentBorder
                    z: 7

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton
                        cursorShape: Qt.SizeAllCursor
                        onPressed: mouse => {
                            const p = mapToItem(root, mouse.x, mouse.y)
                            placedWidget.beginInteraction(p.x, p.y)
                        }
                        onPositionChanged: mouse => {
                            if (!pressed)
                                return
                            const p = mapToItem(root, mouse.x, mouse.y)
                            placedWidget.moveTo(p.x, p.y)
                        }
                        onReleased: placedWidget.finishInteraction()
                        onCanceled: placedWidget.editingInteraction = false
                    }

                    Rectangle {
                        visible: placedWidget.selected
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        width: 25
                        height: 25
                        radius: 8
                        color: ValoraTheme.accent
                        border.color: ValoraTheme.surfaceDeep

                        ValoraIcon {
                            anchors.centerIn: parent
                            text: "open_in_full"
                            iconSize: 14
                            color: ValoraTheme.background
                        }

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.SizeFDiagCursor
                            onPressed: mouse => {
                                const p = mapToItem(root, mouse.x, mouse.y)
                                placedWidget.beginInteraction(p.x, p.y)
                            }
                            onPositionChanged: mouse => {
                                if (!pressed)
                                    return
                                const p = mapToItem(root, mouse.x, mouse.y)
                                placedWidget.resizeTo(p.x, p.y)
                            }
                            onReleased: placedWidget.finishInteraction()
                            onCanceled: placedWidget.editingInteraction = false
                        }
                    }
                }
            }
        }

        // The grid is completely unloaded outside editing sessions, so
        // normal desktop rendering does not keep a fullscreen QML grid alive.
        Loader {
            id: editGridLoader
            anchors.fill: parent
            z: 30
            active: root.desktopEditActive
            visible: active
            // Loading by URL avoids a hard QML type dependency during shell
            // startup. A missing/broken edit-only file must not crash Valora.
            source: active ? Qt.resolvedUrl("ValoraDesktopEditGrid.qml") : ""

            onStatusChanged: {
                if (status === Loader.Error && root.desktopEditActive) {
                    console.warn("[Valora] Desktop grid failed to load; leaving edit mode")
                    ValoraState.desktopWidgetEditMode = false
                }
            }
        }

        Binding {
            target: editGridLoader.item
            property: "selectedItem"
            value: {
                const index = ValoraDesktopWidgetRegistry.widgetIds.indexOf(ValoraState.desktopWidgetEditWidgetId)
                return index >= 0 && index < freeWidgets.count ? freeWidgets.itemAt(index) : null
            }
            when: editGridLoader.item !== null
        }

        Binding {
            target: editGridLoader.item
            property: "editing"
            value: root.desktopEditActive
            when: editGridLoader.item !== null
        }

        Binding {
            target: editGridLoader.item
            property: "monitorName"
            value: root.monitorName
            when: editGridLoader.item !== null
        }

        Connections {
            target: editGridLoader.item
            ignoreUnknownSignals: true
            function onDoneRequested(): void {
                ValoraState.desktopWidgetEditMode = false
            }
        }
    }

    ColumnLayout {
        id: primaryColumn
        visible: root.layoutPreset !== "free"

        x: root.layoutPreset === "right" ? parent.width - width - root.edge : root.edge
        y: root.compact ? 68 : 82
        width: Math.min(root.compact ? 350 : 480, parent.width * 0.42)
        spacing: root.compact ? 8 : 9

        Repeater {
            model: root.primaryWidgetIds

            delegate: ValoraDesktopWidgetHost {
                required property var modelData

                widgetId: String(modelData)
                compact: root.compact
                shown: root.shown && root.layoutPreset !== "free" && !(root.flying && widgetId === "vela")
                onWidgetMenuRequested: (id, x, y) => root.openWidgetContext(id, x, y)
            }
        }
    }

    ColumnLayout {
        id: secondaryColumn
        visible: root.layoutPreset !== "free"

        x: root.layoutPreset === "left" ? root.edge : parent.width - width - root.edge
        y: root.layoutPreset === "balanced"
            ? parent.height - height - (ValoraConfig.dockEnabled ? (root.compact ? 96 : 112) : root.edge)
            : Math.min(parent.height - height - root.edge, primaryColumn.y + primaryColumn.height + 12)
        width: root.cardWidth
        spacing: 8

        Repeater {
            model: root.secondaryWidgetIds

            delegate: ValoraDesktopWidgetHost {
                required property var modelData

                widgetId: String(modelData)
                compact: root.compact
                shown: root.shown && root.layoutPreset !== "free" && !(root.flying && widgetId === "vela")
                onWidgetMenuRequested: (id, x, y) => root.openWidgetContext(id, x, y)
            }
        }
    }
}
