"""Coral redo: SEA WHIP. REVIEW ONLY, nothing exported.

Clumps of long thin whips from one holdfast, each a gently curving tapered rod (a few fork once),
fuzzy with polyp flecks along both sides, back whips dimmer. Floor 1 / 2 / 3 / 4 (4 = rare),
wall 1 / 2 / 3, ceiling (hanging) 1 / 2 / 3.

  py draw.py art/decor/coral_seawhip.py  ->  art/out/decor/coral_seawhip.png
"""
import math
import os
import random

from PIL import Image, ImageDraw

from pixelkit import shade, preview
from art.decor.coral_tube import Img, _q
from art.decor.coral_shelf import _x2, ROCK
from art.decor.coral_palette import variants, glow_preview

WK = 1.4                      # wall reach calibration (wall size b reaches ~b blocks out)
EXPORT = {}
REVIEW = []
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out", "decor")


def qq(rmp, v):
    return rmp[max(0, min(len(rmp) - 1, int(round(v * (len(rmp) - 1)))))]


def _whip(img, r, acc, rnd, x, y, ang, length, w0, dim, buf, layer, grav=-1, fork=True, curl=None):
    """One whip from (x, y): ang 0 = straight up (grav -1) or down (grav +1)."""
    curl = rnd.uniform(-0.025, 0.025) if curl is None else curl
    wob, ph = rnd.uniform(0.02, 0.05), rnd.uniform(0, 6)
    steps = int(length * 2)
    forked = not fork
    for i in range(steps):
        t = i / steps
        ang += curl * 0.5 + math.sin(t * 6 + ph) * wob * 0.5
        ang *= 0.985
        x += math.sin(ang) * 0.5
        y += grav * math.cos(ang) * 0.5
        w = w0 * (1 - 0.6 * t)
        nx, ny = math.cos(ang), math.sin(ang) * -grav
        light = 0.5 + 0.45 * dim
        for k in ((-0.5, 0.5) if w > 0.75 else (0.0,)):
            px, py = int(round(x + nx * k)), int(round(y + ny * k))
            if buf.get((px, py), -1) > layer:
                continue
            buf[(px, py)] = layer
            v = light * (1.0 if k < 0 else 0.85 if k == 0 else 0.6)
            img.put(px, py, qq(r, v))
        if i % 4 == 0 and t > 0.08:                                    # polyp fuzz
            sd = 1 if (i // 4) % 2 else -1
            px, py = int(round(x + nx * sd * 1.5)), int(round(y + ny * sd * 1.5))
            if (px, py) not in buf:
                buf[(px, py)] = layer
                img.put(px, py, qq(acc, light * (0.95 if sd < 0 else 0.6)))
        if not forked and 0.35 < t < 0.6 and rnd.random() < 0.02:
            forked = True
            s = rnd.choice((-1, 1))
            _whip(img, r, acc, rnd, x, y, ang + s * 0.45, length * (1 - t) * 0.8, w, dim, buf, layer, grav, False)
            ang -= s * 0.12
    tip = (int(round(x)), int(round(y)))
    img.put(*tip, qq(acc, min(1.0, 0.6 + 0.4 * dim)))


def seawhip(r, b, seed, acc=None, hang=False):
    rnd = random.Random(seed)
    acc = acc or r
    H = b * 8
    img = Img(int(H * 1.4) + 14, H + 4)
    grav = 1 if hang else -1
    by = 1 if hang else img.h - 2
    cx = img.w / 2
    n = {1: 3, 2: 4, 3: 6, 4: 7}[b]
    buf = {}
    order = sorted(range(n), key=lambda i: rnd.random())
    for j, i in enumerate(order):
        f = (i + 0.5) / n - 0.5
        layer = j
        dim = 0.55 + 0.45 * (j + 1) / n
        length = H * rnd.uniform(1.0, 1.2) * (1 - 0.2 * abs(f) * 2)
        _whip(img, r, acc, rnd, cx + f * 4, by, f * 1.5 + rnd.uniform(-0.08, 0.08), length, 0.6 + 0.12 * b, dim, buf, layer, grav)
    for x in range(int(cx) - 2, int(cx) + 3):                         # holdfast
        img.put(x, by, qq(r, 0.25))
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def wall_seawhip(r, b, seed, acc=None):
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
        y = img.h - 3 - rnd.uniform(0, H * 0.4)
        _whip(img, r, acc, rnd, wall_x, y, -1.45 + j * 0.3 / max(1, n - 2), ln, 0.6 + 0.12 * b,
              0.6 + 0.4 * (j + 1) / n, buf, j, -1, True, 0.45 / ln)
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def build():
    os.makedirs(OUT, exist_ok=True)
    S = 5
    vs = variants("seawhip")
    rows = [("x2 close", [_x2(seawhip(vs[0][1], 3, 4, vs[0][2])), _x2(wall_seawhip(vs[0][1], 2, 8, vs[0][2]))])]
    for name, r, acc in vs:
        rows.append((name, [seawhip(r, bb, 61 + bb * 7 + len(name), acc) for bb in (1, 2, 3, 4)]
                     + [wall_seawhip(r, wb, 5 + len(name) + wb, acc) for wb in (1, 2, 3)]
                     + [seawhip(r, bb, 71 + bb * 5 + len(name), acc, hang=True) for bb in (1, 2, 3)]))
    w = max(sum(c.w * S + 30 for c in cs) for _, cs in rows) + 120
    hh = max(c.h for _, cs in rows for c in cs) * S + 24
    im = Image.new("RGB", (w, hh * len(rows) + 60), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((12, 12), "Sea whip: floor 1 / 2 / 3 / 4 (rare), wall 1 / 2 / 3, ceiling 1 / 2 / 3 (hanging from the top line), 7 colours.",
           fill=(235, 240, 250), font=preview._font(18))
    for j, (name, cs) in enumerate(rows):
        y0 = 50 + j * hh
        base = y0 + hh - 12
        top = base - 4 * 8 * S
        for k in range(6):
            d.line([(110, base - k * 8 * S), (w - 10, base - k * 8 * S)], fill=(30, 60, 96))
        d.text((6, base - 30), name, fill=(240, 220, 160), font=preview._font(11))
        x = 120
        for i, c in enumerate(cs):
            g = c.image(S)
            if "[GLOWS" in name:
                g = glow_preview(g)
            hang = j > 0 and i >= 7
            im.paste(g, (x, top if hang else base - g.height), g)
            x += g.width + 30
    p = os.path.abspath(os.path.join(OUT, "coral_seawhip.png"))
    im.save(p)
    print(p)
    return {}
