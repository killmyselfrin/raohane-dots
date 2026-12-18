# Upstream notice

Valora is a standalone Hyprland + Quickshell shell at runtime, but parts of the repository still carry GPL-covered source/data lineage from earlier migration work. Runtime independence does **not** erase copyright, license or attribution obligations for retained or modified material.

## Historical migration sources

Valora development studied, imported and/or modified material from:

- `pctrade/end4-pC`
  - foundation pin used during migration: `369554b62de8d659875de828c779b83b28ae9ada`
  - its widget-canvas grid, snap-guide and placement concepts informed the
    Valora-owned composition presets and motion; no widget-canvas QML or
    background service is imported at runtime.
- `end-4/dots-hyprland` / illogical-impulse
  - system/dependency foundation pin used during migration: `42d0aae17b744a38cd05c9044c189bfc9b13869a`
- `snowarch/iNiR`
- `ilyamiro/serpantinum`
  - a converted GPLv3 color-preset catalog existed during development; that
    catalog was removed before Valora 1.0.0 and is not distributed by the
    stable source/runtime theme path;
  - its Nix deployment model informed the Valora-owned package, NixOS module
    and Home Manager module under `nix/`;
  - its per-monitor widget editor and type-registry interaction model informed
    the simpler Valora Widget Studio composition controls;
  - no Serpantinum QML namespace, service, installer or runtime path is used.

Those projects are provenance/reference sources. They are not required as cloned repositories to install, start or update the current Valora runtime.

## Current standalone boundary

The active shell graph is Valora-owned:

- `shell.qml` boots `panelFamilies/ValoraFamily.qml`;
- active product code lives under `modules/valora/`;
- native configuration is stored through the Valora config/path APIs;
- normal installation uses Valora-owned dependency manifests and scripts;
- retired migration trees such as `modules/ii`, inherited root `services`, compatibility common modules and upstream bootstrap/sync trees are no longer part of the active source/runtime graph.

The repository keeps explicit audits to prevent those runtime dependencies from being reintroduced.

## Retained data and assets

Standalone runtime ownership does not mean that every repository byte was independently authored from a blank file. In particular, retained data and modified resources under areas such as:

- `assets/`
- `translations/`
- `defaults/`

may include material inherited, adapted or reorganized from earlier foundation work or from separate third-party projects. These resources remain subject to the applicable copyright/license terms of their sources where those terms apply.

Do not remove attribution solely because a resource no longer depends on an upstream runtime module. When replacing retained material, verify provenance and licensing of the replacement independently.

Font binaries are intentionally not vendored by Valora; required fonts are package-managed. Separate icons, shaders, prompts, translations, helper integrations, themes and other assets can have licensing requirements distinct from the shell's own source files.

## Licensing / attribution

Valora is distributed under the GNU GPLv3 for GPL-covered derivative source in this repository. The root `LICENSE` remains authoritative for the project license.

Technical rewrites can reduce architectural dependence, but they do not retroactively remove rights or notices attached to code or data that remains copied or modified. Applicable upstream and third-party notices must therefore be preserved for as long as the corresponding material remains in the project.

This file records known repository provenance and the current technical boundary. It is not a claim that every individual asset has been legally reclassified as Valora-original work.

## Valora-owned direction

Valora-specific work includes the product identity, Japanese/minimal dark-glass design direction, Context Island, native bar/launcher/control/settings/media/OSD/notification/desktop/session surfaces, Valora-owned services/configuration framework, hardware/bootstrap diagnostics, graphics/display planning and the standalone release/runtime architecture.


### SDDM composition reference

The Valora greeter composition (stacked clock, rounded action grid and separate
authentication card) was informed by ilyamiro/serpantinum,
`config/sddm/themes/material-you/Main.qml` at blob
`37a0cc48804349c8bfa362565ae57923698ec42e`.
The Valora implementation uses its own Nocturne palette and native Qt Quick
Controls; no upstream font binaries or background assets were imported.
Reference: https://github.com/ilyamiro/serpantinum/tree/master/config/sddm/themes/material-you

## Wallpaper collection

The optional category collection under `assets/wallpapers` includes 21 unchanged
wallpapers from KDE Plasma Workspace Wallpapers and 11 photographs by
masterbutler from the Linux Mint Maya collection. Per-file authors, licenses,
source links and SHA-256 hashes are in `assets/wallpapers/catalog.json`.
These assets retain their individual CC-BY-SA-4.0, CC-BY-2.0 or LGPLv3 licenses, not a blanket
relicensing as Valora code. Full license texts are in `assets/wallpapers/licenses`.
The collection also includes 20 Pepper & Carrot wallpapers by David Revoy
(CC BY 4.0) and eight GNOME 3.38 works by Jakub Steiner (CC BY-SA 3.0),
Steve Johnson and Skitterphoto (CC0). Those files were resized and encoded as
JPEGs. See [the catalogue](../../assets/wallpapers/catalog.json) for each
source and the [licence texts](../../assets/wallpapers/licenses/).

The butterfly marks in `assets/icons/` are original SVG designs for this shell.
