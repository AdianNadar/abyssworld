"""Rocky Reef underground: the ancient arena's statues, broken marble and mussel stacks
-> game/assets/decor/ancient/ + ancient_decor.json.

kinds (placed by world.gd _rocky_under):
  ancient_crab   the great crab statue in the middle of the arena (hit it: the boss event's hook)
  ancient_fish   fish statues on column pedestals, whole or broken (arena, tunnels near it)
  ancient_stump  standing broken column stumps
  ancient_bits   fallen drums, a capital, marble chunks and a statue's head lying on the floor
  mussel         single mussels; stacked into clusters in the tunnels (hit one: the stack breaks)
  ancient_pillar tall fluted pillars standing behind the arena (background: never in the way), whole or broken
  ancient_lamp   marble braziers holding a pale glowing crystal (lit; arena and the way in)
  ancient_merfolk  merfolk statues of the drowned city: a guardian with a trident, a crowned king
                 holding a shell, a broken torso (lost-city ruins, world._ruin)
  ruin_rubble    heaps of broken sandstone brick from the fallen parts of the ruins
  gold_rubble    spilled gold coins among broken brick and a cracked gold plate (ruins only)
All marble is whitish with grey veins, cracked and chipped; mussels are dark blue-black.
"""
import random

from pixelkit import Canvas, ramp, shade
from pixelkit.catalog import write_manifest

EXPORT = {}
REVIEW = ["ancient_lineup"]

marble = ramp("an_marble", "#d2cec4", dark=4, light=1, hue_shift=0.01)
vein = ramp("an_vein", "#8a8c98", dark=2, light=1)
moss = ramp("an_moss", "#6c7a5a", dark=2, light=1)
mus = ramp("an_mussel", "#34406a", dark=2, light=3, hue_shift=0.02)
sand = ramp("an_sandstone", "#c8a26c", dark=3, light=2)                 # Mat.SANDSTONE bricks
gold = ramp("an_gold", "#d8a830", dark=3, light=2)
WHITE = (255, 255, 240)
M = marble[3]
MD = marble[2]
MDD = marble[1]
ML = marble[4]


def finish(cv, darken=3):
    shade.light(cv, (-1, -1), hi=1, lo=1)
    return shade.outline(cv, darken=darken).trim()


def cracks(cv, rr, n, x0=0, x1=None, y0=0, y1=None):
    """Thin dark cracks wandering across the filled pixels."""
    x1 = cv.w - 1 if x1 is None else x1
    y1 = cv.h - 1 if y1 is None else y1
    for _ in range(n):
        x, y = rr.randint(x0, x1), rr.randint(y0, y1)
        for _ in range(rr.randint(3, 7)):
            if cv.get(x, y)[3] > 0:
                cv.set(x, y, MDD)
            x += rr.choice((-1, 0, 1))
            y += rr.choice((0, 1, 1))


def veins(cv, rr, n):
    for _ in range(n):
        x, y = rr.randrange(cv.w), rr.randrange(cv.h)
        for _ in range(rr.randint(2, 5)):
            if cv.get(x, y)[3] > 0:
                cv.set(x, y, vein[1])
            x += rr.choice((-1, 1))
            y += rr.choice((-1, 0, 1))


def moss_spots(cv, rr, n):
    for _ in range(n):
        x, y = rr.randrange(cv.w), rr.randrange(cv.h)
        if cv.get(x, y)[3] > 0 and (y == 0 or cv.get(x, y - 1)[3] == 0):
            cv.set(x, y, moss[1])
            if cv.inb(x + 1, y) and cv.get(x + 1, y)[3] > 0:
                cv.set(x + 1, y, moss[2])


