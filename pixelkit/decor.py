"""Procedural reef decor at Terraria density (8px blocks).
Every generator: (ramp, seed, ...) -> trimmed, shaded, outlined Canvas.
Glowing parts are marked in the emissive channel (exported as *_glow.png)."""
import math
import random

from .canvas import Canvas
from . import shade
from .rig import capsule


def _mid(r):
    return len(r) // 2


def _finish(cv, outline=True, light=True, darken=3):
    if light:
        shade.light(cv, (-1, -1), hi=1, lo=1)
    if outline:
        cv = shade.outline(cv, darken=darken)
    return cv.trim()


def branch_coral(rmp, seed, size=1.0, glow=False, flat=None):
    """Staghorn-style branching coral. flat=colour -> single-colour silhouette."""
    rnd = random.Random(seed)
    cv = Canvas(64, 64)
    b = _mid(rmp)
    tips = []

    def br(x, y, ang, L, r, d):
        x2, y2 = x + math.cos(ang) * L, y + math.sin(ang) * L
        capsule(cv, (x, y), (x2, y2), r, flat or rmp[b])
        if d == 0:
            tips.append((x2, y2))
            return
        n = rnd.choice([2, 2, 3])
        for i in range(n):
            spread = (i - (n - 1) / 2) * rnd.uniform(0.75, 1.05)
            br(x2, y2, ang + spread + rnd.uniform(-0.15, 0.15),
               L * rnd.uniform(0.75, 0.95), 0.55, d - 1)

    depth = 3 if size >= 1.1 else 2
    br(32, 63, -math.pi / 2 + rnd.uniform(-0.2, 0.2), 4 + 3 * size, 0.8, depth)
    if flat:
        return cv.trim()
    shade.light(cv, (-1, -1), hi=1, lo=1)
    for x, y in tips:
        cv.set(round(x), round(y), rmp[-1], 1.0 if glow else 0.0)
    return shade.outline(cv, darken=3).trim()


def fan_coral(rmp, seed, R=7):
    rnd = random.Random(seed)
    cv = Canvas(2 * R + 4, R + 5)
    b = _mid(rmp)
    cx, by = R + 2, R + 2
    for y in range(cv.h):
        for x in range(cv.w):
            dx, dy = x - cx, by - y
            d = math.hypot(dx, dy * 1.1)
            if dy < 0 or d > R:
                continue
            ang = math.atan2(dy, dx)
            radial = abs(((ang * 5 / math.pi + rnd.random() * 0.05) % 1) - 0.5) < 0.2
            ring = abs((d % 2.6) - 1.3) < 0.45
            if d > R - 1:
                cv.set(x, y, rmp[b + 1])
            elif radial or ring or d < 1.5:
                cv.set(x, y, rmp[b])
    cv.rect(cx, by, cx, by + 2, rmp[b - 1])      # stem
    return _finish(cv)


def brain_coral(rmp, seed, w=9, h=5):
    rnd = random.Random(seed)
    cv = Canvas(w + 2, h + 2)
    b = _mid(rmp)
    ph = rnd.uniform(0, 6)
    for y in range(cv.h):
        for x in range(cv.w):
            dx, dy = (x - (w + 1) / 2) / (w / 2), (cv.h - 1 - y) / h
            if dx * dx + dy * dy <= 1:
                groove = math.sin(x * 1.4 + math.sin(y * 1.9 + ph) * 2) > 0.55
                cv.set(x, y, rmp[b - 1] if groove else rmp[b])
    return _finish(cv)


def tube_coral(rmp, seed, n=3, glow_rmp=None):
    rnd = random.Random(seed)
    cv = Canvas(4 * n + 2, 14)
    b = _mid(rmp)
    x = 1
    for i in range(n):
        hgt = rnd.randint(4, 10)
        top = 13 - hgt
        cv.rect(x, top, x + 1, 13, rmp[b])
        cv.rect(x, top + 1, x, 13, rmp[b + 1])
        cv.set(x, top, rmp[b + 2] if len(rmp) > b + 2 else rmp[-1])
        if glow_rmp:
            cv.set(x + 1, top, glow_rmp[-1], 1.0)
        else:
            cv.set(x + 1, top, rmp[0])
        x += 3
    return _finish(cv, light=False)


