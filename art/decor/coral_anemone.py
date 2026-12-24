"""Coral redo: ANEMONE. REVIEW ONLY, nothing exported.

A short fleshy column with a flared oral disc; a crown of long tapering tentacles rises from the disc
rim and curls outward, back ring dimmer and behind, front ring bright and in front, pale tips (some
colonies are bubble-tip: a round bulb on each tip). Floor 1 / 2 / 3; wall reaching 1 / 2 / 3 blocks
out from the rock face.

  py draw.py art/decor/coral_anemone.py  ->  art/out/decor/coral_anemone.png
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


def _anemone(img, r, acc, rnd, cx, base, size, buf, axis=0.0, bubble=False, col_h=None):
    """Column foot at (cx, base) growing along axis (0 = up, -pi/2 = left)."""
    ux, uy = math.sin(axis), -math.cos(axis)                           # up along the column
    px, py = -uy, ux                                                    # across
    if px < 0 or (abs(px) < 1e-6 and py < 0):
        px, py = -px, -py
    ch = col_h if col_h is not None else size * 1.3
    cw = size * 0.6
    for i in range(int(ch * 2) + 1):                                    # column
        t = i / max(1, ch * 2)
        w = cw * (1.15 - 0.3 * t + 0.25 * t * t)
        k = -w
        while k <= w:
            u = k / w
            x, y = cx + ux * t * ch + px * k, base + uy * t * ch + py * k
            v = 0.3 + 0.4 * max(0.0, -0.6 * u + 0.8 * math.sqrt(max(0, 1 - u * u)))
            if (int(x) + int(y * 1.3)) % 4 == 0:
                v -= 0.06                                              # column ridges
            _put(img, buf, (int(round(x)), int(round(y))), 0, qq(r, v * (0.7 + 0.3 * t)))
            k += 0.5
    dx, dy = cx + ux * ch, base + uy * ch                               # disc centre
    dr = cw * 1.5
    tents = []
    n = int(8 + size * 1.6)
    for i in range(n):
        a = 2 * math.pi * i / n + rnd.uniform(-0.1, 0.1)
        tents.append((math.sin(a), math.cos(a)))                       # (depth -1 back..1 front, across)
    for depth, acr in sorted(tents):
        sx = dx + px * acr * dr
        sy = dy + py * acr * dr - uy * depth * dr * 0.3 * 0  # disc seen nearly edge-on
        sy += -uy * 0.0
        ln = size * rnd.uniform(2.2, 2.9) * (0.8 + 0.2 * (depth + 1) / 2)
        out = acr * rnd.uniform(0.9, 1.4) + rnd.uniform(-0.15, 0.15)                               # lean outward with position
        ph = rnd.uniform(0, 6)
        dim = 0.55 + 0.45 * (depth + 1) / 2
        x, y = sx, sy
        steps = int(ln * 2)
        th = 0.9 if size > 3 else 0.5
        for k in range(steps):
            t = k / steps
            ang = out * (0.25 + 1.3 * t * t) + 0.3 * math.sin(t * 5 + ph) * t
            dirx = ux * math.cos(ang) + px * math.sin(ang)
            diry = uy * math.cos(ang) + py * math.sin(ang)
            x += dirx * 0.5
            y += diry * 0.5
            w = th * (1 - t * 3) if t < 0.33 else 0
            for kk in ((0.0,) if w < 0.6 else (-0.5, 0.5)):
                lit = 1.0 if kk <= 0 else 0.75
                _put(img, buf, (int(round(x - diry * kk)), int(round(y + dirx * kk))), depth,
                     qq(r, (0.5 + 0.35 * t) * dim * lit))
        tx, ty = int(round(x)), int(round(y))
        tip = qq(acc, min(1.0, 0.55 + 0.45 * dim))
        _put(img, buf, (tx, ty), depth + 0.01, tip)
        if bubble:
            for ox, oy in ((1, 0), (0, -1), (1, -1)):
                _put(img, buf, (tx + ox, ty + oy), depth + 0.01, qq(acc, 0.85 * dim if ox == 0 else 0.6 * dim))
    for k in range(-int(dr), int(dr) + 1):                              # disc rim / mouth
        x, y = dx + px * k, dy + py * k
        _put(img, buf, (int(round(x)), int(round(y))), 0.05, qq(acc if abs(k) < 1 else r, 0.4 if abs(k) < 1 else 0.7))


def anemone(r, b, seed, acc=None):
    rnd = random.Random(seed)
    acc = acc or r
    H = b * 8
    img = Img(int(H * 1.6) + 12, H + 5)
    base = img.h - 2
    size = {1: 2.2, 2: 4.0, 3: 5.8}[b]
    buf = {}
    bubble = rnd.random() < 0.4
    cx = img.w / 2
    if b == 3 and rnd.random() < 0.5:
        _anemone(img, r, acc, rnd, cx + 7, base, 3.2, buf, bubble=bubble)
        cx -= 3
    _anemone(img, r, acc, rnd, cx, base, size, buf, bubble=bubble)
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def wall_anemone(r, b, seed, acc=None):
    rnd = random.Random(seed)
    acc = acc or r
    reach = b * 8
    size = {1: 2.2, 2: 3.8, 3: 5.4}[b]
    img = Img(reach + 10, int(size * 4.5) + 8)
    wall_x = img.w - 6
    for y in range(img.h):
        for x in range(wall_x, img.w):
            n = math.sin(x * 0.9 + y * 0.4) + math.sin(x * 0.3 - y * 0.7)
            img.put(x, y, _q(ROCK, 0.3 + 0.12 * n, x, y))
    buf = {(x, y): 99 for x in range(wall_x, img.w) for y in range(img.h)}
    _anemone(img, r, acc, rnd, wall_x, img.h / 2 + size * 0.6, size, buf, axis=-1.2, bubble=rnd.random() < 0.4,
             col_h=max(1.0, reach - size * 2.6))
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def build():
    os.makedirs(OUT, exist_ok=True)
    S = 5
    vs = variants("anemone")
    rows = [("x2 close", [_x2(anemone(vs[0][1], 3, 4, vs[0][2])), _x2(wall_anemone(vs[0][1], 2, 8, vs[0][2]))])]
    for name, r, acc in vs:
        rows.append((name, [anemone(r, bb, 61 + bb * 7 + len(name) + k * 17, acc) for bb in (1, 2, 3) for k in (0, 1)]
                     + [wall_anemone(r, wb, 5 + len(name) + wb, acc) for wb in (1, 2, 3)]))
    w = max(sum(c.w * S + 30 for c in cs) for _, cs in rows) + 120
    hh = max(c.h for _, cs in rows for c in cs) * S + 24
    im = Image.new("RGB", (w, hh * len(rows) + 60), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((12, 12), "Anemone: floor 1 / 2 / 3, wall reaching 1 / 2 / 3 blocks out, 7 colours. Grid = 1 block.",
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
    p = os.path.abspath(os.path.join(OUT, "coral_anemone.png"))
    im.save(p)
    print(p)
    return {}
