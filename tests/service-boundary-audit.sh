#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail() {
  printf 'valora-service-audit: %s\n' "$*" >&2
  exit 1
}

MODULE=modules/valora/services
QMLDIR="$MODULE/qmldir"
CONFIG_MODULE=modules/valora/config
FAMILY=panelFamilies/ValoraFamily.qml
SEARCH="$MODULE/ValoraSearch.qml"
SESSION="$MODULE/ValoraSession.qml"
PROCESSES="$MODULE/ValoraProcesses.qml"
PROCESS_SNAPSHOT=scripts/process-snapshot.py
TASK_MANAGER=modules/valora/ValoraTaskManager.qml
SURFACE_ROUTER=modules/valora/ValoraSurfaceRouter.qml
AUDIO="$MODULE/ValoraAudio.qml"
PRIVACY=modules/valora/ValoraPrivacy.qml
EASY_EFFECTS="$MODULE/ValoraEasyEffects.qml"
PERFORMANCE="$MODULE/ValoraPerformance.qml"
CONTROL_CENTER=modules/valora/ValoraControlCenter.qml
QUICK_CONTROLS=modules/valora/ValoraQuickControls.qml
QUICK_TILE=modules/valora/ValoraQuickControlTile.qml
AUTOSTART_SCRIPT=scripts/autostart.sh
RECORDER=scripts/videos/record.sh
CLI=scripts/valora
FEATURES=install/arch/features.txt
REQUIRED=install/arch/required.txt

for path in \
  "$QMLDIR" "$CONFIG_MODULE/qmldir" "$CONFIG_MODULE/ValoraConfig.qml" \
  "$SEARCH" "$SESSION" "$PROCESSES" "$PROCESS_SNAPSHOT" "$TASK_MANAGER" "$SURFACE_ROUTER" "$AUDIO" "$PRIVACY" "$EASY_EFFECTS" "$PERFORMANCE" \
  "$CONTROL_CENTER" "$QUICK_CONTROLS" "$QUICK_TILE" "$AUTOSTART_SCRIPT" "$RECORDER" "$CLI" \
  "$FEATURES" "$REQUIRED"; do
  [[ -f "$path" ]] || fail "missing native service/runtime path: $path"
done

rg -q '^singleton ValoraConfig .*ValoraConfig.qml$' "$CONFIG_MODULE/qmldir" \
  || fail 'ValoraConfig is not registered in the native config module'
if rg -n '^import qs$|modules\.common|JsonAdapter|\bConfig\.' "$CONFIG_MODULE/ValoraConfig.qml"; then
  fail 'ValoraConfig depends on inherited config/common framework'
fi

require_service() {
  local name="$1"
  local backend_pattern="$2"
  local file="$MODULE/$name.qml"
  [[ -f "$file" ]] || fail "$file is missing"
  rg -q "^singleton ${name} .*${name}\.qml$" "$QMLDIR" \
    || fail "$name is not registered in native services"
  rg -q "$backend_pattern" "$file" \
    || fail "$name lost direct system/Quickshell backend: $backend_pattern"
}

require_service ValoraMedia 'Quickshell\.Services\.Mpris'
require_service ValoraBluetooth 'Quickshell\.Bluetooth'
require_service ValoraAudio 'Quickshell\.Services\.Pipewire'
require_service ValoraNetwork '\bnmcli\b'
require_service ValoraDisplay 'brightnessctl|ddcutil|hyprsunset'
require_service ValoraNotifications 'Quickshell\.Services\.Notifications'
require_service ValoraWallpapers 'Qt\.labs\.folderlistmodel'
require_service ValoraSession 'hyprctl.*dispatch.*exit'
require_service ValoraSessionWarnings 'pacman|/var/lib/pacman/db\.lck'
require_service ValoraSystemInfo '/etc/os-release'
require_service ValoraSearch 'DesktopEntries'
require_service ValoraProcesses 'process-snapshot\.py'
require_service ValoraIdle 'IdleInhibitor'
require_service ValoraEasyEffects 'easyeffects'
require_service ValoraPerformance '\bhyprctl\b'
require_service ValoraYdotool 'ydotool'
require_service ValoraDropShelf 'wl-copy --type text/uri-list'
require_service ValoraAutostart 'scripts/autostart\.sh'

for package in bluez-utils brightnessctl ddcutil hyprsunset easyeffects ydotool libqalculate; do
  rg -q "^${package}$" "$FEATURES" \
    || fail "native service/backend package missing from feature manifest: $package"
done
if rg -q '^btop$' "$FEATURES"; then
  fail 'retired external Task Manager dependency btop is still required by the feature manifest'
fi

