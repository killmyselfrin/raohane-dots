#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
RUNTIME="$CONFIG_HOME/quickshell/valora"
BIN_DIR="${HOME}/.local/bin"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
APPLICATIONS_DIR="$DATA_HOME/applications"
ICON_THEME_DIR="$DATA_HOME/icons/hicolor"
APP_ICON_DIR="$ICON_THEME_DIR/scalable/apps"
SYSTEMD_DIR="$CONFIG_HOME/systemd/user"
HYPR_DIR="$CONFIG_HOME/hypr"
HYPR_LUA_MAIN="$HYPR_DIR/hyprland.lua"
HYPR_LEGACY_MAIN="$HYPR_DIR/hyprland.conf"
HYPR_LEGACY_SNIPPET="$HYPR_DIR/valora.conf"
HYPR_LUA_SNIPPET="$HYPR_DIR/valora.lua"
HYPR_INTEGRATION="$HYPR_LEGACY_SNIPPET"
VALORA_CONFIG="$CONFIG_HOME/valora"
VALORA_CONFIG_FILE="$VALORA_CONFIG/native.json"
VALORA_AUTOSTART_FILE="$VALORA_CONFIG/autostart.conf"
VALORA_THEME_CATALOG="$VALORA_CONFIG/themes.json"
PREVIOUS_VALORA_CONFIG="$VALORA_CONFIG/config.json"
LEGACY_CONFIG_FILE="$CONFIG_HOME/illogical-impulse/config.json"
LEGACY_HYPR_AUTOSTART="$HYPR_DIR/valora-autostart.conf"
INSTALL_DEPS=1
INSTALL_LOGIN_THEME=1
START_AFTER_INSTALL=1
MIGRATE_LEGACY=0
START_FAILED=0
LOGIN_THEME_STATUS="skipped"

usage() {
  cat <<'EOF'
Valora installer

Usage:
  ./install-valora.sh [OPTIONS]

By default this is a complete Valora desktop installation: it installs the
Valora-owned dependency set, shell/runtime integration and the Valora SDDM
login theme. Re-running the installer is safe and updates the same installation.

Options:
  --deps            Install the full Valora dependency set (default; retained
                    for backwards compatibility).
  --no-deps         Skip automatic dependency installation.
  --no-login-theme  Skip automatic Valora SDDM login-theme installation.
  --migrate-legacy  Import the directly supported subset of an existing
                    illogical-impulse config into Valora native schema v10.
  --no-start        Install files and systemd integration without starting Valora.
  -h, --help        Show this help.

Examples:
  ./install-valora.sh
  ./install-valora.sh --no-start
  ./install-valora.sh --migrate-legacy
  ./install-valora.sh --no-deps --no-login-theme
EOF
}

while (($#)); do
  case "$1" in
    --deps) INSTALL_DEPS=1 ;;
    --no-deps) INSTALL_DEPS=0 ;;
    --no-login-theme) INSTALL_LOGIN_THEME=0 ;;
    --migrate-legacy) MIGRATE_LEGACY=1 ;;
    --no-start) START_AFTER_INSTALL=0 ;;
    -h|--help) usage; exit 0 ;;
    *)
      echo "[Valora] Unknown installer option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
  shift
done

if [[ ${EUID:-$(id -u)} -eq 0 ]]; then
  echo '[Valora] Do not run the installer as root.' >&2
  exit 1
fi

if ((INSTALL_DEPS)); then
  [[ -f "$ROOT/scripts/install-deps.sh" ]] || {
    echo '[Valora] scripts/install-deps.sh is missing.' >&2
    exit 1
  }
  printf '[Valora] Installing complete Valora dependency set...\n\n'
  bash "$ROOT/scripts/install-deps.sh" --full
  printf '\n[Valora] Valora dependencies installed.\n\n'
fi

missing_core=()
for cmd in hyprctl qs python3; do
  command -v "$cmd" >/dev/null 2>&1 || missing_core+=("$cmd")
done

