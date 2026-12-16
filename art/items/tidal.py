"""Tidal Charge items and HUD art (imported by items.py, which owns the item manifest: run
`py draw.py art/items/items.py`).

  shining_pearl  Material: Shining Pearls fall through the water at night (world.gd
                 `_tick_pearls`, shining_pearl.gd). On the ground they hover as a pulsing glow,
                 not an item; a hit knocks this item loose. Gone when night ends.
  tidal_charm    Consumable: 5 shining pearls (by hand). A blue pearl with a white swirl.
                 Using it raises max Tidal Charge by 5 for good (5 -> 50). Not food: seasickness
                 doesn't stop it.
HUD: tide_0 .. tide_5 (assets/ui/), one 13x13 orb (11 px + outline) per 5 points of Tidal Charge, from white
(empty) through four shades to deep blue (full), each with a swirl. Drawn under the hearts."""
import math

from pixelkit import Canvas, shade

EMPTY = [(138, 150, 172), (184, 194, 210), (220, 228, 238), (250, 252, 255)]   # dark .. light
FULL = [(18, 52, 140), (34, 104, 222), (78, 166, 255), (190, 232, 255)]
SWIRL_EMPTY = (128, 142, 168)
SWIRL_FULL = (236, 250, 255)


def _mix(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


ORB = """
...#####...
.#########.
.#########.
###########
###########
###########
###########
###########
.#########.
.#########.
...#####...
"""
SWIRL = """
.sss.
s...s
s.s.s
.s..s
..ss.
"""


def swirl_orb(body, swirl, shine=(255, 255, 255), swirl_emit=None):
    """An 11 px orb lit from the top-left (body = 4 colours dark -> light) with a 5 px spiral
    in the middle and a shine pixel."""
    rows = ORB.strip("\n").split("\n")
    cv = Canvas(11, 11)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != "#":
                continue
            dx, dy = x - 5, y - 5
            lit = -(dx * 0.6 + dy * 0.8) / 5.0
            i = 3 if lit > 0.62 else 2 if lit > 0.05 else 1 if lit > -0.55 else 0
            cv.set(x, y, body[i])
    for y, row in enumerate(SWIRL.strip("\n").split("\n")):
        for x, ch in enumerate(row):
            if ch == "s":
                cv.set(x + 3, y + 3, swirl, swirl_emit)
    cv.set(2, 3, shine)
    cv.set(3, 2, shine)
    return cv


def tide_orb(k):
    """HUD orb for a 5-point slot holding k points (0 = white / empty .. 5 = deep blue)."""
    t = k / 5.0
    body = [_mix(EMPTY[i], FULL[i], t) for i in range(4)]
    swirl = _mix(SWIRL_EMPTY, SWIRL_FULL, t)
    return shade.outline(swirl_orb(body, swirl), darken=3)


SHINING_PEARL = """
.......*....
......*W*...
...aaaa*....
..aWWbbba...
.aWWbbbbca..
.abbbbbcca..
.abbbbccda..
.acbbccdda..
..acccdda...
...aaaa.....
"""


def icons(icon):
    pearl = icon(SHINING_PEARL, {"a": (150, 132, 186), "W": (255, 255, 255), "b": (250, 238, 250),
                                 "c": (198, 226, 246), "d": (170, 170, 222), "*": (255, 250, 210)},
                 glow={"W": 0.8, "b": 0.5, "*": 1.0})
    charm = swirl_orb(FULL, SWIRL_FULL, swirl_emit=0.6)
    charm = shade.outline(charm, darken=3)        # (no Scale2x: it closes the spiral into a ring)
    return {"shining_pearl": pearl, "tidal_charm": charm}


def items():
    return [
        dict(id="shining_pearl", name="Shining Pearl", type="material", glow=True,
             desc="A pearl that fell through the water at night, still faintly shining. Five make a Tidal Charm."),
        dict(id="tidal_charm", name="Tidal Charm", type="consumable", heal=0, tide_max=5,
             desc="A blue pearl with the tide swirling inside. Use it to raise your max Tidal Charge by 5 for good "
                  "(up to 50). Not food: works even while seasick."),
    ]


def recipes():
    return [
        dict(output="tidal_charm", count=1, inputs=[["shining_pearl", 5]], station=""),
    ]


SOURCES = {
    "shining_pearl": "Falls through the water at night (about 20 a night across the world's surface). "
                     "Hit the glowing pearl to knock it loose; it fades when night ends.",
}


def art(icon):
    """name -> canvas. Item icons go to assets/items/<name>.png; tide_* are HUD art."""
    out = icons(icon)
    for k in range(6):
        out[f"tide_{k}"] = tide_orb(k)
    return out
