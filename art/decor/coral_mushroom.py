"""Coral redo: MUSHROOM DISC. REVIEW ONLY, nothing exported.

Clusters of flat round discs on short stalks, overlapping back to front, each tilted toward the
viewer: a slightly domed face with radial stripes or spots, a raised pale rim, a mouth with a light
ring at the centre. Floor 1 / 2 / 3, wall reaching 1 / 2 / 3 blocks out, ceiling (hanging) 1 / 2 / 3.

  py draw.py art/decor/coral_mushroom.py  ->  art/out/decor/coral_mushroom.png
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


def _hh(x, y, s=0):
    v = math.sin(x * 127.1 + y * 311.7 + s * 17.3) * 43758.5453
    return v - math.floor(v)


def _put(img, buf, q, z, col):
    if buf.get(q, -99) > z:
        return
    buf[q] = z
    img.put(*q, col)


def _disc(img, r, acc, rnd, cx, cy, R, tilt, z, buf, spots, foot=None, seed=0):
    """Disc centre (cx, cy), radius R, tilt = ry / rx, foot = (x, y) the stalk runs to."""
    ry = R * tilt
    if foot:                                                            # stalk
        fx, fy = foot
        n = int(abs(fy - cy) * 2 + abs(fx - cx) * 2) + 1
        for i in range(n + 1):
            t = i / n
            x, y = cx + (fx - cx) * t, cy + (fy - cy) * t
            for k in (-0.5, 0.5) if R > 3 else (0.0,):
                _put(img, buf, (int(round(x + k)), int(round(y))), z - 0.5, qq(r, 0.3 if k > 0 else 0.45))
    nst = rnd.choice((10, 12, 14))
    ph = rnd.uniform(0, 6)
    wob = [rnd.uniform(0, 6) for _ in range(2)]
    for y in range(int(cy - ry - 2), int(cy + ry + 3)):
        for x in range(int(cx - R - 2), int(cx + R + 3)):
            dx, dy = (x + 0.5 - cx) / R, (y + 0.5 - cy) / max(0.8, ry)
            a = math.atan2(dy, dx)
            edge = 1 + 0.06 * math.sin(5 * a + wob[0]) + 0.04 * math.sin(9 * a + wob[1])   # wavy margin
            d = math.sqrt(dx * dx + dy * dy) / edge
            if d > 1:
                continue
            dome = math.sqrt(max(0.0, 1 - d * d))
            v = 0.35 + 0.35 * dome - 0.22 * dx * (1 - d * 0.5) - 0.18 * dy
            if d > 1 - 1.2 / R:
                col = qq(r, min(1.0, v + 0.28))                           # raised rim
            elif d < 1.3 / R:
                col = qq(r, 0.1)                                          # mouth
            elif d < 2.4 / R:
                col = qq(acc, min(1.0, v + 0.2))                          # ring round the mouth
            elif spots:
                g = _hh(int(x - cx + 50), int(y - cy + 50), seed)
                col = qq(acc, v + 0.1) if g < 0.22 and d < 0.85 else qq(r, v)
            else:
                st = int(((a + math.pi) / (2 * math.pi) * nst + ph)) % 2
                col = qq(acc, v + 0.05) if st and d > 0.3 else qq(r, v)
            _put(img, buf, (x, y), z, col)


def _cluster(img, r, acc, rnd, cx, base, b, buf, spots, down=False, seed=0):
    H = b * 8
    n = {1: 2, 2: 3, 3: 5}[b]
    discs = []
    for i in range(n):
        R = {1: 3.6, 2: 5.6, 3: 7.2}[b] * rnd.uniform(0.7, 1.05)
        f = (i + 0.5) / n - 0.5 if n > 1 else 0
        x = cx + f * H * 0.95 + rnd.uniform(-1.5, 1.5)
        tilt = rnd.uniform(0.5, 0.85)
        lift = (rnd.uniform(0.0, 1.0) ** 1.5) * max(0.0, H - 2 * R * tilt - 1) * (1 - 0.5 * abs(f))
        y = (base + lift + R * tilt + 0.5) if down else (base - lift - R * tilt - 0.5)
        lift_z = rnd.random() - lift * 0.02
        discs.append((lift_z, x, y, R, tilt))
    for zz, x, y, R, tilt in sorted(discs):
        _disc(img, r, acc, rnd, x, y, R, tilt, zz, buf, spots, foot=(x + rnd.uniform(-1, 1), base), seed=seed + int(x * 7))


def mushroom(r, b, seed, acc=None, hang=False):
    rnd = random.Random(seed)
    acc = acc or r
    H = b * 8
    img = Img(int(H * 1.7) + 16, H + 6)
    base = 1 if hang else img.h - 2
    buf = {}
    spots = "spots" in str(seed % 1) or rnd.random() < 0.0
    _cluster(img, r, acc, rnd, img.w / 2, base, b, buf, SPOTS[0], down=hang, seed=seed)
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


SPOTS = [False]


def wall_mushroom(r, b, seed, acc=None):
    """Discs on stalks out of a rock face on the right, reaching b blocks out."""
    rnd = random.Random(seed)
    acc = acc or r
    reach = b * 8
    H = max(14, b * 8 + 4)
    img = Img(reach + 10, H + 6)
    wall_x = img.w - 6
    for y in range(img.h):
        for x in range(wall_x, img.w):
            n = math.sin(x * 0.9 + y * 0.4) + math.sin(x * 0.3 - y * 0.7)
            img.put(x, y, _q(ROCK, 0.3 + 0.12 * n, x, y))
    buf = {(x, y): 99 for x in range(wall_x, img.w) for y in range(img.h)}
    n = {1: 2, 2: 3, 3: 5}[b]
    discs = []
    for i in range(n):
        R = {1: 3.0, 2: 4.2, 3: 5.2}[b] * rnd.uniform(0.7, 1.05)
        out = R * 0.8 + rnd.uniform(0.0, 1.0) * max(0.0, reach - R * 1.8)
        y = 3 + R * 0.5 + (i + 0.5) / n * (H - R) + rnd.uniform(-1, 1)
        discs.append((rnd.random(), wall_x - out, y, R, rnd.uniform(0.6, 0.85)))
    for zz, x, y, R, tilt in sorted(discs):
        _disc(img, r, acc, rnd, x, y, R, tilt, zz, buf, SPOTS[0], foot=(wall_x, y + 1), seed=seed + int(x * 7))
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def build():
    os.makedirs(OUT, exist_ok=True)
    S = 5
    vs = variants("mushroom")
    rows = []
    SPOTS[0] = "spots" in vs[0][0]
    rows.append(("x2 close", [_x2(mushroom(vs[0][1], 3, 4, vs[0][2])), _x2(mushroom(vs[0][1], 2, 9, vs[0][2], hang=True))]))
    for name, r, acc in vs:
        SPOTS[0] = "spots" in name
        rows.append((name, [mushroom(r, bb, 61 + bb * 7 + len(name) + k * 17, acc) for bb in (1, 2, 3) for k in (0, 1)]
                     + [wall_mushroom(r, wb, 5 + len(name) + wb, acc) for wb in (1, 2, 3)]
                     + [mushroom(r, bb, 71 + bb * 5 + len(name), acc, hang=True) for bb in (1, 2, 3)]))
    w = max(sum(c.w * S + 30 for c in cs) for _, cs in rows) + 120
    hh = max(c.h for _, cs in rows for c in cs) * S + 24
    im = Image.new("RGB", (w, hh * len(rows) + 60), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((12, 12), "Mushroom disc: floor 1 / 2 / 3, wall reaching 1 / 2 / 3 blocks out, ceiling 1 / 2 / 3 (hanging from the top line), 7 colours.",
           fill=(235, 240, 250), font=preview._font(18))
    for j, (name, cs) in enumerate(rows):
        y0 = 50 + j * hh
        base = y0 + hh - 12
        top = base - 4 * 8 * S
        for k in range(5):
            d.line([(110, base - k * 8 * S), (w - 10, base - k * 8 * S)], fill=(30, 60, 96))
        d.text((6, base - 30), name, fill=(240, 220, 160), font=preview._font(11))
        x = 120
        for i, c in enumerate(cs):
            g = c.image(S)
            if "[GLOWS" in name:
                g = glow_preview(g)
            hang = j > 0 and i >= 9
            im.paste(g, (x, top if hang else base - g.height), g)
            x += g.width + 30
    p = os.path.abspath(os.path.join(OUT, "coral_mushroom.png"))
    im.save(p)
    print(p)
    return {}
