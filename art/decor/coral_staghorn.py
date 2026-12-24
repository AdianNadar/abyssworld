"""Coral redo: STAGHORN. REVIEW ONLY, nothing exported.

Antler branches grown recursively (upward-outward, forking, tapering), drawn back to front as shaded
cylinders with knobbly radial polyps along them and pale axial tips. Floor 1 / 2 / 3 blocks + a wall
version growing out of a rock face. 7 colours (coral_palette "staghorn").

  py draw.py art/decor/coral_staghorn.py  ->  art/out/decor/coral_staghorn.png
"""
import math
import os
import random

from PIL import Image, ImageDraw

from pixelkit import shade, preview
from art.decor.coral_tube import Img
from art.decor.coral_shelf import _x2, ROCK
from art.decor.coral_tube import _q
from art.decor.coral_palette import variants, glow_preview

WK = 1.15                      # wall reach calibration (wall size b reaches ~b blocks out)
EXPORT = {}
REVIEW = []
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out", "decor")


def qq(rmp, v):
    return rmp[max(0, min(len(rmp) - 1, int(round(v * (len(rmp) - 1)))))]


def _grow(segs, rnd, x, y, ang, w, life, top, layer, step=2.2):
    """Grow one branch from (x, y) heading ang (0 = up, + = right). Appends segments."""
    while life > 0:
        ang += rnd.uniform(-0.15, 0.15)
        ang *= 0.97                                                  # bend back toward vertical
        nx, ny = x + math.sin(ang) * step, y - math.cos(ang) * step
        if ny < top:
            nx, ny = x + math.sin(ang) * step * 0.5, max(top, y - math.cos(ang) * step * 0.5)
            life = 0
        w2 = max(0.55, w * 0.9)
        segs.append(((x, y), (nx, ny), w, w2, layer, life <= 1))
        x, y, w = nx, ny, w2
        life -= 1
        if life > 2 and rnd.random() < 0.3:                         # fork
            s = rnd.choice((-1, 1))
            _grow(segs, rnd, x, y, ang + s * rnd.uniform(0.35, 0.55), w * 0.85, life - rnd.randint(1, 3), top, layer, step)
            ang -= s * rnd.uniform(0.25, 0.45)


def _draw(img, segs, r, acc, buf):
    """Cylinder-shaded segments (light from upper left), back layers dimmer, z by layer."""
    for (a, b, w0, w1, layer, tip) in sorted(segs, key=lambda s: s[4]):
        dim = (0.62, 0.82, 1.0)[layer]
        (x0, y0), (x1, y1) = a, b
        L = max(0.5, math.hypot(x1 - x0, y1 - y0))
        nx, ny = -(y1 - y0) / L, (x1 - x0) / L
        if nx < 0:
            nx, ny = -nx, -ny
        n = int(L * 3) + 1
        for i in range(n + 1):
            t = i / n
            cx, cy = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            w = w0 + (w1 - w0) * t
            k = -w
            while k <= w:
                px, py = int(round(cx + nx * k)), int(round(cy + ny * k))
                u = k / max(w, 0.5)
                nz = math.sqrt(max(0.0, 1 - u * u))
                v = (0.2 + 0.75 * max(0.0, -0.55 * u + 0.83 * nz)) * dim
                ramp = acc if (tip and t > 0.35) else r
                if tip and t > 0.35:
                    v = min(1.0, v + 0.15)
                if buf.get((px, py), -1) <= layer:
                    buf[(px, py)] = layer
                    img.put(px, py, qq(ramp, v))
                k += 0.5
        # knobbly radial polyps: a pale bump poking out on alternate sides
        if not tip and L > 1:
            for i, t in enumerate((0.3, 0.8)):
                if (int(x0 * 7 + y0 * 13 + i) % 3) == 0:
                    continue
                sd = 1 if (int(x0 * 5 + y0 * 3 + i) % 2) else -1
                w = w0 + (w1 - w0) * t
                px = int(round(x0 + (x1 - x0) * t + nx * sd * (w + 1)))
                py = int(round(y0 + (y1 - y0) * t + ny * sd * (w + 1)))
                if (px, py) not in buf and (int(px * 3 + py) % 2):
                    buf[(px, py)] = layer
                    img.put(px, py, qq(r, (0.85 if sd < 0 else 0.5) * dim))


