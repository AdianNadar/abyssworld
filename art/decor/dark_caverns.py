"""Dark Caverns dressing -> game/assets/decor/dark/*.png + dark_decor.json.

The Dark Caverns are the 60-block layer of darkstone under every biome's underground
(world.gd `_dark_fill` / `_dark_carve`). Everything here is black glassy stone or a
bioluminescent living thing: in the dark only the glow shows. No coral grows here.

kind (where world.gd places it):
  stal_dark    darkstone stalactites (some with a glowing drip on the tip) + ceiling rubble
  stalag_dark  darkstone stalagmites rising from the floor, glassy, the odd glowing fleck
  dark_glow    glowing plants: shroom clusters, bulb stalks, curled fronds, lantern pods, glow tufts
  dark_hang    things dangling from the roof: glowing vine strands with bulbs, drip pods
  julium       julium ore: pinkish-white gem crystals growing 1, 2 or 3 blocks tall on the darkstone
               floor (world.gd mines them with a tier 4+ tool: 1 Julium Crystal per block of
               height; they regrow). Drawn with pixelkit.gems like every crystal in the game.
  nest_eggs    the Dark Goliath's clutch (nest_eggs) and the broken clutch (nest_shells): drawn by
               nest.gd in the middle of each grouper nest (world.gd `_dark_nests`), never placed as decor
  nest_rock    lumpy nest-rock boulders with bones grown in (grouper nests)
  nest_bones   big fish skeletons left on the nest floor (grouper nests)
Glowing plants (dark_glow) and the dangling glow things (dark_hang) drop biog when broken, like
other glowing decor; the rock pieces drop nothing.
(Bone rubble down there reuses the Wrecks' bone_heap decor; stone rubble is rubble.py's `dark`.)
"""
import math
import random

from pixelkit import Canvas, ramp, shade, gems
from pixelkit.catalog import write_manifest

EXPORT = {}
REVIEW = ["dark_lineup"]

stone = ramp("dk_stone", "#34303f", dark=2, light=2, hue_shift=0.02)
glint = ramp("dk_glint", "#8a7cc0", dark=1, light=2)
stalk = ramp("dk_stalk", "#3a3450", dark=2, light=2)
vine = ramp("dk_vine", "#2c3a48", dark=2, light=2)
JULIUM = ramp("julium", "#d89cc4", dark=2, light=2)    # pinkish white gem (5 colours: rim .. tip)
GLOWS = {"cyan": ramp("dk_cyan", "#4ae8e0", dark=2, light=3),
         "violet": ramp("dk_violet", "#a26cff", dark=2, light=3),
         "magenta": ramp("dk_magenta", "#f05ad0", dark=2, light=3),
         "lime": ramp("dk_lime", "#a8ff5a", dark=2, light=3),
         "blue": ramp("dk_blue", "#4a90ff", dark=2, light=3)}


def finish(cv, light=True):
    if light:
        shade.light(cv, (-1, -1), hi=1, lo=1)
    return shade.outline(cv, darken=3, skip_emissive=True).trim()


def glow_dot(cv, x, y, g, big=False):
    """A glowing bead: bright core, softer rim (all emissive)."""
    cv.set(x, y, g[-1], 1.0)
    if big:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if cv.inb(x + dx, y + dy):
                cv.set(x + dx, y + dy, g[-2], 0.9)


# ------------------------------------------------------------------ julium
JULIUM_SHARDS = {                        # (x, height, half width, lean) back to front
    "short_0": (12, 6, [(3, 4, 1.3, -1.2), (9, 4, 1.2, 1.0), (6, 6, 2.0, 0.3)]),
    "short_1": (11, 6, [(8, 5, 1.3, 1.1), (4, 6, 1.8, -0.6), (7, 3, 1.0, 0.4)]),
    "tall_0": (13, 14, [(3, 8, 1.4, -1.6), (10, 9, 1.5, 1.4), (6, 14, 2.3, 0.3), (8, 5, 1.2, 0.8)]),
    "tall_1": (12, 14, [(9, 10, 1.6, 1.0), (4, 13, 2.1, -0.4), (6, 6, 1.2, 0.6), (2, 5, 1.0, -1.0)]),
    "large_0": (15, 22, [(3, 11, 1.6, -1.8), (12, 13, 1.7, 1.6), (7, 22, 2.8, 0.2), (10, 7, 1.3, 1.0),
                         (4, 6, 1.1, -0.8)]),
    "large_1": (14, 22, [(10, 15, 1.9, 1.2), (5, 21, 2.6, -0.5), (2, 8, 1.2, -1.4), (8, 7, 1.3, 0.7),
                         (12, 6, 1.0, 1.5)]),
}