if ((${#missing_core[@]})); then
  echo '[Valora] Missing required runtime commands:' >&2
  for cmd in "${missing_core[@]}"; do
    case "$cmd" in
      hyprctl) echo '  - hyprctl (Hyprland)' >&2 ;;
      qs) echo '  - qs (Quickshell)' >&2 ;;
      python3) echo '  - python3' >&2 ;;
    esac
  done
  if ((INSTALL_DEPS == 0)); then
    echo >&2
    echo '[Valora] Re-run without --no-deps to install the complete dependency set.' >&2
  fi
  exit 1
fi

required_runtime=(
  "shell.qml"
  "qmldir"
  "VERSION"
  "assets"
  "assets/icons/valora-settings.svg"
  "translations"
  "display-manager/sddm/valora/Main.qml"
  "display-manager/sddm/valora/metadata.desktop"
  "scripts/valora"
  "scripts/uninstall.py"
  "scripts/lock-metrics.py"
  "tests/valora-audit.sh"
  "scripts/import-shell-profile.py"
  "scripts/install-deps.sh"
  "scripts/install-login-theme.sh"
  "scripts/sync-login-wallpaper.sh"
  "scripts/migrate-legacy-config.py"
  "scripts/prune-runtime.sh"
  "scripts/validate-runtime-payload.sh"
  "scripts/wallpaper-palette.py"
  "scripts/hyprland-config-mode.sh"
  "defaults/native.json"
  "install/arch/required.txt"
  "install/arch/features.txt"
  "modules/valora"
  "modules/valora/ValoraDesktopEditGrid.qml"
  "modules/valora/ValoraWallpaperCinema.qml"
  "modules/valora/ValoraDesktopClockStyles.qml"
  "modules/valora/ValoraDesktopMediaStyles.qml"
  "modules/valora/ValoraDesktopSystemStyles.qml"
  "modules/valora/ValoraDesktopWidgetStyleStudio.qml"
  "panelFamilies/ValoraFamily.qml"
)
missing_runtime=()
for path in "${required_runtime[@]}"; do
  [[ -e "$ROOT/$path" ]] || missing_runtime+=("$path")
done

