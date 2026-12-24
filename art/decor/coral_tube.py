"""Coral redo, one type at a time: TUBE CORAL (hollow tubes). REVIEW ONLY, nothing exported.

A cluster of hollow tubes on a shared encrusting base. Each tube is a shaded cylinder (lit from the
upper left), with curved growth rings, a slightly flared lip and an oval opening that shows the
hollow inside: the far inner wall catches a little light, the depth goes dark. Tubes further back
are drawn first and a touch dimmer; a front tube casts a 1 px contact shadow on what is behind it.
Sizes: 1, 2, 3 blocks tall (8 px blocks). 7 colours, 8-tone ramps.

  py draw.py art/decor/coral_tube.py  ->  art/out/decor/coral_tube.png
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

from pixelkit import Canvas, ramp, shade, preview
from pixelkit.palette import col

EXPORT = {}
REVIEW = []
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out", "decor")

COLS = {
    "pink": ramp("ct_pink", "#ff5c9a", dark=4, light=3),
    "orange": ramp("ct_orange", "#ff8a3a", dark=4, light=3),
    "purple": ramp("ct_purple", "#a160f0", dark=4, light=3),
    "yellow": ramp("ct_yellow", "#f4cc3c", dark=4, light=3),
    "teal": ramp("ct_teal", "#26c8b4", dark=4, light=3),
    "red": ramp("ct_red", "#ee3a4c", dark=4, light=3),
    "blue": ramp("ct_blue", "#4a8cff", dark=4, light=3),
}
BASE = ramp("ct_base", "#6a5a78", dark=4, light=3)        # encrusting base rock / skeleton
BAYER = (np.array([[0, 2], [3, 1]]) / 4.0 - 0.375) * 0.35


class Img:
    """RGBA working image painted back to front."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = np.zeros((h, w, 4), np.uint8)

    def put(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y, x] = col(c)

    def get(self, x, y):
        return self.px[y, x] if 0 <= x < self.w and 0 <= y < self.h else None

    def shadow(self, mask):
        """Darken what is already painted just right of / below `mask` (contact shadow)."""
        sh = np.zeros_like(mask)
        sh[1:, :] |= mask[:-1, :]
        sh[:, 1:] |= mask[:, :-1]
        sh &= ~mask
        sel = sh & (self.px[:, :, 3] > 0)
        p = self.px[sel].astype(np.float32)
        p[:, 0] *= 0.62
        p[:, 1] *= 0.66
        p[:, 2] *= 0.78
        self.px[sel] = p.astype(np.uint8)

    def canvas(self):
        cv = Canvas(self.w, self.h)
        for y in range(self.h):
            for x in range(self.w):
                if self.px[y, x, 3]:
                    cv.set(x, y, tuple(int(v) for v in self.px[y, x]))
        return cv


def _q(r, v, x, y):
    """Value 0..1 -> ramp colour, with a light 2x2 dither so steps don't band."""
    i = int(round(v * (len(r) - 1) + BAYER[y % 2, x % 2]))
    return r[max(0, min(len(r) - 1, i))]


