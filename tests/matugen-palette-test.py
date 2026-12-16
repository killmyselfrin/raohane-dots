#!/usr/bin/env python3
"""Regression tests for the Matugen JSON adapter schema."""
import json
import os
import re
import runpy
import tempfile
from pathlib import Path

adapter = runpy.run_path(str(Path(__file__).resolve().parents[1] / "scripts" / "matugen-palette.py"))
extract_scheme = adapter["extract_scheme"]
roles = adapter["ROLES"]

# Keep the adapter parser and native.json sanitizer on one semantic role set.
config_path = Path(__file__).parents[1] / "modules/valora/config/ValoraConfig.qml"
config_source = config_path.read_text(encoding="utf-8")
config_match = re.search(
    r"function sanitizeWallpaperPalette\(value\): var \{[\s\S]*?const roles = \[([\s\S]*?)\n        \]",
    config_source,
)
assert config_match, "ValoraConfig wallpaper palette role list was not found"
config_roles = tuple(re.findall(r'"([a-z_]+)"', config_match.group(1)))
assert config_roles == tuple(roles), (
    "Matugen adapter roles and native.json sanitizer roles must match exactly"
)

# Every explicitly consumed theme role must survive both adapter and config filtering.
theme_path = Path(__file__).parents[1] / "modules/valora/ValoraTheme.qml"
theme_source = theme_path.read_text(encoding="utf-8")
theme_roles = set(re.findall(r'material(?:Color|Surface)\("([a-z_]+)"', theme_source))
assert theme_roles.issubset(set(roles)), (
    "ValoraTheme references Material roles that the palette adapter cannot emit: "
    + ", ".join(sorted(theme_roles - set(roles)))
)

# Matugen 4.x default JSON: role -> mode -> {"color": "#rrggbb"}.
current = {
    "colors": {
        "primary": {
            "dark": {"color": "#AABBCC"},
            "light": {"color": "#112233"},
        },
        "surface": {
            "dark": {"color": "#101218"},
            "light": {"color": "#FAFAFC"},
        },
        "on_surface": {
            "dark": {"color": "#E5E7EF"},
            "light": {"color": "#20212A"},
        },
        "outline": {
            "dark": {"color": "#777A86"},
            "light": {"color": "#777A86"},
        },
        "source_color": {
            "dark": {"color": "#AABBCC"},
            "light": {"color": "#AABBCC"},
        },
    }
}
dark = extract_scheme(current, "dark")
light = extract_scheme(current, "light")
assert dark == {
    "primary": "#aabbcc",
    "surface": "#101218",
    "on_surface": "#e5e7ef",
    "outline": "#777a86",
}
assert light == {
    "primary": "#112233",
    "surface": "#fafafc",
    "on_surface": "#20212a",
    "outline": "#777a86",
}
assert "source_color" not in dark

# Exercise every supported semantic role in both schemes, not only core accents.
all_roles_payload = {
    "colors": {
        role: {
            "dark": {"color": "#102030"},
            "light": {"color": "#f0e0d0"},
        }
        for role in roles
    }
}
assert set(extract_scheme(all_roles_payload, "dark")) == set(roles)
assert set(extract_scheme(all_roles_payload, "light")) == set(roles)

# Older mode-first JSON is still accepted as a compatibility path.
legacy = {
    "colors": {
        "dark": {"primary": "#ABCDEF", "surface": "#101010"},
        "light": {"primary": "#FEDCBA", "surface": "#FFFFFF"},
    }
}
assert extract_scheme(legacy, "dark") == {
    "primary": "#abcdef",
    "surface": "#101010",
}
assert extract_scheme(legacy, "light") == {
    "primary": "#fedcba",
    "surface": "#ffffff",
}

# The old output flag keeps role-first structure but removes the color wrapper.
old_output = {
    "colors": {
        "primary": {"dark": "#123456", "light": "#654321"},
        "surface": {"dark": "#010203", "light": "#fefdfc"},
    }
}
assert extract_scheme(old_output, "dark") == {
    "primary": "#123456",
    "surface": "#010203",
}

