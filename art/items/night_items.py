"""Day / night items (imported by items.py, which owns the item manifest: run
`py draw.py art/items/items.py`).

  sundial           Monument (2 x 4): every new character starts with one. A grand stone column:
                    a silver crescent moon on its crest, a 12-position dial in the middle (24-hour:
                    noon straight up, midnight straight down; its hand is drawn by sundial.gd from
                    the `sundial_hand` sheet) and a gold sun on the plinth. Within 10 tiles the
                    HUD shows the time; at noon (12-1 PM) the sun pulses and glows.
  dragon_kelp       Mount: dropped by the leafy seadragon (30%). Calls a seadragon to ride; it can
                    hold still in the water without sinking.
  antifreeze        Material: icefish drop 2-3.
  anti_icing_juice  Consumable: 10 antifreeze + green juice. Immune to the Arctic's cold for 8 min.
  spiky_mace        Weapon (harpoon style): a dark-brown spiked ball on a chain. Thrown slower and
                    shorter than the harpoon; after 2 s it draws back to you over 1 s. 20 damage.
                    Urchins drop it (4%).
World art: sundial_frame (the placed column, 18 x 34 with its outline), sundial_hand (12 frames,
one per dial position), sundial_sun / sundial_moon (additive glow overlays), dragon_kelp_ride is
the mount sheet in assets/creatures/ (art/creatures/night.py)."""
import math

from pixelkit import Canvas, ramp, shade

stone = ramp("dial_stone", "#8a8fa6", dark=3, light=2)
gold = ramp("dial_gold", "#d8a83a", dark=2, light=2, hue_shift=0.02)
enamel = ramp("dial_enamel", "#243a78", dark=2, light=2)
moon = ramp("dial_moon", "#c8d8f0", dark=2, light=2)
sunr = ramp("dial_sun", "#ffc83a", dark=2, light=2)
kelp = ramp("dragon_kelp", "#8aa63a", dark=2, light=2, hue_shift=0.03)
anti = ramp("antifreeze", "#46d8e8", dark=2, light=2)
icej = ramp("anti_icing", "#8ae8ff", dark=2, light=2)
glassr = ramp("night_glass", "#a8c8d8", dark=2, light=2)
wood = ramp("night_cork", "#8a5a34", dark=2, light=1)
mace = ramp("spiky_mace", "#5a3a22", dark=2, light=2)
chainr = ramp("mace_chain", "#7a7068", dark=2, light=2)

DIAL_C = (8.5, 16.5)            # dial centre in the frame sprite (px)
DIAL_R = 6.8

SUNDIAL_ICON = """
....mm......
...m........
...m...mm...
....mm.mm...
...aaaaaa...
..abbbbbba..
..abkbbbba..
..abbkbbba..
..abbbkbba..
...abbbba...
....gYYg....
...gYWWYg...
....gYYg....
..ssssssss..
.ssSSSSSSss.
"""
DRAGON_KELP = """
......gG....
.....gGg....
..l..gG..l..
.lLl.gG.lLl.
..lLlgGlLl..
...lLgGLl...
....lgGl....
..l.gGg.l...
.lLlgG.lLl..
..lLgGlLl...
....gGl.....
....gG......
...ggGg.....
"""
ANTIFREEZE = """
....cc....
...gkkg...
...g..g...
..gAAAAg..
.gAAWAAAg.
.gAWAAAag.
.gAAAAAag.
.gAAAaaag.
..gaaaag..
...gggg...
"""
JUICE = """
....cc......
....kk......
...gkkg.....
..g....g....
.g..*...g...
.gRRRRRRg...
.gRWR*RRg...
.gRRRRRrg...
.grRRRrrg...
..grrrrg....
...gggg.....
"""
SPIKY_MACE = """
...........k.
..........k..
.........k...
........k....
.......k.....
...s..k......
..s.bbbs.....
.s.bBBBb.....
..bBWBBbs....
.sbBBBBb.....
..bbBBbb.s...
.s.bbbb......
....s..s.....
"""


def _icon(icon, art, key, glow=None):
    return icon(art, key, glow)


