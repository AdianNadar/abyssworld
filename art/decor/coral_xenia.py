"""Coral redo: XENIA (pulsing soft coral). REVIEW ONLY, nothing exported.

Short pale stalks fork into a few stems, each ending in a pom-pom of feathery polyps: every polyp is
a short arm radiating from the stem tip with pinnule flecks along it and a pale tip; open and closed
(pulse) frames are shown in the close-up. Floor 1 / 2 / 3, wall 1 / 2 / 3.

  py draw.py art/decor/coral_xenia.py  ->  art/out/decor/coral_xenia.png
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


def _pom(img, r, acc, rnd, tx, ty, ang, size, open_k, dim, buf, z):
    """Polyps radiating round the stem tip, mostly up / outward along ang."""
    n = int(6 + size * 1.5)
    arms = []
    for i in range(n):
        a = ang + (i / (n - 1) - 0.5) * 3.0 + rnd.uniform(-0.08, 0.08)
        arms.append((a, rnd.uniform(0, 1)))
    for a, dz in sorted(arms, key=lambda q: q[1]):
        ln = size * (1.4 + 1.6 * open_k) * rnd.uniform(0.8, 1.1)
        bend = rnd.uniform(-0.25, 0.25) * (1 - open_k)
        x, y, aa = tx, ty, a
        steps = int(ln * 2)
        lit = 0.6 + 0.4 * max(0.0, -math.sin(aa) * 0.6 + math.cos(aa) * 0.8)   # up-left arms lighter
        for k in range(steps):
            aa += bend / steps * 2
            x += math.sin(aa) * 0.5
            y -= math.cos(aa) * 0.5
            q = (int(round(x)), int(round(y)))
            _put(img, buf, q, z + dz, qq(r, (0.55 + 0.3 * k / steps) * lit * dim))
            if open_k > 0.5 and k % 3 == 2 and k > 2:                   # feathery pinnules
                sd = 1 if k % 4 == 1 else -1
                f = (int(round(x + math.cos(aa) * sd)), int(round(y + math.sin(aa) * sd)))
                _put(img, buf, f, z + dz - 0.01, qq(r, 0.75 * lit * dim))
        _put(img, buf, (int(round(x)), int(round(y))), z + dz + 0.01, qq(acc, min(1.0, 0.75 * lit * dim + 0.25)))
    _put(img, buf, (int(round(tx)), int(round(ty))), z + 1.1, qq(r, 0.85 * dim))


def _stem(img, r, x0, y0, x1, y1, w, dim, buf, z):
    L = max(0.5, math.hypot(x1 - x0, y1 - y0))
    n = int(L * 3) + 1
    nx, ny = -(y1 - y0) / L, (x1 - x0) / L
    if nx < 0:
        nx, ny = -nx, -ny
    for i in range(n + 1):
        t = i / n
        cx, cy = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
        k = -w
        while k <= w:
            u = k / max(0.5, w)
            _put(img, buf, (int(round(cx + nx * k)), int(round(cy + ny * k))), z,
                 qq(r, (0.5 + 0.3 * (1 - abs(u)) - 0.15 * max(0, u)) * dim))
            k += 0.5


def _colony(img, r, acc, rnd, fx, base, h, n, size, open_k, buf, grav_ang=0.0):
    tips = []
    for i in range(n):
        f = (i + 0.5) / n - 0.5 if n > 1 else 0
        a = grav_ang + f * 1.7 + rnd.uniform(-0.1, 0.1)
        hh = h * rnd.uniform(0.75, 1.0) * (1 - 0.3 * abs(f))
        tx, ty = fx + math.sin(a) * hh, base - math.cos(a) * hh
        dim = 0.65 + 0.35 * rnd.random()
        tips.append((dim, tx, ty, a))
        _stem(img, r, fx + f * 2, base, tx, ty, max(0.6, size * 0.45), dim, buf, dim)
    for dim, tx, ty, a in sorted(tips):
        _pom(img, r, acc, rnd, tx, ty, a * 0.6, size, open_k, dim, buf, dim + 1)


def xenia(r, b, seed, acc=None, open_k=1.0):
    rnd = random.Random(seed)
    acc = acc or r
    H = b * 8
    img = Img(int(H * 1.8) + 14, H + 4)
    base = img.h - 2
    buf = {}
    size = {1: 1.2, 2: 1.6, 3: 1.9}[b]
    n = {1: 2, 2: 3, 3: 4}[b]
    _colony(img, r, acc, rnd, img.w / 2, base, H - size * 2.4 - 1, n, size, open_k, buf)
    if b == 3:
        _colony(img, r, acc, random.Random(seed + 5), img.w / 2 + 9, base, H * 0.45, 2, 1.5, open_k, buf)
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def wall_xenia(r, b, seed, acc=None):
    """Branches out of a rock face on the right, reaching b blocks out from the wall."""
    rnd = random.Random(seed)
    acc = acc or r
    reach = b * 8
    H = max(12, b * 6 + 6)
    img = Img(reach + 12, H + 6)
    wall_x = img.w - 6
    for y in range(img.h):
        for x in range(wall_x, img.w):
            n = math.sin(x * 0.9 + y * 0.4) + math.sin(x * 0.3 - y * 0.7)
            img.put(x, y, _q(ROCK, 0.3 + 0.12 * n, x, y))
    buf = {(x, y): 99 for x in range(wall_x, img.w) for y in range(img.h)}
    size = {1: 1.2, 2: 1.5, 3: 1.8}[b]
    tips = []
    for j in range(1 + b):
        y0 = img.h - 3 - j * (H - 6) / max(1, b)
        a = -1.25 + rnd.uniform(-0.15, 0.2)                            # out and a little up
        ln = (reach - size * 2.5) * rnd.uniform(0.6, 1.0) if j else reach - size * 2.5
        mid = (wall_x - math.sin(-a) * ln * 0.5, y0 - math.cos(a) * ln * 0.25)
        tx, ty = wall_x - math.sin(-a) * ln, y0 - math.cos(a) * ln * 0.55 - 1
        dim = 0.7 + 0.3 * rnd.random()
        _stem(img, r, wall_x, y0, mid[0], mid[1], size * 0.5, dim, buf, dim)
        _stem(img, r, mid[0], mid[1], tx, ty, size * 0.4, dim, buf, dim)
        tips.append((dim, tx, ty, -1.0))
        if b > 1 and rnd.random() < 0.7:                               # a side branch off the middle
            sx, sy = mid[0] - 2, mid[1] - 4 - rnd.uniform(0, 2)
            _stem(img, r, mid[0], mid[1], sx, sy, size * 0.35, dim * 0.9, buf, dim - 0.05)
            tips.append((dim * 0.9, sx, sy, -0.3))
    for dim, tx, ty, a in sorted(tips):
        _pom(img, r, acc, rnd, tx, ty, a, size, 1.0, dim, buf, dim + 1)
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def build():
    os.makedirs(OUT, exist_ok=True)
    S = 5
    vs = variants("xenia")
    rows = [("x2 open / closed", [_x2(xenia(vs[0][1], 3, 4, vs[0][2])), _x2(xenia(vs[0][1], 3, 4, vs[0][2], open_k=0.2))])]
    for name, r, acc in vs:
        rows.append((name, [xenia(r, bb, 61 + bb * 7 + len(name) + k * 17, acc) for bb in (1, 2, 3) for k in (0, 1)]
                     + [wall_xenia(r, wb, 5 + len(name) + wb, acc) for wb in (1, 2, 3)]))
    w = max(sum(c.w * S + 30 for c in cs) for _, cs in rows) + 120
    hh = max(c.h for _, cs in rows for c in cs) * S + 24
    im = Image.new("RGB", (w, hh * len(rows) + 60), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((12, 12), "Xenia: floor 1 / 2 / 3, wall 1 / 2 / 3, 7 colours (pulses open / closed). Grid = 1 block.",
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
    p = os.path.abspath(os.path.join(OUT, "coral_xenia.png"))
    im.save(p)
    print(p)
    return {}
