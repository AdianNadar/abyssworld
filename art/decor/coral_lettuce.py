"""Coral redo, one type at a time: LETTUCE / CABBAGE CORAL. REVIEW ONLY, nothing exported.

Thin ruffled sheets nested into rosettes. Each sheet is a curved ribbon whose top edge waves up
and down (the ruffles): the edge is a bright frill, the face carries growth lines parallel to the
edge, and pleat bands (lighter where the sheet folds toward the light, darker in the folds) follow
the waves. Sheets are drawn back to front, back ones taller; each casts a dark gap on the sheet
behind it. Bigger sizes join 2-3 rosettes. The wall version is half-rosettes of sheets fanning out
of a rock face. Sizes 1 / 2 / 3 blocks; the 7 bright colours.

  py draw.py art/decor/coral_lettuce.py  ->  art/out/decor/coral_lettuce.png
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

from pixelkit import shade, preview
from art.decor.coral_tube import Img, _q, COLS
from art.decor.coral_shelf import _x2, ROCK

WK = 2.2                      # wall reach calibration (wall size b reaches ~b blocks out)
EXPORT = {}
REVIEW = []
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out", "decor")


def _sheet(img, r, cx, base, w, h, dim, rnd, side=0, acc=None):
    """One ruffled sheet: an arch w wide (half-width), h tall at its crown, foot on `base`.
    side -1 / +1 = only the half toward that side (a sheet fanning out of a wall)."""
    acc = acc or r
    freq = math.tau / rnd.uniform(6.5, 9.5)                    # one ruffle every 6-9 px
    amp = rnd.uniform(0.6, 1.0) + w * 0.03
    ph = rnd.uniform(0, 6)
    lean = rnd.uniform(-0.15, 0.15)
    cols = {}
    for x in range(int(cx - w) - 1, int(cx + w) + 2):
        u = (x + 0.5 - cx) / w
        if abs(u) > 1 or (side and u * side < -0.02):
            continue
        crown = math.sqrt(1 - u * u) ** 0.8                     # arch profile
        wave = math.sin(x * freq + ph)
        top = base - h * crown - amp * wave + lean * (x - cx)
        cols[x] = (top, wave, math.cos(x * freq + ph), u)
    mask = np.zeros((img.h, img.w), bool)
    for x, (top, wave, slope, u) in cols.items():
        for y in range(int(math.floor(top)), int(base) + 1):
            if 0 <= x < img.w and 0 <= y < img.h:
                mask[y, x] = True
    img.shadow(mask)
    tops = {x: int(math.floor(c[0])) for x, c in cols.items()}
    for x, (top, wave, slope, u) in cols.items():
        t0 = tops[x]
        tl, tr = tops.get(x - 1, t0), tops.get(x + 1, t0)
        for y in range(t0, int(base) + 1):
            if not (0 <= x < img.w and 0 <= y < img.h):
                continue
            k = y - t0                                          # rows below the edge
            v = 0.5 + 0.2 * -slope - 0.08 * u                  # pleats: lit where the sheet folds toward the light
            v -= 0.04 * min(k, 8)                               # deeper down the face, darker
            if k > 2 and h > 6 and (k + int(wave * 1.5)) % 4 == 0:
                v -= 0.07                                       # growth lines parallel to the edge
            if y >= base - 1:
                v -= 0.12                                       # foot, in its own shadow
            if k == 0 or y < tl or y < tr:                      # the frill edge, continuous down steep bits
                img.put(x, y, _q(acc, (0.95 if wave > -0.3 else 0.8) * dim, x, y))
            elif k == 1:
                img.put(x, y, _q(acc, max(0.55, min(1, v + 0.15)) * dim, x, y))
            else:
                img.put(x, y, _q(r, max(0, min(1, v)) * dim, x, y))


def _rosette(img, r, cx, base, size, rnd, dim=1.0, side=0, acc=None):
    """Sheets nested back to front: back ones wide and tall, front ones lower."""
    n = 2 + int(size / 5)
    for i in range(n):
        f = i / max(1, n - 1)                                   # 0 = back
        w = size * (1.0 - 0.45 * f) + rnd.uniform(-0.8, 0.8)
        h = size * 0.95 * (1.0 - 0.55 * f) + rnd.uniform(-0.6, 0.6)
        x = cx + rnd.uniform(-1.5, 1.5) * (1 - f) + side * f * size * 0.15
        _sheet(img, r, x, base + int(f * 1.5), max(3.0, w), max(2.5, h), dim * (0.86 + 0.14 * f), rnd, side, acc)


def lettuce(r, b, seed, acc=None):
    rnd = random.Random(seed)
    H = b * 8
    img = Img(14 + b * 22, H + 8)
    base = H + 5
    cx = img.w / 2
    spec = {1: [(0, 6.5, 1.0)],
            2: [(-5, 9.0, 0.92), (6, 7.0, 1.0)],
            3: [(0, 13.0, 0.88), (-11, 8.5, 1.0), (10, 9.5, 1.0)]}[b]
    for ox, size, dim in spec:
        _rosette(img, r, cx + ox + rnd.uniform(-1, 1), base, size + rnd.uniform(-0.5, 0.5), rnd, dim, acc=acc)
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def wall_lettuce(r, b, seed, side=-1, acc=None):
    rnd = random.Random(seed)
    R = b * 8
    H = b * 8 + 2
    img = Img(int(R * 1.5) + 24, H + 12)
    wall_x = img.w - 9 if side < 0 else 8
    for y in range(img.h):
        for x in range(img.w):
            if (x >= wall_x) if side < 0 else (x <= wall_x):
                n = math.sin(x * 0.9 + y * 0.4) + math.sin(x * 0.3 - y * 0.7)
                img.put(x, y, _q(ROCK, 0.3 + 0.12 * n, x, y))
    n = b + 1
    for i in range(n):
        y = 9 + i * (H - 6) / n + rnd.uniform(-1, 1)
        _rosette(img, r, wall_x + 1, y + 3, R * 0.5 * WK * (1.0 if i == n // 2 else rnd.uniform(0.65, 0.9)), rnd, 1.0 - 0.04 * (n - i), side=side, acc=acc)
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def build():
    os.makedirs(OUT, exist_ok=True)
    S = 5
    from art.decor.coral_palette import variants
    vs = variants("lettuce")
    rows = [("x2 close", [_x2(lettuce(vs[0][1], 3, 5, vs[0][2]))])]
    for name, r, acc in vs:
        rows.append((name, [lettuce(r, b, 41 + b * 7 + len(name), acc) for b in (1, 2, 3)] + [wall_lettuce(r, wb, 3 + len(name) + wb, acc=acc) for wb in (1, 2, 3)]))
    w = max(sum(c.w * S + 30 for c in cs) for _, cs in rows) + 120
    hh = max(c.h for _, cs in rows for c in cs) * S + 24
    im = Image.new("RGB", (w, hh * len(rows) + 60), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((12, 12), "Lettuce / cabbage: 1 / 2 / 3 blocks + wall version, 7 colours. Grid = 1 block.",
           fill=(235, 240, 250), font=preview._font(18))
    for j, (name, cs) in enumerate(rows):
        y0 = 50 + j * hh
        base = y0 + hh - 12
        for k in range(5):
            d.line([(110, base - k * 8 * S), (w - 10, base - k * 8 * S)], fill=(30, 60, 96))
        d.text((6, base - 30), name, fill=(240, 220, 160), font=preview._font(11))
        x = 120
        for c in cs:
            g = c.image(S)
            if "[GLOWS" in name:
                from art.decor.coral_palette import glow_preview
                g = glow_preview(g)
            im.paste(g, (x, base - g.height), g)
            x += g.width + 30
    p = os.path.abspath(os.path.join(OUT, "coral_lettuce.png"))
    im.save(p)
    print(p)
    return {}
