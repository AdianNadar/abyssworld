"""Plant-mush farming (imported by items.py, which owns the item manifest: run
`py draw.py art/items/items.py`).

  green_cracker   snack pressed from 20 algae (Snacked 1 min)
  kelp_seed       1 in 10 broken kelp drops one; ammo-slot item; planted on any sand or plant mush
  bone            bonefish drop one 1 time in 20; crafts 3 bonemeal by hand
  bonemeal        click a growing kelp seedling: it shoots up to full height at once (capped by
                  the first block above it, farm.gd `bonemeal`)
  algae_vat       2 x 3 crafting station: a glass fermenting vat on a metal base, 3 progress
                  lights on its lid (the liquid, motes and lit lights are drawn by vat.gd)
World art (assets/items/farm/): kelp_seedling (a planted seed) and algae_crust (4 variants,
10 x 4 each: the green crust on every open plant-mush top)."""
from pixelkit import Canvas, ramp, shade

algae = ramp("farm_algae", "#4c9a3a", dark=2, light=2)
cracker = ramp("farm_cracker", "#5e9a36", dark=2, light=2, hue_shift=0.02)
seedr = ramp("farm_seed", "#7a6a3a", dark=2, light=2)
sprout = ramp("farm_sprout", "#5cae3a", dark=2, light=2)
boner = ramp("farm_bone", "#e2d8c0", dark=3, light=1)
metal = ramp("farm_metal", "#7c8894", dark=2, light=2)
glass = ramp("farm_glass", "#a8d8e0", dark=2, light=2)
bulb_off = (40, 70, 46)
bulb_on = (150, 255, 120)
WATER = (60, 150, 90)

GREEN_CRACKER = """
..aaaaaaaa..
.abbbbbbbba.
abWbbcbbcbba
abbcbbbbbbba
abbbbbcbWbba
abcbbbbbbcba
abbbWbbcbbba
abbbbbbbbbba
.abbcbbbbba.
..aaaaaaaa..
"""
KELP_SEED = """
....g...
...gk...
..aab...
.abbcb..
.abWcb..
.abbbb..
..abb...
...a....
"""
BONE = """
.........aa.
........abba
.......abWba
......abbaa.
.....abba...
....abba....
...abba.....
..abba......
.aabba......
abWba.......
abba........
.aa.........
"""
BONEMEAL = """
.....aa.....
....abWa....
...abbbba...
..abcbbWba..
..abbbbcba..
.abWbbbbbba.
.abbbcbbWba.
abbbbbbbcbba
aaaaaaaaaaaa
"""


def icons(icon):
    """item id -> icon canvas (icon = items.py's ascii -> outlined canvas)."""
    return {
        "green_cracker": icon(GREEN_CRACKER, {"a": cracker[0], "b": cracker[2], "c": cracker[1], "W": cracker[4]}),
        "kelp_seed": icon(KELP_SEED, {"a": seedr[0], "b": seedr[2], "c": seedr[1], "W": seedr[4],
                                      "g": sprout[2], "k": sprout[3]}),
        "bone": icon(BONE, {"a": boner[1], "b": boner[3], "W": boner[4]}),
        "bonemeal": icon(BONEMEAL, {"a": boner[1], "b": boner[3], "c": boner[2], "W": boner[4]}),
    }


def _px(cv, x, y, c, a=255, emit=None):
    cv.set(x + 1, y + 1, tuple(c[:3]) + (a,), emit)


def vat(full):
    """16 x 24 (+1 px outline): a cylindrical glass fermenting vat standing on a metal base,
    two metal hoops round it, a lid with three progress bulbs. full=True (the icon): green
    liquid inside and all three bulbs lit."""
    cv = Canvas(18, 26)
    # bulbs + lid
    for bx in (2, 7, 12):
        for (dx, dy) in ((0, 1), (1, 1), (0, 0), (1, 0)):
            c = bulb_on if full else bulb_off
            if dy == 0 and dx == 0:
                c = (220, 255, 200) if full else (70, 104, 76)
            _px(cv, bx + dx, dy, c, emit=0.9 if full else None)
        _px(cv, bx, 2, metal[1]); _px(cv, bx + 1, 2, metal[1])
    for x in range(1, 15):
        _px(cv, x, 3, metal[4] if x < 4 else metal[3])
        _px(cv, x, 4, metal[2])
    for x in range(2, 14):
        _px(cv, x, 5, metal[1])
    # glass cylinder
    for y in range(6, 19):
        for x in range(1, 15):
            if y == 6 and x in (1, 14):
                continue
            edge = x in (1, 14)
            if full and 2 <= x <= 13 and y >= 8:
                k = (y + x * 3) % 7
                c = algae[1] if k == 0 else (algae[3] if k == 3 else algae[2])
                _px(cv, x, y, c)
                if edge or x == 3:
                    _px(cv, x, y, glass[4] if x == 3 else glass[1], 200)
                continue
            if edge:
                _px(cv, x, y, glass[1], 220)
            elif x == 3:
                _px(cv, x, y, glass[4], 120)        # a long highlight down the glass
            elif x == 12:
                _px(cv, x, y, glass[2], 90)
            else:
                _px(cv, x, y, glass[3], 42)
    if full:
        for (x, y) in ((6, 10), (9, 13), (5, 15), (10, 9), (8, 16)):
            _px(cv, x, y, (190, 255, 150), emit=0.6)   # floating motes
        for x in range(2, 14):
            _px(cv, x, 8, algae[4])                    # the surface line
    for hy in (9, 15):                                 # metal hoops
        for x in range(1, 15):
            _px(cv, x, hy, metal[3] if x < 13 else metal[1])
        _px(cv, 2, hy, metal[4])
    # base
    for x in range(0, 16):
        _px(cv, x, 19, metal[4] if x < 3 else metal[3])
        _px(cv, x, 20, metal[2])
    for x in range(1, 15):
        _px(cv, x, 21, metal[1])
    for x in (1, 2, 13, 14):
        _px(cv, x, 22, metal[2]); _px(cv, x, 23, metal[1])
    _px(cv, 15, 17, metal[2]); _px(cv, 15, 18, metal[3])   # a tap
    _px(cv, 14, 18, metal[1])
    return shade.outline(cv)


