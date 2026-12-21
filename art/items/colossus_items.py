"""The Reef Colossus's spoils (imported by items.py: run `py draw.py art/items/items.py`).

Primal Kelp (world.grow_primal, after the Dark Goliath) drops the Primal Kelp Fruit, which
summons the Reef Colossus in the Kelp Forest. It drops 14-18 Verdant Shell, 6-9 Eld Fragments and
50% Sweet Leaves.

  primal_kelp_fruit  summon "reef_colossus" (3 s, Kelp Forest only).
  verdant_shell      Material: Verdant armour (Anvil).
  eld_fragment       Material: pale shards of an ancient shell: Colossus's Helm, Shell Slam.
  verdant_helmet / verdant_plastron / verdant_tail
                     Armour; `absorb` 5 / 10 / 5 (% off every hit, Game.damage). Set `verdant`:
                     30% slower, the Turtle Guardian (turtle_guardian.gd) - and killing a turtle
                     while wearing it costs you 999 life.
  colossus_helm      Accessory: stat `dash_guard` 50 (half damage while dashing, dash_shell.gd).
                     5 Julium Bars + 3 Eld Fragments + 1 Resonant Crystal.
  sweet_leaves       Pet: sweet_leaves.gd (a baby turtle in a cap and glasses).
  shell_slam         Mace (style harpoon, heavy): quake_damage shockwave where it lands.
                     20 Chain + 8 Eld Fragments.
"""
import math

from pixelkit import Canvas, ramp, shade
from narwhal_items import _R, _finish

fruit = ramp("primal_fruit_i", "#e0403a", dark=2, light=3)
stem = ramp("primal_stem_i", "#7a1e2a", dark=2, light=2)
vshell = ramp("verdant_shell_i", "#5e6a34", dark=3, light=3)
eld = ramp("eld_i", "#d8d2bc", dark=3, light=1)
leaf = ramp("sweet_leaf_i", "#6f9a32", dark=2, light=2)
jul = ramp("col_julium_i", "#e8a0d8", dark=2, light=2)
chain = ramp("col_chain_i", "#7a7468", dark=2, light=2)
tg = ramp("turtle_green_i", "#3f9a48", dark=3, light=3, hue_shift=0.02)     # the turtle shields: bright shell green

PRIMAL_FRUIT = """
.....s......
....ss......
...sl.......
..aabba.....
.abcccba....
abcWccbba...
abcccccba...
abccccbba...
.abbbbba....
..aaaaa.....
"""
VERDANT_SHELL = """
...aaaaaa...
..abbcbbba..
.abcdccdcba.
abcdcbbcdcba
abccbbbbccba
abcdcbbcdcba
.abcdccdcba.
..abbbbbba..
...aaaaaa...
"""
ELD_FRAGMENT = """
......aa....
....aabba...
...abcccba..
..abcWccba..
..abccccb...
.abcbcca....
.abccba.....
..aba.......
"""
COLOSSUS_HELM = """
...aaaaaa...
..abbcbbba..
.abcbccbcba.
abcbbJJbbcba
abbbJWJJbbba
abbbbJJbbbba
abaaaaaaaaba
ab........ba
ab........ba
"""
SWEET_LEAVES = """
.....a......
....aba.....
...abcba....
..abcccba.a.
..abcWcbaaba
...abcbaabca
....aba.abba
.ss..a...aa.
..ss........
"""
SHELL_SLAM = """
.........e.e....
.......aaaaaaa..
......abbcdcbba.
.....eabcdWdcbae
......abcdddcba.
.....eabbcdcbbae
......abbbcbbba.
.......aaaaaaa..
......k..e.e....
.....k..........
....k...........
...k............
..k.............
.k..............
"""


ANGLES = 32
SLAM_S = 52                      # the Shell Slam's head: a whole turtle shell on the chain