def icons(icon):
    return {
        "sundial": icon(SUNDIAL_ICON, {"m": moon[2], "a": gold[1], "b": enamel[1], "k": gold[3], "g": sunr[1],
                                       "Y": sunr[3], "W": sunr[4], "s": stone[1], "S": stone[3]},
                        glow={"Y": 0.5, "W": 0.8, "m": 0.3}),
        "dragon_kelp": icon(DRAGON_KELP, {"g": kelp[1], "G": kelp[3], "l": kelp[2], "L": kelp[4]}),
        "antifreeze": icon(ANTIFREEZE, {"c": wood[1], "k": glassr[2], "g": glassr[1], "A": anti[2], "a": anti[1], "W": anti[4]},
                           glow={"A": 0.3, "W": 0.6}),
        "anti_icing_juice": icon(JUICE, {"c": wood[1], "k": glassr[2], "g": glassr[2], "R": icej[2], "r": icej[1],
                                         "W": icej[4], "*": (255, 255, 255)},
                                 glow={"R": 0.4, "W": 0.8, "*": 1.0}),
        "spiky_mace": icon(SPIKY_MACE, {"k": chainr[2], "b": mace[1], "B": mace[2], "W": mace[4], "s": mace[3]}),
    }


def _px(cv, x, y, c, emit=None):
    cv.set(int(x), int(y), c, emit)


def sundial_frame():
    """The placed Sundial (2 x 4 tiles): 18 x 34 with its 1 px outline. Crest with a silver crescent
    moon, a gold-ringed blue enamel dial with 12 marks (the noon mark at the top is gold), stone
    shoulders with gold bands, a gold sun on the plinth and a stepped base."""
    cv = Canvas(18, 34)
    cx = DIAL_C[0]
    # column body behind the dial and the sun
    cv.rect(3, 8, 14, 29, stone[2])
    cv.rect(3, 8, 4, 29, stone[1])
    cv.rect(13, 8, 14, 29, stone[3])
    # crest: an arched cap with the moon
    cv.ellipse(cx, 6.5, 6.0, 5.5, stone[2])
    cv.ellipse(cx - 0.5, 6.0, 4.6, 4.2, enamel[0])
    cv.ellipse(cx - 1.0, 6.2, 3.3, 3.3, moon[3])                 # the crescent: a disc ...
    cv.ellipse(cx + 1.0, 5.4, 3.0, 3.0, enamel[0])               # ... with a big bite out of it
    _px(cv, cx - 4, 6, moon[2])
    _px(cv, cx - 3, 8, moon[2])
    for (sx, sy) in ((cx + 3, 8), (cx + 3, 3), (cx + 1, 6)):     # little stars in the bite
        _px(cv, sx, sy, moon[4])
    cv.rect(2, 10, 15, 10, gold[2])                              # gold band under the crest
    # the dial
    cv.ellipse(DIAL_C[0], DIAL_C[1], DIAL_R + 1.0, DIAL_R + 1.0, gold[1])
    cv.ellipse(DIAL_C[0], DIAL_C[1], DIAL_R + 0.2, DIAL_R + 0.2, gold[3])
    cv.ellipse(DIAL_C[0], DIAL_C[1], DIAL_R - 0.8, DIAL_R - 0.8, enamel[2])
    cv.ellipse(DIAL_C[0] - 1.0, DIAL_C[1] - 1.0, DIAL_R - 3.0, DIAL_R - 3.0, enamel[3])
    for i in range(12):                                          # 12 marks, one every 2 hours
        a = i / 12 * math.tau
        x = DIAL_C[0] + math.sin(a) * (DIAL_R - 1.6)
        y = DIAL_C[1] - math.cos(a) * (DIAL_R - 1.6)
        _px(cv, round(x), round(y), gold[4] if i == 0 else (moon[3] if i == 6 else enamel[4]))
    # shoulders + band under the dial
    cv.rect(1, 24, 16, 24, gold[2])
    cv.rect(2, 25, 15, 25, gold[0])
    # the sun on the plinth
    sx, sy = cx, 27.5
    for k in range(8):
        a = k / 8 * math.tau
        _px(cv, round(sx + math.cos(a) * 3.2), round(sy + math.sin(a) * 2.6), sunr[2])
    cv.ellipse(sx, sy, 1.9, 1.6, sunr[3])
    _px(cv, round(sx) - 1, round(sy) - 1, sunr[4])
    # stepped base
    cv.rect(2, 30, 15, 30, stone[3])
    cv.rect(1, 31, 16, 31, stone[2])
    cv.rect(1, 32, 16, 32, stone[1])
    k = getattr(cv, "k", 1)                                       # keep x 1..16, y 1..32: the outline adds the rest
    inner = Canvas(16, 32)
    inner.px = cv.px[k:33 * k, k:17 * k].copy()
    inner.emit = cv.emit[k:33 * k, k:17 * k].copy()
    cv = inner
    return shade.outline(cv, darken=3)