if ((${#missing_runtime[@]})); then
  echo '[Valora] This checkout is missing required native runtime files.' >&2
  printf '  missing: %s\n' "${missing_runtime[@]}" >&2
  echo '[Valora] Update/re-clone Valora before installing.' >&2
  exit 1
fi

# Resolve the compositor configuration format before stopping the shell or
# touching any user configuration. Hyprland 0.57+ only loads Lua configs.
HYPRLAND_VERSION_OUTPUT="$(hyprctl version 2>&1)" || {
  echo '[Valora] Could not query the installed Hyprland version; refusing to guess the config format.' >&2
  exit 1
}
if ! HYPRLAND_CONFIG_MODE="$(bash "$ROOT/scripts/hyprland-config-mode.sh" \
  "$HYPRLAND_VERSION_OUTPUT" "$HYPR_LUA_MAIN" "$HYPR_LEGACY_MAIN")"; then
  echo '[Valora] Hyprland compatibility preflight failed; no shell or user config changes were made.' >&2
  exit 1
fi
printf '[Valora] Hyprland config mode: %s\n' "$HYPRLAND_CONFIG_MODE"

if command -v rg >/dev/null 2>&1; then
  printf '[Valora] Running static Valora audit...\n'
  if ! bash "$ROOT/tests/valora-audit.sh"; then
    echo '[Valora] Static audit failed; installation aborted before runtime changes.' >&2
    echo '[Valora] The currently installed shell was left untouched.' >&2
    exit 1
  fi
else
  echo '[Valora] ripgrep (rg) is unavailable; skipping extended static audit.'
fi

# Syntax-check the new widget faces BEFORE stopping the running shell.
# Not all Linux distributions ship qmlformat by default, so the CI validation
# remains authoritative; this is a local safety net when Qt tools are present.
QMLFORMAT_BIN="$(command -v qmlformat || true)"
if [[ -z "$QMLFORMAT_BIN" && -x /usr/lib/qt6/bin/qmlformat ]]; then
  QMLFORMAT_BIN=/usr/lib/qt6/bin/qmlformat
fi
if [[ -n "$QMLFORMAT_BIN" ]]; then
  for qml in \
    modules/valora/ValoraWallpaperCinema.qml \
    modules/valora/ValoraWallpaperSelector.qml \
    modules/valora/ValoraBackground.qml \
    modules/valora/ValoraTheme.qml \
    modules/valora/services/ValoraWallpapers.qml \
    modules/valora/ValoraBar.qml \
    modules/valora/ValoraBarChromaticWash.qml \
    modules/valora/ValoraBarAppearanceSettings.qml \
    modules/valora/ValoraBarModule.qml \
    modules/valora/ValoraClock.qml \
    modules/valora/ValoraWorkspaces.qml \
    modules/valora/ValoraContextIsland.qml \
    modules/valora/ValoraDesktopClockStyles.qml \
    modules/valora/ValoraDesktopMediaStyles.qml \
    modules/valora/ValoraDesktopSystemStyles.qml \
    modules/valora/ValoraDesktopWidgetStyleStudio.qml \
    modules/valora/ValoraDesktopWidgetHost.qml \
    modules/valora/ValoraDesktopWidgetRegistry.qml \
    modules/valora/config/ValoraConfig.qml; do
    if ! "$QMLFORMAT_BIN" "$ROOT/$qml" >/dev/null; then
      echo "[Valora] QML syntax validation failed for $qml; leaving installed shell untouched." >&2
      exit 1
    fi
  done
fi

printf '[Valora] Installing Hyprland shell...\n'

systemctl --user stop valora.service >/dev/null 2>&1 || true
systemctl --user reset-failed valora.service >/dev/null 2>&1 || true

mkdir -p "$RUNTIME" "$BIN_DIR" "$APPLICATIONS_DIR" "$APP_ICON_DIR" "$SYSTEMD_DIR" "$HYPR_DIR" "$VALORA_CONFIG"

previous_profile="$(python3 "$ROOT/scripts/import-shell-profile.py" "$CONFIG_HOME")"
if [[ ! -f "$VALORA_CONFIG_FILE" ]]; then
  migration_source=""
  if ((MIGRATE_LEGACY)) && [[ -f "$LEGACY_CONFIG_FILE" ]]; then
    migration_source="$LEGACY_CONFIG_FILE"
  elif [[ -f "$PREVIOUS_VALORA_CONFIG" ]]; then
    # Previous Valora installers wrote the inherited document to config.json.
    # Convert the safe subset automatically rather than discarding user choices.
    migration_source="$PREVIOUS_VALORA_CONFIG"
  fi

  if [[ -n "$migration_source" ]]; then
    python3 "$ROOT/scripts/migrate-legacy-config.py" \
      "$migration_source" "$ROOT/defaults/native.json" "$VALORA_CONFIG_FILE"
    printf '[Valora] Migrated supported settings from %s\n' "$migration_source"
  else
    cp -a "$ROOT/defaults/native.json" "$VALORA_CONFIG_FILE"
    printf '[Valora] Seeded native schema v10 settings.\n'
  fi
fi

# Theme Library owns this user-writable catalog. Seed it once so a fresh install
# never asks FileView to read a path that does not exist, while preserving every
# user-created/imported theme on subsequent upgrades.
if [[ ! -f "$VALORA_THEME_CATALOG" ]]; then
  cat > "$VALORA_THEME_CATALOG" <<'JSON'
{
  "schemaVersion": 1,
  "presets": []
}
JSON
  printf '[Valora] Seeded empty user theme catalog.\n'
fi

# Native autostart is consumed by ValoraAutostart and runs once per Hyprland
# session. Migrate the old generated Hyprland snippet if it exists, but never
# source it again after installation.
if [[ ! -f "$VALORA_AUTOSTART_FILE" ]]; then
  cat > "$VALORA_AUTOSTART_FILE" <<'AUTOSTART'
# Valora autostart
# One shell command per line. Blank lines and # comments are ignored.
AUTOSTART

  if [[ -f "$LEGACY_HYPR_AUTOSTART" ]]; then
    python3 - "$LEGACY_HYPR_AUTOSTART" "$VALORA_AUTOSTART_FILE" <<'PY'
import pathlib
import re
import sys

source = pathlib.Path(sys.argv[1])
target = pathlib.Path(sys.argv[2])
commands = []
for raw in source.read_text(encoding="utf-8", errors="replace").splitlines():
    line = raw.strip()
    if not line or line.startswith("#"):
        continue
    match = re.match(r"^(?:exec|exec-once)\s*=\s*(.+)$", line)
    commands.append(match.group(1).strip() if match else line)
if commands:
    with target.open("a", encoding="utf-8") as handle:
        handle.write("\n# Migrated from ~/.config/hypr/valora-autostart.conf\n")
        for command in commands:
            handle.write(command + "\n")
PY
    printf '[Valora] Migrated legacy Hyprland autostart commands to %s\n' "$VALORA_AUTOSTART_FILE"
  fi
fi

# Stage only the standalone product payload. Development documents, patches,
# repository metadata and unrelated root files never enter the installed
# Quickshell configuration. scripts/ remains conservative so every native
# backend is preserved; prune-runtime removes source-only audits afterwards.
find "$RUNTIME" -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +
mkdir -p "$RUNTIME/modules" "$RUNTIME/panelFamilies" "$RUNTIME/defaults" "$RUNTIME/install"
cp -a "$ROOT/shell.qml" "$ROOT/qmldir" "$ROOT/VERSION" "$RUNTIME/"
if [[ -d "$ROOT/.git" ]] && revision="$(git -C "$ROOT" rev-parse --verify HEAD 2>/dev/null)"; then
  printf '%s\n' "$revision" > "$RUNTIME/REVISION"
fi
cp -a "$ROOT/modules/valora" "$RUNTIME/modules/"
cp -a "$ROOT/panelFamilies/ValoraFamily.qml" "$RUNTIME/panelFamilies/"
cp -a "$ROOT/defaults/native.json" "$RUNTIME/defaults/"
cp -a "$ROOT/install/arch" "$RUNTIME/install/"
cp -a "$ROOT/assets" "$RUNTIME/"
cp -a "$ROOT/translations" "$RUNTIME/"
cp -a "$ROOT/scripts" "$RUNTIME/"

# Keep the pruner as an upgrade/self-heal boundary for users coming from older
# installations. On a fresh staged runtime it mainly removes source-only audits.
bash "$ROOT/scripts/prune-runtime.sh" "$RUNTIME"
bash "$ROOT/scripts/validate-runtime-payload.sh" "$RUNTIME"

install -m 0755 "$ROOT/scripts/valora" "$BIN_DIR/valora"

# Install the Valora-owned launcher entry and icon for shell settings.
# Generate the desktop entry at install time so graphical launchers do not
# depend on the session PATH containing ~/.local/bin.
cat > "$APPLICATIONS_DIR/valora-settings.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Valora Settings
Comment=Configure the Valora desktop shell
Exec=${BIN_DIR}/valora settings
TryExec=${BIN_DIR}/valora
Icon=valora-settings
Terminal=false
StartupNotify=false
Categories=Settings;DesktopSettings;
Keywords=Valora;Hyprland;Quickshell;Settings;Appearance;
DESKTOP
chmod 0644 "$APPLICATIONS_DIR/valora-settings.desktop"

install -m 0644 "$ROOT/assets/icons/valora-settings.svg" \
  "$APP_ICON_DIR/valora-settings.svg"

if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -f "$ICON_THEME_DIR" >/dev/null 2>&1 || true
fi
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$APPLICATIONS_DIR" >/dev/null 2>&1 || true
fi

cat > "$SYSTEMD_DIR/valora.service" <<SERVICE
[Unit]
Description=Valora shell for Hyprland
PartOf=graphical-session.target
After=graphical-session.target
StartLimitIntervalSec=20
StartLimitBurst=3

[Service]
Type=simple
ExecStart=${BIN_DIR}/valora run
Restart=on-failure
RestartSec=2
Environment=QT_QPA_PLATFORM=wayland

[Install]
WantedBy=default.target
SERVICE

# Hyprland <=0.54 integration.
cat > "$HYPR_LEGACY_SNIPPET" <<'HYPR'
# Valora shell integration
# Managed by install-valora.sh
exec-once = systemctl --user start valora.service

# Native XKB layout switching. US stays first so Valora's symbol-based binds
# retain stable physical-key behavior while typing can switch between EN/RU.
input {
    kb_layout = us,ru
    kb_options = grp:alt_shift_toggle
}

unbind = SUPER, Super_L
unbind = SUPER, Super_R
unbind = SUPER, R
unbind = SUPER, escape
unbind = SUPER, C
unbind = SUPER SHIFT, M

bind = SUPER, R, exec, valora launcher
bind = SUPER, escape, exec, valora settings
bind = SUPER, C, exec, valora control
bind = SUPER SHIFT, M, exec, valora media

unbind = SUPER, 1
unbind = SUPER, 2
unbind = SUPER, 3
unbind = SUPER, 4
unbind = SUPER, 5
unbind = SUPER, 6
unbind = SUPER, 7
unbind = SUPER, 8
unbind = SUPER, 9
unbind = SUPER, 0
unbind = SUPER SHIFT, 1
unbind = SUPER SHIFT, 2
unbind = SUPER SHIFT, 3
unbind = SUPER SHIFT, 4
unbind = SUPER SHIFT, 5
unbind = SUPER SHIFT, 6
unbind = SUPER SHIFT, 7
unbind = SUPER SHIFT, 8
unbind = SUPER SHIFT, 9
unbind = SUPER SHIFT, 0

bind = SUPER, 1, workspace, 1
bind = SUPER, 2, workspace, 2
bind = SUPER, 3, workspace, 3
bind = SUPER, 4, workspace, 4
bind = SUPER, 5, workspace, 5
bind = SUPER, 6, workspace, 6
bind = SUPER, 7, workspace, 7
bind = SUPER, 8, workspace, 8
bind = SUPER, 9, workspace, 9
bind = SUPER, 0, workspace, 10
bind = SUPER SHIFT, 1, movetoworkspace, 1
bind = SUPER SHIFT, 2, movetoworkspace, 2
bind = SUPER SHIFT, 3, movetoworkspace, 3
bind = SUPER SHIFT, 4, movetoworkspace, 4
bind = SUPER SHIFT, 5, movetoworkspace, 5
bind = SUPER SHIFT, 6, movetoworkspace, 6
bind = SUPER SHIFT, 7, movetoworkspace, 7
bind = SUPER SHIFT, 8, movetoworkspace, 8
bind = SUPER SHIFT, 9, movetoworkspace, 9
bind = SUPER SHIFT, 0, movetoworkspace, 10
HYPR

# Blur only the listed large floating Valora surfaces. The namespace strings
# are source-verified in their PanelWindow declarations; Bar, Settings and the
# wallpaper-focused selector intentionally remain outside this rule set.
if [[ "$HYPRLAND_VERSION_OUTPUT" =~ ([0-9]+)\.([0-9]+)\.([0-9]+) ]]; then
  HYPRLAND_MAJOR="${BASH_REMATCH[1]}"
  HYPRLAND_MINOR="${BASH_REMATCH[2]}"
else
  echo '[Valora] Could not parse Hyprland version before writing layer rules.' >&2
  exit 1
fi

if ((HYPRLAND_MAJOR > 0 || HYPRLAND_MINOR >= 55)); then
  cat >> "$HYPR_LEGACY_SNIPPET" <<'HYPR_BLUR'
# Valora Nocturne Glass — scoped layer blur (Hyprland 0.55–0.56).
layerrule = blur on, match:namespace ^quickshell:valora-control-center$
layerrule = blur on, match:namespace ^quickshell:valora-radio-panel$
layerrule = blur on, match:namespace ^quickshell:valora-launcher$
layerrule = blur on, match:namespace ^quickshell:valora-overview$
HYPR_BLUR
else
  cat >> "$HYPR_LEGACY_SNIPPET" <<'HYPR_BLUR'
# Valora Nocturne Glass — scoped layer blur (Hyprland <=0.54).
layerrule = blur, quickshell:valora-control-center
layerrule = blur, quickshell:valora-radio-panel
layerrule = blur, quickshell:valora-launcher
layerrule = blur, quickshell:valora-overview
HYPR_BLUR
fi

# Hyprland 0.55+ integration.
cat > "$HYPR_LUA_SNIPPET" <<'LUA'
-- Valora shell integration for Hyprland 0.55+
-- Managed by install-valora.sh

-- Native XKB layout switching. This is the Hyprland 0.55+ equivalent of the
-- managed input block in valora.conf and avoids modifier-only bind hacks.
hl.config({
    input = {
        kb_layout = "us,ru",
        kb_options = "grp:alt_shift_toggle",
    },
})

-- Nocturne Glass: only large floating surfaces own compositor backdrop blur.
-- Dense Settings, the Bar, and the wallpaper-focused selector stay unblurred.
hl.layer_rule({
    name = "valora-control-center-glass",
    match = { namespace = "^quickshell:valora-control-center$" },
    blur = true,
})
hl.layer_rule({
    name = "valora-radio-panel-glass",
    match = { namespace = "^quickshell:valora-radio-panel$" },
    blur = true,
})
hl.layer_rule({
    name = "valora-launcher-glass",
    match = { namespace = "^quickshell:valora-launcher$" },
    blur = true,
})
hl.layer_rule({
    name = "valora-overview-glass",
    match = { namespace = "^quickshell:valora-overview$" },
    blur = true,
})

hl.unbind("SUPER + SUPER_L")
hl.unbind("SUPER + SUPER_R")
hl.unbind("SUPER + R")
hl.unbind("SUPER + Escape")
hl.unbind("SUPER + C")
hl.unbind("SUPER + SHIFT + M")

hl.bind("SUPER + R", hl.dsp.global("quickshell:valoraLauncherToggle"),
    { description = "Valora: Launcher" })
hl.bind("SUPER + Escape", hl.dsp.global("quickshell:settingsToggle"),
    { description = "Valora: Settings" })
hl.bind("SUPER + C", hl.dsp.global("quickshell:sidebarRightToggle"),
    { description = "Valora: Control Center" })
hl.bind("SUPER + SHIFT + M", hl.dsp.global("quickshell:valoraMediaOverlayToggle"),
    { description = "Valora: Media Overlay" })

for workspace = 1, 10 do
    local key = workspace % 10
    hl.unbind("SUPER + " .. key)
    hl.unbind("SUPER + SHIFT + " .. key)
    hl.bind("SUPER + " .. key, hl.dsp.focus({ workspace = workspace }),
        { description = "Valora: Workspace " .. workspace })
    hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = workspace }),
        { description = "Valora: Move window to workspace " .. workspace })
