"""Vital Pearls and giant clams (imported by items.py, which owns the item manifest: run
`py draw.py art/items/items.py`).

  vital_pearl    Consumable: a deep red, glowing pearl. Each one adds 10 max life for good, up to 10
                 pearls (+100). Not food. Only from giant clams.
World: clam_0 / clam_1 / clam_2 (assets/decor/clam/): a giant clam, 3 blocks wide and 2 tall (24x16 body
on a 24x24 canvas, bottom aligned), closed / half open / open. Drawn by clam.gd, which adds the red
pearl's glow in the open shell. Clams appear underground (every biome's caves and the Dark Caverns),
20 across the world at once, once the Dark Goliath has been beaten for the first time.
HUD: heart_deep (assets/ui/): the purple heart of the life bar's Vital layer (life above the base 100)."""
import math

from pixelkit import Canvas, ramp, shade

SHELL = ramp("clam_shell", "#8c84a6", dark=3, light=2)
RIB = ramp("clam_rib", "#6a6288", dark=2, light=1)
MANTLE = ramp("clam_mantle", "#22c4c0", dark=2, light=2)
FLESH = ramp("clam_flesh", "#c4486a", dark=3, light=2)
NACRE = ramp("clam_nacre", "#e6dcec", dark=2, light=1)
PEARL = ramp("vital_pearl", "#e0203c", dark=3, light=2)
DEEP_HEART = ramp("heart_deep", "#8a1ab0", dark=3, light=3)   # royal purple: never mistaken for a normal heart

CW, CH = 24, 24          # canvas; the closed clam is the bottom 16 rows (2 blocks)


def _zig(x):
    """The wavy lip of a giant clam: a deep zigzag, 6 px per wave."""
    return (0, -1, -2, -2, -1, 0)[(x + 3) % 6]


def _bottom_shell(cv, top):
    """The lower valve: a deep bowl from row `top` to the canvas bottom, ribbed, lit from the top-left."""
    bot = CH - 1
    for x in range(CW):
        dx = (x - 11.5) / 12.0
        depth = (bot - top) * math.sqrt(max(0.0, 1.0 - dx * dx * 0.9))
        y0 = top + _zig(x)
        for y in range(y0, min(bot, round(top + depth)) + 1):
            k = 1.0 - ((x / CW) * 0.4 + ((y - top) / max(1, bot - top)) * 0.7)
            c = SHELL[1 + round(k * 3)]
            if x % 4 == 2:                                     # radiating ribs
                c = RIB[1] if k < 0.5 else RIB[2]
            cv.set(x, y, c)


def _top_shell(cv, bottom, lift):
    """The upper valve, its lip at row `bottom`; `lift` px raises it (open) and shows its pale inside."""
    h = 6
    for x in range(CW):
        dx = (x - 11.5) / 12.0
        top = bottom - h * math.sqrt(max(0.0, 1.0 - dx * dx * 0.95))
        yb = bottom + _zig(x) - lift
        for y in range(round(top) - lift, yb + 1):
            k = 1.0 - ((x / CW) * 0.4 + ((y - top + lift) / h) * 0.5)
            c = SHELL[min(5, 2 + round(k * 3))]
            if x % 4 == 2:
                c = RIB[2]
            cv.set(x, y, c)
        if lift:                                                # the nacre lining under the raised lip
            for y in range(yb + 1, yb + 1 + min(2, lift)):
                cv.set(x, y, NACRE[1] if x % 3 else NACRE[2])


def clam(stage):
    """stage 0 closed, 1 half open, 2 open (with the empty pearl bed: clam.gd draws the pearl)."""
    cv = Canvas(CW, CH)
    seam = CH - 8                                              # where the two valves meet when closed
    lift = (0, 3, 7)[stage]
    _bottom_shell(cv, seam)
    if lift:
        for x in range(1, CW - 1):                             # the soft flesh filling the gap
            for y in range(seam - lift, seam + 1 + _zig(x)):
                k = (y - seam + lift) / max(1, lift)
                cv.set(x, y, FLESH[3] if k < 0.3 else FLESH[2] if k < 0.75 else FLESH[1])
        if stage == 2:
            cv.ellipse(11.5, seam - 2, 4, 2.2, FLESH[1])         # the pearl bed
            cv.ellipse(11.5, seam - 1.5, 2.5, 1.2, FLESH[0])
    _top_shell(cv, seam, lift)
    for x in range(CW):                                        # the vivid mantle peeking out along both lips
        y = seam + _zig(x)
        if cv.get(x, y)[3]:
            cv.set(x, y, MANTLE[3] if x % 5 else MANTLE[4], 0.35 if x % 5 == 0 else None)
        if cv.get(x, y - 1)[3] and not lift:
            cv.set(x, y - 1, MANTLE[2])
        if lift:
            cv.set(x, y - lift, MANTLE[3] if x % 5 else MANTLE[4])
    return shade.outline(cv, darken=3)


VITAL_PEARL = """
...aaaa...
..aWbbba..
.aWbbbbca.
.abbbbcca.
.abbbccda.
.acbccdda.
..accdda..
...aaaa...
"""


def heart_deep(heart):
    """The purple heart of the Vital layer: a royal purple beside the normal red hearts (heart()
    in items.py), with a bright rim of light and a gold glint so the two never look alike."""
    cv = heart(DEEP_HEART, shine=True)
    cv.set(9, 2, (255, 214, 120))                              # gold glint on the right lobe
    return cv


def items():
    return [
        dict(id="vital_pearl", name="Vital Pearl", type="consumable", heal=0, vital=1, glow=True,
             desc="A deep red pearl that beats like a heart. Use it to gain 10 max life for good (up to 10 pearls, "
                  "+100). The extra life shows as purple hearts and is lost first when you are hurt."),
    ]


def recipes():
    return []


SOURCES = {
    "vital_pearl": "Giant clams (3 blocks wide, 2 tall) grow in the caves of every underground and the Dark Caverns "
                   "once the Dark Goliath has been beaten: 20 across the world at once. Break one open (500 health), "
                   "then hit the glowing pearl inside.",
}


def art(icon, heart):
    """name -> canvas. vital_pearl -> assets/items/, heart_deep -> assets/ui/, clam_* -> assets/decor/clam/."""
    out = {"vital_pearl": icon(VITAL_PEARL, {"a": PEARL[0], "W": (255, 236, 236), "b": PEARL[3], "c": PEARL[2], "d": PEARL[1]},
                               glow={"W": 1.0, "b": 0.7, "c": 0.5}),
           "heart_deep": heart_deep(heart)}
    for s in range(3):
        out[f"clam_{s}"] = clam(s)
    return out


def export_path(k):
    if k == "heart_deep":
        return f"game/assets/ui/{k}.png"
    if k.startswith("clam_"):
        return f"game/assets/decor/clam/{k}.png"
    return f"game/assets/items/{k}.png"
