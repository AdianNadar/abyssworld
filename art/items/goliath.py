"""The Dark Goliath's spoils (imported by items.py, which owns the item manifest: run
`py draw.py art/items/items.py`).

  sea_leather       Material: tough dark grouper hide. The Dark Goliath drops 10-20.
  goliath_eye       Material: a big pale glowing eye. The Dark Goliath drops 1 or 2 (50/50).
  goliath_goggles   Accessory: 2 Goliath Eyes + Rusty Goggles (Anvil). +4 defense, zoom out 50%
                    further (like the Rusty Goggles), and Inked wears off twice as fast
                    (stat `ink_resist` 50: Game.add_buff halves its time).
  soul_resonance   Tidal weapon: Crystal Pulser + Vengeful Ghost Pearl + Goliath Eye (Anvil).
                    Fires intense ghostly resonance waves (pulse_wave.gd, style pulser, wave
                    "soul") that travel 18 blocks and pierce 5 creatures: more range, speed and
                    damage than the Crystal Pulser. 8 tide per wave.
  sea_leather_*     Sea Leather armour (Loom): helmet / chestplate / tail guard, the same defense as wood
                    (3 / 5 / 2) plus minion damage (+5 / +10 / +5: stat `minion_damage`, added to every
                    ally's bite in world._tick_ally). Set `sea_leather` (all three): +5 more minion damage,
                    +10% damage, +0.5 life/s regen, +5% attack speed (game_state.gd).
  grouper_egg       Accessory, 10% from the Dark Goliath: a medium dark grouper minion fights for you
                    (ally "dark_grouper": ally.gd with art/creatures/dark.py's dark_grouper_ally.png).
  tasty_egg         Material: grouper roe, the Dark Goliath drops 10-15. Goes in Super Fish Juice.
  glass_bottle      Material: 1 Glass -> 3 bottles at the Kiln. Fish Juice and Green Juice need one.
  green_juice       Consumable: 15 Kelp + a bottle (Blender). Does nothing but make you seasick for 60 s.
  super_fish_juice  Consumable: Tasty Egg + Fish Juice + Shark Fin + Green Juice (Blender). Heals 50,
                    Juiced, seasick like Fish Juice."""
from pixelkit import Canvas, ramp, gems

leather = ramp("sea_leather", "#5e4c6c", dark=2, light=2)
eyeball = ramp("goliath_eye", "#d8e8b0", dark=2, light=2)
gframe = ramp("goliath_goggle", "#4e4460", dark=2, light=2)
ghost = ramp("soul_reso", "#9ef0e0", dark=2, light=2)
reso = ramp("crystal_reso", "#f2d4ea", dark=2, light=2)
jdark = ramp("julium_metal", "#5a4866", dark=2, light=2)
roe = ramp("tasty_egg", "#f08a2a", dark=2, light=2)
gegg = ramp("grouper_egg", "#4a3a5e", dark=2, light=2)
greenj = ramp("green_juice", "#5cb02c", dark=2, light=2)
superj = ramp("super_juice", "#ff4a2a", dark=2, light=3)

TASTY_EGG = """
..aaa.......
.abbWa.aaa..
.abbba.abWa.
.aacbaabbba.
...aaabcbba.
...abWbaaa..
...abbba....
...aacba....
.....aa.....
"""
GROUPER_EGG = """
....aaaa....
...abbbba...
..abbbWbba..
.abbbbbbbba.
.abbcccbbba.
.abcceccbba.
.abbcccbbba.
.abbbbbbbba.
..abbbbbba..
...aaaaaa...
"""

SEA_LEATHER = """
...aaaaaa...
..abbbbbbaa.
.abbcbbbbbba
.abbbbbcbbba
abbbcbbbbbba
abbbbbbbbcba
.abcbbbbbbba
.aabbbbcbba.
..aaabbbbba.
.....aaaaa..
"""


