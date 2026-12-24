"""Coral redo, one type at a time: ELEPHANT-EAR SHELF. REVIEW ONLY, nothing exported.

Wide fan-shaped caps seen from a little above, on fleshy branching stalks. Each cap: a lobed,
wavy rim; the surface dips toward the stalk and is ribbed by grooves that fan out from it to
the rim; the far rim is a thick bright edge, the near lip a little darker, and below the lip a
dark band of underside (with faint gills). Caps step up and overlap: higher caps sit behind (a
touch dimmer), lower ones in front cast a contact shadow. A wall version has half-caps jutting
out of a rock face, stacked up it. Sizes 1 / 2 / 3 blocks; 6 natural tones + 1 glowing neon.

  py draw.py art/decor/coral_shelf.py  ->  art/out/decor/coral_shelf.png
"""
import math
import os
import random

from PIL import Image, ImageDraw

from pixelkit import ramp, shade, preview
from art.decor.coral_tube import Img, _q

WK = 1.0                      # wall reach calibration (wall size b reaches ~b blocks out)
EXPORT = {}
REVIEW = []
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out", "decor")

COLS = {
    "tan": ramp("cs_tan", "#c8a070", dark=4, light=3),
    "peach": ramp("cs_peach", "#f0a07a", dark=4, light=3),
    "ochre": ramp("cs_ochre", "#d8a83c", dark=4, light=3),
    "rust": ramp("cs_rust", "#c4603a", dark=4, light=3),
    "olive": ramp("cs_olive", "#9aa050", dark=4, light=3),
    "rose": ramp("cs_rose", "#d87890", dark=4, light=3),
    "cream": ramp("cs_cream", "#e8d8b0", dark=4, light=3),
}
ROCK = ramp("cs_rock", "#4a6688", dark=4, light=3)


def _stalk(img, r, a, b, w0, w1, dim):
    """A fleshy tapered stalk from a (foot) to b, shaded as a cylinder lit from the left."""
    (x0, y0), (x1, y1) = a, b
    L = max(1.0, math.hypot(x1 - x0, y1 - y0))
    nx, ny = -(y1 - y0) / L, (x1 - x0) / L                     # unit normal
    steps = int(L * 2) + 1
    seen = {}
    for i in range(steps + 1):
        t = i / steps
        cx, cy = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
        w = w0 + (w1 - w0) * t
        for k in range(-int(w) - 1, int(w) + 2):
            px, py = int(round(cx + nx * k)), int(round(cy + ny * k))
            if abs(k) <= w:
                u = k / max(w, 0.5)
                seen[(px, py)] = max(seen.get((px, py), -9), u if nx >= 0 else -u)
    for (px, py), u in seen.items():
        nz = math.sqrt(max(0.0, 1 - u * u))
        v = 0.18 + 0.62 * max(0.0, -0.6 * u + 0.8 * nz)
        if (px * 7 + py * 3) % 11 == 0:
            v += 0.08                                          # fleshy mottling
        img.put(px, py, _q(r, v * dim, px, py))


