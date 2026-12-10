# Raohane startup experience

## Purpose

The startup sequence, first-run setup and optional product tour are separate
experiences with separate lifetimes. They may share visual tokens and motion
policy, but one must not own or implicitly trigger another.

## Current implementation (verified on this branch)

- `shell.qml` starts the Raohane family only after `RaohaneConfig.ready`.
- `RaohaneOnboardingState` loads the persistent Welcome completion marker and
  opens the `welcome` primary surface when setup is incomplete.
- `RaohaneLanguageWelcome` owns language selection and is shown while the
  language is not chosen, or while the language picker is explicitly opened.
- `RaohaneWelcome` currently contains both the five-page first-run setup and
  a finite four-second intro animation. The intro starts when the Welcome
  PanelWindow becomes visible, so it is coupled to the Welcome surface.
- `RaohaneOnboarding` is a separate, optional guided tour. It is not the
  startup intro and must remain independently replayable.

This coupling is the principal startup-architecture issue to resolve. The
existing Welcome and language flows are already used by persistent settings
and should not be replaced wholesale.

## Implementation status (in progress)\n\n- Added a persistent startup coordinator and standalone shell-level intro.\n- Added localization readiness so startup does not race the language file.\n- Mounted the intro independently of the Welcome surface.\n- Gated automatic Welcome display on coordinator permission.\n- Removed the embedded intro animation from Welcome.\n- Static boundary checks and live QML runtime validation are still required;\n  this implementation is not yet declared runtime-verified.\n\n## Target lifecycle

1. **Shell bootstrap** — initialize configuration, localization, services and
   the existing Raohane family. Do not block shell readiness on artwork,
   animation completion, network access or optional services.
2. **Intro** — a dedicated shell-level presentation surface, not a child of
   Welcome. It presents the Raohane identity and a short desktop/workspace
   reveal. It must have an explicit skip path and a finite timeout.
3. **Language selection** — preserve the existing language picker and its
   persistence/restart behavior. On a first install, it must not compete for
   exclusive keyboard focus with the intro.
4. **Welcome setup** — preserve the existing five setup pages and their
   settings writes. The setup completion marker must only be written after
   explicit completion or the existing explicit skip action on the final page.
5. **Optional tour** — preserve the independent tour state and IPC routes.
   Completing or skipping the tour must not retroactively alter the intro
   preference or the Welcome setup marker.

## State and ordering rules

- The intro controller must wait for configuration and localization readiness
  before choosing its presentation text, and must not race the language
  picker.
- A single startup coordinator owns ordering. Welcome and language picker
  must not each attempt to start the intro.
- Intro visibility must not be represented by `welcomeOpen`; the Welcome
  surface remains independently addressable through the surface registry.
- Intro completion is idempotent. Skip, timeout, reduced-motion bypass,
  game-mode bypass, lock transition and output loss must all converge on the
  same completion path.
- A lock event must dismiss or suspend the intro without exposing Welcome
  behind the lock surface. Unlock must not unexpectedly replay a completed
  intro in the same shell session.
- The intro must not steal focus after it has completed. While visible, it
  owns focus only if no higher-priority security surface is active.
- Persist only the user's explicit intro preference (for example, replay or
  disable). Do not use the Welcome completion marker as an implicit intro
  preference.
- A failed persistence write must fail open: the desktop remains usable and
  the intro is not allowed to become a startup blocker.
- Subsequent logins should use a short, unobtrusive reveal or the user's
  disabled preference; Welcome must not reappear after setup completion.

## Motion and rendering constraints

- Respect `RaohaneMotion.enabled`,
  `RaohaneMotion.transformMotionEnabled` and
  `RaohanePerformance.gameModeActive`. Reduced motion bypasses animation
  rather than delaying shell readiness.
- Use the existing theme, typography, logo asset and wallpaper services.
  Do not introduce remote artwork, shaders, unbounded animations or a second
  theme system for the intro.
- Keep the visual composition responsive to logical output dimensions and
  monitor scale. Do not assume mode pixels equal layer-shell logical size.
- Avoid expensive full-screen blur or continuously repainting Canvas effects.
  The desktop reveal should be a bounded opacity/position transition.
- The intro must never be a prerequisite for loading the desktop surfaces.

## Implementation sequence

1. Add the shell-level intro surface and a small startup coordinator with an
   explicit state machine. Keep the current Welcome implementation intact.
2. Route first-run ordering through the coordinator: intro, language picker
   when required, then Welcome. Preserve existing config and language stores.
3. Remove the embedded intro animation from `RaohaneWelcome` only after the
   standalone surface is wired and tested.
4. Add replay/disable controls in Settings after the state model is stable.
5. Validate startup on first run, subsequent run, language change, reduced
   motion, game mode, lock/unlock, multiple outputs, and interrupted setup.

## Acceptance checks

- A fresh profile sees one intro, then language selection, then Welcome.
- A profile with language selected but setup incomplete sees intro then Welcome.
- A completed profile never sees Welcome automatically.
- Reopening Welcome from Settings does not replay the startup intro.
- Replaying the intro does not reset setup or tour completion.
- Skip and timeout produce the same final state and never leave an invisible
  input-capturing layer.
- Reduced motion and game mode bypass the intro without delaying the desktop.
- Locking during the intro cannot expose or focus Welcome beneath the lock.
- The optional guided tour remains independently replayable.
- QML parsing, qmldir registration, static boundary audits and headless
  runtime checks pass before the change is considered complete.

## Scope boundary

This work does not replace existing QML services with the Rust Core, change
Hyprland configuration ownership, or rewrite Welcome setup. The Core/QML
adapter remains a separate integration milestone.