def _tube(img, r, x0, base, h, w, lean, curve, flare, rings, dim, rnd, acc=None):
    """One hollow tube. x0/base = foot, h = height, w = half width at the foot."""
    top = base - h
    ry = max(1.5, w * 0.62)                                  # opening seen from a little above
    mask = np.zeros((img.h, img.w), bool)
    body = []
    for y in range(int(base), int(top + ry) - 1, -1):
        t = (base - y) / max(1.0, h)
        cx = x0 + lean * h * (t - 0.5 * t * t) * 1.6 + curve * math.sin(t * math.pi)
        ww = w * (0.92 + 0.08 * math.cos(t * math.pi * 2)) + (flare if t > 0.86 else 0.0)
        body.append((y, cx, ww))
        for x in range(int(math.floor(cx - ww)), int(math.ceil(cx + ww)) + 1):
            if abs(x + 0.5 - cx) <= ww:
                mask[max(0, min(img.h - 1, y)), max(0, min(img.w - 1, x))] = True
    tcx = body[-1][1]
    tw = body[-1][2] + 0.3
    for y in range(int(top - ry) - 1, int(top + ry) + 2):    # the lip ellipse
        for x in range(int(tcx - tw) - 1, int(tcx + tw) + 2):
            dx, dy = (x + 0.5 - tcx) / tw, (y + 0.5 - top) / ry
            if dx * dx + dy * dy <= 1.0 and 0 <= x < img.w and 0 <= y < img.h:
                mask[y, x] = True
    img.shadow(mask)
    ring_rows = set()
    if rings:
        k = rnd.randint(2, 3)
        ring_rows = {int(base - i) for i in range(k + 1, int(h) - 1, k + rnd.randint(0, 1))}
    for y, cx, ww in body:                                    # cylinder body
        for x in range(int(math.floor(cx - ww)), int(math.ceil(cx + ww)) + 1):
            if not (0 <= x < img.w and 0 <= y < img.h) or abs(x + 0.5 - cx) > ww:
                continue
            t = max(-1.0, min(1.0, (x + 0.5 - cx) / ww))
            nz = math.sqrt(max(0.0, 1 - t * t))
            v = 0.12 + 0.88 * max(0.0, -0.55 * t + 0.83 * nz)
            v += 0.06 * (1 - (base - y) / max(1.0, h)) * -1.0   # a little darker toward the foot
            sag = int(round(nz * ry * 0.7))                     # rings curve with the round body
            if (y - sag) in ring_rows:
                v -= 0.16
            if top + ry <= y - sag <= top + ry + 1.5:
                v += 0.12                                       # collar under the flared lip
            if rnd.random() < 0.05:
                v += 0.12                                       # tiny polyp pores
            img.put(x, y, _q(r, max(0, min(1, v * dim)), x, y))
    ell = {}
    for y in range(int(top - ry) - 1, int(top + ry) + 2):    # opening: rim, lit far wall, dark hollow
        for x in range(int(tcx - tw) - 1, int(tcx + tw) + 2):
            dx, dy = (x + 0.5 - tcx) / tw, (y + 0.5 - top) / ry
            if dx * dx + dy * dy <= 1.0:
                ell[(x, y)] = (dx, dy)
    for (x, y), (dx, dy) in ell.items():
        if not (0 <= x < img.w and 0 <= y < img.h):
            continue
        rim = any((x + ox, y + oy) not in ell for ox, oy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        if rim:
            if dy < 0.2:
                v = 0.86 + 0.14 * -dx                           # far rim catches the light
            else:
                v = 0.6 + 0.25 * -dx                            # near rim, the tube's front lip
            img.put(x, y, _q(acc or r, max(0, min(1, v)) * (1 if dim >= 1 else dim + 0.1), x, y))
        else:
            v = 0.3 if dy < -0.25 else (0.14 if dy < 0.3 else 0.04)  # lit far wall, then the dark hollow
            img.put(x, y, _q(r, v * dim, x, y))
    return mask


def tube_coral(r, b, seed, acc=None):
    """A cluster of hollow tubes on a shared base, about b blocks tall."""
    rnd = random.Random(seed)
    H = b * 8
    W = int(H * 1.6) + 12
    img = Img(W, H + 6)
    base = H + 4
    cx = W / 2
    tubes = []
    back_n, front_n = {1: (1, 1), 2: (3, 2), 3: (4, 3)}[b]
    wmin = 2.3 if b == 1 else 2.2
    for row, n in (("back", back_n), ("front", front_n)):
        widths = [rnd.uniform(wmin, wmin + 0.5) + (0.4 if b > 2 and rnd.random() < 0.5 else 0) for _ in range(n)]
        span = sum(2 * w + 0.4 for w in widths)
        x = cx - span / 2 + (rnd.uniform(-1.5, 1.5) if row == "front" else 0)
        if b == 1:                                                # small: the two tubes stand side by side
            x += -2.6 if row == "back" else 2.6
        for i, w in enumerate(widths):
            x += w + 0.2
            side = (x - cx) / max(2.0, span / 2 + 2)
            if row == "back":
                h = H * (1.0 - 0.3 * abs(side)) * rnd.uniform(0.75, 1.0) - 1
                depth = rnd.uniform(0.5, 0.8)
            else:
                h = H * rnd.uniform(0.35, 0.6)
                depth = rnd.uniform(0.0, 0.2)
            tubes.append(dict(x=x, h=max(4.0, h), w=w, lean=side * rnd.uniform(0.35, 0.6) * (1 if b > 1 else 0.6), depth=depth,
                              curve=rnd.uniform(-0.6, 0.6) * (b > 2), flare=rnd.uniform(0.3, 0.6)))
            x += w + 0.2
    span = (max(t["x"] + t["w"] for t in tubes) - min(t["x"] - t["w"] for t in tubes)) + 1
    for y in range(base - 2, base + 2):                           # encrusting base
        for x in range(int(cx - span / 2 - 3), int(cx + span / 2 + 3)):
            if abs(x - cx) < span / 2 + 3 - (base - y) * 2:
                img.put(x, y, _q(BASE, 0.25 + 0.1 * (base - y), x, y))
    for t in sorted(tubes, key=lambda t: -t["depth"]):
        dim = 1.0 - 0.18 * max(0.0, t["depth"])
        _tube(img, r, t["x"], base - 1 + int(t["depth"] * 1.5), t["h"], t["w"], t["lean"], t["curve"], t["flare"],
              b > 1 or t["h"] > 6, dim, rnd, acc)
    cv = img.canvas()
    return shade.outline(cv, darken=3).trim()


def build():
    os.makedirs(OUT, exist_ok=True)
    S = 5
    from art.decor.coral_palette import variants
    rows = []
    for name, r, acc in variants("tube"):
        rows.append((name, [tube_coral(r, b, 11 + b * 7 + len(name), acc) for b in (1, 2, 3)]))
    w = max(sum(c.w * S + 30 for c in cs) for _, cs in rows) + 120
    hh = max(c.h for _, cs in rows for c in cs) * S + 24
    im = Image.new("RGB", (w, hh * len(rows) + 60), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((12, 12), "Tube coral (hollow): 1 / 2 / 3 blocks x 7 colours. Grid = 1 block.", fill=(235, 240, 250),
           font=preview._font(18))
    for j, (name, cs) in enumerate(rows):
        y0 = 50 + j * hh
        base = y0 + hh - 12
        for k in range(4):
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
    p = os.path.abspath(os.path.join(OUT, "coral_tube.png"))
    im.save(p)
    print(p)
    return {}
