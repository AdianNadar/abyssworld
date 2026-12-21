"""The Voltwing's spoils (imported by items.py, which owns the item manifest: run
`py draw.py art/items/items.py`).

The Voltwing always drops 1 Ocean's Bolt, plus exactly one of Ray Wings / Ray Sweeper / Voltray
Saddle (1/3 each: creature `drop_one`, world.voltwing_defeated), plus the Ocean's Boltshot 50% on top
(`chance_drops`).

  oceans_bolt   Material: a captured bolt of living ocean lightning (later: powers a beacon).
  ray_wings     Accessory: stat `hover` (you hold still instead of sinking; player.gd) and +50% speed.
  ray_sweeper   Melee (style sword, 8 blocks, fast, low damage). Every creature a swing hits sends a
                ray (ray_sweep.gd) gathering ray_from blocks before it, then sweeping through to ray_past
                past it, along the swing: ray_damage to each creature it crosses.
  boltrain      Ocean's Boltshot (id/style still boltrain, boltrain.gd): hold to strike the aimed spot
                once a second. 50% Voltwing drop.
  ray_mount     Mount (Ray Saddle): rides the manta ray sheet; fast, quick to accelerate
                (`accel`), and sinks quickly when you let go (`sink`)."""
from pixelkit import Canvas, ramp

volt = ramp("volt_cyan", "#5ce0ff", dark=2, light=3)
ray = ramp("volt_ray", "#22304e", dark=2, light=2)
steel = ramp("sweeper_steel", "#8aa4c0", dark=2, light=2)

OCEANS_BOLT = """
......aWa...
.....abWa...
....abWa....
...abWba....
..abWWWWa...
...aabWa....
....abWa....
...abWa.....
...aWa......
..aWa.......
..aa........
"""
RAY_WINGS = """
a..........a
ba........ab
cba......abc
bcba.aa.abcb
.bcbabbabcb.
..bbbeebbb..
...bbbbbb...
....abba....
.....aa.....
"""
RAY_SWEEPER = """
...........eW
..........eWe
.........eWe.
........eWe..
.......eWe...
......eWe....
..a..eWe.....
..bacWe......
...bca.......
...abcb......
..sa.bcb.....
.s....b......
s............
"""
BOLTRAIN = """
.......aa....
......abWa...
.....abWa....
....abWWWa...
.....aWba....
.ttttaWattt..
.tpppaapppt..
.tpWpppppWt..
.tppppcppppt.
.tpppcccpppt.
.tppppcppppt.
.ttttttttttt.
"""
RAY_SADDLE = """
..aaaaaaaa..
.abbbbbbbba.
abbcccccbbba
abcceeeeccba
.abccccccba.
..aabbbbaa..
....a..a....
...rr..rr...
"""


def art(icon, outline):
    v = {"a": volt[1], "b": volt[2], "W": (250, 255, 255)}
    return {
        "oceans_bolt": icon(OCEANS_BOLT, v, glow={"W": 1.0, "b": 0.6}),
        "ray_wings": icon(RAY_WINGS, {"a": ray[0], "b": ray[2], "c": volt[2], "e": volt[3]}, glow={"c": 0.6, "e": 1.0}),
        "ray_sweeper": icon(RAY_SWEEPER, {"e": volt[2], "W": (240, 255, 255), "a": steel[0], "b": steel[2], "c": steel[3],
                                          "s": ray[1]}, glow={"W": 0.8, "e": 0.5}),
        "boltrain": icon(BOLTRAIN, {"a": volt[1], "b": volt[2], "W": (250, 255, 255), "t": ray[0], "p": ray[2],
                                    "c": volt[3]}, glow={"W": 1.0, "b": 0.6, "c": 0.7}),
        "ray_mount": icon(RAY_SADDLE, {"a": ray[0], "b": ray[2], "c": ray[3], "e": volt[3], "r": steel[1]},
                          glow={"e": 0.8}),
    }


def items():
    return [
        dict(id="oceans_bolt", name="Ocean's Bolt", type="material", glow=True,
             desc="A bolt of living ocean lightning torn from the Voltwing, still crackling in your hand. It feels "
                  "strong enough to bring something long dead back to power."),
        dict(id="ray_wings", name="Ray Wings", type="accessory", slot="acc", speed=50, hover=1,
             desc="A pair of the Voltwing's wings, light as water. You hold still instead of sinking, and swim 50% "
                  "faster."),
        dict(id="ray_sweeper", name="Ray Sweeper", type="weapon", style="sword", damage=22, range=64, cooldown=0.22,
             knockback=35, ray_damage=60, ray_from=10, ray_past=7, held="assets/items/ray_sweeper_held.png",
             desc="A great crackling blade (8 blocks) that swings fast but hits lightly. Every creature it strikes "
                  "calls a manta of living voltage: it gathers 10 blocks back along your swing, then a split second "
                  "later sweeps straight through the creature and 7 blocks past it, hitting hard: 60 damage to "
                  "everything in its path. Best on foes that hold still. 22 damage."),
        dict(id="ray_mount", name="Ray Saddle", type="mount", mount="manta_ray", speed=240, accel=3.0, sink=45,
             desc="A saddle that calls a ray to ride: fast, quick to get going, but it sinks fast as soon as you stop "
                  "swimming. Put it in the mount slot and press R."),
        dict(id="boltrain", name="Ocean's Boltshot", type="weapon", style="boltrain", damage=120, cooldown=1.0,
             range=320, radius=12, knockback=30, glow=True,
             desc="A crackling shard of the Voltwing's storm. Hold to call a lightning bolt down onto the exact spot "
                  "you aim at, once a second (up to 40 blocks away): 120 damage to anything right there. Aim true."),
    ]


def recipes():
    return []


SOURCES = {
    "oceans_bolt": "Dropped by the Voltwing (boss): always 1.",
    "boltrain": "Dropped by the Voltwing (boss): 50%, on top of its other spoils.",
    "ray_wings": "Dropped by the Voltwing (boss): one of Ray Wings, Ray Sweeper or Ray Saddle (1/3 each).",
    "ray_sweeper": "Dropped by the Voltwing (boss): one of Ray Wings, Ray Sweeper or Ray Saddle (1/3 each).",
    "ray_mount": "Dropped by the Voltwing (boss): one of Ray Wings, Ray Sweeper or Ray Saddle (1/3 each).",
}