def kelp(rmp, seed, h=28, bladder=None):
    rnd = random.Random(seed)
    cv = Canvas(13, h + 2)
    b = _mid(rmp)
    ph = rnd.uniform(0, 6)
    pts = []
    for y in range(h, -1, -1):
        x = 6 + math.sin(y * 0.18 + ph) * 1.6
        pts.append((x, y + 1))
    for p, q in zip(pts, pts[1:]):
        capsule(cv, p, q, 0.5, rmp[b - 1])
    side = 1
    for i in range(3, len(pts) - 1, 4):
        x, y = pts[i]
        L = rnd.randint(3, 4)
        capsule(cv, (x, y), (x + side * L, y - 2), 0.7, rmp[b + 1] if side > 0 else rmp[b])
        if bladder and rnd.random() < 0.5:
            cv.set(round(x), round(y), bladder[_mid(bladder) + 1])
        side = -side
    return _finish(cv, darken=2)


def seagrass(rmp, seed, n=5):
    rnd = random.Random(seed)
    cv = Canvas(16, 10)
    b = _mid(rmp)
    for i in range(n):
        x0 = 6 + (i - n // 2) * 2
        hgt = rnd.randint(3, 8)
        lean = rnd.uniform(-1.2, 1.2)
        for t in range(hgt):
            x = round(x0 + lean * (t / hgt) ** 2 * 2)
            cv.set(x, 9 - t, rmp[b + 1] if t > hgt - 2 else rmp[b if i % 2 else b - 1])
    return _finish(cv, light=False, darken=2)


def anemone(rmp, seed, stalk=None, glow=False):
    rnd = random.Random(seed)
    cv = Canvas(16, 12)
    b = _mid(rmp)
    sr = stalk or rmp
    cv.rect(6, 8, 9, 11, sr[_mid(sr)])
    cv.rect(6, 8, 6, 11, sr[_mid(sr) + 1])
    n = rnd.randint(5, 7)
    for i in range(n):
        a = math.pi + (i + 0.5) / n * math.pi + rnd.uniform(-0.15, 0.15)
        L = rnd.uniform(3.0, 4.5)
        x0, y0 = 7.5 + math.cos(a) * 1.5, 8
        x1, y1 = x0 + math.cos(a) * L, y0 + math.sin(a) * L
        capsule(cv, (x0, y0), (x1, y1), 0.5, rmp[b])
        cv.set(round(x1), round(y1), rmp[-1], 1.0 if glow else 0.0)
    return _finish(cv, light=False)


def from_ascii(art, mapping):
    cv = Canvas.from_ascii(art, mapping)
    return _finish(cv, light=False, darken=2)


def rock(rmp, seed, w=7, h=4):
    rnd = random.Random(seed)
    cv = Canvas(w + 2, h + 2)
    b = _mid(rmp)
    for y in range(cv.h):
        for x in range(cv.w):
            dx, dy = (x - (w + 1) / 2) / (w / 2), (cv.h - 1 - y) / h
            if dx * dx + dy * dy <= 1 + rnd.uniform(-0.15, 0.1):
                cv.set(x, y, rmp[b])
    return _finish(cv)


# ---------------------------------------------------------------- complex coral
def tree_coral(rmp, seed, size=2.0, glow_rmp=None, polyp=0.18):
    """Large multi-tile branching coral: thick tapering trunk, 4 levels of branches,
    polyp dots along limbs, optional glowing tips."""
    rnd = random.Random(seed)
    cv = Canvas(128, 128)
    b = _mid(rmp)
    tips, limbs = [], []

    def br(x, y, ang, L, r, d):
        x2, y2 = x + math.cos(ang) * L, y + math.sin(ang) * L
        capsule(cv, (x, y), (x2, y2), r, rmp[b])
        limbs.append((x, y, x2, y2, r))
        if d == 0:
            tips.append((x2, y2))
            return
        n = rnd.choice([2, 2, 3])
        for i in range(n):
            spread = (i - (n - 1) / 2) * rnd.uniform(0.55, 0.85)
            br(x2, y2, ang + spread + rnd.uniform(-0.2, 0.2) - 0.08 * math.sin(ang * 3),
               L * rnd.uniform(0.68, 0.86), max(0.5, r * 0.68), d - 1)

    br(64, 127, -math.pi / 2 + rnd.uniform(-0.15, 0.15), 6 * size, 0.85 + 0.45 * size, 4)
    shade.light(cv, (-1, -1), hi=1, lo=1)
    for (x0, y0, x1, y1, r) in limbs:            # polyp texture
        for t in (0.3, 0.7):
            if rnd.random() < polyp * 3:
                x, y = round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t)
                if cv.get(x, y)[3]:
                    cv.set(x, y, rmp[b - 1])
    for x, y in tips:
        if glow_rmp:
            cv.set(round(x), round(y), glow_rmp[-1], 1.0)
            if rnd.random() < 0.5:
                cv.set(round(x), round(y) + 1, glow_rmp[-2], 0.6)
        else:
            cv.set(round(x), round(y), rmp[-1])
    return shade.outline(cv, darken=3).trim()