def sundial_hand():
    """12 frames (one per dial position, frame i = hour 2i): the gnomon-hand from the dial centre,
    gold, its tip a bright point; a gold boss over the pivot. Frame 6 (noon) points straight up,
    frame 0 (midnight) straight down."""
    frames = []
    for i in range(12):
        cv = Canvas(18, 34)
        a = (2 * i - 12) / 24 * math.tau                        # clockwise from straight up (noon)
        dx, dy = math.sin(a), -math.cos(a)
        L = DIAL_R - 1.3
        for s in range(0, int(L * 4) + 1):
            t = s / 4
            x = DIAL_C[0] + dx * t
            y = DIAL_C[1] + dy * t
            _px(cv, round(x), round(y), gold[3] if t < L - 1.2 else gold[4])
        tx, ty = round(DIAL_C[0] + dx * L), round(DIAL_C[1] + dy * L)
        _px(cv, tx, ty, (255, 250, 220), 0.8)
        _px(cv, round(DIAL_C[0] - dx * 2), round(DIAL_C[1] - dy * 2), gold[1])   # short counterweight
        _px(cv, round(DIAL_C[0]), round(DIAL_C[1]), gold[2])
        frames.append(cv)
    out = Canvas(18 * 12, 34)
    for i, f in enumerate(frames):
        out.paste(f, i * 18, 0)
    return out


def sundial_glow(which):
    """Additive glow overlay for the moon (crest) or the sun (plinth), same frame as sundial_frame."""
    cv = Canvas(18, 34)
    if which == "moon":
        c, cy, r = (150, 190, 255), 6.0, 4.6
    else:
        c, cy, r = (255, 210, 90), 27.5, 4.4
    for y in range(34):
        for x in range(18):
            d = math.hypot(x - DIAL_C[0], (y - cy) * 1.1)
            if d < r:
                a = 1.0 - d / r
                cv.set(x, y, (c[0], c[1], c[2], int(255 * min(1.0, a * 1.4))))
    return cv


def items():
    return [
        dict(id="sundial", name="Sundial", type="furniture", w=2, h=4, monument=True, sundial=True,
             sprite="assets/items/sundial_frame.png",
             desc="A grand monument (2 wide, 4 tall) that every new character starts with. A silver moon on its "
                  "crest, a gold sun on its plinth and a 24-hour dial between them: noon straight up, midnight "
                  "straight down, its hand moving round 12 marks (one every 2 hours). Stay within 10 tiles and "
                  "you can read the time. At noon (12-1 PM) its sun pulses and glows."),
        dict(id="dragon_kelp", name="Dragon Kelp", type="mount", mount="leafy_seadragon",
             ride_tex="assets/creatures/leafy_seadragon_ride.png", ride_frames=6, speed=140, hover=True,
             desc="A leafy frond a seadragon left behind. Calls a leafy seadragon to ride: slower than a dolphin, "
                  "but it can hold perfectly still in the water without sinking. Put it in the mount slot and press R."),
        dict(id="antifreeze", name="Antifreeze", type="material", glow=True,
             desc="Clear, ice-blue fluid from an icefish's blood. Icefish drop 2-3."),
        dict(id="anti_icing_juice", name="Anti-Icing Juice", type="consumable", heal=0, buff="anti_icing",
             buff_time=480, glow=True,
             desc="Fish juice cut with antifreeze. Anti-Icing for 8 min: the Arctic's cold can't slow you."),
        dict(id="spiky_mace", name="Spiky Mace", type="weapon", style="harpoon", damage=20, range=64,
             throw_speed=190, out_time=2.0, reel_time=1.0, cooldown=1.2, knockback=60,
             desc="A dark-brown ball of urchin spines on a chain. Thrown toward the cursor (8 tiles), it arcs and "
                  "sinks like a real mace, strikes the first thing it meets and stays out; landing on the ground "
                  "pins it for 1 s. Then it draws back to you, hitting everything it passes, and you can throw it again "
                  "1.2 s after the catch. "
                  "20 damage."),
    ]


def recipes():
    return [
        dict(output="anti_icing_juice", count=1, inputs=[["antifreeze", 10], ["green_juice", 1]], station="blender"),
    ]


SOURCES = {
    "sundial": "Starting gear: every new character has one.",
    "dragon_kelp": "Dropped by the leafy seadragon (30%).",
    "antifreeze": "Dropped by icefish (2-3).",
    "spiky_mace": "Dropped by sea urchins (4%).",
}


def art(icon):
    """name -> canvas, exported as assets/items/<name>.png."""
    out = icons(icon)
    out["sundial_frame"] = sundial_frame()
    out["sundial_hand"] = sundial_hand()
    out["sundial_sun"] = sundial_glow("sun")
    out["sundial_moon"] = sundial_glow("moon")
    return out
