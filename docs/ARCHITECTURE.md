# Valora architecture

Valora is a standalone Hyprland + Quickshell shell with a Valora-owned production and source runtime graph. Historical end4-pC / illogical-impulse / Serpantinum code is not part of the active runtime graph; retained provenance and licensing notices document derivative history where required.

## Production graph

`shell.qml` loads `panelFamilies/ValoraFamily.qml`, which composes the shell surfaces. UI components consume shared configuration, registries and service APIs. Services integrate with Hyprland, Wayland, D-Bus, PipeWire, MPRIS, PAM and Polkit.

Production code must not import `modules/common`, `modules/ii`, root `services/`, `GlobalStates`, inherited `Config`, or another shell namespace. Those inherited source trees have been physically removed.

## Repository layout

| Path | Contents |
| --- | --- |
| `shell.qml`, `panelFamilies/` | Entry point and shell composition |
| `modules/valora/` | UI, configuration, services, models and helpers |
| `defaults/`, `assets/`, `translations/` | Configuration defaults and runtime resources |
| `scripts/` | CLI, backend helpers and diagnostics |
| `tests/` | Automated tests and repository audits |
| `core/` | Experimental Rust daemon, D-Bus contract and user service template |
| `install/arch/`, `install/install-valora.sh` | Arch dependency manifests and installer. The root `install-valora.sh` forwards older commands and identifies source archives for installed updaters. |
| `nix/`, `flake.nix` | Nix package and modules |
| `display-manager/` | Login themes and session setup |
| `install/patches/` | Documented dependency fixes |
| `docs/` | Architecture, themes, roadmap and validation guides |

## Bootstrap and module boundary

`shell.qml` is intentionally small. It imports the native Valora config module, waits for `ValoraConfig.ready`, then instantiates only `ValoraFamily`.

The root `qmldir` exports only:

```text
module qs
```

`modules/` contains only `modules/valora`. `panelFamilies/` contains only `ValoraFamily.qml`.

Valora's framework modules are split by responsibility:

```text
modules/valora/qmldir          UI/state/common widget and registry types
modules/valora/config/qmldir   persistent config + path API
modules/valora/services/qmldir backend service singletons
modules/valora/helpers/qmldir  reusable pure helpers
modules/valora/models/qmldir   reusable product/UI models
```

Shared visual primitives include `ValoraSurface`, `ValoraDivider`, `ValoraIcon`, `ValoraIconButton`, `ValoraSwitch` and `ValoraSlider`. `ValoraSelectionModel` and `ValoraUtils` provide the model/helper layer used by active product surfaces.

## Registries and composition

Runtime composition is declarative where the product benefits from user-editable layouts:

- `ValoraSurfaceRegistry` owns primary surface identities and lifecycle metadata;
- `ValoraBarModuleRegistry` owns horizontal/vertical Bar modules and layout recovery;
- `ValoraSettingsPageRegistry` owns Settings routes, page metadata and generic control schemas;
- `ValoraSettingsSectionRegistry` owns section-specific Settings extensions;
- `ValoraQuickControlRegistry` owns Control Center quick-tile identities;
- `ValoraDesktopWidgetRegistry` owns native desktop widgets.

Visible hosts consume these registries instead of hard-coding product composition wherever persistence or user customization is required.

## Persistent state and product schema

Valora owns native schema v18 in:

```text
~/.config/valora/native.json
```

`ValoraConfig.qml` owns runtime serialization and reload behavior. The current persisted product contract covers wallpaper/lock wallpaper, Overview, Dock, horizontal/vertical Bar composition, Quick Controls composition, desktop widgets and widget layout, Theme Library selection, screen frame/corners, hot-corner behavior, OSK, OSD, display/night-light behavior, helper application commands, profile identity and current feature flags. Settings controls resolve into `ValoraConfig` properties rather than writing files directly from visible UI.

The installer seeds `defaults/native.json`. During upgrades, `scripts/prune-runtime.sh` deep-merges an older native document with current defaults before Quickshell starts, preserving existing values and forward-compatible unknown keys while normalizing the document to schema v18.

The optional `scripts/migrate-legacy-config.py` exists only as an install-time importer for users explicitly migrating supported values from an older shell configuration; it is removed from the installed runtime and is not a runtime dependency.

Ephemeral UI state belongs to `ValoraState.qml`. Settings navigation state belongs to `ValoraSettingsRouter`, not to global product state.

User autostart commands live in:

```text
~/.config/valora/autostart.conf
```

`ValoraAutostart` runs them once per Hyprland session, not on every shell restart.

## Paths and directories

`ValoraPaths.qml` is the single path-resolution contract for active product code. It owns XDG config/state/cache roots, Valora runtime directories, capture temporary data, wallpaper thumbnails, cover art, screenshots, recordings, assets, scripts, defaults and user theme storage.

Active services should consume `ValoraPaths` rather than reconstructing XDG paths locally. The retired compatibility config path is not exposed by the production path API.

## Settings architecture

Settings is one routed workspace:

`ValoraSettingsPageRegistry` defines routes and `ValoraSettingsRouter` selects the current page. `ValoraSettingsContentV3` composes navigation, the header and the page loader. Generic and specialized pages use shared controls and persist changes through `ValoraConfig`.

Keyboard & Motion, Backup & Restore and Language are normal registry-backed Settings pages. Generic section pages do not own section-specific editors; those are routed through the section extension registry.

