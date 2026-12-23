"""Titanium and the S.E.A.P.'s spoils (imported by items.py: run `py draw.py art/items/items.py`).

S.E.A.P. (boss #6: powered up with an Ocean's Bolt at the beacon in the titanium lab on the Reef
surface) drops 50 Titanium Bars, the Thermal Diving Gear, and maybe the Sea Jetpack (25%) and the
S.E.A.P. Laser (20%).

  titanium_bar       Material (S.E.A.P. only).
  titanium_brick     Titanium Plate Bricks (Mat.TIPLATE, the lab's block): 1 bar + 20 Sediment Rock
                     -> 20 at the Furnace; 1 -> 8 walls at the Coral Platform.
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

ti = ramp("titanium", "#7e8ea8", dark=3, light=2, hue_shift=0.02)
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


TW, TH = 128, 200               # the lab's beacon mast (seap_beacon / _lit): mast centre x 64, base at the bottom
haz = ramp("ti_haz", "#e8b830", dark=1, light=1)
chn = ramp("ti_chain", "#6e7480", dark=2, light=2)


def _chain(cv, x0, y0, x1, y1, sag):
    """A hanging chain of alternating links between two points (a sagging curve)."""
    n = int(max(abs(x1 - x0), abs(y1 - y0)) / 2.5)
    for i in range(n + 1):
        t = i / n
        x = x0 + (x1 - x0) * t
        y = y0 + (y1 - y0) * t + sag * 4 * t * (1 - t)
        if i % 2:
            cv.set(round(x), round(y), chn[3])
            cv.set(round(x) + 1, round(y), chn[1])
        else:
            cv.set(round(x), round(y) - 1, chn[3])
            cv.set(round(x), round(y) + 1, chn[1])
            cv.set(round(x), round(y), (0, 0, 0, 0))


def beacon(lit):
    """The broken S.E.A.P. beacon: a mechanical lattice mast rising from a heavy plinth on the lab
    floor, up through the roofs, to a gyroscope ring holding a great cracked lens and an antenna
    spike pointing at the sky. Guy chains run from the mast down to the upper roof's corners; cable
    coils, a junction box with a dead screen, warning stripes. Lit: the lens, the coils and the
    mast's lamps blaze cyan."""
    cv = Canvas(TW, TH)
    cx = TW // 2
    glow = blue if lit else rubber
    # plinth: a heavy stepped base, hazard-striped, bolted
    for y in range(TH - 16, TH):
        w = 20 if y > TH - 8 else 15
        for x in range(cx - w, cx + w):
            c = ti[2] if (x + y) % 6 else ti[1]
            if y in (TH - 16, TH - 8):
                c = ti[4]
            if TH - 7 <= y <= TH - 4 and y < TH - 3:
                c = haz[2] if ((x + y) // 3) % 2 else rubber[1]
            cv.set(x, y, c)
    for bx in range(cx - 18, cx + 19, 6):
        cv.set(bx, TH - 2, ti[4])
    # pipes coming out of the plinth
    for side in (-1, 1):
        for y in range(TH - 30, TH - 15):
            cv.set(cx + side * 13, y, brass[2])
            cv.set(cx + side * 14, y, brass[1])
        for x in range(min(cx + side * 13, cx + side * 9), max(cx + side * 13, cx + side * 9) + 1):
            cv.set(x, TH - 31, brass[2])
    # the lattice mast: two rails tapering upward, zig-zag bracing, rungs
    top_y, bot_y = 44, TH - 16
    for y in range(top_y, bot_y):
        u = (y - top_y) / (bot_y - top_y)
        hw = round(4 + 5 * u)
        for x in (cx - hw, cx - hw + 1, cx + hw - 1, cx + hw):
            cv.set(x, y, ti[4] if x < cx else ti[2])
        seg = 10
        k = (y - top_y) % seg
        a = round(-hw + 2 * hw * k / seg)
        cv.set(cx + a, y, ti[3])
        cv.set(cx - a, y, ti[1])
        if k == 0:
            for x in range(cx - hw, cx + hw + 1):
                cv.set(x, y, ti[3])
    # a junction box with a screen, and cable coils
    jy = TH - 70
    cv.rect(cx - 10, jy, cx + 10, jy + 14, ti[2])
    cv.rect(cx - 10, jy, cx + 10, jy, ti[4])
    cv.rect(cx - 7, jy + 3, cx + 2, jy + 10, (10, 14, 22))
    if lit:
        for x in range(cx - 6, cx + 2):
            cv.set(x, jy + 4 + (x % 3), blue[3], emit=0.9)
    else:
        cv.set(cx - 5, jy + 5, red[2], emit=0.6)
    cv.set(cx + 6, jy + 4, (red if not lit else blue)[3], emit=0.9)
    for ky in (TH - 110, TH - 96):
        for x in range(cx - 9, cx + 10):
            cv.set(x, ky, rubber[2] if x % 2 else rubber[1])
            cv.set(x, ky + 1, glow[2] if (x % 4 == 0) else rubber[0], emit=0.6 if lit and x % 4 == 0 else None)
    # mast lamps
    for ly in range(60, TH - 30, 28):
        cv.set(cx - 7 + (ly - 44) // 40, ly, (blue[4] if lit else red[1]), emit=1.0 if lit else 0.5)
    # the gyroscope ring + the great lens + the claws holding it
    gy = 30
    for a in range(60):
        t = a / 60 * math.tau
        x, y = cx + math.cos(t) * 17, gy + math.sin(t) * 7
        cv.set(round(x), round(y), ti[4] if math.sin(t) < 0 else ti[2])
        cv.set(round(x), round(y) + 1, ti[1])
    for side in (-1, 1):
        cv.line(cx + side * 9, top_y, cx + side * 12, gy + 6, ti[3])
        cv.line(cx + side * 10, top_y, cx + side * 13, gy + 6, ti[1])
    for y in range(gy - 12, gy + 10):
        for x in range(cx - 11, cx + 12):
            e = ((x - cx) / 10.5) ** 2 + ((y - gy + 1) / 10.5) ** 2
            if e <= 1.0:
                c = glow[3] if e < 0.25 else glow[2] if e < 0.6 else glow[1]
                cv.set(x, y, c, emit=(1.0 - e * 0.6) if lit else 0.15)
    cv.set(cx - 4, gy - 6, (255, 255, 255), emit=1.0 if lit else 0.3)
    cv.set(cx - 3, gy - 6, (255, 255, 255), emit=1.0 if lit else 0.3)
    if not lit:                                              # the crack across the dead lens
        for i, (x, y) in enumerate(((cx + 6, gy - 7), (cx + 4, gy - 4), (cx + 5, gy - 1), (cx + 2, gy + 2), (cx + 3, gy + 5))):
            cv.set(x, y, (8, 10, 14))
            if i:
                cv.set(x + 1, y - 1, (8, 10, 14))
    # the antenna spike, pointing at the sky
    for y in range(0, gy - 10):
        w = 1 if y < 8 else 2
        for x in range(cx - w + 1, cx + w):
            cv.set(x, y, ti[4] if x <= cx else ti[2])
    cv.set(cx, 0, (glow[4] if lit else red[3]), emit=1.0)
    cv.set(cx, 1, (glow[3] if lit else red[2]), emit=0.8)
    for y in (10, 16):
        cv.set(cx - 2, y, ti[3]); cv.set(cx + 2, y, ti[3])
    # guy chains down to the upper roof's corners (6 tiles out, the roof 120 px above the floor)
    for side in (-1, 1):
        _chain(cv, cx + side * 6, 52, cx + side * 47, TH - 122, 7)
        _chain(cv, cx + side * 8, 96, cx + side * 47, TH - 122, 3)
    return cv


def beam_tile():
    """A titanium I-beam (vertical, 8 x 8, repeats down a stilt): flanges, a web, rivets."""
    cv = Canvas(8, 8)
    for y in range(8):
        cv.set(1, y, ti[1]); cv.set(2, y, ti[3])
        cv.set(5, y, ti[3]); cv.set(6, y, ti[1])
        cv.set(3, y, ti[2]); cv.set(4, y, ti[2])
    cv.set(3, 2, ti[4]); cv.set(4, 6, ti[4])
    return cv


def brace():
    """An X brace between two stilts 7 tiles apart, 3 tiles tall (56 x 24)."""
    cv = Canvas(56, 24)
    cv.line(4, 1, 51, 22, ti[2]); cv.line(4, 2, 51, 23, ti[1])
    cv.line(4, 22, 51, 1, ti[2]); cv.line(4, 23, 51, 2, ti[1])
    for x in range(4, 52):
        cv.set(x, 0, ti[3])
    cv.set(27, 11, ti[4]); cv.set(28, 12, ti[4])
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


ROD_S = 12


def rod_sheet():
    """The Piston Fist's rod, one telescoping titanium tube section (8 px) per frame, 32 angles:
    a dark core, a bright top edge, a collar ring with a resonant glint at the joint."""
    out = Canvas(ROD_S * FIST_N, ROD_S)
    for i in range(FIST_N):
        cv = Canvas(ROD_S, ROD_S)
        a = i / FIST_N * math.tau
        c = ROD_S / 2
        ca, sa = math.cos(a), math.sin(a)
        m = lambda x, y: (c + ca * x - sa * y, c + sa * x + ca * y)
        cv.poly([m(-4, -1.6), m(4, -1.6), m(4, 1.6), m(-4, 1.6)], ti[3])
        cv.poly([m(-4, -1.6), m(4, -1.6), m(4, 0), m(-4, 0)], ti[4])
        cv.poly([m(2, -2.4), m(4, -2.4), m(4, 2.4), m(2, 2.4)], ti[1])
        X, Y = m(3, 0)
        cv.set(round(X), round(Y), reso[3], emit=0.7)
        out.paste(_finish_rod(cv), i * ROD_S, 0)
    return out


def _finish_rod(cv):
    shade.light(cv, (-1, -1), hi=1, lo=1)
    o = shade.outline(cv, darken=3)
    if o.w != ROD_S:
        cc = Canvas(ROD_S, ROD_S)
        cc.paste(o, -(o.w - ROD_S) // 2, -(o.h - ROD_S) // 2)
        o = cc
    return o


TI_TORCH = """
...gGg..
..gGWGg.
..GWWWG.
..gGWGg.
..aBBBa.
...aba..
...aba..
...cba..
...aba..
...aba..
...aba..
..aabba.
"""


def art(icon, shapes, outline, spear):
    g = {"a": ti[1], "b": ti[2], "c": ti[3]}
    gw = dict(g, w=wood[2], g=wood[1])
    arm = {"a": ti[1], "b": ti[3], "c": blue[3]}
    return {
        "titanium_bar": icon(shapes["bar"], {"a": ti[0], "b": ti[2], "c": ti[1], "W": ti[4]}),
        "titanium_torch": icon(TI_TORCH, {"a": ti[1], "b": ti[3], "c": ti[2], "B": blue[2], "g": blue[2], "G": blue[4],
                                          "W": (240, 252, 255)}, glow={"g": 0.6, "G": 1.0, "W": 1.0}),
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
        "piston_rod": rod_sheet(),
        "seap_beacon": outline(beacon(False), darken=3),
        "seap_beacon_lit": outline(beacon(True), darken=3),
        "ti_beam": beam_tile(),
        "ti_brace": outline(brace(), darken=3),
    }


def items():
    st = " Titanium set (all three): +30 tide and you take 5% less damage."
    return [
        dict(id="titanium_torch", name="Titanium Torch", type="light", light=4.0, place=True, light_col="bfe8ff",
             desc="A titanium lamp post with a cold, bright lab light: far brighter than a Glow Patch, and steady. "
                  "Place it on a surface or wall. Dig to pick back up."),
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
        dict(id="titanium_pickaxe", name="Titanium Pickaxe", type="tool", power=120, use_time=0.15, soft_bonus=1.3, tier=6,
             reach=10, damage=20, desc="A titanium pick, a tier above julium: mines anything that can be mined, "
                                       "fast. Right-click: dig walls."),
        dict(id="titanium_shovel", name="Titanium Shovel", type="tool", power=54, use_time=0.15, soft_bonus=4.8, tier=3, reach=8,
             damage=12, desc="A titanium-bladed shovel: tears through sand, silt and gravel. Right-click: dig walls."),
        dict(id="titanium_hammer", name="Titanium Hammer", type="tool", hammer=True, reach=10, cooldown=0.12,
             damage=14, power=12, soft_bonus=1.0, tier=1,
             desc="Reshapes blocks quickly from far away (full -> half -> the four slopes -> full)."),
        dict(id="excavator_drill", name="Excavator Drill", type="tool", power=98, use_time=0.07, soft_bonus=1.5, tier=6,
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
             cooldown=0.65, knockback=420,
             desc="A titanium fist on a resonant-crystal piston. Click: it punches out 10 blocks toward the cursor "
                  "and snaps back, striking everything in its way (110 damage, huge knockback). At most one punch "
                  "every 0.65 s."),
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
        dict(output="titanium_torch", count=5, inputs=[["titanium_bar", 1], ["biog", 1]], station=A),
        dict(output="titanium_brick", count=20, inputs=[["titanium_bar", 1], ["sediment_rock", 20]], station=F),
        dict(output="titanium_brick_wall", count=8, inputs=[["titanium_brick", 1]], station="coral_shelf"),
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
    "titanium_torch": "Crafted: 1 Titanium Bar + 1 Biog -> 5 at the Anvil.",
    "titanium_bar": "Dropped by S.E.A.P. (50).",
    "thermal_gear": "Dropped by S.E.A.P.",
    "sea_jetpack": "Dropped by S.E.A.P. (25%).",
    "seap_laser": "Dropped by S.E.A.P. (20%).",
}
