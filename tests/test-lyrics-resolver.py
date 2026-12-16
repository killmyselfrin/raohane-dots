"""Offline lyric selection and local profile tests."""
import os
from pathlib import Path
import runpy
import tempfile
from unittest.mock import patch

resolver = runpy.run_path(str(Path(__file__).resolve().parents[1] / "scripts" / "lyrics-resolve.py"))
meta = dict(artist="Vela", title="Northern Lights", duration=192, album="Winter")
record = dict(artistName="Vela", trackName=meta["title"], duration=192, syncedLyrics="[00:01]Снег")
wrong = dict(record, duration=280)
assert not resolver["record_matches"](wrong, meta)
assert resolver["choose_best"]([wrong, record], meta) == record
with tempfile.TemporaryDirectory() as temp, patch.dict(os.environ, {"XDG_CONFIG_HOME": temp}):
    folder = Path(temp) / "valora/lyrics"
    folder.mkdir(parents=True)
    name = folder / "Vela - Northern Lights"
    name.with_suffix(".txt").write_text("Plain lyrics")
    name.with_suffix(".lrc").write_text("\ufeff[00:01]Снег")
    with patch("urllib.request.urlopen", side_effect=AssertionError("local lyrics must stay offline")):
        status, local = resolver["resolve"](meta)
        assert status == "local" and local["syncedLyrics"] == record["syncedLyrics"]
        name.with_suffix(".lrc").write_text("")
        assert resolver["resolve"](meta)[1]["plainLyrics"] == "Plain lyrics"
        assert resolver["local_record"](dict(meta, title="../../outside")) is None
        name.with_suffix(".lrc").write_text("x" * (512 * 1024 + 1))
        assert resolver["resolve"](meta)[1]["plainLyrics"] == "Plain lyrics"
print("Local lyric priority, plain fallback and duration checks passed")
