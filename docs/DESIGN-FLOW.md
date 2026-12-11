# Raohane Flow — visual system

Raohane Flow is the native visual system for the Raohane desktop shell.
It aims to balance a calm, cohesive interface with predictable Quickshell
performance on ordinary Wayland systems.

All UI implementations should use Raohane-owned QML components and the
existing shared service contracts. Do not introduce third-party code, art,
fonts or binary shaders without first checking their licenses and recording
any legally required notices in the appropriate license files.

## Shared material contract — phase 1

- **Palette:** deep charcoal with a subtle plum cast, subdued lavender
  accents, clearly distinguished secondary text and muted status colors.
- **Shape:** modular islands, softly rounded panels, consistent padding
  and restrained one-pixel hairline reflections.
- **Material:** translucency comes from `RaohaneTheme.glassOpacity` and the
  `RaohaneSurface` state machine. Base usability must not depend on
  continuous wallpaper capture, expensive fragment shaders or
  full-screen blur. Compositor blur is optional and requires dedicated
  NVIDIA/Wayland and fullscreen testing.
- **Components:** Bar, Control Center, Settings, Launcher, Media, Dock,
  Notifications and desktop widgets use shared theme, motion and control
  tokens instead of isolated magic colors or duplicated state owners.
- **Customization:** the existing `raohane-dark` preset adopts Raohane
  Flow without overwriting user settings. Alternate presets, accent choices,
  reduced-motion preferences and custom Style Studio values remain available.
- **Delivery:** this initial change concerns shared visual materials, not
  a complete layout redesign or a guarantee of compositor behavior.

## UI roadmap

1. **Bar:** modular grouping, hover/focus states, workspace indicators,
   tray alignment, responsive sizing and multi-monitor recovery.
2. **Settings & Control Center:** clear navigation, balanced responsive
   cards and a single owner for each audio/network/Bluetooth control.
3. **Media:** consistent artwork, transport, progress, visualization, lyrics
   and an overlay that suspends unnecessary work when hidden.
4. **Desktop:** wallpaper-aware widgets, accessible text contrast and
   unified calendar/system/media tiles.
5. **Motion:** shared enter/exit cadence, opt-outs for Reduced Motion and
   Gaming Mode, and no off-screen animation loops.
6. **Website:** align public presentation and capture genuine screenshots
   only after the actual shell layout passes runtime validation.

## Runtime acceptance before merging

Verify behavior in an actual Hyprland session with 1920 × 1080 and compact
logical outputs, fractional scaling and fullscreen applications. Exercise
Keyboard/Mouse focus, contrast, accessibility, notification timing, panel
recovery, CPU/RSS during an extended session, GPU load and QML diagnostics.
Compare real screenshots against the desired Raohane Flow composition.
Static CI is necessary, but not a substitute for these tests.

## Raohane Design System — implementation contract

The visual identity is owned by Raohane. Reference shells may inform the quality bar
for composition, motion and finish, but their layouts, component silhouettes, assets,
copy and interaction patterns are not copied. The target is a coherent desktop
environment, not a reskin of another shell.

### Visual identity

- **Base:** graphite / charcoal surfaces with a restrained plum undertone.
- **Accent:** lavender is the default identity accent; wallpaper-derived colors are
  allowed to shift the accent, but do not replace status semantics or text contrast.
- **Materials:** layered translucent surfaces with clear depth steps. Use opacity,
  a fine outline and a subtle inner highlight to define glass; blur is optional and
  never required for readability.
- **Silhouette:** floating modular islands, generous negative space around primary
  surfaces, consistent corner families and deliberate alignment. Avoid turning every
  control into a separate pill.
- **Density:** compact operational controls in Bar and Control Center; calmer,
  larger spacing in Settings and Wallpaper Studio. Density is a layout decision,
  not a global reduction of all text and hit targets.
- **Decoration:** gradients, glow and animated accents are supporting details. They
  must not compete with labels, artwork, focus, status or primary actions.

### Ownership and palette pipeline

There is one persisted settings owner: `RaohaneConfig` and its existing
`native.json` schema. Theme rendering belongs to `RaohaneTheme`; motion belongs
to `RaohaneMotion`; shared materials belong to `RaohaneSurface`. Components must
not introduce private theme stores or shadow copies of user preferences.

The wallpaper palette path is:

1. A confirmed wallpaper change queues one bounded palette probe.
2. `scripts/matugen-palette.py` invokes Matugen in an isolated temporary config
   with `--dry-run`; user templates and hooks are not executed. The parser
   accepts Matugen 4.x role-first JSON (`colors.primary.dark.color`) as well as
   older mode-first and unwrapped role-first output. Video wallpapers are
   sampled through one bounded FFmpeg still frame rather than a looping decoder.
   The CI test locks the JSON schemas, exercises that frame path and checks that
   all 49 supported roles stay aligned between the adapter, the native.json
   sanitizer and the roles consumed by RaohaneTheme.
3. The adapter validates and returns dark/light Material roles. If Matugen is
   missing or fails, the existing built-in extractor remains the fallback.
4. `RaohaneConfig.sanitizeWallpaperPalette()` accepts only known semantic roles
   and valid hexadecimal colors before persistence.
5. `RaohaneTheme` resolves the selected light/dark scheme and exposes semantic
   roles to the shell. Matugen is a palette provider, not a second theme engine.

No additional palette generator should be introduced alongside Matugen and the
built-in fallback. A provider failure must leave the current preset usable and
must never make a wallpaper change fail.

### Semantic color contract

Prefer semantic roles over literal colors:

- **Canvas:** `background`, `backgroundElevated`.
- **Surfaces:** `surface`, `surfaceRaised`, `surfaceDeep`, `surfaceSubtle`,
  `surfaceHover`, `surfacePressed`, and the Material container roles.