def _slam(t):
    """A big turtle carapace seen from above, pointing +x (away from the chain): marginal rim
    scutes with bone spikes, costal + vertebral scutes, kelp tufts, a heavy shackle at the back."""
    # the rim: serrated marginal scutes
    rim = []
    for k in range(40):
        a = k / 40 * math.tau
        r = 1.0 + (0.08 if k % 2 else 0.0)
        rim.append((math.cos(a) * 19 * r + 2, math.sin(a) * 15 * r))
    t.poly(rim, vshell[1])
    body = [(math.cos(k / 32 * math.tau) * 16 + 2, math.sin(k / 32 * math.tau) * 12.5) for k in range(32)]
    t.poly(body, vshell[3])
    # costal scutes (two rows of four plates either side) + vertebral spine of five
    for side in (-1, 1):
        for i in range(4):
            x = -9 + i * 6.5
            t.poly([(x, side * 3.5), (x + 5.5, side * 3.5), (x + 5, side * 10), (x + 0.5, side * 10.5)], vshell[2])
            t.line(x, side * 3.5, x + 0.5, side * 10.5, vshell[0])
    for i in range(5):
        x = -11 + i * 6
        t.poly([(x, 0), (x + 1.5, -3), (x + 4.5, -3), (x + 6, 0), (x + 4.5, 3), (x + 1.5, 3)], vshell[4])
        t.line(x + 1.5, -3, x + 4.5, -3, eld[3])
    for k in range(12):                                  # bone spikes round the rim
        a = (k + 0.5) / 12 * math.tau
        bx, by = math.cos(a) * 18 + 2, math.sin(a) * 14
        t.poly([(bx - math.sin(a) * 1.6, by + math.cos(a) * 1.6), (bx + math.cos(a) * 4, by + math.sin(a) * 4),
                (bx + math.sin(a) * 1.6, by - math.cos(a) * 1.6)], eld[2])
    for (x, y) in ((6, -8), (-6, 9), (12, 5)):          # kelp tufts clinging on
        t.line(x, y, x + 2, y + 3, leaf[1])
        t.dot(x + 1, y + 1, leaf[3])
    t.poly([(-22, -3), (-16, -4), (-16, 4), (-22, 3)], chain[1])     # the shackle bolted to the shell
    t.poly([(-26, -2.5), (-22, -2.5), (-22, 2.5), (-26, 2.5)], chain[3])
    t.dot(-24, 0, chain[0])


def slam_sheet():
    S = SLAM_S
    out = Canvas(S * ANGLES, S)
    for i in range(ANGLES):
        cv = Canvas(S, S)
        _slam(_R(cv, i / ANGLES * math.tau, S / 2))
        out.paste(_finish(cv, S), i * S, 0)
    return out


LINK_S = 8