def julium(name):
    """A cluster of pinkish-white julium shards (glowing faintly), outlined."""
    w, h, shards = JULIUM_SHARDS[name]
    cv = gems.cluster(w, h, JULIUM, shards, emit=0.55)
    return shade.outline(cv, darken=3).trim()


# ------------------------------------------------------------------ rock
def stalactite(seed, h, w, drip=None):
    """A tapering darkstone stalactite hanging from its top edge; `drip` = a glow ramp for a
    glowing droplet on the tip."""
    rnd = random.Random(seed)
    cv = Canvas(w + 2, h + 3)
    cx = (w + 1) / 2 + rnd.uniform(-0.6, 0.6)
    for y in range(h):
        t = y / h
        half = (w / 2) * (1 - t) ** 1.3 + 0.3
        bend = math.sin(t * 2.2 + seed) * 0.9 * t
        for x in range(cv.w):
            d = x - (cx + bend)
            if abs(d) <= half:
                c = stone[3] if d < -half * 0.35 else stone[2] if d < half * 0.4 else stone[1]
                if rnd.random() < 0.018:
                    c = glint[2]
                cv.set(x, y, c)
    if drip:
        tx = round(cx + math.sin(2.2 + seed) * 0.9)
        cv.set(tx, h, drip[-2], 0.9)
        cv.set(tx, h + 1, drip[-1], 1.0)
    return finish(cv, light=False)