# Native Task Manager: the QML service launches a low-overhead Python helper
# which samples procfs directly. It intentionally keeps qs/quickshell visible so
# the Task Manager can diagnose Valora itself and distinguish browser/helper
# process roles without spawning procps tools. Collection remains on-demand and
# destructive actions stay explicit.
rg -q '^singleton ValoraProcesses .*ValoraProcesses.qml$' "$QMLDIR" \
  || fail 'ValoraProcesses is not registered in native services'
for contract in \
  'process-snapshot\.py' \
  'property var processes:' \
  'property bool busy:' \
  'readonly property int minimumRefreshInterval:' \
  'function refresh\(\): void' \
  'function terminate\(pids\): void' \
  'function forceKill\(pids\): void'; do
  rg -q "$contract" "$PROCESSES" || fail "native process service lost contract: $contract"
done
for contract in \
  'PROC = Path\("/proc"\)' \
  'SELF_PID = os\.getpid\(\)' \
  'SAMPLE_INTERVAL = 0\.22' \
  'def read_cpu_baseline\(' \
  'def read_process\(' \
  'cpu_percent = \(delta_ticks / CLK_TCK\) / wall_seconds \* 100\.0'; do
  rg -q "$contract" "$PROCESS_SNAPSHOT" || fail "procfs snapshot helper lost contract: $contract"
done
if rg -n '\bps[[:space:]]+-|subprocess.*\bps\b|command:[[:space:]]*\[[^]]*"ps"' "$PROCESSES" "$PROCESS_SNAPSHOT"; then
  fail 'native Task Manager regressed to procps process-table collection'
fi
if rg -n 'Timer[[:space:]]*\{[^}]*repeat:[[:space:]]*true' "$PROCESSES"; then
  fail 'process service contains permanent background polling'
fi
python3 - "$PROCESS_SNAPSHOT" <<'PY'
import pathlib
import sys
path = pathlib.Path(sys.argv[1])
compile(path.read_text(encoding="utf-8"), str(path), "exec")
PY

# The Task Manager presentation owns grouping, a 3-second refresh cadence
# (matching the 2.8-second service throttle) and destructive
# confirmation. Its IPC/global shortcut entrypoints live in the resident surface
# router so the heavyweight UI graph can be destroyed while closed.
for contract in \
  'ValoraProcesses\.' \
  'running:[[:space:]]*ValoraState\.taskManagerOpen' \
  'interval:[[:space:]]*3000' \
  'function prepareOpen\(\): void' \
  'Component\.onCompleted:' \
  'pendingAction' \
  'requestSignal\(' \
  'ValoraState\.setPrimaryOpen\("taskManager", false\)'; do
  rg -q "$contract" "$TASK_MANAGER" || fail "native Task Manager lost UI/safety contract: $contract"
done
for contract in \
  'target:[[:space:]]*"taskManager"' \
  'function toggle\(\): void.*ValoraState\.togglePrimary\("taskManager"\)' \
  'function open\(\): void.*ValoraState\.setPrimaryOpen\("taskManager", true\)' \
  'function close\(\): void.*ValoraState\.setPrimaryOpen\("taskManager", false\)' \
  'function refresh\(\): void.*ValoraProcesses\.refresh\(\)' \
  'name:[[:space:]]*"taskManagerToggle"'; do
  rg -q "$contract" "$SURFACE_ROUTER" || fail "resident surface router lost Task Manager entrypoint: $contract"
done
if rg -n 'target:[[:space:]]*"taskManager"|name:[[:space:]]*"taskManagerToggle"' "$TASK_MANAGER"; then
  fail 'on-demand Task Manager still owns resident IPC or shortcut entrypoints'
fi
rg -q '^ValoraTaskManager .*ValoraTaskManager.qml$' modules/valora/qmldir \
  || fail 'ValoraTaskManager is not registered in native UI module'
rg -q 'component:[[:space:]]*ValoraTaskManager[[:space:]]*\{' "$FAMILY" \
  || fail 'ValoraFamily does not load native Task Manager'
rg -q 'taskManagerCommand' "$SESSION" \
  || fail 'custom Task Manager command override was lost'
rg -q 'ipc", "call", "taskManager", "open"' "$SESSION" \
  || fail 'Session does not route default Task Manager action to native IPC'
if rg -n 'command -v (btop|htop)|exec (btop|htop|top)' "$SESSION"; then
  fail 'Session still contains the retired terminal Task Manager fallback'
fi

