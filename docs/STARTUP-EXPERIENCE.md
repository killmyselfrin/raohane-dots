# Valora startup

ValoraStartupState waits for configuration, language and startup preferences.
The first unlocked session shows a finite butterfly animation. Click or press
any key to skip it. The desktop is immediately available afterwards. There is
no setup wizard. Language selection is available on request in Settings.

The state file is `$XDG_STATE_HOME/quickshell/valora/startup-v1.state`
(with the usual XDG fallback). Existing intro preferences survive upgrades.
The first-run animation is skipped with reduced motion or game mode.
Settings → About can replay the intro. Locking interrupts it and releases
keyboard focus. A pending first intro resumes after unlocking.

Run `bash tests/welcome-boundary-audit.sh` and check fresh and returning
profiles in a Wayland session. Verify immediate dismissal, language selection,
a single intro on the focused output and lock precedence.