def stalagmite(seed, h, w):
    """A darkstone stalagmite rising from the floor, glassy streaks, now and then a glowing fleck."""
    rnd = random.Random(seed)
    cv = Canvas(w + 2, h + 1)
    cx = (w + 1) / 2 + rnd.uniform(-0.5, 0.5)
    for y in range(h + 1):
        t = (h - y) / h                                  # 0 at the floor, 1 at the tip
        half = (w / 2) * (1 - t) ** 1.15 + 0.3
        bend = math.sin(t * 2.0 + seed) * 0.7 * t
        for x in range(cv.w):
            d = x - (cx + bend)
            if abs(d) <= half:
                c = stone[3] if d < -half * 0.35 else stone[2] if d < half * 0.4 else stone[1]
                if rnd.random() < 0.018:
                    c = glint[2]
                cv.set(x, y, c)
    for _ in range(h // 6):                               # rings where it grew
        y = rnd.randint(2, h - 1)
        for x in range(cv.w):
            if cv.get(x, y)[3]:
                cv.set(x, y, stone[0] if rnd.random() < 0.5 else stone[1])
    if rnd.random() < 0.6:
        g = GLOWS[rnd.choice(["cyan", "violet", "blue"])]
        y = rnd.randint(h // 2, h - 1)
        xs = [x for x in range(cv.w) if cv.get(x, y)[3]]
        if xs:
            glow_dot(cv, rnd.choice(xs), y, g)
    return finish(cv, light=False)


def ceiling_rubble(seed):
    rnd = random.Random(seed)
    cv = Canvas(16, 9)
    for i in range(4):
        x, y = rnd.uniform(3, 12), rnd.uniform(1, 3)
        cv.ellipse(round(x), round(y), rnd.randint(2, 3), rnd.randint(1, 2), stone[2 if i % 2 else 1])
    for i in range(2):
        x = rnd.randint(4, 11)
        cv.line(x, 3, x + rnd.randint(-1, 1), 5 + rnd.randint(0, 2), stone[1])
    cv.set(rnd.randint(4, 11), 2, glint[3])
    return finish(cv)


# ------------------------------------------------------------------ glowing plants
def shroom_cluster(seed, g):
    """Thin pale stalks topped with glowing caps, the biggest in the middle."""
    rnd = random.Random(seed)
    cv = Canvas(15, 16)
    for i, (x, h, r) in enumerate(((7, 12, 3), (3, 7, 2), (11, 8, 2), (5, 4, 1), (10, 4, 1))):
        x += rnd.randint(-1, 1)
        cv.line(x, 15, x, 15 - h, stalk[3])
        top = 15 - h
        for dx in range(-r, r + 1):
            cv.set(x + dx, top, g[3], 0.8)
            if abs(dx) < r:
                cv.set(x + dx, top - 1, g[4], 0.9)
        if r >= 2:
            cv.set(x, top - 2, g[-1], 1.0)
        cv.set(x - r, top + 1, g[2], 0.6)                 # gills / dripping rim
        cv.set(x + r, top + 1, g[2], 0.6)
    return finish(cv, light=False)


def bulb_stalk(seed, g, h):
    """A tall wavering stalk with glowing bulbs hanging off it on short threads."""
    rnd = random.Random(seed)
    cv = Canvas(13, h + 2)
    ph = rnd.uniform(0, 6)
    prev = None
    for y in range(h, 0, -1):
        x = round(6 + math.sin(y * 0.18 + ph) * 1.6)
        cv.set(x, y, stalk[2] if y % 3 else stalk[3])
        if prev and abs(prev - x) > 1:
            cv.set((prev + x) // 2, y, stalk[2])
        prev = x
        if y < h - 3 and y % 5 == 0:
            side = 1 if (y // 5) % 2 else -1
            cv.set(x + side, y + 1, stalk[1])
            glow_dot(cv, x + side * 2, y + 2, g, big=True)
    glow_dot(cv, round(6 + math.sin(ph) * 1.6), 1, g, big=True)
    return finish(cv, light=False)


def curl_frond(seed, g):
    """Dark fronds whose curled tips glow."""
    rnd = random.Random(seed)
    cv = Canvas(15, 14)
    for i in range(3):
        bx = 4 + i * 3 + rnd.randint(-1, 1)
        h = rnd.randint(8, 12)
        lean = rnd.uniform(-0.25, 0.25)
        x, y = bx, 13
        for k in range(h):
            cv.set(round(x), y, vine[2] if k % 2 else vine[3])
            x += lean
            y -= 1
        cx, cy = round(x), y
        for a in range(7):                               # the curl
            ang = a * 0.9
            rr = 2.2 - a * 0.25
            cv.set(round(cx + math.cos(ang) * rr), round(cy + 1 + math.sin(ang) * rr), g[3 if a < 4 else 4], 0.9)
        cv.set(cx, cy + 1, g[-1], 1.0)
    return finish(cv, light=False)


def lantern_pod(seed, g):
    """A fat closed pod on a short stem, light leaking out of its seams."""
    rnd = random.Random(seed)
    cv = Canvas(11, 15)
    cv.line(5, 14, 5, 10, stalk[2])
    cv.ellipse(5, 6, 4, 5, stalk[2])
    cv.ellipse(4, 5, 2, 3, stalk[3])
    for y in range(2, 11):                               # glowing seams
        for x in (3, 5, 7):
            if cv.get(x, y)[3] and (y + x) % 2 == 0:
                cv.set(x, y, g[3], 0.8)
    cv.set(5, 6, g[-1], 1.0)
    cv.set(5, 5, g[-2], 0.9)
    for dx in (-2, 2):
        cv.line(5, 13, 5 + dx * 2, 14, stalk[1])          # roots
    return finish(cv)


def glow_tuft(seed, g):
    """A low tuft of thin dark blades with glowing tips."""
    rnd = random.Random(seed)
    cv = Canvas(13, 9)
    for i in range(6):
        x = 1 + i * 2 + rnd.randint(0, 1)
        h = rnd.randint(4, 8)
        lean = rnd.choice((-1, 0, 1))
        cv.line(x, 8, x + lean, 8 - h, vine[2 + i % 2])
        cv.set(x + lean, 8 - h, g[-1] if i % 2 else g[3], 1.0 if i % 2 else 0.8)
    return finish(cv, light=False)


# ------------------------------------------------------------------ dangling
def glow_vine(seed, g, h):
    """A strand dangling from the roof, beaded with glowing bulbs, a big one at the end."""
    rnd = random.Random(seed)
    cv = Canvas(9, h + 4)
    ph = rnd.uniform(0, 6)
    for y in range(h):
        x = round(4 + math.sin(y * 0.2 + ph) * 1.3 * (y / h))
        cv.set(x, y, vine[2] if y % 4 else vine[3])
        if y > 3 and y % 6 == 0:
            glow_dot(cv, x + (1 if (y // 6) % 2 else -1), y, g)
    ex = round(4 + math.sin(h * 0.2 + ph) * 1.3)
    cv.ellipse(ex, h + 1, 1, 2, g[3], emit=0.9)
    cv.set(ex, h + 1, g[-1], 1.0)
    return finish(cv, light=False)


def drip_pod(seed, g):
    """A cluster of translucent pods hanging from the roof, glowing from inside."""
    rnd = random.Random(seed)
    cv = Canvas(13, 16)
    for i, (x, L) in enumerate(((2, 6), (6, 12), (10, 8))):
        x += rnd.randint(0, 1)
        cv.line(x, 0, x, L - 3, vine[2])
        cv.ellipse(x, L, 1, 2, g[2], emit=0.7)
        cv.set(x, L - 1, g[-2], 0.9)
        cv.set(x, L, g[-1], 1.0)
    return finish(cv, light=False)


# ------------------------------------------------------------------ grouper nests
nest = ramp("nest_rock", "#3a2a34", dark=2, light=2, hue_shift=0.02)     # == sunken_terrain nestrock
bonec = ramp("nest_bone", "#b8ac90", dark=2, light=1)
EGG = ramp("goliath_egg", "#c88a6a", dark=2, light=3)                    # translucent amber-pink roe
EMBRYO = (40, 22, 34)


def nest_eggs():
    """The Dark Goliath's clutch: a heaped mound of big translucent amber eggs, each with a dark
    embryo and a glowing yolk, heaped in a bowl of nest rock and fish bones."""
    rnd = random.Random(808)
    cv = Canvas(46, 22)
    for i in range(18):                                  # the bowl: nest rock and bone shards
        x = rnd.uniform(2, 43)
        cv.ellipse(round(x), 19 + rnd.randint(0, 1), rnd.randint(2, 4), 2, nest[1 + i % 3])
    for i in range(6):
        x = rnd.randint(3, 40)
        cv.line(x, 19, x + rnd.randint(3, 5), 18 + rnd.randint(0, 2), bonec[2])
    eggs = []
    for row, (y, n, x0, x1) in enumerate(((16, 9, 5, 41), (12, 7, 9, 37), (8, 5, 13, 33), (4, 3, 18, 28))):
        for k in range(n):
            x = x0 + (x1 - x0) * (k + 0.5) / n + rnd.uniform(-1.2, 1.2)
            eggs.append((x, y + rnd.uniform(-0.8, 0.8), rnd.choice((3, 3, 4))))
    for (x, y, r) in eggs:                                 # back rows first: front eggs overlap them
        x, y = round(x), round(y)
        cv.ellipse(x, y, r, r, EGG[0])                                 # the skin's dark rim
        cv.ellipse(x, y, r - 1, r - 1, EGG[2], emit=0.3)
        cv.ellipse(x - 1, y - 1, max(1, r - 2), max(1, r - 2), EGG[3], emit=0.4)
        cv.set(x - 1, y - r + 1, EGG[-1], 0.7)                         # wet highlight
        if rnd.random() < 0.7:
            cv.set(x + 1, y + 1, EMBRYO)                               # the embryo curled inside
            cv.set(x, y + 1, EMBRYO)
            cv.set(x + 1, y, (230, 240, 200), 0.9)                     # its tiny eye catches the light
        else:
            cv.set(x, y, EGG[-1], 0.9)                                 # glowing yolk
    return finish(cv, light=False)


def nest_shells():
    """What is left of the clutch once broken: torn egg skins and spilled yolk glow in the bowl.
    They fill out into a new clutch after a day."""
    rnd = random.Random(809)
    cv = Canvas(46, 12)
    for i in range(18):
        x = rnd.uniform(2, 43)
        cv.ellipse(round(x), 9 + rnd.randint(0, 1), rnd.randint(2, 4), 2, nest[1 + i % 3])
    for i in range(6):
        x = rnd.randint(3, 40)
        cv.line(x, 9, x + rnd.randint(3, 5), 8 + rnd.randint(0, 2), bonec[2])
    for i in range(14):                                  # torn skins
        x, y = rnd.uniform(5, 40), rnd.uniform(4, 8)
        r = rnd.randint(2, 3)
        for a in range(10):
            ang = math.pi + a / 9 * math.pi * rnd.uniform(0.5, 1.0)
            cv.set(round(x + math.cos(ang) * r), round(y + math.sin(ang) * r * 0.8), EGG[2], 0.2)
    for i in range(5):                                   # spilled yolk, still faintly glowing
        cv.set(rnd.randint(8, 37), rnd.randint(7, 9), EGG[-2], 0.5)
    return finish(cv, light=False)


def nest_rock(seed, w, h):
    """A lumpy boulder of nest rock: dark fleshy stone with fish bones half grown into it."""
    rnd = random.Random(seed)
    cv = Canvas(w + 2, h + 2)
    for i in range(5):
        x = rnd.uniform(w * 0.3, w * 0.7)
        y = rnd.uniform(h * 0.45, h * 0.75)
        cv.ellipse(round(x), round(y), max(2, round(w * rnd.uniform(0.22, 0.34))), max(2, round(h * rnd.uniform(0.3, 0.45))),
                   nest[1 + i % 3])
    for y in range(h + 2):                                # sits flat on the floor
        for x in range(cv.w):
            if y >= h and cv.get(x, h - 1)[3]:
                cv.set(x, y, nest[1])
    for i in range(max(1, w // 6)):                       # bones grown into it
        x = rnd.randint(2, w - 3)
        y = rnd.randint(h // 3, h - 2)
        if cv.get(x, y)[3]:
            L = rnd.randint(2, 4)
            for k in range(L):
                if cv.get(x + k, y)[3]:
                    cv.set(x + k, y, bonec[2])
            cv.set(x + L - 1, y - 1, bonec[3])
    for i in range(3):                                    # pale pits
        x, y = rnd.randint(1, w), rnd.randint(1, h)
        if cv.get(x, y)[3]:
            cv.set(x, y, nest[0])
    return finish(cv)


def fish_bones(seed, n):
    """A big fish skeleton lying on the floor - a meal the Goliath left: skull, spine, ribs, tail."""
    rnd = random.Random(seed)
    cv = Canvas(n + 12, 12)
    y = 9
    flip = rnd.random() < 0.5
    cv.ellipse(5, y - 2, 4, 3, bonec[2])                  # skull
    cv.ellipse(5, y - 2, 2, 1, bonec[0])                  # eye socket
    cv.set(2, y, bonec[1]); cv.set(3, y + 1, bonec[1])    # jaw
    for x in range(9, n + 7):                             # spine
        cv.set(x, y - 1 + (1 if x % 7 == 0 else 0), bonec[3] if x % 2 else bonec[2])
    for x in range(10, n + 2, 3):                         # ribs
        L = round(4 * math.sin(math.pi * (x - 10) / max(1, n - 8))) + 1
        cv.line(x, y - 2, x + 1, y - 2 - L, bonec[2])
        cv.line(x, y, x + 1, y + 1, bonec[1])
    tx = n + 7                                            # tail fan
    cv.line(tx, y - 1, tx + 3, y - 4, bonec[2])
    cv.line(tx, y - 1, tx + 3, y + 1, bonec[2])
    cv.line(tx + 3, y - 4, tx + 3, y + 1, bonec[1])
    if flip:
        cv = cv.flip_x()
    return finish(cv)


def build():
    items = {}

    def add(name, cv, kind, desc, sway=0.0, front=False):
        items[name] = dict(cv=cv, kind=kind, desc=desc, sway=sway, front=front)

    for i, (h, w, drip) in enumerate(((10, 5, None), (18, 7, "cyan"), (28, 9, None), (36, 11, "violet"),
                                      (14, 6, "blue"))):
        add(f"stal_dark_{i}", stalactite(30 + i, h, w, GLOWS[drip] if drip else None), "stal_dark",
            "A darkstone stalactite hanging from the roof of the Dark Caverns"
            + (f", a {drip} glowing drop on its tip." if drip else "."))
    add("stal_dark_rubble", ceiling_rubble(7), "stal_dark", "Loose darkstone wedged under the roof of the Dark Caverns.")
    for i, (h, w) in enumerate(((8, 5), (14, 7), (22, 9), (32, 11), (12, 6))):
        add(f"stalag_dark_{i}", stalagmite(60 + i, h, w), "stalag_dark",
            "A darkstone stalagmite rising from the floor of the Dark Caverns.")
    for i, gn in enumerate(("cyan", "magenta", "lime")):
        add(f"dark_shroom_{i}", shroom_cluster(100 + i, GLOWS[gn]), "dark_glow",
            f"A cluster of pale-stalked mushrooms with {gn} glowing caps (Dark Caverns).", 0.3)
    for i, (gn, h) in enumerate((("violet", 26), ("cyan", 34), ("blue", 20))):
        add(f"dark_bulb_{i}", bulb_stalk(200 + i, GLOWS[gn], h), "dark_glow",
            f"A tall stalk hung with {gn} glowing bulbs (Dark Caverns).", 0.9)
    for i, gn in enumerate(("magenta", "cyan")):
        add(f"dark_frond_{i}", curl_frond(300 + i, GLOWS[gn]), "dark_glow",
            f"Dark fronds with {gn} glowing curled tips (Dark Caverns).", 0.7, front=True)
    for i, gn in enumerate(("lime", "violet")):
        add(f"dark_pod_{i}", lantern_pod(400 + i, GLOWS[gn]), "dark_glow",
            f"A fat closed pod, {gn} light leaking from its seams (Dark Caverns).", 0.2)
    for i, gn in enumerate(("cyan", "blue", "magenta")):
        add(f"dark_tuft_{i}", glow_tuft(500 + i, GLOWS[gn]), "dark_glow",
            f"A low tuft of dark blades with {gn} glowing tips (Dark Caverns).", 0.5, front=True)
    for i, (gn, h) in enumerate((("cyan", 14), ("violet", 24), ("lime", 34), ("blue", 20))):
        add(f"dark_vine_{i}", glow_vine(600 + i, GLOWS[gn], h), "dark_hang",
            f"A strand dangling from the roof, beaded with {gn} glowing bulbs (Dark Caverns).")
    for i, gn in enumerate(("magenta", "cyan")):
        add(f"dark_drip_{i}", drip_pod(700 + i, GLOWS[gn]), "dark_hang",
            f"Translucent pods hanging from the roof, glowing {gn} from inside (Dark Caverns).")

    for k in JULIUM_SHARDS:
        size = k.split("_")[0]
        text = {"short": "A small cluster of julium crystals: mine it with a Crab Axe or better for 1 Julium Crystal.",
                "tall": "A tall cluster of julium crystals (2 blocks): mine it with a Crab Axe or better for 2 Julium Crystals.",
                "large": "A great fully grown cluster of julium crystals (3 blocks): mine it with a Crab Axe or better "
                         "for 3 Julium Crystals."}[size]
        add(f"julium_{k}", julium(k), "julium", text + " Grows on darkstone in the Dark Caverns and grows back.")

    add("nest_eggs", nest_eggs(), "nest_eggs",
        "The Dark Goliath's clutch: a mound of big glowing amber eggs in the middle of a grouper nest. "
        "Break them and the Dark Goliath comes out of the dark to defend them. They grow back in a day.")
    add("nest_shells", nest_shells(), "nest_eggs",
        "A broken clutch of Dark Goliath eggs: torn skins and spilled yolk. A new clutch fills the bowl after a day.")
    for i, (w, h) in enumerate(((12, 8), (18, 11), (9, 6))):
        add(f"nest_rock_{i}", nest_rock(820 + i, w, h), "nest_rock",
            "A lumpy boulder of nest rock with fish bones grown into it (Dark Goliath nests).")
    for i, n in enumerate((18, 26, 12)):
        add(f"fish_bones_{i}", fish_bones(840 + i, n), "nest_bones",
            "The bare skeleton of a big fish on the floor of a grouper nest - something the Dark Goliath ate.")

    manifest, out = [], {}
    for name, it in items.items():
        cv = it["cv"]
        EXPORT[name] = f"game/assets/decor/dark/{name}.png"
        out[name] = cv
        manifest.append({"name": name, "category": "decor", "kind": it["kind"], "desc": it["desc"],
                         "file": f"assets/decor/dark/{name}.png", "w": int(cv.w), "h": int(cv.h),
                         "sway": it["sway"], "front": it["front"], "glow": bool((cv.emit > 0).any())})
    write_manifest("assets/decor/dark/dark_decor.json", manifest)

    W = sum(c.w + 3 for c in out.values()) + 3
    LH = max(c.h for c in out.values()) + 4
    lin = Canvas(W, LH)
    lin.rect(0, 0, W - 1, LH - 1, (10, 9, 16))
    x = 2
    for name, c in out.items():
        hang = items[name]["kind"] in ("stal_dark", "dark_hang")
        lin.paste(c, x, 1 if hang else LH - 1 - c.h)
        x += c.w + 3
    out["dark_lineup"] = lin
    return out
