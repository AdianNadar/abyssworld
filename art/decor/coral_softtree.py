"""Coral redo: SOFT TREE (carnation) CORAL. REVIEW ONLY, nothing exported.

A pale translucent trunk that forks into branches (spicule flecks), topped with bunches of vivid
polyp balls clustered at the tips and along the upper branches. Floor 1 / 2 / 3 / 4 (4 = rare),
wall 1 / 2 / 3, ceiling (hanging) 1 / 2 / 3.

  py draw.py art/decor/coral_softtree.py  ->  art/out/decor/coral_softtree.png
"""
import math
import os
import random

from PIL import Image, ImageDraw

from pixelkit import shade, preview
from art.decor.coral_tube import Img, _q
from art.decor.coral_shelf import _x2, ROCK
from art.decor.coral_palette import variants, glow_preview

WK = 1.25                      # wall reach calibration (wall size b reaches ~b blocks out)
EXPORT = {}
REVIEW = []
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out", "decor")
L = (-0.6, -0.6, 0.53)


def qq(rmp, v):
    return rmp[max(0, min(len(rmp) - 1, int(round(v * (len(rmp) - 1)))))]


def _grow(segs, tips, rnd, x, y, ang, w, life, top, grav=-1, step=2.0, depth=0):
    """Branch from (x, y), ang 0 = up (grav -1) / down (grav +1). Records segments and tips."""
    while life > 0:
        ang += rnd.uniform(-0.18, 0.18)
        ang *= 0.88
        nx, ny = x + math.sin(ang) * step, y + grav * math.cos(ang) * step
        w2 = max(0.5, w * 0.86)
        segs.append(((x, y), (nx, ny), w, w2))
        x, y, w = nx, ny, w2
        life -= 1
        if life < 3 or (depth > 0 and life < 5):
            tips.append((x, y, 0.5 + 0.12 * max(0, 4 - life)))             # polyp bunches high up
        if life > 1 and rnd.random() < (0.45 if depth == 0 else 0.3):
            s = rnd.choice((-1, 1))
            _grow(segs, tips, rnd, x, y, ang + s * rnd.uniform(0.45, 0.75), w * 0.75, life - rnd.randint(1, 2), top, grav, step, depth + 1)
            ang -= s * rnd.uniform(0.15, 0.35)
    tips.append((x, y, 1.2))


def _draw(img, r, acc, segs, tips, rnd, size, buf):
    for (a, b, w0, w1) in segs:                                       # translucent trunk
        (x0, y0), (x1, y1) = a, b
        Ls = max(0.5, math.hypot(x1 - x0, y1 - y0))
        nx, ny = -(y1 - y0) / Ls, (x1 - x0) / Ls
        if nx < 0:
            nx, ny = -nx, -ny
        n = int(Ls * 3) + 1
        for i in range(n + 1):
            t = i / n
            cx, cy = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            w = w0 + (w1 - w0) * t
            k = -w
            while k <= w:
                px, py = int(round(cx + nx * k)), int(round(cy + ny * k))
                u = k / max(w, 0.5)
                v = 0.55 + 0.35 * (1 - abs(u)) - 0.2 * max(0, u)        # pale core, glassy edges
                if (px * 5 + py * 7) % 6 == 0:
                    v -= 0.22                                        # spicule fleck
                buf[(px, py)] = -9
                img.put(px, py, qq(r, v))
                k += 0.5
    zb = {}
    balls = []
    for (tx, ty, k) in tips:                                          # polyp bunches
        n = int(2 + 3 * k * size)
        for _ in range(n):
            a = rnd.uniform(0, 2 * math.pi)
            d = rnd.uniform(0, 1.6 * k * size)
            balls.append((tx + math.cos(a) * d, ty + math.sin(a) * d * 0.8, rnd.uniform(0, 3),
                          rnd.uniform(0.9, 1.5) * size))
    for (bx, by, bz, br) in balls:
        for y in range(int(by - br - 1), int(by + br + 2)):
            for x in range(int(bx - br - 1), int(bx + br + 2)):
                dx, dy = (x + 0.5 - bx) / br, (y + 0.5 - by) / br
                q = 1 - dx * dx - dy * dy
                if q <= 0 or (x, y) in buf and buf[(x, y)] == 9:
                    continue
                nz = math.sqrt(q)
                z = bz + nz * br
                if z > zb.get((x, y), -99):
                    zb[(x, y)] = z
                    d = max(0.0, dx * L[0] + dy * L[1] + nz * L[2])
                    img.put(x, y, qq(acc, 0.22 + 0.78 * d))
                    if d > 0.85 and (x + y) % 3 == 0:
                        img.put(x, y, qq(r, 1.0))                     # tiny white polyp tentacles