def seedling():
    """A planted kelp seed: a seed in the ground with two small curling blades (6 x 6 + outline)."""
    cv = Canvas(8, 8)
    for (x, y, c) in ((2, 5, seedr[2]), (3, 5, seedr[3]), (2, 4, seedr[1]), (3, 4, sprout[1]),
                      (3, 3, sprout[2]), (3, 2, sprout[3]), (2, 1, sprout[3]), (1, 0, sprout[4]),
                      (4, 2, sprout[2]), (4, 1, sprout[3]), (5, 0, sprout[4]), (4, 3, sprout[1])):
        _px(cv, x, y, c)
    return shade.outline(cv)


def crust():
    """4 variants side by side, each 10 x 4: a lumpy algae crust laid over a block's top edge
    (1 px over each side, its top row sticks up out of the block)."""
    cv = Canvas(40, 4)
    import random
    rr = random.Random(77)
    for v in range(4):
        ox = v * 10
        for x in range(10):
            h = rr.choice((1, 2, 2, 3)) if 0 < x < 9 else 1
            for y in range(4 - h, 4):
                cv.set(ox + x, y, algae[3] if y == 4 - h else (algae[2] if y < 3 else algae[1]))
            if rr.random() < 0.25 and 0 < x < 9:
                cv.set(ox + x, 4 - h, algae[4])
        for x in range(1, 9):
            if cv.get(ox + x, 0) is None and rr.random() < 0.2:
                cv.set(ox + x, 0, algae[2])
    return cv


def items():
    return [
        dict(id="green_cracker", name="Green Cracker", type="consumable", buff="snacked", buff_time=60,
             desc="A crunchy cracker pressed from algae. Snacked for 1 min: +10% attack speed, damage and "
                  "regeneration, +5% to everything else."),
        dict(id="kelp_seed", name="Kelp Seed", type="material", seed="kelp", is_ammo=True,
             desc="One in ten pieces of kelp you break drops one. Plant it on any sand or on plant mush and it "
                  "grows into kelp (4x faster on plant mush). Fits the ammo slots."),
        dict(id="glow_kelp_seed", name="Glowing Kelp Seed", type="material", seed="glow_kelp", is_ammo=True,
             desc="A seed that shines faintly. Wild glowing kelp (rare) always drops one; or make one from 20 biog "
                  "and a kelp seed. Plant it on any sand or plant mush and it grows into glowing kelp, which lights "
                  "up the dark. Fits the ammo slots."),
        dict(id="bone", name="Bone", type="material",
             desc="A bleached fish bone. Bonefish drop one now and then (1 in 20). Grind it by hand into "
                  "3 Bonemeal."),
        dict(id="bonemeal", name="Bonemeal", type="material", grow=True,
             desc="Ground fish bone. Click a growing kelp seedling with it and the kelp shoots up to full "
                  "height at once - as tall as kelp grows, or up to the first block above it."),
        dict(id="algae_vat", name="Algae Vat", type="furniture", w=2, h=3, station=True, vat=True,
             sprite="assets/items/algae_vat_frame.png", light_col="7dff6a", light=0.5, light_at=[8, 2],
             desc="Crafting station (2 wide, 3 tall): turns 20 algae into a plant mush block. Right-click it "
                  "holding kelp to fill it (30 kelp); it then brews for 6 minutes - one light every 2 minutes - "
                  "into 10 algae. When all three lights pulse, right-click to empty it. Broken while brewing, "
                  "it drops only itself."),
    ]


def recipes():
    return [
        dict(output="green_cracker", count=1, inputs=[["algae", 20]], station=""),
        dict(output="bonemeal", count=3, inputs=[["bone", 1]], station=""),
        dict(output="glow_kelp_seed", count=1, inputs=[["biog", 20], ["kelp_seed", 1]], station="coral_shelf"),
        dict(output="algae_vat", count=1, inputs=[["glass_block", 30], ["wood", 5]], station="kiln"),
        dict(output="plant_mush", count=1, inputs=[["algae", 20]], station="algae_vat"),
    ]


def art(icon):
    """name -> canvas, exported as assets/items/<name>.png."""
    out = icons(icon)
    out["algae_vat"] = vat(True)
    out["algae_vat_frame"] = vat(False)
    out["farm/kelp_seedling"] = seedling()
    out["farm/algae_crust"] = crust()
    return out
