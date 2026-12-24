"""Coral redo: REVIEW ONLY (nothing is exported to the game yet).

20 real coral types, each in 3 sizes (most 1/2/3 blocks tall; the giant sea fan, soft tree coral
and sea whip reach 4) and 7 colours (black coral, fire coral and the elephant-ear shelf keep their
own natural tones). Writes labelled sheets to art/out/decor/:
  coral_types.png    every type at its 3 sizes, one colour each
  coral_colours.png  the 7 colour ramps on a few types
  coral_scene.png    a mock reef: back layer (dim, blue), dense main layer, a few front pieces,
                     a wall with stacked shelves, plates in tiers
Painters: fn(rmp, blocks, seed) -> trimmed, shaded, outlined Canvas whose height is about
blocks * 8 px, base on the bottom row.
"""
import math
import os
import random

from PIL import Image, ImageDraw

from pixelkit import Canvas, ramp, shade, preview
from pixelkit.rig import capsule

EXPORT = {}
REVIEW = []
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out", "decor")

## 7 colour ramps: 0 darkest .. 5 lightest
COLS = {
    "pink": ramp("cr_pink", "#ff5c9a", dark=3, light=2),
    "orange": ramp("cr_orange", "#ff8a3a", dark=3, light=2),
    "purple": ramp("cr_purple", "#a160f0", dark=3, light=2),
    "yellow": ramp("cr_yellow", "#f4cc3c", dark=3, light=2),
    "teal": ramp("cr_teal", "#26c8b4", dark=3, light=2),
    "red": ramp("cr_red", "#ee3a4c", dark=3, light=2),
    "blue": ramp("cr_blue", "#4a8cff", dark=3, light=2),
}
BLACK = ramp("cr_black", "#3a3036", dark=3, light=2)
FIRE = ramp("cr_fire", "#d8b040", dark=3, light=2)
EARTH = ramp("cr_earth", "#b88a5a", dark=3, light=2)
CREAM = ramp("cr_cream", "#e8dcc0", dark=3, light=2)
SAND = ramp("cr_sand", "#e8cc8a", dark=3, light=2)
ROCK = ramp("cr_rock", "#4a6688", dark=3, light=2)
WATER = (18, 52, 96)


def _new(w, h):
    return Canvas(int(w), int(h))


def _fin(cv, light=True):
    if light:
        shade.light(cv, (-1, -1), hi=1, lo=1)
    return shade.outline(cv, darken=3).trim()


def _ell(cv, cx, cy, rx, ry, c, top_only=False):
    for y in range(int(cy - ry - 1), int(cy + ry + 2)):
        for x in range(int(cx - rx - 1), int(cx + rx + 2)):
            dx, dy = (x + 0.5 - cx) / max(rx, 0.1), (y + 0.5 - cy) / max(ry, 0.1)
            if dx * dx + dy * dy <= 1.0 and (not top_only or y + 0.5 <= cy):
                cv.set(x, y, c)


def _px(cv, x, y, c):
    if cv.get(int(x), int(y))[3]:
        cv.set(int(x), int(y), c)


# ------------------------------------------------------------------ hard corals
def staghorn(r, b, seed):
    """Acropora: antler branches forking upward, pale tips; big ones become thickets."""
    rnd = random.Random(seed)
    H = b * 8
    cv = _new(H * 1.6 + 6, H + 2)
    tips = []

    def br(x, y, a, L, w, d):
        x2, y2 = x + math.cos(a) * L, y + math.sin(a) * L
        capsule(cv, (x, y), (x2, y2), w, r[2])
        if d == 0:
            tips.append((x2, y2))
            return
        for s in (-1, 1):
            if rnd.random() < 0.9:
                br(x2, y2, a + s * rnd.uniform(0.35, 0.65), L * rnd.uniform(0.7, 0.9), max(0.5, w * 0.8), d - 1)
    n = 1 if b == 1 else b
    for i in range(n):
        x0 = cv.w / 2 + (i - (n - 1) / 2) * H * 0.35 + rnd.uniform(-1, 1)
        br(x0, cv.h - 1, -math.pi / 2 + rnd.uniform(-0.35, 0.35), H * 0.3, 0.9 if b > 1 else 0.6, 1 + min(b, 3))
    shade.light(cv, (-1, -1), hi=1, lo=1)
    for x, y in tips:
        _px(cv, x, y, r[5])
    return shade.outline(cv, darken=3).trim()


