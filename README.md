<div align="center">

<img src="assets/icons/valora.svg" alt="" width="80">

# Valora

A Quickshell desktop for **Hyprland**. Match the interface to your wallpaper, place widgets on the desktop and open the day panel from the clock.

[English](README.md) · [Русский](docs/README.ru.md) · [Installation](#installation) · [Music player](#music-player) · [Documentation](#documentation)

**Éther · 2.0 development preview** · [Watch the 12-second desktop tour](https://raw.githubusercontent.com/killmyselfrin/Velora/main/docs/media/Valora-Ether.mp4)

The tour uses a Sway test session with sample weather and lyrics. Valora targets Hyprland. The wallpaper is Ian Hex’s [Evening Glow](assets/wallpapers/catalog.json), LGPLv3.

</div>

### Try Éther

- Open **Bar & Dock** to compare Éther, Silk, Nova and Minimal. Nova expands on track changes. Existing layouts stay untouched until you select a preset.
- Choose **Dashboard**, **Cinematic** or **Minimal** under Lock screen. Private mode omits the profile, weather, app names and media. Use **More settings** to show every page.
- Start a 25-minute focus session from the notification header. The timer temporarily pauses popups and preserves your manual Do Not Disturb preference.
- Open lyrics and select fullscreen. Click the view to exit. Local enhanced LRC files can highlight individual words. Optional CAVA uses the PulseAudio monitor during fullscreen playback.
- **About** offers the main and experimental update channels. Experimental updates require manual approval. Switching channels turns off automatic installation.

<details><summary>Test the Arch package locally</summary>

The [PKGBUILD](install/aur/PKGBUILD) is a draft for local builds. Review it in a clean Arch environment, run `makepkg -si` from its directory, then run `valora-setup` as your regular user. The package installs the setup files. Each profile is managed separately by the installer.

</details>

<div align="center">
[![Valora desktop, lyrics and wallpaper transitions](assets/showcase/valora/preview.gif)](https://raw.githubusercontent.com/killmyselfrin/Velora/main/docs/media/Valora-After-Rain.mp4)

**[▶ Watch Valora — After Rain with sound](https://raw.githubusercontent.com/killmyselfrin/Velora/main/docs/media/Valora-After-Rain.mp4)** · Staind — Raining Again · 0:57 · MP4 · 720p

</div>

## Quick start

The launcher is `valora`, the user service is `valora.service`, and the default profile lives in `~/.config/valora/`.

| Shortcut | Action |
| --- | --- |
| **Super + R** | Search apps and actions |
| **Super + C** | Open Control Center |
| **Super + S** | View the calendar, daylight arc and forecast |
| **Super + W** | Browse wallpapers and transitions |
| **Super + Esc** | Open settings |

## Music player

| ![Three lyric modes in Valora](assets/showcase/valora/lyrics.gif) | **Flow** follows the song. Click a line to jump to it when the player supports seeking.<br><br>**Focus** displays one large phrase at a time.<br><br>**Karaoke** highlights words from their timestamps or estimates their timing from the line duration. |
| :---: | :--- |

Open **Edit widgets → Media and live context**, select Classic and start an MPRIS player. Switch modes on the card or under **More settings → Media & OSD → Media overlay**. Compact cards show the current line.

<details>
<summary>Use local lyrics or correct a timing offset</summary>

Save a UTF-8 file in `~/.config/valora/lyrics/` and click the refresh button on the card. Use `Artist - Title.lrc` or `Artist - Title.txt`, replacing any `/` with `_`. Valora reads local files up to 512 KiB, preferring LRC over TXT. When no matching file is available, Valora queries LRCLIB with track metadata.

Add `[offset:200]` to an LRC file to show lyrics 200 ms earlier. For precise synchronization, use word timestamps such as `[00:02.00]<00:02.00>Light <00:02.70>returns` for karaoke. You can scroll untimed text manually.

The recording uses a test MPRIS player and original sample lyrics. The cover is [Evening Glow](assets/wallpapers/catalog.json) by Ian Hex, LGPLv3.

</details>

## Settings and wallpapers

Replay the butterfly intro from **Settings → About → Introduction → Show again**. The first-run animation settles into a still image and waits for a key or click.

Drag the title to the left of the search box to move Settings. Double-click the title to recenter it. **More settings** reveals secondary pages. At the bottom of **Appearance → Window material**, choose Solid, Blur, Liquid glass, Satin or Prism. Adjust blur and tint, then tune refraction and highlights for glass. The effect samples the current monitor’s wallpaper only. Game Mode turns it off. Software rendering and power saving use a softened background without refraction.

Under **Bar & Dock → Presets**, try **Silk** for floating groups, **Eclipse** for a bottom bar or **Prism** for separate tiles around the player. These presets change the module order.

Select **Mosaic** to restore the player, stacked clock with seconds and weather shortcut in the default order. Saved module layouts are preserved until you apply the preset.

Under **Wallpapers**, choose a folder below the wallpaper picker button. **Super + W** opens the gallery. Select **Videos** beside search to browse local clips. Two bundled loops appear when the folder contains no videos. The sliders button opens favorites and collections.

**Transition** offers 22 previews, random selection, duration and strength controls. With Qt software rendering, advanced shaders fall back to a gentle zoom.

## Fonts and colors

Open **Settings → Appearance → Interface font**. Search by family name and compare Cyrillic, Latin and digits. Select a sample to apply it immediately. The folder button loads a local font file. Keep the file in place between sessions. Reset restores Sans Serif.

For an existing Arch installation, add the same font families as the full installer and restart Valora.

```bash
sudo pacman -S --needed inter-font ttf-dejavu ttf-fira-sans ttf-ibm-plex ttf-jetbrains-mono ttf-lato ttf-roboto ttf-ubuntu-font-family \
  ttf-fira-code ttf-0xproto-nerd ttf-agave-nerd ttf-inconsolata-go-nerd ttf-daddytime-mono-nerd otf-comicshanns-nerd otf-opendyslexic-nerd
```

## Mouse cursors

Open **Settings → Appearance → Mouse cursor** or search for **cursor**. Pick Iris, Frost or Ink and choose 24, 32, 40 or 48 px. Valora requests the change through Hyprland and remembers successful selections. **System cursor** uses the session environment, falling back to Adwaita at 24 px. The bundled themes provide arrow, link, text and crosshair shapes and inherit the remaining shapes from Adwaita. Applications that draw their own pointers can differ.

## Optional Fish theme

New interactive sessions use the current Valora palette, including Matugen colors when enabled. The greeting shows Vela, your local system information and a color strip. Use a Nerd Font such as JetBrainsMono Nerd Font in your terminal for the icons. Compact terminals get a shorter greeting. No Fastfetch or Starship dependency is required.

Valora Nocturne highlights commands, shortens paths and shows Git status, failed exit codes and slow command durations. Install Fish separately. Search Settings for **Fish** or open **Appearance → Fish terminal theme** below Interface font. Try the theme with `valora fish preview`, enable it with `valora fish enable` or remove it with `valora fish disable`. Open a new Fish session after changing it. The CLI manages a single link in Fish’s `conf.d` directory. It leaves `config.fish` and your login shell unchanged. A prompt defined later in your own config takes precedence.

## Widget editor

Right-click the desktop and choose **Edit widgets**. Pick a category at the bottom. A dot marks widgets already on the desktop. Select one to resize it or change its style where available. The grid button enables 32-pixel snapping. Choose **Done** or press **Esc** to finish.

## Gallery

After Rain features excerpts from **Staind — Raining Again**. The recording is excluded from the project’s software license. The film uses a test MPRIS player and simulated weather. See the [wallpaper credits](assets/wallpapers/catalog.json).

Captured in Quickshell on an isolated Sway test desktop. The forecast uses sample data. Valora targets Hyprland.

| Font browser | Control Center |
| --- | --- |
| [![Font browser](assets/showcase/valora/fonts.jpg)](assets/showcase/valora/fonts.jpg) | [![Control Center](assets/showcase/valora/cc.jpg)](assets/showcase/valora/cc.jpg) |

| Widget editor | Wallpapers |
| --- | --- |
| [![Widget editor](assets/showcase/valora/edit.jpg)](assets/showcase/valora/edit.jpg) | [![Wallpapers](assets/showcase/valora/classic.jpg)](assets/showcase/valora/classic.jpg) |

## Features

| Area | Capabilities |
| --- | --- |
| **Bar & Dock** | Mosaic by default on new installations, horizontal and vertical layouts, configurable module order, workspace indicators, auto-hide, clock styles, Context Island and multiple visual presets. |
| **Wallpaper Studio** | Classic, Grid and Gallery pickers, favorites, saved folder collections, per-monitor overrides, video previews, slideshow scheduling and adaptive colors. |
| **Themes & appearance** | Shared Valora theme system, built-in presets, user theme import/export, configurable visual density and motion preferences. |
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

See [data flows and local history](docs/PRIVACY.md) before sharing diagnostics.

## Installation

### Arch Linux and derivatives

With Git, curl and Python 3 installed, run this as your regular user. This downloads and runs the [bootstrap script](install/bootstrap.sh) from `main`.

```bash
curl -fsSL https://raw.githubusercontent.com/killmyselfrin/Velora/main/install/bootstrap.sh | bash
```

Use the arrow keys, Enter and Q to review packages, choose the SDDM theme and set whether to start Valora immediately. Run the command again to update while keeping your settings.

In an existing **Hyprland** session, run the installer from the extracted Valora directory.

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

### Uninstall

Preview the changes, then confirm removal.

```bash
valora deinstall --dry-run
valora deinstall
```

You can also use `valora uninstall` or run `bash install.sh --uninstall` from the checkout. Removal covers the user service, installed shell and Hyprland includes. Your profile, personal wallpapers, packages and system-wide SDDM theme remain in place. Sign out and back in afterwards.

### NixOS / Home Manager

The flake exports a package, a NixOS module and a Home Manager module. See the [Nix installation guide](docs/NIX.md) and the [module definitions](nix/).

## Update

Run the following commands from the new checkout. The installer detects supported earlier profiles, copies missing settings without overwriting existing Valora files, and disables the earlier service and managed Settings launcher. Your previous profile remains as a backup. If the old name appears on the login screen, rerun with the Valora SDDM theme enabled (omit `--no-login-theme`).

```bash
./install-valora.sh --no-deps --no-login-theme
valora restart
```

Pulling source changes alone does not replace the installed runtime under `~/.config/quickshell/valora`. Re-run the installer when runtime dependencies or installation files change.

## Commands

| Command | Purpose |
| --- | --- |
| `valora launcher` | Open the application launcher |
| `valora control` | Open Control Center |
| `valora settings` | Open Settings |
| `valora media` | Open the media overlay |
| `valora desktop` | Open desktop controls |
| `valora wallpaper` | Open the wallpaper selector |
| `valora session` | Open session and power controls |
| `valora translate` | Start screen translation |
| `valora doctor all` | Inspect installation and runtime dependencies |
| `valora doctor performance` | Inspect process CPU, RSS, threads and service restarts |
| `valora validate smoke` | Check current-session IPC and significant QML errors |

### Panel and wallpaper controls

In **Settings → Bar & Dock → Bar Studio**, select **Mosaic** for a modular top bar and a stacked clock. Applying Mosaic resets the horizontal module arrangement. Reorder it under **Bar modules**. Existing saved layouts are kept until you apply the preset.

The left sidebar and its managed Super+A binding have been retired. The shell leaves that shortcut free after Hyprland preferences are synced. Super+C opens Control Center.

Use **Settings → Wallpapers** to select a persistent picker layout. Under **Transition**, hover a card to preview it or select one to switch from random to fixed mode. Duration zero disables desktop transitions. Strength controls distortion in Silk wave, Lens and Glass blinds, and the scale of Zoom. Videos use a fade. Qt Quick's software renderer substitutes a zoom fade for the three shader effects. The compiled shader is shipped with its source in `modules/valora/shaders`.

Launcher search supports app names, `/` for actions, `>` for commands, `=` for calculations and `:` for clipboard history.

## Appearance and configuration

The native settings file is:

```text
~/.config/valora/native.json
```

User themes are stored separately in:

```text
~/.config/valora/themes.json
```

The Settings interface is the recommended way to change everyday preferences. The theme CLI can list, import, export and remove user presets:

```bash
valora theme list
valora theme import ~/Downloads/my-theme.json
valora theme export my-theme ~/Downloads/my-theme.json
valora theme remove my-theme
```

See [Theme format](docs/THEMES.md) for the JSON schema and validation rules.

### Wallpaper colors and Matugen

The Arch installer includes **Matugen**. Enable it under Appearance to apply wallpaper colors to the shell.

- The built-in provider remains the fallback when Matugen is not installed or returns unusable output.
- Matugen is invoked in a bounded, non-interactive dry-run using a temporary isolated configuration; the user's Matugen templates and hooks are not loaded.
- The extracted palette can drive Adaptive Accent / Bar Chromatic Flow. The full Material You option maps validated Material roles into the shared Valora theme.
- Video wallpapers use a bounded still-frame sample; there is no continuous video color analysis daemon.

For existing Arch installations without Matugen, run `sudo pacman -S --needed matugen` and retry palette extraction in Appearance. Implementation notes and limitations are documented in [Wallpaper Studio redesign](docs/WALLPAPER-STUDIO-MATERIAL-REDESIGN.md).

## Project status and validation

**Current source version:** `2.0.0-dev` ([VERSION](VERSION)).

Valora is actively developed. Automated audits validate source boundaries, configuration contracts, localization and selected integration invariants. They do **not** prove that every feature works correctly on every Hyprland/GPU combination.

Before treating a build as release-ready, validate it on real hardware: installation and upgrade, horizontal/vertical Bar, focus and shortcuts, multi-monitor layouts, fullscreen/game behavior, audio/network devices, wallpaper/video playback, PAM/Polkit, suspend/resume and long-session resource usage.

Useful checks:

```bash
bash tests/valora-audit.sh
bash tests/runtime-payload-audit.sh
valora doctor all
valora validate smoke
```

The full live release procedure is in [Release validation](docs/RELEASE-VALIDATION.md). Known open stabilization work is tracked in the [roadmap](docs/ROADMAP.md).

## Documentation

- [Documentation index](docs/README.md) · [Theme presets](docs/THEMES.md) · [NixOS](docs/NIX.md)
- [Architecture](docs/ARCHITECTURE.md) · [Contributing](.github/CONTRIBUTING.md) · [Localization](translations/l10n/README.md)
- [Changelog](docs/CHANGELOG.md) · [Roadmap](docs/ROADMAP.md) · [Release validation](docs/RELEASE-VALIDATION.md)

## Credits and license

Valora is developed and maintained by [@killmyselfrin](https://github.com/killmyselfrin).

Released under the [GNU General Public License v3.0](LICENSE). Retained or adapted code, translations and assets preserve their applicable licenses and attribution; see [NOTICE-UPSTREAM.md](docs/licenses/NOTICE-UPSTREAM.md), [wallpaper credits](assets/wallpapers/README.md) and [screenshot notes](assets/screenshots/README.md).
