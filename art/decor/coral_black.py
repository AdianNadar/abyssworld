"""Coral redo: BLACK CORAL. REVIEW ONLY, nothing exported.

Feathery bottlebrush colonies: thin stems with a dark skeleton core fork a few times, and every stem
carries fine 1 px pinnules (side twigs) angled upward, alternating sides, polyp dots on their tips.
Back stems dimmer. Floor 1 / 2 / 3, wall 1 / 2 / 3.

  py draw.py art/decor/coral_black.py  ->  art/out/decor/coral_black.png
"""
import math
import os
import random

from PIL import Image, ImageDraw

from pixelkit import shade, preview
from art.decor.coral_tube import Img, _q
from art.decor.coral_shelf import _x2, ROCK
from art.decor.coral_palette import variants, glow_preview

WK = 1.35                      # wall reach calibration (wall size b reaches ~b blocks out)
EXPORT = {}
REVIEW = []
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out", "decor")


def qq(rmp, v):
    return rmp[max(0, min(len(rmp) - 1, int(round(v * (len(rmp) - 1)))))]


def _put(img, buf, q, layer, col):
    if buf.get(q, -1) > layer:
        return
    buf[q] = layer
    img.put(*q, col)


def _stem(img, r, acc, rnd, x, y, ang, length, dim, buf, layer, depth=0, pin=3.0):
    steps = int(length * 2)
    side = rnd.choice((-1, 1))
    for i in range(steps):
        t = i / steps
        ang += rnd.uniform(-0.05, 0.05)
        ang *= 0.985
        x += math.sin(ang) * 0.5
        y -= math.cos(ang) * 0.5
        core = (int(round(x)), int(round(y)))
        _put(img, buf, core, layer + 0.5, qq(r, 0.2 * dim + 0.08))       # dark skeleton
        if i % 4 == 0 and t > 0.1:                                       # pinnule
            side = -side
            pl = pin * (1.0 - 0.55 * t) + rnd.uniform(-0.4, 0.4)
            pa = ang + side * rnd.uniform(0.8, 1.05)
            for k in range(1, int(pl * 2) + 1):
                px = x + math.sin(pa) * k * 0.5
                py = y - math.cos(pa) * k * 0.5
                lit = 1.0 if side < 0 else 0.72
                _put(img, buf, (int(round(px)), int(round(py))), layer,
                     qq(r, (0.45 + 0.4 * k / (pl * 2)) * lit * (0.55 + 0.45 * dim)))
            _put(img, buf, (int(round(px)), int(round(py))), layer, qq(acc, (0.7 + 0.3 * dim) * (1 if side < 0 else 0.8)))
        if depth < 2 and 0.25 < t < 0.7 and rnd.random() < 0.035:
            s = rnd.choice((-1, 1))
            _stem(img, r, acc, rnd, x, y, ang + s * 0.55, length * (1 - t) * 0.85, dim, buf, layer, depth + 1, pin * 0.85)
            ang -= s * 0.15
    _put(img, buf, (int(round(x)), int(round(y))), layer, qq(acc, 0.8 + 0.2 * dim))


def black(r, b, seed, acc=None):
    rnd = random.Random(seed)
    acc = acc or r
    H = b * 8
    img = Img(int(H * 1.3) + 14, H + 4)
    by = img.h - 2
    cx = img.w / 2
    n = {1: 1, 2: 2, 3: 3}[b]
    buf = {}
    for j in range(n):
        f = (j + 0.5) / n - 0.5 if n > 1 else 0
        _stem(img, r, acc, rnd, cx + f * 5, by, f * 0.9 + rnd.uniform(-0.1, 0.1), H * rnd.uniform(1.1, 1.25) - 1,
              0.6 + 0.4 * (j + 1) / n, buf, j, 0, 2.2 + 0.7 * b)
    for x in range(int(cx) - 2, int(cx) + 3):
        img.put(x, by, qq(r, 0.15))
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def wall_black(r, b, seed, acc=None):
    rnd = random.Random(seed)
    acc = acc or r
    R = b * 8
    H = b * 8 + 2
    img = Img(int(R * 1.6) + 20, H + int(R * 0.8) + 4)
    wall_x = img.w - 6
    for y in range(img.h):
        for x in range(wall_x, img.w):
            n = math.sin(x * 0.9 + y * 0.4) + math.sin(x * 0.3 - y * 0.7)
            img.put(x, y, _q(ROCK, 0.3 + 0.12 * n, x, y))
    buf = {(x, y): 99 for x in range(wall_x, img.w) for y in range(img.h)}
    for j in range(max(1, b - 1) + 1):
        y = img.h - 3 - j * (H * 0.4)
        _stem(img, r, acc, rnd, wall_x, y, -1.25 + rnd.uniform(-0.1, 0.1), R * WK * (1.0 if j == 0 else 0.8), 0.7 + 0.3 * j, buf, j, 0, 2.0 + 0.6 * b)
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def build():
    os.makedirs(OUT, exist_ok=True)
    S = 5
    vs = variants("black")
    rows = [("x2 close", [_x2(black(vs[0][1], 3, 4, vs[0][2])), _x2(wall_black(vs[0][1], 2, 8, vs[0][2]))])]
    for name, r, acc in vs:
        rows.append((name, [black(r, bb, 61 + bb * 7 + len(name) + k * 17, acc) for bb in (1, 2, 3) for k in (0, 1)]
                     + [wall_black(r, wb, 5 + len(name) + wb, acc) for wb in (1, 2, 3)]))
    w = max(sum(c.w * S + 30 for c in cs) for _, cs in rows) + 120
    hh = max(c.h for _, cs in rows for c in cs) * S + 24
    im = Image.new("RGB", (w, hh * len(rows) + 60), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((12, 12), "Black coral: floor 1 / 2 / 3, wall 1 / 2 / 3, 7 colours. Grid = 1 block.",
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
                g = glow_preview(g)
            im.paste(g, (x, base - g.height), g)
            x += g.width + 30
    p = os.path.abspath(os.path.join(OUT, "coral_black.png"))
    im.save(p)
    print(p)
    return {}
