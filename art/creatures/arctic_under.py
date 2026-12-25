"""Arctic underground wildlife -> game/assets/creatures/<name>.png + arctic_under.json.

Sheets face right; frames side by side. Behaviour in game:
  hunter    wolffish             (predator.gd)  solo, aggressive: big head, fangs, dark bands
  anchor    sea anemones         (creature.gd)  rooted in clusters on the cave floors, tentacles waving
  cruise    blobfish             (creature.gd)  rare; a slow pink blob drifting near the floor
  stalker   young greenland shark (swimmer.gd)  smaller and less aggressive than the adults
Sea angels (plankton.json, ai swarm) and greenland sharks (arctic.json) also live down here.
"""
import math
import random

import numpy as np

from art.creatures import sharks
from pixelkit import Canvas, ramp
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag

from art.creatures.fauna import bend, finish, sheet, EYE
from art.creatures.arctic import body_fill, gshark, SHARK_SWIM, SHARK_BITE, SPECIES as ARCTIC

EXPORT = {}
REVIEW = ["arctic_under_lineup"]
A = dict(biome="arctic")


# ---------------------------------------------------------------- wolffish
WOLF_SWIM = 4


def wolffish(f):
    """Atlantic wolffish (~1.2x your length): a long grey-blue eel-like body with dark vertical
    bands, a long dorsal fin, and a big blunt head with protruding fangs. 0-3 swim, 4-5 bite."""
    top = ramp("wolf_top", "#4a5a6c", dark=2, light=2)
    side = ramp("wolf_side", "#6c7c8c", dark=2, light=2)
    bel = ramp("wolf_belly", "#a8b0b4", dark=1, light=1)
    band = (40, 48, 60)
    fang = (236, 232, 214)
    cv = Canvas(44, 16)
    cy = 8
    bite = f >= WOLF_SWIM
    ph = (f if not bite else 1) / WOLF_SWIM * math.tau
    x0, x1 = 4, 39

    def rad(t):
        if t < 0.75:
            return 1.6 + 2.6 * (t / 0.75)
        return 4.2 + 0.6 * math.sin((t - 0.75) / 0.25 * math.pi) - (2.6 * ((t - 0.85) / 0.15) ** 2 if t > 0.85 else 0)
    body_fill(cv, x0, x1, cy, rad, top[2], side[2], bel[1], hump=0.05)
    for x in range(x0 + 2, x1 - 6):                            # long dorsal fin
        cv.set(x, int(round(cy - rad((x - x0) / (x1 - x0)))) - 1, top[1])
    for x in range(x0 + 3, x1 - 12):                           # anal fin
        cv.set(x, int(round(cy + rad((x - x0) / (x1 - x0)))) + 1, side[1])
    for bx in range(8, 32, 4):                                 # dark bands
        for y in range(cy - 4, cy + 2):
            if cv.get(bx, y)[3]:
                cv.set(bx, y, band)
    t = math.cos(ph)
    cv.poly([(x0 + 1, cy - 1), (0, cy - 3 + t), (0, cy + 3 + t), (x0 + 1, cy + 1)], side[1])
    pf = math.sin(ph)
    cv.poly([(30, cy + 1), (26, cy + 5 + pf), (31, cy + 4)], side[1])          # pectoral
    bend(cv, ph, 1.6, 30, k=0.2, power=1.4)
    if bite:
        gape = 2 if f == WOLF_SWIM else 4
        cv.poly([(35, cy + 1), (43, cy), (42, cy + 1 + gape), (36, cy + 2 + gape * 0.5)], (70, 22, 30))
    cv = finish(cv)
    cv.set(41, cy - 1 if not bite else cy, fang); cv.set(41, cy + 1 if not bite else cy + 2 + (f - WOLF_SWIM), fang)
    cv.set(39, cy + 1, fang)
    cv.set(37, cy - 2, EYE); cv.set(36, cy - 2, (200, 190, 120))
    return cv