def cauliflower(r, b, seed):
    """Pocillopora: a rounded bush of warty knobs."""
    rnd = random.Random(seed)
    H = b * 8
    W = H * 1.3 + 2
    cv = _new(W + 4, H + 2)
    cx, base = cv.w / 2, cv.h - 1
    for _ in range(int(10 * b * b)):
        a = rnd.uniform(math.pi, 2 * math.pi)
        d = math.sqrt(rnd.random())
        x = cx + math.cos(a) * d * W / 2
        y = base + math.sin(a) * d * (H - 2)
        _ell(cv, x, y, rnd.uniform(1.2, 2.2), rnd.uniform(1.2, 2.0), r[rnd.randint(2, 3)])
    shade.light(cv, (-1, -1), hi=1, lo=1)
    for _ in range(int(8 * b * b)):
        x, y = rnd.randint(0, cv.w - 1), rnd.randint(0, cv.h - 1)
        _px(cv, x, y, r[5] if rnd.random() < 0.6 else r[1])
    return shade.outline(cv, darken=3).trim()


def brain(r, b, seed):
    """Platygyra / Favia: a dome folded into winding ridges and grooves."""
    rnd = random.Random(seed)
    H = b * 6 + 2
    W = H * 1.8
    cv = _new(W + 2, H + 1)
    _ell(cv, cv.w / 2, cv.h, W / 2, H, r[3], top_only=True)
    ph, fr = rnd.uniform(0, 6), rnd.uniform(0.9, 1.2)
    for y in range(cv.h):
        for x in range(cv.w):
            if cv.get(x, y)[3]:
                v = math.sin(x * fr + math.sin(y * 0.9 + ph) * 2.2 + y * 0.8)
                if v > 0.55:
                    cv.set(x, y, r[1])
                elif v < -0.6:
                    cv.set(x, y, r[4])
    return _fin(cv)


def boulder(r, b, seed):
    """Porites: big smooth lumpy coral head with fine pores."""
    rnd = random.Random(seed)
    H = b * 7 + 1
    W = H * 1.7
    cv = _new(W + 4, H + 1)
    for i in range(2 + b):
        x = cv.w / 2 + rnd.uniform(-W * 0.3, W * 0.3)
        rx = rnd.uniform(W * 0.25, W * 0.42)
        ry = rnd.uniform(H * 0.6, H)
        _ell(cv, x, cv.h, rx, ry, r[2], top_only=True)
    shade.light(cv, (-1, -1), hi=1, lo=1, depth=2)
    for y in range(cv.h):
        for x in range(cv.w):
            if cv.get(x, y)[3] and (x * 3 + y * 5) % 7 == 0:
                cv.set(x, y, r[1])
    return shade.outline(cv, darken=3).trim()


def plate(r, b, seed):
    """Table Acropora: flat ridged dishes on short stalks with a bright rim; stacks in tiers."""
    rnd = random.Random(seed)
    H = b * 8
    W = 8 + b * 7
    cv = _new(W + 8, H + 2)
    tiers = 1 if b == 1 else b
    cx = cv.w / 2
    capsule(cv, (cx, cv.h - 1), (cx + rnd.uniform(-1, 1), cv.h - H * 0.5), 1.0, r[1])
    for t in range(tiers):
        y = cv.h - 1 - (H - 3) * (t + 1) / tiers
        w = (W / 2) * (1.0 - t * 0.18) + rnd.uniform(-1, 1)
        x = cx + rnd.uniform(-2, 2) * t
        capsule(cv, (x, y + 2), (x, y + (H - 3) / tiers), 0.8, r[1])
        _ell(cv, x, y, w, 2.2, r[2])
        for k in range(-int(w), int(w) + 1, 2):                      # radial ridges
            _px(cv, x + k, y, r[3])
        for xx in range(int(x - w), int(x + w) + 1):                 # rim (top) + shadow (under)
            for yy in range(int(y - 3), int(y + 3)):
                if cv.get(xx, yy)[3] and not cv.get(xx, yy - 1)[3]:
                    cv.set(xx, yy, r[5])
                    break
            for yy in range(int(y + 3), int(y - 3), -1):
                if cv.get(xx, yy)[3]:
                    cv.set(xx, yy, r[0])
                    break
    return shade.outline(cv, darken=3).trim()


def shelf(r, b, seed):
    """Elephant-ear shelves: wide ribbed caps on a fleshy stalk, stepping up one above another."""
    rnd = random.Random(seed)
    r = EARTH
    H = b * 8
    cv = _new(12 + b * 9, H + 2)
    cx = cv.w / 2
    n = b + 1
    tops = []
    for i in range(n):
        y = cv.h - 1 - (H - 3) * (i + 1) / n
        x = cx + (rnd.uniform(-1, 1) * b * 2 if i else 0) + (2 if i % 2 else -2) * (b > 1)
        tops.append((x, y))
    prev = (cx, cv.h - 1)
    for x, y in tops:                                                # stalk joining every cap
        capsule(cv, prev, (x, y + 1), 1.0, r[1])
        prev = (x, y + 1)
    for i, (x, y) in enumerate(reversed(tops)):                      # caps, lowest drawn last (in front)
        w = (4 + b * 2.5) * (0.75 + 0.25 * (i + 1) / n) + rnd.uniform(-1, 1)
        for xx in range(int(x - w), int(x + w) + 1):
            dx = (xx + 0.5 - x) / w
            if abs(dx) > 1:
                continue
            top = y - math.sqrt(1 - dx * dx) * 2.6
            bot = y + 1.2 + abs(dx) * 1.2
            for yy in range(int(top), int(bot) + 1):
                cv.set(xx, yy, r[3] if (xx - int(x)) % 2 else r[2])  # radial ribs
            cv.set(xx, int(top), r[5])
            cv.set(xx, int(bot), r[0])
    return shade.outline(cv, darken=3).trim()

