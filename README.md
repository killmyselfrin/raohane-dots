<div align="center">

<img src="assets/icons/velora.svg" alt="Velora" width="104">

# Velora

A **Hyprland** shell built with Quickshell and Qt 6

Graphite surfaces, lavender accents and a centered clock.

<p>
  <a href="#gallery">Gallery</a> ·
  <a href="#features">Features</a> ·
  <a href="#installation">Installation</a> ·
  <a href="#documentation">Documentation</a>
</p>

[English](README.md) · [Русский](README.ru.md)

</div>

## First run

Velora is an experimental Raohane edition. A lavender pill marks the active workspace on the horizontal bar. The tray, network and audio controls sit on the right.

Use **← / →** to browse the angled wallpaper strip. Double-click to apply a wallpaper or select **Grid** to switch views.

Velora keeps the `raohane` command, service and configuration paths. Installation replaces an existing Raohane runtime. Back up your configuration first. Saved bar layouts take precedence over the new defaults.

> The gallery documents the original Raohane interface. Velora has yet to be captured under Hyprland.

## Gallery

These images are **captures of the actual running Quickshell interface**, not generated mockups. They were captured on 11 November 2026 from source commit `a038d025024a5aeee9a70a55de183ed469478ac5`.

<table>
<tr>
<td width="50%" valign="top">
<a href="assets/screenshots/welcome.png"><img src="assets/screenshots/welcome.png" alt="Raohane first-run Welcome wizard" width="100%"></a>

**Welcome**

<sub>First-run setup and appearance onboarding.</sub>
</td>
<td width="50%" valign="top">
<a href="assets/screenshots/settings.png"><img src="assets/screenshots/settings.png" alt="Raohane Settings with theme library and wallpaper categories" width="100%"></a>

**Settings**

<sub>Theme library and wallpaper browsing entry points.</sub>
</td>
</tr>
<tr>
<td colspan="2">
<a href="assets/screenshots/control-center.png"><img src="assets/screenshots/control-center.png" alt="Raohane Control Center showing quick controls" width="100%"></a>

**Control Center**

<sub>Quick controls and system surfaces. Device availability reflects the isolated capture environment.</sub>
</td>
</tr>
</table>

<details>
<summary><strong>Screenshot conditions and limitations</strong></summary>

The screenshots are direct `grim` captures at 1920 × 1080 logical pixels, scale 1, from Quickshell 0.3.2 / Qt 6.11.2 running in a headless Sway + pixman diagnostic environment with `QT_QUICK_BACKEND=software`. No GPU was exposed to the container, so Hyprland could not initialize its rendering backend.

They demonstrate the rendered interface, but **do not demonstrate Hyprland hardware rendering, compositor blur, GPU performance, real hardware controls, multi-monitor behavior or long-session stability**. Those require validation on a real target system.

The forest desktop wallpaper is “Path” by Risto Saukonpää from KDE Plasma Workspace Wallpapers (LGPLv3). Other thumbnail artwork retains its original credits. Full capture notes and artwork provenance: [assets/screenshots/README.md](assets/screenshots/README.md).

</details>

### Wallpaper Studio — design preview

<p align="center">
  <img src="assets/showcase/wallpaper-studio-material-preview.svg" alt="Concept illustration of Raohane Wallpaper Studio with wallpaper hero, collection, transitions and Matugen palette" width="100%">
</p>

<sub>This is a **design concept**, not a screenshot of the running application. It illustrates the intended Material-inspired layout and palette controls.</sub>

## Features

