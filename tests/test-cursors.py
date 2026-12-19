"""Check the packed Xcursor files and the Hyprland handoff without a live seat."""
from pathlib import Path
import os
import struct
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "scripts/cursor-theme.py"


def verify(path):
    data = path.read_bytes()
    magic, header, _, count = struct.unpack_from("<4sIII", data)
    assert magic == b"Xcur" and header == 16
    sizes = set()
    for i in range(count):
        kind, size, offset = struct.unpack_from("<III", data, header + i * 12)
        length, image, subtype, _, w, h, x, y, _ = struct.unpack_from("<9I", data, offset)
        assert image == kind == 0xfffd0002 and size == subtype == w == h
        assert x < w and y < h and offset + length + w * h * 4 <= len(data)
        sizes.add(size)
    assert {24, 32, 40, 48, 64, 80, 96} <= sizes


with tempfile.TemporaryDirectory() as temp:
    home = Path(temp)
    mock = home / "hyprctl"
    mock.write_text('#!/bin/sh\necho "$@" > "$HOME/log"\necho "${RESULT:-ok}"\n')
    mock.chmod(0o700)

    def apply(name, size, result="ok"):
        env = dict(os.environ, HOME=temp, PATH=temp, RESULT=result,
                   XCURSOR_THEME="Breeze", XCURSOR_SIZE="29")
        return subprocess.run([sys.executable, SCRIPT, name, str(size)], env=env,
                              capture_output=True, timeout=8).returncode

    for name in ("Iris", "Frost", "Ink"):
        folder = ROOT / "assets/cursors" / ("Valora-" + name)
        for shape in ("default", "left_ptr", "pointer", "text", "crosshair"):
            verify(folder / "cursors" / shape)
        link = home / ".icons" / folder.name
        assert apply(name, 32, "error") != 0 and not link.is_symlink()
        assert apply(name, 32) == 0 and link.readlink() == folder
        assert apply(name, 40) == 0
        assert (home / "log").read_text().strip() == f"setcursor {folder.name} 40"
        link.unlink()
        link.write_text("personal")
        assert apply(name, 32) != 0 and link.read_text() == "personal"
    assert apply("system", 32) == 0
    assert (home / "log").read_text().strip() == "setcursor Breeze 29"
    assert apply("Iris", 0) != 0 and apply("../other", 24) != 0
print("Cursor files, sizes, fallback, link ownership and compositor failures passed")