# ---------------------------------------------------------------- arctic sea anemone
AN_FRAMES = 4
AN_COLS = {"white": ("#e8ecf0", "#f8c8d0"), "orange": ("#f08a3c", "#ffd0a0"), "pink": ("#e86a9a", "#ffc0d8")}


def anemone(f, col):
    """Plumose sea anemone: a stout column with a crown of fine tentacles that wave in a
    travelling ripple through frames 0-3."""
    body, tip = AN_COLS[col]
    b = ramp("an_" + col, body, dark=2, light=2)
    tp = ramp("an_tip_" + col, tip, dark=1, light=1)
    cv = Canvas(16, 15)
    cv.rect(5, 9, 10, 14, b[1])                                 # column
    cv.rect(6, 9, 9, 14, b[2])
    cv.ellipse(7.5, 9, 4.5, 1.6, b[2])                          # oral disc
    for i in range(9):                                          # crown of tentacles
        a = -math.pi + (i + 0.5) / 9 * math.pi
        sway = math.sin(f / AN_FRAMES * math.tau + i * 0.8) * 0.35
        x, y = 7.5 + math.cos(a) * 3.6, 8.5 + math.sin(a) * 1.2
        L = 4 + (i % 3)
        for s in range(L):
            aa = a + sway * (s / L)
            x += math.cos(aa) * 0.9
            y += math.sin(aa) * 0.9 - 0.2
            cv.set(round(x), round(y), b[3] if s < L - 1 else tp[1])
    cv.set(7, 13, b[0]); cv.set(8, 11, b[3])
    return finish(cv)


# ---------------------------------------------------------------- blobfish
def blobfish(f):
    """Blobfish: a soft, sagging pink body with a drooping nose, little fins and a gloomy
    mouth. Frames 0-1: the body wobbles as it drifts."""
    p = ramp("blob", "#e8a0b0", dark=2, light=2)
    cv = Canvas(20, 13)
    w = 0.4 if f else 0.0
    cv.ellipse(11, 6.5, 7.5 + w, 5.0 - w, p[2])                # the blob
    cv.ellipse(15.5, 8.5, 3.0, 2.6, p[3])                       # drooping nose
    cv.poly([(4, 6), (0, 3 + f), (0, 10 - f), (4, 8)], p[1])   # tail
    cv.poly([(10, 10), (8, 13), (12, 11)], p[1])                # pelvic fin
    cv = finish(cv)
    cv.line(13, 10, 17, 11, (150, 70, 90))                      # downturned mouth
    cv.set(14, 5, EYE); cv.set(15, 5, (60, 40, 50))
    return cv


# ---------------------------------------------------------------- young greenland shark
def young_shark(f):
    """A young Greenland shark: the adult drawn whole, then shrunk to ~45% (each pixel of the
    small sprite takes the most common opaque colour of its patch, so the outline holds)."""
    big = sharks.shark(f, sharks.GREENLAND)
    k = 2.2
    w, h = int(big.w / k), int(big.h / k)
    cv = Canvas(w, h)
    for y in range(h):
        for x in range(w):
            xs = range(int(x * k), min(big.w, int((x + 1) * k) + 1))
            ys = range(int(y * k), min(big.h, int((y + 1) * k) + 1))
            cols = {}
            n = 0
            for yy in ys:
                for xx in xs:
                    c = tuple(int(v) for v in big.px[yy, xx])
                    n += 1
                    if c[3]:
                        cols[c[:3]] = cols.get(c[:3], 0) + 1
            if cols and sum(cols.values()) * 2 >= n:
                cv.set(x, y, max(cols, key=cols.get))
    cv.set(int(133 / k), int(18 / k), (196, 214, 210), 0.6)       # the clouded eye
    return cv


