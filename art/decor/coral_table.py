"""Coral redo, one type at a time: TABLE PLATE (Acropora table). REVIEW ONLY, nothing exported.

Flat plates on a stout central stalk, seen from a little above. The top of a plate is a mat of
tiny upright branchlets: a bumpy surface of bright tips with little shadows, faint growth rings,
lighter toward the far/left side. The rim is a fringe of branch tips (a bright edge with tips
poking up along it). Under the near edge the dark underside shows a lattice of branches running
in to the stalk; struts join stalk and plate. Bigger tables stack 2-3 tiers, offset. The wall
version is half-plates jutting straight out of a rock face on short struts.
Sizes 1 / 2 / 3 blocks; the 7 bright colours.

  py draw.py art/decor/coral_table.py  ->  art/out/decor/coral_table.png
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

from pixelkit import ramp, shade, preview
from art.decor.coral_tube import Img, _q, COLS
from art.decor.coral_shelf import _stalk, _x2, ROCK

WK = 1.0                      # wall reach calibration (wall size b reaches ~b blocks out)
EXPORT = {}
REVIEW = []
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out", "decor")


def _plate(img, r, cx, cy, rx, dim, rnd, side=0, acc=None):
    """One plate; cx, cy = centre of its top. side -1 / +1 = a half-plate growing out of a wall on
    that side. Returns the point under the plate where the stalk / strut meets it."""
    ry = ry_of(rx)
    th = max(1.5, rx * 0.12)                                    # how much underside shows
    ph1, ph2 = rnd.uniform(0, 6), rnd.uniform(0, 6)
    k1 = rnd.choice([3, 4, 5])
    sx = cx + side * rx * 0.92                                  # stalk point (wall side for half-plates)

    def inside(x, y, oy=0.0):
        dx = (x + 0.5 - cx) / rx
        dy = (y + 0.5 - cy - oy) / ry
        if side and dx * side > 0.92:
            return False
        a = math.atan2(dy, dx)
        rr = 1.0 + 0.06 * math.sin(k1 * a + ph1) + 0.03 * math.sin(9 * a + ph2)
        return dx * dx + dy * dy <= rr * rr

    x0, x1 = int(cx - rx * 1.15) - 1, int(cx + rx * 1.15) + 2
    y0, y1 = int(cy - ry * 1.2) - 2, int(cy + ry * 1.2 + th) + 3
    top = {(x, y) for y in range(y0, y1) for x in range(x0, x1) if inside(x, y)}
    under = {(x, y) for y in range(y0, y1) for x in range(x0, x1)
             if (x, y) not in top and any(inside(x, y, -s) for s in (th * 0.5, th))}
    tips = set()
    for x, y in top:                                            # branch tips poking up along the far rim
        if (x, y - 1) not in top and (x * 3 + int(cy)) % 2 == 0 and rnd.random() < 0.75:
            tips.add((x, y - 1))
    mask = np.zeros((img.h, img.w), bool)
    for x, y in top | under | tips:
        if 0 <= x < img.w and 0 <= y < img.h:
            mask[y, x] = True
    img.shadow(mask)
    for x, y in under:                                          # underside: dark, branches running to the stalk
        a = math.atan2((y + 0.5 - (cy + th)) * 2.5, x + 0.5 - sx)
        v = 0.22 + (0.1 if (a * 7) % 1.0 < 0.35 else 0.0) + 0.05 * -((x - cx) / rx)
        img.put(x, y, _q(r, v * dim, x, y))
    bumps = {}
    for x, y in top:                                            # bumpy mat of branchlets (irregular)
        hsh = ((x * 73856093) ^ (y * 19349663) ^ int(cx * 83)) % 100
        if hsh < 30:
            bumps[(x, y)] = 1                                   # a branchlet tip
            if (x, y + 1) in top:
                bumps.setdefault((x, y + 1), -1)                # its little shadow
    for x, y in top:
        d = math.hypot((x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry)
        v = 0.5 + 0.18 * -((x - cx) / rx) + 0.14 * -((y - cy) / ry)
        if 0.45 < d < 0.55 or 0.8 < d < 0.86:
            v -= 0.07                                           # faint growth rings
        v += 0.12 * bumps.get((x, y), 0)
        ramp_ = r
        if (x, y - 1) not in top:
            v, ramp_ = 0.9, acc or r                            # far rim
        elif (x, y + 1) not in top:
            v, ramp_ = 0.72 - 0.1 * ((x - cx) / rx), acc or r   # near rim, the bright plate edge
        img.put(x, y, _q(ramp_, max(0, min(1, v)) * dim, x, y))
    for x, y in tips:
        img.put(x, y, _q(acc or r, 0.98 * dim, x, y))
    return sx, cy + th * 0.6


def table(r, b, seed, acc=None):
    """Free-standing table coral, about b blocks tall: 1-3 plates on a stout stalk."""
    rnd = random.Random(seed)
    H = b * 8
    img = Img(16 + b * 22, H + 8)
    base = H + 6
    cx = img.w / 2
    # (x offset, top y as a share of H, radius) per plate: one wide table, plus offset tiers when bigger
    layout = {1: [(0, 0.78, 6.5)],
              2: [(0, 0.85, 11.0), (rnd.choice([-1, 1]) * 7, 0.38, 5.0)],
              3: [(rnd.uniform(-2, 2), 0.92, 13.5), (rnd.choice([-1, 1]) * 6, 0.55, 10.0), (rnd.choice([-1, 1]) * 10, 0.25, 5.5)]}[b]
    plates = []
    for i, (ox, hk, rx) in enumerate(layout):
        rx += rnd.uniform(-0.6, 0.6)
        plates.append((cx + ox, base - H * hk, rx, 1.0 - 0.1 * (hk > 0.8 and b > 2)))
    foot = (cx, base)
    for x, y, rx, dim in plates:                                # stalks first, behind
        _stalk(img, r, foot, (x, y + 2), 1.4 + b * 0.35, 1.0 + b * 0.25, dim * 0.9)
    _stalk(img, r, (cx - 2, base), (cx, base - 2), 1.6, 1.4, 0.8)   # flared foot
    _stalk(img, r, (cx + 2, base), (cx, base - 2), 1.6, 1.4, 0.8)
    for x, y, rx, dim in sorted(plates, key=lambda p: p[1]):   # highest (back) first
        _plate(img, r, x, y, rx, dim, rnd, acc=acc)
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def ry_of(rx):
    return max(1.8, rx * 0.24)


def wall_table(r, b, seed, side=-1, acc=None):
    """Half-plates jutting straight out of a rock face (on the right when side = -1)."""
    rnd = random.Random(seed)
    R = b * 8
    H = b * 8 + 2
    img = Img(int(R * 1.5) + 24, H + 10)
    wall_x = img.w - 9 if side < 0 else 8
    for y in range(img.h):
        for x in range(img.w):
            if (x >= wall_x) if side < 0 else (x <= wall_x):
                n = math.sin(x * 0.9 + y * 0.4) + math.sin(x * 0.3 - y * 0.7)
                img.put(x, y, _q(ROCK, 0.3 + 0.12 * n, x, y))
    n = b + 1
    for i in range(n):
        y = 7 + i * (H - 6) / n + rnd.uniform(-1, 1)
        rx = R / 1.85 * WK * (1.0 if i == n // 2 else rnd.uniform(0.6, 0.9))
        cx = wall_x + side * rx * 0.85
        _stalk(img, r, (wall_x - side, y + 5), (wall_x + side * 2.5, y + 2), 1.2, 1.0, 0.85)   # strut
        _plate(img, r, cx, y, rx, 1.0 - 0.04 * (n - i), rnd, side=-side, acc=acc)
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def build():
    os.makedirs(OUT, exist_ok=True)
    S = 5
    from art.decor.coral_palette import variants
    vs = variants("table")
    rows = [("x2 close", [_x2(table(vs[0][1], 3, 7, vs[0][2]))])]
    for name, r, acc in vs:
        rows.append((name, [table(r, b, 31 + b * 11 + len(name), acc) for b in (1, 2, 3)] + [wall_table(r, wb, 9 + len(name) + wb, acc=acc) for wb in (1, 2, 3)]))
    w = max(sum(c.w * S + 30 for c in cs) for _, cs in rows) + 120
    hh = max(c.h for _, cs in rows for c in cs) * S + 24
    im = Image.new("RGB", (w, hh * len(rows) + 60), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((12, 12), "Table plate: 1 / 2 / 3 blocks + wall version, 7 colours. Grid = 1 block.",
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
    p = os.path.abspath(os.path.join(OUT, "coral_table.png"))
    im.save(p)
    print(p)
    return {}