# Audio and privacy consume Quickshell's in-process PipeWire graph directly.
# No Valora-owned pw-mon, wpctl or pw-dump watcher is allowed back into the
# runtime: default devices, volume, mute, capture nodes and active links all
# come from the native graph and are bound only where extended data is needed.
[[ ! -e "$MODULE/ValoraPipeWire.qml" ]] \
  || fail 'retired ValoraPipeWire subprocess watcher returned'
if rg -n '^singleton ValoraPipeWire ' "$QMLDIR"; then
  fail 'retired ValoraPipeWire singleton is still registered'
fi
for path in "$AUDIO" "$PRIVACY"; do
  rg -q '^import Quickshell\.Services\.Pipewire$' "$path" \
    || fail "$path does not use native Quickshell PipeWire"
  rg -q 'PwObjectTracker[[:space:]]*\{' "$path" \
    || fail "$path does not bind the native PipeWire objects it reads"
  if rg -n '\b(pw-mon|pw-dump|wpctl)\b|ValoraPipeWire\.|Quickshell\.Io|Process[[:space:]]*\{|Timer[[:space:]]*\{' "$path"; then
    fail "$path regressed to subprocess or polling based PipeWire state"
  fi
done
for contract in \
  'Pipewire\.defaultAudioSink' \
  'Pipewire\.defaultAudioSource' \
  'Pipewire\.preferredDefaultAudioSink[[:space:]]*=' \
  'Pipewire\.preferredDefaultAudioSource[[:space:]]*='; do
  rg -q "$contract" "$AUDIO" || fail "audio lost native PipeWire contract: $contract"
done
for contract in \
  'Pipewire\.nodes\.values' \
  'Pipewire\.linkGroups\.values' \
  'PwLinkState\.Active'; do
  rg -q "$contract" "$PRIVACY" || fail "privacy lost native PipeWire contract: $contract"
done
rg -q '^pipewire$' "$REQUIRED" \
  || fail 'native PipeWire integration requires pipewire in the required manifest'

# EasyEffects state is only needed when its controls are surfaced. Actions are
# asynchronous and are accepted only after a one-shot real process-state probe.
if rg -n 'interval:[[:space:]]*5000|running:[[:space:]]*root\.available' "$EASY_EFFECTS"; then
  fail 'EasyEffects service regressed to permanent background state polling'
fi
rg -q 'ValoraEasyEffects\.refresh\(\)' "$CONTROL_CENTER" \
  || fail 'Control Center no longer refreshes EasyEffects state on demand'
for contract in \
  'function requestActive\(value: bool\): void' \
  'id:[[:space:]]*actionProcess' \
  'id:[[:space:]]*verifyTimer' \
  'onTriggered:[[:space:]]*root\.fetchActiveState\(\)' \
  'function finishVerification\(\): void' \
  'signal activeApplied\(bool enabled\)'; do
  rg -q "$contract" "$EASY_EFFECTS" \
    || fail "EasyEffects lost verified action contract: $contract"
done

# Game Mode is compositor state owned by the native performance service and is
# refreshed when Control Center is surfaced. A short cache prevents rapid panel
# toggles from repeatedly spawning hyprctl probes; post-action verification can
# explicitly bypass the cache.
rg -q 'function refreshGameMode\(force\): void' "$PERFORMANCE" \
  || fail 'ValoraPerformance lost throttled on-demand Game Mode refresh'
rg -q 'readonly property int minimumRefreshInterval:[[:space:]]*6000' "$PERFORMANCE" \
  || fail 'Game Mode refresh cooldown is missing or too aggressive'
for guard in 'gameModeProbe\.running' 'gameModeCommand\.running' 'legacyGameModeCommand\.running'; do
  rg -q "$guard" "$PERFORMANCE" \
    || fail "Game Mode refresh lost transaction guard: $guard"
done
rg -q 'ValoraPerformance\.refreshGameMode\(\)' "$CONTROL_CENTER" \
  || fail 'Control Center no longer refreshes Game Mode when opened'
rg -q 'ValoraPerformance\.setGameMode\(false\)' "$QUICK_TILE" \
  || fail 'Game Mode reset bypasses native performance service'
rg -q 'ValoraPerformance\.toggleGameMode\(\)' "$QUICK_TILE" \
  || fail 'Game Mode toggle bypasses native performance service'
rg -q 'signal gameModeApplied\(bool enabled\)' "$PERFORMANCE" \
  || fail 'Game Mode service lost confirmed-state signal'
rg -q 'root\.gameModeActive[[:space:]]*===[[:space:]]*root\.requestedGameMode' "$PERFORMANCE" \
  || fail 'Game Mode service no longer verifies the compositor state'
if rg -n '\bhyprctl\b' "$QUICK_CONTROLS" "$QUICK_TILE"; then
  fail 'Quick Controls bypasses ValoraPerformance for compositor state'
