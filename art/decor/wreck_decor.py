"""The Wrecks: seabed, deck and hold dressing -> game/assets/decor/wreck/ + wreck_decor.json.

Everything is old, decayed and muted: weathered wood, rope, rusted iron, bleached bone, pale
cloth. Only the ghost lights glow (pale green-cyan glowmasks).

kinds (placed by world.gd _decorate_wrecks):
  bones          skulls, scattered bones, rib cages, bone piles        (seabed, decks, holds)
  wreck_debris   plank piles, rope coils, chain, cannonballs, bottles, staves, scrap, oars
  wreck_big      anchor, cannon, sprawled skeleton, ship's wheel, open chest (2-3 tiles wide)
  grave_floor    grey stones, dead grey seagrass, bleached coral stubs, silt mounds
  wreck_lantern  ghost lantern / candle skull standing in the holds (glow + wavering light)
  wreck_hang     rope, chain, a ghost-lit lantern or torn net hanging under decks (sway)
  sail           tattered sails hanging from the yards (sway, slightly see-through)
  drift          loose pieces suspended in the water (drifter.gd): planks, staves, crate
                 boards, a broken barrel, skull, bones, rope, a splintered beam end
fx: splinter_bit (drifting particles), ghost_mote (glowing motes in the hulls),
    ghost_shot (drowned musketeer's spectral ball).
Crates and barrels that break are rubble (art/decor/rubble.py, mat "wreck"), drawn here.
"""
import math
import random

from pixelkit import Canvas, ramp, shade
from pixelkit.catalog import write_manifest

EXPORT = {}
REVIEW = ["wreck_decor_lineup", "wreck_sails"]

wood = ramp("wk_wood", "#6e5a46", dark=3, light=2)
dwood = ramp("wk_dwood", "#4a3c32", dark=2, light=2)
bone = ramp("wk_bone", "#cdc4ac", dark=3, light=1)
rope = ramp("wk_rope", "#9a8862", dark=2, light=1)
iron = ramp("wk_iron", "#4c5452", dark=2, light=2)
rust = ramp("wk_rust", "#8a5236", dark=2, light=1)
glass = ramp("wk_glass", "#5c7a6a", dark=2, light=2)
cloth = ramp("wk_cloth", "#a4aa9c", dark=3, light=1)
stone = ramp("wk_stone", "#686c72", dark=2, light=2)
weed = ramp("wk_weed", "#6e7462", dark=2, light=1)
gold = ramp("wk_gold", "#a08a4a", dark=2, light=1)
GHOST = (160, 255, 214)
GHOST2 = (120, 230, 255)
SOCKET = (30, 26, 30)


def finish(cv, darken=3, light=True):
    if light:
        shade.light(cv, (-1, -1), hi=1, lo=1)
    return shade.outline(cv, darken=darken, skip_emissive=True).trim()


# ------------------------------------------------------------------ bones
SKULL = """
..HHHHH...
.HBBBBBBb.
HBBBBBBBBb
BBBBBkkBBb
BBBBBkkBBB
bBBBBBBkBb
.bBBBtBtBb
..bbt.t.b.
"""


def skull(jaw=True, flip=False):
    key = {"H": bone[4], "B": bone[3], "b": bone[1], "k": SOCKET, "t": bone[4]}
    rows = SKULL.strip("\n").split("\n")
    if not jaw:
        rows = rows[:-1]
    cv = Canvas.from_ascii(rows, key)
    if flip:
        cv.flip_x()
    return finish(cv, light=False)


def bone_line(cv, x0, y0, x1, y1, knob=True):
    cv.line(round(x0), round(y0), round(x1), round(y1), bone[3])
    if knob:
        for (x, y) in ((x0, y0), (x1, y1)):
            cv.set(round(x), round(y) - 1, bone[4])
            cv.set(round(x), round(y) + 1, bone[2])


def scattered_bones(seed):
    rnd = random.Random(seed)
    cv = Canvas(16, 7)
    for i in range(rnd.randint(2, 3)):
        x0, y0 = rnd.uniform(1, 6), rnd.uniform(2, 5)
        a = rnd.uniform(-0.5, 0.5)
        L = rnd.uniform(6, 10)
        bone_line(cv, x0, y0, x0 + math.cos(a) * L, y0 + math.sin(a) * L * 0.4)
    return finish(cv)


