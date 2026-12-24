"""Coral redo: BOULDER (star) CORAL. REVIEW ONLY, nothing exported.

Knobby massive heads built from overlapping bulges; the surface is packed with round polyp cups
(corallites) laid on a jittered grid in surface space, so cups shrink toward the rim. Each cup:
dark pit, lit inner wall, pale rim. Floor only. Sizes 1 / 2 / 3; 7 colours (coral_palette "boulder").

  py draw.py art/decor/coral_boulder.py  ->  art/out/decor/coral_boulder.png
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

from pixelkit import shade, preview
from art.decor.coral_tube import Img
from art.decor.coral_shelf import _x2
from art.decor.coral_palette import variants, glow_preview

EXPORT = {}
REVIEW = []
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out", "decor")
CUP = 4.6                     # polyp spacing in px at the dome centre


def _h(i, j, s):
    v = math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453
    return v - math.floor(v)


def boulder(r, b, seed, acc=None):
    rnd = random.Random(seed)
    acc = acc or r
    H = b * 8
    W = int(H * 1.7) + 6
    img = Img(W + 6, H + 4)
    w, h = img.w, img.h
    base = h - 2
    cx = w / 2
    # bulges: (x, half width, height above base, centre lift)
    n = {1: 2, 2: 4, 3: 7}[b]
    bul = [(cx, W * 0.47, H * 0.62, 0)]
    for k in range(n):
        bx = cx + rnd.uniform(-0.36, 0.36) * W
        edge = abs(bx - cx) / (W * 0.5)
        bh = H * rnd.uniform(0.7, 1.0) * (1 - 0.4 * edge)
        if k == 0:
            bx, bh = cx + rnd.uniform(-0.12, 0.12) * W, H - 0.5     # the crown knob reaches full height
        lift = bh * rnd.uniform(0.35, 0.6)
        bw = (bh - lift) * rnd.uniform(1.05, 1.4)                 # round knobs
        bul.append((bx, bw, bh, lift))
    Z = np.full((h, w), -1.0)
    own = np.full((h, w), -1, int)
    for bi, (bx, bw, bh, lift) in enumerate(bul):
        for y in range(h):
            for x in range(w):
                dx = (x + 0.5 - bx) / bw
                dy = (base - (y + 0.5) - lift) / max(1.0, bh - lift)
                q = 1 - dx * dx - dy * dy
                if q > 0 and base - y >= 0:
                    z = (bh - lift) * math.sqrt(q) + lift * 0.5
                    if z > Z[y, x]:
                        Z[y, x], own[y, x] = z, bi
    # top edge must not exceed H, trim overhangs below the silhouette (keep solid from top down)
    mask = Z > 0
    for x in range(w):
        col = np.where(mask[:, x])[0]
        if len(col):
            top = col.min()
            mask[top:base + 1, x] = True
            Z[top:base + 1, x] = np.maximum(Z[top:base + 1, x], 0.3)
            own[top:base + 1, x] = np.where(own[top:base + 1, x] < 0, 0, own[top:base + 1, x])
    L = np.array([-0.6, 0.6, 0.53]); L /= np.linalg.norm(L)

    def zat(x, y):
        x = min(w - 1, max(0, x)); y = min(h - 1, max(0, y))
        return Z[y, x] if mask[y, x] else 0.0
    vals, uv, nz = {}, {}, {}
    for y in range(h):
        for x in range(w):
            if not mask[y, x]:
                continue
            gx = (zat(x + 1, y) - zat(x - 1, y)) / 2
            gy = (zat(x, y + 1) - zat(x, y - 1)) / 2
            nrm = np.array([-gx, gy, 1.0]); nrm /= np.linalg.norm(nrm)
            d = max(0.0, float(nrm @ L))
            foot = min(1.0, (base - y) / 3.0)
            vals[(x, y)] = (0.26 + 0.7 * d) * (0.62 + 0.38 * foot)
            # foreshortened surface coords: stretch by 1/nz so cups squash on steep slopes
            nz[(x, y)] = max(0.3, nrm[2])
    U = {p: p[0] + 0.0 for p in vals}
    V = {p: p[1] + 0.0 for p in vals}
    # nearest jittered cup centre
    cup = {}
    for p in vals:
        u, v = U.get(p, 0) / CUP, V[p] / CUP
        i0, j0 = math.floor(u), math.floor(v)
        best, second, bo = 9, 9, None
        for i in range(i0 - 1, i0 + 2):
            for j in range(j0 - 1, j0 + 2):
                ox = i + 0.5 * (j % 2) + 0.15 + 0.5 * _h(i, j, seed)
                oy = j + 0.2 + 0.5 * _h(j, i, seed + 3)
                dd = math.hypot(u - ox, v - oy)
                if dd < best:
                    second, best, bo = best, dd, (u - ox, v - oy)
                elif dd < second:
                    second = dd
        cup[p] = (best, second - best, bo)

    def qq(rmp, v):
        return rmp[max(0, min(len(rmp) - 1, int(round(v * (len(rmp) - 1)))))]
    for (x, y), vv in vals.items():
        d, gap, (ox, oy) = cup[(x, y)]
        rim_side = (ox * 0.6 + oy * 0.6)                       # >0 = lower-right inner wall (lit)
        if d < 0.13:
            col = qq(acc, vv * 0.3)                             # pit
        elif d < 0.3:
            col = qq(acc, min(1.0, vv * (1.05 if rim_side > 0 else 0.55)))   # polyp / inner wall
        elif gap < 0.07:
            col = qq(r, vv * 0.6)                               # wall between cups
        elif d < 0.42:
            col = qq(r, min(1.0, vv + 0.14))                    # pale rim
        else:
            col = qq(r, vv)
        img.put(x, y, col)
    for (x, y) in vals:                                        # crease where a knob sits on a lower one
        o = own[y, x]
        for ddx, ddy in ((1, 0), (0, 1), (-1, 0), (0, -1)):
            q = (x + ddx, y + ddy)
            if q in vals and own[q[1], q[0]] != o and Z[q[1], q[0]] > Z[y, x] - 0.01:
                img.put(x, y, qq(r, vals[(x, y)] * 0.38))
                break
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def build():
    os.makedirs(OUT, exist_ok=True)
    S = 5
    vs = variants("boulder")
    rows = [("x2 close", [_x2(boulder(vs[0][1], 3, 4, vs[0][2])), _x2(boulder(vs[0][1], 3, 9, vs[0][2]))])]
    for name, r, acc in vs:
        rows.append((name, [boulder(r, bb, 61 + bb * 7 + len(name) + k * 13, acc) for bb in (1, 2, 3) for k in (0, 1)]))
    w = max(sum(c.w * S + 30 for c in cs) for _, cs in rows) + 120
    hh = max(c.h for _, cs in rows for c in cs) * S + 24
    im = Image.new("RGB", (w, hh * len(rows) + 60), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((12, 12), "Boulder coral: 1 / 2 / 3 blocks, 7 colours. Grid = 1 block.", fill=(235, 240, 250), font=preview._font(18))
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
    p = os.path.abspath(os.path.join(OUT, "coral_boulder.png"))
    im.save(p)
    print(p)
    return {}
