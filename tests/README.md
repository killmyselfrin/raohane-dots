# Valora checks

Run these commands from the repository root. Start with the main audit and add the checks for the area you changed.

| Area | Command |
| --- | --- |
| Shell and configuration | `bash tests/valora-audit.sh` |
| QML modules and imports | `bash tests/qmldir-boundary-audit.sh` |
| Installation and updates | `bash tests/standalone-runtime-audit.sh` |
| Files shipped to the desktop | `bash tests/runtime-payload-audit.sh` |
| Licenses and source layout | `bash tests/source-lineage-audit.sh` |
| Profile migration | `python3 tests/test-profile-import.py` |
| Settings persistence with Quickshell | `bash tests/check-config-persistence.sh` |

The installer runs the main audit from the checkout when ripgrep is available. The installed shell uses the helpers in [scripts](../scripts/) and leaves the tests in the checkout.

See [release validation](../docs/RELEASE-VALIDATION.md) for checks that require a running Hyprland session.
