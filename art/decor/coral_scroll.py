"""Coral redo, one type at a time: SCROLL CORAL (Turbinaria). REVIEW ONLY, nothing exported.

Thin sheets rolled into upright, flaring funnels. Each vase: a shaded outer wall (lit from the
upper left) with fine vertical ridges; a wide opening showing the lit inner wall dotted with
polyp cups and the dark depth below; a thick rolled lip (bright on the far side, the near lip
curling down to show a darker underside); a spiral seam down the front where the sheet overlaps
itself. Open "leaves" (half-rolled sheets) fill out the bigger clusters. Floor only.
Sizes 1 / 2 / 3 blocks; 7 colours (coral_palette "scroll").

  py draw.py art/decor/coral_scroll.py  ->  art/out/decor/coral_scroll.png
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

from pixelkit import shade, preview
from art.decor.coral_tube import Img, _q, BASE
from art.decor.coral_shelf import _x2
from art.decor.coral_palette import variants

EXPORT = {}
REVIEW = []
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out", "decor")


def _spiral(img, r, acc, cx, base, R0, grow, th0, span, h, dim, rnd):
    """One rolled sheet flaring like a funnel: in top view a spiral R = R0 + grow * angle, and at
    height share s the radius is R * (0.3 + 0.7 s^0.8). Samples are depth-sorted and painted back to
    front; the outer face shows where the sheet faces you, the lighter inner face where it curls
    away; the top edge is the rolled lip, the sheet's ends a cut edge."""
    k = 0.4                                                     # how much depth tilts the view
    ph = rnd.uniform(0, 6)
    Rmax = R0 + grow * span
    na = int(span * Rmax * 2.2) + 16
    samples = []
    lip = {}
    for i in range(na + 1):
        t = i / na
        th = th0 + span * t
        R = R0 + grow * span * t
        hh = h * (0.7 + 0.3 * t) + 1.2 * math.sin(th * 2 + ph)  # wavy lip, outer turn taller
        ns = int(hh * 1.6) + 2
        outer = math.sin(th) > -0.05
        for j in range(ns + 1):
            sh = j / ns
            Rs = R * (0.3 + 0.7 * sh ** 0.8)
            x = cx + Rs * math.cos(th)
            z = Rs * math.sin(th)
            y = base - sh * hh + z * k
            samples.append((z, int(round(x)), int(round(y)), th, t, sh, outer))
            if j == ns:
                lip[(int(round(x)), int(round(y)))] = (z, outer)
    mask = np.zeros((img.h, img.w), bool)
    for z, X, Y, th, t, sh, outer in samples:
        if 0 <= X < img.w and 0 <= Y < img.h:
            mask[Y, X] = True
    img.shadow(mask)
    top_z = {}
    for z, X, Y, th, t, sh, outer in sorted(samples, key=lambda p: p[0]):
        if not (0 <= X < img.w and 0 <= Y < img.h):
            continue
        nx = math.cos(th)
        if t < 0.025 or t > 0.975:
            img.put(X, Y, _q(acc, (0.55 + 0.35 * sh) * dim, X, Y))   # the sheet's cut edge
            continue
        if outer:
            v = 0.18 + 0.7 * max(0.0, -0.55 * nx + 0.83 * math.sin(th)) - 0.15 * (1 - sh)
            if int(th * 10) % 2 == 0:
                v -= 0.05                                        # fine growth ridges
        else:
            v = 0.32 + 0.38 * sh + 0.08 * -nx                    # inner face, lit toward the lip
            if (X * 5 + Y * 3) % 7 == 0 and sh > 0.3:
                v += 0.15                                        # polyp cups
        img.put(X, Y, _q(r, max(0.03, min(1, v)) * dim, X, Y))
        top_z[(X, Y)] = z
    for (X, Y), (z, outer) in lip.items():                      # rolled lip, wherever it is on top
        if 0 <= X < img.w and 0 <= Y < img.h and top_z.get((X, Y), -1e9) <= z + 0.6:
            img.put(X, Y, _q(acc, (0.96 if not outer else 0.84) * dim, X, Y))


def scroll(r, b, seed, acc=None):
    rnd = random.Random(seed)
    acc = acc or r
    H = b * 8
    img = Img(16 + b * 20, H + 10)
    base = H + 5
    cx = img.w / 2
    # (x offset, height share, start radius, growth per radian, turns, dim, depth offset)
    spec = {1: [(0, 0.95, 2.0, 0.6, 0.95, 1.0, 0)],
            2: [(-3, 1.0, 2.6, 0.75, 1.0, 0.9, -2), (6, 0.65, 2.0, 0.6, 0.85, 1.0, 1), (-8, 0.5, 1.6, 0.5, 0.8, 1.0, 2)],
            3: [(-1, 1.0, 3.4, 0.95, 1.05, 0.86, -3), (9, 0.75, 2.6, 0.75, 0.95, 0.92, -1), (-10, 0.7, 2.6, 0.7, 0.9, 0.92, -1),
                (4, 0.45, 1.8, 0.55, 0.85, 1.0, 2), (-5, 0.38, 1.6, 0.5, 0.8, 1.0, 3)]}[b]
    for ox, hk, R0, grow, turns, dim, dz in spec:
        _spiral(img, r, acc, cx + ox + rnd.uniform(-1, 1), base + dz * 0.4, R0, grow, rnd.uniform(0, math.tau),
                turns * math.pi * 2 * rnd.uniform(0.85, 1.1), H * hk - 1, dim, rnd)
    for y in range(base - 1, base + 3):                         # a little encrusting base
        for x in range(int(cx - 6 - b * 4), int(cx + 6 + b * 4)):
            if 0 <= y < img.h and abs(x - cx) < 6 + b * 4 - (base - y + 1) * 2 and img.px[y, x, 3] == 0:
                img.put(x, y, _q(BASE, 0.25 + 0.1 * (base - y), x, y))
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def build():
    os.makedirs(OUT, exist_ok=True)
    S = 5
    vs = variants("scroll")
    rows = [("x2 close", [_x2(scroll(vs[0][1], 3, 5, vs[0][2]))])]
    for name, r, acc in vs:
        rows.append((name, [scroll(r, b, 51 + b * 7 + len(name), acc) for b in (1, 2, 3)]))
    w = max(sum(c.w * S + 30 for c in cs) for _, cs in rows) + 120
    hh = max(c.h for _, cs in rows for c in cs) * S + 24
    im = Image.new("RGB", (w, hh * len(rows) + 60), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((12, 12), "Scroll coral: 1 / 2 / 3 blocks, 7 colours. Grid = 1 block.", fill=(235, 240, 250), font=preview._font(18))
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
    p = os.path.abspath(os.path.join(OUT, "coral_scroll.png"))
    im.save(p)
    print(p)
    return {}
