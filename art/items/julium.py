"""Dark Caverns gear: julium (the caverns' ore) and the crystal weapons, plus the Red Octopus's
ink (imported by items.py, which owns the item manifest: run `py draw.py art/items/items.py`).

  julium_crystal   Material: chipped off julium ore (pinkish-white gem clusters on the darkstone
                   floor of the Dark Caverns; Crab Axe or better). 1 per block of cluster height.
  julium_bar       Material: 4 julium crystals melted at the Furnace.
  julium_pickaxe   Tier 5 (above the Crab Axe): the only tool that mines resonant crystals.
  julium_shovel / julium_hammer   the julium versions of the shovel and hammer.
  julium_helmet / julium_chestplate / julium_tail   armour set "julium" (12 / 17 / 11 = 40 defense;
                   set bonus +10% damage and +10% mining speed).
  julium_spear     a long thrust spear with a julium gem blade (held by the shaft).
  julium_mace      Spiky-Mace style chain flail, a spiked julium ball: quick, very heavy, and
                   it hits again as it is drawn back (harpoon.gd `reel_hit`).
  crystal_pulser   tidal ranged weapon: slow crystal waves (pulse_wave.gd) that travel 10
                   blocks and pierce up to 5 creatures each. 6 tide per wave.
  crystal_cutter   a crystal dagger: a short, wide leaf blade, a heavy crossguard and a glowing gem
                   pommel (Fish Skinner sized and quick, but hits much harder).
  crystal_saber    a big glowing crystal blade (cutlass style).
  ink_sack         Material: the Red Octopus drops one now and then (5%).
  inkscreen        Throwable: Ink Sack + Sulphur Screen (by hand): twice the cloud, twice as long,
                   twice the damage.
Every gem is drawn with pixelkit.gems so all crystals in the game share one look."""
import math

from pixelkit import Canvas, ramp, gems

jul = ramp("julium_item", "#d89cc4", dark=2, light=2)          # same gem as the ore (dark_caverns.py)
jdark = ramp("julium_metal", "#5a4866", dark=2, light=2)         # forged julium: a dusky violet metal
reso = ramp("crystal_reso", "#f2d4ea", dark=2, light=2)          # resonant crystal white-pink
inkr = ramp("ink", "#3a1830", dark=2, light=2)
sack = ramp("ink_sack", "#8a2a36", dark=2, light=2)


def _gem_icon(w, h, rmp, shards, emit=0.5):
    return gems.cluster(w, h, rmp, shards, emit)


def julium_crystal(outline):
    return outline(_gem_icon(10, 11, jul, [(3, 6, 1.4, -1.0), (7, 7, 1.4, 1.0), (5, 10, 2.0, 0.2)]), darken=3)


def mace_ball(outline):
    """A spiked julium ball: a faceted gem sphere bristling with short crystal spikes, a stub
    of chain at the top-left (the world flail draws the real chain)."""
    cv = Canvas(13, 13)
    cx, cy = 6.5, 6.5
    for a in range(8):                                     # crystal spikes first, the ball over them
        ang = a * math.tau / 8 + 0.2
        for r in (3.6, 4.4, 5.2, 6.0):
            x, y = cx + math.cos(ang) * r, cy + math.sin(ang) * r
            cv.set(int(x), int(y), jul[4] if r > 5 else jul[3], 0.7)
    for y in range(13):
        for x in range(13):
            d = math.hypot(x + 0.5 - cx, y + 0.5 - cy)
            if d <= 3.9:
                lit = (x + 0.5 - cx) + (y + 0.5 - cy) < -1.0
                c = jul[3] if lit else (jul[1] if d > 3.0 else jul[2])
                cv.set(x, y, c, 0.45 if lit else 0.25)
    for (x, y) in ((5, 4), (4, 5), (5, 5)):                # facet shine
        cv.set(x, y, jul[4], 0.9)
    cv.set(8, 8, jul[1])
    cv.set(7, 9, jul[1])
    return outline(cv, darken=3)


SABER = """
............aW
...........aWc
..........aWca
.........aWca.
........aWca..
.......aWca...
......aWca....
.....aWca.....
....aWca......
..g.Wca.......
..gWca........
...gg.........
..hg..........
.h............
"""
INK_SACK = """
....aa....
...abba...
..abWbba..
.abWbbbba.
.abbbbbba.
.abbbbcba.
..abbcba..
...aaaa...
....i.....
...iIi....
....i.....
"""


def pulser(outline):
    """Crystal Pulser: an upright resonant crystal seated in a julium cup on a short grip, with
    glowing wave arcs rippling out either side."""
    cv = Canvas(13, 13)
    gems.shard(cv, 6, 7, 8, 2.2, reso, 0.0, emit=0.8)
    for x in range(3, 10):                                 # the cup
        cv.set(x, 8, jdark[2] if 4 <= x <= 8 else jdark[1])
    for x in range(4, 9):
        cv.set(x, 9, jdark[1])
    for y in (10, 11, 12):                                 # the grip
        cv.set(6, y, jdark[0] if y == 12 else jdark[2])
        cv.set(5, y, jdark[1])
    for (x, y) in ((1, 2), (0, 3), (0, 4), (0, 5), (1, 6), (2, 3), (2, 5)):   # wave arcs
        cv.set(x if x != 2 else 2, y, reso[3] if x != 2 else reso[2], 0.9)
        cv.set(12 - x, y, reso[3] if x != 2 else reso[2], 0.9)
    return outline(cv, darken=3)