_GS = ARCTIC["greenland_shark"][2]
YOUNG = {k: v for k, v in _GS.items() if k not in ("desc", "drops")}
YOUNG["jaws"] = dict(YOUNG["jaws"], open_at=30)
YOUNG.update(hp=120, speed=round(_GS["speed"] * 0.9, 1), burst=round(_GS["burst"] * 0.9, 1), damage=16, notice=60,
             approaches=2, give_up=140, attack_range=9, body=[28, 5], body_off=-2, mouth=31, group="greenland_shark",
             drops=[["sharkfin", 0.5, 1, 1]],
             desc="Young Greenland shark: a smaller, less aggressive version of the scarred giant, found mostly in "
                  "the Arctic caves. It notices you only from close by and gives up sooner.")

SPECIES = {
    "wolffish": (wolffish, WOLF_SWIM + 2, dict(A, ai="hunter", disposition="hostile", hp=110, speed=16, burst=70,
                 accel=90, turn=2.6, attack_turn=3.2, damage=20, notice=140, attack_range=9, attack_cooldown=1.0,
                 give_up=300, chase_time=14.0, rest=4.0, swim_frames=WOLF_SWIM, bite_frame=WOLF_SWIM, fps=5.0,
                 body=[16, 4], body_off=0, mouth=20, climb=0.7, tilt=0.6, flip_cd=0.5, behind=0.25, turn_keep=0.6,
                 drops=[],
                 desc="Wolffish: a long grey-blue fish with dark bands and a big blunt head full of fangs. Lives alone "
                      "in the Arctic caves and comes straight for you.")),
    "sea_anemone_white": ((lambda f: anemone(f, "white")), AN_FRAMES, dict(A, ai="anchor", disposition="friendly",
                          hp=20, speed=0, fps=4.0, ground=True, group="arctic_anemone", body=[5, 6], drops=[],
                          desc="Sea anemone (white): grows in clusters on the Arctic cave floors, its crown of fine "
                               "tentacles waving. Can be cut down.")),
    "sea_anemone_orange": ((lambda f: anemone(f, "orange")), AN_FRAMES, dict(A, ai="anchor", disposition="friendly",
                           hp=20, speed=0, fps=3.5, ground=True, group="arctic_anemone", body=[5, 6], drops=[],
                           desc="Sea anemone (orange): grows in clusters on the Arctic cave floors.")),
    "sea_anemone_pink": ((lambda f: anemone(f, "pink")), AN_FRAMES, dict(A, ai="anchor", disposition="friendly",
                         hp=20, speed=0, fps=4.5, ground=True, group="arctic_anemone", body=[5, 6], drops=[],
                         desc="Sea anemone (pink): grows in clusters on the Arctic cave floors.")),
    "blobfish": (blobfish, 2, dict(A, ai="cruise", disposition="friendly", hp=30, speed=4, fps=1.5, body=[7, 5],
                 drops=[["gloop", 1.0, 2, 3]], only_drops=True,
                 desc="Blobfish: a rare, sagging pink blob drifting slowly near the Arctic cave floors. "
                      "Leaves 2-3 gloop.")),
    "greenland_shark_young": (young_shark, sharks.SWIM + sharks.BITE, dict(A, **YOUNG)),
}


def build():
    out, entries = {}, []
    for name, (fn, n, extra) in SPECIES.items():
        frames = [fn(i) for i in range(n)]
        cv = sheet(frames)
        out[name] = cv
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=n,
                            behaviour=extra["ai"], **extra))
    write_manifest("assets/creatures/arctic_under.json", tag(entries))
    keys = list(SPECIES)
    W = sum(out[k].w // SPECIES[k][1] + 4 for k in keys) + 4
    LH = max(out[k].h for k in keys) + 2
    lin = Canvas(W, LH)
    x = 2
    for k in keys:
        c = out[k]
        fw = c.w // SPECIES[k][1]
        fr = Canvas(fw, c.h)
        fr.px = c.px[:, :fw].copy()
        fr.emit = c.emit[:, :fw].copy()
        lin.paste(fr, x, LH - 1 - c.h)
        x += fw + 4
    out["arctic_under_lineup"] = lin
    return out