def lettuce(r, b, seed):
    """Lettuce / cabbage coral: ruffled lobes folded over each other, bright wavy rims."""
    rnd = random.Random(seed)
    H = b * 7 + 2
    W = H * 1.7
    cv = _new(W + 4, H + 2)
    lobes = []
    for i in range(2 + b * 3):
        lw = rnd.uniform(3, 3 + b * 2.2)
        lobes.append((rnd.uniform(lw, cv.w - lw), rnd.uniform(cv.h - 1 - H * 0.55, cv.h - 1), lw, rnd.uniform(lw * 0.7, lw * 1.1)))
    lobes.sort(key=lambda l: l[1])                                   # back (higher) first
    for cx, by, lw, lh in lobes:
        ph = rnd.uniform(0, 6)
        for x in range(int(cx - lw - 1), int(cx + lw + 2)):
            dx = (x + 0.5 - cx) / lw
            if abs(dx) > 1:
                continue
            top = by - math.sqrt(1 - dx * dx) * lh + math.sin(dx * 6 + ph) * 0.9
            for y in range(int(top), int(by) + 1):
                cv.set(x, y, r[2])
            for y in range(int(top), int(by) + 1):                   # inner fold line
                if abs(y - (top + (by - top) * 0.45)) < 0.6:
                    cv.set(x, y, r[1])
            cv.set(x, int(top), r[5])
            cv.set(x, int(top) + 1, r[4])
    for x in range(cv.w):                                            # ground the base
        for y in range(cv.h - 2, cv.h):
            if cv.get(x, y - 1)[3]:
                cv.set(x, y, r[1])
    return shade.outline(cv, darken=3).trim()

def scroll(r, b, seed):
    """Turbinaria: upright curled vase sheets, the lip rolled outward."""
    rnd = random.Random(seed)
    H = b * 8
    cv = _new(H * 1.2 + 6, H + 2)
    n = 1 if b == 1 else 2
    for i in range(n):
        cx = cv.w / 2 + (i - (n - 1) / 2) * H * 0.45
        h = H * (1.0 - 0.25 * i)
        for y in range(int(h)):
            t = y / h
            w = 1.2 + t * t * H * 0.38
            yy = cv.h - 1 - y
            for x in range(int(cx - w), int(cx + w) + 1):
                inner = abs(x - cx) < w - 1.5 and t > 0.35
                cv.set(x, yy, r[1] if inner else r[3])
        top = cv.h - 1 - int(h)
        w = 1.2 + H * 0.38
        for x in range(int(cx - w - 1), int(cx + w) + 2):
            cv.set(x, top, r[5])
            cv.set(x, top + 1, r[4])
    shade.light(cv, (-1, -1), hi=0, lo=1)
    return shade.outline(cv, darken=3).trim()


def cup(r, b, seed):
    """Sun / cup coral (Tubastraea): clusters of tube cups with bright tentacle crowns."""
    rnd = random.Random(seed)
    H = b * 6 + 2
    cv = _new(H * 1.5 + 4, H + 3)
    for _ in range(3 + b * 3):
        x = rnd.uniform(2, cv.w - 3)
        h = rnd.uniform(H * 0.35, H)
        capsule(cv, (x, cv.h - 1), (x + rnd.uniform(-1.5, 1.5), cv.h - 1 - h), 1.2, r[2])
    shade.light(cv, (-1, -1), hi=1, lo=1)
    for x in range(cv.w):
        for y in range(cv.h):
            if cv.get(x, y)[3]:
                if not cv.get(x, y - 1)[3]:
                    cv.set(x, y, YEL[4])
                    cv.set(x, y - 1, YEL[5])
                break
    return shade.outline(cv, darken=3).trim()


# ------------------------------------------------------------------ soft corals / gorgonians
def soft_tree(r, b, seed):
    """Dendronephthya: translucent trunk, puffy speckled clusters at every tip."""
    rnd = random.Random(seed)
    H = b * 8
    cv = _new(H * 1.3 + 6, H + 2)
    tips = []

    def br(x, y, a, L, w, d):
        x2, y2 = x + math.cos(a) * L, y + math.sin(a) * L
        capsule(cv, (x, y), (x2, y2), w, CREAM[2])
        if d == 0:
            tips.append((x2, y2))
            return
        for s in (-1, 1):
            br(x2, y2, a + s * rnd.uniform(0.3, 0.7), L * 0.75, max(0.5, w * 0.7), d - 1)
    br(cv.w / 2, cv.h - 1, -math.pi / 2, H * 0.36, 1.4 if b > 1 else 0.9, min(b + 1, 4))
    for x, y in tips:
        _ell(cv, x, y - 1, 1.6 + b * 0.4, 1.4 + b * 0.3, r[3])
    shade.light(cv, (-1, -1), hi=1, lo=1)
    for _ in range(int(14 * b * b)):
        x, y = rnd.randint(0, cv.w - 1), rnd.randint(0, cv.h - 1)
        p = cv.get(x, y)
        if p[3] and p[:3] != tuple(CREAM[2][:3]):
            cv.set(x, y, r[5] if rnd.random() < 0.6 else CREAM[3])
    return shade.outline(cv, darken=3).trim()


