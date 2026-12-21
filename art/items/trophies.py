"""Boss trophies (imported by items.py: run `py draw.py art/items/items.py`).

Like King Crabnaut's Shiny Gold Relic: a gold figure of the boss on a stone plinth, 3 x 3 cells,
placed as furniture; tapping it shows its `relic` message (world.tap_relic). Each boss always
drops its own.

  goliath_trophy   the Dark Goliath   (art/creatures/dark.py drops)
  swarm_trophy     the Dead Swarm     (art/creatures/dead_swarm.py drops)
  colossus_trophy  the Reef Colossus  (art/creatures/reef_colossus.py drops)
  seap_trophy      the S.E.A.P.       (art/creatures/seap.py drops)
"""
import math

from pixelkit import Canvas, ramp

g = ramp("trophy_gold", "#f2b632", dark=3, light=2)      # 0..5, as the crab relic's gold
stone = ramp("trophy_stone", "#5e7a8a", dark=3, light=2)
pearl = ramp("trophy_pearl", "#b8a8e0", dark=2, light=2)
RUBY = (220, 40, 60)
CYAN = (90, 230, 255)


def _plinth(cv):
    cv.rect(3, 19, 20, 23, stone[2])
    cv.rect(3, 19, 20, 19, stone[4])
    cv.rect(4, 22, 19, 22, stone[1])
    cv.rect(9, 20, 14, 21, g[2])                              # a little gold name plate
    cv.line(10, 20, 13, 20, g[4])


def goliath():
    """The Dark Goliath: a great gold grouper rising off the plinth, jaws gaping, a ruby eye."""
    cv = Canvas(24, 24)
    _plinth(cv)
    cv.poly([(4, 18), (2, 13), (6, 15)], g[1])                # tail fin, flicked up
    cv.ellipse(11, 13, 8, 5, g[2])                           # body
    cv.ellipse(10, 11, 6, 2.5, g[3])
    cv.poly([(8, 8), (12, 5), (15, 8)], g[2])                # dorsal fin
    cv.poly([(16, 9), (21, 8), (20, 12)], g[3])              # upper jaw
    cv.poly([(16, 15), (21, 17), (19, 13)], g[1])            # lower jaw, hanging open
    cv.poly([(17, 11), (20, 12), (19, 13), (17, 14)], (40, 26, 20))   # the gaping mouth
    cv.set(15, 10, RUBY, emit=1.0)
    for x in (8, 11, 14):                                    # the glowing spots down its flank
        cv.set(x, 14, g[5], emit=0.6)
    cv.line(7, 9, 12, 8, g[5], emit=0.4)
    cv.line(13, 17, 10, 18, g[1])                            # pectoral fin
    return cv


def swarm():
    """The Dead Swarm: three gold ghost fish swirling round a pale ghost pearl."""
    cv = Canvas(24, 24)
    _plinth(cv)
    cv.line(12, 18, 12, 15, g[1])                            # a little stand
    cv.ellipse(12, 11, 4, 4, pearl[2], emit=0.4)             # the pearl
    cv.ellipse(11, 10, 2, 2, pearl[3], emit=0.6)
    cv.set(10, 9, pearl[4], emit=1.0)
    for i in range(3):                                       # ghost fish on a ring round it
        a = i / 3 * math.tau - 0.6
        x, y = 12 + math.cos(a) * 8, 11 + math.sin(a) * 6
        d = (-math.sin(a), math.cos(a))                      # swimming round it
        hx, hy = x + d[0] * 2.5, y + d[1] * 2.5
        tx, ty = x - d[0] * 3, y - d[1] * 3
        cv.ellipse(x, y, 2.2, 1.6, g[3])
        cv.poly([(tx, ty), (tx - d[0] * 2 - d[1] * 2, ty - d[1] * 2 + d[0] * 2),
                 (tx - d[0] * 2 + d[1] * 2, ty - d[1] * 2 - d[0] * 2)], g[1])
        cv.set(round(hx), round(hy), g[5], emit=0.7)
    return cv


def colossus():
    """The Reef Colossus: a gold sea turtle, its high domed shell plated, flippers spread."""
    cv = Canvas(24, 24)
    _plinth(cv)
    cv.poly([(5, 17), (1, 18), (3, 15)], g[1])               # back flipper
    cv.poly([(15, 15), (21, 18), (20, 14)], g[2])            # front flipper
    cv.ellipse(11, 12, 8, 6, g[1])                           # shell rim
    cv.ellipse(11, 11, 7, 5.5, g[2])                         # domed shell
    for cx, cy in ((8, 10), (11, 8), (14, 10), (11, 12)):    # plates
        cv.ellipse(cx, cy, 1.8, 1.4, g[3])
        cv.set(cx - 1, cy - 1, g[5], emit=0.5)
    cv.line(4, 15, 18, 15, g[0])                             # the shell's lower edge
    for x in (6, 10, 14):                                    # spikes along the ridge
        cv.set(x, 6 + (1 if x != 10 else 0), g[4])
    cv.ellipse(19, 12, 2.6, 2.2, g[3])                       # head, poking out in front of the shell
    cv.line(17, 13, 18, 14, g[1])
    cv.set(20, 11, RUBY, emit=1.0)
    return cv


def seap():
    """The S.E.A.P.: a gold dome machine on six crooked legs, one great cyan eye."""
    cv = Canvas(24, 24)
    _plinth(cv)
    for sx in (-1, 1):                                       # legs: up from the hull, then down to the plinth
        for i, (kx, fx) in enumerate(((5, 9), (8, 10), (10, 11))):
            x0 = 12 + sx * (2 + i)
            kxs, fxs = 12 + sx * kx, 12 + sx * fx
            cv.line(x0, 13, kxs, 9 + i, g[2])
            cv.line(kxs, 9 + i, fxs, 18, g[1])
    cv.ellipse(12, 12, 6, 4, g[2])                           # hull
    cv.ellipse(12, 10, 5, 2.5, g[3])
    cv.rect(7, 13, 17, 14, g[1])                             # vent band
    for x in (8, 11, 14):
        cv.set(x, 13, g[0])
    cv.ellipse(12, 11, 2, 2, (20, 30, 40))                   # the eye
    cv.ellipse(12, 11, 1.2, 1.2, CYAN, emit=1.0)
    cv.set(11, 10, (230, 255, 255), emit=1.0)
    cv.line(12, 7, 12, 4, g[3])                              # antenna
    cv.set(12, 3, CYAN, emit=0.9)
    return cv


TROPHIES = [  # id, name, boss name, art
    ("goliath_trophy", "Goliath Trophy", "the Dark Goliath", goliath),
    ("swarm_trophy", "Dead Swarm Trophy", "the Dead Swarm", swarm),
    ("colossus_trophy", "Colossus Trophy", "the Reef Colossus", colossus),
    ("seap_trophy", "S.E.A.P. Trophy", "the S.E.A.P.", seap),
]


def art(outline):
    return {tid: outline(fn(), darken=3) for tid, _n, _b, fn in TROPHIES}


def items():
    return [dict(id=tid, name=name, type="furniture", w=3, h=3, relic=f"You slayed {boss}!",
                 desc=f"A gleaming gold trophy of {boss} on a stone plinth. Place it (3 x 3) and tap it to "
                      f"remember your victory.")
            for tid, name, boss, _fn in TROPHIES]


def recipes():
    return []


SOURCES = {tid: f"Dropped by {boss} (always 1)." for tid, _n, boss, _fn in TROPHIES}
