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
from pixelkit import ramp

fruit = ramp("primal_fruit_i", "#e0403a", dark=2, light=3)
stem = ramp("primal_stem_i", "#7a1e2a", dark=2, light=2)
vshell = ramp("verdant_shell_i", "#5e6a34", dark=3, light=3)
eld = ramp("eld_i", "#d8d2bc", dark=3, light=1)
leaf = ramp("sweet_leaf_i", "#6f9a32", dark=2, light=2)
jul = ramp("col_julium_i", "#e8a0d8", dark=2, light=2)
chain = ramp("col_chain_i", "#7a7468", dark=2, light=2)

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
.......aaaaa
......abbcbba
.....abcdcdcba
.....abcdccdba
.....abbccbba.
......abbbba..
....cc.aaaa...
...c.........
..cc.........
.c...........
c............
"""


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
        "shell_slam": icon(SHELL_SLAM, {"a": vshell[0], "b": vshell[2], "c": chain[2], "d": eld[3]}),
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
             desc="A crest of ancient shell set with a resonant crystal. While you dash, a holographic turtle shell "
                  "wraps round you and you take half damage."),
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