def _fan_cost(p, j, root):
    """Link cost: short, and lying on the way back toward the trunk (radiating veins)."""
    d = math.hypot(p[0] - j[0], p[1] - j[1])
    rp = math.hypot(p[0] - root[0], p[1] - root[1])
    rj = math.hypot(j[0] - root[0], j[1] - root[1])
    if rj >= rp:
        return 1e9
    vx, vy = (root[0] - p[0]) / max(rp, 1e-3), (root[1] - p[1]) / max(rp, 1e-3)
    off = abs((j[0] - p[0]) * vy - (j[1] - p[1]) * vx)           # sideways from the line to the root
    return d + off * 1.8


def sea_fan(r, b, seed):
    """Giant gorgonian sea fan: a thick trunk opening into a wide, open lattice. Points scattered over
    the fan each link to the nearest point already joined nearer the trunk (open mesh with holes)."""
    rnd = random.Random(seed)
    H = b * 8
    W = H * 1.5
    cv = _new(W + 6, H + 2)
    cx, by = cv.w / 2, cv.h - 1
    trunk = H * 0.2
    root = (cx, by - trunk)
    pts = []
    while len(pts) < int(W * H / 6):
        x, y = rnd.uniform(1, cv.w - 2), rnd.uniform(1, by - trunk)
        dx, dy = (x - cx) / (W / 2), (root[1] - y) / (H - trunk)
        if dx * dx + dy * dy <= 1.0 and dy > 0.05:
            pts.append((x, y))
    pts.sort(key=lambda p: math.hypot(p[0] - root[0], (p[1] - root[1]) * 1.3))
    joined = [root]
    depth = {root: 0}
    for p in pts:
        q = min(joined, key=lambda j: _fan_cost(p, j, root))
        joined.append(p)
        depth[p] = depth[q] + 1
        cv.line(round(q[0]), round(q[1]), round(p[0]), round(p[1]), r[2] if depth[q] < 2 else r[3])
    for p in joined[1:]:
        cv.set(round(p[0]), round(p[1]), r[4])
    for _ in range(int(W * b * 0.5)):                                # a few cross-links
        x, y = rnd.randint(1, cv.w - 3), rnd.randint(0, cv.h - 6)
        if cv.get(x, y)[3] and cv.get(x + 2, y)[3] and not cv.get(x + 1, y)[3]:
            cv.set(x + 1, y, r[4])
    for x in range(cv.w):                                            # bright outer tips
        for y in range(cv.h):
            if cv.get(x, y)[3]:
                cv.set(x, y, r[5])
                break
    trunk_cv = _new(cv.w, cv.h)                                      # outline only the trunk, twigs stay fine
    capsule(trunk_cv, (cx, by), root, 1.1 if b > 2 else 0.8, r[1])
    trunk_cv = shade.outline(trunk_cv, darken=3)
    out = _new(cv.w + 2, cv.h + 2)
    out.paste(trunk_cv, 0, 1)
    out.paste(cv, 1, 1)
    return out.trim()

def red_whip(r, b, seed):
    """Acabaria / Paramuricea: a sparse bush of thin zig-zag twigs."""
    rnd = random.Random(seed)
    H = b * 8
    cv = _new(H + 6, H + 2)

    def br(x, y, a, L, d):
        pts = [(x, y)]
        for k in range(3):
            x, y = x + math.cos(a + rnd.uniform(-0.4, 0.4)) * L / 3, y + math.sin(a) * L / 3
            pts.append((x, y))
        for p, q in zip(pts, pts[1:]):
            cv.line(round(p[0]), round(p[1]), round(q[0]), round(q[1]), r[3] if d else r[4])
        if d == 0:
            return
        for s in (-1, 1):
            br(x, y, a + s * rnd.uniform(0.35, 0.75), L * 0.7, d - 1)
    br(cv.w / 2, cv.h - 1, -math.pi / 2, H * 0.4, 1 + b)
    return shade.outline(cv, darken=3).trim()