# ------------------------------------------------------------------ the great crab
def crab_statue():
    W, H = 64, 46
    cv = Canvas(W, H)
    # stepped plinth
    cv.rect(0, H - 4, W - 1, H - 1, MD)
    cv.rect(4, H - 8, W - 5, H - 5, M)
    for x in range(2, W - 2, 8):
        cv.line(x, H - 4, x, H - 1, MDD)
    cv.line(0, H - 4, W - 1, H - 4, ML)
    cv.line(4, H - 8, W - 5, H - 8, ML)
    # left half of the crab, mirrored
    half = Canvas(W, H)
    cx, cy = W // 2, H - 20
    half.ellipse(cx, cy, 17, 9, M)                       # carapace
    half.ellipse(cx, cy - 3, 13, 5, ML)                  # raised shell
    for k, (ax, ay, fx, fy) in enumerate(((cx - 13, cy + 3, cx - 22, cy + 11), (cx - 15, cy + 1, cx - 26, cy + 8),
                                          (cx - 16, cy - 2, cx - 28, cy + 4))):
        half.line(ax, ay, (ax + fx) // 2, ay - 2, MD)    # legs: knee up, foot down to the plinth
        half.line(ax, ay + 1, (ax + fx) // 2, ay - 1, MD)
        half.line((ax + fx) // 2, ay - 2, fx, H - 9, MD)
        half.line((ax + fx) // 2 + 1, ay - 2, fx + 1, H - 9, MD)
    half.line(cx - 12, cy - 4, cx - 20, cy - 14, M)       # raised arm
    half.line(cx - 11, cy - 4, cx - 19, cy - 14, M)
    half.line(cx - 12, cy - 3, cx - 19, cy - 13, M)
    half.ellipse(cx - 21, cy - 16, 5, 4, M)               # claw palm
    half.ellipse(cx - 22, cy - 17, 3, 2, ML)
    half.poly([(cx - 26, cy - 16), (cx - 28, cy - 26), (cx - 25, cy - 25), (cx - 22, cy - 18)], M)   # pincer
    half.poly([(cx - 20, cy - 18), (cx - 20, cy - 26), (cx - 17, cy - 23), (cx - 17, cy - 16)], M)   # thumb
    half.line(cx - 27, cy - 24, cx - 26, cy - 19, ML)
    half.line(cx - 4, cy - 8, cx - 5, cy - 13, MD)        # eye stalk
    half.set(cx - 5, cy - 14, MDD)
    half.set(cx - 6, cy - 14, MD)
    half = half.mirror_x(keep="left")
    cv.paste(half, 0, 0)
    for x in range(cx - 8, cx + 9, 4):                    # mouth / carapace ridges
        cv.set(x, cy + 4, MD)
    rr = random.Random(7)
    cracks(cv, rr, 6, 6, W - 7, 8, H - 10)
    veins(cv, rr, 10)
    for x in (cx + 18, cx + 19, cx + 20):                 # a chipped claw tip
        cv.set(x, cy - 23, (0, 0, 0, 0))
    moss_spots(cv, rr, 26)
    return finish(cv)


# ------------------------------------------------------------------ fish statues
def pedestal(cv, x0, top, w, h, rr):
    """A fluted column: capital, shaft, base."""
    cv.rect(x0 - 2, top, x0 + w + 1, top + 1, M)
    cv.rect(x0, top + 2, x0 + w - 1, top + h - 3, M)
    for x in range(x0 + 1, x0 + w - 1, 2):
        cv.line(x, top + 3, x, top + h - 4, MD)
    cv.rect(x0 - 2, top + h - 2, x0 + w + 1, top + h - 1, MD)
    cracks(cv, rr, 1, x0, x0 + w - 1, top + 2, top + h - 3)


def fish_statue(kind, seed):
    rr = random.Random(seed)
    cv = Canvas(20, 32)
    pedestal(cv, 7, 18, 6, 14, rr)
    if kind == "leap":                                    # a fish arching up out of the capital
        cv.poly([(10, 18), (7, 12), (8, 6), (11, 2), (13, 5), (13, 11), (12, 18)], M)
        cv.poly([(9, 18), (5, 20), (6, 16)], M)           # tail fanned on the capital
        cv.set(11, 5, MDD)
        cv.line(10, 9, 12, 9, MD)
        cv.poly([(13, 8), (16, 6), (14, 10)], MD)         # fin
    elif kind == "swim":                                  # a fish level on the capital
        cv.ellipse(10, 13, 7, 4, M)
        cv.poly([(3, 13), (0, 9), (0, 17)], M)
        cv.poly([(9, 9), (12, 6), (13, 9)], MD)
        cv.set(14, 12, MDD)
        cv.line(12, 15, 15, 15, MD)
    else:                                                 # broken: only the tail and a stump remain
        cv.poly([(9, 18), (8, 13), (11, 10), (12, 13), (11, 18)], M)
        cv.poly([(9, 18), (5, 20), (6, 16)], M)
        for x in range(8, 13):
            cv.set(x, 10 + (x % 2), (0, 0, 0, 0))
    veins(cv, rr, 3)
    moss_spots(cv, rr, 5)
    return finish(cv)


# ------------------------------------------------------------------ ruins
def stump(h, seed):
    rr = random.Random(seed)
    cv = Canvas(10, h + 2)
    cv.rect(0, h, 9, h + 1, MD)
    cv.rect(1, 2, 8, h - 1, M)
    for x in range(2, 8, 2):
        cv.line(x, 3, x, h - 1, MD)
    for x in range(1, 9):                                 # jagged broken top
        for y in range(0, rr.randint(1, 4)):
            cv.set(x, 2 + y, (0, 0, 0, 0))
    cracks(cv, rr, 2, 1, 8, 3, h - 1)
    moss_spots(cv, rr, 4)
    return finish(cv)


def drum(seed):
    rr = random.Random(seed)
    cv = Canvas(13, 7)
    cv.rect(0, 1, 10, 6, M)
    for y in (2, 4):
        cv.line(0, y, 10, y, MD)
    cv.ellipse(10, 3, 2, 3, ML)
    cv.set(10, 3, MD)
    cracks(cv, rr, 1)
    return finish(cv)


def capital(seed):
    rr = random.Random(seed)
    cv = Canvas(15, 6)
    cv.rect(2, 1, 12, 4, M)
    cv.ellipse(2, 3, 2, 2, M)
    cv.ellipse(12, 3, 2, 2, M)
    cv.set(2, 3, MD)
    cv.set(12, 3, MD)
    cv.line(4, 2, 10, 2, ML)
    cracks(cv, rr, 1)
    moss_spots(cv, rr, 3)
    return finish(cv)


def chunk(w, h, seed):
    rr = random.Random(seed)
    cv = Canvas(w + 2, h + 2)
    pts = [(1, h), (rr.randint(0, 2), rr.randint(1, h // 2 + 1)), (rr.randint(2, w // 2), 0),
           (w - rr.randint(0, 2), rr.randint(0, h // 2)), (w, h)]
    cv.poly(pts, M)
    veins(cv, rr, 1)
    return finish(cv)


def fish_head(seed):
    rr = random.Random(seed)
    cv = Canvas(10, 7)
    cv.poly([(0, 6), (2, 1), (6, 0), (9, 3), (8, 6)], M)
    cv.set(5, 2, MDD)
    cv.line(7, 4, 8, 4, MD)
    cracks(cv, rr, 1)
    return finish(cv)


# ------------------------------------------------------------------ mussels
MUSSELS = [
    """
.a..
abc.
abbc
abbc
abbb
.abb
..ab
""", """
..a.
.acb
abcb
abbb
abbb
abba
.aa.
""", """
.a...
abc..
abbc.
.abbc
.abbb
..abb
"""]


def mussel(i):
    cv = Canvas.from_ascii(MUSSELS[i], {"a": mus[0], "b": mus[2], "c": mus[4]})
    return shade.outline(cv, darken=2).trim()


def bg_pillar(h, broken, seed):
    """A tall fluted pillar for the arena's back wall: base, shaft with flutes, capital (or a
    jagged break). Drawn dimmer than the foreground marble so it reads as background."""
    rr = random.Random(seed)
    w = 20
    cv = Canvas(w + 6, h)
    top = 0
    if broken:
        top = rr.randint(h // 4, h // 2)
    for y in range(top + (0 if broken else 7), h - 6):           # the shaft, with 4 flutes
        for x in range(4, w + 2):
            k = (x - 4) % 5
            c = MDD if k == 0 else (MD if k in (1, 4) else M)
            cv.set(x, y, c)
    for y in range(h - 6, h):                                  # base: two steps
        x0 = 1 if y >= h - 3 else 2
        cv.rect(x0, y, w + 5 - x0, y, M if y % 3 else MD)
    if broken:                                                 # a jagged snapped top
        for x in range(4, w + 2):
            for y in range(top, top + rr.randint(0, 6)):
                cv.set(x, y, (0, 0, 0, 0))
    else:                                                      # capital: abacus + scrolls
        cv.rect(0, 0, w + 5, 2, M)
        cv.rect(2, 3, w + 3, 6, MD)
        for sx in (2, w + 3):
            cv.set(sx, 4, ML); cv.set(sx, 5, MDD)
    cracks(cv, rr, 4, 4, w + 2, top + 4, h - 8)
    moss_spots(cv, rr, 6)
    cv = finish(cv)
    cv.px[:, :, :3] = (cv.px[:, :, :3] * 0.74).astype(cv.px.dtype)   # set back: dimmer
    return cv


def lamp(seed):
    """A marble brazier on a short fluted stand, holding a glowing pale-blue crystal."""
    rr = random.Random(seed)
    cv = Canvas(14, 24)
    cv.rect(3, 21, 10, 23, MD)                                 # foot
    cv.rect(5, 11, 8, 20, M)                                   # stem
    for y in range(11, 21):
        cv.set(6, y, MDD)
    cv.poly([(1, 7), (12, 7), (10, 11), (3, 11)], M)           # bowl
    cv.line(1, 7, 12, 7, ML)
    glow = ramp("an_lamp", "#9ad8ff", dark=1, light=2)
    cv.poly([(5, 7), (8, 7), (7.5, 1), (6.5, 0), (5.5, 2)], glow[1], emit=0.9)   # crystal flame
    cv.set(6, 3, glow[2], emit=1.0); cv.set(6, 5, glow[3], emit=1.0)
    cracks(cv, rr, 1, 3, 10, 12, 22)
    return finish(cv)


# ------------------------------------------------------------------ the drowned city (lost-city ruins)
def merfolk_statue(kind, seed):
    """A marble merfolk on a fluted pedestal: "guardian" (trident), "king" (crown, shell), "broken"."""
    rr = random.Random(seed)
    cv = Canvas(22, 44)
    pedestal(cv, 8, 34, 6, 10, rr)
    if kind == "broken":                                  # only the tail and half a torso remain
        cv.poly([(9, 34), (8, 28), (10, 22), (13, 22), (14, 28), (13, 34)], M)
        cv.poly([(8, 34), (4, 36), (6, 31)], M)
        cv.poly([(14, 34), (18, 36), (16, 31)], MD)
        cv.rect(9, 17, 13, 21, M)
        for x in range(9, 14):
            for y in range(17, 17 + rr.randint(1, 3)):
                cv.set(x, y, (0, 0, 0, 0))
    else:
        cv.poly([(9, 34), (8, 28), (9, 22), (13, 22), (14, 28), (13, 34)], M)   # tail
        cv.poly([(8, 34), (4, 36), (6, 31)], M)                                  # fluke
        cv.poly([(14, 34), (18, 36), (16, 31)], MD)
        for y in (25, 28, 31):                                                   # scales
            cv.line(10, y, 12, y, MD)
        cv.rect(9, 13, 13, 21, M)                                                # torso
        cv.line(10, 14, 10, 20, ML)
        cv.ellipse(11, 9, 3, 3, M)                                               # head
        cv.line(8, 9, 7, 15, MD)                                                 # hair
        cv.line(14, 9, 15, 15, MD)
        if kind == "guardian":
            cv.line(17, 1, 17, 33, MDD)                                          # trident
            for x in (15, 17, 19):
                cv.line(x, 1, x, 4, MDD)
            cv.line(15, 4, 19, 4, MDD)
            cv.line(13, 15, 16, 12, M)                                           # arm to it
            cv.line(9, 15, 7, 21, M)
        else:                                                                    # king: crown + shell
            for x in (8, 10, 12, 14):
                cv.line(x, 4, x, 6, MD)
            cv.line(8, 6, 14, 6, MD)
            cv.ellipse(11, 18, 3, 2, ML)
            cv.line(9, 15, 9, 18, M)
            cv.line(13, 15, 13, 18, M)
    veins(cv, rr, 3)
    cracks(cv, rr, 2, 8, 14, 10, 30)
    moss_spots(cv, rr, 6)
    return finish(cv)


def brick_heap(seed, w=16):
    """Broken sandstone bricks piled where a wall or roof came down."""
    rr = random.Random(seed)
    cv = Canvas(w + 2, 10)
    x = 1
    while x < w - 2:
        bw, bh = rr.randint(3, 5), rr.randint(2, 3)
        y = 9 - bh - (rr.randint(0, 3) if 3 < x < w - 5 else 0)
        cv.rect(x, y, x + bw - 1, y + bh - 1, sand[rr.randint(2, 3)])
        cv.line(x, y, x + bw - 2, y, sand[4])
        if rr.random() < 0.5:
            cv.set(x + 1, y + bh - 1, sand[1])
        x += bw - rr.randint(0, 1)
    return finish(cv)


def gold_heap(seed, w=18):
    """Gold coins spilled through broken brick, a cracked gold plate sticking out, glints."""
    rr = random.Random(seed)
    cv = Canvas(w + 2, 11)
    for x in range(1, w + 1):                                    # the coin spill
        top = 9 - int(4 * max(0.0, 1 - abs(x - w / 2 - 1) / (w / 2)) ** 0.8)
        for y in range(top, 10):
            cv.set(x, y, gold[2 + (x * 3 + y * 5 + seed) % 3])
    for _ in range(2):                                           # broken bricks through it
        bx = rr.randint(1, w - 5)
        cv.rect(bx, 7, bx + 3, 9, sand[3])
        cv.line(bx, 7, bx + 2, 7, sand[4])
    px = rr.randint(w // 3, w // 2)                              # a cracked gold plate, on edge
    cv.poly([(px, 9), (px + 1, 2), (px + 5, 3), (px + 6, 9)], gold[3])
    cv.line(px + 3, 3, px + 2, 8, gold[1])
    for _ in range(3):
        gx, gy = rr.randint(3, w - 2), rr.randint(6, 9)
        cv.set(gx, gy, WHITE, emit=1.0)
    return finish(cv)


def build():
    items = {}

    def add(name, cv, kind, desc):
        items[name] = dict(cv=cv, kind=kind, desc=desc)

    add("crab_statue", crab_statue(), "ancient_crab",
        "A great marble crab rearing on a stepped plinth in the heart of the buried arena, claws raised. "
        "Something stirs when it is struck.")
    add("fish_statue_0", fish_statue("leap", 1), "ancient_fish", "A marble fish leaping from a fluted column.")
    add("fish_statue_1", fish_statue("swim", 2), "ancient_fish", "A marble fish lying level on its column, worn smooth.")
    add("fish_statue_2", fish_statue("broken", 3), "ancient_fish", "A fish statue snapped off at the tail; only its column and fin remain.")
    add("column_stump_0", stump(12, 4), "ancient_stump", "The broken stump of an ancient fluted column.")
    add("column_stump_1", stump(18, 5), "ancient_stump", "A taller broken column, its top shattered.")
    add("marble_drum", drum(6), "ancient_bits", "A fallen column drum lying on its side.")
    add("marble_capital", capital(7), "ancient_bits", "A toppled column capital with curled ends.")
    add("marble_chunk_0", chunk(6, 4, 8), "ancient_bits", "A broken lump of marble.")
    add("marble_chunk_1", chunk(8, 5, 9), "ancient_bits", "A broken lump of marble.")
    add("marble_chunk_2", chunk(4, 3, 10), "ancient_bits", "A small marble fragment.")
    add("fish_head", fish_head(11), "ancient_bits", "The head of a fish statue, broken off and lying in the silt.")
    add("pillar_bg_0", bg_pillar(120, False, 21), "ancient_pillar", "A tall fluted marble pillar on the arena's back wall, still standing.")
    add("pillar_bg_1", bg_pillar(104, False, 22), "ancient_pillar", "A fluted marble pillar on the arena's back wall.")
    add("pillar_bg_2", bg_pillar(110, True, 23), "ancient_pillar", "A broken pillar on the arena's back wall, snapped off partway up.")
    add("marble_lamp", lamp(24), "ancient_lamp", "An ancient marble brazier holding a pale glowing crystal: it still lights the arena.")
    add("merfolk_statue_0", merfolk_statue("guardian", 31), "ancient_merfolk",
        "A marble merfolk guardian of the drowned city, trident in hand.")
    add("merfolk_statue_1", merfolk_statue("king", 32), "ancient_merfolk",
        "A crowned merfolk king carved in marble, holding a shell to his chest.")
    add("merfolk_statue_2", merfolk_statue("broken", 33), "ancient_merfolk",
        "A broken merfolk statue: only the tail and half the body still stand.")
    for i, w in enumerate((12, 16, 20)):
        add(f"ruin_rubble_{i}", brick_heap(41 + i, w), "ruin_rubble", "Broken sandstone bricks from a fallen wall of the drowned city.")
    for i, w in enumerate((14, 18, 24)):
        add(f"gold_rubble_{i}", gold_heap(51 + i, w), "gold_rubble",
            "Gold coins spilled through the broken bricks of a drowned city, a cracked gold plate among them.")
    for i in range(3):
        add(f"mussel_{i}", mussel(i), "mussel", "A blue-black mussel, one of a whole stack clinging to the tunnel rock.")

    manifest, out = [], {}
    for name, it in items.items():
        cv = it["cv"]
        EXPORT[name] = f"game/assets/decor/ancient/{name}.png"
        out[name] = cv
        manifest.append({"name": name, "category": "decor", "kind": it["kind"], "desc": it["desc"],
                         "file": f"assets/decor/ancient/{name}.png", "w": int(cv.w), "h": int(cv.h),
                         "sway": 0.0, "front": False, "glow": bool((cv.emit > 0).any())})
    write_manifest("assets/decor/ancient/ancient_decor.json", manifest)
    W = sum(c.w + 3 for c in out.values()) + 4
    H = max(c.h for c in out.values()) + 4
    lin = Canvas(W, H)
    x = 2
    for c in out.values():
        lin.paste(c, x, H - 2 - c.h)
        x += c.w + 3
    out["ancient_lineup"] = lin
    return out
