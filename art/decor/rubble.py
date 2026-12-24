"""Rubble: small piles that generate along the ground (like Terraria's rubble).
Purely decorative: any tool or weapon breaks them in one hit and they drop nothing.

mat (which ground it spawns on, see world.gd RUBBLE_MAT):
  sand   sandy mounds with shells and pebbles      (sand, hardened sand)
  stone  angular reef-rock chunks                  (reef rock)
  coral  broken coralstone and dead coral sticks   (coralstone)
  cave   dark cave-rock scree, the odd glinting crystal (cave rock)
  dark   black darkstone shards with tiny glowing chips (darkstone, the Dark Caverns)
Living rubble (same mats, mixed in with the piles; regrows like all rubble):
  brain coral mounds on sand / coral floors (Reef, Kelp Forest).
Sea grass (mat "grass"): the swaying layer world._seagrass lays over everything, 3 shades x 1-4 blocks tall.
  (bleached coral in The Wrecks is real decor now: reef_decor.py kind "bleached").
Sizes: small (1 tile), medium and large (2 tiles wide).
"""
import math
import random

from pixelkit import Canvas, R, ramp, shade
from pixelkit.catalog import write_manifest

HD_GRAIN = 0.035          # py draw.py --hd: material grain
EXPORT = {}
REVIEW = ["rubble_lineup"]

sand = ramp("rub_sand", "#f0c472", dark=3, light=2, hue_shift=0.02)
hsand = ramp("rub_hsand", "#c08e52", dark=2, light=2)
shell = ramp("rub_shell", "#f6d6c8", dark=2, light=1)
stone = ramp("rub_stone", "#5a80a6", dark=3, light=2)
coral = ramp("rub_coral", "#7e68aa", dark=3, light=2)
bone = ramp("rub_bone", "#d8cfe0", dark=2, light=1)
cave = ramp("rub_cave", "#44507e", dark=2, light=2)
icer = ramp("rub_ice", "#b8d6ec", dark=3, light=2)
frost = ramp("rub_frost", "#5a6878", dark=2, light=2)
dark = ramp("rub_dark", "#2e2a3a", dark=2, light=2, hue_shift=0.02)
darkglow = ramp("rub_darkglow", "#5af0e0", dark=1, light=2)
darkpink = ramp("rub_darkpink", "#e060f0", dark=1, light=2)

SIZES = {"s": (8, 5), "m": (12, 6), "l": (16, 8)}
BRAIN = [ramp("rub_brain_pink", "#e8789a", dark=3, light=2), ramp("rub_brain_yellow", "#e0c050", dark=3, light=2),
         ramp("rub_brain_lime", "#9ac850", dark=3, light=2), ramp("rub_brain_teal", "#40b8a8", dark=3, light=2),
         ramp("rub_brain_orange", "#e8904a", dark=3, light=2)]
GRASS = [ramp("rub_grass", "#5aa040", dark=3, light=2), ramp("rub_grass2", "#7ab048", dark=3, light=2),
         ramp("rub_grass3", "#3e8a54", dark=3, light=2)]
BLEACH = ramp("rub_bleach", "#e4e8ec", dark=3, light=1)


def brain_mound(size, seed, rmp=None):
    """Brain coral: a low dome folded into meandering grooves."""
    rnd = random.Random(seed)
    rmp = rmp or BRAIN[rnd.randrange(len(BRAIN))]
    w, h = {"s": (8, 5), "m": (12, 6), "l": (15, 8)}[size]
    cv = Canvas(w, h + 1)
    for y in range(h + 1):
        for x in range(w):
            dx, dy = (x + 0.5 - w / 2) / (w / 2), (y + 0.5 - (h + 0.6)) / h
            if dx * dx + dy * dy <= 1.0:
                cv.set(x, y, rmp[2])
    ph, fr = rnd.uniform(0, 6), rnd.uniform(0.9, 1.3)
    for y in range(h + 1):
        for x in range(w):
            if cv.get(x, y)[3] and abs(math.sin(x * fr + math.sin(y * 1.3 + ph) * 1.8 + y * 0.7)) < 0.38:
                cv.set(x, y, rmp[0])
    shade.light(cv, (-1, -1), hi=1, lo=1)
    return shade.outline(cv, darken=3)


