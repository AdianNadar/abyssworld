"""Titanium and the S.E.A.P.'s spoils (imported by items.py: run `py draw.py art/items/items.py`).

S.E.A.P. (boss #6: powered up with an Ocean's Bolt at the beacon in the titanium lab on the Reef
surface) drops 50 Titanium Bars, the Thermal Diving Gear, and maybe the Sea Jetpack (25%) and the
S.E.A.P. Laser (20%).

  titanium_bar       Material (S.E.A.P. only).
  titanium_brick     Titanium Plate Bricks (Mat.TIPLATE, the lab's block): 1 bar + 20 Sediment Rock
                     -> 20 at the Furnace; 1 -> 4 walls at the Coral Platform.
  titanium armour    Helmet 18 / Chestplate 25 / Tail 17 (= 60; Verdant 53). Set `titanium`: +30 tide
                     and 5% less damage taken (`absorb`).
  titanium tools     Pickaxe (tier 6), Shovel, Hammer; the Excavator Drill (a much faster pick).
  titanium_spear     Thrown, 10 a craft (1 bar + 5 wood): the gold spear's upgrade.
  titanium_harpoon   The Harpoon upgraded: longer line, quicker, harder (Harpoon + 8 bars).
  piston_fist        Melee (style piston, piston_fist.gd): a fist on a piston rod punched 10 blocks
                     toward the cursor and snapped back (each target once per punch); 0.2 s at least
                     between punches. 10 bars + 1 Resonant Crystal + 10 Iron Bars.
  pressure_jet       Hook slot (`jet`): Q blasts you away from where you aim; for jet_time s you
                     can steer but can't use items (buff `jetting`).
  divers_console     Accessory: the Fish Scanner, DPS Meter and Pocket Watch in one (crafted from the three).
  thermal_gear       Accessory (`heat_immune`): vent heat (scalding, burned, vaporising) can't hurt you.
  sea_jetpack        Accessory (`jetpack`): your dash becomes a rocket - hold it to build up thrust,
                     upward (or downward while you swim down) at up to 3x your swim speed.
  seap_laser         Tidal (style laser, laser_beam.gd): a beam while held, draining tide.
"""
import math

from pixelkit import Canvas, ramp, gems, shade
import furniture as _furn

ti = ramp("titanium", "#9aa8b8", dark=3, light=2, hue_shift=-0.02)
blue = ramp("ti_glow", "#40c8ff", dark=2, light=2)
red = ramp("ti_red", "#e04040", dark=2, light=2)
wood = ramp("ti_wood", "#8a5a3a", dark=2, light=2, hue_shift=0.02)
brass = ramp("ti_brass", "#c89838", dark=2, light=2)
rubber = ramp("ti_rubber", "#3a3e48", dark=2, light=2)
reso = ramp("ti_reso", "#f088d8", dark=2, light=3)

EXCAVATOR = """
.........aaW
.......aabbW
.....aabbbca
...ggabbbca.
..gGgabbca..
.gGg.abca...
.gg..aca....
gg...a......
g...........
"""
PISTON_FIST = """
......aaaa..
.....abbbba.
.cccabWbbbba
cCCCabbbbbba
cCCCabbbbbba
.cccabbbbba.
.....abbba..
......aaa...
"""
PRESSURE_JET = """
...aaaa.....
..abbbba....
.abWbbbbaaaa
.abbbbbbbbbb
.abbbbbbaaaa
..abbbba..LL
...aaaa..LLL
..........L.
"""
CONSOLE = """
.aaaaaaaaaa.
abcccccccccb
abcdcccWcccb
abcccdcWWccb
abcdcccWcccb
abcccccccccb
.aaaaaaaaaa.
..bb....gg..
"""
THERMAL = """
...aaaaaa...
..abbbbbba..
.abccccccba.
.abcWWWWcba.
.abccccccba.
..abbbbbba..
..aRRRRRRa..
..aRRrrRRa..
...aaaaaa...
"""
JETPACK = """
.aa....aa.
abba..abba
abWbaabbba
abbbaabbba
abbbaabbba
abbbaabbba
.aa....aa.
.FF....FF.
.fF....Ff.
..f....f..
"""
LASER = """
............
aaaaaaa.....
abbbbbbaaaLW
abWbbbbbbbLW
abbbbbbaaaLW
aaaggaa.....
...gg.......
...g........
"""