def _cap(img, r, cx, cy, rx, dim, rnd, side=0):
    """One cap. cx, cy = centre of the top surface; side -1 / +1 = a half-cap growing out of a wall
    on that side (the stalk point is at the wall)."""
    ry = rx * rnd.uniform(0.46, 0.54)
    th = max(1.2, rx * 0.16)                                    # thickness: how much underside shows
    ph1, ph2 = rnd.uniform(0, 6), rnd.uniform(0, 6)
    k1, k2 = rnd.choice([3, 4, 5]), rnd.choice([7, 9, 11])
    tilt = rnd.uniform(-0.12, 0.12)
    ox, oy = cx + side * rx * 0.95, cy + ry * 0.75               # where the ribs fan out from (the stalk)

    def inside(x, y, sx=0.0, sy=0.0):
        dx = (x + 0.5 - cx - sx) / rx
        dy = (y + 0.5 - cy - sy - tilt * (x + 0.5 - cx)) / ry
        if side and dx * side > 0.95:
            return False
        a = math.atan2(dy, dx)
        rr = 1.0 + 0.1 * math.sin(k1 * a + ph1) + 0.06 * abs(math.sin(k2 * a + ph2))   # lobes + scallops
        return dx * dx + dy * dy <= rr * rr

    x0, x1 = int(cx - rx * 1.2) - 1, int(cx + rx * 1.2) + 2
    y0, y1 = int(cy - ry * 1.3) - 1, int(cy + ry * 1.3 + th) + 3
    top = {(x, y) for y in range(y0, y1) for x in range(x0, x1) if inside(x, y)}
    under = {(x, y) for y in range(y0, y1) for x in range(x0, x1)
             if (x, y) not in top and any(inside(x, y, 0, -s) for s in (th * 0.5, th))}
    import numpy as np
    mask = np.zeros((img.h, img.w), bool)
    for x, y in top | under:
        if 0 <= x < img.w and 0 <= y < img.h:
            mask[y, x] = True
    img.shadow(mask)
    n_ribs = max(8, int(rx * 2.2))
    for x, y in under:                                          # underside: shaded, with gills
        a = math.atan2(y - oy, x - ox)
        v = 0.24 + (0.08 if math.sin(a * n_ribs * 1.4) > 0.3 else 0.0) + 0.08 * -((x - cx) / rx)
        img.put(x, y, _q(r, v * dim, x, y))
    vals = {}
    for x, y in top:                                            # the bowl: dips toward the stalk
        dist = math.hypot((x + 0.5 - ox) / rx, (y + 0.5 - oy) / ry) / 2.0
        vals[(x, y)] = 0.36 + 0.4 * min(1.0, dist) - 0.07 * ((x - cx) / rx)
    grooves, ridges = set(), set()
    angs = [math.atan2(y + 0.5 - oy, x + 0.5 - ox) for x, y in top]
    lo, hi = min(angs), max(angs)
    for i in range(n_ribs):                                     # grooves drawn as lines out from the stalk
        a = lo + (hi - lo) * (i + 0.5) / n_ribs
        ca, sa = math.cos(a), math.sin(a)
        start = rx * 0.4 + (i % 2) * rx * 0.2                   # every other groove starts further out
        d = start
        while d < rx * 2.5:
            gx, gy = int(math.floor(ox + ca * d)), int(math.floor(oy + sa * d * (ry / rx)))
            if (gx, gy) not in top:
                if d > start + 2:
                    break
            else:
                grooves.add((gx, gy))
                rxp, ryp = gx - (1 if sa < 0 else 0), gy - (1 if ca > 0 else 0)
                if (rxp, ryp) != (gx, gy):
                    ridges.add((rxp, ryp))                          # lit ridge on the light side
            d += 0.5
    for x, y in top:
        v = vals[(x, y)]
        if (x, y) in grooves:
            v -= 0.17
        elif (x, y) in ridges:
            v += 0.1
        if (x, y - 1) not in top:
            v = 0.97 - 0.05 * ((x - cx) / rx)                      # far rim: bright edge
        elif (x, y - 2) not in top:
            v = max(v, 0.78)                                        # second rim row, thick lip
        elif (x, y + 1) not in top:
            v = 0.58 - 0.12 * ((x - cx) / rx)                      # near lip
        img.put(x, y, _q(r, max(0, min(1, v)) * dim, x, y))
    return ox, oy