def ribcage(seed, w=13):
    rnd = random.Random(seed)
    cv = Canvas(w + 2, 10)
    cv.line(1, 8, w, 8, bone[2])                                  # spine on the sand
    for i in range(4 if w < 14 else 6):                           # curved ribs arching up
        x = 2 + i * (w - 3) / (3 if w < 14 else 5)
        h = 6 - abs(i - 1.5) * 0.6 + rnd.uniform(-0.6, 0.4)
        for k in range(int(h * 3)):
            t = k / (h * 3)
            cv.set(round(x + math.sin(t * 2.2) * 2.4), round(8 - t * h), bone[3])
    return finish(cv)


def bone_pile(seed):
    rnd = random.Random(seed)
    cv = Canvas(18, 10)
    for i in range(4):
        x0, y0 = rnd.uniform(1, 9), rnd.uniform(5, 8)
        bone_line(cv, x0, y0, x0 + rnd.uniform(5, 8), y0 + rnd.uniform(-2, 2))
    cv.paste(skull(jaw=False, flip=rnd.random() < 0.5), rnd.randint(4, 8), 1)
    return finish(cv, light=False)


def skeleton():
    """A drowned sailor's skeleton sprawled on its back, half sunk in sand."""
    cv = Canvas(28, 10)
    cv.paste(skull(flip=True), 0, 1)
    cv.line(10, 6, 20, 6, bone[2])                                # spine
    for i in range(4):                                            # ribs
        x = 11 + i * 2
        cv.line(x, 3, x + 1, 6, bone[3])
        cv.set(x + 1, 7, bone[2])
    bone_line(cv, 12, 3, 9, 0)                                    # arms flung back
    bone_line(cv, 14, 7, 17, 9)
    bone_line(cv, 20, 6, 26, 4)                                   # legs
    bone_line(cv, 20, 7, 26, 8)
    for x in range(0, 28, 3):                                     # sand drifted over it
        cv.set(x, 9, (150, 142, 122))
    return finish(cv, light=False)


