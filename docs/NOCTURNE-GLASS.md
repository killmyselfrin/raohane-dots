# Nocturne Glass — surface and depth system

Status: scoped installer implementation is in place; live visual validation is
still required before treating the effect as release-ready. The installer adds
backdrop blur only to the verified Control Center, Launcher and Overview
namespaces, using the syntax for the detected Hyprland configuration path.

## Current baseline discovered in the repository

Raohane already has part of this visual language; this proposal is an extension,
not a replacement:

- `RaohaneTheme.qml` exposes `glass`, `glassStrong`, `glassDeep`,
  `surfacePanel`, `surfaceCard`, `surfaceMuted`, Matugen-backed semantic
  surface roles, and the persisted `glassOpacity` style value.
- `RaohaneSurface.qml` is already the shared stateful surface primitive. It
  supplies translucent fills, a restrained inner rim, a one-pixel sheen,
  state borders and motion-aware interaction feedback.
- Control Center is already a transparent `PanelWindow` with the explicit
  layer-shell namespace `quickshell:raohane-control-center`; its main panel
  uses the shared `RaohaneSurface`.

The missing layer was not another glass card component or another opacity
slider. The installer now adds carefully scoped compositor backdrop blur for
the three large floating surfaces, while preserving the existing theme/config
ownership. The effect still requires validation in a real Hyprland session.

## Verified layer-surface inventory

The current `main` QML sources declare these exact layer-shell namespaces:

| Surface | Namespace | Glass decision |
| --- | --- | --- |
| Control Center | `quickshell:raohane-control-center` | First blur pilot candidate |
| Launcher | `quickshell:raohane-launcher` | Floating blur candidate after pilot |
| Overview | `quickshell:raohane-overview` | Floating blur candidate after pilot |
| Wallpaper Selector | `quickshell:raohane-wallpaper-selector` | Keep conservative: its cinematic mode intentionally exposes the wallpaper |
| Settings | `quickshell:raohane-settings` | Keep mostly opaque for dense, text-heavy content |
| Bar | `quickshell:raohane-bar` | Do not blur by default; Context Island is composed inside this Bar surface |

Context Island is a QML child of the Bar, not an independently declared
`PanelWindow` layer surface. It therefore has no separate layer namespace and
must not be targeted by a guessed namespace rule. Its ambient treatment belongs
to the existing QML surface and Bar styling.

This inventory is source-verified against the QML declarations. It is not a
substitute for checking the live output of `hyprctl layers` on a running
session; the runtime namespace must still be confirmed before enabling a rule.
Other surfaces remain out of scope until their actual layer declarations are
inspected.

## Hyprland compatibility boundary