| Area | Capabilities |
| --- | --- |
| **Bar & Dock** | Mosaic by default on new installations, horizontal and vertical layouts, configurable module order, workspace indicators, auto-hide, clock styles, Context Island and multiple visual presets. |
| **Wallpaper Studio** | Classic, Grid and Gallery pickers, favorites, saved folder collections, per-monitor overrides, video previews, slideshow scheduling and adaptive colors. |
| **Themes & appearance** | Shared Raohane theme system, built-in presets, user theme import/export, configurable visual density and motion preferences. |
| **Dynamic color** | Built-in wallpaper palette extraction, Matugen provider, accent-only coloring and full Material You role mapping. |
| **Wallpaper transitions** | Random or fixed effects for still images, with duration and strength controls. Choose Fade, Wipe, Circle, Dissolve, Zoom, Silk wave, Lens or Glass blinds. |
| **Mosaic and search** | Open Wi-Fi or Bluetooth from the bar or the compact Control Center. The controls slide aside when space allows. Open the launcher to browse pinned apps first, then type to filter. |
| **Day panel** | Press Super+S or click the clock for a calendar, daylight arc and five-day forecast. Choose a city in Weather settings to enable the forecast. |
| **Widget Studio** | Right-click the desktop to edit widgets. Choose a category, add a widget, then drag or resize it. The Vela butterfly flies across the desktop when motion is enabled and returns to its placement during editing. The butterfly, seven-day calendar, city weather and 25-minute focus timer are opt-in. The timer resets when the shell restarts. |
| **Launcher & Overview** | Keyboard-oriented app/action search, workspace navigation and running-window overview. |
| **Control Center** | Network, Bluetooth, audio, microphone, brightness, notifications and quick system actions. |
| **Media** | MPRIS playback controls, album art, lyrics, media capsule and fullscreen overlay. |
| **Utilities** | Screenshots, screen recording, OCR/translation, clipboard history, on-screen keyboard, Task Manager and session controls. |
| **Scenes** | Balanced, Gaming, Focus and Work behavior profiles. |

Feature availability depends on installed optional packages and the current desktop session. See the relevant documentation before relying on hardware-specific behavior.

## Installation

### Arch Linux and derivatives

In an existing **Hyprland** session, run the installer from the extracted Velora directory.

```bash
bash install.sh
```

The installer checks dependencies, explains required changes and requests permission before system-level actions. Review the package plan before proceeding.

For an unattended installation:

```bash
bash install.sh --yes
```

The unattended mode accepts the installer's default choices. GPU drivers are not automatically replaced.

Dependencies are split into:
- [Required runtime packages](install/arch/required.txt)
- [Optional feature packages](install/arch/features.txt)

### NixOS / Home Manager

The flake exports a package, a NixOS module and a Home Manager module. See the [Nix installation guide](docs/NIX.md) and the [module definitions](nix/).

## Update

Run these commands from a newly extracted Velora release. The upstream Raohane updater can overwrite Velora.

```bash
./install-raohane.sh --no-deps --no-login-theme
raohane restart
```

Pulling source changes alone does not replace the installed runtime under `~/.config/quickshell/raohane`. Re-run the installer when runtime dependencies or installation files change.

## Commands

| Command | Purpose |
| --- | --- |
| `raohane launcher` | Open the application launcher |
| `raohane control` | Open Control Center |
| `raohane settings` | Open Settings |
| `raohane media` | Open the media overlay |
| `raohane desktop` | Open desktop controls |
| `raohane wallpaper` | Open the wallpaper selector |
| `raohane session` | Open session and power controls |
| `raohane translate` | Start screen translation |
| `raohane doctor all` | Inspect installation and runtime dependencies |
| `raohane doctor performance` | Inspect process CPU, RSS, threads and service restarts |
| `raohane validate smoke` | Check current-session IPC and significant QML errors |

### Panel and wallpaper controls

In **Settings → Bar & Dock → Bar Studio**, select **Mosaic** for a modular top bar and a stacked clock. Applying Mosaic resets the horizontal module arrangement. Reorder it under **Bar modules**. Existing saved layouts are kept until you apply the preset.

The left sidebar and its managed Super+A binding have been retired. The shell leaves that shortcut free after Hyprland preferences are synced. Super+C opens Control Center.

Use **Settings → Wallpapers** to select a persistent picker layout. Under **Transition**, hover a card to preview it or select one to switch from random to fixed mode. Duration zero disables desktop transitions. Strength controls distortion in Silk wave, Lens and Glass blinds, and the scale of Zoom. Videos use a fade. Qt Quick's software renderer substitutes a zoom fade for the three shader effects. The compiled shader is shipped with its source in `modules/raohane/shaders`.

