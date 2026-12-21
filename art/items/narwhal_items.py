"""The Narwhal King's spoils (imported by items.py: run `py draw.py art/items/items.py`).

The Narwhal King (killing a crowned Royal Narwhal Calf summons it) drops 1 Giant Tusk and 12-16
Royal Sea Fur.

  giant_tusk         Material: the King's spiral ice tusk. Into the Icebreaker, the Royal Lance or
                     10 Dash Potions.
  royal_sea_fur      Material: thick white royal fur. Royal Sea Fur armour at the Loom.
  royal_helmet / royal_coat / royal_tail
                     Armour a step above Julium. Set `royal`: double damage while dashing
                     (Game.damage_mult with Game.dashing).
  icebreaker         Tidal (style icebreaker, icebreaker.gd): a spinning ice lance held out like a
                     drill (fast, mid damage); while used, every second it spends tide to fire an
                     icicle (icicle_shot.gd) that pierces 5. Giant Tusk + Icecaster.
  royal_lance        Melee (style lance, royal_lance.gd): thrust out, held in place 0.6 s, drawn
                     back. Held: +50% dash distance (`held_dash_range`, Game.stats). Giant Tusk +
                     3 Gold Bars at the Anvil.
  narwhal_crown      Head piece (10% drop, no defense): the King's gold crown; worn, it sits on your head
                     (item `hat`: player.gd draws `narwhal_crown_worn.png` at the frame's head anchor).
  baby_narwhal       Accessory (25% drop): ally `baby_narwhal` (ally.gd KINDS: charges through enemies).
  dash_potion        Consumable: buff `dashy` 5 min (dash recharge -20%, distance +25%, speed
                     +30%). Giant Tusk + 10 Green Juice -> 10 at the Blender.
"""
import math

from pixelkit import Canvas, ramp, shade

tusk = ramp("royal_tusk_i", "#bfe6f4", dark=2, light=2)
fur = ramp("royal_fur", "#e8eef4", dark=3, light=1)
gold = ramp("royal_gold_i", "#f0c040", dark=2, light=2)
dash = ramp("dash_potion", "#5cc8ff", dark=2, light=2)
bone = ramp("royal_bone", "#ece6d2", dark=2, light=1)
royal = ramp("royal_blue", "#2c4cb0", dark=2, light=2)
ice = ramp("ice_drill", "#7cc8f0", dark=3, light=3)


# ---------------------------------------------------------------- in-hand weapon frames
# Pre-drawn at every angle (like the bosses' limbs), so the weapons stay crisp pixel art in the
# world instead of rotated / vector-drawn shapes. Each frame is square with the grip at its centre.
ANGLES = 32


class _R:
    """Draws along +x from the origin, rotated by ang about the frame centre."""
    def __init__(self, cv, ang, c):
        self.cv, self.c = cv, c
        self.ca, self.sa = math.cos(ang), math.sin(ang)

    def m(self, x, y):
        return self.c + self.ca * x - self.sa * y, self.c + self.sa * x + self.ca * y

    def poly(self, pts, col, emit=None):
        if emit is None:
            self.cv.poly([self.m(x, y) for x, y in pts], col)
        else:
            self.cv.poly([self.m(x, y) for x, y in pts], col, emit=emit)

    def line(self, x0, y0, x1, y1, col, emit=None):
        a, b = self.m(x0, y0), self.m(x1, y1)
        if emit is None:
            self.cv.line(round(a[0]), round(a[1]), round(b[0]), round(b[1]), col)
        else:
            self.cv.line(round(a[0]), round(a[1]), round(b[0]), round(b[1]), col, emit=emit)

    def dot(self, x, y, col, emit=None):
        X, Y = self.m(x, y)
        if emit is None:
            self.cv.set(round(X), round(Y), col)
        else:
            self.cv.set(round(X), round(Y), col, emit=emit)