## Native product surfaces

The active family owns:

- background and desktop canvas;
- native desktop widgets and Widget Studio;
- horizontal and vertical Bars, workspaces, tray, system state and clock;
- Context Island;
- dock and overview;
- launcher and Control Center;
- Settings and native Settings pages;
- media overlay;
- OSD and notifications;
- wallpaper selector and thumbnail generation;
- desktop context menu and hot corners;
- session/power screen;
- WlSessionLock + PAM/fingerprint lock UI;
- Polkit agent UI;
- region capture, OCR, image-search handoff and recording;
- screen translator;
- on-screen keyboard;
- left sidebar, fullscreen Command Deck, DropShelf and screen frame/corners;
- native Task Manager.

These surfaces are parsed and boundary-tested as `modules/valora` code only.

## Native services

Current service contracts include:

- `ValoraMedia` — Quickshell MPRIS;
- `ValoraAudio` — PipeWire/WirePlumber via `wpctl`;
- `ValoraNetwork` — NetworkManager via `nmcli`;
- `ValoraBluetooth` — BlueZ via `bluetoothctl`;
- `ValoraDisplay` — `brightnessctl`, `ddcutil`, `hyprsunset`;
- `ValoraNotifications` — Quickshell notification service;
- `ValoraWallpapers` — native folder model + Valora thumbnail pipeline;
- `ValoraSession` / `ValoraSessionWarnings` — session and power safety;
- `ValoraIdle` — native idle inhibitor;
- `ValoraPerformance` — compositor-facing performance/Game Mode behavior;
- `ValoraEasyEffects` — EasyEffects integration;
- `ValoraYdotool` — OSK input backend;
- `ValoraDropShelf` — clipboard/file transfer;
- `ValoraAutostart` — once-per-session startup commands;
- `ValoraSystemInfo`, process/search and supporting service APIs — native product metadata and runtime data.

Privacy state is derived directly from the PipeWire graph in `ValoraPrivacy.qml`.

Visible QML should consume these service APIs rather than directly shelling out to compositor/network/audio commands.

## Valora Core foundation (experimental)\n\n`core/` contains the first standalone Rust daemon foundation. It currently\nregisters `org.valora.Core1` on the user session bus and exposes only the\nManager health/version/capability contract. It is not yet installed or started\nby the main installer or Nix package. Existing QML services remain the active\nproduction providers until each replacement API is implemented, validated and\nmigrated independently.\n\nSee [Core architecture](CORE-ARCHITECTURE.md), [Core API](CORE-API.md) and\n[Core development notes](../core/README.md).\n\n## Capture and translation

Valora-owned scripts provide:

- screenshots and region selection with `grim` / `slurp`;
- region OCR with Tesseract (`eng+rus`) and clipboard output;
- image-search handoff through PNG clipboard + Google Lens;
- recording with `wf-recorder`;
- screen translation with Tesseract + `translate-shell`;
- wallpaper thumbnails with system Python/Pillow, ffmpeg and ImageMagick fallback.

No thumbnail virtualenv or `ILLOGICAL_IMPULSE_*` environment is part of the production design.

## Lock and authentication

The lock uses `WlSessionLock` and Quickshell PAM directly. Fingerprint discovery uses `fprintd-list`; the fingerprint PAM transaction owns its profile at:

```text
modules/valora/pam/fprintd.conf
```

Polkit uses Quickshell's native Polkit agent API and Valora-owned presentation.

## Installation

`install/install-valora.sh` uses only this repository and the Valora Arch manifests:

```text
install/arch/required.txt
install/arch/features.txt
```

It does not clone end4-pC, illogical-impulse or Serpantinum. The installer stages a deterministic standalone Quickshell payload, normalizes native configuration, seeds first-run user-owned files when necessary, prunes stale runtime files and validates the installed payload before startup.

The same maintenance path normalizes an existing native config to the current schema before the shell starts.

## Diagnostics

Useful commands include:

```bash
valora launcher
valora control
valora settings
valora media
valora desktop
valora wallpaper
valora wallpaper random
valora session
valora translate

valora doctor all
valora doctor deps
valora doctor services
valora doctor graphics
valora doctor runtime

valora validate phase4 --full
valora validate release --full
```

`valora doctor runtime` is the live boundary check for the user's installed copy. It is distinct from CI and verifies that the installed tree is native-only and that `native.json` matches the current native schema contract.

## Runtime verification boundary

Static CI verifies shell syntax, native QML parsing, registrations, package contracts, persistence boundaries, native schema upgrades, installed-runtime pruning and regression guards. It cannot prove compositor/device behavior.

Release-level validation still requires a real Hyprland + Quickshell session for startup, multi-monitor behavior, fullscreen/game overlay behavior, focus/input, launcher execution, notifications, audio/display controls, networking/Bluetooth, media, Settings, wallpapers/thumbnails, capture/OCR/translation, OSK/ydotool, lock/PAM/fingerprint, Polkit, session actions and NVIDIA/AMD/Intel hardware paths.

See [Hyprland 0.57 integration notes](HYPRLAND-0.57.md), [provenance](licenses/NOTICE-UPSTREAM.md), the [roadmap](ROADMAP.md) and [release validation](RELEASE-VALIDATION.md) for compositor compatibility, attribution, remaining work and live checks.