end
LUA

SOURCE_LINE='source = ~/.config/hypr/valora.conf'
OLD_AUTOSTART_SOURCE='source = ~/.config/hypr/valora-autostart.conf'

if [[ "$HYPRLAND_CONFIG_MODE" == "create-lua" ]]; then
  # A fresh 0.57+ profile needs a Lua entry point; never create one over an
  # existing legacy config because that would silently bypass user settings.
  printf '%s\n' 'require("valora")' > "$HYPR_LUA_MAIN"
  printf '[Valora] Created a minimal Hyprland Lua entry point.\n'
fi

if [[ "$HYPRLAND_CONFIG_MODE" == "lua" || "$HYPRLAND_CONFIG_MODE" == "create-lua" ]]; then
  HYPR_INTEGRATION="$HYPR_LUA_SNIPPET"
  python3 - "$HYPR_LUA_MAIN" "$previous_profile" <<'PY'
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
marker = "-- Valora shell integration (managed by install-valora.sh)"
require_lines = {'require("valora")', "require('valora')"}
lines = path.read_text(encoding="utf-8").splitlines()
previous = sys.argv[2]
if previous:
    require_lines.update({f'require("{previous}")', f"require('{previous}')",
                          f"-- {previous.capitalize()} shell integration (managed by install-{previous}.sh)"})