def beacon(lit):
    """The broken lab beacon (2 x 3 cells, 16 x 24): a titanium mast on a plinth with a dead
    (or, lit, crackling blue) lamp at its top."""
    cv = Canvas(16, 24)
    for y in range(18, 24):                                   # plinth
        for x in range(1, 15):
            cv.set(x, y, ti[2] if (x + y) % 5 else ti[1])
    for x in range(1, 15):
        cv.set(x, 18, ti[4])
        cv.set(x, 23, ti[0])
    for y in range(6, 18):                                    # the mast
        for x in range(6, 10):
            cv.set(x, y, ti[3] if x < 8 else ti[2])
        if y % 4 == 0:
            for x in range(5, 11):
                cv.set(x, y, ti[1])
    for (x, y) in ((4, 14), (3, 16), (12, 13), (13, 15)):    # snapped struts
        cv.set(x, y, ti[1])
    lamp = blue if lit else rubber
    for y in range(1, 6):
        for x in range(5, 11):
            if (x - 7.5) ** 2 / 9 + (y - 3.5) ** 2 / 6 <= 1:
                cv.set(x, y, lamp[3] if (x < 8 and y < 4) else lamp[2], emit=0.9 if lit else None)
    if not lit:
        cv.set(9, 2, ti[0])                                   # a crack across the dead lamp
        cv.set(8, 3, ti[0])
    return cv


FIST_N, FIST_S = 32, 30


def fist_frame(ang):
    """The Piston Fist's head at one heading (pointing +x before turning): a titanium gauntlet fist
    - four knuckle plates, a thumb guard - on a collar ringed with a glowing resonant band."""
    cv = Canvas(FIST_S, FIST_S)
    c = FIST_S / 2
    ca, sa = math.cos(ang), math.sin(ang)
    m = lambda x, y: (c + ca * x - sa * y, c + sa * x + ca * y)
    P = lambda pts, col, emit=None: cv.poly([m(x, y) for x, y in pts], col) if emit is None else \
        cv.poly([m(x, y) for x, y in pts], col, emit=emit)
    P([(-9, -4), (-3, -5), (-3, 5), (-9, 4)], ti[2])                        # the collar
    P([(-6, -5), (-4, -5), (-4, 5), (-6, 5)], reso[3], 0.8)                 # resonant band
    P([(-3, -7), (6, -7), (9, -4), (9, 5), (6, 7), (-3, 7)], ti[3])         # the fist
    P([(-3, -7), (6, -7), (9, -4), (9, 0), (-3, 0)], ti[4])
    for k in range(4):                                                     # knuckle plates
        y = -6 + k * 3.3
        P([(6, y), (9.5, y + 0.4), (9.5, y + 2.4), (6, y + 2.8)], ti[2] if k % 2 else ti[3])
    P([(0, 5), (5, 5), (5, 8), (0, 8)], ti[2])                              # thumb guard
    shade.light(cv, (-1, -1), hi=1, lo=1)
    out = shade.outline(cv, darken=3)
    if out.w != FIST_S:
        cc = Canvas(FIST_S, FIST_S)
        cc.paste(out, -1, -1)
        out = cc
    return out


def fist_sheet():
    out = Canvas(FIST_S * FIST_N, FIST_S)
    for i in range(FIST_N):
        out.paste(fist_frame(i / FIST_N * math.tau), i * FIST_S, 0)
    return out