Launcher search supports app names, `/` for actions, `>` for commands, `=` for calculations and `:` for clipboard history.

## Appearance and configuration

The native settings file is:

```text
~/.config/raohane/native.json
```

User themes are stored separately in:

```text
~/.config/raohane/themes.json
```

The Settings interface is the recommended way to change everyday preferences. The theme CLI can list, import, export and remove user presets:

```bash
raohane theme list
raohane theme import ~/Downloads/my-theme.json
raohane theme export my-theme ~/Downloads/my-theme.json
raohane theme remove my-theme
```

See [Theme format](docs/THEMES.md) for the JSON schema and validation rules.

### Wallpaper colors and Matugen

The Arch installer includes **Matugen**. Enable it under Appearance to apply wallpaper colors to the shell.

- The built-in provider remains the fallback when Matugen is not installed or returns unusable output.
- Matugen is invoked in a bounded, non-interactive dry-run using a temporary isolated configuration; the user's Matugen templates and hooks are not loaded.
- The extracted palette can drive Adaptive Accent / Bar Chromatic Flow. The full Material You option maps validated Material roles into the shared Raohane theme.
- Video wallpapers use a bounded still-frame sample; there is no continuous video color analysis daemon.

For existing Arch installations without Matugen, run `sudo pacman -S --needed matugen` and retry palette extraction in Appearance. Implementation notes and limitations are documented in [Wallpaper Studio redesign](docs/WALLPAPER-STUDIO-MATERIAL-REDESIGN.md).

## Project status and validation

**Current source version:** `1.3.0-dev` ([VERSION](VERSION)).

Raohane is actively developed. Automated audits validate source boundaries, configuration contracts, localization and selected integration invariants. They do **not** prove that every feature works correctly on every Hyprland/GPU combination.

Before treating a build as release-ready, validate it on real hardware: installation and upgrade, horizontal/vertical Bar, focus and shortcuts, multi-monitor layouts, fullscreen/game behavior, audio/network devices, wallpaper/video playback, PAM/Polkit, suspend/resume and long-session resource usage.

Useful checks:

```bash
bash scripts/raohane-audit.sh
bash scripts/runtime-payload-audit.sh
raohane doctor all
raohane validate smoke
```

The full live release procedure is in [Release validation](docs/RELEASE-VALIDATION.md). Known open stabilization work is tracked in the [roadmap](docs/ROADMAP.md).

## Documentation

- [Architecture](docs/ARCHITECTURE.md)
- [Roadmap](docs/ROADMAP.md)
- [Release validation](docs/RELEASE-VALIDATION.md)
- [Theme format and user presets](docs/THEMES.md)
- [Wallpaper Studio 2.0](docs/WALLPAPER-STUDIO-2-VALIDATION.md)
- [Wallpaper Studio Material redesign and Matugen](docs/WALLPAPER-STUDIO-MATERIAL-REDESIGN.md)
- [Bar, Welcome and wallpaper collection](docs/BAR-WELCOME-PACK-VALIDATION.md)
- [Halo Bar and Chromatic Flow](docs/HALO-BAR-VALIDATION.md)
- [Desktop Widget Face Library](docs/WIDGET-FACE-LIBRARY.md)
- [NixOS / Home Manager](docs/NIX.md)
- [Contributing](CONTRIBUTING.md)
- [Localization](translations/l10n/README.md)
- [Changelog](CHANGELOG.md)
- [Screenshot capture notes and artwork credits](assets/screenshots/README.md)

## Credits and license

Raohane is developed and maintained by [@killmyselfrin](https://github.com/killmyselfrin).

Released under the [GNU General Public License v3.0](LICENSE). Retained or adapted code, translations and assets preserve their applicable licenses and attribution; see [NOTICE-UPSTREAM.md](NOTICE-UPSTREAM.md), [wallpaper credits](assets/wallpapers/README.md) and [screenshot notes](assets/screenshots/README.md).
