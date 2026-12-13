"""Abyssal pixel font: classic 5x7 glyphs (column bytes, bit 0 = top row, bit 7 = descender),
made proportional by trimming empty columns, with a 1px dark outline baked in so text reads
over any background. Exports a BMFont (.fnt + .png) that Godot imports as a FontFile.

Native size 8 (draw at 8 for 1x, 16 for 2x: stays crisp with nearest filtering).
"""
import os

from PIL import Image

from pixelkit import Canvas
from pixelkit.catalog import write_manifest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "game", "assets", "ui")
EXPORT = {}
REVIEW = ["font_sample"]

G = [  # ASCII 32..126
    "0000000000", "00005F0000", "0007000700", "147F147F14", "242A7F2A12", "2313086462",
    "3649562050", "0005030000", "001C224100", "0041221C00", "2A1C7F1C2A", "08083E0808",
    "0050300000", "0808080808", "0060600000", "2010080402", "3E5149453E", "00427F4000",
    "4261514946", "2141454B31", "1814127F10", "2745454539", "3C4A494930", "0171090503",
    "3649494936", "064949291E", "0036360000", "0056360000", "0008142241", "1414141414",
    "4122140800", "0201510906", "3E415D594E", "7C1211127C", "7F49494936", "3E41414122",
    "7F4141413E", "7F49494941", "7F09090901", "3E41415173", "7F0808087F", "00417F4100",
    "2040413F01", "7F08142241", "7F40404040", "7F021C027F", "7F0408107F", "3E4141413E",
    "7F09090906", "3E4151215E", "7F09192946", "2649494932", "03017F0103", "3F4040403F",
    "1F2040201F", "3F4038403F", "6314081463", "0304780403", "6159494D43", "007F414141",
    "0204081020", "004141417F", "0402010204", "4040404040", "0003070800", "2054547840",
    "7F28444438", "3844444428", "384444287F", "3854545418", "00087E0902", "18A4A49C78",
    "7F08040478", "00447D4000", "2040403D00", "7F10284400", "00417F4000", "7C0478047C",
    "7C08040478", "3844444438", "FC18242418", "18242418FC", "7C08040408", "4854545424",
    "04043F4424", "3C4040207C", "1C2040201C", "3C4030403C", "4428102844", "4C9090907C",
    "4464544C44", "0008364100", "0000770000", "0041360800", "0201020402",
]
FILL = (255, 255, 255, 255)
EDGE = (6, 10, 22, 255)


def glyph(code):
    cols = [int(G[code - 32][i * 2:i * 2 + 2], 16) for i in range(5)]
    while cols and cols[0] == 0:
        cols.pop(0)
    while cols and cols[-1] == 0:
        cols.pop()
    if not cols:
        return None
    cv = Canvas(len(cols) + 2, 10)
    for x, c in enumerate(cols):
        for y in range(8):
            if c >> y & 1:
                cv.set(x + 1, y + 1, FILL)
    for y in range(10):                      # bake outline (8-neighbour)
        for x in range(cv.w):
            if cv.get(x, y)[3]:
                continue
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    if 0 <= x + dx < cv.w and 0 <= y + dy < 10 and tuple(cv.get(x + dx, y + dy)) == FILL:
                        cv.set(x, y, EDGE)
    return cv


def build():
    atlas = Canvas(256, 64)
    lines = []
    x = y = 0
    chars = []
    for code in range(32, 127):
        g = glyph(code)
        if g is None:
            chars.append(f"char id={code} x=0 y=0 width=0 height=0 xoffset=0 yoffset=0 xadvance=3 page=0 chnl=15")
            continue
        if x + g.w > 256:
            x, y = 0, y + 11
        atlas.paste(g, x, y)
        chars.append(f"char id={code} x={x} y={y} width={g.w} height=10 xoffset=-1 yoffset=-1 "
                     f"xadvance={g.w} page=0 chnl=15")
        x += g.w + 1
    lines += ['info face="Abyssal Pixel" size=8 bold=1 italic=0 charset="" unicode=1 stretchH=100 '
              'smooth=0 aa=1 padding=0,0,0,0 spacing=1,1 outline=1',
              "common lineHeight=10 base=7 scaleW=256 scaleH=64 pages=1 packed=0",
              'page id=0 file="pixel_font.png"',
              f"chars count={len(chars)}"] + chars
    os.makedirs(OUT, exist_ok=True)
    atlas.image().save(os.path.join(OUT, "pixel_font.png"))
    with open(os.path.join(OUT, "pixel_font.fnt"), "w") as f:
        f.write("\n".join(lines) + "\n")
    write_manifest("assets/ui/font.json", [{
        "name": "pixel_font", "category": "ui", "file": "assets/ui/pixel_font.png",
        "desc": "Abyssal Pixel: proportional 5x7 bitmap font with baked outline (BMFont). "
                "Size 8 = 1x, 16 = 2x. HUD default font; popups use 16."}])
    sample = Canvas(200, 24)
    cx = 2
    for i, ch in enumerate("+12 Sand  Gold Trident  -10"):
        g = glyph(ord(ch))
        if g:
            sample.paste(g, cx, 2)
            cx += g.w
        else:
            cx += 3
    return {"font_sample": sample, "font_atlas": atlas}