def art(icon, shapes, outline, spear):
    g = {"a": ti[1], "b": ti[2], "c": ti[3]}
    gw = dict(g, w=wood[2], g=wood[1])
    arm = {"a": ti[1], "b": ti[3], "c": blue[3]}
    return {
        "titanium_bar": icon(shapes["bar"], {"a": ti[0], "b": ti[2], "c": ti[1], "W": ti[4]}),
        "titanium_pickaxe": icon(shapes["pick"], gw),
        "titanium_shovel": icon(shapes["shovel"], gw),
        "titanium_hammer": icon(shapes["hammer"], gw),
        "titanium_helmet": icon(shapes["helm"], arm, glow={"c": 0.5}),
        "titanium_chestplate": icon(shapes["mail"], arm, glow={"c": 0.5}),
        "titanium_tail": icon(shapes["greaves"], arm, glow={"c": 0.5}),
        "titanium_spear": spear(ti, wood),
        "titanium_harpoon": icon(shapes["harpoon"], {"a": ti[1], "b": ti[3], "W": ti[4], "s": rubber[2], "r": blue[2]}),
        "excavator_drill": icon(EXCAVATOR, {"a": ti[1], "b": ti[3], "c": ti[2], "W": ti[4], "g": rubber[2], "G": brass[3]}),
        "piston_fist": icon(PISTON_FIST, {"a": ti[1], "b": ti[3], "W": ti[4], "c": rubber[1], "C": reso[3]},
                            glow={"C": 0.6}),
        "pressure_jet": icon(PRESSURE_JET, {"a": ti[1], "b": ti[3], "W": ti[4], "L": blue[4]}, glow={"L": 0.8}),
        "divers_console": icon(CONSOLE, {"a": ti[1], "b": ti[2], "c": (20, 44, 56), "d": (110, 255, 200),
                                         "W": brass[4], "g": brass[2]}, glow={"d": 0.7, "W": 0.5}),
        "thermal_gear": icon(THERMAL, {"a": rubber[1], "b": rubber[3], "c": brass[2], "W": blue[4], "R": red[2],
                                       "r": red[4]}, glow={"W": 0.5}),
        "sea_jetpack": icon(JETPACK, {"a": ti[1], "b": ti[3], "W": ti[4], "F": (255, 170, 60), "f": (255, 230, 140)},
                            glow={"F": 0.8, "f": 1.0}),
        "seap_laser": icon(LASER, {"a": ti[1], "b": ti[3], "W": ti[4], "L": red[3], "g": rubber[2]},
                           glow={"L": 1.0}),
        "piston_fist_fx": fist_sheet(),
        "seap_beacon": outline(beacon(False), darken=3),
        "seap_beacon_lit": outline(beacon(True), darken=3),
    }


def items():
    st = " Titanium set (all three): +30 tide and you take 5% less damage."
    return [
        dict(id="titanium_bar", name="Titanium Bar", type="material",
             desc="A bar of salvaged titanium plate from the S.E.A.P. probe: light, cold and nearly unbreakable."),
        dict(id="titanium_brick", name="Titanium Plate Bricks", type="block", tile=35,
             desc="Riveted titanium panels over stone: the mysterious lab's building block. Also makes walls."),
        dict(id="titanium_brick_wall", name="Titanium Plate Wall", type="wall", wall=35,
             desc="Background wall of riveted titanium panels."),
        dict(id="titanium_helmet", name="Titanium Helmet", type="armor", slot="head", defense=18, set="titanium",
             desc="+18 defense." + st),
        dict(id="titanium_chestplate", name="Titanium Chestplate", type="armor", slot="body", defense=25,
             set="titanium", desc="+25 defense." + st),
        dict(id="titanium_tail", name="Titanium Tail Guard", type="armor", slot="legs", defense=17, set="titanium",
             desc="+17 defense." + st),
        dict(id="titanium_pickaxe", name="Titanium Pickaxe", type="tool", power=8.0, soft_bonus=1.3, tier=6,
             reach=10, damage=20, desc="A titanium pick, a tier above julium: mines anything that can be mined, "
                                       "fast. Right-click: dig walls."),
        dict(id="titanium_shovel", name="Titanium Shovel", type="tool", power=3.6, soft_bonus=4.8, tier=3, reach=8,
             damage=12, desc="A titanium-bladed shovel: tears through sand, silt and gravel. Right-click: dig walls."),
        dict(id="titanium_hammer", name="Titanium Hammer", type="tool", hammer=True, reach=10, cooldown=0.12,
             damage=14, power=1.0, soft_bonus=1.0, tier=1,
             desc="Reshapes blocks quickly from far away (full -> half -> the four slopes -> full)."),
        dict(id="excavator_drill", name="Excavator Drill", type="tool", power=14.0, soft_bonus=1.5, tier=6,
             reach=8, damage=18,
             desc="A whirring titanium drill: mines anything a Titanium Pickaxe can, nearly twice as fast. "
                  "Right-click: dig walls."),
        dict(id="titanium_spear", name="Titanium Spear", type="throwable", kind="spear", damage=48, speed=380,
             desc="One use. Thrown toward the cursor: a titanium tip that flies fast and flat and hits harder than "
                  "a julium spear."),
        dict(id="titanium_harpoon", name="Titanium Harpoon", type="weapon", style="harpoon", damage=60, range=144,
             cooldown=0.75, knockback=90,
             desc="The Harpoon rebuilt in titanium: thrown on a line toward the cursor (18 tiles), spears what it "
                  "hits and reels back in - further, quicker and harder."),
        dict(id="piston_fist", name="Piston Fist", type="weapon", style="piston", damage=110, range=80,
             cooldown=0.2, knockback=420,
             desc="A titanium fist on a resonant-crystal piston. Click: it punches out 10 blocks toward the cursor "
                  "and snaps back, striking everything in its way (110 damage, huge knockback). At most one punch "
                  "every 0.2 s."),
        dict(id="pressure_jet", name="Pressure Jet", type="hook", jet=True, force=430, jet_time=0.5, cooldown=1.2,
             desc="A titanium water jet for the hook slot. Press Q (the hook key): it blasts you away from where you "
                  "aim. You can steer while you fly, but can't use items until it settles (0.5 s)."),
        dict(id="divers_console", name="Diver's Console", type="accessory", slot="acc", scanner=40, dps_meter=1,
             clock=True,
             desc="A Fish Scanner, DPS Meter and Pocket Watch wired into one titanium console: counts the creatures "
                  "within 40 tiles, shows your damage per second and tells the time."),
        dict(id="thermal_gear", name="Thermal Diving Gear", type="accessory", slot="acc", heat_immune=1,
             desc="An insulated diving rig from the S.E.A.P.'s lab: superheated vent water, magma burns and vent "
                  "openings can't hurt you."),
        dict(id="sea_jetpack", name="Sea Jetpack", type="accessory", slot="acc", jetpack=1,
             desc="Twin titanium thrusters. Your dash becomes a rocket: hold it and the thrust builds up, carrying "
                  "you up at up to 3x your swim speed (or down while you swim down). Steer left and right as "
                  "usual. Clumsy in a fight, great for travel."),
        dict(id="seap_laser", name="S.E.A.P. Laser", type="weapon", style="laser", damage=22, cooldown=0.1,
             range=240, tide_drain=9, glow=True,
             desc="The probe's own cutting laser. Hold to fire a red beam toward the cursor (30 tiles): it burns "
                  "through every creature in its path (22 damage 10 times a second) and stops at rock. Drains 9 "
                  "tide a second while it fires."),
    ]