def link_sheet():
    """Mace chain links, 32 angles: row 0 a ring seen face-on, row 1 the next link edge-on."""
    S = LINK_S
    out = Canvas(S * ANGLES, S * 2)
    for i in range(ANGLES):
        for row in range(2):
            cv = Canvas(S, S)
            t = _R(cv, i / ANGLES * math.tau, S / 2)
            if row == 0:
                t.poly([(-3, -2), (3, -2), (3, 2), (-3, 2)], chain[3])
                t.poly([(-1.5, -0.7), (1.5, -0.7), (1.5, 0.7), (-1.5, 0.7)], (0, 0, 0, 0))
            else:
                t.poly([(-3, -1), (3, -1), (3, 1), (-3, 1)], chain[2])
            shade.light(cv, (-1, -1), hi=1, lo=1)
            o = shade.outline(cv, darken=2)
            if o.w != S:
                c = Canvas(S, S)
                c.paste(o, -(o.w - S) // 2, -(o.h - S) // 2)
                o = c
            out.paste(o, i * S, row * S)
    return out


WARD_S = 34


def ward_sheet():
    """Colossus's Helm: while you dash, eight shell plates lock round you in a ring (2 frames: the
    sheen runs round). Rigid scutes with bone-white rims and a faint green glow."""
    S = WARD_S
    out = Canvas(S * 2, S)
    for f in range(2):
        cv = Canvas(S, S)
        c = S / 2
        for k in range(8):
            a0 = (k + 0.08) / 8 * math.tau
            a1 = (k + 0.92) / 8 * math.tau
            pts = []
            for j in range(5):
                a = a0 + (a1 - a0) * j / 4
                pts.append((c + math.cos(a) * 15.5, c + math.sin(a) * 15.5))
            for j in range(5):
                a = a1 - (a1 - a0) * j / 4
                pts.append((c + math.cos(a) * 10.5, c + math.sin(a) * 10.5))
            lit = (k + f * 4) % 8 in (0, 1)
            cv.poly(pts, tg[4] if lit else tg[3], emit=0.35)
            am = (a0 + a1) / 2
            cv.line(round(c + math.cos(a0) * 15), round(c + math.sin(a0) * 15),
                    round(c + math.cos(a1) * 15), round(c + math.sin(a1) * 15), eld[3])
            cv.set(round(c + math.cos(am) * 13), round(c + math.sin(am) * 13), eld[4], emit=0.6)
        shade.light(cv, (-1, -1), hi=1, lo=1)
        o = shade.outline(cv, darken=3)
        if o.w != S:
            cc = Canvas(S, S)
            cc.paste(o, -(o.w - S) // 2, -(o.h - S) // 2)
            o = cc
        out.paste(o, f * S, 0)
    return out


SHIELD_S = 64


def _shield(t):
    """Verdant set shield along +x: a great domed turtle carapace seen side-on (bulging away from
    you), 52 px across - scutes, a serrated rim of marginals, bone studs."""
    top = []
    for i in range(27):
        u = -1 + 2 * i / 26
        top.append((math.cos(u * math.pi / 2) * 16 + 2, u * 26))
    for i in range(27):
        u = 1 - 2 * i / 26
        top.append((-math.cos(u * math.pi / 2) * 2 - 1 + (1 if i % 2 else 0), u * 26))
    t.poly(top, tg[1])
    inner = []
    for i in range(23):
        u = -1 + 2 * i / 22
        inner.append((math.cos(u * math.pi / 2) * 13.5 + 2, u * 23))
    for i in range(23):
        u = 1 - 2 * i / 22
        inner.append((1, u * 23))
    t.poly(inner, tg[3])
    for k in range(-2, 3):                               # scute seams + plates
        y = k * 9
        h = math.cos(y / 26 * math.pi / 2)
        t.poly([(2, y - 3.5), (2 + h * 11.5, y - 3), (2 + h * 11.5, y + 3), (2, y + 3.5)], tg[2] if k % 2 else tg[4])
        t.line(2, y + 4.5, 1 + h * 13.5, y + 4.5, tg[0])
        t.dot(2 + h * 13.5, y, eld[3])
        t.dot(2 + h * 14, y, eld[4], emit=0.4)
    for k in range(-5, 6):                               # rim marginals
        y = k * 4.6
        t.poly([(-1, y - 2), (1.5, y - 1.5), (1.5, y + 1.5), (-1, y + 2)], tg[0])


def shield_sheet():
    S = SHIELD_S
    out = Canvas(S * ANGLES, S)
    for i in range(ANGLES):
        cv = Canvas(S, S)
        _shield(_R(cv, i / ANGLES * math.tau, S / 2))
        out.paste(_finish(cv, S), i * S, 0)
    return out


def guardian_sheet():
    """The little Turtle Guardian (Verdant set), facing right, 2 frames (flippers up / down)."""
    out = Canvas(32, 14)
    for f in range(2):
        cv = Canvas(16, 14)
        cv.ellipse(8, 7, 5, 3.5, vshell[3])
        cv.ellipse(8, 6, 3, 2, vshell[4])
        cv.line(5, 6, 11, 6, vshell[2])
        cv.ellipse(14, 7, 1.6, 1.4, leaf[2])
        cv.set(15, 6, (20, 30, 20))
        fy = -2 if f == 0 else 2
        cv.line(10, 9, 12, 10 + fy, leaf[2])
        cv.line(5, 9, 3, 10 - fy, leaf[2])
        cv.line(3, 7, 1, 8, leaf[1])
        shade.light(cv, (-1, -1), hi=1, lo=1)
        o = shade.outline(cv, darken=3)
        if o.w != 16:
            cc = Canvas(16, 14)
            cc.paste(o, -1, -1)
            o = cc
        out.paste(o, f * 16, 0)
    return out


def art(icon, shapes):
    vs = {"a": vshell[0], "b": vshell[2], "c": vshell[4], "d": vshell[1]}
    armour = {"a": vshell[1], "b": vshell[3], "c": eld[2]}
    return {
        "primal_kelp_fruit": icon(PRIMAL_FRUIT, {"a": fruit[0], "b": fruit[2], "c": fruit[3], "W": fruit[5], "s": stem[2],
                                                 "l": leaf[2]}, glow={"W": 1.0, "c": 0.4}),
        "verdant_shell": icon(VERDANT_SHELL, vs),
        "eld_fragment": icon(ELD_FRAGMENT, {"a": eld[0], "b": eld[1], "c": eld[3], "W": eld[4]}),
        "verdant_helmet": icon(shapes["helm"], armour),
        "verdant_plastron": icon(shapes["mail"], armour),
        "verdant_tail": icon(shapes["greaves"], armour),
        "colossus_helm": icon(COLOSSUS_HELM, {"a": vshell[0], "b": vshell[3], "c": eld[3], "J": jul[2], "W": jul[4]},
                              glow={"W": 1.0, "J": 0.5}),
        "sweet_leaves": icon(SWEET_LEAVES, {"a": leaf[0], "b": leaf[2], "c": leaf[3], "W": leaf[4], "s": stem[1]}),
        "shell_slam": icon(SHELL_SLAM, {"a": vshell[0], "b": vshell[2], "c": vshell[3], "d": vshell[4], "W": eld[4],
                                         "e": eld[2], "k": chain[2]}),
        "shell_slam_fx": slam_sheet(),
        "mace_chain": link_sheet(),
        "turtle_ward": ward_sheet(),
        "turtle_shield": shield_sheet(),
        "turtle_guardian": guardian_sheet(),
    }


def items():
    return [
        dict(id="primal_kelp_fruit", name="Primal Kelp Fruit", type="material", glow=True, summon="reef_colossus",
             summon_time=3.0,
             desc="A heavy red fruit from a Primal Kelp, warm and pulsing like a heartbeat. Hold it up (keep the "
                  "use button held for 3 seconds) in the Kelp Forest and something ancient rises from the reef."),
        dict(id="verdant_shell", name="Verdant Shell", type="material",
             desc="A scute from the Reef Colossus's shell, still green with growth. Forged at the Anvil into "
                  "Verdant armour."),
        dict(id="eld_fragment", name="Eld Fragment", type="material",
             desc="A pale shard of the Reef Colossus's ancient shell, older than the reef. Goes into the Colossus's "
                  "Helm and the Shell Slam."),
        dict(id="verdant_helmet", name="Verdant Helm", type="armor", slot="head", defense=16, absorb=5, set="verdant",
             desc="A helm of living turtle shell. Absorbs 5% of every hit. Full Verdant set: you are 30% slower, but "
                  "a Turtle Guardian hovers over you - when you're hit it becomes a shell shield toward the blow for "
                  "3 s (once every 5 s). Never harm a turtle while wearing it."),
        dict(id="verdant_plastron", name="Verdant Plastron", type="armor", slot="body", defense=22, absorb=10,
             set="verdant",
             desc="A plastron of living turtle shell. Absorbs 10% of every hit. Full Verdant set: 30% slower, Turtle "
                  "Guardian and its shield. Never harm a turtle while wearing it."),
        dict(id="verdant_tail", name="Verdant Tailplate", type="armor", slot="legs", defense=15, absorb=5,
             set="verdant",
             desc="Tail plates of living turtle shell. Absorbs 5% of every hit. Full Verdant set: 30% slower, Turtle "
                  "Guardian and its shield. Never harm a turtle while wearing it."),
        dict(id="colossus_helm", name="Colossus's Helm", type="accessory", slot="acc", dash_guard=50, glow=True,
             desc="A crest of ancient shell set with a resonant crystal. While you dash, green shell plates lock "
                  "round you and you take half damage."),
        dict(id="sweet_leaves", name="Sweet Leaves", type="accessory", slot="acc", pet="sweet_leaves",
             desc="A bundle of sweet kelp leaves. Wear it in the pet slot and a little red sea turtle in a cap and "
                  "glasses follows you everywhere, sitting beside you when you stop."),
        dict(id="shell_slam", name="Shell Slam", type="weapon", style="harpoon", damage=200, range=96, throw_speed=230,
             out_time=1.3, reel_time=0.6, cooldown=1.0, knockback=260, quake_damage=120, quake_radius=60,
             desc="A chunk of the Colossus's shell on a heavy chain. Hurl it: it arcs and sinks, crushing the first "
                  "thing it hits (200 damage, huge knockback). Every hit - the ground or a creature - sends out a "
                  "shockwave (120 damage to everything near); on the ground it stays put for 1 s, then it is drawn back, hitting everything it passes. Slow but brutal."),
    ]


def recipes():
    A = "anvil"
    return [
        dict(output="verdant_helmet", count=1, inputs=[["verdant_shell", 4]], station=A),
        dict(output="verdant_plastron", count=1, inputs=[["verdant_shell", 7]], station=A),
        dict(output="verdant_tail", count=1, inputs=[["verdant_shell", 5]], station=A),
        dict(output="colossus_helm", count=1, inputs=[["julium_bar", 5], ["eld_fragment", 3], ["resonant_crystal", 1]],
             station=A),
        dict(output="shell_slam", count=1, inputs=[["chain", 20], ["eld_fragment", 8]], station=A),
    ]


SOURCES = {
    "primal_kelp_fruit": "Primal Kelp: a huge dark-red kelp that grows on the Kelp Forest seabed every 5-10 min once "
                         "the Dark Goliath is beaten. Break it for its one fruit.",
    "verdant_shell": "Dropped by the Reef Colossus (boss): 14-18.",
    "eld_fragment": "Dropped by the Reef Colossus (boss): 6-9.",
    "sweet_leaves": "Dropped by the Reef Colossus (boss): 1 in 2.",
}
