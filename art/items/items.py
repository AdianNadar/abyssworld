"""Items: icons (12x12, drawn 2x in the UI), HUD art, mining cracks, spawn beacon,
and the item database game/assets/items/items.json that the game loads.

Block and wall icons are exported by art/tiles/sunken_terrain.py (same textures as the world).
Item types: block | wall | tool | weapon | light | armor | accessory | material | furniture
Also writes the crafting recipes, game/assets/items/recipes.json.
"""
import math
import random

import numpy as np

from pixelkit import Canvas, R, ramp, shade
from pixelkit import hd, gems

import os as _os, sys as _sys
_sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))
import furniture as _furn   # noqa: E402  (art/items/furniture.py: the furniture sets)
import farming as _farm     # noqa: E402  (art/items/farming.py: plant mush farming, the Algae Vat)
import night_items as _night   # noqa: E402  (art/items/night_items.py: Sundial, Dragon Kelp, Antifreeze, Spiky Mace)
import sponge_items as _sponge   # noqa: E402  (art/items/sponge_items.py: sea sponges, training dummies)
import julium as _jul       # noqa: E402  (art/items/julium.py: julium, crystal weapons, ink)
import goliath as _gol      # noqa: E402  (art/items/goliath.py: the Dark Goliath's spoils)
import gold as _gold        # noqa: E402  (art/items/gold.py: gold ore, bars, gear, throne, Burst Statue)
import voltwing_items as _volt   # noqa: E402  (art/items/voltwing_items.py: the Voltwing's spoils)
import narwhal_items as _nar   # noqa: E402  (art/items/narwhal_items.py: the Narwhal King's spoils)
import colossus_items as _col   # noqa: E402  (art/items/colossus_items.py: the Reef Colossus's spoils)
import titanium_items as _ti    # noqa: E402  (art/items/titanium_items.py: titanium + the S.E.A.P.'s spoils)
import tidal as _tidal     # noqa: E402  (art/items/tidal.py: Shining Pearl, Tidal Charm, HUD tide orbs)
import vital as _vital     # noqa: E402  (art/items/vital.py: Vital Pearl, giant clams, deep red heart)
import trophies as _troph  # noqa: E402  (art/items/trophies.py: boss trophies)
import midgame as _mid  # noqa: E402  (art/items/midgame.py: Goliath -> S.E.A.P. items)
import sconce_art as _sconce  # noqa: E402  (art/items/sconce_art.py: wall-mounted lights)
import gulper_art as _gulper  # noqa: E402  (art/items/gulper_art.py: Gulper Gun + its eel shot)
import ammo_art as _ammo  # noqa: E402  (art/items/ammo_art.py: ball ammo icons, blobs, pellets)
import potion_art as _potions  # noqa: E402  (art/items/potion_art.py: every bottled drink)
import tool_art as _tools  # noqa: E402  (art/items/tool_art.py: every tool icon, one matching line)
import armour_art as _armour  # noqa: E402  (art/items/armour_art.py: every armour set, themed)
import material_art as _mats  # noqa: E402  (art/items/material_art.py: every material icon)
import misc_art as _misc  # noqa: E402  (art/items/misc_art.py: accessories, gadgets, pets redrawn)
from pixelkit.catalog import write_manifest

EXPORT = {}
HD_GRAIN = 0.035
AUTO_HD = True      # `py draw.py` renders the HD inventory icons too (game/assets_hd/items)
REVIEW = ["items_lineup"]

wood = ramp("tool_wood", "#8a5a3a", dark=2, light=2)
pearl = ramp("pearl", "#e8e2f0", dark=3, light=1)
shellp = ramp("shell_pink", "#f08aa0", dark=2, light=2)
teal = ramp("tool_teal", "#22c3b0", dark=2, light=2)
stone = ramp("ancient", "#5e7a8a", dark=3, light=2)
heart_r = ramp("heart", "#f03a56", dark=3, light=3)
heart_empty_r = ramp("heart_empty", "#3a3658", dark=2, light=2)


HEART_MASK = """
..xxx...xxx..
.xxxxx.xxxxx.
xxxxxxxxxxxxx
xxxxxxxxxxxxx
xxxxxxxxxxxxx
xxxxxxxxxxxxx
.xxxxxxxxxxx.
..xxxxxxxxx..
...xxxxxxx...
....xxxxx....
.....xxx.....
......x......
"""