def recipes():
    A, F = "anvil", "furnace"
    return [
        dict(output="titanium_brick", count=20, inputs=[["titanium_bar", 1], ["sediment_rock", 20]], station=F),
        dict(output="titanium_brick_wall", count=4, inputs=[["titanium_brick", 1]], station="coral_shelf"),
        dict(output="titanium_helmet", count=1, inputs=[["titanium_bar", 10]], station=A),
        dict(output="titanium_chestplate", count=1, inputs=[["titanium_bar", 20]], station=A),
        dict(output="titanium_tail", count=1, inputs=[["titanium_bar", 15]], station=A),
        dict(output="titanium_pickaxe", count=1, inputs=[["titanium_bar", 12]], station=A),
        dict(output="titanium_shovel", count=1, inputs=[["titanium_bar", 8]], station=A),
        dict(output="titanium_hammer", count=1, inputs=[["titanium_bar", 8]], station=A),
        dict(output="excavator_drill", count=1, inputs=[["titanium_bar", 20]], station=A),
        dict(output="titanium_spear", count=10, inputs=[["titanium_bar", 1], ["wood", 5]], station=A),
        dict(output="titanium_harpoon", count=1, inputs=[["harpoon", 1], ["titanium_bar", 8]], station=A),
        dict(output="piston_fist", count=1, inputs=[["titanium_bar", 10], ["resonant_crystal", 1], ["iron_bar", 10]],
             station=A),
        dict(output="pressure_jet", count=1, inputs=[["titanium_bar", 12]], station=A),
        dict(output="divers_console", count=1, inputs=[["fish_scanner", 1], ["dps_meter", 1], ["pocket_watch", 1]],
             station=A),
    ]


SOURCES = {
    "titanium_bar": "Dropped by S.E.A.P. (50).",
    "thermal_gear": "Dropped by S.E.A.P.",
    "sea_jetpack": "Dropped by S.E.A.P. (25%).",
    "seap_laser": "Dropped by S.E.A.P. (20%).",
}
