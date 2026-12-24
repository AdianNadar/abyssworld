"""Coral redo: RED WHIP (whip / wire coral). REVIEW ONLY, nothing exported.

Long, very thin, unbranched whips in a loose tangle from a small holdfast, smoother and longer than
the sea whip, polyp flecks spaced along them; some are corkscrew wire coral (a helix: front turns
bright, back turns dim). Floor 1 / 2 / 3, wall 1 / 2 / 3 (whips arc out and up).

  py draw.py art/decor/coral_redwhip.py  ->  art/out/decor/coral_redwhip.png
"""
import math
import os
import random

from PIL import Image, ImageDraw

from pixelkit import shade, preview
from art.decor.coral_tube import Img, _q
from art.decor.coral_shelf import _x2, ROCK
from art.decor.coral_palette import variants, glow_preview

WK = 1.08                      # wall reach calibration (wall size b reaches ~b blocks out)
EXPORT = {}
REVIEW = []
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out", "decor")


def qq(rmp, v):
    return rmp[max(0, min(len(rmp) - 1, int(round(v * (len(rmp) - 1)))))]


def _rod(img, r, acc, rnd, x, y, ang, length, dim, buf, layer, curl, coil=0.0):
    """A thin whip; coil > 0 = corkscrew radius in px."""
    ph = rnd.uniform(0, 6)
    steps = int(length * 3)
    per = rnd.uniform(4.0, 4.6)
    for i in range(steps):
        t = i / steps
        ang += curl / 3 + math.sin(t * 5 + ph) * 0.006
        x += math.sin(ang) / 3
        y -= math.cos(ang) / 3
        px, py, light = x, y, 0.55 + 0.45 * dim
        if coil:
            a = (i / 3) / per * 2 * math.pi
            off = math.sin(a) * coil * min(1.0, t * 6)
            px += math.cos(ang) * off
            py += math.sin(ang) * off
            light *= 0.65 + 0.35 * math.cos(a)                          # back turns dimmer
        q = (int(round(px)), int(round(py)))
        if buf.get(q, -1) > layer:
            continue
        buf[q] = layer
        img.put(*q, qq(r, light * (0.75 + 0.25 * (1 - t))))
        if i % 9 == 0 and t > 0.06 and not coil:                        # polyp fleck
            sd = 1 if (i // 9) % 2 else -1
            f = (int(round(px + math.cos(ang) * sd)), int(round(py + math.sin(ang) * sd)))
            if f not in buf:
                buf[f] = layer
                img.put(*f, qq(acc, light * (0.95 if sd < 0 else 0.65)))
    img.put(int(round(x)), int(round(y)), qq(acc, min(1.0, 0.7 + 0.3 * dim)))


def redwhip(r, b, seed, acc=None):
    rnd = random.Random(seed)
    acc = acc or r
    H = b * 8
    img = Img(int(H * 1.2) + 14, H + 4)
    by = img.h - 2
    cx = img.w / 2
    n = {1: 2, 2: 3, 3: 4}[b]
    buf = {}
    for j in range(n):
        f = rnd.uniform(-0.5, 0.5)
        coil = 1.5 if (b > 1 and j == n - 1 and rnd.random() < 0.6) else 0.0
        length = H * rnd.uniform(0.95, 1.15) * (1 - 0.3 * abs(f))
        _rod(img, r, acc, rnd, cx + f * 6, by, f * 0.9, length, (j + 1) / n, buf, j,
             rnd.uniform(-0.012, 0.012), coil)
    for x in range(int(cx) - 1, int(cx) + 2):
        img.put(x, by, qq(r, 0.25))
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def wall_redwhip(r, b, seed, acc=None):
    rnd = random.Random(seed)
    acc = acc or r
    R = b * 8
    H = b * 8 + 2
    img = Img(int(R * 1.6) + 20, H + int(R * 0.8) + 4)
    wall_x = img.w - 6
    for y in range(img.h):
        for x in range(wall_x, img.w):
            n = math.sin(x * 0.9 + y * 0.4) + math.sin(x * 0.3 - y * 0.7)
            img.put(x, y, _q(ROCK, 0.3 + 0.12 * n, x, y))
    buf = {(x, y): 99 for x in range(wall_x, img.w) for y in range(img.h)}
    n = 2 + b
    for j in range(n):
        ln = R * WK * rnd.uniform(0.85, 1.0)
        y = img.h - 3 - rnd.uniform(0, H * 0.35)
        _rod(img, r, acc, rnd, wall_x, y, -1.6 + rnd.uniform(-0.1, 0.2), ln,
             (j + 1) / n, buf, j, 0.55 / ln)
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def build():
    os.makedirs(OUT, exist_ok=True)
    S = 5
    vs = variants("redwhip")
    rows = [("x2 close", [_x2(redwhip(vs[0][1], 3, 4, vs[0][2])), _x2(wall_redwhip(vs[0][1], 2, 8, vs[0][2]))])]
    for name, r, acc in vs:
        rows.append((name, [redwhip(r, bb, 61 + bb * 7 + len(name) + k * 17, acc) for bb in (1, 2, 3) for k in (0, 1)]
                     + [wall_redwhip(r, wb, 5 + len(name) + wb, acc) for wb in (1, 2, 3)]))
    w = max(sum(c.w * S + 30 for c in cs) for _, cs in rows) + 120
    hh = max(c.h for _, cs in rows for c in cs) * S + 24
    im = Image.new("RGB", (w, hh * len(rows) + 60), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((12, 12), "Red whip / wire coral: floor 1 / 2 / 3, wall 1 / 2 / 3, 7 colours. Grid = 1 block.",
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
    p = os.path.abspath(os.path.join(OUT, "coral_redwhip.png"))
    im.save(p)
    print(p)
    return {}
