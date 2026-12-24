"""Coral redo: FLOWERPOT CORAL. REVIEW ONLY, nothing exported.

A short rounded head almost hidden under a bouquet of long polyps: each polyp is a stalk standing out
along the head's surface normal, ending in a small daisy crown (bright petals round a dark mouth).
Drawn back to front so near polyps overlap far ones. Floor 1 / 2 / 3; wall 1 / 2 / 3 reaches that
many blocks out from the rock face.

  py draw.py art/decor/coral_flowerpot.py  ->  art/out/decor/coral_flowerpot.png
"""
import math
import os
import random

from PIL import Image, ImageDraw

from pixelkit import shade, preview
from art.decor.coral_tube import Img, _q
from art.decor.coral_shelf import _x2, ROCK
from art.decor.coral_palette import variants, glow_preview

EXPORT = {}
REVIEW = []
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out", "decor")


def qq(rmp, v):
    return rmp[max(0, min(len(rmp) - 1, int(round(v * (len(rmp) - 1)))))]


def _put(img, buf, q, z, col):
    if buf.get(q, -99) > z:
        return
    buf[q] = z
    img.put(*q, col)


def _head(img, r, acc, rnd, cx, cy, rx, ry, plen, buf, axis=0.0, cut=None):
    """Head ellipse centre (cx, cy); polyps over the half facing axis (0 = up, -pi/2 = left)."""
    for y in range(int(cy - ry - 1), int(cy + ry + 2)):                  # the head itself (dark, mostly hidden)
        for x in range(int(cx - rx - 1), int(cx + rx + 2)):
            dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            q = 1 - dx * dx - dy * dy
            if q > 0 and (cut is None or cut(x, y)):
                _put(img, buf, (x, y), -5, qq(r, 0.2 + 0.25 * max(0.0, -0.6 * dx - 0.6 * dy)))
    polyps = []
    n = int(rx * ry * 0.55) + 5
    for _ in range(n):
        a = axis + rnd.uniform(-1.75, 1.75)                              # direction on the head
        tilt = rnd.uniform(-1, 1)                                        # toward / away from viewer
        z = math.sqrt(max(0.0, 1 - tilt * tilt))
        ox, oy = cx + math.sin(a) * rx * 0.85 * z, cy - math.cos(a) * ry * 0.85 * z
        polyps.append((tilt, ox, oy, a))
    for tilt, ox, oy, a in sorted(polyps):
        ln = plen * rnd.uniform(0.75, 1.1) * (0.55 + 0.45 * math.sqrt(max(0.0, 1 - tilt * tilt)))
        aa = a + rnd.uniform(-0.15, 0.15)
        dim = 0.6 + 0.4 * (tilt + 1) / 2
        x, y = ox, oy
        for k in range(int(ln * 2)):
            x += math.sin(aa) * 0.5
            y -= math.cos(aa) * 0.5
            lit = 1.0 if math.sin(aa) < 0 else 0.8
            _put(img, buf, (int(round(x)), int(round(y))), tilt, qq(r, (0.45 + 0.2 * k / (ln * 2)) * dim * lit))
        tx, ty = int(round(x)), int(round(y))
        petal = qq(acc, min(1.0, 0.65 + 0.35 * dim))
        for ddx, ddy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
            _put(img, buf, (tx + ddx, ty + ddy), tilt + 0.01, qq(acc, (0.85 if ddy <= 0 and ddx <= 0 else 0.6) * dim + 0.1))
        _put(img, buf, (tx, ty), tilt + 0.02, qq(acc, 0.25 * dim) if tilt > -0.3 else petal)   # dark mouth


def flowerpot(r, b, seed, acc=None):
    rnd = random.Random(seed)
    acc = acc or r
    H = b * 8
    img = Img(int(H * 1.5) + 12, H + 4)
    base = img.h - 2
    buf = {}
    plen = {1: 2.0, 2: 3.0, 3: 4.0}[b]
    rx = {1: 3.5, 2: 6.0, 3: 8.5}[b]
    ry = max(2.5, (H - plen - 1.5) / 1.5)
    cx = img.w / 2
    if b == 3 and rnd.random() < 0.5:
        _head(img, r, acc, rnd, cx + rx * 0.9, base - ry * 0.3, rx * 0.6, ry * 0.65, plen * 0.85, buf, cut=lambda x, y: y <= base)
        cx -= rx * 0.25
    _head(img, r, acc, rnd, cx, base - ry * 0.5, rx, ry, plen, buf,
          cut=lambda x, y: y <= base)
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def wall_flowerpot(r, b, seed, acc=None):
    """A head growing out of a rock face on the right, reaching b blocks out."""
    rnd = random.Random(seed)
    acc = acc or r
    reach = b * 8
    plen = {1: 2.0, 2: 3.0, 3: 4.0}[b]
    rx = (reach - plen - 2) * 0.9
    ry = max(3.0, rx * 0.75)
    H = int(ry * 2 + plen * 2) + 4
    img = Img(reach + 10, H + 4)
    wall_x = img.w - 6
    for y in range(img.h):
        for x in range(wall_x, img.w):
            n = math.sin(x * 0.9 + y * 0.4) + math.sin(x * 0.3 - y * 0.7)
            img.put(x, y, _q(ROCK, 0.3 + 0.12 * n, x, y))
    buf = {(x, y): 99 for x in range(wall_x, img.w) for y in range(img.h)}
    _head(img, r, acc, rnd, wall_x, img.h / 2 + 1, rx, ry, plen, buf, axis=-1.25,
          cut=lambda x, y: x < wall_x)
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def build():
    os.makedirs(OUT, exist_ok=True)
    S = 5
    vs = variants("flowerpot")
    rows = [("x2 close", [_x2(flowerpot(vs[0][1], 3, 4, vs[0][2])), _x2(wall_flowerpot(vs[0][1], 2, 8, vs[0][2]))])]
    for name, r, acc in vs:
        rows.append((name, [flowerpot(r, bb, 61 + bb * 7 + len(name) + k * 17, acc) for bb in (1, 2, 3) for k in (0, 1)]
                     + [wall_flowerpot(r, wb, 5 + len(name) + wb, acc) for wb in (1, 2, 3)]))
    w = max(sum(c.w * S + 30 for c in cs) for _, cs in rows) + 120
    hh = max(c.h for _, cs in rows for c in cs) * S + 24
    im = Image.new("RGB", (w, hh * len(rows) + 60), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((12, 12), "Flowerpot coral: floor 1 / 2 / 3, wall reaching 1 / 2 / 3 blocks out, 7 colours. Grid = 1 block.",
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
    p = os.path.abspath(os.path.join(OUT, "coral_flowerpot.png"))
    im.save(p)
    print(p)
    return {}