lines = [line for line in lines if line.strip() != marker and line.strip() not in require_lines]
content = "\n".join(lines).rstrip() + "\n\n" + marker + "\n" + 'require("valora")' + "\n"
tmp = path.with_suffix(path.suffix + ".tmp")
tmp.write_text(content, encoding="utf-8")
tmp.replace(path)
PY
  printf '[Valora] Hyprland Lua config detected; installed 0.55+ integration.\n'
else
  if [[ -f "$HYPR_LEGACY_MAIN" ]]; then
    python3 - "$HYPR_LEGACY_MAIN" "$SOURCE_LINE" "$OLD_AUTOSTART_SOURCE" "$previous_profile" <<'PY'
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
source_line = sys.argv[2]
old_autostart = sys.argv[3]
lines = path.read_text(encoding="utf-8").splitlines()
managed = {source_line, old_autostart, "# Valora shell"}
previous = sys.argv[4]
if previous:
    managed.update({f"source = ~/.config/hypr/{previous}.conf",
                    f"source = ~/.config/hypr/{previous}-autostart.conf",
                    f"# {previous.capitalize()} shell"})
lines = [line for line in lines if line.strip() not in managed]
content = "\n".join(lines).rstrip() + "\n\n# Valora shell\n" + source_line + "\n"
tmp = path.with_suffix(path.suffix + ".tmp")
tmp.write_text(content, encoding="utf-8")
tmp.replace(path)
PY
  else
    printf '%s\n' "$SOURCE_LINE" > "$HYPR_LEGACY_MAIN"
  fi
  printf '[Valora] Legacy Hyprland config detected; installed hyprlang integration.\n'