fi
if rg -n '^[[:space:]]*running:[[:space:]]*true[[:space:]]*$' "$PERFORMANCE"; then
  fail 'ValoraPerformance contains an unconditional background Process/Timer'
fi

# Quick Controls host owns sliders/pickers. Registry-backed tile renderer owns
# per-tile service state and actions.
rg -q 'ValoraQuickControlTile[[:space:]]*\{' "$QUICK_CONTROLS" \
  || fail 'Quick Controls host no longer composes registry-backed tile renderer'
rg -q 'ValoraQuickControlRegistry\.sanitizeLayout' "$QUICK_CONTROLS" \
  || fail 'Quick Controls host no longer validates tile layout through registry'
for pair in \
  'modules/valora/ValoraContext.qml:ValoraMedia\.' \
  'modules/valora/ValoraMediaOverlay.qml:ValoraMedia\.' \
  'modules/valora/ValoraQuickControls.qml:ValoraAudio\.' \
  'modules/valora/ValoraQuickControls.qml:ValoraDisplay\.' \
  'modules/valora/ValoraQuickControlTile.qml:ValoraBluetooth\.' \
  'modules/valora/ValoraQuickControlTile.qml:ValoraNetwork\.' \
  'modules/valora/ValoraQuickControlTile.qml:ValoraDisplay\.' \
  'modules/valora/ValoraQuickControlTile.qml:ValoraIdle\.' \
  'modules/valora/ValoraQuickControlTile.qml:ValoraEasyEffects\.' \
  'modules/valora/ValoraQuickControlTile.qml:ValoraPerformance\.' \
  'modules/valora/ValoraOsd.qml:ValoraAudio\.' \
  'modules/valora/ValoraOsd.qml:ValoraDisplay\.' \
  'modules/valora/ValoraLauncher.qml:ValoraSearch\.' \
  'modules/valora/ValoraTaskManager.qml:ValoraProcesses\.' \
  'modules/valora/ValoraWallpaperSelector.qml:ValoraWallpapers\.'; do
  file="${pair%%:*}"
  pattern="${pair#*:}"
  rg -q "$pattern" "$file" || fail "$file lost native service dependency: $pattern"
done

for surface in ValoraNotificationCenter.qml ValoraNotificationPopup.qml ValoraNotificationCard.qml; do
  rg -q 'ValoraNotifications\.' "modules/valora/$surface" \
    || fail "$surface does not consume ValoraNotifications"
done

if rg -n \
  '\bMprisController\b|\bBluetoothStatus\.|(^|[^A-Za-z])Audio\.|(^|[^A-Za-z])Network\.|(^|[^A-Za-z])Brightness\.|(^|[^A-Za-z])Hyprsunset\.|(^|[^A-Za-z])Idle\.|(^|[^A-Za-z])EasyEffects\.' \
  modules/valora/ValoraContext.qml \
  modules/valora/ValoraMediaOverlay.qml \
  modules/valora/ValoraQuickControls.qml \
  modules/valora/ValoraQuickControlTile.qml \
  modules/valora/ValoraOsd.qml; then
  fail 'active Valora surfaces reference inherited service APIs'
fi

if rg -n '\bLauncherSearch\b|\bLauncherSearchResult\b|\bAppSearch\b|qs\.modules\.common\.models' modules/valora/ValoraLauncher.qml; then
  fail 'ValoraLauncher regressed to inherited search model'
fi
if rg -n '^import qs$|^import qs\.services|modules\.common|LauncherSearch|AppSearch|StringUtils|Fuzzy\.' "$SEARCH"; then
  fail 'ValoraSearch depends on inherited search/common services'
fi

# Launcher modes advertised by the UI must have real native backends.
rg -q 'calculator\.command = \["qalc", "-t", expression\]' "$SEARCH" \
  || fail 'launcher calculator no longer uses qalc backend'
rg -q '"libqalculate"|^libqalculate$' "$FEATURES" \
  || fail 'launcher calculator backend package is missing'
rg -q '\["qs", "-c", "valora", "ipc", "call", "lock", "activate"\]' "$SEARCH" \
  || fail 'launcher lock action does not route to native Valora lock IPC'
if rg -n 'loginctl[" ,]+lock-session' "$SEARCH"; then
  fail 'launcher lock action regressed to logind instead of native WlSessionLock'
fi
for contract in '\bcliphist list\b' '\bcliphist decode\b' '\bwl-copy\b'; do
  rg -q "$contract" "$SEARCH" || fail "launcher clipboard mode lost backend contract: $contract"
done

