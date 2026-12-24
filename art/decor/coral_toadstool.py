"""Coral redo: TOADSTOOL (leather) CORAL. REVIEW ONLY, nothing exported.

A smooth, wrinkled, flaring stalk under a broad thick cap whose margin folds up and down; the cap top
is stippled with extended polyps (fuzz), the underside and stalk are smooth. Some heads lean, the
biggest size can carry a smaller second head. Floor only, 1 / 2 / 3.

  py draw.py art/decor/coral_toadstool.py  ->  art/out/decor/coral_toadstool.png
"""
import math
import os
import random

from PIL import Image, ImageDraw

from pixelkit import shade, preview
from art.decor.coral_tube import Img
from art.decor.coral_shelf import _x2
from art.decor.coral_palette import variants, glow_preview

EXPORT = {}
REVIEW = []
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out", "decor")


def qq(rmp, v):
    return rmp[max(0, min(len(rmp) - 1, int(round(v * (len(rmp) - 1)))))]


def _hh(x, y):
    v = math.sin(x * 127.1 + y * 311.7) * 43758.5453
    return v - math.floor(v)


def _head(img, r, acc, rnd, fx, base, h, rx, lean, dim, buf, layer):
    """Stalk foot at (fx, base), cap centre h px up, cap half width rx."""
    ry = rx * rnd.uniform(0.32, 0.4)
    th = max(1.5, rx * 0.16)
    cx, cy = fx + lean, base - h
    k1, k2 = rnd.choice((3, 4, 5)), rnd.choice((7, 9))
    p1, p2 = rnd.uniform(0, 6), rnd.uniform(0, 6)
    amp = max(1.0, rx * 0.13)

    def fold(a):
        return amp * (math.sin(k1 * a + p1) * 0.7 + math.sin(k2 * a + p2) * 0.3)
    # stalk
    sw0, sw1 = rx * 0.5, rx * 0.32
    for y in range(int(cy), base + 1):
        t = (base - y) / max(1.0, h)                                   # 0 foot .. 1 cap
        x_mid = fx + lean * t
        hw = sw1 + (sw0 - sw1) * (1 - t) ** 3
        for x in range(int(x_mid - hw - 1), int(x_mid + hw + 2)):
            u = (x + 0.5 - x_mid) / max(0.6, hw)
            if abs(u) > 1 or buf.get((x, y), -1) > layer:
                continue
            nz = math.sqrt(max(0.0, 1 - u * u))
            v = (0.2 + 0.7 * max(0.0, -0.55 * u + 0.83 * nz)) * dim
            if int(x * 1.7 + math.sin(y * 0.7) * 1.2) % 4 == 0:
                v -= 0.08                                              # wrinkles
            v *= 0.65 + 0.35 * min(1.0, (base - y) / 3)
            buf[(x, y)] = layer
            img.put(x, y, qq(r, v))
    # cap: columns, far rim -> near rim (top), near rim -> underside
    for x in range(int(cx - rx - 2), int(cx + rx + 3)):
        u = (x + 0.5 - cx) / rx
        if abs(u) >= 1:
            continue
        s = math.sqrt(1 - u * u)
        a_far, a_near = math.atan2(-s, u), math.atan2(s, u)
        yf = cy - ry * s - fold(a_far)
        yn = cy + ry * s - fold(a_near)
        yu = yn + th * (0.4 + 0.6 * s)
        for y in range(int(math.floor(yf)), int(math.ceil(yu)) + 1):
            if buf.get((x, y), -1) > layer + 0.5:
                continue
            if y < yn:                                                 # top surface
                w = (y - yf) / max(1.0, yn - yf)                       # 0 far .. 1 near
                dome = 1 - (u * u + (2 * w - 1) ** 2) * 0.5
                v = (0.45 + 0.35 * dome - 0.2 * u + 0.1 * (1 - w)) * dim
                if y - yf < 1.0:
                    col = qq(r, min(1.0, v + 0.25))                    # far rim lip
                elif yn - y < 1.0:
                    col = qq(r, min(1.0, v + 0.15))                    # near rim lip
                elif _hh(x, y) < 0.62:
                    col = qq(acc, v + 0.2 * (_hh(y, x) - 0.4))          # polyp fuzz
                else:
                    col = qq(r, v * 0.8)
            else:                                                      # underside
                v = (0.18 + 0.2 * (1 - (y - yn) / max(1.0, yu - yn)) - 0.1 * u) * dim
                col = qq(r, max(0.05, v))
            buf[(x, y)] = layer + 0.5
            img.put(x, y, col)


def toadstool(r, b, seed, acc=None):
    rnd = random.Random(seed)
    acc = acc or r
    H = b * 8
    rx = {1: 5.5, 2: 9.0, 3: 12.5}[b] * rnd.uniform(0.92, 1.08)
    img = Img(int(rx * 2.6) + 12, H + 4)
    base = img.h - 2
    cx = img.w / 2
    buf = {}
    if b == 3 and rnd.random() < 0.55:
        _head(img, r, acc, rnd, cx + rx * 0.55, base, H * 0.5, rx * 0.55, 3.0, 0.75, buf, 0)
        cx -= rx * 0.25
    lean = rnd.uniform(-1.5, 1.5) * b
    _head(img, r, acc, rnd, cx, base, H - rx * 0.4 - 1, rx, lean, 1.0, buf, 2)
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def build():
    os.makedirs(OUT, exist_ok=True)
    S = 5
    vs = variants("toadstool")
    rows = [("x2 close", [_x2(toadstool(vs[0][1], 3, 4, vs[0][2])), _x2(toadstool(vs[0][1], 3, 11, vs[0][2]))])]
    for name, r, acc in vs:
        rows.append((name, [toadstool(r, bb, 61 + bb * 7 + len(name) + k * 17, acc) for bb in (1, 2, 3) for k in (0, 1)]))
    w = max(sum(c.w * S + 30 for c in cs) for _, cs in rows) + 120
    hh = max(c.h for _, cs in rows for c in cs) * S + 24
    im = Image.new("RGB", (w, hh * len(rows) + 60), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((12, 12), "Toadstool coral: floor 1 / 2 / 3, 7 colours. Grid = 1 block.",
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
    p = os.path.abspath(os.path.join(OUT, "coral_toadstool.png"))
    im.save(p)
    print(p)
    return {}
