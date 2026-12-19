"""Rebuild Valora's original Xcursor files and SVG previews with PySide6 (development only)."""
from pathlib import Path
import struct
from PySide6.QtCore import QByteArray, Qt
from PySide6.QtGui import QImage, QPainter
from PySide6.QtSvg import QSvgRenderer

ROOT = Path(__file__).resolve().parents[1] / "assets/cursors"
THEMES = {
    "Iris": ("#c7afff", "#211931", "#faf4ff", "M4 3L28 19L17 20L11 29Z"),
    "Frost": ("#f4fcff", "#142637", "#69cde9", "M4 3L26 19L17 19L22 27L17 30L12 21L5 27Z"),
    "Ink": ("#1b2032", "#fcfcff", "#93f4d2", "M4 3Q4 1 7 4L27 17Q30 20 25 20L17 20L11 27Q8 31 7 25Z")
}
SIZES = (24, 32, 40, 48, 64, 80, 96)
IMAGE = 0xfffd0002


def cursor(svg, hot):
    renderer = QSvgRenderer(QByteArray(svg.encode()))
    assert renderer.isValid()
    offset = 16 + 12 * len(SIZES)
    toc = bytearray(struct.pack("<4sIII", b"Xcur", 16, 0x10000, len(SIZES)))
    frames = bytearray()
    for size in SIZES:
        toc.extend(struct.pack("<III", IMAGE, size, offset + len(frames)))
        image = QImage(size * 4, size * 4, QImage.Format_ARGB32_Premultiplied)
        image.fill(0)
        painter = QPainter(image)
        renderer.render(painter)
        painter.end()
        image = image.scaled(size, size, Qt.IgnoreAspectRatio, Qt.SmoothTransformation)
        x, y = (round(n * size / 32) for n in hot)
        frames.extend(struct.pack("<9I", 36, IMAGE, size, 1, size, size, x, y, 0))
        frames.extend(image.constBits())
    return toc + frames


for name, (base, outline, detail, arrow) in THEMES.items():
    folder = ROOT / ("Valora-" + name)
    dest = folder / "cursors"
    dest.mkdir(parents=True, exist_ok=True)
    (folder / "index.theme").write_text(f"[Icon Theme]\nName=Valora {name}\nInherits=Adwaita\n")
    for names, hotspot, shape, accent in [
        (("left_ptr", "default", "arrow"), (4, 3), arrow, "M7 8L20 17L11 15Z"),
        (("hand2", "hand1", "pointer"), (12, 4),
         "M10 15V5a2.5 2.5 0 0 1 5 0v7q2-4 5-1q3-2 5 1q4-1 4 4l-3 13H13L4 17q-1-5 6-2Z",
         "M13 21H25L24 25H15Z"),
        (("xterm", "text"), (16, 16), "M9 3H23V7H18V25H23V29H9V25H14V7H9Z", "M15 10H17V22H15Z"),
        (("crosshair", "cross"), (16, 16), "M14 3H18V14H29V18H18V29H14V18H3V14H14Z", "M14 14H18V18H14Z")
    ]:
        svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32">'
               f'<path d="{shape}" fill="{base}" stroke="{outline}" stroke-width="2" stroke-linejoin="round"/>'
               f'<path d="{accent}" fill="{detail}"/></svg>\n')
        if names[0] == "left_ptr":
            (folder / "preview.svg").write_text(svg)
        (dest / names[0]).write_bytes(cursor(svg, hotspot))
        for alias in names[1:]:
            path = dest / alias
            if not path.is_symlink():
                path.symlink_to(names[0])