# Doctor must report the same native feature backends that the product invokes.
for probe in \
  'check_cmd pw-mon pipewire' \
  'check_cmd bluetoothctl bluez-utils optional' \
  'check_cmd blueman-manager blueman optional' \
  'check_cmd nm-connection-editor network-manager-applet optional' \
  'check_cmd brightnessctl brightnessctl optional' \
  'check_cmd ddcutil ddcutil optional' \
  'check_cmd hyprsunset hyprsunset optional' \
  'check_cmd grim grim optional' \
  'check_cmd slurp slurp optional' \
  'check_cmd wf-recorder wf-recorder optional' \
  'check_cmd wl-copy wl-clipboard optional' \
  'check_cmd cliphist cliphist optional' \
  'check_cmd ffmpeg ffmpeg optional' \
  'check_cmd magick imagemagick optional' \
  'check_cmd notify-send libnotify optional' \
  'check_cmd tesseract tesseract optional' \
  'check_cmd trans translate-shell optional' \
  'check_cmd ydotool ydotool optional' \
  'check_cmd ydotoold ydotool optional' \
  'check_cmd qalc libqalculate optional' \
  'check_cmd easyeffects easyeffects optional' \
  'check_cmd fprintd-list fprintd optional'; do
  rg -Fq "$probe" "$CLI" || fail "doctor deps lost native backend probe: $probe"
done
if rg -n 'check_cmd (cava|ffplay|btop)\b' "$CLI"; then
  fail 'doctor deps still advertises retired/non-runtime cava, ffplay or btop probes'
fi

for service in ValoraSession.qml ValoraDisplay.qml ValoraWallpapers.qml; do
  rg -q 'qs\.modules\.valora\.config' "$MODULE/$service" \
    || fail "$service does not consume native config"
  if rg -n '\bConfig\.' "$MODULE/$service"; then
    fail "$service still consumes inherited Config"
  fi
done

for contract in \
  'HYPRLAND_INSTANCE_SIGNATURE' \
  'valora-autostart-' \
  'setsid bash -lc' \
  'run|rerun|reset|status|config'; do
  rg -q "$contract" "$AUTOSTART_SCRIPT" \
    || fail "native autostart backend lost session contract: $contract"
done
rg -q 'ValoraAutostart\.runOnce\(\)' "$FAMILY" \
  || fail 'ValoraFamily no longer starts the native autostart service'
rg -q '^import qs\.modules\.valora\.services$' "$FAMILY" \
  || fail 'ValoraFamily does not import native services for autostart'
bash -n "$AUTOSTART_SCRIPT"

if rg -n 'illogical-impulse|valora/config\.json|CONFIG_FILE=.*/config\.json' "$RECORDER"; then
  fail 'native recorder still reads a retired compatibility config'
fi
for contract in \
  'VALORA_RECORDING_DIR' \
  'xdg-user-dir VIDEOS' \
  '\bwf-recorder\b' \
  '\bslurp\b' \
  '\bhyprctl\b' \
  '\bpactl\b'; do
  rg -q "$contract" "$RECORDER" \
    || fail "native recorder lost runtime contract: $contract"
done
for package in wf-recorder slurp libpulse; do
  rg -q "^${package}$" "$FEATURES" \
    || fail "recorder backend package missing from feature manifest: $package"
done
rg -q '^xdg-user-dirs$' "$REQUIRED" \
  || fail 'recorder XDG Videos fallback requires xdg-user-dirs'
bash -n "$RECORDER"

if [[ -e modules/valora/ValoraLegacyBridge.qml ]]; then
  fail 'retired compatibility bridge returned to the native runtime tree'
fi
if rg -n '\bValoraLegacyBridge\b' "$FAMILY" modules/valora/qmldir; then
  fail 'active runtime references the retired compatibility bridge'
fi


# Credentials belong on the child pipe. Transient notifications must never
# be serialized while waiting for the popup timeout.
network=modules/valora/services/ValoraNetwork.qml
rg -Fq '"--ask"' "$network" && rg -Fq 'networkConnect.write(secret' "$network" \
  || fail 'Wi-Fi password must be passed on standard input'
if rg 'command.push\("password"|connect.*"password", secret' "$network"; then
  fail 'Wi-Fi secret exposed in process arguments'
fi
rg -Fq 'filter(entry => !entry.isTransient).map(root.serializable)' modules/valora/services/ValoraNotifications.qml \
  || fail 'transient notifications can reach the history file'
printf 'valora-service-audit: native services, procfs Task Manager, native PipeWire graph ownership, throttled Game Mode state, registry-backed Quick Controls, verified EasyEffects actions, launcher modes, doctor probes, recorder and autostart contracts are valid\n'
