"""Coral redo: GALAXY CORAL. REVIEW ONLY, nothing exported.

A mound bristling with raised star cups: each corallite is a short tube standing out along the
mound's surface, capped by a little star (dark mouth, 8 sharp septa with pale tips, long and short
alternating), drawn back to front; the rim of the mound reads spiky. Floor 1 / 2 / 3; wall reaching
1 / 2 / 3 blocks out from the rock face.

  py draw.py art/decor/coral_galaxy.py  ->  art/out/decor/coral_galaxy.png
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


STAR = [((0, -1), 2), ((1, -1), 1), ((1, 0), 2), ((1, 1), 1), ((0, 1), 2), ((-1, 1), 1), ((-1, 0), 2), ((-1, -1), 1)]
SMALL = [((0, -1), 1), ((1, 0), 1), ((0, 1), 1), ((-1, 0), 1)]


def _mound(img, r, acc, rnd, cx, cy, rx, ry, tube, buf, axis=0.0, cut=None, big=False):
    for y in range(int(cy - ry - 1), int(cy + ry + 2)):                  # mound surface between cups
        for x in range(int(cx - rx - 1), int(cx + rx + 2)):
            dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            q = 1 - dx * dx - dy * dy
            if q > 0 and (cut is None or cut(x, y)):
                nz = math.sqrt(q)
                v = 0.18 + 0.4 * max(0.0, -0.55 * dx - 0.55 * dy + 0.6 * nz)
                _put(img, buf, (x, y), -5, qq(r, v * (0.8 if (x * 3 + y * 5) % 4 == 0 else 1.0)))
    cups = []
    sp = 3.4 if big else 3.0
    for _ in range(int(rx * ry * 6)):                                    # even spread (dart throwing)
        dx, dy = rnd.uniform(-1, 1), rnd.uniform(-1, 1)
        d2 = dx * dx + dy * dy
        if d2 > 0.92:
            continue
        ox, oy = cx + dx * rx, cy + dy * ry
        if any((ox - c[1]) ** 2 + (oy - c[2]) ** 2 < sp * sp for c in cups):
            continue
        nz = math.sqrt(1 - d2)
        a = math.atan2(dx, -dy) if d2 > 0.01 else 0.0
        if abs(((a - axis + math.pi) % (2 * math.pi)) - math.pi) > 1.75:
            continue
        cups.append((nz, ox, oy, a))
    cups = [(-c[0] if False else (1 - c[0]) * 0 + c[0] * 0 + (c[0] - 0.5) * 2, c[1], c[2], c[3]) for c in cups]
    for tilt, ox, oy, a in sorted(cups):
        if cut is not None and not cut(int(ox), int(oy)):
            continue
        dim = 0.6 + 0.4 * (tilt + 1) / 2
        side = math.sqrt(max(0.0, 1 - ((tilt + 1) / 2) ** 2))              # cups on the rim stand out more
        ln = tube * (0.4 + 0.6 * side) * rnd.uniform(0.8, 1.15)
        x, y = ox, oy
        for k in range(int(ln * 2)):
            x += math.sin(a) * 0.5
            y -= math.cos(a) * 0.5
            lit = 0.85 if math.sin(a) < 0 or math.cos(a) > 0.5 else 0.6
            _put(img, buf, (int(round(x)), int(round(y))), tilt, qq(r, (0.45 + 0.15 * k / max(1, ln * 2)) * dim * lit + 0.1))
        tx, ty = int(round(x)), int(round(y))
        rot = rnd.random() < 0.5
        star = STAR if (big and side > 0.5 and rnd.random() < 0.5) else SMALL
        for (ddx, ddy), L in star:
            L2 = ((3 - L) if rot else L) if star is STAR else 1
            for s in range(1, L2 + 1):
                lit = 1.0 if ddx + ddy < 0 else 0.75
                col = qq(acc, min(1.0, (0.4 + 0.5 * (s / L2)) * dim * lit)) if s == L2 else qq(r, 0.65 * dim * lit)
                _put(img, buf, (tx + ddx * s, ty + ddy * s), tilt + 0.01, col)
        _put(img, buf, (tx, ty), tilt + 0.02, qq(r, 0.12))                 # mouth


def galaxy(r, b, seed, acc=None):
    rnd = random.Random(seed)
    acc = acc or r
    H = b * 8
    img = Img(int(H * 1.7) + 12, H + 5)
    base = img.h - 2
    buf = {}
    tube = {1: 1.0, 2: 1.5, 3: 2.0}[b]
    ry = max(2.5, (H - tube - 2.5) / 1.4)
    rx = ry * rnd.uniform(1.25, 1.5)
    cx = img.w / 2
    cut = lambda x, y: y <= base
    if b >= 2 and rnd.random() < 0.5:
        _mound(img, r, acc, rnd, cx + rx * 0.85, base - ry * 0.2, rx * 0.5, ry * 0.55, tube * 0.8, buf, cut=cut)
        cx -= rx * 0.2
    _mound(img, r, acc, rnd, cx, base - ry * 0.45, rx, ry, tube, buf, cut=cut, big=b == 3)
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def wall_galaxy(r, b, seed, acc=None):
    rnd = random.Random(seed)
    acc = acc or r
    reach = b * 8
    tube = {1: 1.0, 2: 1.5, 3: 2.0}[b]
    rx = max(3.0, reach - tube - 3)
    ry = max(3.5, rx * 0.8)
    img = Img(reach + 10, int(ry * 2 + tube * 2) + 8)
    wall_x = img.w - 6
    for y in range(img.h):
        for x in range(wall_x, img.w):
            n = math.sin(x * 0.9 + y * 0.4) + math.sin(x * 0.3 - y * 0.7)
            img.put(x, y, _q(ROCK, 0.3 + 0.12 * n, x, y))
    buf = {(x, y): 99 for x in range(wall_x, img.w) for y in range(img.h)}
    _mound(img, r, acc, rnd, wall_x, img.h / 2, rx, ry, tube, buf, axis=-1.4, cut=lambda x, y: x < wall_x)
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def build():
    os.makedirs(OUT, exist_ok=True)
    S = 5
    vs = variants("galaxy")
    rows = [("x2 close", [_x2(galaxy(vs[0][1], 3, 4, vs[0][2])), _x2(wall_galaxy(vs[0][1], 2, 8, vs[0][2]))])]
    for name, r, acc in vs:
        rows.append((name, [galaxy(r, bb, 61 + bb * 7 + len(name) + k * 17, acc) for bb in (1, 2, 3) for k in (0, 1)]
                     + [wall_galaxy(r, wb, 5 + len(name) + wb, acc) for wb in (1, 2, 3)]))
    w = max(sum(c.w * S + 30 for c in cs) for _, cs in rows) + 120
    hh = max(c.h for _, cs in rows for c in cs) * S + 24
    im = Image.new("RGB", (w, hh * len(rows) + 60), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((12, 12), "Galaxy coral: floor 1 / 2 / 3, wall reaching 1 / 2 / 3 blocks out, 7 colours. Grid = 1 block.",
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
    p = os.path.abspath(os.path.join(OUT, "coral_galaxy.png"))
    im.save(p)
    print(p)
    return {}