fi

# The login theme is part of the normal Valora installation. The helper stays
# reusable for preview/wallpaper-sync operations, but users do not need to run
# a second installer after installing the shell.
if ((INSTALL_LOGIN_THEME)); then
  if command -v sddm >/dev/null 2>&1; then
    printf '\n[Valora] Installing integrated Valora login theme...\n'
    if bash "$ROOT/scripts/install-login-theme.sh"; then
      LOGIN_THEME_STATUS="installed"
    else
      LOGIN_THEME_STATUS="failed"
      echo '[Valora] Warning: login theme installation failed; the shell installation will continue.' >&2
    fi
  else
    LOGIN_THEME_STATUS="unavailable"
    echo '[Valora] SDDM is unavailable; skipping login theme.' >&2
    echo '[Valora] Re-run without --no-deps, or install SDDM, then re-run install-valora.sh.' >&2
  fi
fi

if [[ -n "$previous_profile" ]]; then
  systemctl --user disable --now "$previous_profile.service"
  old_entry="$APPLICATIONS_DIR/$previous_profile-settings.desktop"
  if [[ -f "$old_entry" ]] && grep -Fxq "Exec=$BIN_DIR/$previous_profile settings" "$old_entry"; then
    mv -n "$old_entry" "$old_entry.disabled"
  fi
