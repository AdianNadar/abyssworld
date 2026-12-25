"""Rare visitors to the surface biomes -> game/assets/creatures/<name>.png + rare_visitors.json.

  (the sea turtles are in art/creatures/turtles.py)
  nurse_shark  (predator.gd ai cruiser + bottom)  Rocky Reef. A big tawny bottom shark with
               barbels and a long tail; idles along the seabed and only bites if you hit it.
               Frames 0-5 swim, 6-7 bite.
"""
import math

from art.creatures import sharks
from pixelkit import Canvas, ramp, hd
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag
from art.creatures.fauna import bend, finish, sheet
from art.creatures.arctic import body_fill

HD_GRAIN = 0.035          # py draw.py --hd: material grain
EXPORT = {}
REVIEW = ["rare_visitors"]

TURTLE_SWIM = 6
NURSE_SWIM, NURSE_BITE = 6, 2


# the sea turtles moved to art/creatures/turtles.py (green + leatherback, babies)


# ---------------------------------------------------------------- nurse shark
def nurse_shark(f):
    """Nurse shark: a thick tawny body, broad flat head with little barbels under the snout,
    small eyes, two rounded dorsals set far back, broad pectorals and a long tail with almost
    no lower lobe. 0-5 swim (a lazy body wave), 6-7 bite."""
    top = ramp("ns_top", "#7a5e3c", dark=2, light=2)
    side = ramp("ns_side", "#9a7a52", dark=2, light=2)
    bel = ramp("ns_belly", "#d0b890", dark=1, light=1)
    cv = Canvas(76, 26)
    cy = 15
    bite = f >= NURSE_SWIM
    ph = (f if not bite else 1) / NURSE_SWIM * math.tau
    x0, x1 = 22, 72

    def rad(t):
        if t < 0.6:
            return 1.6 + 4.8 * (t / 0.6) ** 0.8
        return 6.4 * math.sqrt(max(0.0, 1 - ((t - 0.6) / 0.4) ** 3.0))     # blunt, broad head
    body_fill(cv, x0, x1, cy, rad, top[2], side[2], bel[2], hump=0.04)
    sw = math.cos(ph)
    cv.poly([(x0 + 2, cy - 1), (2, cy - 4 - sw * 2), (4, cy - 1 - sw * 2), (x0 + 1, cy + 2)], side[1])   # long upper tail
    cv.poly([(34, cy - 5), (37, cy - 10), (41, cy - 9), (42, cy - 5)], top[1])      # first dorsal (set back)
    cv.poly([(25, cy - 3), (27, cy - 7), (30, cy - 6), (31, cy - 3)], top[1])      # second dorsal
    pf = 1.2 * math.sin(ph + 1.0)
    cv.poly([(58, cy + 3), (50, cy + 10 + pf), (55, cy + 10 + pf), (62, cy + 4)], side[1])   # broad pectoral
    cv.poly([(38, cy + 4), (34, cy + 8), (40, cy + 5)], side[1])
    for i in range(12):                                      # faint darker freckles
        cv.set(28 + i * 3 + (i % 2), cy - 2 + (i % 3), side[1])
    bend(cv, ph, 2.0, 60, k=0.07, power=1.3)
    if bite:
        gape = 2 if f == NURSE_SWIM else 4
        cv.poly([(66, cy + 3), (73, cy + 2), (72, cy + 3 + gape), (67, cy + 4 + gape * 0.5)], (80, 30, 34))
        for x in range(67, 72, 2):
            cv.set(x, cy + 3, (236, 230, 220))
    cv = finish(cv)
    cv.set(69, cy - 1, (24, 20, 18))                         # small eye
    cv.line(72, cy + 3, 72, cy + 5, top[0])                  # barbels
    cv.line(70, cy + 4, 70, cy + 6, top[0])
    return cv


SPECIES = {
    "nurse_shark": ((lambda f: sharks.shark(f, sharks.NURSE)), sharks.SWIM + sharks.BITE, dict(
        biome="rocky", ai="cruiser", behaviour="cruiser", disposition="passive", hp=160, speed=10, burst=70, accel=60,
        turn=2.0, attack_turn=2.6, damage=22, close=0, snap_chance=0.0, attack_range=10, attack_cooldown=1.2,
        give_up=260, chase_time=10.0, rest=8.0, bottom=True, swim_frames=sharks.SWIM, bite_frame=sharks.SWIM, fps=6.5,
        jaws={"open": sharks.SWIM, "wide": sharks.SWIM + 1, "snap": sharks.SWIM + 2, "open_at": 34},
        body=[26, 6], body_off=-1, mouth=34, climb=0.6, tilt=0.4, flip_cd=0.7, behind=0.3, turn_keep=0.6,
        drops=[["sharkfin", 0.5, 1, 1]],
        desc="Nurse shark: a big, lazy tawny shark with little barbels under its snout, idling along the Rocky Reef "
             "seabed. It never starts a fight - but hit it and it hunts you down and bites hard (22) before it "
             "settles back on the bottom.")),
}


def build():
    out, entries = {}, []
    for name, (fn, n, extra) in SPECIES.items():
        cv = sheet([fn(i) for i in range(n)])
        out[name] = cv
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=n, **extra))
    write_manifest("assets/creatures/rare_visitors.json", tag(entries))
    W = max(c.w for c in out.values()) + 4
    rv = Canvas(W, sum(c.h + 3 for c in out.values()) + 2)
    y = 2
    for c in out.values():
        rv.paste(c, 2, y)
        y += c.h + 3
    out["rare_visitors"] = rv
    return out