# Invalid and non-hex values must never enter the semantic palette.
invalid = {
    "colors": {
        "primary": {"dark": {"color": "red"}},
        "surface": {"dark": {"color": "#12345"}},
        "on_surface": {"dark": {"color": "#12345678"}},
        "outline": {"dark": {"color": 123}},
    }
}
assert extract_scheme(invalid, "dark") == {}
assert extract_scheme({"colors": []}, "dark") == {}
assert extract_scheme(None, "dark") == {}

# Exercise the adapter's real subprocess path with a deterministic fake Matugen.
matugen_palette = adapter["matugen_palette"]
with tempfile.TemporaryDirectory() as directory:
    root = Path(directory)
    bin_dir = root / "bin"
    bin_dir.mkdir()
    image = root / "wallpaper.png"
    image.write_bytes(b"fixture")
    fake = bin_dir / "matugen"
    fake.write_text(
        "#!/bin/sh\nfor arg in \"$@\"; do config=$arg; done\n"
        "grep -Fxq '[templates]' \"$config\" || exit 1\n"
        "printf '%s' '" + json.dumps(current) + "'\n",
        encoding="utf-8",
    )
    fake.chmod(0o755)
    previous_path = os.environ.get("PATH", "")
    try:
        os.environ["PATH"] = str(bin_dir) + os.pathsep + previous_path
        generated = matugen_palette(image)
    finally:
        os.environ["PATH"] = previous_path
    assert generated["dark"]["primary"] == "#aabbcc"
    assert generated["light"]["surface"] == "#fafafc"

# Video wallpapers are sampled through one bounded FFmpeg still frame.
matugen_source_image = adapter["matugen_source_image"]
with tempfile.TemporaryDirectory() as directory:
    root = Path(directory)
    bin_dir = root / "bin"
    bin_dir.mkdir()
    video = root / "wallpaper.mp4"
    video.write_bytes(b"video-fixture")
    fake_ffmpeg = bin_dir / "ffmpeg"
    fake_ffmpeg.write_text(
        "#!/bin/sh\nfor output do :; done\nprintf frame > \"$output\"\n",
        encoding="utf-8",
    )
    fake_ffmpeg.chmod(0o755)
    previous_path = os.environ.get("PATH", "")
    try:
        os.environ["PATH"] = str(bin_dir) + os.pathsep + previous_path
        frame = matugen_source_image(video, root)
    finally:
        os.environ["PATH"] = previous_path
    assert frame == root / "wallpaper-frame.png"
    assert frame.read_bytes() == b"frame"

# A Matugen runtime failure must preserve the built-in palette fallback.
main = adapter["main"]
with tempfile.TemporaryDirectory() as directory:
    image = Path(directory) / "wallpaper.png"
    image.write_bytes(b"fixture")
    module_globals = main.__globals__
    original_matugen = module_globals["matugen_palette"]
    original_builtin = module_globals["builtin_pair"]
    original_argv = __import__("sys").argv
    original_stdout = __import__("sys").stdout
    import io
    import sys
    output = io.StringIO()
    try:
        # runpy returns a namespace copy; patch the function's actual globals.
        module_globals["matugen_palette"] = lambda _image: (_ for _ in ()).throw(RuntimeError("simulated Matugen failure"))
        module_globals["builtin_pair"] = lambda _image, _script: ("#123456", "#abcdef")
        sys.argv = ["matugen-palette.py", "matugen", str(image)]
        sys.stdout = output
        assert main() == 0
    finally:
        module_globals["matugen_palette"] = original_matugen
        module_globals["builtin_pair"] = original_builtin
        sys.argv = original_argv
        sys.stdout = original_stdout
    fallback = json.loads(output.getvalue())
    assert fallback["provider"] == "builtin"
    assert fallback["primary"] == "#123456"
    assert fallback["secondary"] == "#abcdef"

print(f"matugen-palette-test: current, legacy, old-output and invalid-input cases pass ({len(roles)} supported roles)")
