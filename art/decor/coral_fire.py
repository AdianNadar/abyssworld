"""Coral redo: FIRE CORAL. REVIEW ONLY, nothing exported.

Bladed fire coral: upright flat blades (some face-on and wide, some turned edge-on and thin) that
widen upward, a lobed / fingered top edge crusted white, faint vertical folds and pore flecks.
Back blades dimmer. Floor 1 / 2 / 3, wall 1 / 2 / 3 (blades out of a rock face, turning up).

  py draw.py art/decor/coral_fire.py  ->  art/out/decor/coral_fire.png
"""
import math
import os
import random

from PIL import Image, ImageDraw

from pixelkit import shade, preview
from art.decor.coral_tube import Img, _q
from art.decor.coral_shelf import _x2, ROCK
from art.decor.coral_palette import variants, glow_preview

WK = 0.95                      # wall reach calibration (wall size b reaches ~b blocks out)
EXPORT = {}
REVIEW = []
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out", "decor")


def qq(rmp, v):
    return rmp[max(0, min(len(rmp) - 1, int(round(v * (len(rmp) - 1)))))]


def _blade(img, r, acc, rnd, x0, base, h, w0, w1, lean, face, dim, buf, layer):
    """One blade: foot centre x0 on row base, height h, foot / top half widths, lean px at top,
    face 0..1 (1 = seen face-on, 0 = edge-on)."""
    ph = [rnd.uniform(0, 6) for _ in range(3)]
    fing = rnd.uniform(0.7, 1.3)
    tops = {}
    for y in range(int(base - h - 3), int(base) + 1):
        t = (base - y) / h                                            # 0 foot .. 1 top
        if t < 0:
            continue
        cx = x0 + lean * t * t
        hw = (w0 + (w1 - w0) * min(1.0, t * 1.2)) * (0.35 + 0.65 * face)
        for x in range(int(cx - hw - 1), int(cx + hw + 2)):
            u = (x + 0.5 - cx) / max(0.6, hw)
            if abs(u) > 1:
                continue
            # lobed top edge: fingers poke up
            top = h * (0.86 + 0.1 * math.cos(u * 3.2 * fing + ph[0]) + 0.06 * math.cos(u * 7 + ph[1])) \
                * (1 - 0.18 * u * u)
            if base - y > top:
                continue
            tops[x] = min(tops.get(x, 99), y)
            if buf.get((x, y), -1) > layer:
                continue
            buf[(x, y)] = layer
            crust = (base - y) > top - (1.0 + 0.4 * face + 0.03 * h)
            fold = math.sin(u * 4.5 + ph[2])
            if face < 0.45:
                lv = 0.85 if u < 0 else 0.5                            # edge-on: lit side / shade side
            else:
                lv = 0.62 + 0.18 * fold - 0.15 * u
            lv *= (0.55 + 0.45 * dim) * (0.7 + 0.3 * min(1.0, t * 3))
            if crust:
                img.put(x, y, qq(acc, min(1.0, lv + 0.3)))
            elif (x * 7 + y * 5) % 11 == 0:
                img.put(x, y, qq(r, lv * 0.7))                         # pore fleck
            elif (base - y) > top - 2.5 and (x + y) % 4 == 0:
                img.put(x, y, qq(acc, lv + 0.05))                       # crust speckle fading down
            else:
                img.put(x, y, qq(r, lv))


def fire(r, b, seed, acc=None):
    rnd = random.Random(seed)
    acc = acc or r
    H = b * 8
    img = Img(int(H * 1.4) + 12, H + 4)
    base = img.h - 2
    cx = img.w / 2
    n = {1: 2, 2: 3, 3: 5}[b]
    buf = {}
    xs = sorted(rnd.uniform(-0.45, 0.45) for _ in range(n))
    order = sorted(range(n), key=lambda i: rnd.random())
    for j, i in enumerate(order):
        f = xs[i]
        h = H * rnd.uniform(0.88, 1.08) * (1 - 0.3 * abs(f))
        face = rnd.choice((1.0, 0.9, 0.7, 0.25))
        _blade(img, r, acc, rnd, cx + f * H * 1.0, base, h, 1.0 + 0.4 * b, 2.2 + 1.3 * b,
               f * H * 0.3, face, 0.5 + 0.5 * (j + 1) / n, buf, j)
    for x in range(int(cx - H * 0.45) - 1, int(cx + H * 0.45) + 2):     # encrusting foot
        if (x, base) in buf:
            img.put(x, base, qq(r, 0.3))
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def wall_fire(r, b, seed, acc=None):
    """Blades from a rock face on the right: a short horizontal foot, then up."""
    rnd = random.Random(seed)
    acc = acc or r
    R = b * 8
    H = b * 8 + 2
    img = Img(int(R * 1.5) + 20, H + 12)
    wall_x = img.w - 6
    for y in range(img.h):
        for x in range(wall_x, img.w):
            n = math.sin(x * 0.9 + y * 0.4) + math.sin(x * 0.3 - y * 0.7)
            img.put(x, y, _q(ROCK, 0.3 + 0.12 * n, x, y))
    buf = {(x, y): 99 for x in range(wall_x, img.w) for y in range(img.h)}
    for j in range(b):
        y = img.h - 2 - j * 8
        foot = max(2, int(R * WK * (1.0 if j == 0 else rnd.uniform(0.6, 0.85))) - 3)
        for x in range(wall_x - foot, wall_x):                          # crust shelf off the wall
            for yy in (y, y - 1):
                buf[(x, yy)] = 50
                lump = (x * 7 + yy * 3) % 5 == 0
                img.put(x, yy, qq(acc, 0.8) if (yy != y and lump) else qq(r, (0.35 if yy == y else 0.62) + (0.1 if lump else 0)))
        for kb in range(max(1, foot // 6)):                             # blades along the ledge, outermost tallest
            bx = wall_x - foot - 1.5 + kb * 6
            _blade(img, r, acc, rnd, bx, y - 1, (7 + rnd.uniform(0, 2)) * (1 - 0.12 * kb), 1.4, 3.2,
                   -1.5, rnd.choice((1.0, 0.8, 0.3)), 1.0 - 0.1 * kb, buf, j - 0.1 * kb)
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def build():
    os.makedirs(OUT, exist_ok=True)
    S = 5
    vs = variants("fire")
    rows = [("x2 close", [_x2(fire(vs[0][1], 3, 4, vs[0][2])), _x2(wall_fire(vs[0][1], 2, 8, vs[0][2]))])]
    for name, r, acc in vs:
        rows.append((name, [fire(r, bb, 61 + bb * 7 + len(name) + k * 17, acc) for bb in (1, 2, 3) for k in (0, 1)]
                     + [wall_fire(r, wb, 5 + len(name) + wb, acc) for wb in (1, 2, 3)]))
    w = max(sum(c.w * S + 30 for c in cs) for _, cs in rows) + 120
    hh = max(c.h for _, cs in rows for c in cs) * S + 24
    im = Image.new("RGB", (w, hh * len(rows) + 60), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((12, 12), "Fire coral: floor 1 / 2 / 3, wall 1 / 2 / 3, 7 colours. Grid = 1 block.",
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
    p = os.path.abspath(os.path.join(OUT, "coral_fire.png"))
    im.save(p)
    print(p)
    return {}
