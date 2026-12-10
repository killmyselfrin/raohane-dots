# Raohane seasonal experience

## Purpose

Seasonal moments are a native shell experience, not a second notification daemon or
a collection of date checks scattered across QML components. The feature should make
the desktop feel alive while remaining quiet, predictable, local-first and optional.

The existing QML services remain authoritative. Seasonal presentation reuses the
theme, motion policy, notification/context surfaces, wallpaper services and Settings.
It must not replace or fork those systems.

## Product direction

### New Year celebration

At the user's local midnight crossing from December 31 to January 1:

1. Resolve the local calendar date and confirm that the new-year event has not
   already been presented for that local year.
2. Respect session state: do not show over the lock screen, an active privacy
   capture, a presentation/quiet mode, or a full-screen game.
3. Present one celebratory shell-level overlay: a short greeting, the new year,
   restrained fireworks/confetti and a clear dismiss action.
4. If the user enabled celebration audio, play a short bundled local sound or
   configured voice greeting. Audio is opt-in, has a volume cap, and must never
   bypass mute, audio routing or quiet-hours preferences.
5. Persist the event key only after presentation begins successfully. Dismissal,
   timeout and audio failure must not cause repeated popups in the same session.
6. If the machine was asleep or powered off at midnight, show a single late
   greeting after login only within a configurable grace window. Never replay a
   missed celebration days later.

The greeting must not be a normal desktop notification that can be silently lost
inside a notification stack. It is a dedicated, bounded visual moment. It must not
steal keyboard focus unless the user explicitly opens its details.

### Seasonal atmosphere

Use local calendar seasons as a baseline, with optional regional profile overrides.
The initial calendar can use meteorological seasons:

- Winter: December–February.
- Spring: March–May.
- Summer: June–August.
- Autumn: September–November.

A seasonal transition can offer a subtle atmosphere update: a small Bar accent,
a wallpaper collection suggestion, a seasonal desktop widget treatment, and a
brief Context Island greeting. It must not silently replace the wallpaper, theme,
or user's saved accent.

### Optional calendar moments

The event catalog should be data-driven and local. Initial candidates:

- New Year: January 1.
- Spring / summer / autumn / winter transition: first day of each season.
- Halloween: October 31, disabled unless enabled by the user.
- Winter holiday greeting: date and wording selected by the user's regional
  calendar profile; do not assume a religious or cultural preference.

Do not ship a large list of assumed holidays. Add events only with localized copy,
clear dates, opt-in behavior where culturally specific, and a documented reason.

## Architecture

### Seasonal coordinator

Introduce one singleton coordinator (proposed name
`RaohaneSeasonalEvents`) responsible for:

- reading local date/time and detecting date rollover;
- resolving the active season and upcoming event;
- applying per-event preferences and quiet-state gates;
- deduplicating events using stable keys such as `new-year:2027`;
- persisting the last presented event key and schema version;
- emitting a small presentation model to the shell.

It is a calendar/presentation coordinator only. It must not own notifications,
audio, wallpaper selection, theme persistence or system services.

Use a bounded timer to re-check local time and re-evaluate after resume. Do not
poll at high frequency. Handle timezone and daylight-saving changes by recalculating
from local calendar values rather than assuming a fixed 24-hour interval.

### Presentation integration

- New Year overlay: a dedicated shell-level surface mounted by
  `RaohaneFamily`, with finite animations and explicit dismissal.
- Context Island: reuse `RaohaneContext.showEvent()` for compact seasonal
  announcements, without overriding recording, camera or microphone privacy
  indicators.
- Theme: derive temporary seasonal accents through a presentation layer; never
  mutate the persisted theme preset or Matugen palette.
- Wallpaper Studio: expose seasonal collections/suggestions; never auto-apply
  without an explicit user preference.
- Notifications: use existing notification behavior for low-priority reminders
  only; do not use it as the New Year celebration surface.
- Settings: add a Seasonal Experience section under Appearance or Personalization,
  with a master switch, celebration audio, seasonal atmosphere, event toggles,
  preview and reset controls.

### Persistence

Store seasonal preferences in the existing `native.json` configuration path.
Store event deduplication state in a small versioned state file under the existing
Raohane state directory, following the startup-state persistence pattern.

Do not create a second settings database. A failed state write must fail open:
the desktop remains usable, and the coordinator must avoid rapid repeat attempts
during the current session.

## Preferences and safety gates

Required preferences:

