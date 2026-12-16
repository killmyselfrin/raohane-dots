pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

import qs.modules.valora.config
import qs.modules.valora.services

Scope {
    id: root

    function monitorSnapshot(): var {
        return Quickshell.screens.map(screen => {
            const monitor = Hyprland.monitorFor(screen)
            const specialName = String(monitor?.lastIpcObject?.specialWorkspace?.name ?? "")
            return {
                name: String(screen.name ?? ""),
                width: Number(screen.width ?? 0),
                height: Number(screen.height ?? 0),
                workspace: Number(monitor?.activeWorkspace?.id ?? 0),
                fullscreen: Boolean(monitor?.activeWorkspace?.hasFullscreen ?? false),
                specialWorkspace: specialName
            }
        })
    }

    function phase4Snapshot(): var {
        return {
            ready: ValoraConfig.ready,
            monitors: root.monitorSnapshot(),
            focusedMonitor: String(Hyprland.focusedMonitor?.name ?? ""),
            scenes: {
                ready: ValoraScenes.ready,
                selected: ValoraScenes.selectedSceneId,
                active: ValoraScenes.activeSceneId,
                source: ValoraScenes.activationSource,
                activeAppId: ValoraScenes.activeAppId,
                autoSwitch: ValoraScenes.autoSwitchEnabled,
                autoScene: ValoraScenes.autoSceneActive,
                autoSourceAppId: ValoraScenes.autoSourceAppId,
                activeRule: ValoraScenes.activeRule,
                manualOverride: ValoraScenes.manualOverride,
                policy: ValoraScenes.activePolicy
            },
            bar: {
                open: ValoraState.barOpen,
                vertical: ValoraConfig.barVertical,
                autoHide: ValoraConfig.barAutoHide,
                showOnSuper: ValoraConfig.barShowOnSuper
            },
            controlCenter: {
                open: ValoraState.controlCenterOpen,
                dnd: ValoraNotifications.silent
            },
            quickControls: {
                wifi: {
                    enabled: ValoraNetwork.wifiEnabled,
                    connected: ValoraNetwork.wifiConnected,
                    busy: ValoraNetwork.wifiBusy,
                    error: ValoraNetwork.wifiToggleError
                },
                bluetooth: {
                    available: ValoraBluetooth.available,
                    enabled: ValoraBluetooth.enabled,
                    connected: ValoraBluetooth.connected,
                    busy: ValoraBluetooth.busy,
                    error: ValoraBluetooth.lastError
                },
                easyEffects: {
                    available: ValoraEasyEffects.available,
                    active: ValoraEasyEffects.active,
                    busy: ValoraEasyEffects.busy,
                    error: ValoraEasyEffects.lastError
                },
                keepAwake: ValoraIdle.inhibit
            },
            performance: {
                gameMode: ValoraPerformance.gameModeActive,
                busy: ValoraPerformance.busy,
                error: ValoraPerformance.lastError
            },
            context: {
                mode: ValoraContext.mode,
                title: ValoraContext.title,
                detail: ValoraContext.detail,
                tone: ValoraContext.eventTone,
                progress: ValoraContext.eventProgress,
                scene: ValoraContext.sceneId,
                sceneAutomatic: ValoraContext.sceneAutomatic,
                sceneSourceAppId: ValoraContext.sceneSourceAppId,
                sceneRulePattern: ValoraContext.sceneRulePattern,
                sceneRuleMatch: ValoraContext.sceneRuleMatch
            },
            lock: {
                locked: ValoraState.screenLocked
            },
            settings: {
                open: ValoraState.settingsOpen
            },
            tasks: {
                open: ValoraState.taskManagerOpen,
                busy: ValoraProcesses.busy,
                processCount: ValoraProcesses.processes.length,
                generation: ValoraProcesses.generation
            },
            media: {
                available: ValoraMedia.available,
                playing: ValoraMedia.isPlaying,
                title: ValoraMedia.title,
                artist: ValoraMedia.artist,
                player: ValoraMedia.playerName
            },
            lyrics: {
                loading: ValoraLyrics.loading,
                available: ValoraLyrics.available,
                synced: ValoraLyrics.syncedAvailable,
                status: ValoraLyrics.debugStatus,
                error: ValoraLyrics.errorText
            },
            chrome: {
                frameEnabled: ValoraConfig.frameEnabled,
                roundingMode: ValoraConfig.screenRoundingMode,
                hotCornersEnabled: ValoraConfig.hotCornersEnabled,
                overlayOpen: ValoraState.overlayOpen,
                oskOpen: ValoraState.oskOpen,
                dropShelfOpen: ValoraDropShelf.open
            },
            capture: {
                regionSelectorOpen: ValoraState.regionSelectorOpen,
                screenTranslatorOpen: ValoraState.screenTranslatorOpen,
                recorder: {
                    available: ValoraRecorder.available,
                    recording: ValoraRecorder.recording,
                    owned: ValoraRecorder.ownedRecording,
                    mode: ValoraRecorder.captureMode,
                    sound: ValoraRecorder.captureSound,
                    elapsed: ValoraRecorder.elapsedSeconds,
                    error: ValoraRecorder.lastError
                }
            }
        }
    }

    IpcHandler {
        target: "runtime"

        function phase4(): string {
            return JSON.stringify(root.phase4Snapshot())
        }

        function monitors(): string {
            return JSON.stringify(root.monitorSnapshot())
        }

        function ready(): string {
            return ValoraConfig.ready ? "ready" : "loading"
        }
    }
}
