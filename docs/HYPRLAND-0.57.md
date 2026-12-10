# Hyprland 0.57 integration notes

Research snapshot: 2026-12-11. The latest published release found during this
review is Hyprland 0.57.2. Re-check the upstream release page before making
version-specific runtime assumptions.

References:
- https://hypr.land/news/update57/
- https://github.com/hyprwm/Hyprland/releases

## Relevant 0.57 changes

| Change | Raohane opportunity | Decision |
|---|---|---|
| `hl.get_devices()` | Build a more reliable input-device inventory for Settings and device diagnostics. | Prefer this Lua API over ad-hoc parsing where its returned data is sufficient. |
| Window minimize and state-update events | Keep Overview, Task Manager and window state synchronized without extra polling. | Add a compositor event adapter; retain socket IPC fallback for older supported versions. |
| `config.unload` event | Clean up Lua-owned subscriptions and resources when configuration is unloaded. | Use for lifecycle cleanup in the managed Raohane Lua integration. |
| `hl.reload_config()` | Apply managed compositor settings through the supported Lua runtime. | Use only after validating the user's configuration and preserving unrelated settings. |
| Blur variants | Use compositor-provided blur styles where they meet the visual target. | Prototype before replacing any existing Quickshell effects. |
| `no_glow` / `no_wobble` window rules | Keep shell surfaces and utility windows stable when global effects are enabled. | Apply only to verified Raohane window identities. |
| Workspace sharing with XDPH | Native workspace selection for screen-sharing flows. | Integrate with existing portal/XDPH behavior; do not build a parallel capture path. |

## Important compatibility issue

Hyprland 0.57 removes support for the legacy `.conf` configuration format.
The current Raohane installer already has a Lua integration snippet for
Hyprland 0.55+, but when `~/.config/hypr/hyprland.lua` is absent it falls back
to writing and sourcing `hyprland.conf`.

That fallback is no longer valid on 0.57. Before claiming full 0.57 support,
the installer must detect the compositor version and do one of the following:

1. If a Lua config exists, add the managed `require("raohane")` entry without
   overwriting user content.
2. If only a legacy config exists, stop before changing the user's Hyprland
   configuration and provide a clear migration instruction. Do not silently
   create a Lua file that causes the user's existing config to be ignored.
3. If neither config exists, create a minimal Lua entry point that loads the
   managed Raohane integration.

The old hyprlang snippet remains available only for pre-0.57 releases. The installer
runs a version/config preflight before stopping the shell or changing user files:

- Existing Lua config: preserve its content and add the managed `require("raohane")` entry.
- Only legacy `.conf` on 0.57+: abort with migration guidance; do not create a Lua file.
- No config on 0.57+: create a minimal Lua entry point.
- Pre-0.57 without Lua: retain the legacy hyprlang integration.

## Architectural implications

- Keep Hyprland-specific APIs behind a small adapter. The Rust Core should not
  become a second compositor controller.
- Prefer Hyprland's event stream for window/workspace/device changes over
  repeated `hyprctl` polling.
- Use the existing socket IPC as the compatibility path until the Lua adapter
  and supported-version matrix are tested.
- Do not duplicate compositor-owned behavior (window rules, workspace state,
  screen-sharing selection) inside Raohane.
- Verify every new behavior in a real Hyprland session, including fullscreen,
  hotplug, mixed-DPI and suspend/resume.

## Work items

- [x] Fix the installer fallback for Hyprland 0.57+ with a preflight resolver and regression tests.
- [ ] Add a version/capability probe to `raohane doctor`.
- [ ] Evaluate `hl.get_devices()` for Settings device inventory.
- [ ] Evaluate minimize/state-update events for Overview and Task Manager.
- [ ] Prototype native blur variants and stable shell window rules.
- [ ] Add live-session tests before enabling any new behavior by default.