def sea_whip(r, b, seed):
    """Junceella: tall thin single strands with a slight curve, lighter at the tips."""
    rnd = random.Random(seed)
    H = b * 8
    cv = _new(H * 0.6 + 6, H + 2)
    for i in range(2 + b):
        x0 = cv.w / 2 + rnd.uniform(-H * 0.2, H * 0.2)
        L = H * rnd.uniform(0.55, 1.0)
        bend = rnd.uniform(-0.25, 0.25)
        for k in range(int(L)):
            t = k / L
            x = x0 + bend * k * t
            cv.set(round(x), cv.h - 1 - k, r[2] if t < 0.4 else (r[3] if t < 0.85 else r[5]))
    return shade.outline(cv, darken=3).trim()


def black_coral(r, b, seed):
    """Antipathes: a dark wiry bush, every stem fringed with fine bristles (deep water)."""
    rnd = random.Random(seed)
    r = BLACK
    H = b * 8
    cv = _new(H * 1.1 + 6, H + 2)
    stems = []

    def stem(x, y, a, L, d):
        x2, y2 = x + math.cos(a) * L, y + math.sin(a) * L
        stems.append((x, y, x2, y2, a))
        if d > 0:
            for s in (-1, 1):
                stem(x2, y2, a + s * rnd.uniform(0.4, 0.7), L * 0.74, d - 1)
    stem(cv.w / 2, cv.h - 1, -math.pi / 2 + rnd.uniform(-0.1, 0.1), H * 0.36, b + 1)
    for x, y, x2, y2, a in stems:
        n = max(2, int(math.hypot(x2 - x, y2 - y)))
        for k in range(1, n, 2):                                         # bristles every other px
            px, py = x + (x2 - x) * k / n, y + (y2 - y) * k / n
            for s in (-1, 1):
                ba = a + s * 1.2
                cv.set(round(px + math.cos(ba) * 1.6), round(py + math.sin(ba) * 1.6), r[2])
    for x, y, x2, y2, a in stems:
        cv.line(round(x), round(y), round(x2), round(y2), r[3])
        cv.set(round(x2), round(y2), r[5])
    return cv.trim()

def fire_coral(r, b, seed):
    """Millepora: upright mustard blades, flaring and lobed at the top, crusted white tips."""
    rnd = random.Random(seed)
    r = FIRE
    H = b * 8
    cv = _new(H * 1.3 + 6, H + 2)
    blades = sorted([(rnd.uniform(2, cv.w - 3), H * rnd.uniform(0.5, 1.0), rnd.uniform(-0.25, 0.25)) for _ in range(1 + b * 2)],
                    key=lambda t: -t[1])
    for x0, h, lean in blades:
        for k in range(int(h)):
            t = k / h
            half = 0.8 + t * (1.4 + b * 0.6)                       # flares toward the top
            x = x0 + lean * k
            y = cv.h - 1 - k
            for xx in range(int(x - half), int(x + half) + 1):
                cv.set(xx, y, r[2] if (xx - int(x)) % 2 else r[3])
        crest = cv.h - 1 - int(h)
        half = 0.8 + 1.4 + b * 0.6
        for xx in range(int(x0 + lean * h - half), int(x0 + lean * h + half) + 1):
            bump = rnd.randint(0, 2)
            for yy in range(crest - bump, crest + 1):
                cv.set(xx, yy, r[3])
            cv.set(xx, crest - bump, (244, 240, 226))
    shade.light(cv, (-1, -1), hi=1, lo=1)
    return shade.outline(cv, darken=3).trim()

def toadstool(r, b, seed):
    """Sarcophyton leather coral: fleshy stalk, wide wavy cap with a fuzz of polyps."""
    rnd = random.Random(seed)
    r = CREAM if seed % 2 else r
    H = b * 7 + 2
    W = H * 1.6
    cv = _new(W + 4, H + 2)
    cx = cv.w / 2
    capsule(cv, (cx, cv.h - 1), (cx, cv.h - H * 0.55), 1.5 + b * 0.5, r[2])
    cy = cv.h - H * 0.6
    for x in range(cv.w):
        dx = (x + 0.5 - cx) / (W / 2)
        if abs(dx) <= 1:
            top = cy - math.sqrt(1 - dx * dx) * H * 0.4 + math.sin(dx * 7 + seed) * 1.0
            bot = cy + 1 + abs(dx) * 2
            for y in range(int(top), int(bot)):
                cv.set(x, y, r[3])
            _px(cv, x, int(top), r[5])
            _px(cv, x, int(bot) - 1, r[1])
    for _ in range(int(W * b)):
        x, y = rnd.randint(0, cv.w - 1), rnd.randint(0, int(cy))
        _px(cv, x, y, r[4])
    return shade.outline(cv, darken=3).trim()