- **Text:** `text`, `textMuted`, `textFaint`, plus `on_*` roles for colored
  containers.
- **Accents:** `accent`, `accentSecondary`, `accentBlue`, container and fixed
  roles.
- **Status:** `success`, `warning`, `critical`, `info`. These retain their
  meaning even when the wallpaper palette changes.
- **Edges:** `border`, `borderStrong`, `borderFaint`, `highlight`.

Use `on_primary`, `on_secondary`, `on_tertiary` and their container equivalents
for foregrounds on colored surfaces. The Raohane color helper applies a WCAG 2.x
4.5:1 contrast guard to those solid foreground/background pairs. The shared
`text`, `textMuted` and `textFaint` roles also validate Matugen's
`on_surface`, `on_surface_variant` and `outline` colors against the opaque
preset background before exposing them to components. It preserves a provider-
supplied foreground when it passes; otherwise it chooses the stronger black/white
fallback. This guard does not claim to measure translucent text over arbitrary
wallpaper pixels, so opaque or sufficiently dimmed text backplates remain required
where wallpaper is visible behind text.

### Shape, spacing and typography

- Use the existing `radiusTiny`, `radiusSmall`, `radius`, `radiusLarge` and
  `radiusHero` family. Do not introduce a new arbitrary radius for one component.
- Use `spacingTiny`, `spacingSmall`, `spacing`, `spacingLarge` and
  `panelPadding` for component rhythm.
- Preserve the existing Bar and panel geometry settings; a theme preset must not
  silently change the user's layout, widget positions or module arrangement.
- Primary headings should be distinct from labels and metadata. Secondary text is
  intentionally quieter, but must remain readable at normal desktop scaling.
- Use installed system fonts and existing icon resolution. Do not vendor fonts or
  rely on emoji/uncontrolled glyphs for core controls.
- Shared type roles live in `RaohaneTheme` (`typeTiny` through `typeDisplay`).
  Density presets adjust spacing and geometry, not font sizes; compact mode must
  preserve legibility rather than silently shrinking text.

### Motion contract

All new transitions use `RaohaneMotion` durations and easing. Respect its
reduced-motion and Game Mode gates. Animate state changes, not decoration for its
own sake. Avoid infinite loops except for an explicitly enabled, bounded-by-policy
ambient feature such as Bar Chromatic Flow; hidden surfaces must stop expensive
effects. A transition should not delay input or prevent a panel from being dismissed.

### Surface composition contract

- **Bar:** one recognizable horizontal/vertical product, consistent module rhythm,
  stable hit targets, restrained workspace state animation and clear priority for
  Context Island. Avoid making every module a floating card.
  Halo zone dividers share the density-aware spacing scale (`spacingSmall` / `spacingLarge`)
  so the left, center and right islands keep one visual rhythm across display density.
- **Context Island:** one shared focal element for media, system events and privacy
  state. Privacy indicators always outrank decorative or seasonal content.
- **Workspace dots:** inactive workspaces use a quiet 16px surface-variant circle;
  the active workspace becomes a 16×34px accent pill with a spring transition
  (spring 3.2, damping 0.28). The transition is disabled for reduced motion and
  Game Mode; urgent workspaces retain the critical semantic color.
Quick Control tiles distinguish configured controls from runtime availability.
A known tile stays visible when its backing adapter/service is absent, but is
disabled and reports an explicit unavailable state; busy controls are disabled
while applying changes, and errors retain the critical state rail. This avoids
presenting an unavailable Bluetooth adapter or EasyEffects backend as an
active, clickable control. Network, Bluetooth and audio actions remain owned by
their existing service objects.

Device Picker status feedback is explicit: Wi-Fi scanning/connecting, Bluetooth
discovery, and audio refresh each expose a bounded loading message; empty results
remain distinct from loading, while network/Bluetooth failures use the critical
semantic color. A blocked Bluetooth adapter is reported separately from an
ordinary powered-off adapter. Wi-Fi rows distinguish saved networks from new ones, and Bluetooth rows
separate pairing, connection, disconnection, paired and connected states.

- **Control Center:** a clear two-lane dashboard where available, with one owner for
  each network/audio/Bluetooth control and responsive single-column fallback.
  Header, quick controls, media, action dock, notification rail, device picker
  and footer use shared `RaohaneTheme` type roles. Device names use the caption
  role, supporting metadata uses the tiny role, and empty/error states remain
  legible. Dense controls must not introduce 7px labels or hard-coded font sizes
  that drift from the global scale.
- **Settings:** application-style navigation and one animated page host. Keep
  configuration controls in their existing pages; do not duplicate them on Home.
Wallpaper Studio and Wallpaper Selector typography follow shared semantic
roles from RaohaneTheme; compact metadata uses the smallest legible token
rather than one-off 7px labels, while density changes remain spacing-only.

- **Wallpaper Studio:** a real current-wallpaper hero, compact directory control,
  preview gallery and explicit apply action. Previewing must not mutate persisted
  state; palette extraction starts only after a confirmed change.
- **Desktop widgets:** consistent surfaces and type hierarchy, with per-widget
  faces and layout managed by the existing registry and Studio.

### Acceptance gates

Before a visual change is considered complete:

1. QML parses and all relevant boundary audits pass.
2. Semantic roles remain valid for dark and light presets, Matugen output and
   built-in fallback.
3. Colored controls retain at least 4.5:1 foreground contrast where measurable.
4. Reduced motion, Game Mode, keyboard focus and compact logical outputs remain
   correct.
5. Existing settings serialize through `native.json` without schema churn unless
   a migration is explicitly added and tested.
6. Capture genuine screenshots at Full HD and a compact output after running the
   shell on Hyprland. Static QML parsing is not visual runtime validation.