def dagger(outline):
    """Crystal Cutter: a crystal dagger - a short triangular julium blade, widest at the guard and
    tapering to a needle point (lit face, dark face, a bright ridge), a curled crossguard, a short
    grip and a glowing gem pommel. Diagonal, point top-right, like every held blade."""
    cv = Canvas(12, 12)
    for y in range(12):
        for x in range(12):
            al = x - y                                     # along the blade: -5 at the guard .. 11 at the tip
            ac = x + y - 11                                # across it
            if al < -4:
                continue
            t = (al + 4) / 15.0
            if abs(ac) > 2.6 * (1.0 - t) ** 0.9 + 0.3:
                continue
            c, e = (jul[3], 0.45) if ac < 0 else (jul[1], 0.2)
            if ac == 0:
                c, e = reso[4], 0.9                        # the ridge
            cv.set(x, y, c, e)
    for (x, y) in ((1, 6), (2, 7), (4, 9), (5, 10)):       # crossguard, its ends curled toward the blade
        cv.set(x, y, jdark[3])
    cv.set(1, 5, jdark[2]); cv.set(6, 10, jdark[2])
    for (x, y) in ((2, 9), (1, 10)):                       # grip
        cv.set(x, y, jdark[0])
    for (x, y) in ((0, 11), (0, 10), (1, 11)):             # gem pommel
        cv.set(x, y, jul[4], 1.0)
    return outline(cv, darken=3)


def art(icon, shapes, outline, spear, held_n):
    """name -> canvas, exported as assets/items/<name>.png. `shapes` = items.py's shared
    ascii art, `spear(n, blade, shaft, bind)` its spear drawer, `held_n` its held size."""
    J = {"a": jdark[0], "b": jdark[2], "c": jdark[1], "W": jul[4]}
    tool = {"a": jdark[1], "b": jul[2], "c": jul[3], "w": jdark[2], "g": jdark[0]}
    armour = {"a": jdark[1], "b": jul[2], "c": jul[3]}
    out = {
        "julium_crystal": julium_crystal(outline),
        "julium_bar": icon(shapes["bar"], {"a": jul[0], "b": jul[2], "c": jul[1], "W": jul[4]}, glow={"W": 0.6}),
        "julium_pickaxe": icon(shapes["pick"], tool),
        "julium_shovel": icon(shapes["shovel"], tool),
        "julium_hammer": icon(shapes["hammer"], tool),
        "julium_helmet": icon(shapes["helm"], armour),
        "julium_chestplate": icon(shapes["mail"], armour),
        "julium_tail": icon(shapes["greaves"], armour),
        "julium_spear": spear(12, jul, jdark, jul),
        "julium_spear_held": spear(held_n("julium_spear"), jul, jdark, jul),
        "julium_mace": mace_ball(outline),
        "crystal_pulser": pulser(outline),
        "crystal_cutter": dagger(outline),
        "crystal_saber": icon(SABER, {"a": jul[1], "W": reso[4], "c": jul[3], "g": jdark[2], "h": jdark[0]},
                              glow={"W": 1.0, "c": 0.7, "a": 0.3}),
        "ink_sack": icon(INK_SACK, {"a": sack[0], "b": sack[2], "c": sack[1], "W": sack[4], "i": inkr[2],
                                    "I": inkr[1]}),
        "inkscreen": icon(shapes["screen"], {"a": inkr[0], "b": inkr[2], "r": sack[2], "f": sack[1],
                                             "F": (255, 120, 170)}, glow={"F": 1.0}),
    }
    return out