def xenia(r, b, seed):
    """Pulsing xenia: pale stalks, each topped with a tuft of feathery arms."""
    rnd = random.Random(seed)
    H = b * 7 + 2
    cv = _new(H * 1.3 + 6, H + 3)
    for _ in range(2 + b * 2):
        x = rnd.uniform(3, cv.w - 4)
        h = rnd.uniform(H * 0.5, H)
        x2 = x + rnd.uniform(-1, 1)
        capsule(cv, (x, cv.h - 1), (x2, cv.h - 1 - h + 2), 0.7, CREAM[2])
        for k in range(7):
            a = -math.pi + k * math.pi / 6
            L = 2.2 + rnd.random()
            cv.line(round(x2), round(cv.h - 1 - h + 2), round(x2 + math.cos(a) * L),
                    round(cv.h - 1 - h + 2 + math.sin(a) * L), r[3])
            _px(cv, x2 + math.cos(a) * L, cv.h - 1 - h + 2 + math.sin(a) * L, r[5])
    return shade.outline(cv, darken=3).trim()


def goniopora(r, b, seed):
    """Flowerpot coral: a dome covered in long swaying polyp fuzz, bright polyp tips."""
    rnd = random.Random(seed)
    H = b * 6 + 3
    W = H * 1.5
    cv = _new(W + 6, H + 3)
    cx = cv.w / 2
    _ell(cv, cx, cv.h, W / 2 - 1, H * 0.6, r[1], top_only=True)
    for _ in range(int(W * 3)):
        a = rnd.uniform(math.pi * 1.05, math.pi * 1.95)
        sx = cx + math.cos(a) * (W / 2 - 1)
        sy = cv.h + math.sin(a) * H * 0.6
        L = rnd.uniform(2, 3.5)
        ex, ey = sx + math.cos(a) * L, sy + math.sin(a) * L
        cv.line(round(sx), round(sy), round(ex), round(ey), r[3])
        cv.set(round(ex), round(ey), r[5])
    return shade.outline(cv, darken=3).trim()


def galaxea(r, b, seed):
    """Galaxy coral: a mound packed with tiny starburst cups."""
    rnd = random.Random(seed)
    H = b * 6 + 2
    W = H * 1.6
    cv = _new(W + 4, H + 2)
    _ell(cv, cv.w / 2, cv.h, W / 2, H, r[1], top_only=True)
    for _ in range(int(W * H / 5)):
        x, y = rnd.randint(1, cv.w - 2), rnd.randint(1, cv.h - 1)
        if not cv.get(x, y)[3]:
            continue
        cv.set(x, y, r[5])
        for dx, dy in ((1, 0), (-1, 0), (0, -1), (0, 1)):
            if cv.get(x + dx, y + dy)[3]:
                cv.set(x + dx, y + dy, r[3])
    return shade.outline(cv, darken=3).trim()