def grass_clump(size, seed):
    """Sea grass: a clump of long ribbon blades leaning with the current."""
    rnd = random.Random(seed)
    w, h = {"s": (7, 11), "m": (11, 14), "l": (15, 17)}[size]
    cv = Canvas(w, h)
    lean = rnd.uniform(-0.25, 0.25)
    for i in range(3 + w // 3):
        rmp = GRASS[rnd.randrange(len(GRASS))]
        x0 = rnd.uniform(1, w - 2)
        L = rnd.uniform(h * 0.55, h - 1)
        bend = rnd.uniform(-1.2, 1.2)
        for k in range(int(L)):
            t = k / max(1.0, L)
            x = x0 + (lean + bend * t) * k * 0.6
            col = rmp[4] if t > 0.8 else (rmp[3] if t > 0.4 else rmp[2])
            cv.set(int(round(min(max(x, 0), w - 1))), h - 1 - k, col)
    return shade.outline(cv, darken=3)


GRASS_SHADE = {"yellow": [ramp("sg_yellow", "#b4a848", dark=3, light=2), ramp("sg_yellow2", "#c8b858", dark=3, light=2)],
               "green": [ramp("sg_green", "#4e9a40", dark=3, light=2), ramp("sg_green2", "#6aae48", dark=3, light=2)],
               "brown": [ramp("sg_brown", "#8a6838", dark=3, light=2), ramp("sg_brown2", "#a07a40", dark=3, light=2)]}
GRASS_TALL = {1: (6, 8), 2: (12, 16), 3: (19, 24), 4: (26, 31)}     # blocks tall -> blade length range (px)


def seagrass(seed, shade, tall):
    """Sea grass tuft: fine 1 px blades, long and loose, for the swaying grass layer (mat "grass")."""
    rnd = random.Random(seed)
    lo, hi = GRASS_TALL[tall]
    h = hi + 1
    w = 11
    cv = Canvas(w, h)
    lean = rnd.uniform(-0.12, 0.12)
    for i in range(rnd.randint(4, 6) + tall):
        rmp = GRASS_SHADE[shade][rnd.randrange(2)]
        x0 = rnd.uniform(2, w - 3)
        L = rnd.uniform(lo * 0.6, hi) if i else hi
        bend = rnd.uniform(-0.35, 0.35) / max(1, tall * 0.6)
        for k in range(int(L)):
            t = k / L
            x = x0 + (lean + bend * t * t) * k
            col = rmp[1] if t < 0.2 else (rmp[2] if t < 0.65 else rmp[3])
            cv.set(int(round(min(max(x, 0), w - 1))), h - 1 - k, col)
    return cv


def bleached(size, seed):
    """Bleached coral: white staghorn branches and a pale brain chunk, dead but still standing."""
    rnd = random.Random(seed)
    w, h = {"s": (8, 10), "m": (13, 12), "l": (17, 14)}[size]
    cv = Canvas(w, h)

    def branch(x, y, a, L, d):
        for k in range(int(L)):
            xx, yy = int(round(x + math.cos(a) * k)), int(round(y + math.sin(a) * k))
            if 0 <= xx < w and 0 <= yy < h:
                cv.set(xx, yy, BLEACH[3] if k < L - 1 else BLEACH[4])
                if d == 2 and 0 <= xx + 1 < w:
                    cv.set(xx + 1, yy, BLEACH[2])            # thicker trunk
        ex, ey = x + math.cos(a) * L, y + math.sin(a) * L
        if d > 0:
            for da in (-0.55, 0.5):
                branch(ex, ey, a + da + rnd.uniform(-0.15, 0.15), L * 0.65, d - 1)
    for i in range(1 if size == "s" else 2):
        branch(w * (0.5 if size == "s" else 0.3 + 0.4 * i) + rnd.uniform(-1, 1), h - 1,
               -math.pi / 2 + rnd.uniform(-0.3, 0.3), h * 0.45, 2)
    if size != "m":                                                   # a pale brain chunk at its foot
        bm = brain_mound("s", seed + 5, BLEACH)
        cv.paste(bm, w - bm.w, h - bm.h)
    shade.light(cv, (-1, -1), hi=1, lo=1)
    return shade.outline(cv, darken=3)


## mat -> [(painter, size)] mixed in with that mat's piles
LIVING = {"sand": [(brain_mound, "s"), (brain_mound, "m")],
          "coral": [(brain_mound, "m"), (brain_mound, "l")]}
LIVING_DESC = {brain_mound: "Brain coral mound, its surface folded into grooves.",
               grass_clump: "A clump of sea grass leaning in the current.",
               bleached: "Bleached white coral: dead staghorn and brain coral, still standing."}


def blob(cv, cx, cy, rx, ry, c, rnd, jag=0.12):
    for y in range(cv.h):
        for x in range(cv.w):
            dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            if dx * dx + dy * dy <= 1 + rnd.uniform(-jag, jag):
                cv.set(x, y, c)


def chunk(cv, cx, cy, r, c, rnd):
    """Angular rock: a jittered polygon."""
    n = rnd.randint(5, 7)
    pts = []
    for i in range(n):
        a = i / n * math.tau + rnd.uniform(-0.3, 0.3)
        rr = r * rnd.uniform(0.7, 1.15)
        pts.append((cx + math.cos(a) * rr * 1.2, cy + math.sin(a) * rr * 0.8))
    cv.poly(pts, c)


def wreck_pile(size, seed):
    """Wreck rubble: breakable crates, barrels and plank heaps."""
    from art.decor import wreck_decor as wd
    rnd = random.Random(seed)
    w, h = SIZES[size]
    cv = Canvas(w, 11)
    if size == "s":
        cv.paste(wd.crate(8, 8, seed, broken=rnd.random() < 0.4) if seed % 2 else wd.barrel(8, 10, seed), 0, 11 - (8 if seed % 2 else 10))
    elif size == "m":
        cv.paste(wd.barrel(7, 9, seed), 0, 2)
        cv.paste(wd.crate(6, 6, seed + 1), 6, 5)
    else:
        cv.paste(wd.crate(9, 9, seed, broken=True), 0, 2)
        cv.paste(wd.plank(9, 2, seed), 7, 9)
        cv.paste(wd.barrel(7, 8, seed + 2, broken=True), 9, 3)
    shade.light(cv, (-1, -1), hi=1, lo=1)
    return shade.outline(cv, darken=3).trim()


def pile(mat, size, seed):
    if mat == "wreck":
        return wreck_pile(size, seed)
    rnd = random.Random(seed)
    w, h = SIZES[size]
    cv = Canvas(w, h + 1)
    base = h + 0.5
    if mat == "sand":
        blob(cv, w / 2, base, w / 2 - 0.3, h * 0.75, sand[2], rnd, 0.08)       # mound
        for _ in range(w // 4):
            blob(cv, rnd.uniform(2, w - 2), base - rnd.uniform(0, h * 0.4), rnd.uniform(1, 2), 1.2,
                 hsand[2], rnd)
        for _ in range(1 + w // 8):                                             # shells / pebbles
            x, y = rnd.randint(1, w - 3), rnd.randint(max(1, h - 4), h - 1)
            if rnd.random() < 0.6:
                cv.set(x, y, shell[2]); cv.set(x + 1, y, shell[3]); cv.set(x, y - 1, shell[3])
            else:
                cv.set(x, y, hsand[1])
    elif mat == "stone":
        n = 2 + w // 4
        for i in range(n):                                   # bottom row, then a few on top
            r = rnd.uniform(1.6, 2.4) * (1.15 if size == "l" else 1.0)
            x = (i + 0.5) / n * w + rnd.uniform(-1, 1)
            chunk(cv, min(max(x, r), w - r), base - r * 0.8, r, stone[rnd.randint(1, 2)], rnd)
        for _ in range(max(1, w // 6)):
            r = rnd.uniform(1.4, 2.0)
            chunk(cv, rnd.uniform(w * 0.3, w * 0.7), base - h * 0.55, r, stone[rnd.randint(2, 3)], rnd)
    elif mat == "coral":
        for _ in range(1 + w // 5):
            r = rnd.uniform(1.4, 2.4)
            chunk(cv, rnd.uniform(r, w - r), base - r * 0.6, r, coral[rnd.randint(1, 3)], rnd)
        for _ in range(1 + w // 6):                                             # dead coral sticks
            x0 = rnd.uniform(1, w - 2)
            L = rnd.uniform(2, h - 1)
            a = rnd.uniform(-0.9, 0.9) - math.pi / 2
            cv.line(round(x0), h, round(x0 + math.cos(a) * L), round(h + math.sin(a) * L), bone[1])
    elif mat == "ice":                                                       # frozen rubble: ice chunks + frosted stones
        n = 2 + w // 4
        for i in range(n):
            r = rnd.uniform(1.4, 2.3)
            x = (i + 0.5) / n * w + rnd.uniform(-1, 1)
            col = icer[rnd.randint(2, 3)] if rnd.random() < 0.6 else frost[rnd.randint(1, 2)]
            chunk(cv, min(max(x, r), w - r), base - r * 0.8, r, col, rnd)
        for _ in range(max(1, w // 6)):
            chunk(cv, rnd.uniform(w * 0.3, w * 0.7), base - h * 0.55, rnd.uniform(1.2, 1.8), icer[3], rnd)
        for x in range(w):                                                  # frost dusting on the tops
            for y in range(h + 1):
                if cv.get(x, y)[3]:
                    if rnd.random() < 0.7:
                        cv.set(x, y, icer[4])
                    break
    elif mat == "dark":                                                      # darkstone shards, glowing bits
        n = 2 + w // 4
        for i in range(n):
            r = rnd.uniform(1.3, 2.2)
            x = (i + 0.5) / n * w + rnd.uniform(-1, 1)
            chunk(cv, min(max(x, r), w - r), base - r * 0.8, r, dark[rnd.randint(1, 2)], rnd)
        for _ in range(max(1, w // 6)):                                     # a jagged shard standing up
            x = rnd.randint(2, w - 3)
            L = rnd.randint(2, h)
            for k in range(L):
                cv.set(x, h - k, dark[3] if k < L - 1 else dark[4])
        for _ in range(rnd.randint(1, 2 if size == "l" else 1)):            # a glowing nub or crystal chip
            g = darkglow if rnd.random() < 0.6 else darkpink
            x = rnd.randint(1, w - 2)
            y = rnd.randint(max(1, h - 3), h - 1)
            cv.set(x, y, g[2], 0.9)
            cv.set(x, y - 1, g[3], 1.0)
    else:  # cave
        n = 2 + w // 4
        for i in range(n):
            r = rnd.uniform(1.4, 2.2)
            x = (i + 0.5) / n * w + rnd.uniform(-1, 1)
            chunk(cv, min(max(x, r), w - r), base - r * 0.8, r, cave[rnd.randint(1, 2)], rnd)
        for _ in range(max(1, w // 7)):
            chunk(cv, rnd.uniform(w * 0.3, w * 0.7), base - h * 0.5, 1.5, cave[3], rnd)
        if rnd.random() < 0.35:
            x = rnd.randint(2, w - 3)
            cv.set(x, h - 2, R.crystal[4], 0.9)
            cv.set(x, h - 3, R.crystal[5], 1.0)
    shade.light(cv, (-1, -1), hi=1, lo=1)
    return shade.outline(cv, darken=3)


VARIANTS = {"sand": ["s", "s", "m", "m", "l"], "stone": ["s", "s", "m", "m", "l"],
            "coral": ["s", "m", "m", "l"], "cave": ["s", "s", "m", "l"], "ice": ["s", "s", "m", "m", "l"],
            "wreck": ["s", "s", "s", "m", "l", "l"], "dark": ["s", "s", "m", "m", "l"]}
DESCS = {"sand": "Sandy rubble: a little mound with shells and pebbles. Sand and hardened sand floors.",
         "stone": "Stone rubble: loose reef-rock chunks. Reef rock floors.",
         "coral": "Coral rubble: broken coralstone and bleached coral sticks. Coralstone floors.",
         "cave": "Cave rubble: dark scree, sometimes with a glinting crystal. Cave floors.",
         "wreck": "Wreck rubble: old crates and barrels, some stove in. The Wrecks floors, decks and holds.",
         "dark": "Darkstone rubble: black glassy shards with tiny glowing chips. Dark Caverns floors.",
         "ice": "Frozen rubble: broken ice chunks and frost-dusted stones. Arctic Waters floors."}


def build():
    out, entries = {}, []
    for mat, sizes in VARIANTS.items():
        for i, sz in enumerate(sizes):
            name = f"rubble_{mat}_{i}"
            cv = pile(mat, sz, 7 + i * 131 + sum(map(ord, mat)) * 17)       # deterministic seed
            out[name] = cv
            EXPORT[name] = f"game/assets/decor/rubble/{name}.png"
            entries.append(dict(name=name, category="decor", kind="rubble", mat=mat, size=sz,
                                file=f"assets/decor/rubble/{name}.png", w=int(cv.w), h=int(cv.h),
                                glow=bool((cv.emit > 0).any()), desc=DESCS[mat] + " Breaks in one hit, drops nothing."))
    for mat, lst in LIVING.items():
        for i, (fn, sz) in enumerate(lst):
            name = f"rubble_{mat}_live_{i}"
            cv = fn(sz, 900 + i * 37 + sum(map(ord, mat)))
            out[name] = cv
            EXPORT[name] = f"game/assets/decor/rubble/{name}.png"
            entries.append(dict(name=name, category="decor", kind="rubble", mat=mat, size=sz,
                                file=f"assets/decor/rubble/{name}.png", w=int(cv.w), h=int(cv.h), glow=False,
                                desc=LIVING_DESC[fn] + " Breaks in one hit, drops nothing; grows back."))
    for shade in GRASS_SHADE:
        for tall in GRASS_TALL:
            for v in range(3):
                name = f"seagrass_{shade}_{tall}_{v}"
                cv = seagrass(400 + tall * 53 + v * 17 + sum(map(ord, shade)), shade, tall)
                out[name] = cv
                EXPORT[name] = f"game/assets/decor/rubble/{name}.png"
                entries.append(dict(name=name, category="decor", kind="rubble", mat="grass", size="s",
                                    shade=shade, tall=tall, file=f"assets/decor/rubble/{name}.png",
                                    w=int(cv.w), h=int(cv.h), glow=False,
                                    desc=f"Sea grass ({shade}, {tall} block{'s' if tall > 1 else ''} tall): fine blades "
                                         "swaying in the current, a layer over whatever else grows there. Thick in the "
                                         "Kelp Forest, patches on Reef sand. Breaks in one hit, drops nothing; grows back."))
    write_manifest("assets/decor/rubble/rubble.json", entries)
    W = sum(c.w + 3 for c in out.values()) + 4
    lin = Canvas(W, 14)
    x = 2
    for c in out.values():
        lin.paste(c, x, 13 - c.h)
        x += c.w + 3
    out["rubble_lineup"] = lin
    return out