def items():
    T = "Uses {} tide per {} (Tidal Charge: the orbs under your hearts)."
    return [
        dict(id="julium_crystal", name="Julium Crystal", type="material", glow=True,
             desc="A pinkish-white gem chipped from julium ore in the Dark Caverns. Four melt into a Julium Bar at "
                  "the Furnace."),
        dict(id="julium_bar", name="Julium Bar", type="material",
             desc="A bar of forged julium, faintly glowing. Made at the Furnace from 4 Julium Crystals; worked at "
                  "the Anvil into the strongest gear there is."),
        dict(id="julium_pickaxe", name="Julium Pickaxe", type="tool", power=6.0, soft_bonus=1.2, tier=5, reach=9,
             damage=16,
             desc="A julium-headed pick, a tier above the Crab Axe: the only tool that can mine resonant crystals "
                  "(they ring out their light as they come loose). Right-click: dig walls."),
        dict(id="julium_shovel", name="Julium Shovel", type="tool", power=3.0, soft_bonus=4.0, tier=3, reach=7,
             damage=10,
             desc="A julium-bladed shovel: tears through sand, silt and gravel. Right-click: dig walls."),
        dict(id="julium_hammer", name="Julium Hammer", type="tool", hammer=True, reach=9, cooldown=0.15, damage=12,
             power=1.0, soft_bonus=1.0, tier=1,
             desc="A julium hammer: reshapes blocks quicker and from further away than iron (full -> half -> "
                  "four slopes -> full). Right-click: dig walls."),
        dict(id="julium_helmet", name="Julium Helmet", type="armor", slot="head", defense=12, set="julium",
             desc="Helmet of forged julium. Full Julium set: +10% damage and +10% mining speed."),
        dict(id="julium_chestplate", name="Julium Chestplate", type="armor", slot="body", defense=17, set="julium",
             desc="Chestplate of forged julium. Full Julium set: +10% damage and +10% mining speed."),
        dict(id="julium_tail", name="Julium Tail", type="armor", slot="legs", defense=11, set="julium",
             desc="Tail guard of forged julium. Full Julium set: +10% damage and +10% mining speed."),
        dict(id="julium_spear", name="Julium Spear", type="weapon", damage=62, range=64, cooldown=0.74,
             knockback=160,
             desc="A long spear with a julium gem blade, held by the shaft and jabbed toward the cursor. "
                  "Huge reach and a heavy hit."),
        dict(id="julium_mace", name="Julium Mace", type="weapon", style="harpoon", damage=70, range=72,
             throw_speed=250, out_time=0.9, reel_time=0.5, cooldown=0.7, knockback=120, reel_hit=True,
             desc="A spiked julium ball on a chain. Click to hurl it at the cursor: it arcs and sinks, stops on the "
                  "first thing it strikes (landing on the ground pins it for 1 s) and is drawn back - hitting "
                  "everything it passes on the way back too. 0.7 s after the catch you can throw it again."),
        dict(id="crystal_pulser", name="Crystal Pulser", type="weapon", style="pulser", damage=40, range=80,
             speed=52, pierce=5, cooldown=0.55, tide_cost=6,
             desc="A resonant crystal set in julium. Click to send out a slow crystal wave toward the cursor: it "
                  "travels 10 blocks and passes through up to 5 creatures. " + T.format(6, "wave")),
        dict(id="crystal_cutter", name="Crystal Cutter", type="weapon", style="sword", damage=34, range=15,
             cooldown=0.28, knockback=70,
             desc="A crystal dagger: a short, wide blade of pure julium on a heavy crossguard, a gem in its pommel. "
                  "As quick as a Fish Skinner and far sharper."),
        dict(id="crystal_saber", name="Crystal Saber", type="weapon", style="sword", damage=58, range=28,
             cooldown=0.4, knockback=140,
             desc="A long blade of glowing crystal on a julium hilt, a resonant crystal at its heart. Swung like a "
                  "cutlass, but bigger and much harder-hitting."),
        dict(id="ink_sack", name="Ink Sack", type="material",
             desc="A Red Octopus's ink sack, still full. Fold it into a Sulphur Screen (by hand) for an Inkscreen."),
        dict(id="inkscreen", name="Inkscreen", type="throwable", damage=40, fuse=1.0, radius=56, linger=2.0,
             desc="A Sulphur Screen packed with octopus ink. Throw it toward the cursor: it bursts into a huge cloud "
                  "of ink after 1s, or when it hits a creature or the ground: 40 damage to everything caught in it, "
                  "you included. Twice the cloud, twice as long, twice the damage of a Sulphur Screen."),
    ]


def recipes():
    A = "anvil"
    return [
        dict(output="julium_bar", count=1, inputs=[["julium_crystal", 4]], station="furnace"),
        dict(output="julium_pickaxe", count=1, inputs=[["julium_bar", 12]], station=A),
        dict(output="julium_shovel", count=1, inputs=[["julium_bar", 8]], station=A),
        dict(output="julium_hammer", count=1, inputs=[["julium_bar", 8]], station=A),
        dict(output="julium_helmet", count=1, inputs=[["julium_bar", 12]], station=A),
        dict(output="julium_chestplate", count=1, inputs=[["julium_bar", 20]], station=A),
        dict(output="julium_tail", count=1, inputs=[["julium_bar", 16]], station=A),
        dict(output="julium_spear", count=1, inputs=[["julium_bar", 14]], station=A),
        dict(output="julium_mace", count=1, inputs=[["julium_bar", 15], ["chain", 10]], station=A),
        dict(output="crystal_pulser", count=1, inputs=[["resonant_crystal", 3], ["julium_bar", 12]], station=A),
        dict(output="crystal_cutter", count=1, inputs=[["julium_bar", 10]], station=A),
        dict(output="crystal_saber", count=1, inputs=[["resonant_crystal", 1], ["julium_bar", 14]], station=A),
        dict(output="inkscreen", count=1, inputs=[["ink_sack", 1], ["sulphur_screen", 1]], station=""),
    ]


SOURCES = {
    "julium_crystal": "Julium ore in the Dark Caverns: pinkish-white crystal clusters on the darkstone floor "
                      "(Crab Axe or better). 1 crystal per block of cluster height; they grow back.",
    "ink_sack": "The Red Octopus (The Wrecks) drops one 1 time in 20.",
}
