"""Coral redo: CAULIFLOWER CORAL. REVIEW ONLY, nothing exported.

A rounded bush of stubby knobbed branch ends packed on a dome, drawn with a z-buffer: each knob is a
small shaded sphere, crevices go dark where a knob meets a nearer one, pale speckled bumps
(verrucae) on the lit tops, short stems showing through gaps at the foot. Floor 1 / 2 / 3 + wall.

  py draw.py art/decor/coral_cauliflower.py  ->  art/out/decor/coral_cauliflower.png
"""
import math
import os
import random

from PIL import Image, ImageDraw

from pixelkit import shade, preview
from art.decor.coral_tube import Img, _q
from art.decor.coral_shelf import _x2, ROCK
from art.decor.coral_palette import variants, glow_preview

WK = 0.88                      # wall reach calibration (wall size b reaches ~b blocks out)
EXPORT = {}
REVIEW = []
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out", "decor")
L = (-0.6, -0.6, 0.53)                                               # x right, y down, z to viewer


def qq(rmp, v):
    return rmp[max(0, min(len(rmp) - 1, int(round(v * (len(rmp) - 1)))))]


def _bush(img, r, acc, rnd, cx, base, rx, ry, knob, side=0, stems=True):
    """Knobs over a half-ellipse envelope at (cx, base). side -1/+1: half bush out of a wall."""
    zb, own, nrm = {}, {}, {}
    knobs = []
    tries = int(rx * ry * 2.4 / (knob * knob)) + 3
    for _ in range(tries):
        a = rnd.uniform(0, math.pi) if side == 0 else rnd.uniform(-math.pi / 2, math.pi / 2)
        f = rnd.random() ** 0.35
        if side == 0:
            kx, ky = cx + math.cos(a) * rx * f, base - math.sin(a) * ry * f
        else:
            kx, ky = cx - side * math.cos(a) * rx * f, base - math.sin(a) * ry * f
        dx, dy = (kx - cx) / rx, (ky - base) / ry
        kz = ry * math.sqrt(max(0.0, 1 - dx * dx - dy * dy)) * rnd.uniform(0.7, 1.0)
        kr = knob * rnd.uniform(0.75, 1.15) * (0.75 + 0.25 * f)
        knobs.append((kx, ky, kz, kr))
    if stems:                                                        # dark stems in the gaps at the foot
        for i in range(int(rx / 2.5)):
            sx = cx + rnd.uniform(-0.75, 0.75) * rx if side == 0 else cx - side * rnd.uniform(0, rx * 0.8)
            for y in range(int(base - ry * 0.45), int(base) + 1):
                for x in (int(sx), int(sx) + 1):
                    if (x, y) not in zb:
                        zb[(x, y)], own[(x, y)] = -5.0, -1
                        nrm[(x, y)] = (-0.7 if x == int(sx) else 0.4, 0, 0.6)
    for ki, (kx, ky, kz, kr) in enumerate(knobs):
        for y in range(int(ky - kr - 1), int(ky + kr + 2)):
            for x in range(int(kx - kr - 1), int(kx + kr + 2)):
                ddx, ddy = (x + 0.5 - kx) / kr, (y + 0.5 - ky) / kr
                q = 1 - ddx * ddx - ddy * ddy
                if q <= 0 or y > base:
                    continue
                if side and (x - cx) * side > 0.5:
                    continue
                nz = math.sqrt(q)
                z = kz + nz * kr
                if z > zb.get((x, y), -99):
                    zb[(x, y)], own[(x, y)], nrm[(x, y)] = z, ki, (ddx, ddy, nz)
    for (x, y), z in zb.items():
        nx, ny, nz = nrm[(x, y)]
        d = max(0.0, nx * L[0] + ny * L[1] + nz * L[2])
        depth = 0.55 + 0.45 * min(1.0, max(0.0, z / max(1.0, ry)))      # nearer = brighter
        foot = min(1.0, (base - y) / max(2.0, ry * 0.35))
        v = (0.2 + 0.75 * d) * depth * (0.55 + 0.45 * foot)
        k = own[(x, y)]
        if k < 0:
            img.put(x, y, qq(r, v * 0.45))
            continue
        crev = any(zb.get((x + a, y + b), -99) > z + 0.6 and own.get((x + a, y + b)) != k
                   for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        edge = any((x + a, y + b) in zb and own.get((x + a, y + b)) != k and zb[(x + a, y + b)] < z - 1.2
                   for a, b in ((1, 0), (0, 1)))
        if crev:
            img.put(x, y, qq(r, v * 0.35))
        elif d > 0.75 and nz > 0.55 and (x * 5 + y * 3 + k) % 7 == 0:
            img.put(x, y, qq(acc, min(1.0, v + 0.2)))                  # pale verruca bump
        elif d > 0.8:
            img.put(x, y, qq(acc, v))
        else:
            img.put(x, y, qq(r, v * (0.8 if edge else 1.0)))


def cauliflower(r, b, seed, acc=None):
    rnd = random.Random(seed)
    acc = acc or r
    H = b * 8
    rx = H * 0.8 + 3
    img = Img(int(rx * 2) + 8, H + 4)
    base = img.h - 2
    knob = {1: 2.2, 2: 2.8, 3: 3.3}[b]
    if b == 3 and rnd.random() < 0.5:                                 # two heads
        _bush(img, r, acc, rnd, img.w / 2 + rx * 0.35, base, rx * 0.6, H * 0.7, knob)
        _bush(img, r, acc, rnd, img.w / 2 - rx * 0.25, base, rx * 0.7, H - 1, knob)
    else:
        _bush(img, r, acc, rnd, img.w / 2, base, rx, H - 1, knob)
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def wall_cauliflower(r, b, seed, acc=None):
    rnd = random.Random(seed)
    acc = acc or r
    R = b * 8
    H = int(max(b * 8 + 2, R * 0.9 * WK * 1.6 + 4))
    img = Img(int(R * 1.5) + 20, H + 6)
    wall_x = img.w - 7
    for y in range(img.h):
        for x in range(wall_x, img.w):
            n = math.sin(x * 0.9 + y * 0.4) + math.sin(x * 0.3 - y * 0.7)
            img.put(x, y, _q(ROCK, 0.3 + 0.12 * n, x, y))
    for i in range(2):
        k = 1.0 if i == 0 else rnd.uniform(0.55, 0.75)
        rx = R * WK * k
        cy = img.h - 3 - i * rx * 0.9
        _bush(img, r, acc, rnd, wall_x, cy, rx, max(5.0, rx * 0.8), 2.4, side=1, stems=False)
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def build():
    os.makedirs(OUT, exist_ok=True)
    S = 5
    vs = variants("cauliflower")
    rows = [("x2 close", [_x2(cauliflower(vs[0][1], 3, 4, vs[0][2])), _x2(wall_cauliflower(vs[0][1], 3, 4, vs[0][2]))])]
    for name, r, acc in vs:
        rows.append((name, [cauliflower(r, bb, 61 + bb * 7 + len(name) + k * 13, acc) for bb in (1, 2, 3) for k in (0, 1)]
                     + [wall_cauliflower(r, wb, 5 + len(name) + wb, acc) for wb in (1, 2, 3)]))
    w = max(sum(c.w * S + 30 for c in cs) for _, cs in rows) + 120
    hh = max(c.h for _, cs in rows for c in cs) * S + 24
    im = Image.new("RGB", (w, hh * len(rows) + 60), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((12, 12), "Cauliflower: 1 / 2 / 3 blocks + wall, 7 colours. Grid = 1 block.", fill=(235, 240, 250), font=preview._font(18))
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
    p = os.path.abspath(os.path.join(OUT, "coral_cauliflower.png"))
    im.save(p)
    print(p)
    return {}