def goliath_eye(outline):
    """A big glistening pale eye, a dark slit pupil, a glowing rim and a trailing optic stalk."""
    cv = Canvas(12, 12)
    cv.ellipse(6, 5, 5, 5, eyeball[1])
    cv.ellipse(5, 4, 4, 4, eyeball[2], emit=0.4)
    cv.ellipse(6, 5, 2, 3, (200, 240, 120), emit=0.9)          # the glowing iris
    for y in range(3, 8):
        cv.set(6, y, (20, 26, 10))                               # slit pupil
    cv.set(4, 2, eyeball[4], 0.8)                                # wet highlight
    cv.set(5, 2, eyeball[4], 0.6)
    for (x, y) in ((8, 10), (9, 11), (10, 11), (7, 10)):         # the stalk it was torn out by
        cv.set(x, y, (120, 60, 80))
    return outline(cv, darken=3)


def soul_resonance(outline):
    """A resonant crystal caged in julium, a vengeful ghost pearl glowing at its heart and a
    goliath eye set in the grip, with ghostly wave arcs rippling out either side."""
    cv = Canvas(14, 14)
    gems.shard(cv, 7, 7, 8, 2.4, reso, 0.0, emit=0.8)
    cv.ellipse(7, 4, 1, 1, ghost[3], emit=1.0)                   # the ghost pearl inside
    for x in range(3, 12):                                       # the cage cup
        cv.set(x, 8, jdark[2] if 4 <= x <= 10 else jdark[1])
    for x in range(4, 11):
        cv.set(x, 9, jdark[1])
    for (x, y) in ((4, 2), (10, 2), (4, 5), (10, 5)):            # cage bars
        cv.set(x, y, jdark[2]); cv.set(x, y + 1, jdark[1])
    for y in (10, 11, 12, 13):                                   # the grip, the eye in it
        cv.set(7, y, jdark[0] if y == 13 else jdark[2])
        cv.set(6, y, jdark[1])
    cv.set(7, 11, (200, 240, 120), 1.0)
    for (x, y, c) in ((1, 3, 3), (0, 4, 3), (0, 5, 3), (0, 6, 3), (1, 7, 3), (2, 4, 2), (2, 6, 2)):   # ghost arcs
        cv.set(x, y, ghost[c], 0.95)
        cv.set(13 - x, y, ghost[c], 0.95)
    return outline(cv, darken=3)


def art(icon, shapes, outline):
    lt = {"a": leather[0], "b": leather[2], "c": leather[4]}
    J = shapes["juice"]
    jar = {"c": shapes["wood"][1], "k": shapes["pearl"][2], "g": shapes["glass"][2]}
    out = {
        "sea_leather_helmet": icon(shapes["helm"], lt),
        "sea_leather_chestplate": icon(shapes["mail"], lt),
        "sea_leather_tail": icon(shapes["greaves"], lt),
        "grouper_egg": icon(GROUPER_EGG, {"a": gegg[0], "b": gegg[2], "W": gegg[4], "c": (40, 30, 52), "e": (200, 240, 120)},
                            glow={"e": 1.0, "W": 0.4}),
        "tasty_egg": icon(TASTY_EGG, {"a": roe[0], "b": roe[2], "c": roe[1], "W": roe[4]}),
        "glass_bottle": icon(J, dict(jar, R=shapes["glass"][4], r=shapes["glass"][3], W=(255, 255, 255))),
        "green_juice": icon(J, dict(jar, R=greenj[2], r=greenj[1], W=greenj[4])),
        "super_fish_juice": icon(J, dict(jar, R=superj[2], r=superj[1], W=(255, 226, 120)), glow={"R": 0.4, "W": 1.0}),
        "sea_leather": icon(SEA_LEATHER, {"a": leather[0], "b": leather[2], "c": leather[3]}),
        "goliath_eye": goliath_eye(outline),
        "goliath_goggles": icon(shapes["goggles"], {"a": gframe[2], "b": gframe[0], "c": (200, 240, 120),
                                                    "W": (235, 255, 200), "s": leather[2]},
                                glow={"c": 0.8, "W": 1.0}),
        "soul_resonance": soul_resonance(outline),
    }
    return out