The installer has two configuration paths: a legacy hyprlang snippet and a
Lua snippet. It selects Lua when the user's `hyprland.lua` already exists;
Hyprland 0.57+ requires Lua and the installer refuses to silently replace an
existing legacy-only setup. The Lua snippet uses the `hl.*` API (including
`hl.layer_rule({...}))); legacy installations must use the exact
`layerrule` syntax supported by their installed Hyprland version. Never put
Lua calls in a hyprlang file or legacy keywords in a Lua file.

For Lua mode, the documented rule shape is
`hl.layer_rule({ match = { namespace = "..." }, blur = true })`. For modern
hyprlang mode, current layer-rule documentation uses
`layerrule = blur on, match:namespace <namespace>`. The implementation must
branch on the installer's actual configuration mode, not merely a guessed
version threshold.

The 0.56+ background-effect protocol and Quickshell client support must be
evaluated separately before relying on it; a version number alone does not
prove that a given layer advertises the protocol.

## Intent

Give Raohane a recognizable depth language: Material You color roles from the
single Matugen pipeline, layered translucent surfaces, restrained backdrop
blur, subtle edge lighting and deliberate elevation. The target is a polished,
quiet desktop shell — not a screen covered in identical glass cards.

Glass is a surface treatment, not a second theme engine. It must not introduce
another accent picker, palette source, or duplicate appearance settings.

## Surface hierarchy

Use shared semantic surface roles, not per-widget arbitrary RGBA values:

| Role | Treatment | Typical use |
| --- | --- | --- |
| `base` | Opaque/near-opaque Material surface | Settings content, dense lists, text-heavy panes |
| `floating` | Translucent surface + backdrop blur where supported | Control Center, launcher, overview, popovers |
| `elevated` | Slightly brighter translucent fill, fine outline and restrained shadow | Menus, device pickers, focused cards |
| `accented` | Matugen-derived tint over a readable surface | Selected item, active media state, primary action |
| `ambient` | Very low-contrast gradient or highlight | Context Island, media hero, wallpaper preview |

Do not apply backdrop blur to every nested card. A floating window may own one
blurred backdrop; children should normally use translucent fills and borders.
This avoids repeated blur passes and preserves visual hierarchy.

## Visual rules

- Keep text and icons at accessible contrast over both bright and dark
  wallpapers. Blur is not a substitute for an opaque enough scrim.
- Use a thin, low-contrast inner highlight on the upper edge and a quieter
  outline on the remaining perimeter. Avoid bright neon borders.
- Use a soft shadow only to separate a floating surface from its background;
  do not stack several large shadows.
- Let Matugen semantic roles drive fills, outlines, focus and selected states.
  Do not sample arbitrary accent colors independently in each component.
- Keep corners consistent with the shared shape scale. Do not give every nested
  tile the same oversized radius.
- Reserve stronger translucency for large floating surfaces. Dense Settings
  pages and long text remain mostly opaque for legibility.
- Use wallpaper imagery as ambient context only; avoid placing important text
  directly over detailed image regions without a scrim.

## Technical ownership

### 1. Compositor backdrop

Backdrop blur belongs to the Hyprland layer-surface/window rule, not a QML
`MultiEffect` applied to a screenshot of the desktop. QML cannot reliably
sample arbitrary pixels behind its own layer surface. Keep the compositor
responsible for the actual background blur.

Before changing any Hyprland rules:

1. Inspect the exact namespace/title/class emitted by each Quickshell surface.
2. Confirm the installed Hyprland version and supported layer-rule syntax.
3. Add narrowly scoped rules only for the intended Raohane floating surfaces.
4. Keep a no-blur fallback for unsupported compositor versions and GPU paths.
5. Verify that wallpaper, other windows and nested Raohane surfaces are not
   accidentally blurred.

Do not apply global blur rules to all layer surfaces or all windows.

### 2. QML foreground treatment

The QML surface component owns only the foreground treatment: semantic fill,
tint, border, inner highlight, corner shape, and optional shadow. Prefer a
small shared component/API over copied Rectangle styling in each widget.

The component must:
- accept a semantic surface role rather than arbitrary hard-coded colors;
- consume the existing central theme/Matugen roles;
- expose a deterministic opaque fallback;
- avoid expensive live shader effects on every child;
- preserve clipping, pointer input, keyboard focus and accessibility;
- avoid capturing the desktop or creating recursive layer effects.

Use Qt Quick Effects only for effects whose input is content inside the QML
scene (for example a subtle foreground glow or image treatment). Do not use it
as a pretend backdrop blur.

### 3. Performance and capability policy

- Backdrop blur is declared only for Control Center, Launcher and
  Overview. The existing Gaming mode disables Hyprland decoration blur globally;
  leaving Gaming mode reloads the user's config and restores the layer rules.
- Provide a user-level Glass intensity setting only if it can be implemented as
  one global policy with clear values (Off / Subtle / Balanced). Do not add
  separate blur sliders to individual widgets.
- Reduced transparency must force opaque surfaces; reduced motion must suppress
  animated highlights and transitions independently.
- If the compositor does not support the requested blur rule, use the same
  semantic fill and border without blur. No broken transparent text.
- Avoid animated noise, continuously moving gradients, large-radius multi-pass
  QML blur and full-screen shader layers.
- Test idle CPU/GPU usage and frame pacing with Control Center, Launcher,
  Overview and Wallpaper Selector open and closed.

## Rollout order

1. Inventory all Quickshell layer surfaces and their exact namespaces. (Source inventory complete; live `hyprctl layers` confirmation remains.)
2. Reuse the existing semantic surface tokens and shared `RaohaneSurface` primitive.
3. Add scoped compositor blur rules for Control Center, Launcher and Overview in the installer.
4. Validate contrast, focus, clipping, touch targets and performance on real Hyprland hardware.
5. Refine Context Island and Bar accents in QML only; do not blur the entire Bar layer.
6. Apply selectively to Settings and Wallpaper Studio; keep dense content
   surfaces readable and mostly opaque.
7. Add one global Glass policy only after the fallback and performance paths
   are proven.

## Acceptance checklist

- [x] No blur rule is global; installer rules target source-verified namespaces.
- [ ] Confirm those namespaces in live `hyprctl layers` before release.
- [ ] No duplicate palette/accent/theme controls are introduced.
- [ ] Off / unsupported / reduced-transparency paths remain legible and usable.
- [ ] Material roles update live when Matugen regenerates the palette.
- [ ] Text contrast is checked over bright, dark and highly detailed wallpapers.
- [ ] Keyboard focus, popover stacking, clipping and pointer input remain correct.
- [ ] No accidental blur of nested surfaces or unrelated windows.
- [ ] CPU/GPU and frame pacing are measured on supported hardware.
- [ ] Confirm Gaming mode disables blur and normal mode restores it on both
  Lua and legacy configuration paths.
- [ ] Screenshots are captured from a real Hyprland session at 1080p and a
  smaller logical resolution before enabling the treatment by default.

## Explicit non-goals

- Making every panel transparent.
- Recreating another shell's UI pixel-for-pixel.
- Adding a parallel theme or color-generation system.
- Shipping a blur slider before the compositor and fallback behavior are tested.
- Claiming a visual result from static QML checks alone.
