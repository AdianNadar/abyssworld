"""Coral redo, one type at a time: BRAIN CORAL. REVIEW ONLY, nothing exported.

The maze is grown, not drawn: a Gray-Scott reaction-diffusion texture (the "coral" regime, seamless
on a torus, cached in art/out/decor/_brain_rd_<seed>.npy) gives real winding, branching,
dead-ending ridges. It is wrapped onto a lumpy dome through each pixel's surface normal (longitude /
latitude), so the grooves bunch up toward the rim and the dome reads round. Lighting is the dome
normal bent by the ridge height (embossed: ridges lit on their upper-left side, shadowed on the
other), with pale crests on the ridge tops, ridges in the body colour and valleys in the accent
colour, and a dark skirt where it meets the ground. The biggest size can be two merged colonies
with a seam between them. Floor only. Sizes 1 / 2 / 3 blocks; 7 colours (coral_palette "brain").

  py draw.py art/decor/coral_brain.py  ->  art/out/decor/coral_brain.png
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

from pixelkit import shade, preview
from art.decor.coral_tube import Img, _q
from art.decor.coral_shelf import _x2
from art.decor.coral_palette import variants

EXPORT = {}
REVIEW = []
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out", "decor")
RD_N = 160
CELLS_PER_PX = 2.9            # maze period ~16 cells -> ~5.5 px on the sprite


def _rd(seed):
    """Seamless Gray-Scott maze texture (0..1), cached."""
    path = os.path.join(OUT, f"_brain_rd_{seed}.npy")
    if os.path.exists(path):
        return np.load(path)
    rng = np.random.default_rng(seed)
    n = RD_N
    U, V = np.ones((n, n)), np.zeros((n, n))
    for _ in range(120):
        x, y = rng.integers(0, n, 2)
        U[y:y + 5, x:x + 5], V[y:y + 5, x:x + 5] = 0.0, 1.0
    V += rng.random((n, n)) * 0.02

    def lap(A):
        return (0.2 * (np.roll(A, 1, 0) + np.roll(A, -1, 0) + np.roll(A, 1, 1) + np.roll(A, -1, 1))
                + 0.05 * (np.roll(np.roll(A, 1, 0), 1, 1) + np.roll(np.roll(A, 1, 0), -1, 1)
                          + np.roll(np.roll(A, -1, 0), 1, 1) + np.roll(np.roll(A, -1, 0), -1, 1)) - A)
    F, k = 0.0545, 0.062
    for _ in range(6000):
        uvv = U * V * V
        U += lap(U) - uvv + F * (1 - U)
        V += 0.5 * lap(V) + uvv - (F + k) * V
    V = (V - V.min()) / max(1e-6, V.max() - V.min())
    os.makedirs(OUT, exist_ok=True)
    np.save(path, V)
    return V


def _sample(tex, u, v):
    """Bilinear sample of the torus texture at cell coords (u, v)."""
    n = tex.shape[0]
    x0, y0 = math.floor(u), math.floor(v)
    fx, fy = u - x0, v - y0
    a = tex[y0 % n, x0 % n] * (1 - fx) + tex[y0 % n, (x0 + 1) % n] * fx
    b = tex[(y0 + 1) % n, x0 % n] * (1 - fx) + tex[(y0 + 1) % n, (x0 + 1) % n] * fx
    return a * (1 - fy) + b * fy


def _thin(cells, w, h):
    """Zhang-Suen thinning of a pixel set -> its 1 px skeleton."""
    S = set(cells)
    nb = ((0, -1), (1, -1), (1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1))   # P2..P9
    changed = True
    while changed:
        changed = False
        for step in (0, 1):
            rm = []
            for (x, y) in S:
                p = [((x + dx, y + dy) in S) for dx, dy in nb]
                B = sum(p)
                if not 2 <= B <= 6:
                    continue
                A = sum((not p[i]) and p[(i + 1) % 8] for i in range(8))
                if A != 1:
                    continue
                if step == 0 and (p[0] and p[2] and p[4] or p[2] and p[4] and p[6]):
                    continue
                if step == 1 and (p[0] and p[2] and p[6] or p[0] and p[4] and p[6]):
                    continue
                rm.append((x, y))
            if rm:
                changed = True
                S.difference_update(rm)
    return S


def brain(r, b, seed, acc=None):
    rnd = random.Random(seed)
    acc = acc or r
    tex = _rd(1 + seed % 3)
    H = b * 8
    Wd = int(H * 2.1) + 14
    img = Img(Wd + 6, H + 5)
    base = H + 2                                                # dome foot row
    cx = img.w / 2
    # lobes: (centre x, half width, height, depth, texture offset)
    if b == 3 and rnd.random() < 0.6:
        lobes = [(cx - H * 0.42, H * 0.95, H * 0.98, H * 0.8, (0, 0)),
                 (cx + H * 0.62, H * 0.7, H * 0.72, H * 0.6, (57, 91))]
    else:
        lobes = [(cx + rnd.uniform(-1, 1), H * 0.95, H - 0.5, H * 0.8, (0, 0))]
    ph = [rnd.uniform(0, 6) for _ in range(4)]
    w, h = img.w, img.h
    Z = np.full((h, w), -1.0)
    own = np.full((h, w), -1, int)
    for li, (lx, rx, ry, rz, _) in enumerate(lobes):
        for y in range(h):
            for x in range(w):
                dx = (x + 0.5 - lx) / rx
                dy = (base - (y + 0.5)) / ry
                if dy < -0.05:
                    continue
                a = math.atan2(dy, dx)
                lump = 1.0 + 0.05 * math.sin(3 * a + ph[0] + li) + 0.03 * math.sin(7 * a + ph[1])
                q = 1.0 - (dx * dx + max(dy, 0) ** 2) / (lump * lump)
                if q > 0:
                    z = rz * math.sqrt(q)
                    if z > Z[y, x]:
                        Z[y, x], own[y, x] = z, li
    mask = Z > 0
    L = np.array([-0.62, 0.58, 0.52])
    L /= np.linalg.norm(L)
    vals = {}
    ridge = {}
    for y in range(h):
        for x in range(w):
            if not mask[y, x]:
                continue
            li = own[y, x]
            lx, rx, ry, rz, (tu, tv) = lobes[li]
            zl = Z[y, max(0, x - 1)] if mask[y, max(0, x - 1)] and own[y, max(0, x - 1)] == li else Z[y, x]
            zr = Z[y, min(w - 1, x + 1)] if mask[y, min(w - 1, x + 1)] and own[y, min(w - 1, x + 1)] == li else Z[y, x]
            zu = Z[max(0, y - 1), x] if mask[max(0, y - 1), x] and own[max(0, y - 1), x] == li else Z[y, x]
            zd = Z[min(h - 1, y + 1), x] if mask[min(h - 1, y + 1), x] and own[min(h - 1, y + 1), x] == li else Z[y, x]
            n = np.array([-(zr - zl) / 2, (zd - zu) / 2, 1.0])       # x right, y up, z toward the viewer
            n /= np.linalg.norm(n)
            lon = math.asin(max(-1.0, min(1.0, n[0])))              # pole toward the viewer: smooth over
            lat = math.asin(max(-1.0, min(1.0, n[1])))              # the whole visible dome
            u = (lon * rx) * CELLS_PER_PX + tu
            v = (-lat * ry) * CELLS_PER_PX + tv
            t = _sample(tex, u, v)
            e = 1.0 / CELLS_PER_PX * 2.2                             # bump gradient in surface space
            gu = _sample(tex, u + CELLS_PER_PX * 0.5, v) - _sample(tex, u - CELLS_PER_PX * 0.5, v)
            gv = _sample(tex, u, v + CELLS_PER_PX * 0.5) - _sample(tex, u, v - CELLS_PER_PX * 0.5)
            Tu = np.array([math.cos(lon), 0.0, -math.sin(lon)])
            Tv = np.array([-math.sin(lat) * math.sin(lon), math.cos(lat), -math.sin(lat) * math.cos(lon)])
            nb = n - (gu * Tu - gv * Tv) * 2.6
            nb /= np.linalg.norm(nb)
            diff = max(0.0, float(nb @ L))
            dome = max(0.0, float(n @ L))
            vv = 0.1 + 0.18 * diff + 0.7 * dome
            foot = (base - y) / max(1.0, lobes[li][2])
            vv *= 0.55 + 0.45 * min(1.0, foot * 4.0)                 # dark skirt at the ground
            vals[(x, y)] = vv
            ridge[(x, y)] = t
    def qq(rmp, v):                                                  # no dither: clean bands
        return rmp[max(0, min(len(rmp) - 1, int(round(v * (len(rmp) - 1)))))]
    R = {p for p, t in ridge.items() if t > 0.5}
    Vm = set(vals) - R
    crest = _thin(R, w, h)                                           # 1 px crest lines
    groove = _thin(Vm, w, h)                                         # 1 px groove lines
    for (x, y), vv in vals.items():
        if (x, y) in R:
            if (x, y) in crest:
                v = vv + 0.2                                         # pale crest
            elif (x - 1, y) in Vm or (x, y - 1) in Vm:
                v = vv + 0.08                                        # slope facing the light
            elif (x + 1, y) in Vm or (x, y + 1) in Vm:
                v = vv - 0.16                                        # slope in shadow
            else:
                v = vv
            img.put(x, y, qq(r, max(0.04, min(1.0, v))))
        else:
            if (x, y) in groove:
                v = vv * 0.4                                         # the dark groove line
            elif (x - 1, y) in R or (x, y - 1) in R or (x - 1, y - 1) in R:
                v = vv * 0.58                                        # shadowed by the ridge above-left
            else:
                v = vv * 0.88
            img.put(x, y, qq(acc, max(0.03, v)))
    for li in range(1, len(lobes)):                                  # seam between colonies
        for (x, y) in vals:
            if own[y, x] == li and any(0 <= x + o < w and own[y, x + o] not in (li, -1) for o in (-1, 1)):
                img.put(x, y, _q(acc, 0.06, x, y))
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def build():
    os.makedirs(OUT, exist_ok=True)
    S = 5
    vs = variants("brain")
    rows = [("x2 close", [_x2(brain(vs[0][1], 3, 4, vs[0][2])), _x2(brain(vs[0][1], 3, 7, vs[0][2]))])]
    for name, r, acc in vs:
        rows.append((name, [brain(r, bb, 61 + bb * 7 + len(name), acc) for bb in (1, 2, 3)]))
    w = max(sum(c.w * S + 30 for c in cs) for _, cs in rows) + 120
    hh = max(c.h for _, cs in rows for c in cs) * S + 24
    im = Image.new("RGB", (w, hh * len(rows) + 60), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((12, 12), "Brain coral: 1 / 2 / 3 blocks, 7 colours. Grid = 1 block.", fill=(235, 240, 250), font=preview._font(18))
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
    p = os.path.abspath(os.path.join(OUT, "coral_brain.png"))
    im.save(p)
    print(p)
    return {}
