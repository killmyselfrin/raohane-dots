"""Activate a bundled Xcursor in Hyprland. Never replace a foreign theme."""
import os
from pathlib import Path
import subprocess
import sys

THEMES = ("Iris", "Frost", "Ink")
SIZES = (24, 32, 40, 48)


def apply(choice, size):
    if choice not in (*THEMES, "system") or size not in SIZES:
        raise ValueError("Unknown cursor selection")
    created = None
    if choice == "system":
        name = os.getenv("XCURSOR_THEME") or os.getenv("HYPRCURSOR_THEME") or "Adwaita"
        if name.startswith("Valora-"):
            name = "Adwaita"
        initial = os.getenv("XCURSOR_SIZE") or os.getenv("HYPRCURSOR_SIZE") or "24"
        size = int(initial) if initial.isdecimal() and 8 <= int(initial) <= 128 else 24
    else:
        name = "Valora-" + choice
        bundled = Path(__file__).absolute().parents[1] / "assets/cursors" / name
        if not (bundled / "cursors/left_ptr").is_file():
            raise FileNotFoundError(bundled)
        # ~/.icons is shared by libXcursor and the compositor's theme lookup.
        link = Path.home() / ".icons" / name
        link.parent.mkdir(parents=True, exist_ok=True)
        if not link.is_symlink() or link.readlink() != bundled:
            link.symlink_to(bundled, target_is_directory=True)
            created = link
    try:
        result = subprocess.run(["hyprctl", "setcursor", name, str(size)],
                                timeout=5, capture_output=True, text=True, check=True)
        if result.stdout.strip().lower() not in ("ok", ""):
            raise RuntimeError(result.stdout.strip())
    except (OSError, RuntimeError, subprocess.SubprocessError):
        if created and created.is_symlink() and created.readlink() == bundled:
            created.unlink()
        raise


if __name__ == "__main__":
    try:
        apply(sys.argv[1], int(sys.argv[2]))
    except (OSError, ValueError, RuntimeError, IndexError, subprocess.SubprocessError) as error:
        sys.exit(f"Cursor activation failed: {error}")
