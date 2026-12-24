"""Ball ammo (imported by items.py): Sand Balls, Snowballs and Crystal Shots (item `ammo_type` "ball").

One round ball sprite per ammo (14 px), used everywhere so it is easy to recognise:
  assets/items/<id>.png        the item icon AND the Sand Launcher's blob (item key `blob`)
  assets/items/<id>_shot.png   the same ball x 16 frames, for gun_shot.gd's angle sheet (key `shot`)
Crystal Shot is a spiky julium ball that glows.
"""
import math
import random

from pixelkit import Canvas, ramp

SANDB = ramp("ammo_sand", "#d8b870", dark=3, light=2)
SNOW = ramp("ammo_snow", "#dceefa", dark=3, light=1)
JULA = ramp("ammo_julium", "#e890d8", dark=3, light=2)

IDS = ["sand_ball", "snowball", "crystal_shot"]
SHOT_N = 16


def _ball(rmp, grains, sparks=(), seed=7):
    cv = Canvas(14, 14)
    cv.ellipse(6.5, 6.5, 6, 6, rmp[1])
    cv.ellipse(6, 6, 4.6, 4.6, rmp[2])
    cv.ellipse(5, 4.5, 2.2, 1.8, rmp[3])
    cv.set(4, 3, rmp[-1])
    rnd = random.Random(seed)
    for _ in range(14):
        x, y = rnd.randint(2, 11), rnd.randint(2, 11)
        if (x - 6.5) ** 2 + (y - 6.5) ** 2 < 30:
            cv.set(x, y, grains[rnd.randrange(len(grains))])
    for (x, y, c) in sparks:
        cv.set(x, y, c)
    return cv


def _crystal():
    """A julium ball bristling with eight crystal points, lit from the top left, glowing."""
    cv = Canvas(14, 14)
    cx = cy = 6.5
    for y in range(14):
        for x in range(14):
            dx, dy = x - cx, y - cy
            d = math.hypot(dx, dy)
            a = math.atan2(dy, dx)
            edge = 4.9 + 1.7 * max(0.0, math.cos(8 * (a + 0.2))) ** 3      # eight short points
            if d > edge:
                continue
            lit = -(dx + dy) / (d + 0.01)                                     # toward the top left
            if d > edge - 1.0:
                c = JULA[3] if lit > 0.3 else JULA[1]
            elif d < 1.6 and lit > -0.2:
                c = JULA[5]
            else:
                c = JULA[4] if lit > 0.5 else JULA[2]
            cv.set(x, y, c, 0.9 if c in (JULA[5], JULA[4]) else 0.5)
    cv.set(4, 4, (255, 245, 255, 255), 1.0)
    return cv


def balls():
    return {
        "sand_ball": _ball(SANDB, [SANDB[0], SANDB[1], SANDB[3]]),
        "snowball": _ball(SNOW, [SNOW[0], SNOW[1], SNOW[-1]],
                          sparks=[(9, 4, (255, 255, 255, 255)), (3, 9, (240, 250, 255, 255))]),
        "crystal_shot": _crystal(),
    }


def art(outline):
    """Item icons (= launcher blobs), outlined."""
    return {k: outline(cv, darken=2) for k, cv in balls().items()}


def shots(icons):
    """`<id>_shot` sheets: the finished ball x SHOT_N frames (round, so every heading looks the same)."""
    out = {}
    for k in IDS:
        b = icons[k]
        sh = Canvas(b.w * SHOT_N, b.h)
        for i in range(SHOT_N):
            sh.paste(b, i * b.w, 0)
        out[k + "_shot"] = sh
    return out