def shelf(r, b, seed):
    """Free-standing elephant ears: caps on a branching stalk, about b blocks tall."""
    rnd = random.Random(seed)
    H = b * 8
    W = int(12 + b * 16)
    img = Img(W + 8, H + 6)
    base = H + 4
    cx = img.w / 2
    n = {1: 1, 2: 2, 3: 4}[b]
    caps = []
    for i in range(n):
        f = i / max(1, n - 1)
        y = base - 4 - f * (H - 6) if n > 1 else base - 4
        side = 0 if i == 0 else (1 if i % 2 else -1)
        x = cx + side * rnd.uniform(4 + b, 6 + b * 2.5)
        rx = (6 + b * 1.0) * (1.0 - 0.25 * f) + rnd.uniform(-0.6, 0.6)
        if b == 1:
            rx = 6.2
        caps.append((x, y, rx, 1.0 - 0.15 * f))
    foot = (cx, base)
    fork = (cx + rnd.uniform(-1, 1), base - max(2, H * 0.3))
    _stalk(img, r, foot, fork, 1.6 + b * 0.3, 1.2 + b * 0.2, 0.9)
    for x, y, rx, dim in caps:                                    # stalks first (behind the caps)
        _stalk(img, r, fork, (x, y + 2), 1.0 + b * 0.15, 0.9, dim)
    if b == 1:
        _stalk(img, r, foot, (cx, base - 3), 1.6, 1.3, 1.0)
    for x, y, rx, dim in sorted(caps, key=lambda c: c[1]):       # highest (back) first
        _cap(img, r, x, y, rx, dim, rnd)
    if b > 1:                                                     # a small cap budding low on the stalk
        _cap(img, r, cx + rnd.choice([-1, 1]) * (3 + b), base - 3, 3.5, 1.0, rnd)
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def wall_shelf(r, b, seed, side=-1):
    """Half-caps jutting out of a rock face on `side` (-1 = wall on the right, caps face left)."""
    rnd = random.Random(seed)
    R = b * 8
    H = b * 8 + 2
    img = Img(int(R * 1.5) + 24, H + 10)
    wall_x = img.w - 9 if side < 0 else 8
    for y in range(img.h):                                        # a strip of rock for the review only
        for x in range(img.w):
            if (x >= wall_x) if side < 0 else (x <= wall_x):
                n = math.sin(x * 0.9 + y * 0.4) + math.sin(x * 0.3 - y * 0.7)
                img.put(x, y, _q(ROCK, 0.3 + 0.12 * n, x, y))
    n = b + 1
    for i in range(n):
        y = 6 + i * (H - 6) / n + rnd.uniform(-1, 1)
        rx = R / 1.85 * WK * (1.0 if i == n // 2 else rnd.uniform(0.6, 0.9))
        _cap(img, r, wall_x + side * rx * 0.85, y, rx, 1.0 - 0.05 * (n - i), rnd, side=-side)
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def _x2(cv):
    from pixelkit import Canvas
    out = Canvas(cv.w * 2, cv.h * 2)
    for y in range(cv.h):
        for x in range(cv.w):
            p = cv.get(x, y)
            if p[3]:
                for dy in (0, 1):
                    for dx in (0, 1):
                        out.set(x * 2 + dx, y * 2 + dy, p)
    return out


def build():
    os.makedirs(OUT, exist_ok=True)
    S = 5
    from art.decor.coral_palette import variants
    rows = [("x2 close", [_x2(shelf(COLS["tan"], 3, 99))])]
    for name, r, acc in variants("shelf"):
        rows.append((name, [shelf(r, b, 21 + b * 13 + len(name)) for b in (1, 2, 3)] + [wall_shelf(r, wb, 5 + len(name) + wb) for wb in (1, 2, 3)]))
    w = max(sum(c.w * S + 30 for c in cs) for _, cs in rows) + 120
    hh = max(c.h for _, cs in rows for c in cs) * S + 24
    im = Image.new("RGB", (w, hh * len(rows) + 60), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((12, 12), "Elephant-ear shelf: 1 / 2 / 3 blocks + wall version, 6 natural tones + 1 glowing neon. Grid = 1 block.",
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
    p = os.path.abspath(os.path.join(OUT, "coral_shelf.png"))
    im.save(p)
    print(p)
    return {}