fi
systemctl --user daemon-reload
systemctl --user enable valora.service >/dev/null 2>&1 || true
systemctl --user reset-failed valora.service >/dev/null 2>&1 || true

if ((START_AFTER_INSTALL)) && [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
  printf '[Valora] Starting shell for runtime validation...\n'
  if ! "$BIN_DIR/valora" start; then
    START_FAILED=1
  fi
fi

printf '\n[Valora] Installed.\n'
printf 'Runtime: %s\n' "$RUNTIME"
printf 'Settings: %s\n' "$VALORA_CONFIG_FILE"
printf 'Autostart: %s\n' "$VALORA_AUTOSTART_FILE"
printf 'Launcher: %s\n' "$BIN_DIR/valora"
printf 'Hyprland integration: %s\n' "$HYPR_INTEGRATION"
printf 'Login theme: %s\n\n' "$LOGIN_THEME_STATUS"
if ((START_AFTER_INSTALL == 0)); then
  printf 'Start manually with: valora start\n'
elif ((START_FAILED)); then
  printf 'Runtime startup failed; the diagnostic log was printed above.\n'
  printf 'Foreground debug: valora stop && valora run\n'
else
  printf 'Start/restart with: valora restart\n'
fi
printf 'Batch diagnostics: valora doctor all\n'
printf 'Debug in terminal: valora run\n'

if ((START_FAILED)); then
  exit 1
fi