def staghorn(r, b, seed, acc=None):
    rnd = random.Random(seed)
    acc = acc or r
    H = b * 8
    W = int(H * 1.6) + 10
    img = Img(W + 8, H + 4)
    base = img.h - 2
    top = 1.5
    segs = []
    trunks = {1: 2, 2: 2, 3: 3}[b]
    life = {1: 4, 2: 8, 3: 12}[b]
    w0 = {1: 1.2, 2: 1.6, 3: 1.9}[b]
    cx = img.w / 2
    for i in range(trunks):
        f = (i + 0.5) / trunks - 0.5
        layer = 1 if trunks == 2 else (0 if i % 2 else 2) if b > 1 else 2
        if b == 3 and i == trunks // 2:
            layer = 2
        x = cx + f * W * 0.3 + rnd.uniform(-1, 1)
        _grow(segs, rnd, x, base, f * 1.3 + rnd.uniform(-0.15, 0.15), w0 * rnd.uniform(0.9, 1.1),
              life + rnd.randint(-1, 1), top + rnd.uniform(0, H * 0.15), layer)
    buf = {}
    _draw(img, segs, r, acc, buf)
    for x in range(img.w):                                            # encrusting foot
        for y in range(base - 1, base + 1):
            if (x, y) in buf and y == base:
                img.put(x, y, qq(r, 0.18))
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def wall_staghorn(r, b, seed, acc=None, side=-1):
    """Branches out of a rock face on the right (side -1), curving up."""
    rnd = random.Random(seed)
    acc = acc or r
    R = b * 8
    H = b * 8 + 2
    img = Img(int(R * 1.6) + 20, H + int(R * 0.6) + 4)
    wall_x = img.w - 7
    for y in range(img.h):
        for x in range(wall_x, img.w):
            n = math.sin(x * 0.9 + y * 0.4) + math.sin(x * 0.3 - y * 0.7)
            img.put(x, y, _q(ROCK, 0.3 + 0.12 * n, x, y))
    segs = []
    for i in range(max(2, b)):
        y = img.h - 4 - i * (H - 6) / max(2, b) + rnd.uniform(-1, 1)
        _grow(segs, rnd, wall_x, y, -1.5 + rnd.uniform(-0.1, 0.1), 1.3 + 0.1 * b,
              max(2, int(R * WK / 2.2 * (1.0 if i == 0 else rnd.uniform(0.7, 0.95)))), 1, 2 if i % 2 == 0 else 1)
    buf = {(x, y): 9 for x in range(wall_x, img.w) for y in range(img.h)}
    _draw(img, segs, r, acc, {})
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def build():
    os.makedirs(OUT, exist_ok=True)
    S = 5
    vs = variants("staghorn")
    rows = [("x2 close", [_x2(staghorn(vs[0][1], 3, 4, vs[0][2])), _x2(wall_staghorn(vs[0][1], 3, 4, vs[0][2]))])]
    for name, r, acc in vs:
        rows.append((name, [staghorn(r, bb, 61 + bb * 7 + len(name) + k * 13, acc) for bb in (1, 2, 3) for k in (0, 1)]
                     + [wall_staghorn(r, wb, 5 + len(name) + wb, acc) for wb in (1, 2, 3)]))
    w = max(sum(c.w * S + 30 for c in cs) for _, cs in rows) + 120
    hh = max(c.h for _, cs in rows for c in cs) * S + 24
    im = Image.new("RGB", (w, hh * len(rows) + 60), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((12, 12), "Staghorn: 1 / 2 / 3 blocks + wall, 7 colours. Grid = 1 block.", fill=(235, 240, 250), font=preview._font(18))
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
    p = os.path.abspath(os.path.join(OUT, "coral_staghorn.png"))
    im.save(p)
    print(p)
    return {}
