"""Coral redo: GIANT SEA FAN. REVIEW ONLY, nothing exported.

A flat gorgonian fan on a short stalk: thick ribs radiate and fork from the stalk, a fine lattice
(Voronoi edges in fan-local coords, so cells stretch along the radius) fills between them with open
holes, the fan undulates (light / dark folds), rim and polyp dots in the accent colour. Bigger
sizes add a second, dimmer fan behind. Floor 1 / 2 / 3 / 4 (4 = rare) + wall 1 / 2 / 3.

  py draw.py art/decor/coral_seafan.py  ->  art/out/decor/coral_seafan.png
"""
import math
import os
import random

from PIL import Image, ImageDraw

from pixelkit import shade, preview
from art.decor.coral_tube import Img, _q
from art.decor.coral_shelf import _x2, ROCK
from art.decor.coral_palette import variants, glow_preview

WK = 1.0                      # wall reach calibration (wall size b reaches ~b blocks out)
EXPORT = {}
REVIEW = []
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out", "decor")


def qq(rmp, v):
    return rmp[max(0, min(len(rmp) - 1, int(round(v * (len(rmp) - 1)))))]


def _h(i, j, s):
    v = math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453
    return v - math.floor(v)


HOLES = set()


def _fan(img, r, acc, rnd, ox, oy, R, a0, span, dim, buf, layer, seed):
    holes = HOLES
    """Fan from origin (ox, oy) (stalk top), radius R, centred on angle a0 (0 = up, + = right)."""
    ph = [rnd.uniform(0, 6) for _ in range(3)]
    cell = 4.2 if R > 12 else 3.4

    def rim(a):
        return R * (1 + 0.07 * math.sin(3.1 * a + ph[0]) + 0.04 * math.sin(7.3 * a + ph[1]))
    # ribs: dichotomous forks
    ribs = set()

    def rib(a, r0, wid, depth):
        rr = r0
        while rr < rim(a) - 0.5:
            for k in ((0,) if wid == 0 else (0, 1)):
                x = ox + math.sin(a0 + a) * rr + math.cos(a0 + a) * k * 0.7
                y = oy - math.cos(a0 + a) * rr + math.sin(a0 + a) * k * 0.7
                ribs.add((int(round(x)), int(round(y))))
            rr += 0.5
            a += rnd.uniform(-0.01, 0.01)
            if depth < 3 and rr > r0 + R * 0.22 and rnd.random() < 0.06:
                d = span / (2 ** (depth + 2))
                rib(a - d, rr, max(0, wid - 1), depth + 1)
                rib(a + d, rr, max(0, wid - 1), depth + 1)
                return
    n = 3 if R > 14 else 2
    for i in range(n):
        rib(-span * 0.6 + span * 1.2 * (i + 0.5) / n, 0, 1, 0)
    minx, maxx = int(ox - R * 1.3), int(ox + R * 1.3) + 1
    miny, maxy = int(oy - R * 1.2), int(oy + R * 1.2) + 1
    for y in range(miny, maxy):
        for x in range(minx, maxx):
            dx, dy = x + 0.5 - ox, oy - (y + 0.5)
            rr = math.hypot(dx, dy)
            a = math.atan2(dx, dy) - a0
            a = (a + math.pi) % (2 * math.pi) - math.pi
            if abs(a) > span or rr > rim(a) + 0.3 or rr < 0.5:
                continue
            edge = rr > rim(a) - 0.8
            u, v = a * max(rr, 3) / cell, rr / (cell * 1.5)          # fan-local cell coords
            i0, j0 = math.floor(u), math.floor(v)
            d1 = d2 = 9
            for i in range(i0 - 1, i0 + 2):
                for j in range(j0 - 1, j0 + 2):
                    px, py = i + _h(i, j, seed), j + _h(j, i, seed + 7)
                    d = math.hypot((u - px) * cell, (v - py) * cell * 1.5)
                    if d < d1:
                        d1, d2 = d, d1
                    elif d < d2:
                        d2 = d
            is_rib = (x, y) in ribs
            mesh = (d2 - d1) < 0.7 or rr < R * 0.12
            if not (edge or is_rib or mesh):
                holes.add((x, y))
                continue
            fold = 0.5 + 0.5 * math.sin(a * 5.5 + ph[2] + rr * 0.15)       # undulating fan
            v = (0.5 + 0.45 * fold) * dim * (0.8 + 0.2 * min(1.0, rr / R + 0.3))
            if (x, y) in buf and buf[(x, y)] >= layer:
                continue
            buf[(x, y)] = layer
            if edge:
                img.put(x, y, qq(acc, v))
            elif is_rib:
                img.put(x, y, qq(r, v * 0.7))
            elif (x * 7 + y * 3) % 9 == 0 and fold > 0.5:
                img.put(x, y, qq(acc, v))                                 # polyp dot
            else:
                img.put(x, y, qq(r, v))