def _finish(cv, S):
    shade.light(cv, (-1, -1), hi=1, lo=1)
    out = shade.outline(cv, darken=3)
    if out.w != S:
        c = Canvas(S, S)
        c.paste(out, -(out.w - S) // 2, -(out.h - S) // 2)
        out = c
    return out


LANCE_L = 112                      # the lance's reach from the grip (px; = its `range`)
LANCE_S = 2 * (LANCE_L + 10)


def _lance(t, L):
    """The Royal Lance along +x: a gold pommel and blue-wrapped grip, a flared gold vamplate set
    with a sapphire, then the Narwhal King's spiral ice tusk tapering to a glinting point."""
    t.poly([(-12, -2.5), (-4, -2.5), (-4, 2.5), (-12, 2.5)], royal[2])            # the grip
    for x in range(-11, -4, 2):
        t.line(x, -2.5, x + 1, 2.5, royal[4])
    t.poly([(-16, -3), (-12, -3.5), (-12, 3.5), (-16, 3)], gold[3])                # the pommel
    t.poly([(-2, -3), (14, -9), (16, -9), (16, 9), (14, 9), (-2, 3)], gold[2])     # the vamplate
    t.poly([(-2, -3), (14, -9), (16, -9), (16, 0), (-2, 0)], gold[3])
    t.line(0, -3, 15, -8, gold[4])
    t.poly([(7, -2), (10, 0), (7, 2), (4, 0)], royal[3], emit=0.6)                 # the sapphire
    t.dot(6, -1, royal[4], emit=0.9)
    w0 = 5.0
    t.poly([(16, -w0), (L, 0), (16, w0)], tusk[2])                                 # the tusk
    t.poly([(16, -w0), (L, 0), (16, 0)], tusk[3])
    x = 18.0
    while x < L - 6:                                                               # spiral grooves
        w = w0 * (1 - (x - 16) / (L - 16))
        t.line(x, -w, x + 4, w, tusk[1])
        t.line(x + 1, -w, x + 5, w * 0.2, tusk[4])
        x += 7.0
    t.line(L - 18, -0.5, L, 0, tusk[4], emit=0.9)                                   # the glinting point
    t.dot(L, 0, (255, 255, 255), emit=1.0)


def lance_sheet():
    S = LANCE_S
    out = Canvas(S * ANGLES, S)
    for i in range(ANGLES):
        cv = Canvas(S, S)
        _lance(_R(cv, i / ANGLES * math.tau, S / 2), LANCE_L)
        out.paste(_finish(cv, S), i * S, 0)
    return out


DRILL_L = 46                       # the Icebreaker's drill length from the grip
DRILL_S = 2 * (DRILL_L + 8)
SPIN = 4


def _drill(t, L, ph):
    """The Icebreaker along +x: a tusk-bone grip with a gold collar, then a fat spiralling cone of
    blue ice with a glowing core; `ph` (0..1) turns the spiral (the spin)."""
    t.poly([(-10, -3), (0, -3), (0, 3), (-10, 3)], bone[2])
    t.line(-10, -3, 0, -3, bone[3])
    t.poly([(0, -6), (4, -7), (4, 7), (0, 6)], gold[2])                             # the collar
    t.line(0, -6, 4, -7, gold[4])
    w0 = 8.5
    t.poly([(4, -w0), (L, 0), (4, w0)], ice[2])                                     # the cone
    t.poly([(4, -w0), (L, 0), (4, -1)], ice[3])
    t.poly([(4, -w0 * 0.5), (L - 4, 0), (4, w0 * 0.25)], ice[5], emit=0.55)          # the glowing core
    k = 0
    x = 4.0 + ph * 8.0
    while x < L - 3:                                                                # flutes, turning with ph
        w = w0 * (1 - (x - 4) / (L - 4))
        t.line(x, -w, x + 5, w, ice[1])
        t.line(x + 1, -w, x + 5.5, w * 0.6, ice[6], emit=0.4)
        x += 8.0
        k += 1
    t.line(L - 10, 0, L + 1, 0, (255, 255, 255), emit=1.0)


def drill_sheet():
    S = DRILL_S
    out = Canvas(S * ANGLES, S * SPIN)
    for v in range(SPIN):
        for i in range(ANGLES):
            cv = Canvas(S, S)
            _drill(_R(cv, i / ANGLES * math.tau, S / 2), DRILL_L, v / SPIN)
            out.paste(_finish(cv, S), i * S, v * S)
    return out


SHARD_S = 40


def shard_sheet():
    """The Icebreaker's icicle bolt: a long faceted shard with a white core and a frost tail."""
    S = SHARD_S
    out = Canvas(S * ANGLES, S)
    for i in range(ANGLES):
        cv = Canvas(S, S)
        t = _R(cv, i / ANGLES * math.tau, S / 2)
        t.poly([(-16, 0), (-5, -4.5), (15, 0), (-5, 4.5)], ice[3])
        t.poly([(-16, 0), (-5, -4.5), (15, 0)], ice[5])
        t.line(-9, 0, 15, 0, (255, 255, 255), emit=1.0)
        t.line(-4, -2, 8, -1, ice[6], emit=0.6)
        t.dot(-18, -2, ice[4], emit=0.5)
        t.dot(-19, 2, ice[4], emit=0.5)
        out.paste(_finish(cv, S), i * S, 0)
    return out


GIANT_TUSK = """
...........W
..........Wb
.........ab.
........Wb..
.......ab...
......Wb....
.....ab.....
....Wb......
...ab.......
..bb........
.bb.........
bb..........
"""
ROYAL_FUR = """
..a.a..a.a..
.abbbbbbbba.
abbcbbcbbcba
abcbbcbbcbba
abbbbbbbbbba
abbcbggbcbba
.abbbggbbba.
.abbbbbbbba.
..aa.aa.aa..
"""
ICEBREAKER = """
...........W
.........aWb
........aWb.
.......aWba.
......aWba..
.....aWba...
....aWba....
...cWba.....
..cgca......
.cgc........
cgc.........
gc..........
"""
ROYAL_LANCE = """
...........W
..........Wb
.........Wb.
........Wb..
.......Wb...
......Wb....
.....Wb.....
..ggWb......
..gGgg......
...gcg......
..c..g......
.c..........
c...........
"""


NARWHAL_CROWN = """
.G...G...G..
.g..gGg..g..
.gg.ggg.gg..
.ggggggggg..
gggkgggkggg.
GGGGGGGGGGG.
aaaaaaaaaaa.
"""
BABY_NARWHAL = """
..............W
.............W.
............b..
....aaaaaa.b...
..aabbbbbbab...
.abbbbbbbbebb..
aabcbbbbbbbba..
a.acccccccca...
...aaaaaaaa....
"""


def crown_worn():
    """The crown as worn on the player's head (narwhal_crown_worn.png): 9 x 6, sitting on the hair."""
    cv = Canvas(9, 6)
    for x in range(1, 8):
        cv.set(x, 4, gold[2])
        cv.set(x, 5, gold[1])
    for x in (1, 4, 7):                                   # three points
        cv.set(x, 3, gold[3])
        cv.set(x, 2, gold[3] if x != 4 else gold[4], emit=0.3)
    cv.set(4, 1, gold[4], emit=0.6)
    cv.set(2, 3, gold[2])
    cv.set(6, 3, gold[2])
    cv.set(4, 4, (90, 200, 255), emit=0.9)                # the gem
    return shade.outline(cv, darken=3)


def tusk_stand():
    """The Giant Tusk placed (giant_tusk_placed.png, 2 x 5 tiles): standing point-up in a block of
    blue ice, its spiral grooves catching the light."""
    W, H = 18, 42
    cv = Canvas(W, H)
    cx = 9.0
    base = H - 7
    for y in range(2, base + 1):                          # the tusk: widest at the ice, a fine point on top
        k = (y - 2) / (base - 2)
        hw = 0.6 + 3.2 * k
        for x in range(int(cx - hw - 1), int(cx + hw + 2)):
            d = (x + 0.5 - cx) / max(hw, 0.6)
            if abs(d) > 1.0:
                continue
            groove = (y * 0.55 + d * 2.2) % 3.0 < 0.8      # the spiral
            lit = 3 if d < -0.25 else (2 if d < 0.4 else 1)
            c = tusk[max(0, lit - 1)] if groove else tusk[lit]
            if d < -0.55 and not groove:
                c = tusk[4]
            cv.set(x, y, c, emit=0.25 if lit >= 3 else None)
    cv.set(9, 1, tusk[4], emit=0.7)
    for y in range(base, H):                              # the ice block it is set in
        for x in range(2, W - 2):
            top = y == base
            c = ice[5] if top else (ice[3] if (x + y) % 5 else ice[4])
            if x == 2 or y == H - 1:
                c = ice[2]
            cv.set(x, y, c)
    for x in range(4, 14, 4):                             # cracks
        cv.set(x, H - 3, ice[1])
        cv.set(x + 1, H - 4, ice[1])
    return shade.outline(cv, darken=3)


def art(icon, shapes):
    f = {"a": fur[0], "b": fur[2], "c": fur[4], "g": gold[3]}
    armour = {"a": fur[1], "b": fur[3], "c": gold[3]}
    J = shapes["juice"]
    jar = {"c": shapes["wood"][1], "k": shapes["pearl"][2], "g": shapes["glass"][2]}
    return {
        "giant_tusk": icon(GIANT_TUSK, {"a": tusk[1], "b": tusk[3], "W": tusk[4]}, glow={"W": 0.6}),
        "royal_sea_fur": icon(ROYAL_FUR, f),
        "royal_helmet": icon(shapes["helm"], armour),
        "royal_coat": icon(shapes["mail"], armour),
        "royal_tail": icon(shapes["greaves"], armour),
        "icebreaker": icon(ICEBREAKER, {"a": tusk[1], "b": tusk[2], "W": tusk[4], "c": bone[1], "g": gold[2]},
                           glow={"W": 0.8, "b": 0.3}),
        "royal_lance": icon(ROYAL_LANCE, {"W": bone[3], "b": bone[1], "g": gold[2], "G": gold[4], "c": bone[0]},
                            glow={"G": 0.5}),
        "narwhal_crown": icon(NARWHAL_CROWN, {"g": gold[2], "G": gold[4], "a": gold[0], "k": (90, 200, 255)},
                              glow={"k": 0.9, "G": 0.3}),
        "narwhal_crown_worn": crown_worn(),
        "giant_tusk_placed": tusk_stand(),
        "baby_narwhal": icon(BABY_NARWHAL, {"a": fur[1], "b": fur[3], "c": fur[4], "e": (20, 26, 40), "W": tusk[4]},
                             glow={"W": 0.5}),
        "dash_potion": icon(J, dict(jar, R=dash[2], r=dash[1], W=dash[4]), glow={"W": 0.5}),
        "royal_lance_fx": lance_sheet(),
        "icebreaker_fx": drill_sheet(),
        "icebreaker_shard": shard_sheet(),
    }


def items():
    return [
        dict(id="giant_tusk", name="Giant Tusk", type="furniture", w=2, h=5, glow=True,
             sprite="assets/items/giant_tusk_placed.png", light_col="9fe0ff", light=0.6, light_at=[9, 6],
             desc="The Narwhal King's spiral tusk, longer than you are. Craft it into the Icebreaker (with an "
                  "Icecaster), the Royal Lance (with 3 Gold Bars) or 10 Dash Potions (with 10 Green Juice), "
                  "or place it (2 x 5) as a trophy standing in a block of ice."),
        dict(id="royal_sea_fur", name="Royal Sea Fur", type="material",
             desc="Thick, snow-white fur from the Narwhal King, warm even in the Arctic. Woven at the Loom into "
                  "Royal Sea Fur armour."),
        dict(id="royal_helmet", name="Royal Sea Fur Hood", type="armor", slot="head", defense=14, set="royal",
             desc="A white fur hood with a gold circlet. Full Royal Sea Fur set: you deal double damage while "
                  "dashing."),
        dict(id="royal_coat", name="Royal Sea Fur Coat", type="armor", slot="body", defense=19, set="royal",
             desc="A heavy white fur coat trimmed in gold. Full Royal Sea Fur set: you deal double damage while "
                  "dashing."),
        dict(id="royal_tail", name="Royal Sea Fur Tailwrap", type="armor", slot="legs", defense=13, set="royal",
             desc="White fur wrapped down the tail, gold-banded. Full Royal Sea Fur set: you deal double damage "
                  "while dashing."),
        dict(id="icebreaker", name="Icebreaker", type="weapon", style="icebreaker", damage=26, cooldown=0.12,
             knockback=20, tide_cost=2, shard_every=0.35, shard_damage=55, shard_pierce=5, shard_speed=300,
             shard_range=340, glow=True,
             desc="The Narwhal King's tusk bound to an Icecaster. Hold to drill with a big spinning ice lance: "
                  "fast, 26 damage to whatever it touches. While you hold it, it fires an icicle from its tip "
                  "about three times a second (2 tide each) that pierces 5 creatures (55 damage). Out of tide it "
                  "still drills."),
        dict(id="royal_lance", name="Royal Lance", type="weapon", style="lance", damage=85, range=112, hold=0.8,
             cooldown=0.1, knockback=180, held_dash_range=50,
             desc="A long jousting lance with the Narwhal King's tusk for a point and a gold guard. Click to "
                  "thrust: it stays out pointing that way for 0.8 s, striking everything that touches it (85 "
                  "damage, again every 0.4 s, 14 blocks long), then draws back. While you hold it, your dashes go "
                  "50% further."),
        dict(id="narwhal_crown", name="Narwhal King's Crown", type="armor", slot="head", defense=0,
             hat="res://assets/items/narwhal_crown_worn.png",
             desc="The Narwhal King's own gold crown with a blue gem, small enough for you. Wear it on your head "
                  "and everyone can see it. Just for looks: no defense."),
        dict(id="baby_narwhal", name="Baby Narwhal", type="accessory", slot="acc", ally="baby_narwhal",
             ally_damage=35,
             desc="One of the Narwhal King's calves, loyal to you now. It swims by your side and charges tusk-first "
                  "through enemies near you (35 damage)."),
        dict(id="dash_potion", name="Dash Potion", type="consumable", heal=0, buff="dashy", buff_time=300,
             desc="Dashing for 5 min: dashes recharge 20% sooner, go 25% further and 30% faster."),
    ]


def recipes():
    return [
        dict(output="royal_helmet", count=1, inputs=[["royal_sea_fur", 4]], station="loom"),
        dict(output="royal_coat", count=1, inputs=[["royal_sea_fur", 6]], station="loom"),
        dict(output="royal_tail", count=1, inputs=[["royal_sea_fur", 5]], station="loom"),
        dict(output="icebreaker", count=1, inputs=[["giant_tusk", 1], ["icecaster", 1]], station="anvil"),
        dict(output="royal_lance", count=1, inputs=[["giant_tusk", 1], ["gold_bar", 3]], station="anvil"),
        dict(output="dash_potion", count=10, inputs=[["giant_tusk", 1], ["green_juice", 10]], station="blender"),
    ]


SOURCES = {
    "narwhal_crown": "Dropped by the Narwhal King (boss): 10%.",
    "baby_narwhal": "Dropped by the Narwhal King (boss): 25%.",
    "giant_tusk": "Dropped by the Narwhal King (boss): always 1.",
    "royal_sea_fur": "Dropped by the Narwhal King (boss): 12-16.",
}