def heart(rmp, shine):
    """13x12 heart, shaded from the top-left: dark rim, soft lobes, darker lower-right,
    white shine on the left lobe."""
    rows = HEART_MASK.strip("\n").split("\n")
    W, H = len(rows[0]), len(rows)
    cv = Canvas(W, H)
    inside = {(x, y): rows[y][x] == "x" for y in range(H) for x in range(W)}
    n = len(rmp) - 1
    for (x, y), ins in inside.items():
        if not ins:
            continue
        edge = any(not inside.get((x + dx, y + dy), False) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        # light from top-left: k in 0..1
        k = 1.0 - ((x / W) * 0.45 + (y / H) * 0.75)
        i = 1 + round(k * (n - 2))
        cv.set(x, y, rmp[max(1, i - 1)] if edge else rmp[min(n - 1, i)])
    if shine:
        for (x, y) in ((3, 2), (2, 3), (3, 3), (2, 4)):
            cv.set(x, y, rmp[n])
        cv.set(9, 3, rmp[n - 1])
    return _outline(cv, darken=3)
cord = ramp("cord", "#c9a86a", dark=2, light=1)
goldr = ramp("trident_gold", "#f2b632", dark=3, light=2)
bone = ramp("bone", "#e6dcc4", dark=3, light=1)
kelpr = ramp("fiber", "#5c9a3a", dark=2, light=2)
coralp = ramp("furn_coral", "#b4609a", dark=3, light=2)
scale_r = ramp("scale", "#4fb8d8", dark=2, light=2)
glandr = ramp("gland", "#5ff0c8", dark=2, light=2)
gutr = ramp("guts", "#c0485a", dark=2, light=2)
evil = ramp("evil_pearl", "#3a2048", dark=1, light=2)
glassr = ramp("glass", "#a8d8e8", dark=2, light=2)
juicer = ramp("juice", "#d8283c", dark=2, light=3)
dolr = ramp("dolphin_icon", "#7a90a8", dark=1, light=3)
octor = ramp("octo_arm", "#a4483a", dark=2, light=3)
roe = ramp("urchin_roe", "#e8b830", dark=2, light=2)
spiker = ramp("urchin_spike", "#5a2a6a", dark=1, light=2)
roper = ramp("kelp_rope", "#c4d8a8", dark=2, light=2)
ironr = ramp("anvil_iron", "#5a6470", dark=2, light=2)
silver = ramp("tail_silver", "#8ab0c8", dark=2, light=2)
sulr = ramp("sulphur", "#d8c040", dark=2, light=2)
powr = ramp("gunpowder", "#4a4a52", dark=2, light=2)
mag = ramp("magma_charge", "#f07820", dark=2, light=3)
MAGMA_GEM = [mag[0], mag[1], mag[2], mag[4], mag[5]]                  # rim .. glowing tip (pixelkit.gems)
tntr = ramp("tnt", "#c43a2c", dark=2, light=2)
musr = ramp("mussel", "#34406a", dark=2, light=3, hue_shift=0.02)
meat = ramp("mussel_meat", "#e88a4a", dark=2, light=2)
finr = ramp("sharkfin", "#7c8894", dark=2, light=2)
finpot = ramp("fin_potion", "#2c8ce0", dark=2, light=3)
fried = ramp("fish_snack", "#c8843c", dark=2, light=2)
furn = ramp("furnace_stone", "#4a4450", dark=2, light=2)
ironi = ramp("iron", "#8c98a4", dark=2, light=2)
isor = ramp("isopod", "#a49cb4", dark=2, light=2)
ghost = ramp("ghost", "#9ae8e0", dark=2, light=2)
bone_w = ramp("curse_bone", "#d8dce8", dark=2, light=1)
tome = ramp("tome", "#2c2440", dark=1, light=2)
woodarm = ramp("wood_armour", "#9a6a40", dark=2, light=2)
algr = ramp("algae_item", "#4c9a3a", dark=2, light=2)
cucr = ramp("cucumber", "#8a5a3c", dark=2, light=2)
gloopr = ramp("gloop", "#e8a0b0", dark=2, light=2)
crabr = ramp("crabplate", "#7a4a2c", dark=2, light=3)                # King Crabnaut's shell (all crab gear is brown)
crabmeat = ramp("crab_meat", "#f0d0c0", dark=2, light=1)
crabred = ramp("crab_shell_red", "#c4483a", dark=2, light=2)
sandr = ramp("launcher_sand", "#d8b870", dark=2, light=2)
lashr = ramp("kelp_lash", "#3e8a38", dark=2, light=2)
icer = ramp("icecaster", "#8ed8f8", dark=2, light=2)
boatr = ramp("row_boat", "#8a5a34", dark=2, light=2)
vaultr = ramp("iron_vault", "#6a7480", dark=2, light=2)
gpearl = ramp("ghost_pearl", "#b8a8f0", dark=2, light=2)
glowj = ramp("glow_juice", "#5ce8e0", dark=2, light=2)
frenzyj = ramp("frenzy_juice", "#e8503c", dark=2, light=2, hue_shift=0.03)
faer = ramp("tiny_glow", "#b070f0", dark=2, light=2)
faew = ramp("tiny_glow_wing", "#e0d4ff", dark=1, light=1)
rubber = ramp("rubber_glove", "#e8c040", dark=2, light=2)
rust = ramp("rusty", "#a0522d", dark=2, light=2)
lens = ramp("goggle_lens", "#7ab8c8", dark=2, light=2)
vpearl = ramp("vengeful_pearl", "#c85a8c", dark=2, light=2)
resor = ramp("resonant", "#f4eef2", dark=3, light=1, hue_shift=-0.02)
resop = ramp("resonant_pink", "#f0c8d8", dark=2, light=1)


def rope_seg():
    """One 8px link of hanging kelp rope: two pale strands twisting round each other."""
    cv = Canvas(4, 8)
    for y in range(8):
        k = y % 4
        cv.set(1 if k < 2 else 2, y, roper[3])
        cv.set(2 if k < 2 else 1, y, roper[1])
        if k == 1:
            cv.set(1, y, roper[4])
    return cv


# Thrust weapons are held by the shaft (interact.gd `_update_held`): the point `grip` px up the
# shaft from the butt sits HAND px out from the diver and jabs at most JAB px, so the held
# sprite is made long enough for its tip to reach the weapon's range. id -> (range, grip).
HAND, JAB = 3, 8
THRUST = {"gold_trident": (40, 6), "iron_spike": (36, 5), "mini_trident": (31, 5),
          "coral_spear": (46, 5), "crab_lance": (73, 8), "julium_spear": (64, 5),
          "jaws_of_death": (40, 7)}


def held_n(wid):
    """Canvas size (before the 1 px outline) of a thrust weapon's held sprite."""
    rng, grip = THRUST[wid]
    return max(12, round((rng - HAND - JAB + grip) / 1.4142) - 2)


def lengthen(cv, n, cut):
    """Stretch a square diagonal weapon (butt bottom-left, head top-right) to n x n: pixels with
    x - y < cut (the butt end) move down, the rest (the head) move right, and the two shaft
    pixels just below the cut are repeated along the diagonal to fill the gap."""
    k = n - cv.w
    if k <= 0:
        return cv
    out = Canvas(n, n)
    for y in range(cv.h):
        for x in range(cv.w):
            c = cv.get(x, y)
            if c[3] == 0:
                continue
            a = x - y
            if a in (cut - 1, cut - 2):
                for j in range(k + 1):
                    out.set(x + j, y + k - j, c)
            elif a < cut:
                out.set(x, y + k, c)
            else:
                out.set(x + k, y, c)
    return out


def trident(barbed=False, n=12, gold=False):
    """Diagonal trident, butt bottom-left, prongs top-right (n > 12: the long held sprite).
    gold: the Gold Trident - an all-gold shaft, longer prongs and a red gem at the crossbar."""
    cv = Canvas(12, 12)
    sh = goldr if gold else (bone if barbed else wood)
    for x in range(1, 8):
        cv.set(x, 11 - x, sh[2] if x % 2 else sh[3])
    cv.set(0, 11, goldr[1])
    for (x, y) in [(5, 2), (6, 3), (7, 4), (8, 5), (9, 6)]:       # crossbar
        cv.set(x, y, goldr[2])
    for (x, y) in [(8, 3), (9, 2), (10, 1), (11, 0)]:               # centre prong
        cv.set(x, y, goldr[4] if y < 2 else goldr[3])
    for (x, y) in [(6, 1), (7, 0), (10, 5), (11, 4)]:               # side prongs
        cv.set(x, y, goldr[3])
    if barbed:
        for (x, y) in [(4, 1), (11, 6), (9, 0), (11, 2)]:
            cv.set(x, y, bone[3])
    if gold:
        for (x, y) in [(5, 0), (6, 0), (11, 5), (11, 6), (4, 1), (10, 6)]:     # longer, flared side prongs
            cv.set(x, y, goldr[4] if y == 0 or x == 11 else goldr[3])
        cv.set(7, 4, (216, 56, 72))                                         # the gem
        cv.set(6, 5, (150, 30, 44))
    return _outline(lengthen(cv, n, 0), darken=3)


FANG = """
.aaa..
abbba.
.abba.
.abb..
..ab..
..a...
"""
SCALE = """
..aaaa..
.abbbba.
abcWcbba
abccccba
.abccba.
..abba..
...aa...
"""
GLAND = """
..aa..
.aGGa.
aGYYGa
aGYYGa
.aGGa.
..aa..
"""
SPINE = """
a.......
.ab.....
..ab....
...ab...
....ab..
.....ab.
......bb
"""
FIBER = """
.a....a.
.ab..ab.
..ab.b..
..abb...
...bb...
..bbab..
.b...ab.
b.....a.
"""
WORKBENCH = """
.aaaaaaaaaaaaaa.
abbbbbbbbbbbbbba
.cccccccccccccc.
..d..........d..
..d.ss...ee..d..
..d.ss...ee..d..
..d..........d..
.dd..........dd.
"""
TABLE = """
..cccc..ccccc...
.cbbbbccbbbbbcc.
cbbobbbbbpbbobbc
abbbbpbbbbbbbbba
.aabbbbbbbbpbba.
...aaaabbaaaa...
..c...abba...c..
..bc..abpa..cb..
...bc.abba.cb...
....bcabbacb....
.....abbbba.....
......abba......
.....abpbba.....
....abbbbbba....
...aaaaaaaaaa...
"""
CHAIR = """
.c..c...
.bccb.c.
..bbbcb.
.cbobb..
..bbpb..
..abbb..
..abbb..
..abbccc
.cbbobbb
abbbbbpb
.aaaaaaa
..ab..ab
..ab..ab
.abb.abb
.aaa.aaa
"""


def door(open_):
    """Coral door: a porous slab of living coral with a knobbly top, pores, pale polyps and a
    little branch for a handle. Open = the slab seen edge-on."""
    rr = random.Random(41)
    w = 3 if open_ else 8
    cv = Canvas(w, 24)
    for y in range(1, 24):
        for x in range(w):
            edge = x == 0 or x == w - 1
            cv.set(x, y, coralp[1] if edge else (coralp[3] if (x + y // 3) % 5 == 0 else coralp[2]))
    for x in range(w):                                   # knobbly growing top
        if rr.random() < 0.6 or x in (0, w - 1):
            cv.set(x, 0, coralp[3])
    if w > 3:
        for _ in range(14):                              # pores
            cv.set(rr.randrange(1, w - 1), rr.randrange(2, 23), coralp[0])
        for _ in range(6):                               # polyps
            cv.set(rr.randrange(1, w - 1), rr.randrange(2, 23), shellp[4])
        for (x, y) in ((w - 2, 12), (w - 3, 11), (w - 2, 13)):   # branch handle
            cv.set(x, y, shellp[3])
    else:
        for y in range(2, 23, 3):
            cv.set(1, y, coralp[0])
    return _outline(cv, darken=3)


def _outline(cv, **kw):
    """Outline an icon; in HD (`py draw.py --hd`) its blocky art is Scale2x-smoothed first."""
    return shade.outline(hd.smooth(cv), **kw)


def icon(art, key, glow=None):
    cv = Canvas.from_ascii(art, key, glow=glow)
    return _outline(cv, darken=3)


EXCAVATOR = """
..aabbbbaa..
.ab......ba.
.a...w....a.
.....w......
.....w......
.....w......
.....w......
.....w......
....ggg.....
....ggg.....
"""
LANTERN = """
....hh....
...h..h...
..mmmmmm..
..mGGGGm..
..mGYYGm..
..mGYYGm..
..mGGGGm..
..mmmmmm..
...mmmm...
"""
HELM = """
...aaaaa...
..abbbbba..
.abcbcbcba.
.abbbbbbba.
.ab.....ba.
.a.......a.
"""
MAIL = """
.aa....aa.
abba..abba
abbbbbbbba
.bcbcbcbb.
.bbcbcbcb.
.bcbcbcbb.
.bbbbbbbb.
..bbbbbb..
"""
GREAVES = """
.aaaaaa.
.abbbba.
.ab..ba.
.ab..ba.
.ab..ba.
cab..bac
cc....cc
"""
CHARM = """
a......a
.a....a.
..a..a..
...pp...
..pPWp..
..pPPp..
...pp...
"""
ANKLET = """
..aaaa..
.a.bb.a.
a.b..b.a
a.b..b.a
.a.bb.a.
..aaaa..
"""
HEART = """
.rr...rr.
rRRr.rRRr
rRWRrRRRr
rRRRRRRRr
.rRRRRRr.
..rRRRr..
...rRr...
....r....
"""
BEACON = """
.......PP.......
......PWPP......
......PPPP......
.......PP.......
....ssssssss....
...sSSSSSSSSs...
....sSSSSSSs....
.....ssssss.....
.......kk.......
......kKkk......
......kGkk......
......kkkk......
......kGkk......
......kkKk......
....kkkkkkkk....
...kKkkkkkkkk...
"""


CRACK_FRAMES = 6
# crack branches from the strike point (3, 4): pixel paths in the order they open up
CRACK_PATHS = [
    [(3, 4), (2, 3), (1, 3), (0, 2)],                       # up-left to the edge
    [(4, 4), (5, 3), (5, 2), (6, 1), (7, 0)],               # up-right to the corner
    [(3, 5), (3, 6), (2, 7)],                               # down
    [(4, 5), (5, 5), (6, 6), (7, 6)],                       # down-right
    [(2, 4), (1, 5), (0, 5)],                               # left
    [(5, 2), (4, 1), (4, 0)],                               # spur off the up-right branch
    [(6, 6), (6, 7)],                                       # spur off the down-right branch
    [(1, 3), (1, 2)],                                       # spur off the up-left branch
]
# how many pixels of each path show at each stage (stage 0 = the first hit)
CRACK_GROW = [
    [2, 2, 1, 0, 0, 0, 0, 0],
    [3, 3, 2, 2, 0, 0, 0, 0],
    [4, 4, 3, 3, 2, 0, 0, 0],
    [4, 5, 3, 4, 3, 1, 0, 0],
    [4, 5, 3, 4, 3, 2, 1, 1],
    [4, 5, 3, 4, 3, 3, 2, 2],
]


def cracks():
    """The generic block-breaking overlay (8x8, CRACK_FRAMES stages): dark cracks branching out
    from a strike point, each with a faint pale lip below-right so it reads on dark rock and on
    bright sand alike; the last two stages knock chips out of the corners."""
    dark, lip = (8, 10, 18, 225), (215, 230, 255, 70)
    frames = []
    for f in range(CRACK_FRAMES):
        on = set()
        for path, n in zip(CRACK_PATHS, CRACK_GROW[f]):
            on.update(path[:n])
        if f >= 4:
            on.update([(0, 0), (7, 7)])                     # chipped corners
        if f >= 5:
            on.update([(1, 0), (0, 7), (6, 7)])
        cv = Canvas(8, 8)
        for (x, y) in on:                                   # the lip first, the dark crack over it
            if 0 <= x + 1 < 8 and 0 <= y + 1 < 8 and (x + 1, y + 1) not in on:
                cv.set(x + 1, y + 1, lip)
        for (x, y) in on:
            cv.set(x, y, dark)
        frames.append(cv)
    return frames


def beam():
    """Beacon light column: brightest at the base, never fully fading, so it can be stretched
    to the top of the world."""
    H = 64
    cv = Canvas(14, H)
    a = np.zeros((H, 14), np.float32)
    for y in range(H):
        f = 0.35 + 0.65 * (y / (H - 1)) ** 1.5
        for x in range(14):
            d = abs(x - 6.5) / 7
            a[y, x] = f * max(0.0, 1 - d * d) * (1.0 if d < 0.35 else 0.55)
    cv.px[:, :, :3] = (150, 240, 255)
    a = a.repeat(cv.k, 0).repeat(cv.k, 1)
    cv.px[:, :, 3] = (np.ceil(a * 6) / 6 * 110).astype(np.uint8)
    return cv



# ------------------------------------------------------------------ utility & coral gear
CORAL = """
...a....a...
..ab...ab...
.a.ba.ab..a.
....bbb..ab.
.a...bb.bb..
.ab..bbbb...
..bb.bb.....
...bbbb.....
....bb......
....bb......
...cccc.....
"""
BIOG = """
....gg......
...gGGg.....
..gGYYGg....
..gGYYGgg...
...gGGgGGg..
....gggYGg..
.....gGGg...
......gg....
"""
GUTS = """
..aab.......
.abbba.aa...
.ab.bbabba..
..aab.bb.ba.
....aabbbba.
...abba.ab..
..ab..aab...
..abbba.....
...aaa......
"""
GLOW_PATCH = """
....gGg.
...gGYGg
...GYWYG
...gGYGg
....gGg.
....aba.
....ab..
...cab..
....ab..
....aba.
....ab..
...aabb.
"""
POCKET_WATCH = """
.....cc.....
....c..c....
....cddc....
..aaaaaaaa..
.abWWWWWWba.
abWWWkWWWWba
abWWWkWWWWba
abWkWkkkWWba
abWWWWWWWWba
abWWWWWWWWba
.abWWWWWWba.
..aabbbbaa..
"""
HOME_PEARL = """
....aaaa....
..aabbbbaa..
.abbWWbbbba.
.abWWbbbbba.
abbWbbGGbbba
abbbbGYYGbba
abbbbGYYGbba
abbbbbGGbbba
.abbbbbbbba.
.aabbbbbbaa.
..aabbbbaa..
....aaaa....
"""
EVIL_PEARL = """
....aaaa....
..aabbbbaa..
.abbcRcbbba.
.abcRRcbbba.
abbcRbbbbbba
abbbbbRRbbba
abbbbRrrRbba
abbbbbRRbbba
.abbbbbbbba.
.aabbbbbbaa.
..aabbbbaa..
....aaaa....
"""
PICKAXE = """
..aabbbba...
.abccccccba.
ab...w...bba
a....w....ba
.....w.....a
.....w......
.....w......
.....w......
.....w......
....ggg.....
"""
HAMMER = """
...aaaaaa...
..abbbbbba..
..accccccba.
..abbbbbba..
...aaaaaa...
.....w......
.....w......
.....w......
.....w......
....ggg.....
"""
CORAL_SHOVEL = """
........aaa.
.......abbba
.......bcccb
.......bccb.
......wabba.
.....w..a...
....w.......
...w........
..w.........
.w..........
gg..........
"""
JUICE = """
....cc......
....kk......
...gkkg.....
..g....g....
.g......g...
.gRRRRRRg...
.gRWRRRRg...
.gRRRRRrg...
.grRRRrrg...
..grrrrg....
...gggg.....
"""
ISO_HUSK = """
...aaaa...
..abcbca..
.abcbcbca.
abcbcbcbca
abbbbbbbba
.a.a.a.a..
"""
ISO_HELM = """
...aaaaa...
..abcbcba..
.abcbcbcba.
.acacacaca.
.ab.....ba.
.a.......a.
"""
ISO_MAIL = """
.aa....aa.
abca..acba
acbcbcbcba
.abbbbbba.
.acbcbcba.
.abbbbbba.
.acbcbcba.
..abbbba..
"""
ISO_TAIL = """
.aaaaaa.
.acbcba.
.ab..ba.
.ac..ca.
.ab..ba.
cac..cac
cc....cc
"""
SHARKFIN = """
......a.....
.....abc....
.....abbc...
....abbbc...
....abbbbc..
...abbbbbbc.
..abbbbbbbbc
.aWWWWWWWWWa
"""
FIN_POTION = """
....cc......
....kk......
...gkkg.....
..g....g....
.g..F...g...
.gRRFFRRg...
.gRWFFFRg...
.gRRRRRrg...
.grRRRrrg...
..grrrrg....
...gggg.....
"""
DOLPHIN_ICON = """
.........b..
........bb..
..bbbbbbbbb.
.bbBBBBBbbbb
bbBBBBBBBBbe
bWWWWWWBBBBb
.bWWWWWWWBBB
..bbbbbbbbb.
.......rr...
......r.....
"""
OCTO_ARM = """
.....aaa....
....abbba...
...ab.sbba..
...ab..sba..
....a.abba..
.....abbs...
....abba....
...absa.....
..abbs......
.absa.......
.aba........
..a.........
"""
BLENDER = """
...aaaaaaa....
..aGGGGGGGa...
..a.......a...
..aWRRRRRRa...
..aWRRRRRRa...
..aRRrRRRRa...
..aRRRRRrRa...
..aRRRRRRRa...
...aRRRRRa....
....aSSSa.....
...ccccccc....
..cdddddddc...
..cdEEdEEdc...
..cdddddddc...
..ccccccccc...
...c.....c....
"""


MUSSEL = """
......aaa.
....aabbba
..aabbcbba
.abbbcbbba
abbbcbbba.
abbcbbbaa.
.abbbaa...
..aaa.....
"""
COOKED_MUSSEL = """
....aaaa...
..aabbbbaa.
.abbOOOObba
abOOoOOOOba
abOOOOoOba.
.abbOOObba.
..aabbbaa..
....aaa....
"""
URCHIN_FLESH = """
...aaaa...
..abbbba..
.abbWbbba.
abbbbbbcba
abcbbbbbba
.abbbcbba.
..aabbaa..
....aa....
"""
URCHIN_SPIKE = """
.......W
......bW
.....ab.
....ab..
...ab...
..ab....
.ab.....
aa......
"""
KELP_ROPE = """
...abbba...
..aWbbbWa..
.ab.....ba.
ab..aba..ba
aW.ab.ba.Wa
ab.aW.Wa.ba
ab..aba..ba
.ab.....ba.
..aWbbbWa..
...abbbab..
........ab.
.........a.
"""
CORAL_SHELF = """
..o.........p...
.cbc..o....cbc..
cccccccccccccccc
cbbbbbbbbbbbbbbc
abbpbbbbbbbbobba
aaaaaaaaaaaaaaaa
.abba......abba.
..bb........bb..
..bbc......cbb..
..bb........bb..
.cbb........bbc.
..bba......abb..
..bb........bb..
.abba......abba.
aaaaaa....aaaaaa
"""
ANVIL = """
aaaaaaaaaaaaaa..
abbWWbbbbbbbbbaa
.abbbbbbbbbbbbba
..aaabbbbbbaaa..
.....abbbba.....
.....abbbba.....
....abbbbbba....
...aaaaaaaaaa...
..accccccccccca.
..aaaaaaaaaaaa..
"""
LOOM = """
.aaaaaaaaaaaaaa.
.abbbbbbbbbbbba.
.a.g.g.g.g.g.ga.
.a.g.g.g.g.g.ga.
.aWWWWWWWWWWWWa.
.aWkWkWkWkWkWWa.
.aWWWWWWWWWWWWa.
.akWkWkWkWkWkWa.
.a.g.g.g.g.g.ga.
.a.g.g.g.g.g.ga.
.abbbbbbbbbbbba.
.a............a.
.a............a.
aa............aa
"""
FLEETING_CHARM = """
....aa....
...a..a...
....aa....
....cc....
...cddc...
...cdec...
..cddeec..
.cde..edc.
cde....edc
ce......ec
c........c
"""
NEPTUNE_WINGS = """
aa..........aa
abb........bba
abcb......bcba
abccb....bccba
.abccb..bccba.
.abcccbbcccba.
..abccGGccba..
...abbGGbba...
....aa..aa....
"""


IRON_BAR = """
...aaaaaaa..
..abbbbbbca.
.abWbbbbcca.
abbbbbbbcca.
abbbbbbbca..
.aaaaaaaa...
"""
CUTLASS = """
..........ab
.........abW
........abb.
.......abb..
......abb...
.....abb....
....abb.....
.g.abb......
.gaab.......
..gg........
.hg.........
h...........
"""
HARPOON = """
.........aW.
........abba
.......a.ab.
......s..b..
.....s......
....s.......
...s........
..s.........
.rs.........
rr.r........
r..r........
.rr.........
"""
IRON_SPIKE = """
..........aW
.........abW
........abb.
.......abb..
......abb...
.....aa.....
....ww......
...ww.......
..ww........
.ww.........
ww..........
w...........
"""
FISH_SOUL = """
...aaa....
..abbba.a.
.abWbbbab.
abbbbbbbb.
.abbbbbab.
..abba..a.
...a.a....
....a.....
"""
GHOST_CHARMER = """
...aaaa...
..a....a..
...cccc...
..cGGGGc..
.cGWGGGGc.
.cGGGGGGc.
..cGGGGc..
...cccc...
"""
GHOSTLY_CURSE = """
...aa.....
..a..a....
...aa.....
..bbbbb...
.bbbbbbb..
.bkbbbkb..
.bbbbbbb..
..bkbkb...
..bbbbb...
"""
BOOK_SOULS = """
..aaaaaaaaa.
.abbbbbbbbpa
.abbbGGbbbpa
.abbGWGGbbpa
.abGGGGGGbpa
.abbGGGGbbpa
.abbbGbGbbpa
.abbbbbbbbpa
.abbbbbbbbpa
.aaaaaaaaapa
..pppppppppa
...aaaaaaaa.
"""
FISH_SCANNER = """
..aaaaaaaa..
.abbbbbbbba.
abcccccccccb
abcddcccdccb
abccdcccccb.
abcccccdcccb
abccccccccb.
abcccdccccbb
.abbbbbbbba.
..aaWWaaaa..
....aa......
"""
DPS_METER = """
..aaaaaaaa..
.abbbbbbbba.
abccrrryyccb
abcrr..yyccb
abcr....gccb
abc...n..gcb
abc..n...gcb
abc.nW....cb
abcccccccccb
.abbbbbbbba.
..aaaaaaaa..
"""
MINING_KIT = """
.....aaaaa..
....aW...ca.
...ah.....a.
..ah........
.hh.........
lllllllllll.
lmmmmmmmmml.
lmmmkkkmmml.
lmmkkekkmml.
lmmmkkkmmml.
lmmmmkmmmml.
.lllllllll..
"""
ALGAE = """
..a...b...
.aba.bcb..
.abcabcb.a
..bcbcba.b
.abccccbab
abcbccbcba
.bcccccbb.
..bbbbbb..
"""
CUCUMBER = """
....aaaa....
..aabbbbaa..
.abbcbbcbba.
abcbbbbbbcba
abbbcbbcbbba
.abbbbbbbba.
..aabbbbaa..
....aaaa....
"""
GLOOP = """
....aa....
...abba...
..abWbba..
.abbbbbba.
abbcbbbbba
abbbbbcbba
.abbbbbba.
..aaaaaa..
"""
IRON_PLATE = """
aaaaaaaaaa
abbbbbbbca
abWbbbbcca
abbbbbbbca
abbbbbbbca
abbbbbbbca
.abbbbbca.
..abbbca..
...abca...
....aa....
"""
DYNAMITE = """
.......Y......
......YsY.....
.......f......
.......f......
aaaaaaaaaaaaaa
abbcbbbbbbcbba
arrrrrrrrrrrra
arWWWrWrWrWWWa
arrWrrWWWrrWra
arrWrrWWWrrWra
arrWrrWrWrrWra
arrWrrWrWrrWra
arrrrrrrrrrrra
abbcbbbbbbcbba
aaaaaaaaaaaaaa
"""

CHEST = """
..aaaaaaaaaaaa..
.abbbbbbbbbbbba.
abccccccccccccba
abbbbbbbbbbbbbba
aaaaaaagGaaaaaaa
abbbbbbgGbbbbbba
abccccccccccccba
abbbbbbbbbbbbbba
abccccccccccccba
abbbbbbbbbbbbbba
aaaaaaaaaaaaaaaa
"""

WOOD_LOG = """
.......aaa..
.....aabbca.
...aabbbcrca
.aabbbbbcrca
abbbbbbbaca.
abbbbbbba...
.aaaaaaa....
"""
SULPHUR = """
....ab....
...abW....
..abbba.a.
..abbbaab.
.abbcbbabW
abbbbcbbba
.aaaaaaaa.
"""
GUNPOWDER = """
....ab....
...abba...
..abWbba..
.abbbbcba.
abbcbbbbba
abbbbbcbba
.aaaaaaaa.
"""
CHARGED_CRYSTAL = """
....a.....
...aYa....
...aYa.a..
..aOYOaYa.
..aOYOaYa.
.aOOYOOOa.
.aOOOOOOa.
..aaaaaa..
"""
MAGMA_CHARGE = """
......a.........
.....aWa........
....aYWda.......
....aYWda...a...
....aYWdda.aWa..
.a..aYWOda.aWda.
aWa.aYWOdaaYWda.
aWdaaYWOdaaYWda.
aYWdaYWOdaYWOda.
aYWdaYWOdaYWOdaa
aYWOaYWOdaYWOdWa
aYWOaYWOdaYWOdYa
aOOOOOOOOOOOOOOa
aOOOOOOOOOOOOOOa
.aaaaaaaaaaaaaa.
"""
SULPHUR_DEPOSIT = """
...aa.....
..abWa.aa.
.abbbaabWa
abbcbbbbba
abcbbbcbba
.aaaaaaaa.
"""
FISH_SNACK = """
.........cc.
........cWc.
.......ccc..
..aaaaacc...
.abbbbbab...
abWbbbbbba..
abbbbbbbba..
.abbbbbbab..
..aaaaaaa...
.c..........
c...........
"""
SULPHUR_SCREEN = """
.......Ff...
......f.....
.....rr.....
...arrrra...
..abrbbrba..
.abbrbbrbba.
.arrrrrrrra.
.abbrbbrbba.
..abrbbrba..
...arrrra...
....aaaa....
"""
FURNACE = """
...aaaaaaaaaa...
..abbbbbbbbbba..
.abbcbbbbbcbbba.
.abbbbbbbbbbbba.
.abbbaaaaaabbba.
.abbaOOOOOOabba.
.abbaOYYYYOabba.
.abbaOYWWYOabba.
.abbaOOYYOOabba.
.abbbaaaaaabbba.
.abcbbbbbbbbcba.
.abbbbbbbbbbbba.
.aaaaaaaaaaaaaa.
"""


def spear(tip, shaft):
    """Long diagonal spear: shaft from bottom-left to a coral tip top-right."""
    cv = Canvas(12, 12)
    for x in range(0, 9):
        cv.set(x, 11 - x, shaft[2] if x % 2 else shaft[3])
    for (x, y, k) in [(9, 2, 2), (10, 1, 3), (11, 0, 4), (8, 2, 1), (9, 3, 1), (10, 0, 2), (11, 1, 2)]:
        cv.set(x, y, tip[k])
    return _outline(cv, darken=3)


def coral_spear(n=16, blade=None, shaft=None, bind=None):
    """Coral Spear: a long spear lying on the diagonal (tip top-right, butt bottom-left): a thick
    driftwood shaft, a coral butt knob, a kelp-cord binding and a broad leaf-shaped coral blade
    with a centre ridge and two coral barbs flaring back. Pixels are placed by along = x - y and
    across = x + y - (n - 1). n=12 is the icon, held_n("coral_spear") the long held sprite."""
    m = n - 1
    cv = Canvas(n, n)
    c, w, r = blade or coralp, shaft or wood, bind or kelpr
    big = n >= 16
    widths = [1, 2, 2, 2, 2, 1, 1, 0, 0, 0] if big else [1, 2, 2, 1, 1, 0, 0, 0]
    blade0 = m - len(widths) + 1                         # along where the blade starts

    def put(al, ac, col):
        if (al + ac + m) % 2:
            return
        x, y = (al + ac + m) // 2, (ac + m - al) // 2
        if 0 <= x < n and 0 <= y < n:
            cv.set(x, y, col)

    for al in range(-m, blade0):                         # shaft: two diagonals thick
        for ac in (0, 1):
            put(al, ac, (w[2] if (al // 2) % 3 else w[1]) if ac == 0 else (w[3] if (al // 2) % 4 else w[2]))
    for al in range(blade0 - 4, blade0 - 1):             # kelp-cord binding
        for ac in (-1, 0, 1, 2):
            put(al, ac, r[1] if (al + ac) % 4 else r[2])
    for al in (-m, -m + 1, -m + 2):                      # coral butt knob
        for ac in (-1, 0, 1, 2):
            put(al, ac, c[2] if ac > 0 else c[3])
    for i, hw in enumerate(widths):                      # the blade
        al = blade0 + i
        for ac in range(-hw - 1, hw + 2):
            if abs(ac - 0.5) > hw + 0.5:
                continue
            col = c[3] if ac < 0 else c[2]
            if ac in (0, 1):
                col = c[4]                               # centre ridge
            if ac == hw + 1:
                col = c[1]
            put(al, ac, col)
    x0, y0 = (blade0 + 1 + m) // 2, (1 + m - blade0) // 2    # blade base on the axis
    for j in range(1, 4 if big else 3):                  # barbs flaring back from the blade base
        cv.set(x0 - j, y0 - 1, c[3] if j < 3 else c[4])  # upper barb: out to the left
        cv.set(x0 + 1, y0 + j, c[2] if j < 3 else c[1])  # lower barb: down
    put(m, 0, pearl[3])                                  # a bright glint on the point
    put(m - 1, 1, pearl[2])
    return _outline(cv, darken=3)


def mini_trident(n=12):
    """The starter: a short coral-and-pearl trident (longer reach than the gold one)."""
    cv = Canvas(12, 12)
    for x in range(1, 8):
        cv.set(x, 11 - x, wood[2] if x % 2 else wood[3])
    cv.set(0, 11, pearl[2])
    for (x, y) in [(6, 3), (7, 4), (8, 5)]:
        cv.set(x, y, pearl[2])
    for (x, y) in [(8, 3), (9, 2), (10, 1), (11, 0)]:
        cv.set(x, y, teal[3] if y < 2 else teal[2])
    for (x, y) in [(7, 1), (8, 0), (10, 4), (11, 3)]:
        cv.set(x, y, teal[3])
    return _outline(lengthen(cv, n, 0), darken=3)



# ---------------------------------------------------------------- King Crabnaut's spoils
SUPERCRAB_PLATE = """
....a..a....
..aabbbbaa..
.abcccccWba.
abccbcccccba
abcccccbccba
abbccccccbba
.abbbbbbbba.
..aaaaaaaa..
"""
CRAB_MEAT = """
....rr......
...rRRr.....
..rRmmmm....
.rRmmWmmm...
.rmmmmmmmm..
..mmpmmmpm..
...mmmmmm...
....pppp....
"""
CRAB_DELIGHT = """
....rRr.....
...rRWRr.g..
..mmmmmmmgg.
.mWmmpmmmmm.
.mmmpmmmpmm.
kkkkkkkkkkkk
.kKKKKKKKKk.
..kkkkkkkk..
"""
CRAB_AXE = """
..aab.......
.abccb......
abcWccba....
abcccccbw...
.abbcccbw...
..aabbbw....
....aaw.....
.....w......
....w.......
...w........
.gg.........
gg..........
"""
CRAB_LANCE = """
..........aa
.........abW
........abca
.......abba.
......abba..
.....dda....
....s.......
...s........
..s.........
.gg.........
gg..........
"""
SAND_LAUNCHER = """
...yyy......
..yYYYy.....
.aabbbbbbbbW
abbccccccbba
abbbbbbbaa..
.aw..a......
.ww.........
.w..........
"""
CRABULET = """
a........a
.a......a.
..a....a..
...cccc...
.c.cWcc.c.
cc.cccc.cc
...b..b...
"""
SAND_BLOB = """
..yyyy..
.yYYYYy.
yYWYYYYy
yYYYYyYy
yYYyYYYy
yyYYYYyy
.yyyyyy.
..yyyy..
"""


def crab_lance(size=24):
    """Crab Lance: a long lance (24 px diagonal, tip top-right) of banded crab-shell segments, a
    gold vamplate guarding the grip, and a great crab claw for a head: a swollen palm and two
    pincer fingers meeting in one sharp point, serrated along the bite."""
    b, g = crabr, goldr
    e = size - 24                                              # extra handle length (the held sprite)
    cv = Canvas(size, size)
    for i in range(12 + e):                                    # the shaft: shell segments, 2 px thick
        x, y = 2 + i, 21 + e - i
        cv.set(x, y, b[2]); cv.set(x + 1, y, b[3]); cv.set(x, y - 1, b[3] if i % 3 else b[1])
    cv.line(1, 23 + e, 3, 21 + e, b[1])                        # butt cap
    cv.set(0, 23 + e, g[2])
    cv.ellipse(6, 18 + e, 2.2, 2.2, g[2])                      # gold vamplate (hand guard)
    cv.set(5, 17 + e, g[4])
    cv.ellipse(15.5 + e, 9.5, 4.6, 4.6, b[3])                      # the claw's swollen palm
    cv.ellipse(14.5 + e, 8.5, 2.6, 2.4, b[4])
    cv.set(13 + e, 7, b[5]); cv.set(14 + e, 7, b[5])
    cv.poly([(13 + e, 6), (16 + e, 2), (20 + e, 0), (23 + e, 0), (21 + e, 2), (18 + e, 5)], b[4])     # upper finger
    cv.poly([(19 + e, 12), (21 + e, 8), (23 + e, 3), (23 + e, 0), (21 + e, 3), (18 + e, 7)], b[3])    # lower finger
    cv.line(18 + e, 6, 22 + e, 2, b[0])                                # the bite between them
    for x, y in ((19, 4), (21, 3), (20, 6), (22, 4)):          # serrations
        cv.set(x + e, y, bone_w[2])
    cv.set(23 + e, 0, bone_w[3])
    for x, y in ((12, 12), (16, 13), (11, 9)):                 # knobbly shell
        cv.set(x + e, y, b[5])
    return _outline(cv, darken=3)


def sand_launcher():
    """Sand Launcher: a squat crab-shell cannon (barrel right) with a flared claw muzzle, a
    hopper of sand on top, gold bands and a wooden grip."""
    b, g, y = crabr, goldr, sandr
    cv = Canvas(24, 15)
    cv.rect(4, 5, 17, 9, b[2])                                 # body
    cv.rect(4, 5, 17, 6, b[3])
    cv.line(5, 5, 16, 5, b[4])
    cv.rect(17, 4, 20, 10, b[3])                               # flared muzzle (claw jaws)
    cv.poly([(19, 3), (23, 2), (23, 5), (20, 5)], b[3])
    cv.poly([(19, 9), (23, 9), (23, 12), (19, 11)], b[2])
    cv.rect(21, 6, 23, 8, (40, 26, 18))                        # the bore
    cv.set(23, 2, bone_w[2]); cv.set(23, 12, bone_w[2])
    for x in (8, 14):                                          # gold bands
        cv.line(x, 5, x, 9, g[2])
        cv.set(x, 5, g[4])
    cv.poly([(7, 4), (9, 0), (14, 0), (15, 4)], b[1])          # hopper
    cv.ellipse(11.5, 1.5, 2.6, 1.2, y[2])                      # sand heaped in it
    cv.set(10, 1, y[4]); cv.set(12, 0, y[3])
    cv.rect(1, 7, 4, 9, b[1])                                  # stock
    cv.poly([(5, 10), (8, 10), (7, 14), (4, 14)], wood[1])     # grip
    cv.line(5, 11, 4, 13, wood[2])
    cv.line(9, 10, 11, 12, g[2])                               # trigger guard
    return _outline(cv, darken=3)


def crabarang():
    """Crabarang: a crab's arm bent at the elbow into a boomerang (16 px): a banded shell upper arm,
    a knobbly elbow joint, a forearm ending in an open pincer; gold bands at the joints."""
    b, g = crabr, goldr
    cv = Canvas(16, 16)
    for i in range(7):                                         # upper arm: elbow (3,12) -> shoulder stub (1,3)
        x, y = 3 - i * 0.3, 12 - i * 1.3
        cv.ellipse(x, y, 1.6, 1.6, b[2])
        cv.set(round(x) - 1, round(y), b[3])
    cv.ellipse(1.5, 3, 1.8, 1.4, b[1])                         # the torn-off shoulder end
    cv.set(1, 2, (200, 120, 110))
    for i in range(8):                                         # forearm: elbow -> right
        x, y = 4 + i * 1.2, 12.5 - i * 0.35
        cv.ellipse(x, y, 1.6, 1.7, b[2])
        cv.set(round(x), round(y) - 1, b[3])
    cv.ellipse(3.5, 12, 2.4, 2.4, b[3])                        # elbow joint
    cv.set(3, 11, b[5]); cv.set(2, 13, b[1])
    cv.line(2, 10, 5, 10, g[2]); cv.set(4, 10, g[4])           # gold band at the elbow
    cv.ellipse(12, 9.5, 2.4, 2.4, b[3])                        # the claw's palm
    cv.poly([(12, 8), (14, 5), (15, 4), (15, 6), (13, 9)], b[4])          # upper pincer
    cv.poly([(13, 10), (15, 9), (15, 11), (13, 11)], b[3])                 # lower pincer
    cv.set(15, 4, bone_w[2]); cv.set(15, 9, bone_w[2])
    cv.line(8, 11, 8, 13, g[2])                                # gold band on the forearm
    return _outline(cv, darken=3)


megr = ramp("megalodon", "#4a5868", dark=3, light=2)     # the staff's shaft
gumr = ramp("megalodon_gum", "#b03848", dark=3, light=2)


def jaws_staff(size=24):
    """Jaws of Death: a long dark staff (diagonal, head top-right) of shark-grey cartilage bound
    with bone rings, crowned with a fan of serrated megalodon teeth set in a red gum."""
    e = size - 24
    cv = Canvas(size, size)
    for i in range(13 + e):                                    # the shaft
        x, y = 2 + i, 21 + e - i
        cv.set(x, y, megr[1]); cv.set(x + 1, y, megr[2]); cv.set(x, y - 1, megr[2] if i % 4 else bone[2])
    cv.line(0, 23 + e, 2, 21 + e, megr[0])                     # butt
    cv.set(0, 23 + e, bone[3])
    for k in (4, 8):                                           # bone rings
        cv.set(2 + k, 20 + e - k, bone[3]); cv.set(3 + k, 21 + e - k, bone[2])
    hx, hy = 16 + e, 8                                         # the head: a gum crescent
    cv.ellipse(hx, hy, 3.6, 3.6, gumr[2])
    cv.ellipse(hx - 0.5, hy + 0.5, 2.2, 2.2, gumr[1])
    for ang, ln in ((-1.9, 6), (-1.35, 7.5), (-0.8, 8), (-0.25, 7.5), (0.3, 6)):   # the fan of teeth
        import math as _m
        bx, by = hx + _m.cos(ang) * 3.0, hy + _m.sin(ang) * 3.0
        tx, ty = hx + _m.cos(ang) * ln, hy + _m.sin(ang) * ln
        px, py = _m.cos(ang + 1.57) * 1.4, _m.sin(ang + 1.57) * 1.4
        cv.poly([(bx + px, by + py), (tx, ty), (bx - px, by - py)], bone[3])
        cv.set(round((bx + tx) / 2), round((by + ty) / 2), bone[1])          # serration shadow
        cv.set(round(tx), round(ty), bone_w[2])
    return _outline(cv, darken=3)


fleshr = ramp("kraken_flesh", "#d88a7c", dark=3, light=2)


def tentacle_hell():
    """Tentacle Hell (24 px): a dark iron grip ring with five pale-flesh kraken tentacles bursting
    out of it to the top-right, curling and fanned, sucker rows on their undersides."""
    import math as _m
    cv = Canvas(24, 24)
    for k, (ang, ln, curl) in enumerate(((-1.5, 15, 1.4), (-1.05, 19, -1.0), (-0.7, 21, 1.1),
                                          (-0.3, 18, -1.3), (0.15, 14, 1.2))):
        px, py = 5.0, 19.0
        a = ang
        for i in range(ln):
            t = i / ln
            a += curl * 0.06 * (1 + t * 2)
            px += _m.cos(a)
            py += _m.sin(a)
            r = 1.3 * (1 - t) + 0.4
            cv.ellipse(px, py, r, r, fleshr[2] if k % 2 else fleshr[3])
            if i % 3 == 1 and r > 1.0:
                cv.set(round(px - _m.sin(a) * r * 0.6), round(py + _m.cos(a) * r * 0.6), fleshr[4])   # sucker
        cv.set(round(px), round(py), fleshr[1])
    cv.ellipse(4.5, 19.5, 3.2, 3.2, (54, 58, 66))              # the grip ring
    cv.ellipse(4.5, 19.5, 1.6, 1.6, (24, 26, 30))
    cv.set(3, 18, (110, 116, 126))
    return _outline(cv, darken=3)


bloopr = ramp("bloop_hide", "#8a86a8", dark=3, light=2)
bloopg = ramp("bloop_glow", "#5ff0ff", dark=2, light=2)


def bloop_cannon(W=24, H=14):
    """Bloop Cannon: a colossal deep-sea creature made into a cannon (barrel right): a bulbous
    pale-violet skull chamber at the back, a ribbed, tapering body with glowing cyan veins, two
    small dim eyes, a gaping round lamprey maw for a muzzle (rings of teeth round a glowing
    throat) and limp fin-tentacles hanging under it for a grip. W x H canvas, scaled to fit."""
    import math as _m
    cv = Canvas(W, H)
    k = W / 24.0
    cy = H * 0.45
    cv.ellipse(5 * k, cy, 5 * k, H * 0.42, bloopr[2])                       # the skull chamber
    cv.ellipse(4.5 * k, cy - H * 0.12, 3.4 * k, H * 0.22, bloopr[3])
    for i in range(int(14 * k)):                                            # ribbed body, tapering to the maw
        x = 8 * k + i
        t = i / (14 * k)
        r = H * (0.36 - 0.08 * t)
        cv.line(round(x), round(cy - r), round(x), round(cy + r), bloopr[2] if (i // max(1, round(2 * k))) % 2 else bloopr[1])
        cv.set(round(x), round(cy - r), bloopr[3])
    for j in range(3):                                                      # glowing veins
        y0 = cy - H * 0.18 + j * H * 0.18
        for i in range(int(16 * k)):
            x = 3 * k + i
            cv.set(round(x), round(y0 + _m.sin(i * 0.7 + j) * 0.8 * k), bloopg[2] if i % 3 else bloopg[3])
    mx = W - 3 * k                                                          # the maw
    cv.ellipse(mx, cy, 3.2 * k, H * 0.42, bloopr[1])
    cv.ellipse(mx + 0.4 * k, cy, 2.4 * k, H * 0.32, (230, 230, 220))         # ring of teeth
    cv.ellipse(mx + 0.6 * k, cy, 1.7 * k, H * 0.24, bloopg[1])
    cv.ellipse(mx + 0.8 * k, cy, 1.0 * k, H * 0.14, bloopg[4])              # the glowing throat
    for a in range(8):
        ang = a / 8 * _m.tau
        cv.set(round(mx + _m.cos(ang) * 2.4 * k), round(cy + _m.sin(ang) * H * 0.32), (200, 196, 186))
    for ex in (9 * k, 12 * k):                                              # small dim eyes
        cv.set(round(ex), round(cy - H * 0.22), (20, 18, 30))
        cv.set(round(ex), round(cy - H * 0.22) - 1, bloopg[3])
    for f in range(3):                                                      # limp fin-tentacles (the grip)
        x0 = 6 * k + f * 3 * k
        for s in range(int(4 * k) + 1):
            cv.set(round(x0 - s * 0.4), round(cy + H * 0.36 + s), bloopr[1] if s % 2 else bloopr[2])
    return _outline(cv, darken=3)


def ray_whistle():
    """Ray Whistle (16 px): a whistle carved from a manta's cephalic fin, dark blue-black with a
    pale underside, a bone mouthpiece, a round hole, and a yellow spark of voltage crackling
    from its end."""
    b = ramp("whistle_ray", "#24365a", dark=2, light=2)
    cv = Canvas(16, 16)
    cv.ellipse(8.5, 9, 5.5, 3.6, b[2])                         # the body
    cv.ellipse(8.5, 10.2, 4.6, 1.8, (210, 222, 232))           # pale underside
    cv.ellipse(8, 7.6, 3.8, 1.4, b[3])
    cv.ellipse(9.5, 8.2, 1.3, 1.1, (14, 18, 30))               # the hole
    cv.rect(1, 8, 3, 10, bone[2])                              # bone mouthpiece
    cv.set(1, 8, bone[3])
    cv.poly([(13, 7), (15, 5), (15, 7), (14, 8)], b[2])        # the fin tip curling up
    for (x, y) in ((14, 3), (15, 2), (13, 1), (12, 3)):        # a spark of voltage
        cv.set(x, y, (250, 240, 90), emit=0.9)
    cv.set(14, 2, (255, 255, 220), emit=1.0)
    return _outline(cv, darken=3)


JAW_FRAMES = 6


def jaws_fx():
    """The Jaws of Death bite (48 x 48 frames): a bare megalodon jaw skeleton seen head-on, two
    pale bone arches (upper and lower jaw) ringed with rows of serrated teeth pointing into the
    gape, open water showing through; it stretches wide open, then snaps.
    0 nearly shut; 1-3 opening wide; 4 half shut; 5 shut."""
    gapes = [4, 16, 28, 36, 14, 1]
    sh = Canvas(48 * JAW_FRAMES, 48)
    for f, g in enumerate(gapes):
        cv = Canvas(48, 48)
        cx, cy = 24, 24
        for side in (-1, 1):                                  # -1 upper jaw, 1 lower jaw
            yb = cy + side * (g / 2.0)                        # the jaw's inner edge at the middle
            pts = []
            for i in range(25):                               # the arch: a band curving back at the ends
                t = i / 24.0
                x = cx + (t - 0.5) * 44
                bend = (2 * t - 1) ** 2                       # 0 middle, 1 ends
                y = yb + side * 2.0 - side * bend * (g * 0.42 + 2)
                pts.append((x, y))
            for (x0, y0), (x1, y1) in zip(pts, pts[1:]):      # the bone band, 3 px thick
                for k in range(3):
                    col = bone[2] if k == 1 else bone[1]
                    if k == (0 if side < 0 else 2):
                        col = bone[3]
                    cv.line(round(x0), round(y0 + side * k), round(x1), round(y1 + side * k), col)
            n = 11
            for i in range(n):                                # teeth along the inner edge, into the gape
                t = (i + 0.5) / n
                x = cx + (t - 0.5) * 42
                bend = (2 * t - 1) ** 2
                y = yb - side * bend * (g * 0.42 + 2)
                ln = (6.5 - 3.0 * bend) if g > 8 else 3.0
                w = 2.4 - 0.9 * bend
                tip = (x, y - side * ln)
                cv.poly([(x - w, y), (x + w, y), tip], bone_w[2] if i % 2 else bone[3])
                cv.set(round(x - w * 0.5), round(y - side * ln * 0.4), bone[1])   # serration nick
                cv.set(round(tip[0]), round(tip[1]), bone_w[3])
        for sx in (-1, 1):                                    # the hinges where the jaws meet
            cv.ellipse(cx + sx * 22, cy, 2.4, 3.0 + g * 0.12, bone[1])
            cv.set(cx + sx * 22, cy, bone[0])
        sh.paste(shade.outline(cv, darken=3), f * 48, 0)
    return sh


def sand_blob():
    """The launcher's shot: a big lumpy ball of wet sand (14 px)."""
    cv = Canvas(14, 14)
    cv.ellipse(6.5, 6.5, 6, 6, sandr[1])
    cv.ellipse(6, 6, 4.6, 4.6, sandr[2])
    cv.ellipse(5, 4.5, 2.2, 1.8, sandr[3])
    cv.set(4, 3, sandr[4])
    rnd = random.Random(7)
    for _ in range(14):                                        # grains
        x, yy = rnd.randint(2, 11), rnd.randint(2, 11)
        if (x - 6.5) ** 2 + (yy - 6.5) ** 2 < 30:
            cv.set(x, yy, sandr[rnd.choice((0, 1, 3))])
    return _outline(cv, darken=2)


def relic():
    """Shiny Gold Relic: King Crabnaut in gold, claws raised, on a marble plinth (3 x 3 cells)."""
    g = goldr
    cv = Canvas(24, 24)
    cv.rect(3, 19, 20, 23, stone[2])                          # plinth
    cv.rect(3, 19, 20, 19, stone[4])
    cv.rect(4, 22, 19, 22, stone[1])
    for sx in (-1, 1):                                        # legs
        for i in range(3):
            hx = 12 + sx * (3 + i * 2)
            cv.line(hx, 14, hx + sx * 2, 18, g[1])
    cv.ellipse(12, 13, 7, 4.5, g[2])                          # body
    cv.ellipse(11, 12, 5, 2.5, g[3])
    cv.ellipse(10, 11, 2, 1, g[5], emit=0.8)
    for sx in (-1, 1):                                        # arms and raised claws
        cv.line(12 + sx * 6, 12, 12 + sx * 9, 8, g[1])
        cv.ellipse(12 + sx * 9, 5, 2.6, 3.2, g[2])
        cv.ellipse(12 + sx * 9 - sx, 4, 1, 1.2, g[4], emit=0.6)
        cv.set(12 + sx * 9 + sx, 2, g[3])
        cv.line(12 + sx * 2, 9, 12 + sx * 3, 6, g[1])         # eye stalks
        cv.set(12 + sx * 3, 6, (220, 40, 60), emit=1.0)       # ruby eyes
    for x in (10, 12, 14):                                    # the little crown
        cv.set(x, 7, g[4], emit=0.7)
    cv.line(10, 8, 14, 8, g[3])
    return _outline(cv, darken=3)



def weapon_class(it):
    """The four weapon classes: Tidal (spends Tidal Charge), Throwable, Ranged, Melee."""
    if it.get("tide_cost") or it.get("tide_drain"):
        return "Tidal"
    if it["type"] == "throwable":
        return "Throwable"
    if it.get("style") in ("launcher", "book", "boomerang", "boltrain", "gun"):
        return "Ranged"
    return "Melee"


def item_class(it):
    """The class shown on every item: Block, Wall, Tool, Weapon, Armour, Accessory, Mount, Hook,
    Pet, Monument, Decor, Station, Consumable or Material."""
    t = it["type"]
    if it.get("pet"):
        return "Pet"                                   # worn in the Pet equip slot
    if it.get("monument"):
        return "Monument"                              # grand one-of-a-kind placeables (the Sundial)
    if t == "furniture":
        return "Station" if it.get("station") else "Decor"
    return {"block": "Block", "wall": "Wall", "tool": "Tool", "net": "Tool", "utility": "Tool", "weapon": "Weapon",
            "armor": "Armour", "accessory": "Accessory", "mount": "Mount", "hook": "Hook", "pet": "Pet",
            "light": "Decor", "rope": "Block", "charge": "Weapon", "throwable": "Weapon", "consumable": "Consumable", "material": "Material", "group": "Material"}[t]


# Where raw (uncraftable) things come from: shown on hover and in the crafting guide.
SOURCES = {
    "deadmans_mining_kit": "Given at the start (testing kit).",
    "supercrab_plate": "Dropped by King Crabnaut (5-10).",
    "crab_meat": "Dropped by King Crabnaut (9), giant sea spiders (25%), and Giant Hermit Crabs (3-6).",
    "crab_lance": "Dropped by King Crabnaut (one of his four special drops, 1 in 4).",
    "sand_launcher": "Dropped by King Crabnaut (one of his four special drops, 1 in 4).",
    "crabulet": "Dropped by King Crabnaut (one of his four special drops, 1 in 4).",
    "jaws_of_death": "God mode only (the testing weapon).",
    "tentacle_hell": "God mode only (a testing weapon).",
    "ray_whistle": "Dropped by manta rays (7%), which only appear once the Dark Goliath has been beaten.",
    "bloop_cannon": "God mode only (a testing weapon).",
    "crabarang": "Dropped by King Crabnaut (one of his four special drops, 1 in 4).",
    "crab_relic": "Dropped by King Crabnaut.",
    "fish_scanner": "Surface chests (and the testing kit).",
    "dps_meter": "Surface chests.",
    "mermaid_scale": "Drops (always one) when you defeat the cursed merfolk boy who lives by the Tide Beacon.",
    "plant_mush": "Dig the green plant-mush deposits in the Kelp Forest underground.",
    "algae": "Breaking a plant mush block also drops its algae crust; an Algae Vat brews 30 kelp into 10; moss monsters drop 2-3.",
    "kelp_seed": "1 in 10 pieces of kelp you break (small or giant) drops a seed.",
    "bone": "Bonefish (The Wrecks underground) drop one 1 time in 20.",
    "cucumber": "Dropped by sea cucumbers in the Kelp Forest underground.",
    "gloop": "Dropped by blobfish (2-3), rare in the Arctic underground.",
    "sand": "Dig the seabed almost anywhere (Beginner Reef, Rocky Reef).",
    "coralstone": "Only made at the Crumpler: crumple coral into Coral Blocks.",
    "reefrock": "Mine the blue rock under the Beginner Reef.",
    "caverock": "Mine deep cave stone (needs a tier 2 tool, e.g. the Coral Pickaxe).",
    "hardsand": "Dig below the loose sand anywhere.",
    "golden_sand": "God mode only: digging the Kelp Forest seabed gives plain Sand.",
    "mossy_rock": "Mine the mossy rocks of the Kelp Forest.",
    "sediment_rock": "Mine the boulders and pillars of the Rocky Reef (west of the reef).",
    "pebbles": "Dig the pebble beds of the Rocky Reef.",
    "ice": "Mine icebergs in Arctic Waters (far west).",
    "blue_ice": "Mine the deep-blue cores of Arctic icebergs.",
    "silt": "Dig the seabed of Arctic Waters.",
    "frost_rock": "Mine the frosty stone of the Arctic seabed.",
    "wreck_sand": "God mode only: digging The Wrecks seabed gives plain Sand.",
    "grave_rock": "Mine the grey stone of The Wrecks.",
    "darkstone": "Mine the Dark Caverns at the bottom of the world (needs a tier 4 tool, e.g. the Crab Axe).",
    "coral": "Break coral on the Beginner Reef (any tool or weapon).",
    "biog": "Break anything that glows (glowing coral, sea whips, glow plants, the Dark Caverns' glowing plants and dangling glow vines) or defeat glowing creatures (lanternjaws drop 5).",
    "fish_guts": "Every fish drops one when defeated; plankton and krill now and then (10%).",
    "wood": "Mine shipwreck timber in The Wrecks, or hit the floating wreck debris (50% chance each hit).",
    "iron_ore": "Mine iron veins deep underground in every biome (needs a tier 2 pickaxe, e.g. the Coral Pickaxe).",
    "fish_soul": "Ghostfish drop (25%), The Wrecks.",
    "ghostly_curse": "Ghost pirate drop (5%), The Wrecks. You also start with one.",
    "harpoon": "Chests in The Wrecks (the biome item: Harpoon, Row Boat or Cutlass, 30% of chests; always in gold chests).",
    "cutlass": "Chests in The Wrecks (the biome item: Harpoon, Row Boat or Cutlass, 30% of chests; always in gold chests).",
    "book_of_souls": "God mode only for now.",
    "sulphur": "Hit the yellow sulphur deposits around a superhot vent (they grow back).",
    "isopod_husk": "Dropped by ghost lice (the big drifting isopods infesting the wrecks underground).",
    "sharkfin": "Dropped by sharks half the time: whitetip reef sharks, bull sharks, Greenland sharks and dogfish.",
    "mussel": "Mussel stacks in the Rocky Reef's tunnels and on the anemone-covered heaps in the wrecks underground: hit one and the whole stack breaks apart into mussels.",
    "charged_crystal": "Hit a magma charge at a superhot vent; it explodes 3s later and leaves a charged crystal.",
    "urchin_flesh": "Dropped by sea urchins (Rocky Reef).",
    "urchin_spike": "Dropped by sea urchins (Rocky Reef).",
    "fleeting_charm": "Barracuda drop (5%), The Wrecks.",
    "neptune_wings": "Test kit only (not found in the world yet).",
    "loom": "Starting gear (also craftable by hand).",
    "kelp_fiber": "Break giant kelp (several hits) or cut small kelp in the Kelp Forest.",
    "home_pearl": "Starting gear.",
    "coral_shovel": "Starting gear (also craftable at the Coral Platform).",
    "pocket_watch": "Found in the starting chest beside the Tide Beacon.",
    "evil_pearl": "Starting gear.",
    "mini_trident": "Starting gear (in the starting chest beside the Tide Beacon).",
    "dolphin_mount": "Starting gear.",
    "octo_arm": "Starting gear.",
    "current_anklet": "Kelp Forest underground chests (biome item) and gold chests.",
    "fish_skinner": "Beginner Reef underground chests (30%, the biome item) and Reef gold chests.",
    "burrowing_claws": "Rocky Reef underground chests (30%, the biome item) and Rocky gold chests.",
    "kelp_lash": "Kelp Forest underground chests (biome item, shared with the Current Anklet) and Kelp gold chests.",
    "icecaster": "Arctic Waters underground chests (biome item, shared with the Frostbite Ring) and Arctic gold chests.",
    "row_boat": "Chests in The Wrecks (the biome item: Harpoon, Row Boat or Cutlass, 30% of chests; always in gold chests).",
    "ghost_pearl_fragment": "One in every wreck chest; 1 in 20 creatures of The Wrecks drop one.",
    "vengeful_ghost_pearl": "Dropped by The Dead Swarm (boss).",
    "swiftfin_band": "Surface chests.",
    "tiny_glow": "Underground chests (rare) and gold chests.",
    "rubber_glove": "Surface chests.",
    "rusty_goggles": "Underground chests.",
    "resonant_crystal": "Rare white crystal clusters deep underground; only the Julium Pickaxe mines them.",
}


BURROWING_CLAWS = """
.W....W...W.
.b....b...b.
.bW...bW..bW
.ab...ab..ab
.ab...ab..ab
..aa..aa..aa
..daddaddad.
.ddddddddddd
.hddhddhddd.
..hh.hh.hh..
"""
FISH_SKINNER = """
.........W
........ab
.......ab.
......ab..
.....ab...
..g.ab....
..gab.....
...g......
..hh......
.h........
"""
KELP_LASH = """
...aabba....
.ab.....ba..
a.........b.
a..........b
.b.........a
..ba......b.
....baaab...
........b...
.......hh...
......hh....
.....hh.....
....h.......
"""
ICECASTER = """
.....W.....
....WcW....
...WcccW...
..WccbccW..
...WcccW...
....WcW....
.....W.....
.....h.....
....ghg....
.....h.....
.....h.....
.....h.....
.....h.....
....hh.....
"""
ROW_BOAT = """
.........r....
........r.....
aa.....r....aa
abaaaaaaaaaaba
abbbbbbbbbbbba
.abccccccccba.
..abbbbbbbba..
...aaaaaaaa...
"""
CHAIN = """
..aa..
.a..a.
.a..a.
..ab..
..bb..
.b..b.
.b..b.
..ba..
..aa..
.a..a.
.a..a.
..aa..
"""
MER_SCALE = """
...aa...
..abba..
.abcWba.
.abccba.
abcccdba
abccddba
.abddba.
..aaaa..
"""
PEARL_FRAG = """
..aW....
.abba...
abbbba..
.abbbba.
..abbba.
...aaa..
"""
EMPTY_PEARL = """
...aaaa...
..abbbba..
.abWccbba.
abWc..cbba
abc....cba
abc....cba
abbc..ccba
.abbccbba.
..abbbba..
...aaaa...
"""
VENGEFUL_PEARL = """
...aaaa...
..abbbba..
.abWccbba.
abWcrrcbba
abcrRRrcba
abcrRRrcba
abbcrrccba
.abbccbba.
..abbbba..
...aaaa...
"""
SWIFTFIN_BAND = """
.....f......
....ff......
...fff......
..aaaaaaa...
.abbbbbbba..
ab.......ba.
ab.......ba.
.abbbbbbba..
..aaaaaaa...
........s.s.
.......s.s..
......s.s...
"""
SWIFTERFIN_BAND = """
...f..f.....
..ff.ff.....
.fffffff....
..aaaaaaa...
.abbbbbbba..
ab..o.o..ba.
ab.......ba.
.abbbbbbba..
..aaaaaaa...
........s.s.
.......s.s..
......s.s...
"""
TINY_GLOW = """
............
..w......w..
.ww..aa..ww.
.www.ab.www.
..wwabbawww.
...abWWba...
...abWWba...
....abba....
.....aa.....
............
"""
RUBBER_GLOVE = """
...a.a.a....
..abababa...
..abababab..
..abbbbbbba.
..abbbbbbba.
.aabbbbbbba.
abbabbbbbba.
.abbbbbbba..
..abbbbba...
...accca....
...acccca...
...aaaaaa...
"""
RUSTY_GOGGLES = """
............
.aaaa..aaaa.
abccbaabccba
abcWcbbcWcba
abccbaabccba
.aaaa..aaaa.
s..........s
.s........s.
..ssssssss..
............
"""
# a safe: riveted body, hinges, gold combination dial, spoke handle
IRON_VAULT = """
.aaaaaaaaaaaaaa.
abWbbbbbbbbbbWba
abaaaaaaaaaaaaba
abaWWWWWWWWWWaba
aGaWcaaaccccbaba
abaWagGgachcbaba
abaWaGWGahhhbaba
abaWagGgachcbaba
aGaWcaaaccccbaba
abaWccccccccbaba
abaaaaaaaaaaaaba
abWbbbbbbbbbbWba
aaaaaaaaaaaaaaaa
.aa..........aa.
"""
RESONANT = """
.....W......
....WcW.....
....WcW..W..
..W.WcW.WcW.
.WcWWcWWWcW.
.WccWcWcWpW.
.WcpWcWccW..
..WcWcWpcW..
..WcccccW...
...aaaaa....
"""


def boat_frames():
    """Row Boat ride sheet: 4 frames, 40x26 each, facing right. A planked hull (4 x 3 tiles)
    that hides the rider's tail, a seat rim, and an oar sweeping through one stroke."""
    import math
    frames = []
    for f in range(4):
        cv = Canvas(40, 26)
        for y in range(12, 22):                          # hull: wide rim, narrowing keel
            inset = max(0, (y - 14)) * 2 // 2 + (1 if y >= 19 else 0)
            for x in range(4 + inset, 36 - inset):
                k = 3 if y == 12 else (2 if (y - 12) % 3 else 1)
                if x in (4 + inset, 35 - inset):
                    k = 0
                cv.set(x, y, boatr[k])
        for x in (3, 36):                                # bow and stern posts
            for y in range(9, 13):
                cv.set(x, y, boatr[1])
        for x in range(8, 33, 6):                        # plank nails
            cv.set(x, 15, boatr[4])
        a = math.radians([-60, -25, 15, -20][f])         # oar: pivot at the rim, sweeping the stroke
        px, py = 22, 12
        for i in range(-5, 15):
            x = round(px + math.sin(a) * i)
            y = round(py + math.cos(a) * i)
            if 0 <= x < 40 and 0 <= y < 26:
                cv.set(x, y, wood[3] if i < 10 else wood[4])
                if i >= 10:
                    for ox in (-1, 1):
                        if 0 <= x + ox < 40:
                            cv.set(x + ox, y, wood[4])
        frames.append(_outline(cv, darken=3))
    sheet = Canvas(160, 26)
    for i, fr in enumerate(frames):
        sheet.paste(fr, i * 40, 0)
    return sheet


def chain_seg():
    """One 8px link of hanging iron chain (two links per cell)."""
    cv = Canvas(4, 8)
    for y in range(8):
        k = y % 4
        if k in (0, 3):
            cv.set(1, y, ironi[3]); cv.set(2, y, ironi[3])
        else:
            cv.set(0 if k == 1 else 3, y, ironi[2]); cv.set(3 if k == 1 else 0, y, ironi[1])
    return cv


def resonant_cluster(w, h, seed):
    """A big quartz cluster of resonant crystal: separate hexagonal prisms fanning out from a
    rocky foot, each with a shaded left face, a bright right face, a pale ridge and a pointed
    tip; a pink blush toward the base. Its glow layer is the bright parts."""
    import random as _r
    rr = _r.Random(seed)
    cv = Canvas(w, h)
    prisms = [(-0.35, 3, h - 9), (0.4, 3, h - 8), (-0.12, 4, h - 2), (0.15, 4, h - 4), (0.0, 3, h - 12)]
    xs = [3, w - 5, w // 2 - 2, w // 2 + 2, w // 2]
    for (lean, bw, tall), x0 in sorted(zip(prisms, xs), key=lambda p: -p[0][2]):   # tallest at the back
        for y in range(tall):
            yy = h - 2 - y
            cx = x0 + lean * y
            tip = tall - y                                   # rows left to the top
            half = min(bw, tip)                              # narrows to a point
            for dx in range(-half, half + 1):
                x = int(round(cx + dx * 0.5))
                if not 0 <= x < w:
                    continue
                if dx == -half:
                    col = resor[1]                           # dark left edge
                elif dx == half:
                    col = resor[4]                           # bright right edge
                elif dx < 0:
                    col = resor[2]                           # shaded face
                elif dx == 0:
                    col = (255, 255, 255) if tip > 2 else resor[4]   # the ridge
                else:
                    col = resor[3]
                if y < 4 and dx != half:
                    col = resop[2] if dx < 0 else resop[3]   # pink blush at the base
                cv.set(x, yy, col)
    for x in range(1, w - 1):                                # a rocky foot
        cv.set(x, h - 1, (62, 58, 72) if rr.random() < 0.7 else (84, 78, 96))
    return _outline(cv, darken=3)


def build():
    out = {}
    tool_icons = {
        "coral_helmet": icon(HELM, {"a": coralp[1], "b": coralp[2], "c": coralp[3]}),
        "coral_chestplate": icon(MAIL, {"a": coralp[1], "b": coralp[2], "c": coralp[3]}),
        "coral_tail": icon(GREAVES, {"a": coralp[1], "b": coralp[2], "c": coralp[3]}),
        "current_anklet": icon(ANKLET, {"a": R.gold[3], "b": R.crystal[4]}, glow={"b": 0.6}),
    }
    tool_icons |= {
        "gold_trident": trident(False, gold=True),
        "gold_trident_held": trident(False, held_n("gold_trident"), gold=True),
        "kelp_fiber": icon(FIBER, {"a": kelpr[1], "b": kelpr[3]}),
        "coral": icon(CORAL, {"a": coralp[3], "b": coralp[2], "c": coralp[1]}),
        "biog": icon(BIOG, {"g": glandr[1], "G": glandr[3], "Y": glandr[4]}, glow={"g": 0.4, "G": 0.8, "Y": 1.0}),
        "fish_guts": icon(GUTS, {"a": gutr[1], "b": gutr[3]}),
        "glow_patch": icon(GLOW_PATCH, {"a": coralp[1], "b": coralp[3], "c": coralp[2], "g": glandr[2], "G": glandr[3],
                                         "Y": glandr[4], "W": (235, 255, 245)},
                           glow={"g": 0.5, "G": 0.9, "Y": 1.0, "W": 1.0}),
        "pocket_watch": icon(POCKET_WATCH, {"a": R.gold[1], "b": R.gold[3], "c": R.gold[2], "d": R.gold[4],
                                            "W": pearl[-1], "k": (40, 34, 52)}),
        "home_pearl": icon(HOME_PEARL, {"a": pearl[1], "b": pearl[3], "W": pearl[-1], "G": R.crystal[3], "Y": R.crystal[5]},
                           glow={"G": 0.6, "Y": 1.0}),
        "evil_pearl": icon(EVIL_PEARL, {"a": evil[0], "b": evil[1], "c": evil[2], "R": (200, 40, 70), "r": (255, 110, 120)},
                           glow={"R": 0.7, "r": 1.0}),
        "coral_pickaxe": icon(PICKAXE, {"a": coralp[1], "b": coralp[2], "c": coralp[3], "w": wood[2], "g": wood[1]}),
        "coral_shovel": icon(CORAL_SHOVEL, {"a": coralp[1], "b": coralp[2], "c": coralp[3], "w": wood[2], "g": wood[1]}),
        "coral_spear": coral_spear(12),
        "coral_spear_held": coral_spear(held_n("coral_spear")),
        "mini_trident": mini_trident(),
        "mini_trident_held": mini_trident(held_n("mini_trident")),
        "isopod_husk": icon(ISO_HUSK, {"a": isor[0], "b": isor[2], "c": isor[3]}),
        "isopod_helmet": icon(ISO_HELM, {"a": isor[0], "b": isor[2], "c": isor[4]}),
        "isopod_chestplate": icon(ISO_MAIL, {"a": isor[0], "b": isor[2], "c": isor[4]}),
        "isopod_tail": icon(ISO_TAIL, {"a": isor[0], "b": isor[2], "c": isor[4]}),
        "sharkfin": icon(SHARKFIN, {"a": finr[0], "b": finr[2], "c": finr[3], "W": finr[4]}),
        "fin_potion": icon(FIN_POTION, {"c": wood[1], "k": pearl[2], "g": glassr[2], "R": finpot[2], "r": finpot[1],
                                        "W": finpot[4], "F": finr[1]}),
        "fish_juice": icon(JUICE, {"c": wood[1], "k": pearl[2], "g": glassr[2], "R": juicer[2], "r": juicer[1], "W": juicer[4]}),
        "swifterfin_band": icon(SWIFTERFIN_BAND, {"a": teal[1], "b": teal[3], "f": silver[3], "o": R.gold[3], "s": pearl[-1]},
                                glow={"o": 0.5}),
        "swiftfin_band": icon(SWIFTFIN_BAND, {"a": teal[1], "b": teal[3], "f": silver[3], "s": pearl[-1]}),
        "tiny_glow": icon(TINY_GLOW, {"w": faew[1], "a": faer[1], "b": faer[3], "W": faer[4]}, glow={"b": 0.7, "W": 1.0, "w": 0.3}),
        "rubber_glove": icon(RUBBER_GLOVE, {"a": rubber[0], "b": rubber[2], "c": rubber[1]}),
        "rusty_goggles": icon(RUSTY_GOGGLES, {"a": rust[1], "b": rust[0], "c": lens[2], "W": lens[4], "s": wood[1]}),
        "glow_juice": icon(JUICE, {"c": wood[1], "k": pearl[2], "g": glassr[2], "R": glowj[2], "r": glowj[1], "W": glowj[4]},
                           glow={"R": 0.7, "r": 0.5, "W": 1.0}),
        "frenzying_potion": icon(JUICE, {"c": wood[1], "k": pearl[2], "g": glassr[2], "R": frenzyj[2], "r": frenzyj[1],
                                         "W": frenzyj[4]}, glow={"R": 0.5, "W": 0.8}),
        "dolphin_mount": icon(DOLPHIN_ICON, {"b": dolr[1], "B": dolr[2], "W": dolr[4], "e": (20, 20, 30), "r": cord[2]}),
        "octo_arm": icon(OCTO_ARM, {"a": octor[0], "b": octor[2], "s": octor[4]}),
        "urchin_flesh": icon(URCHIN_FLESH, {"a": roe[0], "b": roe[2], "c": roe[1], "W": roe[4]}),
        "urchin_spike": icon(URCHIN_SPIKE, {"a": spiker[0], "b": spiker[2], "W": pearl[2]}),
        "kelp_rope": icon(KELP_ROPE, {"a": roper[1], "b": roper[3], "W": roper[4]}),
        "fleeting_charm": icon(FLEETING_CHARM, {"a": cord[2], "c": silver[0], "d": silver[2], "e": silver[4]}),
        "iron_bar": icon(IRON_BAR, {"a": ironi[0], "b": ironi[2], "c": ironi[1], "W": ironi[4]}),
        "coral_hammer": icon(HAMMER, {"a": coralp[1], "b": coralp[2], "c": coralp[3], "w": wood[2], "g": wood[1]}),
        "wooden_hammer": icon(HAMMER, {"a": wood[0], "b": wood[2], "c": wood[3], "w": wood[1], "g": wood[0]}),
        "iron_hammer": icon(HAMMER, {"a": ironi[1], "b": ironi[2], "c": ironi[3], "w": wood[2], "g": wood[1]}),
        "iron_pickaxe": icon(PICKAXE, {"a": ironi[1], "b": ironi[2], "c": ironi[3], "w": wood[2], "g": wood[1]}),
        "iron_shovel": icon(CORAL_SHOVEL, {"a": ironi[1], "b": ironi[2], "c": ironi[3], "w": wood[2], "g": wood[1]}),
        "iron_spike": icon(IRON_SPIKE, {"a": ironi[1], "b": ironi[3], "W": ironi[4], "w": wood[2]}),
        "iron_spike_held": _outline(lengthen(Canvas.from_ascii(IRON_SPIKE, {"a": ironi[1], "b": ironi[3], "W": ironi[4],
                                                                        "w": wood[2]}), held_n("iron_spike"), -1), darken=3),
        "iron_spear": spear(ironi, wood),
        "julium_throw_spear": _outline(_jul.jspear(12, wood), darken=3),
        "iron_helmet": icon(HELM, {"a": ironi[1], "b": ironi[2], "c": ironi[3]}),
        "iron_chestplate": icon(MAIL, {"a": ironi[1], "b": ironi[2], "c": ironi[3]}),
        "iron_tail": icon(GREAVES, {"a": ironi[1], "b": ironi[2], "c": ironi[3]}),
        "wood_helmet": icon(HELM, {"a": woodarm[1], "b": woodarm[2], "c": woodarm[3]}),
        "wood_chestplate": icon(MAIL, {"a": woodarm[1], "b": woodarm[2], "c": woodarm[3]}),
        "wood_tail": icon(GREAVES, {"a": woodarm[1], "b": woodarm[2], "c": woodarm[3]}),
        "fish_scanner": icon(FISH_SCANNER, {"a": ironi[0], "b": ironi[2], "c": (20, 60, 70), "d": (110, 255, 200),
                                            "W": ironi[4]}, glow={"d": 1.0}),
        "dps_meter": icon(DPS_METER, {"a": ironi[0], "b": ironi[2], "c": (24, 30, 44), ".": (36, 46, 64),
                                      "r": (230, 80, 70), "y": (250, 210, 80), "g": (110, 230, 120),
                                      "n": (255, 240, 220), "W": ironi[4]}, glow={"n": 0.6}),
        "deadmans_mining_kit": icon(MINING_KIT, {"a": ironi[1], "c": ironi[2], "W": ironi[4], "h": wood[2],
                                                  "l": woodarm[0], "m": woodarm[2], "k": bone[3], "e": bone[0]}),
        "algae": icon(ALGAE, {"a": algr[1], "b": algr[2], "c": algr[3]}),
        "cucumber": icon(CUCUMBER, {"a": cucr[0], "b": cucr[2], "c": cucr[3]}),
        "gloop": icon(GLOOP, {"a": gloopr[1], "b": gloopr[2], "c": gloopr[3], "W": gloopr[4]}),
        "iron_plate": icon(IRON_PLATE, {"a": ironi[0], "b": ironi[2], "c": ironi[1], "W": ironi[4]}),
        "cutlass": icon(CUTLASS, {"a": ironi[1], "b": ironi[3], "W": ironi[4], "g": goldr[2], "h": wood[1]}),
        "harpoon": icon(HARPOON, {"a": ironi[1], "b": ironi[2], "W": ironi[4], "s": wood[2], "r": cord[2]}),
        "fish_soul": icon(FISH_SOUL, {"a": ghost[1], "b": ghost[3], "W": ghost[4]}, glow={"b": 0.6, "W": 1.0}),
        "ghost_charmer": icon(GHOST_CHARMER, {"a": cord[2], "c": ghost[1], "G": ghost[3], "W": ghost[4]},
                              glow={"G": 0.7, "W": 1.0}),
        "ghostly_curse": icon(GHOSTLY_CURSE, {"a": cord[1], "b": bone_w[2], "k": (40, 60, 70)}, glow={"b": 0.35}),
        "book_of_souls": icon(BOOK_SOULS, {"a": tome[0], "b": tome[1], "p": bone_w[2], "G": ghost[3], "W": ghost[4]},
                              glow={"G": 0.8, "W": 1.0}),
        "wood": icon(WOOD_LOG, {"a": wood[0], "b": wood[2], "c": wood[3], "r": wood[1]}),
        "sulphur": icon(SULPHUR, {"a": sulr[0], "b": sulr[2], "c": sulr[1], "W": sulr[4]}),
        "gunpowder": icon(GUNPOWDER, {"a": powr[0], "b": powr[2], "c": powr[1], "W": powr[4]}),
        "mussel": icon(MUSSEL, {"a": musr[0], "b": musr[1], "c": musr[3]}),
        "cooked_mussel": icon(COOKED_MUSSEL, {"a": musr[0], "b": musr[2], "O": meat[2], "o": meat[1]}),
        "dynamite": icon(DYNAMITE, {"a": wood[0], "b": wood[1], "c": wood[2], "r": tntr[2], "W": bone_w[3], "f": roper[1],
                                    "s": mag[4], "Y": mag[2]}, glow={"s": 1.0, "Y": 0.6}),
        "charged_crystal": _outline(gems.cluster(10, 8, MAGMA_GEM, [(2, 5, 1.2, -0.8), (7, 6, 1.3, 0.8), (5, 8, 1.8, 0.2)],
                                                 emit=0.8), darken=3),
        "fish_snack": icon(FISH_SNACK, {"a": fried[0], "b": fried[2], "W": fried[4], "c": wood[2]}),
        "sulphur_screen": icon(SULPHUR_SCREEN, {"a": powr[0], "b": powr[2], "r": roper[2], "f": cord[2],
                                                "F": (255, 170, 60)}, glow={"F": 1.0}),
        "supercrab_plate": icon(SUPERCRAB_PLATE, {"a": crabr[0], "b": crabr[2], "c": crabr[3], "W": crabr[5]}),
        "crab_meat": icon(CRAB_MEAT, {"r": crabred[1], "R": crabred[3], "m": crabmeat[2], "W": crabmeat[3], "p": crabmeat[1]}),
        "crab_delight": icon(CRAB_DELIGHT, {"r": crabred[1], "R": crabred[3], "W": crabred[4], "m": crabmeat[2],
                                            "p": crabmeat[1], "g": kelpr[3], "k": pearl[1], "K": pearl[3]}),
        "crab_axe": icon(CRAB_AXE, {"a": crabr[0], "b": crabr[2], "c": crabr[3], "W": crabr[5], "w": wood[2], "g": goldr[2]}),
        "crab_lance": crab_lance(),
        "crab_lance_held": crab_lance(held_n("crab_lance")),
        "jaws_of_death": jaws_staff(),
        "tentacle_hell": tentacle_hell(),
        "ray_whistle": ray_whistle(),
        "bloop_cannon": bloop_cannon(),
        "bloop_cannon_held": bloop_cannon(40, 22),
        "jaws_of_death_held": jaws_staff(held_n("jaws_of_death")),
        "sand_launcher": sand_launcher(),
        "crabarang": crabarang(),
        "crabulet": icon(CRABULET, {"a": goldr[2], "b": crabr[1], "c": crabr[3], "W": (230, 60, 80)}, glow={"W": 0.7}),
        "crabplate_helmet": icon(HELM, {"a": crabr[0], "b": crabr[2], "c": crabr[4]}),
        "crabplate_chestpiece": icon(MAIL, {"a": crabr[0], "b": crabr[2], "c": crabr[4]}),
        "crabplate_legs": icon(GREAVES, {"a": crabr[0], "b": crabr[2], "c": crabr[4]}),
        "neptune_wings": icon(NEPTUNE_WINGS, {"a": goldr[1], "b": teal[1], "c": teal[3], "G": pearl[-1]},
                              glow={"G": 0.8}),
        "burrowing_claws": icon(BURROWING_CLAWS, {"a": bone[1], "b": bone[3], "W": bone[4], "d": wood[1], "h": wood[0]}),
        "fish_skinner": icon(FISH_SKINNER, {"a": ironi[1], "b": ironi[3], "W": ironi[4], "g": goldr[2], "h": wood[1]}),
        "kelp_lash": icon(KELP_LASH, {"a": lashr[1], "b": lashr[3], "h": wood[1]}),
        "icecaster": icon(ICECASTER, {"c": icer[3], "b": icer[2], "W": icer[4], "h": wood[1], "g": goldr[2]},
                          glow={"c": 0.5, "W": 0.9}),
        "row_boat": icon(ROW_BOAT, {"a": boatr[0], "b": boatr[2], "c": boatr[3], "r": wood[2]}),
        "chain": icon(CHAIN, {"a": ironi[2], "b": ironi[3]}),
        "mermaid_scale": icon(MER_SCALE, {"a": teal[0], "b": teal[1], "c": teal[3], "d": gpearl[2], "W": pearl[-1]}),
        "ghost_pearl_fragment": icon(PEARL_FRAG, {"a": gpearl[1], "b": gpearl[3], "W": gpearl[4]}, glow={"b": 0.5, "W": 0.9}),
        "empty_ghost_pearl": icon(EMPTY_PEARL, {"a": gpearl[0], "b": gpearl[2], "c": gpearl[3], "W": gpearl[4]},
                                  glow={"c": 0.4, "W": 0.8}),
        "vengeful_ghost_pearl": icon(VENGEFUL_PEARL, {"a": gpearl[0], "b": gpearl[2], "c": gpearl[3], "W": gpearl[4],
                                                      "r": vpearl[2], "R": vpearl[4]},
                                     glow={"c": 0.4, "W": 0.8, "r": 0.7, "R": 1.0}),
        "resonant_crystal": icon(RESONANT, {"a": (70, 66, 80), "c": resor[3], "p": resop[2], "W": resor[4]},
                                 glow={"c": 0.4, "W": 0.7, "p": 0.4}),
    }
    for k, cv in tool_icons.items():
        EXPORT[k] = f"game/assets/items/{k}.png"
        out[k] = cv
    fk = {"a": coralp[3], "b": coralp[2], "c": coralp[1], "d": stone[2], "s": pearl[3], "e": R.crystal[4]}
    ck = {"a": coralp[1], "b": coralp[2], "c": coralp[4], "p": coralp[0], "o": shellp[4]}   # living coral
    furniture = {
        "blender": icon(BLENDER, {"a": glassr[1], "G": glassr[3], "W": glassr[4], "R": juicer[2], "r": juicer[1],
                                  "S": stone[3], "c": stone[1], "d": stone[2], "E": R.crystal[4]}),
        "coral_shelf": icon(CORAL_SHELF, ck | {"p": shellp[3], "s": teal[3], "o": goldr[2]}),
        "furnace": icon(FURNACE, {"a": furn[0], "b": furn[2], "c": furn[3], "O": mag[1], "Y": mag[3], "W": mag[4]},
                        glow={"O": 0.6, "Y": 0.9, "W": 1.0}),
        "anvil": icon(ANVIL, {"a": ironr[0], "b": ironr[2], "W": ironr[4], "c": ironr[1]}),
        "loom": icon(LOOM, {"a": wood[1], "b": wood[2], "g": kelpr[2], "W": roper[3], "k": kelpr[1]}),
        "iron_vault": icon(IRON_VAULT, {"a": vaultr[0], "b": vaultr[2], "c": vaultr[1], "W": vaultr[3], "g": goldr[1],
                                        "G": goldr[3], "h": vaultr[4]}),
        "crab_relic": relic(),
    }
    for k, cv in furniture.items():
        EXPORT[k] = f"game/assets/items/{k}.png"
        out[k] = cv
    for k, cv in list(_furn.art().items()) + list(_farm.art(icon).items()) + list(_night.art(icon).items()) + list(_sponge.art(icon).items()):
        EXPORT[k.replace("/", "_")] = f"game/assets/items/{k}.png"
        out[k.replace("/", "_")] = cv
    shapes = {"bar": IRON_BAR, "pick": PICKAXE, "shovel": CORAL_SHOVEL, "hammer": HAMMER, "helm": HELM,
              "mail": MAIL, "greaves": GREAVES, "skinner": FISH_SKINNER, "screen": SULPHUR_SCREEN}
    for k, cv in _jul.art(icon, shapes, _outline, coral_spear, held_n).items():
        EXPORT[k] = f"game/assets/items/{k}.png"
        out[k] = cv
    for k, cv in _gol.art(icon, {"goggles": RUSTY_GOGGLES, "helm": HELM, "mail": MAIL, "greaves": GREAVES,
                                    "juice": JUICE, "wood": wood, "pearl": pearl, "glass": glassr}, _outline).items():
        EXPORT[k] = f"game/assets/items/{k}.png"
        out[k] = cv
    for k, cv in _gold.art(icon, shapes, _outline, spear).items():
        EXPORT[k] = f"game/assets/items/{k}.png"
        out[k] = cv
    for k, cv in _nar.art(icon, {"helm": HELM, "mail": MAIL, "greaves": GREAVES, "juice": JUICE, "wood": wood,
                                 "pearl": pearl, "glass": glassr}).items():
        EXPORT[k] = f"game/assets/items/{k}.png"
        out[k] = cv
    for k, cv in _ti.art(icon, dict(shapes, harpoon=HARPOON), _outline, spear).items():
        EXPORT[k] = f"game/assets/items/{k}.png"
        out[k] = cv
    for k, cv in _col.art(icon, {"helm": HELM, "mail": MAIL, "greaves": GREAVES}).items():
        EXPORT[k] = f"game/assets/items/{k}.png"
        out[k] = cv
    for k, cv in _mid.art(icon, {"juice": JUICE, "wood": wood, "pearl": pearl, "glass": glassr}).items():
        EXPORT[k] = f"game/assets/items/{k}.png"
        out[k] = cv
    for k, cv in _troph.art(_outline).items():
        EXPORT[k] = f"game/assets/items/{k}.png"
        out[k] = cv
    for k, cv in _volt.art(icon, _outline).items():
        EXPORT[k] = f"game/assets/items/{k}.png"
        out[k] = cv
    for k, cv in _tidal.art(icon).items():
        EXPORT[k] = f"game/assets/ui/{k}.png" if k.startswith("tide_") else f"game/assets/items/{k}.png"
        out[k] = cv
    for k, cv in _vital.art(icon, heart).items():
        EXPORT[k] = _vital.export_path(k)
        out[k] = cv
    for k, cv in list(_tools.art(_outline).items()) + list(_armour.art(_outline).items()) + list(_mats.art(_outline).items()) + list(_misc.art(_outline).items()) + list(_potions.art(_outline).items()) + list(_ammo.art(_outline).items()) + list(_gulper.art(_outline).items()):   # tool_art.py, armour_art.py
        EXPORT[k] = f"game/assets/items/{k}.png"
        out[k] = cv
    for k, cv in _gulper.shots().items():               # the Gulper Gun's navy eel shot
        EXPORT[k] = f"game/assets/items/{k}.png"
        out[k] = cv
    for k, cv in _ammo.shots(out).items():              # ball ammo as gun shots (same sprite x 16 angles)
        EXPORT[k] = f"game/assets/items/{k}.png"
        out[k] = cv
    for k, cv in _sconce.art(out).items():              # <light>_wall.png: mounted on a side block
        EXPORT[k] = f"game/assets/items/{k}.png"
        out[k] = cv
    sponge_decor = []                                      # world sea sponges (decor kinds sponge / sponge_small)
    for k, (cv, kind, desc) in _sponge.decor().items():
        EXPORT[k] = f"game/assets/decor/sponge/{k}.png"
        out[k] = cv
        sponge_decor.append({"name": k, "category": "decor", "kind": kind, "desc": desc,
                             "file": f"assets/decor/sponge/{k}.png", "w": int(cv.w), "h": int(cv.h),
                             "sway": 0.0, "front": False, "glow": False})
    write_manifest("assets/decor/sponge/sponges.json", sponge_decor)

    full = heart(heart_r, shine=True)
    empty = heart(heart_empty_r, shine=False)
    for k, cv in (("heart_full", full), ("heart_empty", empty)):
        EXPORT[k] = f"game/assets/ui/{k}.png"
        out[k] = cv
    half = empty                                   # (lineup slot)

    cr = cracks()
    out["crack"] = cr
    EXPORT["crack"] = "game/assets/fx/crack.png"

    bk = {"P": pearl[3], "W": (255, 255, 255), "s": shellp[1], "S": shellp[3],
          "k": stone[2], "K": stone[3], "G": R.crystal[5]}
    bcn = _outline(Canvas.from_ascii(BEACON, bk, glow={"P": 1.0, "W": 1.0, "G": 1.0}), darken=3)
    out["beacon"] = bcn
    EXPORT["beacon"] = "game/assets/decor/beacon.png"
    out["magma_charge"] = _outline(gems.cluster(16, 15, MAGMA_GEM, [(3, 8, 1.6, -1.4), (13, 9, 1.6, 1.4),
                                                                    (7, 15, 2.6, 0.2), (10, 7, 1.4, 0.7)],
                                                emit=0.8), darken=3)   # same gem look as julium (pixelkit.gems)
    EXPORT["magma_charge"] = "game/assets/decor/magma_charge.png"
    for k, art, cols, gl in (
            ("sulphur_deposit", SULPHUR_DEPOSIT, {"a": sulr[0], "b": sulr[2], "c": sulr[1], "W": sulr[4]}, {"W": 0.4}),):
        out[k] = icon(art, cols, glow=gl)
        EXPORT[k] = f"game/assets/decor/{k}.png"
    out["kelp_rope_seg"] = rope_seg()
    EXPORT["kelp_rope_seg"] = "game/assets/items/kelp_rope_seg.png"
    out["row_boat_ride"] = boat_frames()
    EXPORT["row_boat_ride"] = "game/assets/items/row_boat_ride.png"
    out["chain_seg"] = chain_seg()
    EXPORT["chain_seg"] = "game/assets/items/chain_seg.png"
    rc = resonant_cluster(16, 24, 7)                    # the big crystal (world + placed): player-sized
    out["resonant_crystal_big"] = rc
    EXPORT["resonant_crystal_big"] = "game/assets/decor/resonant_crystal.png"
    rg = rc.copy()
    for y in range(rg.h):
        for x in range(rg.w):
            c = rg.get(x, y)
            if c[3] and sum(c[:3]) > 420:
                rg.set(x, y, (255, 240, 248, 200))
            else:
                rg.set(x, y, (0, 0, 0, 0))
    out["resonant_crystal_glow"] = rg
    EXPORT["resonant_crystal_glow"] = "game/assets/decor/resonant_crystal_glow.png"
    out["sand_blob"] = sand_blob()
    EXPORT["sand_blob"] = "game/assets/fx/sand_blob.png"
    out["jaws_bite"] = jaws_fx()
    EXPORT["jaws_bite"] = "game/assets/fx/jaws_bite.png"
    out["beam"] = beam()
    EXPORT["beam"] = "game/assets/fx/beam.png"

    items = [
        # blocks: "tile" = Mat index in world.gd; hardness in seconds at tool power 1
        dict(id="sand", name="Sand", type="block", tile=0, desc="Loose seabed sand. Roll it into Sand Balls at the Furnace for ball-ammo weapons."),
        dict(id="coralstone", name="Coral Block", type="block", tile=1, desc="Porous coral stone, crumpled from coral at the Crumpler. Breaks back into coral; mainly for Coral Bricks."),
        dict(id="reefrock", name="Reef Rock", type="block", tile=2, desc="Dense blue rock."),
        dict(id="caverock", name="Cave Rock", type="block", tile=3, desc="Hard dark stone from the depths."),
        dict(id="hardsand", name="Hardened Sand", type="block", tile=4, desc="Compacted sand from under the seabed."),
        dict(id="golden_sand", name="Golden Sand", type="block", tile=5, desc="Warm golden sand from the Kelp Forest."),
        dict(id="mossy_rock", name="Mossy Rock", type="block", tile=6, desc="Dark algae-covered rock from the Kelp Forest."),
        dict(id="sediment_rock", name="Sediment Rock", type="block", tile=7, desc="Layered orange-brown sedimentary stone from the Rocky Reef's boulders and pillars."),
        dict(id="pebbles", name="Pebbles", type="block", tile=8, desc="A packed bed of colourful Rocky Reef pebbles."),
        dict(id="ice", name="Sea Ice", type="block", tile=9, desc="Pale glassy ice cut from an Arctic iceberg."),
        dict(id="blue_ice", name="Glacial Ice", type="block", tile=10, desc="Dense deep-blue ice from an iceberg's core."),
        dict(id="silt", name="Arctic Silt", type="block", tile=11, desc="Pale blue-grey silt from the Arctic seabed."),
        dict(id="frost_rock", name="Frost Rock", type="block", tile=12, desc="Frost-crusted stone from the Arctic seabed."),
        dict(id="wreck_sand", name="Wreck Sand", type="block", tile=13, desc="Grey-beige sand from the floor of The Wrecks."),
        dict(id="grave_rock", name="Grave Rock", type="block", tile=14, desc="Dark grey stone from The Wrecks."),
        dict(id="darkstone", name="Darkstone", type="block", tile=32,
             desc="Near-black glassy stone from the Dark Caverns at the bottom of the world. Needs a tier 4 tool (Crab Axe)."),
        dict(id="sand_wall", name="Sand Wall", type="wall", wall=0, desc="Background wall. Place behind builds."),
        dict(id="coral_wall", name="Coral Wall", type="wall", wall=1, desc="Background wall of coral."),
        dict(id="reef_wall", name="Reef Rock Wall", type="wall", wall=2, desc="Background wall."),
        dict(id="cave_wall", name="Cave Rock Wall", type="wall", wall=3, desc="Background wall."),
        dict(id="darkstone_wall", name="Darkstone Wall", type="wall", wall=32, desc="Background wall of near-black darkstone."),
        dict(id="hardsand_wall", name="Hardened Sand Wall", type="wall", wall=4, desc="Background wall."),
        dict(id="ice_wall", name="Ice Wall", type="wall", wall=9, desc="Background wall of frosted ice."),
        dict(id="hull_wall", name="Hull Wall", type="wall", wall=15, desc="Dark ship planking for a background wall."),
        dict(id="coral_helmet", name="Coral Helmet", type="armor", slot="head", defense=2, desc="+2 defense."),
        dict(id="coral_chestplate", name="Coral Chestplate", type="armor", slot="body", defense=3, desc="+3 defense."),
        dict(id="coral_tail", name="Coral Tail Guard", type="armor", slot="legs", defense=1, desc="+1 defense."),
        dict(id="bone_helmet", name="Bone Helmet", type="armor", slot="head", defense=2, set="bone",
             desc="+2 defense. Bone set: you deal 30% more damage to the undead (ghostfish, ghost eels, bonefish, drowned sailors, the Dead Swarm)."),
        dict(id="bone_chestplate", name="Bone Ribcage", type="armor", slot="body", defense=3, set="bone",
             desc="+3 defense. Bone set: you deal 30% more damage to the undead (ghostfish, ghost eels, bonefish, drowned sailors, the Dead Swarm)."),
        dict(id="bone_tail", name="Bone Tail Guard", type="armor", slot="legs", defense=1, set="bone",
             desc="+1 defense. Bone set: you deal 30% more damage to the undead (ghostfish, ghost eels, bonefish, drowned sailors, the Dead Swarm)."),
        dict(id="current_anklet", name="Current Anklet", type="accessory", slot="acc", speed=15,
             desc="+15% swim speed."),
        # weapons: range = thrust reach in px, cooldown in s, knockback in px/s
        dict(id="gold_trident", name="Gold Trident", type="weapon", damage=22, range=40, cooldown=0.36,
             knockback=100, desc="A big gold trident: the Mini Trident made larger and stronger. Click to thrust "
                                 "toward the cursor; reaches further than the Iron Spike."),
        # creature drops
        dict(id="wood", name="Wood", type="material", desc="Waterlogged timber from the wrecks."),
        dict(id="iron_ore", name="Iron Ore", type="block", tile=21, desc="Rusty iron ore. Smelt 4 into an iron bar at the furnace."),
        dict(id="iron_bar", name="Iron Bar", type="material", desc="A bar of smelted iron."),
        dict(id="iron_pickaxe", name="Iron Pickaxe", type="tool", power=70, use_time=0.22, soft_bonus=1.0, tier=3, reach=7, damage=7,
             desc="A heavy iron pick. Much more mining power than coral. Right-click: dig walls."),
        dict(id="iron_shovel", name="Iron Shovel", type="tool", power=44, use_time=0.22, soft_bonus=3.5, tier=2, reach=6, damage=6,
             desc="An iron-bladed shovel. Rips through sand, silt and gravel. Right-click: dig walls."),
        dict(id="iron_spike", name="Iron Spike", type="weapon", damage=15, range=36, cooldown=0.34, knockback=90,
             desc="A short iron spike. A very quick jab toward the cursor, reaching a little further than a trident."),
        dict(id="julium_throw_spear", name="Julium Throwing Spear", type="throwable", kind="spear", damage=38,
             speed=360, desc="One use. Thrown toward the cursor: flies fast in a shallow arc, a julium tip that hits "
                             "harder than a gold spear."),
        dict(id="iron_spear", name="Iron Spear", type="throwable", kind="spear", damage=24, speed=330,
             desc="One use. Thrown toward the cursor: flies fast in a shallow arc and hits hard."),
        dict(id="iron_helmet", name="Iron Helmet", type="armor", slot="head", defense=5, desc="+5 defense."),
        dict(id="iron_chestplate", name="Iron Chestplate", type="armor", slot="body", defense=7, desc="+7 defense."),
        dict(id="iron_tail", name="Iron Tail Guard", type="armor", slot="legs", defense=4, desc="+4 defense."),
        dict(id="wood_helmet", name="Wood Helmet", type="armor", slot="head", defense=3, desc="+3 defense."),
        dict(id="wood_chestplate", name="Wood Chestplate", type="armor", slot="body", defense=5, desc="+5 defense."),
        dict(id="wood_tail", name="Wood Tail Guard", type="armor", slot="legs", defense=2, desc="+2 defense."),
        dict(id="fish_scanner", name="Fish Scanner", type="accessory", slot="acc", scanner=40,
             desc="A sonar screen that counts the creatures within 40 tiles of you: hostile and passive."),
        dict(id="dps_meter", name="DPS Meter", type="accessory", slot="acc", dps_meter=1,
             desc="A little gauge that reads how hard you hit: shows your damage per second (allies included) on the HUD."),
        dict(id="deadmans_mining_kit", name="Deadman's Mining Kit", type="accessory", slot="acc",
             mining_speed=400, mining_range=50, light_bonus=100,
             desc="A drowned miner's satchel. +400% mining speed, +50% mining range and +100% light range."),
        dict(id="plant_mush", name="Plant Mush", type="block", tile=23,
             desc="Soil. Packed green plant matter from the Kelp Forest underground (or 20 algae at an Algae Vat). "
                  "Plants on it grow 4x faster; left bare it sprouts plants of its own, and its open top grows an "
                  "algae crust that drops algae when the block is broken."),
        dict(id="algae", name="Algae", type="material",
             desc="A handful of slippery green algae, scraped off the crust on plant mush. 20 make a Green Cracker."),
        dict(id="cucumber", name="Cucumber", type="material",
             desc="A sea cucumber's leathery body. Sea cucumbers crawl about the Kelp Forest underground."),
        dict(id="gloop", name="Gloop", type="material",
             desc="A wobbling pink lump of gloop. Blobfish leave 2-3 of it."),
        dict(id="iron_plate", name="Iron Shield", type="accessory", slot="acc", defense=3, knockback_resist=50,
             desc="A heavy round iron shield. +3 defense, and enemies knock you back half as far. With 10 Verdant "
                  "Shell it becomes the Shell Buckler."),
        dict(id="cutlass", name="Cutlass", type="weapon", style="sword", damage=30, range=22, cooldown=0.42, knockback=120,
             desc="A pirate's sword. Slashes in an arc in front of you: mid range, good damage."),
        dict(id="harpoon", name="Harpoon", type="weapon", style="harpoon", damage=34, range=96, cooldown=1.1, knockback=60,
             desc="Thrown on a line toward the cursor (12 tiles), spears what it hits, then reels back in."),
        dict(id="fish_soul", name="Fish Soul", type="material", glow=True, desc="A pale, flickering soul. Dropped by ghostfish."),
        dict(id="ghost_charmer", name="Ghost Charmer", type="accessory", slot="acc", ally="ghost_fish", ally_damage=8,
             desc="A ghost fish swims with you and attacks nearby enemies."),
        dict(id="ghostly_curse", name="Ghostly Curse", type="accessory", slot="acc", curse=True,
             desc="Halves your max life. Creatures notice you from half as far. You turn translucent and glow (your light reaches 50% further)."),
        dict(id="book_of_souls", name="Book of Souls", type="weapon", style="book", damage=50, cooldown=0.5,
             desc="Hold to summon ghost fish around you (2, then 3, then 4 a second). They hunt the closest living thing and burst in pale light. 50 damage."),
        dict(id="glass_block", name="Glass", type="block", tile=20, desc="A clear glass block, smelted from sand."),
        dict(id="glass_wall", name="Glass Wall", type="wall", wall=20, desc="Background wall of glass."),
        dict(id="sulphur", name="Sulphur", type="material", desc="Yellow sulphur crystals from around a superhot vent."),
        dict(id="gunpowder", name="Gunpowder", type="material", desc="Black powder smelted from sulphur. No use yet."),
        dict(id="charged_crystal", name="Charged Crystal", type="charge", place=True, glow=True,
             desc="An orange crystal humming with power. Place it anywhere, then hit it: 3s later it explodes (9 tile blast)."),
        dict(id="dynamite", name="Dynamite", type="charge", place=True, blast_tiles=4.5, damage=100,
             desc="A crate of TNT. Place it, then right-click it: it pulses for 3s and explodes for 100 damage, blowing up every block it can reach (they drop as items)."),
        dict(id="sulphur_screen", name="Sulphur Screen", type="throwable", damage=20, fuse=1.0,
             desc="Throw it toward the cursor. Bursts into a big black cloud after 1s, or when it hits a creature or the ground: "
                  "20 damage to everything caught in it, you included."),
        dict(id="fish_snack", name="Fish Snack", type="consumable", buff="snacked", buff_time=30,
             desc="Fried fish guts. Snacked for 30 s: +10% attack speed, damage and regeneration, +5% to everything else."),
        dict(id="urchin_spike", name="Urchin Spike", type="material", desc="A long purple urchin spine. Dropped by sea urchins."),
        dict(id="isopod_husk", name="Isopod Husk", type="material",
             desc="A shed shell plate from a ghost louse. Ten of them over an iron armour piece make isopod armour."),
        dict(id="isopod_helmet", name="Isopod Helmet", type="armor", slot="head", defense=6, set="isopod",
             desc="+6 defense. Isopod set (all 3 pieces): when hit you are Guarded, taking 50% less damage for 2 s."),
        dict(id="isopod_chestplate", name="Isopod Chestplate", type="armor", slot="body", defense=9, set="isopod",
             desc="+9 defense. Isopod set (all 3 pieces): when hit you are Guarded, taking 50% less damage for 2 s."),
        dict(id="isopod_tail", name="Isopod Tail Guard", type="armor", slot="legs", defense=5, set="isopod",
             desc="+5 defense. Isopod set (all 3 pieces): when hit you are Guarded, taking 50% less damage for 2 s."),
        dict(id="sharkfin", name="Shark Fin", type="material",
             desc="A shark's dorsal fin. Mix it with Fish Juice in the Blender for a Fin Potion."),
        dict(id="shark_fin_charm", name="Shark Fin Charm", type="accessory", slot="acc", dash_recharge=15,
             desc="A shark's fin hung on a cord. Your dash recharges 15% faster. A rare drop from any shark."),
        dict(id="swiftfin_band", name="Swiftfin Band", type="accessory", slot="acc", speed=10, dash_range=10,
             desc="A band with a little silver fin. +10% swim speed and +10% dash distance."),
        dict(id="swifterfin_band", name="Swifterfin Band", type="accessory", slot="acc", speed=20, dash_range=20,
             dash_recharge=5,
             desc="Two Swiftfin Bands bound into one. +20% swim speed, +20% dash distance and 5% faster dash recharge."),
        dict(id="tiny_glow", name="Tiny Glow", type="accessory", slot="pet", pet="tiny_glow",
             desc="A little purple glow, like a sea fae, follows you about: it drifts round you curiously, pokes at "
                  "things and lights up the water wherever it goes."),
        dict(id="rubber_glove", name="Rubber Glove", type="accessory", slot="acc", knockback=25,
             desc="A thick yellow rubber glove. Your weapons knock enemies back 25% further."),
        dict(id="rusty_goggles", name="Rusty Goggles", type="accessory", slot="acc", zoom_out=50,
             desc="Old diving goggles, rusty but clear. Lets you zoom out further (=/- or Ctrl+wheel)."),
        dict(id="glow_juice", name="Glow Juice", type="consumable", heal=0, buff="glowing", buff_time=300, glow=True,
             desc="Green juice thick with biog. Glowing for 5 min: your light shines twice as far."),
        dict(id="frenzying_potion", name="Frenzying Potion", type="consumable", heal=0, buff="frenzy", buff_time=300,
             glow=True, desc="A churning red brew that drives every creature around you wild. Frenzy for 5 min (a "
                             "debuff): creatures spawn about 50% more."),
        dict(id="fin_potion", name="Fin Potion", type="consumable", heal=0, buff="finned", buff_time=300,
             desc="Finned for 5 min: you swim 20% faster, but creatures notice you from 10% further away."),
        dict(id="mussel", name="Mussel", type="material",
             desc="A raw mussel. Can't be eaten raw: cook it at the Furnace."),
        dict(id="cooked_mussel", name="Cooked Mussel", type="consumable", heal=5, sick_time=15,
             desc="Five mussels cooked open. Heals 5 life but leaves you Seasick for 15s."),
        dict(id="urchin_flesh", name="Raw Urchin Flesh", type="material",
             desc="Yellow urchin roe. Too raw to eat: cook it at the Furnace."),
        dict(id="cooked_urchin", name="Cooked Urchin Flesh", type="consumable", heal=20, sick_time=30,
             desc="Urchin roe cooked through. Heals 20 life but leaves you Seasick for 30s."),
        dict(id="starfish_arm", name="Starfish Arm", type="material",
             desc="A sea star's arm (it grows a new one). Starfish drop one 35% of the time. Blended with Fish "
                  "Juice into a Regeneration Potion, or into a Tide Regen Potion."),
        dict(id="poison_quill", name="Poison Quill", type="material",
             desc="A banded, venomous lionfish spine. Lionfish drop one 20% of the time. Three go into a Poison Potion."),
        dict(id="poison_potion", name="Poison Potion", type="consumable", heal=0, buff="toxic", buff_time=300,
             desc="Lionfish venom steeped in fish juice. Toxic for 5 min: anything that touches you is poisoned for "
                  "10s, taking 5 damage a second."),
        dict(id="regen_potion", name="Regeneration Potion", type="consumable", heal=0, buff="regenerating",
             buff_time=300, desc="A starfish arm steeped in fish juice. Regenerating for 5 min: +0.7 life per second."),
        dict(id="kelp_rope", name="Kelp Rope", type="rope", place=True,
             desc="Pale braided kelp. Place it hanging from a block (or click a rope to extend it). Swim up or down "
                  "onto it to climb; left/right or dash lets go. Hit it a few times and the whole rope falls apart."),
        dict(id="fleeting_charm", name="Fleeting Charm", type="accessory", slot="acc", dash_range=50,
             desc="The tail end of a very fast fish. +50% dash distance."),
        dict(id="neptune_wings", name="Neptune's Wings", type="accessory", slot="acc", speed=250, dash_recharge=70,
             desc="Golden-trimmed sea wings. +250% swim speed, dash recharges 70% faster."),
        dict(id="kelp_fiber", name="Kelp", type="material", desc="Rains down from broken giant kelp (several hits) and drops from cut small kelp."),
        dict(id="coral", name="Coral", type="material", tile=1,
             desc="A branch of living coral: the reef's main crafting material. Snaps off reef coral when you hit it "
                  "and drops from mined coral blocks. Place it to build coral blocks."),
        dict(id="biog", name="Biog", type="material", glow=True,
             desc="Bioluminescent goo. Drops from anything that glows: glowing coral and plants, and glowing creatures."),
        dict(id="fish_guts", name="Fish Guts", type="material", desc="Slimy innards. Every fish drops one."),
        # coral gear and utility
        dict(id="coral_hammer", name="Coral Hammer", type="tool", hammer=True, reach=5, cooldown=0.4, damage=5, power=40, soft_bonus=1.0, tier=1,
             desc="Click a block to reshape it: full -> half block -> the four slopes -> full again. Shaped blocks "
                  "still take as long to mine as full ones. Right-click: dig walls."),
        dict(id="wooden_hammer", name="Wooden Hammer", type="tool", hammer=True, reach=5, cooldown=0.35, damage=4, power=35, soft_bonus=1.0, tier=1,
             desc="Click a block to reshape it: full -> half block -> the four slopes -> full again. Shaped blocks "
                  "still take as long to mine as full ones. Right-click: dig walls."),
        dict(id="iron_hammer", name="Iron Hammer", type="tool", hammer=True, reach=7, cooldown=0.22, damage=8, power=22, soft_bonus=1.0, tier=1,
             desc="A heavy iron hammer: reshapes blocks faster and from further away (full -> half -> four slopes -> "
                  "full). Right-click: dig walls."),
        dict(id="coral_pickaxe", name="Coral Pickaxe", type="tool", power=60, use_time=0.3, soft_bonus=1.0, tier=2, reach=6, damage=5,
             desc="A coral-headed pick. Good on rock and stone, ordinary in sand. Right-click: dig walls."),
        dict(id="coral_shovel", name="Coral Shovel", type="tool", power=32, use_time=0.25, soft_bonus=3.5, tier=1, reach=5, damage=4,
             desc="A coral-bladed shovel. Tears through sand, silt and gravel. Right-click: dig walls."),
        dict(id="mini_trident", name="Mini Trident", type="weapon", damage=11, range=31, cooldown=0.4, knockback=95,
             desc="Your first trident: coral prongs on a driftwood shaft. Click to thrust toward the cursor."),
        dict(id="coral_spear", name="Coral Spear", type="weapon", damage=18, range=46, cooldown=0.7, knockback=130,
             desc="A long coral-bladed spear, held by the shaft and jabbed toward the cursor. Reaches much "
                  "further, but each thrust is slow."),
        dict(id="pocket_watch", name="Pocket Watch", type="accessory", slot="acc", clock=True,
             desc="A brass pocket watch that still ticks. Tells the time of day: carry it (or wear it in an accessory slot) and the time shows under the minimap. Click it to check the time."),
        dict(id="home_pearl", name="Home Pearl", type="utility", use="home",
             desc="Gaze into it to be swept back to the Tide Beacon. Click to use."),
        dict(id="evil_pearl", name="Evil Pearl", type="utility", use="lure",
             desc="While held: everything nearby notices you from twice as far, and even passive creatures come for you (Dark Lure)."),
        dict(id="fish_juice", name="Fish Juice", type="consumable", heal=30, buff="juiced", buff_time=30, sick_time=60,
             desc="Heals 30 life and gives Juiced for 30s: +15% speed, double regeneration, +5% damage, +10% mining speed. Leaves you Seasick for 1 min (no more juice)."),
        dict(id="dolphin_mount", name="Dolphin Whistle", type="mount", mount="bottlenose_dolphin", speed=210,
             desc="Calls a dolphin to ride. Put it in the mount slot and press R (or click it) to ride and dismount."),
        dict(id="octo_arm", name="Octo's Arm", type="hook", range=10, hold=5.0, cooldown=2.0,
             desc="A grappling tentacle (10 tiles). Fires toward the cursor and curls as it flies. Grabs blocks (holds you for 5s, swim to let go) or creatures: lighter ones are dragged to you, heavier ones drag you. Put it in the hook slot and press Q, or click it."),
        dict(id="glow_patch", name="Glow Patch", type="light", light=2.4, place=True, flicker=True,
             desc="A coral stick tipped with living biog, like a torch. Place it on a surface or wall: it glows with a slow, uneven, living pulse. Dig to pick back up."),
        # furniture: w x h in cells, placed bottom-left on the cursor, needs floor
        dict(id="blender", name="Blender", type="furniture", w=2, h=2, station=True,
             desc="Crafting station. Stand near it to blend fish juice."),
        dict(id="coral_shelf", name="Coral Platform", type="furniture", w=2, h=2, station=True,
             desc="The basic crafting table. Stand near it to craft walls, coral gear and coral furniture."),
        dict(id="furnace", name="Furnace", type="furniture", w=2, h=2, station=True, light_col="ff8a30",
             desc="Crafting station that glows like fire. Smelts sand into glass, sulphur into gunpowder, and cooks fish snacks."),
        dict(id="anvil", name="Anvil", type="furniture", w=2, h=2, station=True,
             desc="Crafting station. Stand near it to make iron tools, armour and weapons."),
        dict(id="loom", name="Loom", type="furniture", w=2, h=2, station=True,
             desc="Crafting station. Stand near it to weave kelp into rope."),
        # King Crabnaut's spoils
        dict(id="supercrab_plate", name="Supercrab Plate", type="material",
             desc="A slab of King Crabnaut's shell. Forged at the Anvil with coral into the Crab Axe and Crabplate armour."),
        dict(id="crab_meat", name="Crab Meat", type="material",
             desc="Rich white meat from King Crabnaut and the giant sea spiders of the Arctic. Cook 3 at the Furnace into Crab Delight."),
        dict(id="crab_delight", name="Crab Delight", type="consumable", buff="snacked", buff_time=600,
             desc="A heap of cooked crab meat. Snacked for 10 min: +10% attack speed, damage and regeneration, +5% to everything else."),
        dict(id="crab_axe", name="Crab Axe", type="tool", power=144, use_time=0.32, soft_bonus=1.2, tier=4, reach=8, damage=12,
             desc="An axe-head cut from King Crabnaut's shell. The most mining power and speed of any tool yet. Right-click: dig walls."),
        dict(id="crabplate_helmet", name="Crabplate Helmet", type="armor", slot="head", defense=8, set="crabplate",
             desc="+8 defense. Crabplate set (all 3 pieces): +5 defense and the Crabulet's knight does 20% more damage, but you swim 5% slower."),
        dict(id="crabplate_chestpiece", name="Crabplate Chestpiece", type="armor", slot="body", defense=12, set="crabplate",
             desc="+12 defense. Crabplate set (all 3 pieces): +5 defense and the Crabulet's knight does 20% more damage, but you swim 5% slower."),
        dict(id="crabplate_legs", name="Crabplate Legs", type="armor", slot="legs", defense=7, set="crabplate",
             desc="+7 defense. Crabplate set (all 3 pieces): +5 defense and the Crabulet's knight does 20% more damage, but you swim 5% slower."),
        dict(id="crab_lance", name="Crab Lance", type="weapon", damage=48, range=73, cooldown=0.9, knockback=170,
             desc="King Crabnaut's great lance, tipped with a crab claw. A slow, heavy thrust that reaches 9 tiles."),
        dict(id="sand_launcher", name="Sand Launcher", type="weapon", style="launcher", damage=15, cooldown=0.6,
             ammo="ball", blast=20, speed=240,
             desc="Lobs a big ball toward the cursor that bursts on whatever it hits, hurting everything around it: 15 damage plus the ammo's. Fires any ball ammo (Sand Balls, Snowballs, Crystal Shots), one a shot."),
        dict(id="jaws_of_death", name="Jaws of Death", type="weapon", style="jaws", damage=600, range=40, cooldown=1.5,
             knockback=0, bite_damage=1500, bite_cooldown=1.0, bite_size=40, bite_min=40, bite_max=400,
             desc="A staff crowned with megalodon teeth. Jabs like a spear (600 damage, 5 tiles). Click anywhere 5-50 tiles "
                  "away and a megalodon's jaws rise there, gape and snap shut on everything inside (1500 damage, 5 x 5 tiles, "
                  "once a second). No knockback at all. God mode only (testing)."),
        dict(id="tentacle_hell", name="Tentacle Hell", type="weapon", style="tentacles", damage=700, cooldown=0.35,
             knockback=40, reach_min=40, reach_max=100, tentacles=5,
             desc="Hold to unleash a writhing mass of huge kraken tentacles toward the cursor: they fan out, cross, "
                  "lash and reach 5-12 tiles, never still. 700 damage to anything they touch, at most once every "
                  "0.35 s however many tentacles hit it. God mode only (testing)."),
        dict(id="bloop_cannon", name="Bloop Cannon", type="weapon", style="bloop", damage=7770, cooldown=3.0,
             knockback=600, tide_cost=50, charge=0.9, wave_range=1600, wave_speed=720, wave_arc=270, wave_thick=26,
             held="assets/items/bloop_cannon_held.png",
             desc="A colossal deep-sea beast made into a cannon. Click to charge it, then it lets out a world-shaking "
                  "BLOOP: a thick wave of sound sweeping 270 degrees round you and rolling out 200 tiles, through rock and "
                  "through everything in its path. 7770 damage to each thing it reaches, huge knockback. 50 Tidal Charge a "
                  "shot, 3 s to recover. God mode only (testing)."),
        dict(id="crabarang", name="Crabarang", type="weapon", style="boomerang", damage=40, range=150, speed=210,
             cooldown=0.3, knockback=90,
             desc="One of King Crabnaut's arms, bent into a boomerang. Thrown toward the cursor, it spins out up to 19 tiles "
                  "until it strikes an enemy or a wall, then whirls back to your hand. One hit per throw; 0.5 s after the "
                  "catch before the next throw."),
        dict(id="crabulet", name="Crabulet", type="accessory", slot="acc", crab_resist=50, ally="crab_knight", ally_damage=11,
             desc="Take 50% less damage from crabs. A Crab Knight follows you and fights whatever attacks you."),
        dict(id="crab_relic", name="Shiny Gold Relic", type="furniture", w=3, h=3, relic="You slayed King Crabnaut!",
             desc="A gleaming gold trophy of King Crabnaut. Place it (3 x 3) and tap it to remember your victory."),
        dict(id="iron_vault", name="Iron Vault", type="furniture", w=2, h=2, chest=30, vault=True,
             desc="A big iron vault: 30 stacks. Every vault in a world opens the same shared storage, whoever opens it, "
                  "so all your characters share it. Only usable once placed. Right-click to open."),
        dict(id="burrowing_claws", name="Burrowing Claws", type="accessory", slot="acc", mining_speed=30,
             desc="Hard digging claws strapped over the hands. +30% mining speed."),
        dict(id="fish_skinner", name="Fish Skinner", type="weapon", style="sword", damage=11, range=14, cooldown=0.3,
             knockback=60, desc="A small, quick skinning knife. Slashes a short arc in front of you. 11 damage."),
        dict(id="kelp_lash", name="Kelp Lash", type="weapon", style="whip", damage=10, range=56, cooldown=0.25, knockback=40,
             desc="A long whip of braided kelp (7 blocks). Swings over your shoulder and cracks toward the cursor, hitting everything the strand sweeps through. Fast. 10 damage."),
        dict(id="icecaster", name="Icecaster", type="weapon", style="icecaster", damage=30, range=160, cooldown=0.6,
             tide_cost=3,
             desc="Tidal weapon: every click costs 3 Tidal Charge. An ice crystal forms above you over half a second, "
                  "then shoots point-first at the closest enemy on screen (20 tiles), fast. 30 damage. With nothing to "
                  "shoot, each click grows the waiting crystal (up to 3x: 30, 48, 72 damage) until an enemy comes close."),
        dict(id="row_boat", name="Row Boat", type="mount", mount="boat", speed=150,
             desc="A little rowing boat (4 x 3). Rows sideways fast but builds speed slowly (full speed after 4s) and "
                  "carries its momentum when you turn; sinks slowly (half a tile a second) as you row. Put it in the "
                  "mount slot and press R."),
        dict(id="chain", name="Chain", type="rope", place=True,
             desc="Iron chain. Hangs and climbs like rope: place it under a block or on the end of another chain."),
        dict(id="mermaid_scale", name="Mermaid Scale", type="material",
             desc="Wonder where this came from?"),
        dict(id="ghost_pearl_fragment", name="Ghost Pearl Fragment", type="material", glow=True,
             desc="A glowing shard of a ghost pearl. Five make an Empty Ghost Pearl."),
        dict(id="empty_ghost_pearl", name="Empty Ghost Pearl", type="material", glow=True,
             summon="dead_swarm", summon_time=5.0,
             desc="A hollow, faintly glowing pearl. Hold it up (keep the use button held for 5 seconds) at night "
                  "above The Wrecks and the drowned answer: it summons The Dead Swarm."),
        dict(id="ray_whistle", name="Ray Whistle", type="material", glow=True, summon="voltwing", summon_time=3.0,
             desc="A whistle carved from a manta ray's fin, humming with static. Blow it (keep the use button held for "
                  "3 seconds) out in the open sea - anywhere but underground - and Voltwing answers."),
        dict(id="vengeful_ghost_pearl", name="Vengeful Ghost Pearl", type="material", glow=True,
             desc="The Empty Ghost Pearl, filled with the fury of the drowned. Dropped by The Dead Swarm."),
        dict(id="resonant_crystal", name="Resonant Crystal", type="furniture", w=2, h=3, light_col="f4dcea", light=0.8,
             resonant=True, sprite="assets/decor/resonant_crystal.png",
             desc="A player-sized cluster of white quartz with a pink blush. It glows with a soft pulse, and when struck it "
                  "rings out an expanding wave of light (every 3s). Only the Julium Pickaxe mines it (it rings as it comes "
                  "loose); place it anywhere."),
    ] + _furn.items() + _farm.items() + _night.items() + _sponge.items() + _tidal.items() + _vital.items() + _jul.items() + _gol.items() + _gold.items() + _volt.items() + _nar.items() + _col.items() + _ti.items() + _troph.items() + _mid.items()
    for it in items:                                       # thrust weapons: the long held sprite + grip
        if it["id"] in THRUST:
            assert it["range"] == THRUST[it["id"]][0], f"THRUST range out of date for {it['id']}"
            it["held"] = f"assets/items/{it['id']}_held.png"
            it["grip"] = THRUST[it["id"]][1]
    for it in items:
        it["icon"] = f"assets/items/{it['id']}.png"
        it.update(_sconce.META.get(it["id"], {}))
        it["stack"] = it.get("stack") or {"block": 999, "wall": 999, "material": 999, "light": 99, "furniture": 99,
                       "consumable": 99 if (it.get("buff") == "snacked" or it["id"] in ("cooked_mussel", "cooked_urchin")) else 30, "rope": 999, "charge": 30, "throwable": 99}.get(it["type"], 1)
        it["class"] = item_class(it)
        if it["id"] in SOURCES or it["id"] in _night.SOURCES or it["id"] in _sponge.SOURCES or it["id"] in _tidal.SOURCES or it["id"] in _vital.SOURCES or it["id"] in _jul.SOURCES or it["id"] in _gol.SOURCES or it["id"] in _gold.SOURCES or it["id"] in _volt.SOURCES or it["id"] in _nar.SOURCES or it["id"] in _col.SOURCES or it["id"] in _ti.SOURCES or it["id"] in _troph.SOURCES or it["id"] in _mid.SOURCES:
            SOURCES.setdefault(it["id"], _night.SOURCES.get(it["id"]) or _sponge.SOURCES.get(it["id"])
                               or _tidal.SOURCES.get(it["id"]) or _vital.SOURCES.get(it["id"]) or _jul.SOURCES.get(it["id"]) or _gol.SOURCES.get(it["id"]) or _gold.SOURCES.get(it["id"]) or _volt.SOURCES.get(it["id"]) or _nar.SOURCES.get(it["id"]) or _col.SOURCES.get(it["id"]) or _ti.SOURCES.get(it["id"]) or _troph.SOURCES.get(it["id"]) or _mid.SOURCES.get(it["id"]))
        if it["class"] == "Weapon" and it["type"] != "charge":
            it["wclass"] = weapon_class(it)
        if it["id"] in SOURCES:
            it["source"] = SOURCES[it["id"]]
            # raw = found in the world (the guide shows where, never a crafting tree)
            it["raw"] = it["type"] in ("block", "material") and not SOURCES[it["id"]].startswith("Starting")
    write_manifest("assets/items/items.json", [
        dict(it, name_id=it["id"], category="item", file=it["icon"],
             **{"desc": it["desc"]}) | {"name": it["id"], "display": it["name"]} for it in items])
    S = "coral_shelf"
    recipes = [
        dict(output="sand_wall", count=8, inputs=[["sand", 1]], station=S),
        dict(output="hardsand_wall", count=8, inputs=[["hardsand", 1]], station=S),
        dict(output="coral_wall", count=8, inputs=[["coral", 1]], station=S),
        dict(output="reef_wall", count=8, inputs=[["reefrock", 1]], station=S),
        dict(output="cave_wall", count=8, inputs=[["caverock", 1]], station=S),
        dict(output="darkstone_wall", count=8, inputs=[["darkstone", 1]], station=S),
        dict(output="hull_wall", count=8, inputs=[["wood", 1]], station=S),
        dict(output="coral_pickaxe", count=1, inputs=[["coral", 8]], station=S),
        dict(output="swifterfin_band", count=1, inputs=[["swiftfin_band", 2]], station=S),
        dict(output="coral_helmet", count=1, inputs=[["coral", 10]], station=S),
        dict(output="coral_tail", count=1, inputs=[["coral", 15]], station=S),
        dict(output="coral_chestplate", count=1, inputs=[["coral", 20]], station=S),
        dict(output="coral_shovel", count=1, inputs=[["coral", 6]], station=S),
        dict(output="coral_hammer", count=1, inputs=[["coral", 12]], station=S),
        dict(output="wooden_hammer", count=1, inputs=[["wood", 10]], station=S),
        dict(output="iron_hammer", count=1, inputs=[["iron_bar", 6]], station="anvil"),
        dict(output="coral_spear", count=1, inputs=[["coral", 20]], station=S),
        dict(output="blender", count=1, inputs=[["coral", 10], ["urchin_spike", 5]], station=S),
        dict(output="fish_juice", count=1, inputs=[["fish_guts", 10], ["coral", 5], ["glass_bottle", 1]], station="blender"),
        dict(output="glow_patch", count=1, inputs=[["biog", 1], ["coral", 1]], station=""),
        dict(output="coral_shelf", count=1, inputs=[["coral", 8]], station=""),
        dict(output="loom", count=1, inputs=[["urchin_spike", 5], ["coral", 10], ["kelp_fiber", 20]], station=S),
        dict(output="kelp_rope", count=5, inputs=[["kelp_fiber", 10]], station="loom"),
        dict(output="kelp_fiber", count=5, inputs=[["kelp_rope", 10]], station=""),
        dict(output="furnace", count=1, inputs=[["charged_crystal", 3], ["reefrock", 15], ["biog", 5]], station=S),
        dict(output="fish_snack", count=1, inputs=[["fish_guts", 20]], station="furnace"),
        dict(output="glass_block", count=2, inputs=[["sand", 1]], station="furnace"),
        dict(output="glass_wall", count=8, inputs=[["glass_block", 1]], station=S),
        dict(output="gunpowder", count=1, inputs=[["sulphur", 1]], station="furnace"),
        dict(output="iron_bar", count=1, inputs=[["iron_ore", 4]], station="furnace"),
        dict(output="anvil", count=1, inputs=[["iron_bar", 8]], station=S),
        dict(output="iron_pickaxe", count=1, inputs=[["iron_bar", 8]], station="anvil"),
        dict(output="iron_shovel", count=1, inputs=[["iron_bar", 6]], station="anvil"),
        dict(output="iron_spike", count=1, inputs=[["iron_bar", 6]], station="anvil"),
        dict(output="iron_helmet", count=1, inputs=[["iron_bar", 10]], station="anvil"),
        dict(output="iron_tail", count=1, inputs=[["iron_bar", 15]], station="anvil"),
        dict(output="iron_chestplate", count=1, inputs=[["iron_bar", 25]], station="anvil"),
        dict(output="iron_spear", count=10, inputs=[["iron_bar", 1], ["wood", 5]], station="anvil"),
        dict(output="julium_throw_spear", count=10, inputs=[["julium_bar", 1], ["wood", 5]], station="anvil"),
        dict(output="iron_plate", count=1, inputs=[["iron_bar", 20]], station="anvil"),
        dict(output="wood_helmet", count=1, inputs=[["wood", 10]], station=S),
        dict(output="wood_tail", count=1, inputs=[["wood", 15]], station=S),
        dict(output="wood_chestplate", count=1, inputs=[["wood", 25]], station=S),
        dict(output="ghost_charmer", count=1, inputs=[["fish_soul", 10], ["biog", 10]], station="anvil"),
        dict(output="sulphur_screen", count=1, inputs=[["sulphur", 1], ["kelp_rope", 10]], station=S),
        dict(output="isopod_helmet", count=1, inputs=[["isopod_husk", 10], ["iron_helmet", 1]], station="anvil"),
        dict(output="isopod_chestplate", count=1, inputs=[["isopod_husk", 10], ["iron_chestplate", 1]], station="anvil"),
        dict(output="isopod_tail", count=1, inputs=[["isopod_husk", 10], ["iron_tail", 1]], station="anvil"),
        dict(output="glow_juice", count=1, inputs=[["biog", 20], ["green_juice", 1]], station="blender"),
        dict(output="bone_helmet", count=1, inputs=[["bone", 3]], station="coral_shelf"),
        dict(output="bone_chestplate", count=1, inputs=[["bone", 5]], station="coral_shelf"),
        dict(output="bone_tail", count=1, inputs=[["bone", 4]], station="coral_shelf"),
        dict(output="poison_potion", count=1, inputs=[["poison_quill", 3], ["fish_juice", 1]], station="blender"),
        dict(output="regen_potion", count=1, inputs=[["starfish_arm", 1], ["fish_juice", 1]], station="blender"),
        dict(output="cooked_urchin", count=1, inputs=[["urchin_flesh", 1]], station="furnace"),
        dict(output="frenzying_potion", count=1, inputs=[["fish_juice", 2], ["fish_soul", 1]],
             station="blender"),
        dict(output="fin_potion", count=1, inputs=[["sharkfin", 3], ["fish_juice", 1]], station="blender"),
        dict(output="cooked_mussel", count=1, inputs=[["mussel", 5]], station="furnace"),
        dict(output="crab_delight", count=1, inputs=[["crab_meat", 3]], station="furnace"),
        dict(output="crab_axe", count=1, inputs=[["supercrab_plate", 5], ["coral", 10]], station="anvil"),
        dict(output="crabplate_helmet", count=1, inputs=[["supercrab_plate", 8], ["coral", 16]], station="anvil"),
        dict(output="crabplate_chestpiece", count=1, inputs=[["supercrab_plate", 15], ["coral", 30]], station="anvil"),
        dict(output="crabplate_legs", count=1, inputs=[["supercrab_plate", 10], ["coral", 20]], station="anvil"),
        dict(output="iron_vault", count=1, inputs=[["iron_bar", 10]], station="anvil"),
        dict(output="chain", count=5, inputs=[["iron_bar", 1]], station=S),
        dict(output="empty_ghost_pearl", count=1, inputs=[["ghost_pearl_fragment", 5]], station=S),
        dict(output="dynamite", count=1, inputs=[["charged_crystal", 1], ["sulphur", 3], ["biog", 10], ["wood", 3]], station=S),
    ] + _furn.recipes() + _farm.recipes() + _night.recipes() + _sponge.recipes() + _tidal.recipes() + _vital.recipes() + _jul.recipes() + _gol.recipes() + _gold.recipes() + _volt.recipes() + _nar.recipes() + _col.recipes() + _ti.recipes() + _troph.recipes() + _mid.recipes()
    names = {it["id"]: it["name"] for it in items}
    write_manifest("assets/items/recipes.json", [
        dict(r, name=f"craft_{r['output']}", category="recipe", file=f"assets/items/{r['output']}.png",
             desc=f"{r['count']}x {names[r['output']]} <- " + " + ".join(f"{n} {names[i]}" for i, n in r["inputs"])
             + (f" (at {names[r['station']]})" if r["station"] else " (by hand)"))
        for r in recipes])
    write_manifest("assets/ui/ui.json", [
        {"name": "hearts", "category": "ui", "file": "assets/ui/heart_full.png",
         "desc": "Life hearts (full/empty), 10 hearts = 100 life, top-right HUD. Each heart refills smoothly (fades/fills in) while regenerating."},
        {"name": "heart_deep", "category": "ui", "file": "assets/ui/heart_deep.png",
         "desc": "Vital heart: life above the base 100 (from Vital Pearls) shows as deep red hearts from the right end "
                 "of the life bar; that extra life is lost first, then the hearts turn back to normal red."},
        {"name": "giant_clam", "category": "decor", "kind": "clam", "file": "assets/decor/clam/clam_0.png", "frames": 3,
         "desc": "Giant clam (clam_0 closed, clam_1 half open, clam_2 open; clam.gd): 3 blocks wide, 2 tall, 500 health. "
                 "Underground only, 20 across the world once the Dark Goliath is beaten. Broken open it shows a glowing "
                 "red pearl; hit that for a Vital Pearl and the clam bursts in blood."},
        {"name": "tide_orbs", "category": "ui", "file": "assets/ui/tide_5.png", "frames": 6,
         "desc": "Tidal Charge orbs under the hearts (tide_0..tide_5): one orb per 5 points, white when empty, "
                 "four shades to deep blue when full, each with a swirl; they pulse blue while the tide refills."},
        {"name": "crack", "category": "fx", "file": "assets/fx/crack.png", "frames": CRACK_FRAMES,
         "desc": "Block-breaking overlay: cracks branching from the strike point over 6 stages, shown only while a block is being mined."},
        {"name": "beacon", "category": "decor", "kind": "landmark", "file": "assets/decor/beacon.png",
         "desc": "Tide Beacon: spawn point. Glowing pearl on an ancient pedestal, light beam, rising sparkles.", "glow": True},
    ])

    line_items = list(tool_icons.values()) + list(furniture.values()) + [full, half, empty, bcn] + cr
    W = sum(c.w + 3 for c in line_items) + 4
    lin = Canvas(W, 30)
    x = 2
    for c in line_items:
        lin.paste(c, x, 29 - c.h)
        x += c.w + 3
    out["items_lineup"] = lin
    return out