def _finish(img):
    cv = img.canvas()
    out = shade.outline(cv, darken=2)
    o = (out.w - cv.w) // 2
    for (x, y) in HOLES:
        if 0 <= x < cv.w and 0 <= y < cv.h and not cv.px[y, x, 3]:
            out.px[y + o, x + o, 3] = 0                              # keep lattice holes open
    HOLES.clear()
    return out.trim()


def _stalk(img, r, x, y0, y1, w, buf):
    for y in range(int(y1), int(y0) + 1):
        for k in range(w):
            buf[(x + k, y)] = 9
            img.put(x + k, y, qq(r, 0.45 if k == 0 else 0.25))


def seafan(r, b, seed, acc=None):
    rnd = random.Random(seed)
    acc = acc or r
    H = b * 8
    img = Img(int(H * 2.1) + 10, H + 4)
    base = img.h - 2
    st = max(2, int(H * 0.12))
    R = H - st - 1
    ox = img.w / 2
    buf = {}
    if b >= 4:                                                        # a dimmer fan behind
        _fan(img, r, acc, rnd, ox + R * 0.4, base - st, R * 0.75, 0.4, 0.85, 0.6, buf, 0, seed + 1)
    _fan(img, r, acc, rnd, ox, base - st, R, rnd.uniform(-0.12, 0.12), 0.95, 1.0, buf, 1, seed)
    _stalk(img, r, int(ox) - (1 if b > 1 else 0), base, base - st, 2 if b > 1 else 1, buf)
    return _finish(img)


def wall_seafan(r, b, seed, acc=None):
    """A fan out of a rock face on the right, leaning out and up."""
    rnd = random.Random(seed)
    acc = acc or r
    Rr = b * 8
    H = int(Rr * WK * 1.05) + 4
    img = Img(int(Rr * 1.5) + 16, H + 6)
    wall_x = img.w - 6
    for y in range(img.h):
        for x in range(wall_x, img.w):
            n = math.sin(x * 0.9 + y * 0.4) + math.sin(x * 0.3 - y * 0.7)
            img.put(x, y, _q(ROCK, 0.3 + 0.12 * n, x, y))
    buf = {(x, y): 9 for x in range(wall_x, img.w) for y in range(img.h)}
    R = Rr * WK
    _fan(img, r, acc, rnd, wall_x, img.h - 3, R, -0.85, 0.75, 1.0, buf, 1, seed)
    return _finish(img)


def build():
    os.makedirs(OUT, exist_ok=True)
    S = 5
    vs = variants("seafan")
    rows = [("x2 close", [_x2(seafan(vs[0][1], 3, 4, vs[0][2])), _x2(wall_seafan(vs[0][1], 2, 4, vs[0][2]))])]
    for name, r, acc in vs:
        rows.append((name, [seafan(r, bb, 61 + bb * 7 + len(name), acc) for bb in (1, 2, 3, 4)]
                     + [wall_seafan(r, wb, 5 + len(name) + wb, acc) for wb in (1, 2, 3)]))
    w = max(sum(c.w * S + 30 for c in cs) for _, cs in rows) + 120
    hh = max(c.h for _, cs in rows for c in cs) * S + 24
    im = Image.new("RGB", (w, hh * len(rows) + 60), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((12, 12), "Giant sea fan: 1 / 2 / 3 / 4 (rare) blocks + wall 1 / 2 / 3, 7 colours. Grid = 1 block.",
           fill=(235, 240, 250), font=preview._font(18))
    for j, (name, cs) in enumerate(rows):
        y0 = 50 + j * hh
        base = y0 + hh - 12
        for k in range(6):
            d.line([(110, base - k * 8 * S), (w - 10, base - k * 8 * S)], fill=(30, 60, 96))
        d.text((6, base - 30), name, fill=(240, 220, 160), font=preview._font(11))
        x = 120
        for c in cs:
            g = c.image(S)
            if "[GLOWS" in name:
                g = glow_preview(g)
            im.paste(g, (x, base - g.height), g)
            x += g.width + 30
    p = os.path.abspath(os.path.join(OUT, "coral_seafan.png"))
    im.save(p)
    print(p)
    return {}