# ------------------------------------------------------------------ timber, crates, barrels
def plank(L, h=3, seed=0, rmp=wood, broken=True):
    rnd = random.Random(seed)
    cv = Canvas(L, h)
    cv.rect(0, 0, L - 1, h - 1, rmp[2])
    for _ in range(L // 3):                                       # grain
        x, y = rnd.randrange(L), rnd.randrange(h)
        cv.line(x, y, min(L - 1, x + rnd.randint(1, 3)), y, rmp[1] if rnd.random() < 0.6 else rmp[3])
    if h >= 3:
        cv.set(rnd.randint(1, 2), 1, rust[1])                     # nail
    if broken:                                                    # splintered end
        for y in range(h):
            for k in range(rnd.randint(0, 2)):
                cv.set(L - 1 - k, y, None)
    return cv


def plank_pile(seed):
    rnd = random.Random(seed)
    cv = Canvas(18, 8)
    for i in range(3):
        p = plank(rnd.randint(10, 16), 3, seed + i, wood if i % 2 else dwood)
        cv.paste(p, rnd.randint(0, 18 - p.w), 5 - i * 2)
    return finish(cv)


def crate(w=8, h=8, seed=0, broken=False):
    rnd = random.Random(seed)
    cv = Canvas(w, h)
    cv.rect(0, 0, w - 1, h - 1, wood[2])
    for y in range(2, h - 1, 3):                                  # board seams
        cv.line(1, y, w - 2, y, wood[1])
    cv.rect(0, 0, w - 1, h - 1, dwood[2], fill=False)             # frame
    cv.line(1, h - 2, w - 2, 1, dwood[3])                          # diagonal brace
    for (x, y) in ((1, 1), (w - 2, 1), (1, h - 2), (w - 2, h - 2)):
        cv.set(x, y, rust[1])
    if broken:                                                    # smashed corner
        for y in range(h // 2):
            for x in range(w - 1 - y - rnd.randint(0, 1), w):
                cv.set(x, y, None)
    return cv


def barrel(w=8, h=10, seed=0, broken=False, lying=False):
    rnd = random.Random(seed)
    cv = Canvas(w, h)
    for y in range(h):
        t = y / (h - 1)
        bulge = 0.5 + 0.5 * math.sin(t * math.pi)
        half = (w / 2 - 1) + bulge
        for x in range(w):
            if abs(x + 0.5 - w / 2) <= half:
                cv.set(x, y, wood[2] if (x % 3) else wood[1])     # staves
    for y in (1, h - 2):                                          # iron hoops
        for x in range(w):
            if cv.get(x, y)[3]:
                cv.set(x, y, iron[2] if rnd.random() < 0.7 else rust[1])
    if broken:
        for x in range(w):
            for k in range(rnd.randint(0, 3)):
                cv.set(x, k, None)
        cv.set(rnd.randint(2, w - 3), rnd.randint(4, h - 3), dwood[0])   # a gap between staves
    if lying:
        out = Canvas(h, w)
        for y in range(h):
            for x in range(w):
                out.px[x, h - 1 - y] = cv.px[y, x]
        cv = out
    return cv


def broken_barrel(seed):
    cv = barrel(10, 10, seed, broken=True)
    out = Canvas(14, 10)
    out.paste(cv, 0, 0)
    out.line(10, 9, 13, 7, wood[1])                               # a loose stave
    out.line(11, 9, 13, 9, wood[2])
    return finish(out)


def barrel_stack(seed):
    """Two barrels on their sides with a third standing on them."""
    cv = Canvas(22, 18)
    cv.paste(barrel(8, 10, seed, lying=True), 0, 10)
    cv.paste(barrel(8, 10, seed + 1, lying=True), 11, 10)
    cv.paste(barrel(8, 10, seed + 2), 6, 0)
    return finish(cv)


def bone_heap(seed, w=24, h=12, skulls=2):
    """A big heap of bones: long bones crossed every which way, rib cages and skulls on top."""
    rnd = random.Random(seed)
    cv = Canvas(w, h)
    for i in range(w // 2):                                       # the mound of long bones
        t = rnd.random()
        x0 = 1 + t * (w - 8)
        top = h - 1 - (h - 4) * math.sin(math.pi * (x0 + 3) / w) * rnd.uniform(0.5, 1.0)
        y0 = rnd.uniform(top, h - 1)
        a = rnd.uniform(-0.7, 0.7)
        L = rnd.uniform(4, 7)
        bone_line(cv, x0, y0, x0 + math.cos(a) * L, min(h - 1, y0 + math.sin(a) * L * 0.5), knob=rnd.random() < 0.6)
    for k in range(3):                                            # ribs sticking out
        x = rnd.uniform(3, w - 5)
        for j in range(3):
            cv.line(round(x + j * 2), h - 3, round(x + j * 2 + 1), h - 6 - rnd.randint(0, 1), bone[3])
    for k in range(skulls):
        cv.paste(skull(jaw=rnd.random() < 0.5, flip=rnd.random() < 0.5),
                 round(2 + (w - 14) * (k + 0.5) / skulls + rnd.uniform(-2, 2)), rnd.randint(0, 2))
    return finish(cv, light=False)


def small_anemone(col, seed):
    """A small sea anemone for the mussel heaps: a stubby column and a crown of tentacles
    with glowing tips."""
    rnd = random.Random(seed)
    r = ramp("wanem_" + col, {"rose": "#d8608c", "amber": "#e09040", "pale": "#c8d8c0"}[col], dark=2, light=2)
    glow = {"rose": (255, 150, 200), "amber": (255, 210, 120), "pale": (180, 255, 230)}[col]
    cv = Canvas(9, 8)
    cv.rect(3, 5, 5, 7, r[1])                                     # column
    cv.line(2, 4, 6, 4, r[2])                                     # oral disc
    tips = []
    for i in range(7):                                            # tentacles fanning up and out
        a = math.pi * (0.1 + 0.8 * i / 6)
        L = rnd.uniform(2.4, 3.6)
        x1, y1 = 4 - math.cos(a) * L * 1.2, 4 - math.sin(a) * L
        cv.line(4 + round(-math.cos(a)), 4, round(x1), round(y1), r[3] if i % 2 else r[2])
        tips.append((round(x1), round(y1)))
    cv = shade.outline(cv, darken=3).trim()
    for (x, y) in tips:
        if 0 <= x < cv.w and 0 <= y < cv.h:
            cv.set(x, y, glow, 0.9)
    return cv


def rope_coil(seed):
    cv = Canvas(12, 6)
    for i, (rx, ry) in enumerate(((5.5, 2.6), (4.2, 2.0), (2.8, 1.3))):
        cv.ellipse(6, 3.5, rx, ry, rope[2 - (i % 2)], fill=False)
    cv.line(10, 4, 12, 5, rope[1])
    return finish(cv)


def chain(n, vertical=False):
    cv = Canvas(n * 2 + 1, 3) if not vertical else Canvas(3, n * 2 + 1)
    for i in range(n):
        if vertical:
            if i % 2:
                cv.set(1, i * 2, iron[3]); cv.set(1, i * 2 + 1, iron[2])
            else:
                cv.set(0, i * 2, iron[2]); cv.set(2, i * 2, iron[2]); cv.set(1, i * 2 + 1, iron[1])
        else:
            if i % 2:
                cv.set(i * 2, 1, iron[3]); cv.set(i * 2 + 1, 1, iron[2])
            else:
                cv.set(i * 2, 0, iron[2]); cv.set(i * 2, 2, iron[2]); cv.set(i * 2 + 1, 1, rust[1])
    return cv


def cannonballs():
    cv = Canvas(10, 7)
    for (x, y) in ((2.5, 4.5), (6.5, 4.5), (4.5, 1.8)):
        cv.ellipse(x, y, 1.8, 1.8, iron[2])
    cv.set(3, 6, rust[1]); cv.set(7, 5, rust[0])
    return finish(cv)


def bottle():
    cv = Canvas(9, 4)
    cv.ellipse(3, 2, 2.5, 1.5, glass[2])
    cv.line(5, 1, 8, 1, glass[1])
    cv.set(2, 1, glass[4], 0.0)
    return finish(cv)


def scrap(seed):
    rnd = random.Random(seed)
    cv = Canvas(12, 6)
    cv.ellipse(5, 3, 4.5, 2.2, rust[1], fill=False)                # a rusted hoop
    for _ in range(4):
        cv.set(rnd.randint(1, 10), rnd.randint(3, 5), iron[2])
    cv.line(7, 5, 11, 4, iron[1])
    return finish(cv)


def oar():
    cv = Canvas(18, 5)
    cv.line(0, 1, 11, 2, wood[2])
    cv.poly([(10, 1), (17, 0), (17, 4), (10, 3)], wood[3])
    for y in range(5):
        cv.set(17, y, None if y % 2 else wood[3])
    return finish(cv)


def pulley():
    cv = Canvas(7, 8)
    cv.ellipse(3, 4, 2.6, 3.3, wood[2])
    cv.ellipse(3, 4, 1.2, 1.6, dwood[1])
    cv.line(3, 0, 3, 1, rope[2])
    return finish(cv)


# ------------------------------------------------------------------ big remains
def anchor():
    """A great iron anchor leaning in the sand, one fluke buried, crusted with rust."""
    cv = Canvas(22, 24)
    a = 0.28                                                      # lean
    top = (12 + math.sin(a) * 18, 2)
    base = (12, 20)
    cv.line(round(top[0]), 3, base[0], base[1], iron[2])          # shank
    cv.line(round(top[0]) + 1, 3, base[0] + 1, base[1], iron[1])
    cv.line(round(top[0]) - 4, 6, round(top[0]) + 4, 5, dwood[2])  # wooden stock
    cv.line(round(top[0]) - 4, 7, round(top[0]) + 4, 6, dwood[1])
    cv.ellipse(top[0] + 0.5, 1.5, 1.6, 1.6, iron[2], fill=False)   # ring
    for k in range(9):                                            # curved arms
        t = k / 8
        x = base[0] + math.cos(math.pi * (0.1 + 0.8 * t)) * 8
        y = base[1] - math.sin(math.pi * (0.1 + 0.8 * t)) * -2 - 0
        cv.set(round(x), round(y + 1), iron[2])
        cv.set(round(x), round(y + 2), iron[1])
    cv.poly([(3, 18), (2, 22), (6, 21)], iron[2])                 # fluke (the other is buried)
    for (x, y) in ((12, 12), (13, 16), (9, 21), (15, 7)):
        cv.set(x, y, rust[1])
    for x in range(7, 22):                                        # sand drifted over the crown
        cv.set(x, 23, (150, 142, 122))
    return finish(cv)


def cannon():
    cv = Canvas(24, 10)
    for x in range(3, 22):                                        # tapering barrel, lying in the sand
        r = 2.6 - (x - 3) * 0.05
        cv.rect(x, round(5 - r), x, round(5 + r), iron[2])
    for x in (4, 9, 19):                                          # reinforcing rings
        cv.line(x, 2, x, 8, iron[3])
    cv.ellipse(2, 5, 1.6, 1.8, iron[2])                           # cascabel
    cv.set(22, 5, SOCKET); cv.set(22, 4, SOCKET)                  # muzzle
    for (x, y) in ((7, 4), (13, 6), (16, 3), (11, 7)):
        cv.set(x, y, rust[1])
    cv.rect(6, 8, 16, 9, dwood[2])                                # broken carriage
    cv.set(8, 9, dwood[0]); cv.set(14, 9, dwood[0])
    return finish(cv)


def wheel():
    cv = Canvas(18, 12)
    cx, cy, r = 9, 10, 7.5
    cv.ellipse(cx, cy, r, r, wood[2], fill=False)
    cv.ellipse(cx, cy, r - 1, r - 1, wood[1], fill=False)
    for i in range(8):
        a = i / 8 * math.tau
        cv.line(cx, cy, round(cx + math.cos(a) * (r + 2)), round(cy + math.sin(a) * (r + 2)), wood[3])
    cv.ellipse(cx, cy, 1.6, 1.6, rust[1])
    for y in range(11, 12):                                       # half sunk
        for x in range(18):
            cv.set(x, y, None)
    cv = Canvas(18, 12).paste(cv, 0, 0)
    for yy in range(11, 12):
        for x in range(18):
            cv.set(x, yy, None)
    return finish(cv)


def chest():
    cv = Canvas(15, 11)
    cv.rect(1, 5, 13, 10, wood[2])
    cv.rect(2, 6, 12, 7, dwood[0])                                # dark open interior
    cv.set(5, 7, gold[2]); cv.set(8, 7, gold[1]); cv.set(10, 7, gold[2])   # a few dull coins
    cv.poly([(1, 5), (3, 0), (14, 1), (13, 5)], wood[1])          # lid flung back
    cv.line(1, 8, 13, 8, iron[2])                                 # band
    cv.set(7, 9, rust[1])
    return finish(cv)


# ------------------------------------------------------------------ seabed
def stones(seed):
    rnd = random.Random(seed)
    cv = Canvas(13, 6)
    for i in range(rnd.randint(2, 3)):
        r = rnd.uniform(1.6, 2.8)
        cv.ellipse(rnd.uniform(r, 13 - r), 6 - r * 0.7, r, r * 0.7, stone[rnd.randint(1, 3)])
    return finish(cv)


def dead_grass(seed):
    rnd = random.Random(seed)
    cv = Canvas(9, 10)
    for i in range(rnd.randint(3, 5)):
        x = rnd.uniform(1, 7)
        h = rnd.randint(4, 9)
        lean = rnd.uniform(-1.5, 1.5)
        for k in range(h):
            cv.set(round(x + lean * k / h), 9 - k, weed[1 + (k % 2)])
    return finish(cv, darken=2)


def dead_coral(seed):
    rnd = random.Random(seed)
    cv = Canvas(10, 9)
    for i in range(rnd.randint(2, 3)):
        x = rnd.randint(2, 7)
        h = rnd.randint(3, 8)
        cv.line(x, 8, x + rnd.choice((-1, 0, 1)), 8 - h, bone[2])
        if h > 4:
            cv.line(x, 8 - h // 2, x + rnd.choice((-2, 2)), 8 - h // 2 - 2, bone[2])
    return finish(cv)


def silt_mound(seed):
    rnd = random.Random(seed)
    cv = Canvas(14, 4)
    cv.ellipse(7, 4, 6.5, 2.4, (150, 142, 122))
    for _ in range(3):
        cv.set(rnd.randint(2, 11), 3, (110, 104, 92))
    cv.set(rnd.randint(4, 9), 2, bone[3])                         # a bone poking out
    return finish(cv, darken=2)


# ------------------------------------------------------------------ ghost lights
def lantern(hanging=False):
    cv = Canvas(7, 11 if not hanging else 18)
    oy = 7 if hanging else 0
    if hanging:
        cv.paste(chain(3, vertical=True), 2, 0)
    cv.rect(1, oy + 2, 5, oy + 8, iron[1], fill=False)            # cage
    cv.rect(2, oy + 3, 4, oy + 7, (60, 80, 70))
    cv.rect(2, oy + 4, 4, oy + 6, GHOST, emit=0.9)                # cold ghost flame
    cv.set(3, oy + 3, GHOST2, 1.0)
    cv.line(2, oy + 1, 4, oy + 1, iron[2])                        # cap
    cv.set(3, oy, iron[2])
    cv.line(1, oy + 9, 5, oy + 9, iron[2])
    if not hanging:
        cv.line(0, 10, 6, 10, rust[0])
    return finish(cv, light=False)


def skull_candle():
    cv = Canvas(10, 13)
    cv.paste(skull(), 0, 5)
    cv.rect(4, 2, 5, 5, bone[4])                                  # candle stub on the crown
    cv.set(4, 1, GHOST, 1.0); cv.set(5, 0, GHOST2, 1.0); cv.set(4, 0, GHOST, 0.8)
    for (x, y) in ((5, 8), (6, 8), (5, 9)):                       # eye socket lit from within
        if cv.get(x, y)[3]:
            cv.set(x, y, (90, 200, 160), 0.7)
    return cv.trim()


def hanging_rope(h, seed):
    rnd = random.Random(seed)
    cv = Canvas(5, h)
    x = 2.0
    for y in range(h):
        x += rnd.uniform(-0.35, 0.35)
        x = max(1, min(3, x))
        cv.set(round(x), y, rope[2] if y % 3 else rope[1])
    if rnd.random() < 0.5:                                        # frayed end
        cv.set(round(x) - 1, h - 1, rope[1]); cv.set(round(x) + 1, h - 1, rope[1])
    return finish(cv, darken=2, light=False)


def net(seed):
    rnd = random.Random(seed)
    cv = Canvas(12, 16)
    for y in range(0, 16, 3):
        for x in range(12):
            if rnd.random() < 0.8 - y * 0.03:
                cv.set(x, y + (x % 2), rope[1])
    for x in range(0, 12, 3):
        for y in range(16):
            if rnd.random() < 0.85 - y * 0.04:
                cv.set(x + (y % 2), y, rope[1])
    return finish(cv, darken=2, light=False)


# ------------------------------------------------------------------ sails
def sail(w, h, seed):
    """A tattered sail hanging from a yard: pale grey-green cloth, vertical folds, holes,
    a ragged bottom edge, a bolt rope along the top."""
    rnd = random.Random(seed)
    cv = Canvas(w, h)
    edge = [h - rnd.randint(0, h // 2) for _ in range(w // 2 + 2)]
    for x in range(w):
        e = edge[x // 2] - (rnd.randint(0, 2) if x % 2 else 0)
        taper = int(abs(x - w / 2) / (w / 2) * 3)
        for y in range(1, e):
            fold = math.sin(x * 0.42 + seed) * 0.5 + 0.5 + math.sin(x * 1.3 + y * 0.15) * 0.12
            k = 1 + int(max(0.0, min(0.99, fold)) * 3)
            if y < 3:
                k = 3
            if x < taper or x > w - 1 - taper and y > h * 0.6:
                continue
            cv.set(x, y, cloth[k])
    for _ in range(rnd.randint(2, 4)):                            # holes and rents
        hx, hy = rnd.uniform(3, w - 3), rnd.uniform(4, h * 0.8)
        rx, ry = rnd.uniform(1.2, 3.0), rnd.uniform(1.5, 4.0)
        for y in range(int(hy - ry), int(hy + ry) + 1):
            for x in range(int(hx - rx), int(hx + rx) + 1):
                if ((x - hx) / rx) ** 2 + ((y - hy) / ry) ** 2 < 1:
                    cv.set(x, y, None)
    cv.line(0, 0, w - 1, 0, rope[1])
    for x in range(0, w, 4):
        cv.set(x, 1, rope[2])
    return shade.outline(cv, darken=2).trim()


# ------------------------------------------------------------------ fx
def splinter():
    cv = Canvas(3, 2)
    cv.set(0, 0, wood[3]); cv.set(1, 0, wood[2]); cv.set(2, 1, wood[1]); cv.set(1, 1, wood[2])
    return cv


def mote():
    cv = Canvas(3, 3)
    cv.set(1, 1, (255, 255, 255), 1.0)
    for (x, y) in ((0, 1), (2, 1), (1, 0), (1, 2)):
        cv.set(x, y, (170, 255, 220), 0.6)
    return cv


def ghost_shot():
    cv = Canvas(7, 7)
    cv.ellipse(3, 3, 3.0, 3.0, (60, 170, 140), emit=0.5)
    cv.ellipse(3, 3, 1.8, 1.8, GHOST, emit=1.0)
    cv.set(3, 3, (255, 255, 255), 1.0)
    return cv


def build():
    items = {}

    def add(name, cv, kind, desc, sway=0.0):
        items[name] = dict(cv=cv, kind=kind, desc=desc, sway=sway)

    add("skull_0", skull(), "bones", "A bleached human skull half in the silt, jaw still attached.")
    add("skull_1", skull(jaw=False, flip=True), "bones", "A jawless skull lying on its side.")
    for i in range(2):
        add(f"bones_{i}", scattered_bones(10 + i), "bones", "Scattered long bones, picked clean long ago.")
    add("ribcage_0", ribcage(3), "bones", "A small rib cage arching out of the sand.")
    add("ribcage_1", ribcage(7, 17), "bones", "A rib cage and spine, half buried.")
    add("bone_pile", bone_pile(5), "bones", "A heap of bones with a skull on top: a few who never escaped.")
    add("plank_pile_0", plank_pile(1), "wreck_debris", "Broken planks piled where they fell, splintered ends and rusted nails.")
    add("plank_pile_1", plank_pile(4), "wreck_debris", "Broken planks piled where they fell, splintered ends and rusted nails.")
    add("rope_coil", rope_coil(1), "wreck_debris", "A rotting coil of ship's rope.")
    add("chain", finish(chain(7)), "wreck_debris", "A length of rusted anchor chain.")
    add("cannonballs", cannonballs(), "wreck_debris", "Three iron cannonballs, crusted with rust.")
    add("bottle", bottle(), "wreck_debris", "A green-grey glass bottle on its side.")
    add("broken_barrel", broken_barrel(3), "wreck_debris", "A stove-in barrel shedding its staves.")
    add("scrap", scrap(2), "wreck_debris", "Rusted iron hoops and fittings.")
    add("oar", oar(), "wreck_debris", "A snapped oar blade.")
    add("pulley", pulley(), "wreck_debris", "A wooden rigging block, its rope long gone.")
    add("barrel_upright", finish(barrel(8, 10, 21)), "barrel", "A whole barrel standing in the silt, hoops rusted.")
    add("barrel_lying", finish(barrel(8, 10, 22, lying=True)), "barrel", "A barrel lying on its side where it rolled.")
    add("barrel_stack", barrel_stack(23), "barrel", "Barrels stacked as they were stowed: two on their sides, one on top.")
    add("bone_heap_0", bone_heap(31), "bone_heap", "A great heap of bones and skulls (The Wrecks underground).")
    add("bone_heap_1", bone_heap(32, 30, 14, 3), "bone_heap", "A great heap of bones, rib cages and skulls (The Wrecks underground).")
    add("bone_heap_2", bone_heap(33, 18, 10, 1), "bone_heap", "A heap of bones with a skull on top (The Wrecks underground).")
    for i, col in enumerate(("rose", "amber", "pale")):
        add(f"wreck_anemone_{col}", small_anemone(col, 50 + i), "wreck_anemone",
            f"A small {col} sea anemone with glowing tentacle tips, growing on the mussel heaps.", 0.6)
    add("anchor", anchor(), "wreck_big", "A great iron anchor leaning in the sand, one fluke buried.")
    add("cannon", cannon(), "wreck_big", "A ship's cannon lying in the sand on its broken carriage.")
    add("skeleton", skeleton(), "wreck_big", "A drowned sailor's skeleton sprawled on its back, sand drifting over it.")
    add("wheel", wheel(), "wreck_big", "A ship's wheel sunk upright into the seabed.")
    add("chest", chest(), "wreck_big", "A sea chest with its lid flung back; a few dull coins remain.")
    for i in range(3):
        add(f"grave_stones_{i}", stones(20 + i), "grave_floor", "Grey stones, partly covered in silt.")
    for i in range(2):
        add(f"dead_grass_{i}", dead_grass(30 + i), "grave_floor", "Dead grey seagrass, barely moving.", 0.5)
    add("dead_coral", dead_coral(4), "grave_floor", "Bleached stubs of long-dead coral.")
    add("silt_mound", silt_mound(6), "grave_floor", "A low mound of silt with a bone poking out.")
    add("ghost_lantern", lantern(), "wreck_lantern", "A ship's lantern still burning with a cold, pale green ghost-light.")
    add("skull_candle", skull_candle(), "wreck_lantern", "A skull with a candle stub that burns with a ghostly flame.")
    for i, hh in enumerate((12, 18, 24)):
        add(f"hang_rope_{i}", hanging_rope(hh, 40 + i), "wreck_hang", "Rope hanging from the beams, swaying in the current.")
    add("hang_chain", finish(chain(8, vertical=True), light=False), "wreck_hang", "A rusted chain hanging from a deck beam.")
    add("hang_lantern", lantern(hanging=True), "wreck_hang", "A lantern hanging on its chain, lit by a ghost-light.")
    add("hang_net", net(2), "wreck_hang", "A torn fishing net draped from the timbers.")
    for i, (w, h) in enumerate(((22, 20), (30, 26), (16, 24), (34, 30))):
        add(f"sail_{i}", sail(w, h, 60 + i), "sail", "A tattered sail still hanging from a yard, holed and rotting, stirring in the current.")
    # loose pieces suspended in the water (drifter.gd)
    add("drift_plank_0", finish(plank(9, 3, 1)), "drift", "A loose plank drifting and turning slowly.")
    add("drift_plank_1", finish(plank(14, 3, 2, dwood)), "drift", "A loose plank drifting and turning slowly.")
    add("drift_plank_2", finish(plank(20, 4, 3)), "drift", "A long broken board drifting through the water.")
    add("drift_stave", finish(plank(8, 2, 4, wood, False)), "drift", "A curved barrel stave.")
    add("drift_crate", finish(crate(8, 8, 5, broken=True)), "drift", "Half a crate, drifting.")
    add("drift_barrel", finish(barrel(8, 10, 6, broken=True, lying=True)), "drift", "A broken barrel floating on its side.")
    add("drift_skull", skull(jaw=False), "drift", "A skull drifting slowly through the water.")
    add("drift_bone", scattered_bones(77), "drift", "Bones drifting loose.")
    add("drift_rope", hanging_rope(11, 9), "drift", "A length of rope coiling as it drifts.")
    add("drift_beam", finish(plank(16, 5, 8, dwood)), "drift", "A splintered end of heavy ship timber.")

    manifest, out = [], {}
    for name, it in items.items():
        cv = it["cv"]
        EXPORT[name] = f"game/assets/decor/wreck/{name}.png"
        out[name] = cv
        manifest.append({"name": name, "category": "decor", "kind": it["kind"], "desc": it["desc"],
                         "file": f"assets/decor/wreck/{name}.png", "w": int(cv.w), "h": int(cv.h),
                         "sway": it["sway"], "front": False, "glow": bool((cv.emit > 0).any())})
    fx = {"splinter_bit": (splinter(), "Splinters and grit drifting off the wrecks (The Wrecks particles)."),
          "ghost_mote": (mote(), "Pale ghost mote drifting up through the dark inside a wreck (additive)."),
          "ghost_shot": (ghost_shot(), "Spectral musket ball fired by drowned musketeers; glows, trails ghost-light.")}
    for name, (cv, desc) in fx.items():
        EXPORT[name] = f"game/assets/fx/{name}.png"
        out[name] = cv
    write_manifest("assets/decor/wreck/wreck_decor.json", manifest)
    write_manifest("assets/fx/wreck_fx.json", [{"name": n, "category": "fx", "file": f"assets/fx/{n}.png", "desc": d}
                                               for n, (cv, d) in fx.items()])
    show = [k for k, v in items.items() if v["kind"] != "sail"]
    W = sum(out[k].w + 3 for k in show) + 4
    H = max(out[k].h for k in show) + 4
    lin = Canvas(W, H)
    x = 2
    for k in show:
        c = out[k]
        lin.paste(c, x, 2 if items[k]["kind"] == "wreck_hang" else H - 2 - c.h)
        x += c.w + 3
    out["wreck_decor_lineup"] = lin
    sails = [k for k, v in items.items() if v["kind"] == "sail"]
    sv = Canvas(sum(out[k].w + 4 for k in sails) + 4, max(out[k].h for k in sails) + 4)
    x = 2
    for k in sails:
        sv.paste(out[k], x, 2)
        x += out[k].w + 4
    out["wreck_sails"] = sv
    return out