def fungia(r, b, seed):
    """Mushroom coral: a loose ribbed disc lying on the sand."""
    rnd = random.Random(seed)
    W = 6 + b * 4
    H = 3 + b
    cv = _new(W + 2, H + 2)
    _ell(cv, cv.w / 2, cv.h - 1.5, W / 2, H / 2 + 0.5, r[2])
    cx = cv.w / 2
    for x in range(cv.w):
        if int(abs(x - cx)) % 2 == 0:
            for y in range(cv.h):
                _px(cv, x, y, r[3])
    _px(cv, cx, cv.h - 2 - H // 2, r[0])
    _px(cv, cx - 1, cv.h - 2 - H // 2, r[0])
    shade.light(cv, (-1, -1), hi=1, lo=1)
    return shade.outline(cv, darken=3).trim()


def anemone(r, b, seed):
    """Bubble-tip anemone: a ring of tentacles, each ending in a swollen bulb."""
    rnd = random.Random(seed)
    H = b * 6 + 2
    cv = _new(H * 1.6 + 6, H + 3)
    cx = cv.w / 2
    _ell(cv, cx, cv.h - 1, 2 + b, 2, r[1])
    for k in range(6 + b * 4):
        a = math.pi + (k + 0.5) / (6 + b * 4) * math.pi
        L = H * rnd.uniform(0.6, 1.0)
        sx, sy = cx + math.cos(a) * 2, cv.h - 2
        ex, ey = sx + math.cos(a) * L * 0.8, sy + math.sin(a) * L
        mx, my = (sx + ex) / 2 + rnd.uniform(-1, 1), (sy + ey) / 2
        cv.line(round(sx), round(sy), round(mx), round(my), r[3])
        cv.line(round(mx), round(my), round(ex), round(ey), r[3])
        _ell(cv, ex, ey, 1.1, 1.1, r[4])
        cv.set(round(ex), round(ey) - 1, r[5])
    return shade.outline(cv, darken=3).trim()


YEL = COLS["yellow"]

## name, painter, sizes in blocks (s, m, l), sheet colour, group, note
TYPES = [
    ("Staghorn", staghorn, (1, 2, 3), "blue", "Hard", "antler branches; thickets"),
    ("Cauliflower", cauliflower, (1, 2, 3), "pink", "Hard", "warty rounded bush"),
    ("Brain", brain, (1, 2, 3), "yellow", "Hard", "grooved dome"),
    ("Boulder", boulder, (1, 2, 3), "teal", "Hard", "big coral head, base layer"),
    ("Table plate", plate, (1, 2, 3), "orange", "Hard", "dishes in tiers, bright rim"),
    ("Elephant ear shelf", shelf, (1, 2, 3), "orange", "Hard", "caps stepping up a wall"),
    ("Lettuce", lettuce, (1, 2, 3), "teal", "Hard", "ruffled rosette sheets"),
    ("Scroll", scroll, (1, 2, 3), "yellow", "Hard", "curled vases"),
    ("Sun cup", cup, (1, 2, 3), "orange", "Hard", "tube cups, glowing crowns"),
    ("Soft tree", soft_tree, (1, 2, 4), "pink", "Soft", "translucent, puffy tips"),
    ("Giant sea fan", sea_fan, (2, 3, 4), "orange", "Soft", "wide lattice, tallest"),
    ("Red whip", red_whip, (1, 2, 3), "red", "Soft", "sparse zig-zag twigs"),
    ("Sea whip", sea_whip, (2, 3, 4), "yellow", "Soft", "tall swaying strands"),
    ("Leather toadstool", toadstool, (1, 2, 3), "teal", "Soft", "wavy cap on a stalk"),
    ("Pulsing xenia", xenia, (1, 2, 3), "purple", "Soft", "tufts open and close"),
    ("Flowerpot", goniopora, (1, 2, 3), "teal", "Hexa", "fuzzy polyp dome"),
    ("Galaxy", galaxea, (1, 2, 3), "teal", "Hexa", "starburst cups"),
    ("Bubble-tip anemone", anemone, (1, 2, 3), "red", "Hexa", "bulb tentacles"),
    ("Mushroom disc", fungia, (1, 2, 3), "purple", "Hexa", "loose ribbed disc"),
    ("Fire coral", fire_coral, (1, 2, 3), "yellow", "Hydro", "mustard blades, white tips"),
    ("Black coral", black_coral, (1, 2, 3), "red", "Deep", "dark wiry bottlebrush"),
]


def _img(cv, scale):
    return cv.image(scale)


def _font(n):
    return preview._font(n)


def types_sheet():
    S = 4
    cell_w, cell_h = 0, 0
    rows = []
    for i, (name, fn, sizes, col, grp, note) in enumerate(TYPES):
        cvs = [fn(COLS[col], bsz, 100 + i * 17 + k) for k, bsz in enumerate(sizes)]
        rows.append((name, sizes, grp, note, cvs))
        cell_w = max(cell_w, sum(c.w for c in cvs) * S + 3 * 24)
    cols = 3
    pane_w = max(cell_w, 300) + 20
    block = 8 * S
    pane_h = 4 * block + 60
    n_r = math.ceil(len(rows) / cols)
    im = Image.new("RGB", (cols * pane_w + 20, n_r * pane_h + 60), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((14, 12), "Coral redo: 21 types x 3 sizes (grid lines = 1 block, 8 px). Review only.", fill=(230, 236, 245), font=_font(18))
    for idx, (name, sizes, grp, note, cvs) in enumerate(rows):
        px = 10 + (idx % cols) * pane_w
        py = 50 + (idx // cols) * pane_h
        base = py + 30 + 4 * block
        d.text((px + 4, py + 4), f"{idx + 1}. {name}  [{grp}]  {sizes[0]}/{sizes[1]}/{sizes[2]} blocks - {note}", fill=(240, 220, 160), font=_font(13))
        for k in range(5):
            yy = base - k * block
            d.line([(px, yy), (px + pane_w - 20, yy)], fill=(30, 60, 96))
        x = px + 8
        for c in cvs:
            g = _img(c, S)
            im.paste(g, (x, base - g.height), g)
            x += g.width + 24
    return im


def colours_sheet():
    S = 4
    picks = ["Staghorn", "Table plate", "Lettuce", "Soft tree", "Brain", "Bubble-tip anemone", "Giant sea fan"]
    rows = []
    for name in picks:
        t = next(t for t in TYPES if t[0] == name)
        bsz = t[2][1]
        rows.append((name, [t[1](COLS[c], bsz, 300 + j) for j, c in enumerate(COLS)]))
    w = max(sum(c.w * S + 16 for c in r[1]) for r in rows) + 180
    h = sum(max(c.h for c in r[1]) * S + 20 for r in rows) + 70
    im = Image.new("RGB", (w, h), (16, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((14, 12), "7 colours: " + ", ".join(COLS) + "  (black coral, fire coral, elephant ear keep natural tones)",
           fill=(230, 236, 245), font=_font(16))
    y = 50
    for name, cvs in rows:
        rh = max(c.h for c in cvs) * S
        d.text((10, y + rh // 2 - 6), name, fill=(240, 220, 160), font=_font(13))
        x = 170
        for c in cvs:
            g = _img(c, S)
            im.paste(g, (x, y + rh - g.height), g)
            x += g.width + 16
        y += rh + 20
    return im


def _dim(cv, k=0.5):
    """Back-layer look: mixed toward the water colour."""
    out = cv.copy()
    for y in range(out.h):
        for x in range(out.w):
            p = out.get(x, y)
            if p[3]:
                out.set(x, y, (int(p[0] + (WATER[0] + 20 - p[0]) * k), int(p[1] + (WATER[1] + 30 - p[1]) * k),
                               int(p[2] + (WATER[2] + 40 - p[2]) * k), 255))
    return out


def scene():
    rnd = random.Random(7)
    W, H = 320, 150
    cv = Canvas(W, H)
    for y in range(H):                                     # water gradient
        t = y / H
        c = (int(WATER[0] + 20 * (1 - t)), int(WATER[1] + 40 * (1 - t)), int(WATER[2] + 50 * (1 - t)), 255)
        for x in range(W):
            cv.set(x, y, c)
    floor = H - 16
    wall_x = W - 56                                        # a reef wall on the right
    for x in range(wall_x, W):
        top = 30 + int(abs(math.sin(x * 0.2)) * 4)
        for y in range(top, H):
            n = math.sin(x * 0.7 + y * 0.3) + math.sin(x * 0.23 - y * 0.61) + random.Random(x * 991 + y).random() * 0.8
            cv.set(x, y, ROCK[3] if x - wall_x < 2 or y - top < 2 else ROCK[1 if n < -0.4 else (2 if n < 0.9 else 3)])
    for x in range(wall_x):                                # sand floor with a few bumps
        top = floor + int(math.sin(x * 0.05) * 2)
        for y in range(top, H):
            cv.set(x, y, SAND[2 if (x + y) % 5 else 1])
    colours = list(COLS)

    def put(c, x, base):
        cv.paste(c, int(x - c.w / 2), int(base - c.h + 1))

    # back layer: dim blue mounds + fans
    for x in range(6, wall_x, 18):
        t = rnd.choice([boulder, brain, lettuce, sea_fan, soft_tree, staghorn, plate])
        b = rnd.choice([2, 3, 3])
        put(_dim(t(COLS[rnd.choice(colours)], b, rnd.randint(0, 999)), 0.55), x + rnd.randint(-4, 4), floor - 5)
    # main layer: base mounds first, then branching corals on top, then small fillers
    for x in range(4, wall_x, 22):
        put(rnd.choice([boulder, brain, lettuce])(COLS[rnd.choice(colours)], rnd.choice([1, 2]), rnd.randint(0, 999)), x, floor)
    big = [(sea_fan, 4), (soft_tree, 3), (staghorn, 3), (plate, 2), (sea_whip, 3), (black_coral, 2), (red_whip, 2)]
    for x in range(14, wall_x - 6, 26):
        t, b = rnd.choice(big)
        put(t(COLS[rnd.choice(colours)], b, rnd.randint(0, 999)), x + rnd.randint(-5, 5), floor - 2)
    small = [cauliflower, cup, xenia, goniopora, galaxea, anemone, fungia, fire_coral, toadstool, scroll]
    for x in range(2, wall_x, 9):
        t = rnd.choice(small)
        put(t(COLS[rnd.choice(colours)], rnd.choice([1, 1, 2]), rnd.randint(0, 999)), x + rnd.randint(-2, 2), floor + 1)
    # wall: shelves stepping up, plates, cup coral and soft corals on ledges
    for i, y in enumerate(range(40, floor, 11)):                     # elephant ears jutting from the wall face
        c = shelf(None, 1, 40 + i)
        cv.paste(c, wall_x - c.w + 4 + (i % 2) * 2, y - c.h + 1)
    for i, y in enumerate(range(48, floor - 6, 16)):                 # cup coral + plates on ledges in the face
        put(rnd.choice([cup, plate, goniopora, galaxea])(COLS[rnd.choice(colours)], 1, i), wall_x + 14 + (i % 3) * 12, y)
    put(sea_fan(COLS["orange"], 3, 5), W - 22, 30)
    put(soft_tree(COLS["pink"], 2, 9), W - 40, 31)
    # front layer: a few pieces drawn last
    for x in (40, 150, 230):
        t = rnd.choice([sea_whip, staghorn, soft_tree])
        put(t(COLS[rnd.choice(colours)], 2, rnd.randint(0, 999)), x, H - 2)
    im = cv.image(4)
    d = ImageDraw.Draw(im)
    d.text((10, 8), "Mock reef (320 px wide = one screen): back layer dimmed, dense main layer, a few front pieces, shelf wall",
           fill=(240, 240, 250), font=_font(16))
    return im


def build():
    os.makedirs(OUT, exist_ok=True)
    for name, im in (("coral_types", types_sheet()), ("coral_colours", colours_sheet()), ("coral_scene", scene())):
        p = os.path.abspath(os.path.join(OUT, name + ".png"))
        im.save(p)
        print(p)
    return {}