def softtree(r, b, seed, acc=None, hang=False):
    rnd = random.Random(seed)
    acc = acc or r
    H = b * 8
    img = Img(int(H * 1.3) + 12, H + 4)
    base = img.h - 2 if not hang else 1
    segs, tips = [], []
    life = {1: 3, 2: 6, 3: 10, 4: 14}[b]
    stems = 1 if b < 3 else 2
    for i in range(stems):
        x = img.w / 2 + (i - (stems - 1) / 2) * 4
        _grow(segs, tips, rnd, x, base, (i - (stems - 1) / 2) * 0.5, {1: 0.8, 2: 1.1, 3: 1.4, 4: 1.7}[b],
              life, 0, grav=1 if hang else -1, step=2.2 if not hang else 2.0)
    _draw(img, r, acc, segs, tips, rnd, {1: 1.0, 2: 1.05, 3: 1.15, 4: 1.25}[b], {})
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def wall_softtree(r, b, seed, acc=None):
    rnd = random.Random(seed)
    acc = acc or r
    R = b * 8
    H = b * 8 + 2
    img = Img(int(R * 1.6) + 20, H + int(R * 0.7) + 6)
    wall_x = img.w - 6
    for y in range(img.h):
        for x in range(wall_x, img.w):
            n = math.sin(x * 0.9 + y * 0.4) + math.sin(x * 0.3 - y * 0.7)
            img.put(x, y, _q(ROCK, 0.3 + 0.12 * n, x, y))
    buf = {(x, y): 9 for x in range(wall_x, img.w) for y in range(img.h)}
    segs, tips = [], []
    for i in range(max(1, b - 1)):
        y = img.h - 4 - i * 9
        _grow(segs, tips, rnd, wall_x, y, -1.35, 1.2 + 0.2 * b, max(2, int(R * WK / 2.0 * (1.0 if i == 0 else 0.8))), 0)
    _draw(img, r, acc, segs, tips, rnd, 0.85 + 0.1 * b, buf)
    cv = img.canvas()
    return shade.outline(cv, darken=2).trim()


def build():
    os.makedirs(OUT, exist_ok=True)
    S = 5
    vs = variants("softtree")
    rows = [("x2 close", [_x2(softtree(vs[0][1], 3, 4, vs[0][2])), _x2(softtree(vs[0][1], 2, 8, vs[0][2], hang=True))])]
    for name, r, acc in vs:
        rows.append((name, [softtree(r, bb, 61 + bb * 7 + len(name), acc) for bb in (1, 2, 3, 4)]
                     + [wall_softtree(r, wb, 5 + len(name) + wb, acc) for wb in (1, 2, 3)]))
        rows.append(("   ceiling", [softtree(r, bb, 71 + bb * 5 + len(name), acc, hang=True) for bb in (1, 2, 3)]))
    w = max(sum(c.w * S + 30 for c in cs) for _, cs in rows) + 120
    hh = max(c.h for _, cs in rows for c in cs) * S + 24
    im = Image.new("RGB", (w, hh * len(rows) + 60), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((12, 12), "Soft tree: floor 1 / 2 / 3 / 4 (rare), wall 1 / 2 / 3, ceiling 1 / 2 / 3, 7 colours. Grid = 1 block.",
           fill=(235, 240, 250), font=preview._font(18))
    glow = False
    for j, (name, cs) in enumerate(rows):
        y0 = 50 + j * hh
        base = y0 + hh - 12
        if name.strip() != "ceiling":
            glow = "[GLOWS" in name
        for k in range(6):
            d.line([(110, base - k * 8 * S), (w - 10, base - k * 8 * S)], fill=(30, 60, 96))
        d.text((6, base - 30), name, fill=(240, 220, 160), font=preview._font(11))
        x = 120
        for c in cs:
            g = c.image(S)
            if glow:
                g = glow_preview(g)
            yy = y0 + 4 if name.strip() == "ceiling" else base - g.height
            im.paste(g, (x, yy), g)
            x += g.width + 30
    p = os.path.abspath(os.path.join(OUT, "coral_softtree.png"))
    im.save(p)
    print(p)
    return {}