def items():
    sea = (" Sea Leather set (all three): +5 more minion damage, +10% damage, +0.5 life/s regeneration and +5% "
           "attack speed.")
    return [
        dict(id="sea_leather_helmet", name="Sea Leather Helmet", type="armor", slot="head", defense=3, minion_damage=5,
             set="sea_leather", desc="+3 defense, +5 minion damage." + sea),
        dict(id="sea_leather_chestplate", name="Sea Leather Chestplate", type="armor", slot="body", defense=5,
             minion_damage=10, set="sea_leather", desc="+5 defense, +10 minion damage." + sea),
        dict(id="sea_leather_tail", name="Sea Leather Tail Guard", type="armor", slot="legs", defense=2, minion_damage=5,
             set="sea_leather", desc="+2 defense, +5 minion damage." + sea),
        dict(id="grouper_egg", name="Grouper Egg", type="accessory", slot="acc", ally="dark_grouper", ally_damage=20,
             glow=True,
             desc="A dark grouper egg, something stirring inside. Wear it and a dark grouper swims with you and bites "
                  "the hostile creatures near you."),
        dict(id="tasty_egg", name="Tasty Egg", type="material",
             desc="A cluster of plump grouper roe. Blended into Super Fish Juice."),
        dict(id="glass_bottle", name="Glass Bottle", type="material",
             desc="An empty glass bottle. Juices are blended into them."),
        dict(id="green_juice", name="Green Juice", type="consumable", heal=0, sick_time=60,
             desc="Fifteen kelp blended into a bottle. Does nothing but make you seasick for a minute. Goes into "
                  "Super Fish Juice."),
        dict(id="super_fish_juice", name="Super Fish Juice", type="consumable", heal=50, buff="juiced", buff_time=30,
             sick_time=60, glow=True,
             desc="Fish Juice blended with a Tasty Egg, a shark fin and Green Juice. Heals 50 and makes you Juiced, "
                  "but leaves you seasick like Fish Juice."),
        dict(id="sea_leather", name="Sea Leather", type="material",
             desc="Tough, dark, scaly grouper hide, cut from the Dark Goliath."),
        dict(id="goliath_eye", name="Goliath Eye", type="material", glow=True,
             desc="One of the Dark Goliath's great pale eyes, still faintly glowing. Two of them make Goliath "
                  "Goggles; one sets a Soul Resonance."),
        dict(id="goliath_goggles", name="Goliath Goggles", type="accessory", slot="acc", defense=4, zoom_out=50,
             ink_resist=50,
             desc="Rusty Goggles fitted with a Dark Goliath's eyes. +4 defense, lets you zoom out further "
                  "(=/- or Ctrl+wheel), and Inked wears off twice as fast."),
        dict(id="soul_resonance", name="Soul Resonance", type="weapon", style="pulser", damage=70, range=144,
             speed=90, pierce=5, cooldown=0.35, tide_cost=8, wave="soul",
             desc="A Crystal Pulser that holds a Vengeful Ghost Pearl and a Goliath Eye. Click to send out an "
                  "intense ghostly resonance wave toward the cursor: faster and harder-hitting than the Crystal "
                  "Pulser, it travels 18 blocks and passes through up to 5 creatures. "
                  "Uses 8 tide per wave (Tidal Charge: the orbs under your hearts)."),
    ]


def recipes():
    A = "anvil"
    L = "loom"
    B = "blender"
    return [
        dict(output="sea_leather_helmet", count=1, inputs=[["sea_leather", 4]], station=L),
        dict(output="sea_leather_chestplate", count=1, inputs=[["sea_leather", 8]], station=L),
        dict(output="sea_leather_tail", count=1, inputs=[["sea_leather", 6]], station=L),
        dict(output="glass_bottle", count=3, inputs=[["glass_block", 1]], station="kiln"),
        dict(output="green_juice", count=1, inputs=[["kelp_fiber", 15], ["glass_bottle", 1]], station=B),
        dict(output="super_fish_juice", count=2,
             inputs=[["tasty_egg", 1], ["fish_juice", 1], ["sharkfin", 1], ["green_juice", 1]], station=B),
        dict(output="goliath_goggles", count=1, inputs=[["goliath_eye", 2], ["rusty_goggles", 1]], station=A),
        dict(output="soul_resonance", count=1,
             inputs=[["crystal_pulser", 1], ["vengeful_ghost_pearl", 1], ["goliath_eye", 1]], station=A),
    ]


SOURCES = {
    "sea_leather": "Dropped by the Dark Goliath (boss): 10-20.",
    "goliath_eye": "Dropped by the Dark Goliath (boss): 1 or 2.",
    "tasty_egg": "Dropped by the Dark Goliath (boss): 10-15.",
    "grouper_egg": "Dropped by the Dark Goliath (boss): 10% chance.",
}