def table_coral(rmp, seed, plates=3, w=18):
    """Stacked plate/table coral on a short trunk."""
    rnd = random.Random(seed)
    cv = Canvas(w + 8, 6 * plates + 10)
    b = _mid(rmp)
    cx = cv.w // 2
    base = cv.h - 1
    cv.rect(cx - 1, base - 6 * plates, cx, base, rmp[b - 1])
    for i in range(plates):
        pw = w - i * rnd.randint(3, 5)
        py = base - 4 - i * 6
        ox = rnd.randint(-2, 2)
        for x in range(cx - pw // 2 + ox, cx + pw // 2 + ox + 1):
            cv.set(x, py, rmp[b + 1])                     # lit top surface
            cv.set(x, py + 1, rmp[b])
            cv.set(x, py + 2, rmp[b - 1] if (x + i) % 3 else rmp[b - 2])   # underside ridges
        cv.set(cx - pw // 2 + ox, py, rmp[b + 2] if len(rmp) > b + 2 else rmp[-1])
    return _finish(cv, light=False)


def pillar_coral(rmp, seed, n=5, glow_rmp=None):
    """Cluster of upright fingers with polyp texture and rounded tips."""
    rnd = random.Random(seed)
    cv = Canvas(4 * n + 4, 30)
    b = _mid(rmp)
    for i in range(n):
        x = 2 + i * 4 + rnd.randint(-1, 0)
        h = rnd.randint(8, 26)
        top = 29 - h
        cv.rect(x, top + 1, x + 2, 29, rmp[b])
        cv.set(x + 1, top, rmp[b])
        for y in range(top + 1, 30):
            cv.set(x, y, rmp[b + 1])
            if (y + i) % 3 == 0:
                cv.set(x + 1, y, rmp[b - 1])              # polyps
        if glow_rmp and rnd.random() < 0.6:
            cv.set(x + 1, top, glow_rmp[-1], 1.0)
    return _finish(cv, light=False)


def sea_whip(rmp, seed, n=4, h=24, glow_rmp=None):
    """Thin, tall, whippy strands (sway strongly)."""
    rnd = random.Random(seed)
    cv = Canvas(20, h + 2)
    b = _mid(rmp)
    for i in range(n):
        x0 = 10 + (i - n // 2) * 2
        hh = rnd.randint(h // 2, h)
        lean = rnd.uniform(-3, 3)
        ph = rnd.uniform(0, 6)
        for t in range(hh):
            f = t / hh
            x = round(x0 + lean * f * f + math.sin(t * 0.4 + ph) * 0.8 * f)
            cv.set(x, h + 1 - t, rmp[b + 1] if t % 4 == 0 else rmp[b])
        if glow_rmp:
            cv.set(round(x0 + lean), h + 2 - hh, glow_rmp[-1], 1.0)
    return _finish(cv, light=False, darken=2)


def bubble_coral(rmp, seed, n=6, glow=False):
    """Cluster of round bubbles with specular highlights."""
    rnd = random.Random(seed)
    cv = Canvas(18, 12)
    b = _mid(rmp)
    for i in range(n):
        x, y, r = rnd.uniform(4, 13), rnd.uniform(4, 9), rnd.uniform(1.6, 2.6)
        cv.ellipse(x, y, r, r, rmp[b], emit=0.45 if glow else 0.0)
        cv.set(round(x - r / 2), round(y - r / 2), rmp[-1], 1.0 if glow else 0.0)
    return _finish(cv)


def barrel_sponge(rmp, seed, w=8, h=11):
    rnd = random.Random(seed)
    cv = Canvas(w + 2, h + 2)
    b = _mid(rmp)
    for y in range(1, h + 1):
        bulge = 1 if 3 < y < h - 2 else 0
        for x in range(1 - bulge + 1, w + bulge):
            cv.set(x, y, rmp[b - 1] if (x + y // 3) % 3 == 0 else rmp[b])
    cv.rect(3, 1, w - 2, 2, rmp[0])                        # dark opening
    return _finish(cv)


def glow_polyps(rmp, seed, n=5):
    """Tiny bioluminescent polyp clump: mostly glow."""
    rnd = random.Random(seed)
    cv = Canvas(10, 7)
    b = _mid(rmp)
    for i in range(n):
        x, y = rnd.randint(1, 8), rnd.randint(2, 5)
        cv.rect(x, y, x, 6, rmp[b - 1])
        cv.set(x, y, rmp[-1], 1.0)
        if rnd.random() < 0.4:
            cv.set(x, y - 1, rmp[-2], 0.7)
    return _finish(cv, light=False, darken=2)


# ---------------------------------------------------------------- giant kelp parts
KELP_SEG_W, KELP_SEG_H = 11, 8


def kelp_segment(rmp, leaf, variant, bladder=None):
    """One 11x8 segment of a giant kelp stalk; stacked + rotated in-engine."""
    cv = Canvas(KELP_SEG_W, KELP_SEG_H)
    b, lb = _mid(rmp), _mid(leaf)
    cx = KELP_SEG_W // 2
    cv.rect(cx, 0, cx, KELP_SEG_H - 1, rmp[b])
    if variant in (0, 2):
        for i in range(4):
            cv.set(cx - 1 - i, 5 - i // 2 - i, leaf[lb + (1 if i < 2 else 0)])
            cv.set(cx - 1 - i, 6 - i // 2 - i, leaf[lb - 1])
    if variant in (1, 2):
        for i in range(4):
            cv.set(cx + 1 + i, 3 - i // 2 - i + 2, leaf[lb + (1 if i < 2 else 0)])
            cv.set(cx + 1 + i, 4 - i // 2 - i + 2, leaf[lb - 1])
    if bladder and variant != 3:
        cv.set(cx, 6, bladder[_mid(bladder) + 1])
    return _finish(cv, light=False, darken=2)


def kelp_top(rmp, leaf):
    cv = Canvas(KELP_SEG_W, 10)
    b, lb = _mid(rmp), _mid(leaf)
    cx = KELP_SEG_W // 2
    cv.rect(cx, 4, cx, 9, rmp[b])
    for i, (dx, dy) in enumerate(((-1, 3), (1, 2), (-2, 1), (2, 0), (0, 0), (-3, 0), (3, 1))):
        cv.set(cx + dx, dy + 1, leaf[lb + (1 if i % 2 else 0)])
    return _finish(cv, light=False, darken=2)


def kelp_base(rmp):
    cv = Canvas(KELP_SEG_W, 5)
    b = _mid(rmp)
    cx = KELP_SEG_W // 2
    for i, x in enumerate(range(cx - 3, cx + 4)):
        cv.rect(x, 4 - (1 if abs(x - cx) < 2 else 0) - (1 if x == cx else 0), x, 4, rmp[b - (i % 2)])
    cv.rect(cx, 0, cx, 4, rmp[b])
    return _finish(cv, light=False, darken=2)


def bubble(r):
    """Ring bubble with highlight (fx sprite)."""
    cv = Canvas(2 * r + 1, 2 * r + 1)
    cv.ellipse(r, r, r, r, (190, 235, 255, 200), fill=False)
    cv.set(r - 1, r - 1, (255, 255, 255, 255))
    return cv