- seasonal experience enabled;
- New Year celebration enabled;
- celebration audio enabled (default off);
- seasonal atmosphere enabled;
- optional calendar moments enabled individually;
- late greeting grace window;
- preview current event.

Required runtime gates:

- lock screen / authentication surfaces always win;
- active camera, microphone or screen recording suppresses the celebration;
- Do Not Disturb / quiet hours suppress audio and nonessential prompts;
- Game Mode and fullscreen gaming suppress the overlay;
- reduced motion replaces fireworks with a static or opacity-only greeting;
- no audio when muted; never change the user's output device or volume;
- no remote artwork, weather lookup, telemetry or network dependency.

A suppressed event remains eligible only within its documented grace window.
Dismissed events are marked seen and do not return.

## Visual and motion direction

- Keep the existing Raohane glass language and current theme tokens.
- New Year may use a richer, temporary palette (warm gold, icy white and the
  current accent) without changing the saved theme.
- Fireworks are short-lived, low-particle, bounded effects. Avoid continuous
  Canvas painting, full-screen blur, shaders and unbounded animation loops.
- Respect `RaohaneMotion.enabled`, `transformMotionEnabled` and
  `RaohanePerformance.gameModeActive`.
- Scale to logical output dimensions and support multi-monitor setups without
  duplicating the same event on every display.
- The seasonal bar treatment must be subtle and must not alter module geometry,
  hit targets, or the user's Bar Studio layout.

## Implementation stages

1. **Audit and contract** — confirm the current configuration serialization,
   state-file conventions, context priority rules, audio APIs and shell surface
   lifecycle. This document records the product/architecture contract.
2. **Calendar coordinator** — implement deterministic date/season resolution,
   rollover handling, event IDs, persistence and unit-testable date helpers.
3. **New Year presentation** — add the dedicated overlay, dismissal, late-login
   grace handling and a preview route. Keep audio disabled until its explicit
   preference and audio integration are tested.
4. **Seasonal atmosphere** — add temporary accents and wallpaper collection
   suggestions without changing saved preferences.
5. **Settings and localization** — expose controls and translate every event
   string through the existing localization system.
6. **Runtime validation** — test midnight rollover, timezone/DST changes,
   suspend/resume, duplicate suppression, lock/unlock, quiet hours, mute,
   Game Mode, reduced motion, multiple monitors and persistence failure.

## Acceptance criteria

- The New Year event appears at most once per local year and can be previewed
  without changing its seen marker.
- A missed midnight is handled only inside the configured grace window.
- Audio is opt-in, local, bounded in volume and respects mute/quiet states.
- Lock, privacy capture and Game Mode always suppress the celebration.
- Reduced motion has a non-animated presentation.
- Seasonal changes never silently replace the user's wallpaper, theme or Bar
  Studio layout.
- All existing notification, context, audio, wallpaper and theme services remain
  the source of truth.
- Date resolution and deduplication have deterministic tests; QML parsing,
  static boundary checks and live runtime checks pass before release.

## Current status

- Product and architecture contract is documented.
- Pure calendar helpers are implemented in `RaohaneSeasonalCalendar.js`:
  meteorological season resolution for northern/southern hemispheres and
  New Year greeting eligibility within a bounded local-time grace window.
- Deterministic Node tests cover season mapping, invalid dates, year boundaries,
  duplicate suppression and grace-window boundaries. The test is included in
  the existing Raohane audit workflow.
- `RaohaneSeasonalEvents.qml` now owns local-date evaluation, the active
  meteorological season, New Year eligibility, runtime suppression and a
  versioned state-file key preventing repeat greetings.
- `RaohaneNewYearCelebration.qml` is mounted as a dedicated shell overlay on
  the focused output. It does not take keyboard focus and uses finite,
  reduced-motion-aware transitions. Russian and English copy is present.
- The seasonal coordinator currently defaults to the northern-hemisphere
  calendar. A user-selectable hemisphere/region profile is not implemented.
- Celebration audio is intentionally absent and remains opt-in work for a
  later stage. Settings controls, a preview entry point in Settings, seasonal
  wallpaper collections and seasonal Bar accents are also not implemented.
- The calendar's 20 deterministic assertions pass locally. GitHub Actions
  parsed all Raohane QML files successfully on commit
  `c15cb3705650728f8e497e1e2aa4977a00af455a`; the broader boundary-audit step
  then failed without a specific failing-script diagnostic. Live Quickshell
  behavior has not been verified on a Linux desktop.
- Do not advertise the seasonal experience as release-ready until the runtime,
  preference and acceptance checks pass.
