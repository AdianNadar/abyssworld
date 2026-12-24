"""Biome fauna: Beginner Reef visitors + Kelp Forest residents.
Sheets face right; frames side by side. Stats + AI live in assets/creatures/fauna.json.

ai (game/scripts/creature.gd):
  wander      roam around home, chase/lunge when aggressive (default)
  traverse    travel straight across the map in a pod, then leave   (dolphins)
  cruise      slow, level swimming in a depth band, turn at walls     (sunfish, sea bass)
  bottom      hug the seabed, kick up sand, bury, burst away          (dogfish)
  crawler     walk along the floor, scuttle away, hide by rubble      (crabs)
  nester      build an egg nest on a kelp frond, wander off, return   (lumpsuckers)
  territorial stay by home rocks; touching hurts; when hit, defend    (rockfish)
School fish (wrasse, damselfish) use fish_school.gd with per-species "school" params.
"""
import math
import random

import numpy as np

from pixelkit import Canvas, ramp, shade, hd
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag

HD_GRAIN = 0.035          # py draw.py --hd: material grain
EXPORT = {}
REVIEW = ["bigfish_frames", "fauna_lineup"]
EYE = (16, 16, 26)


def sheet(frames):
    w = max(f.w for f in frames)
    h = max(f.h for f in frames)
    cv = Canvas(w * len(frames), h)
    for i, f in enumerate(frames):
        cv.paste(f, i * w + (w - f.w) // 2, h - f.h - (h - f.h) // 2)
    return cv


SWIM = 6          # frames in the big fish swim cycles


def bend(cv, ph, amp, pivot, k=0.22, power=1.5):
    """Swim wave: columns behind `pivot` (fish faces right) shift vertically on a
    travelling sine whose amplitude grows toward the tail, so the head stays steady."""
    out = np.zeros_like(cv.px)
    kk = getattr(cv, "k", 1)                       # HD: per physical column, finer wave
    h = cv.px.shape[0]
    for X in range(cv.px.shape[1]):
        x = (X + 0.5) / kk - 0.5
        t = min(1.0, max(0.0, (pivot - x) / pivot))
        dy = int(round(amp * kk * t ** power * math.sin(ph - (pivot - x) * k)))
        x = X
        if dy > 0:
            out[dy:, x] = cv.px[:h - dy, x]
        elif dy < 0:
            out[:h + dy, x] = cv.px[-dy:, x]
        else:
            out[:, x] = cv.px[:, x]
    cv.px = out
    return cv


def eye(cv, x, y, big=False):
    """Fish eye: white sclera, dark pupil, tiny catchlight when big."""
    white = (236, 240, 236)
    if big:
        for dx, dy in ((-1, -1), (0, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (0, 1), (1, 1), (0, 0), (2, 0), (-2, 0), (0, 2), (0, -2)):
            cv.set(x + dx, y + dy, white)
        for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):
            cv.set(x + dx, y + dy, EYE)
        cv.set(x, y, (70, 70, 90))
    else:
        cv.set(x - 1, y, white)
        cv.set(x, y, EYE)


def finish(cv, light=True):
    if light:
        hd.soft_light(cv)
    return shade.outline(cv, darken=3)


# ------------------------------------------------------------------ reef visitors
DOLPHIN_FRAMES = 8


def dolphin(f):
    """Bottlenose dolphin, 1.4x the old size. 8-frame stroke: dolphins beat their flukes
    UP and DOWN, so (unlike fish) a vertical body wave is right here. The head stays level,
    the rear body and flukes sweep, flippers steer."""
    b = ramp("dolphin", "#6f8cae", dark=3, light=2)
    belly = ramp("dolphin_belly", "#d6e0ea", dark=1, light=1)
    cv = Canvas(50, 25)
    cy = 11
    ph = f / DOLPHIN_FRAMES * math.tau
    cv.ellipse(21, cy, 15, 5.0, b[2])
    cv.ellipse(23, cy + 2.8, 11, 2.0, belly[1])
    cv.ellipse(29, cy - 1.5, 6, 3.4, b[2])                                   # melon / forehead
    cv.poly([(34, cy - 0.5), (44, cy + 1.2), (43.5, cy + 2.2), (34, cy + 3)], b[2])   # rostrum (beak)
    cv.line(36, cy + 2, 43, cy + 2, b[0])                                    # mouth line
    cv.line(35, cy + 2, 37, cy + 1, belly[1])                                # smile
    cv.poly([(16, cy - 4), (22, cy - 11), (23, cy - 4)], b[1])               # dorsal fin (swept back)
    fl = 2.0 * math.sin(ph + 1.2)
    cv.poly([(24, cy + 3), (28, cy + 8 + fl), (21, cy + 4.5)], b[1])         # flipper
    cv.ellipse(10, cy + 0.5, 5, 2.6, b[2])                                   # tail stock
    flk = 4.5 * math.cos(ph)                                                 # fluke tilt (foreshortened)
    cv.poly([(6, cy), (0.5, cy - 4.5 - flk * 0.3), (2.5, cy + 0.5), (0.5, cy + 4.5 - flk * 0.3)], b[1])
    bend(cv, ph, 3.0, 30, k=0.13, power=1.6)
    cv = finish(cv)
    eye(cv, 33, cy)
    cv.set(27, cy - 4, b[0])                                                 # blowhole
    return cv


def sunfish(f, true=False):
    """Ocean sunfish (mola), ~2.5x the old size. Swims by sculling its tall dorsal and anal
    fins in opposition; the scalloped clavus ripples. Grey back, pale grey/silver belly,
    pale yellow mottling and fin rims, a big white eye with a dark pupil.
    true=True: the true sunfish of noon (art/creatures/night.py exports it): the same fish
    reskinned as a glowing little sun - gold and amber, white-hot belly, every pixel emissive."""
    if true:
        back = ramp("mola_true", "#ffae1a", dark=3, light=2, hue_shift=0.03)
        belly = ramp("mola_true_belly", "#fff2a8", dark=1, light=1)
        fin = ramp("mola_true_fin", "#ff8a10", dark=2, light=2, hue_shift=0.03)
        pale = ramp("mola_true_pale", "#fffbe6", dark=1, light=1)
    else:
        back = ramp("mola", "#8e9ca8", dark=3, light=2)
        belly = ramp("mola_belly", "#d4dade", dark=1, light=1)
        fin = ramp("mola_fin", "#7c8a96", dark=2, light=2)
        pale = ramp("mola_pale", "#e8e0b0", dark=1, light=1)
    W, H = 58, 80
    cv = Canvas(W, H)
    cx, cy = 30, 40
    ph = f / SWIM * math.tau
    sw = math.sin(ph)
    # fins first (behind body): dorsal leans back/forward, anal the opposite way
    for sgn, lean in ((-1, sw), (1, -sw)):
        tall = 29 + 4 * abs(math.cos(ph))
        tip = (cx - 4 + lean * 9, cy + sgn * tall)
        base0 = (cx - 11, cy + sgn * 12)
        base1 = (cx + 3, cy + sgn * 15)
        cv.poly([base0, tip, base1], fin[2])
        cv.poly([base0, ((base0[0] + tip[0]) / 2 - 1, (base0[1] + tip[1]) / 2), tip], fin[1])   # trailing edge shade
        cv.line(round(tip[0]), round(tip[1]), round(tip[0] + 1), round(tip[1] - sgn * 0), pale[1])
    # body disc
    cv.ellipse(cx, cy, 21, 19, back[2])
    cv.ellipse(cx + 1, cy + 7, 18, 10, belly[1])
    cv.ellipse(cx + 2, cy + 10, 14, 6, belly[2])
    # clavus: the rippling "pseudo-tail" along the back edge, scalloped
    for i in range(9):
        yy = cy - 16 + i * 4
        bulge = 4 + 1.5 * math.sin(ph * 2 + i * 0.9)
        cv.ellipse(cx - 20 - bulge * 0.5, yy, bulge, 2.6, fin[2])
        cv.set(round(cx - 20 - bulge), yy, pale[1])
    cv.ellipse(cx - 19, cy, 3, 17, back[2])
    # pale yellow / light grey mottling
    rng = random.Random(5)
    for _ in range(26):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(0, 0.85)
        x = cx - 3 + math.cos(a) * r * 17
        y = cy + math.sin(a) * r * 15
        col = pale[1] if rng.random() < 0.55 else belly[2]
        cv.set(round(x), round(y), col)
        if rng.random() < 0.4:
            cv.set(round(x) + 1, round(y), col)
    # pectoral fin flutter + gill slit
    pf = 2.5 * math.sin(ph * 2)
    cv.ellipse(cx + 6, cy + 3 + pf * 0.6, 3.2, 1.8, belly[0])                 # pectoral fin
    cv.set(cx + 3, round(cy + 3 + pf * 0.6), fin[1])
    cv.line(cx + 10, cy - 1, cx + 10, cy + 3, back[0])
    cv = finish(cv)
    # snout, beak-like mouth (gapes slightly)
    gape = 1 if f in (1, 2) else 0
    cv.set(cx + 21, cy + 3, back[0]); cv.set(cx + 21, cy + 4 + gape, back[0])
    cv.set(cx + 20, cy + 4, pale[0])
    eye(cv, cx + 14, cy - 4, big=True)
    if true:                                       # a little sun: the whole fish glows
        cv.emit[cv.px[:, :, 3] > 0] = 0.55
        bright = (cv.px[:, :, 0].astype(int) + cv.px[:, :, 1] + cv.px[:, :, 2]) > 600
        cv.emit[bright & (cv.px[:, :, 3] > 0)] = 1.0
    return cv


MANTA_SWIM = 8


def manta_ray(f):
    """Manta ray, twice the bat ray's size (night.py), seen side-on from a little above: a huge
    blue-black disc with a white underside, wings beating slowly up and down (far wing behind,
    near wing in front, its tip lagging the beat), the two rolled-forward cephalic fins at the
    head, white shoulder patches on the back and a short thin tail with no stinger."""
    b = ramp("manta", "#1e2c44", dark=2, light=2)
    bel = ramp("manta_b", "#dfe8ee", dark=2, light=1)
    cv = Canvas(136, 70)
    cx, cy = 66, 35
    ph = f / MANTA_SWIM * math.tau
    beat = math.sin(ph)
    lag = math.sin(ph - 0.9)                                      # the wing tips trail the beat
    cv.line(cx - 26, cy + 2, cx - 54, cy + 5 + round(math.sin(ph + 1.5) * 2), b[1])    # short whip tail
    cv.line(cx - 26, cy + 3, cx - 50, cy + 6 + round(math.sin(ph + 1.5) * 2), b[0])
    span = 30
    far_tip = (cx - 6 + beat * 6, cy - 6 - span * (0.55 + 0.45 * lag))
    far_mid = (cx + 4 + beat * 3, cy - 6 - span * (0.35 + 0.35 * beat))
    cv.poly([(cx + 22, cy - 4), far_mid, far_tip, (cx - 26, cy)], b[1])          # far wing (behind)
    cv.ellipse(cx, cy, 30, 9, b[2])                                                # the body
    cv.ellipse(cx + 4, cy + 3, 24, 4.6, bel[1])                                    # white underside
    cv.ellipse(cx + 6, cy + 4, 18, 2.6, bel[2])
    for sx in (-6, 6):                                                             # white shoulder patches
        cv.ellipse(cx + sx, cy - 5, 5, 2, bel[0])
    near_tip = (cx - 6 - beat * 6, cy + 8 + span * (0.55 - 0.45 * lag))
    near_mid = (cx + 4 - beat * 3, cy + 8 + span * (0.35 - 0.35 * beat))
    cv.poly([(cx + 23, cy + 2), near_mid, near_tip, (cx - 26, cy + 4)], b[3])     # near wing (in front)
    cv.line(cx + 20, cy + 4, round(near_mid[0]), round(near_mid[1]), b[4])       # leading edge catches light
    cv.line(round(near_mid[0]), round(near_mid[1]), round(near_tip[0]), round(near_tip[1]), b[4])
    cv.poly([(cx + 2, cy + 6), near_mid, (cx - 10, cy + 6)], bel[0])             # pale wing underside showing
    cv.ellipse(cx + 28, cy - 1, 7, 6, b[2])                                        # broad head
    cv.ellipse(cx + 30, cy + 2, 5, 2.4, bel[1])
    for dy, col in ((-5, b[2]), (4, b[3])):                                        # cephalic fins, rolled forward
        cv.poly([(cx + 31, cy + dy - 2), (cx + 42, cy + dy - 1), (cx + 43, cy + dy + 1), (cx + 32, cy + dy + 2)], col)
        cv.set(cx + 42, cy + dy, bel[1])
    cv.line(cx + 34, cy + 1, cx + 37, cy + 1, b[0])                               # the wide mouth between them
    for i in range(5):                                                             # gill slits on the underside
        cv.line(cx + 20 - i * 2, cy + 4, cx + 20 - i * 2, cy + 6, bel[3] if i % 2 else b[1])
    hd.soft_light(cv)
    cv = finish(cv, light=False)
    eye(cv, cx + 31, cy - 3)
    return cv


# ------------------------------------------------------------------ kelp forest residents
def lumpsucker(f):
    b = ramp("lump", "#7e9a4a", dark=2, light=2)
    cv = Canvas(11, 10)
    cv.ellipse(5, 5, 4, 3.6, b[2])
    for (x, y) in ((3, 3), (6, 2), (4, 6), (7, 5)):
        cv.set(x, y, b[3])                                                       # lumps
    t = (-1, 1)[f]
    cv.poly([(1.6, 5), (0, 3.5 + t * 0.5), (0, 6.5 + t * 0.5)], b[1])
    cv = finish(cv)
    cv.set(8, 4, EYE)
    return cv


def eggs():
    e = ramp("lump_eggs", "#ff9a6a", dark=2, light=2)
    cv = Canvas(7, 6)
    for (x, y, k) in ((1, 1, 3), (3, 1, 2), (5, 2, 3), (2, 3, 2), (4, 3, 3), (1, 4, 2), (3, 5, 3), (5, 4, 2)):
        cv.set(x, y, e[k])
    return shade.outline(cv, darken=2)


def wrasse(f):
    b = ramp("wrasse", "#3cb87a", dark=2, light=2)
    s = ramp("wrasse_s", "#3a8ce0", dark=1, light=1)
    y = ramp("wrasse_y", "#f2d64a", dark=1, light=1)
    cv = Canvas(13, 6)
    cv.ellipse(7, 3, 5, 1.8, b[2])
    cv.line(4, 2, 10, 2, s[1])
    cv.line(5, 4, 9, 4, y[1])
    t = (-1, 1)[f]
    cv.poly([(2.5, 3), (0, 1.5 + t * 0.5), (0, 4.5 + t * 0.5)], b[1])
    cv = finish(cv)
    cv.set(11, 2, EYE)
    return cv


def damselfish(f):
    """Garibaldi-style damsel: deep, bright orange body, tall soft fins, forked tail,
    a few iridescent blue flecks."""
    b = ramp("damsel", "#ff7a1a", dark=2, light=2)
    blue = (90, 200, 255)
    cv = Canvas(13, 10)
    cy = 5
    cv.ellipse(6.5, cy, 4.2, 3.2, b[2])
    cv.poly([(3.5, cy - 2.5), (6, cy - 4.6), (9, cy - 2.8)], b[1])          # soft dorsal
    cv.poly([(4.5, cy + 2.4), (6.5, cy + 4.4), (8, cy + 2.6)], b[1])        # anal fin
    t = (-1, 1)[f]
    cv.poly([(2.6, cy), (0, cy - 3 + t * 0.5), (1, cy + t * 0.3), (0, cy + 3 + t * 0.5)], b[1])   # forked tail
    cv.set(9, cy + 1, b[3])                                                  # cheek shine
    cv = finish(cv)
    cv.set(10, cy - 1, EYE)
    for (x, y) in ((5, 4), (7, 6), (4, 6)):
        cv.set(x, y, blue)
    return cv


def kelp_perch(f):
    """Silvery-olive schooling perch with a faint bar pattern."""
    b = ramp("perch", "#9aa878", dark=2, light=2)
    bar = ramp("perch_bar", "#6c7a52", dark=1, light=1)
    cv = Canvas(12, 6)
    cv.ellipse(6.5, 3, 4.4, 1.9, b[2])
    for x in (5, 7, 9):
        cv.set(x, 2, bar[1]); cv.set(x, 3, bar[1])
    cv.set(6, 0, b[1]); cv.set(7, 0, b[1])
    t = (-1, 1)[f]
    cv.poly([(2.4, 3), (0, 1.4 + t * 0.5), (0, 4.6 + t * 0.5)], b[1])
    cv = finish(cv)
    cv.set(10, 2, EYE)
    return cv


def dogfish(f):
    """Spotted catshark, ~40 px long. Frames 0-5 = sinuous swim (whole rear body waves,
    pectorals paddle); frame 6 = buried hump with just the eyes showing."""
    b = ramp("dogfish", "#b89a6a", dark=3, light=2)
    cv = Canvas(40, 17)
    cy = 8
    if f == SWIM:
        sand = ramp("dog_sand", "#e6a434", dark=2, light=2)
        cv.ellipse(20, 13, 17, 2.8, sand[2])
        for x in (7, 13, 19, 25, 30):
            cv.set(x, 12, sand[1])
        cv = finish(cv)
        cv.set(31, 12, EYE)
        cv.set(28, 12, EYE)
        return cv
    ph = f / SWIM * math.tau
    tail = math.cos(ph)                                                      # tail sweep toward/away from us
    cv.ellipse(19, cy + 1, 15, 3.4, b[2])
    cv.ellipse(20, cy + 3, 11, 1.2, b[3])                                   # pale belly
    cv.poly([(33, cy - 0.5), (39, cy + 1.8), (33, cy + 3.8)], b[2])          # snout
    cv.poly([(15, cy - 2), (18, cy - 5.5), (20, cy - 2)], b[1])              # 1st dorsal
    cv.poly([(8, cy - 1.5), (10, cy - 3.5), (11, cy - 1.5)], b[1])           # 2nd dorsal
    tl = 4 + 2.5 * abs(tail)                                                 # foreshortened caudal fin
    cv.poly([(6, cy + 1), (6 - tl, cy - 1.5), (6 - tl * 0.6, cy + 1.5), (6 - tl * 0.8, cy + 3)], b[1])
    pf = 2.0 * math.sin(ph)
    cv.poly([(23, cy + 3.5), (27, cy + 6.5 + pf), (21, cy + 4)], b[1])       # pectoral paddles
    for (x, y) in ((10, 8), (13, 10), (16, 7), (19, 9), (22, 7), (25, 9), (28, 7), (8, 10), (14, 8)):
        cv.set(x, y, b[0])                                                   # spots
    bend(cv, ph, 2.2, 30, k=0.2, power=1.2)
    cv = finish(cv)
    eye(cv, 33, cy)
    return cv


def rockfish(f):
    b = ramp("rockfish", "#b0503a", dark=3, light=2)
    m = ramp("rockfish_m", "#e0a070", dark=1, light=1)
    cv = Canvas(16, 11)
    cy = 6
    cv.ellipse(8, cy, 6, 3.4, b[2])
    for i, x in enumerate(range(4, 12, 2)):                                      # spiny dorsal
        cv.line(x, cy - 3, x, cy - 5 - (i % 2), m[1])
    cv.poly([(13, cy - 1), (15.5, cy + 0.5), (13, cy + 2.5)], b[1])              # big mouth
    t = (-1, 1)[f]
    cv.poly([(2.5, cy), (0, cy - 2 + t), (0, cy + 2 + t)], b[1])
    for (x, y) in ((6, 5), (9, 7), (11, 5), (7, 8)):
        cv.set(x, y, m[1])
    cv = finish(cv)
    cv.set(12, cy - 1, (255, 220, 120))
    return cv


def seabass(f):
    """Giant sea bass. Carangiform swim: head steady, rear third flexes, the big tail fin
    narrows and widens as it turns toward / away from us, pectorals and mouth work."""
    b = ramp("seabass", "#4a5a52", dark=3, light=2)
    belly = ramp("seabass_belly", "#a8a888", dark=1, light=1)
    cv = Canvas(40, 22)
    cy = 11
    ph = f / SWIM * math.tau
    tail = math.cos(ph)
    cv.ellipse(19, cy, 14, 5.6, b[2])
    cv.ellipse(20, cy + 3, 11, 2.0, belly[1])
    gape = 1.0 if f in (2, 3) else 0.0
    cv.poly([(31, cy - 2), (38, cy + 1), (31, cy + 4 + gape)], b[2])         # big head/mouth
    cv.line(32, cy + 1, 37, cy + 1 + int(gape), b[0])
    cv.poly([(13, cy - 5), (20, cy - 9), (24, cy - 5)], b[1])                # dorsal
    cv.poly([(15, cy + 5), (18, cy + 7.5), (21, cy + 5)], b[1])              # anal fin
    tl = 3.5 + 3 * abs(tail)                                                 # tail turns: narrow <-> broad
    th = 3.5 + 1.0 * abs(tail)
    cv.poly([(6, cy), (6 - tl, cy - th), (6 - tl * 0.55, cy), (6 - tl, cy + th)], b[1])
    pf = 1.6 * math.sin(ph + 1)
    cv.poly([(25, cy + 1), (21, cy + 3 + pf), (22, cy + 4.5 + pf), (26, cy + 3)], belly[0])   # pectoral
    cv.line(29, cy - 2, 29, cy + 3, b[1])                                    # gill cover
    for (x, y) in ((12, 9), (16, 8), (21, 10), (25, 8), (18, 12)):
        cv.set(x, y, b[1])                                                   # blotches
    bend(cv, ph, 1.4, 24, k=0.25)
    cv = finish(cv)
    eye(cv, 33, cy - 2)
    return cv


CRAB_COLS = {"red": "#e0603a", "sand": "#d8a860", "blue": "#5a7ad0", "orange": "#e8842c", "crimson": "#c42a2a",
             "pebble": "#a89070", "purple": "#7a4ab0", "rock": "#8a4430"}
CRAB_SIZES = {"s": 0.75, "m": 1.0, "l": 1.45}


def crab(f, col="red", size=1.0, speckle=False):
    """Crab: wide shell, two claws, legs alternate. Frame 2 = claws raised in threat."""
    b = ramp("crab_" + col, CRAB_COLS[col], dark=2, light=2)
    w = int(round(12 * size)) | 1
    h = int(round(9 * size)) + 1
    cv = Canvas(w, h)
    cx = w / 2 - 0.5
    shell_y = h * 0.55
    cv.ellipse(cx, shell_y, w * 0.32, h * 0.22, b[2])
    r = max(0.7, size * 1.1)
    raised = f == 2
    for sx in (-1, 1):
        ax = cx + sx * w * (0.44 if raised else 0.38)
        ay = max(r * 0.8, h * 0.08) if raised else max(0.6, shell_y - h * 0.3)
        cv.line(round(cx + sx * w * 0.2), round(shell_y), round(ax), round(ay + r), b[1])            # arm
        cv.ellipse(ax, ay, r * (1.25 if raised else 1.0), r * 0.85, b[3])                             # pincer
        if raised:
            cv.set(round(ax + sx * r), round(ay - r * 0.6), b[3])                                    # open jaw
    legs = 3 if size < 1.2 else 4
    for i in range(legs):
        lift = (i + f) % 2 if not raised else 0
        for sx in (-1, 1):
            x0 = cx + sx * (w * 0.12 + i * w * 0.06)
            x1 = cx + sx * (w * 0.3 + i * w * 0.05)
            cv.line(round(x0), round(shell_y + 1), round(x1), h - 1 - lift, b[1])
    if speckle:                                                              # pebble camouflage
        rnd = random.Random(int(size * 10))
        grey = ramp("crab_grey", "#8a8a8e", dark=1, light=1)
        for _ in range(int(w * 0.8)):
            x = cx + rnd.uniform(-w * 0.28, w * 0.28)
            y = shell_y + rnd.uniform(-h * 0.18, h * 0.18)
            cv.set(round(x), round(y), grey[rnd.randrange(3)])
    cv = finish(cv)
    ey = int(round(shell_y - h * 0.2))
    cv.set(int(cx - size), ey, EYE); cv.set(int(cx + 1 + size), ey, EYE)
    return cv


def hermit(f):
    """Hermit crab in a spiral shell. Frame 2 = withdrawn into the shell."""
    sh = ramp("hermit_shell", "#d8b48a", dark=3, light=2)
    body = ramp("hermit_body", "#e0603a", dark=2, light=2)
    cv = Canvas(14, 12)
    cv.ellipse(6, 6, 5.5, 4.6, sh[2])
    for i, (x, y) in enumerate(((6, 6), (5, 4), (7, 3), (9, 5), (8, 8), (4, 8))):   # spiral whorl
        cv.set(x, y, sh[0 if i % 2 else 1])
    cv.ellipse(4, 4, 2, 1.4, sh[3])
    if f != 2:
        lift = f % 2
        cv.ellipse(11, 7, 2.2, 2, body[2])
        cv.ellipse(12.5, 5.5, 1.4, 1.2, body[3])                             # big claw
        for x in (8, 10, 12):
            cv.line(x, 9, x + (1 if x > 9 else -1), 11 - (lift if x == 10 else 0), body[1])
    else:
        cv.ellipse(10, 8, 1.4, 1.2, body[1])                                 # claw plugging the opening
    cv = finish(cv)
    if f != 2:
        cv.set(12, 4, EYE)
    return cv


GIANT_HERMIT_FRAMES = 7


def giant_hermit(f):
    """Giant Hermit Crab (48 x 36, faces right): a huge barnacled conch with a glowing anemone
    growing on it, orange-red legs and one enormous crusher claw. Frames 0-3 walk, 4 claw raised
    (the tell), 5 claw snapped out, 6 withdrawn into the shell (its claw plugging the mouth)."""
    sh = ramp("ghermit_shell", "#c8a07a", dark=3, light=2)
    body = ramp("ghermit_body", "#d8502e", dark=2, light=2)
    barn = ramp("ghermit_barnacle", "#9aa4a8", dark=2, light=1)
    anem = ramp("ghermit_anemone", "#c058d8", dark=1, light=2)
    cv = Canvas(48, 36)
    shelled = f == 6
    lift = f % 2 if f < 4 else 0
    sx, sy = 19, 18                                             # the conch
    if not shelled:                                             # legs first (behind the shell's rim)
        for i, x in enumerate((24, 29, 34)):
            up = (lift if i % 2 == 0 else 1 - lift) * 2
            cv.line(x, 26, x + 3, 30 - up, body[1])
            cv.line(x + 3, 30 - up, x + 4, 34 - up, body[0])
    cv.ellipse(sx, sy, 16, 12.5, sh[2])
    cv.ellipse(sx - 3, sy - 4, 11, 7, sh[3])
    cv.ellipse(sx - 7, sy - 7, 5, 3.5, sh[4])
    for k in range(5):                                          # the spiral whorl, coiling in to the tip
        a = k * 1.3
        r = 12 - k * 2.2
        cv.ellipse(sx - 2 + math.cos(a) * r * 0.5, sy + math.sin(a) * r * 0.35, r * 0.75, r * 0.5, sh[1], fill=False)
    cv.poly([(4, 12), (0, 8), (3, 16)], sh[3])                  # the spire point
    cv.ellipse(30, 22, 5, 6, (40, 22, 18))                      # the shell's dark mouth
    for (bx, by) in ((10, 10), (14, 8), (20, 7), (8, 20), (25, 12)):   # barnacles
        cv.ellipse(bx, by, 1.6, 1.3, barn[2])
        cv.set(bx, by, barn[0])
    for k in range(6):                                          # an anemone growing on top, glowing
        tx = 14 + k * 1.6
        cv.line(round(tx), 6, round(tx - 2 + k * 0.8), 1 + (k % 2), anem[2 + k % 2], emit=0.6)
    cv.ellipse(18, 6, 3.5, 1.5, anem[1])
    if shelled:
        cv.ellipse(30, 22, 4, 5, body[1])                       # the big claw plugging the mouth
        cv.ellipse(31, 20, 2.5, 2, body[3])
        return finish(cv)
    cv.ellipse(33, 22, 5, 4, body[2])                           # the body peeking out
    cv.line(35, 18, 36, 13, body[1])                            # eye stalks
    cv.line(37, 18, 39, 14, body[1])
    cv.set(36, 12, EYE)
    cv.set(39, 13, EYE)
    cv.ellipse(38, 25, 3, 2, body[3])                           # the small claw
    if f == 4:                                                  # crusher raised high: the tell
        cv.line(36, 20, 40, 12, body[1])
        cv.ellipse(42, 9, 5, 4, body[2])
        cv.poly([(44, 6), (47, 3), (46, 8)], body[3])
        cv.poly([(44, 11), (47, 13), (45, 9)], body[1])
    elif f == 5:                                                # snapped out forward
        cv.line(36, 22, 41, 22, body[1])
        cv.ellipse(43, 22, 5, 4.2, body[2])
        cv.poly([(45, 18), (48, 20), (46, 22)], body[3])
        cv.poly([(45, 26), (48, 24), (46, 22)], body[1])
    else:                                                       # carried low as it walks
        cv.ellipse(40, 27, 5, 4, body[2])
        cv.ellipse(42, 25, 2.5, 1.8, body[3])
        cv.line(44, 27, 47, 26, body[1])
    return finish(cv)


def lionfish(f):
    """Lionfish: maroon/cream banded body, huge striped fan pectorals that open and close,
    tall venomous dorsal spines that sway. 6-frame cycle."""
    red = ramp("lion_red", "#b8342c", dark=2, light=2)
    cream_ = ramp("lion_cream", "#f2dcc4", dark=1, light=1)
    finr = ramp("lion_fin", "#d0604a", dark=2, light=2)
    cv = Canvas(40, 30)
    cx, cy = 20, 15
    ph = f / SWIM * math.tau
    fan = 0.75 + 0.25 * math.sin(ph)                                         # pectorals open/close
    # pectoral fan: feathery rays from behind the head sweeping back/down
    for i in range(8):
        a = math.radians(110 + i * 14 * fan)
        L = 13 + (i % 2) * 2
        x1, y1 = cx + 2 + math.cos(a) * L, cy + 2 + math.sin(a) * L * 0.8
        cv.line(cx + 2, cy + 2, round(x1), round(y1), finr[2] if i % 2 else cream_[1])
        cv.set(round(x1), round(y1), red[3])
    # dorsal spines (venomous), each sways with a phase lag
    for i in range(7):
        bx = cx - 6 + i * 2.2
        sway = 1.5 * math.sin(ph - i * 0.6)
        L = 11 - abs(i - 2) * 1.1
        cv.line(round(bx), cy - 3, round(bx - 2 + sway), round(cy - 3 - L), cream_[1] if i % 2 else red[1])
    # body with bands
    cv.ellipse(cx, cy, 9, 4.2, red[2])
    for k, x in enumerate(range(cx - 8, cx + 9, 3)):
        for y in range(cy - 4, cy + 5):
            if cv.get(x, y)[3]:
                cv.set(x, y, cream_[1])
                if cv.get(x + 1, y)[3] and k % 2:
                    cv.set(x + 1, y, cream_[2])
    cv.poly([(cx + 8, cy - 2), (cx + 13, cy + 0.5), (cx + 8, cy + 3)], red[2])                  # head
    cv.set(cx + 12, cy - 2, finr[3]); cv.set(cx + 13, cy - 3, finr[3])                         # tentacle "brows"
    t = 2.0 * math.cos(ph)
    cv.poly([(cx - 9, cy), (cx - 15, cy - 4 + t * 0.4), (cx - 14, cy + t * 0.3), (cx - 15, cy + 4 + t * 0.4)], finr[1])
    for i in range(3):                                                        # anal fin spines
        cv.line(cx - 3 + i * 2, cy + 4, cx - 5 + i * 2, cy + 8, cream_[1])
    bend(cv, ph, 1.0, 26, k=0.3)
    cv = finish(cv)
    eye(cv, cx + 10, cy - 1)
    return cv


def clownfish(f):
    o = ramp("clown", "#ff7a1a", dark=2, light=2)
    cv = Canvas(11, 7)
    cy = 3
    cv.ellipse(6, cy, 4, 2.4, o[2])
    cv.poly([(4, 0.6), (6, 0), (8, 0.8), (7, 1.2)], o[1])                   # dorsal
    t = (-1, 1)[f]
    cv.poly([(2.4, cy), (0, cy - 2 + t * 0.5), (0, cy + 2 + t * 0.5)], o[1])
    white = (248, 248, 244)
    blk = (24, 20, 26)
    for x in (4, 7, 2):                                                       # three white bands
        for y in range(0, 7):
            if cv.get(x, y)[3]:
                cv.set(x, y, white)
    cv = finish(cv)
    for x in (3, 5, 8):
        for y in range(1, 6):
            if cv.get(x, y)[:3] == tuple(o[1]) or cv.get(x, y)[:3] == tuple(o[2]):
                if cv.get(x + (1 if x in (3, 6) else -1), y)[:3] == white:
                    cv.set(x, y, blk)
    cv.set(9, 2, EYE)
    return cv


def stonefish(f):
    """Stonefish: a lumpy warty blob mottled exactly like rust rock and pebbles. Frame 1 =
    gills flare (the only hint it is alive)."""
    rk = ramp("stone_r", "#9c5430", dark=3, light=2)
    peb = [ramp("stone_p1", "#e0803c", dark=1, light=1), ramp("stone_p2", "#8a8a8e", dark=1, light=1),
           ramp("stone_p3", "#d4b080", dark=1, light=1)]
    cv = Canvas(18, 10)
    cv.ellipse(9, 6, 8, 3.6, rk[2])
    cv.ellipse(12, 5, 4, 3.4, rk[2])
    rnd = random.Random(9)
    for _ in range(16):                                                      # warts + pebble mottling
        x, y = rnd.uniform(2, 16), rnd.uniform(3, 9)
        if cv.get(round(x), round(y))[3]:
            pr = peb[rnd.randrange(3)]
            cv.set(round(x), round(y), pr[rnd.randrange(2)])
    for x in (4, 7, 10, 13):
        cv.set(x, 2 + (x % 3 == 0), rk[3])                                    # bumps on the back
    if f == 1:
        cv.line(10, 5, 10, 8, rk[0])                                          # gill flare
    cv.set(1, 6, rk[1]); cv.set(0, 5, rk[1]); cv.set(0, 7, rk[1])             # stubby tail
    cv = finish(cv)
    cv.set(14, 3, (230, 200, 120)); cv.set(15, 3, EYE)                        # upturned eye
    cv.set(17, 5, rk[0])
    return cv


def blenny(f):
    """Blenny: long-bodied rock-pool fish, big blunt head with eye on top and frilly cirri.
    Frames 0-1 swim, frame 2 = perched (body curled, head up, pectorals braced)."""
    b = ramp("blenny", "#b08a4e", dark=2, light=2)
    spot = ramp("blenny_s", "#6a5a34", dark=1, light=1)
    cv = Canvas(14, 8)
    if f == 2:
        cv.ellipse(6, 5, 5, 1.8, b[2])
        cv.ellipse(10, 3.6, 2.6, 2.2, b[2])                                  # head raised
        cv.line(1, 5, 0, 4, b[1])
        cv.poly([(8, 6), (10, 7.5), (7, 7)], b[1])                           # braced pectoral
        for x in (3, 5, 7):
            cv.set(x, 5, spot[1])
        cv = finish(cv)
        cv.set(11, 2, EYE); cv.set(11, 0, b[3]); cv.set(10, 0, b[3])          # cirri
        return cv
    cv.ellipse(6.5, 4, 5.6, 1.7, b[2])
    cv.ellipse(11, 3.6, 2.2, 2.0, b[2])
    cv.line(3, 2, 10, 2, b[1])                                                # long dorsal
    t = (-1, 1)[f]
    cv.poly([(1.2, 4), (0, 2.5 + t * 0.5), (0, 5.5 + t * 0.5)], b[1])
    for x in (3, 5, 7, 9):
        cv.set(x, 4 + (x % 4 == 1), spot[1])
    cv = finish(cv)
    cv.set(12, 2, EYE); cv.set(12, 0, b[3])
    return cv


STAR_COLS = {"orange": "#f0782c", "red": "#c8282e", "purple": "#8a3aa8", "brown": "#8a6a4a"}


STAR_FRAMES = 4


def seastar(f, col, r):
    """Big drifting sea star (player-sized). Five tapering arms with rows of bumps, pale
    tips, a patterned central disc; 4-frame cycle where each arm curls in turn."""
    c = ramp("star_" + col, STAR_COLS[col], dark=3, light=2)
    n = int(r * 2 + 5) | 1
    cv = Canvas(n, n)
    cx = cy = n / 2 - 0.5
    ph = f / STAR_FRAMES * math.tau
    arms = []
    for k in range(5):
        a = -math.pi / 2 + k * math.tau / 5
        curl = 0.18 * math.sin(ph + k * 1.3)
        L = r * (0.92 + 0.08 * math.sin(ph + k * 1.3 + 1))
        arms.append((a, curl, L))
        pts = []
        for i in range(9):                                   # one side out, other side back
            t = i / 8
            w = r * 0.30 * (1 - t) + 0.7
            aa = a + curl * t * t
            px, py = cx + math.cos(aa) * L * t, cy + math.sin(aa) * L * t
            pts.append((px + math.cos(aa + math.pi / 2) * w, py + math.sin(aa + math.pi / 2) * w))
        for i in range(8, -1, -1):
            t = i / 8
            w = r * 0.30 * (1 - t) + 0.7
            aa = a + curl * t * t
            px, py = cx + math.cos(aa) * L * t, cy + math.sin(aa) * L * t
            pts.append((px - math.cos(aa + math.pi / 2) * w, py - math.sin(aa + math.pi / 2) * w))
        cv.poly(pts, c[3])
    cv.ellipse(cx, cy, r * 0.38, r * 0.38, c[3])
    for a, curl, L in arms:                                  # ridge of bumps + pale tip down each arm
        for i in range(2, 9):
            t = i / 9
            aa = a + curl * t * t
            x, y = cx + math.cos(aa) * L * t, cy + math.sin(aa) * L * t
            cv.set(round(x), round(y), c[4] if i % 2 else c[2])
        aa = a + curl
        cv.set(round(cx + math.cos(aa) * L * 0.95), round(cy + math.sin(aa) * L * 0.95), c[5])
    for k in range(5):                                       # disc pattern
        a = -math.pi / 2 + k * math.tau / 5 + math.pi / 5
        cv.set(round(cx + math.cos(a) * r * 0.22), round(cy + math.sin(a) * r * 0.22), c[1])
    cv.set(round(cx), round(cy), c[1])
    return finish(cv)


URCHIN_COLS = {   # body, spike, tip
    "purple": ("#4a2266", "#6a3a92", "#c8a0e8"),
    "black": ("#1c1824", "#2c2638", "#7a7094"),
    "darkred": ("#5a161e", "#7c2228", "#e07068"),
    "brown": ("#46301e", "#664630", "#c8a070"),
}
URCHIN_SIZES = {"s": 5.0, "m": 6.5, "l": 8.0}       # large = half the player's height
MINI_URCHIN_R = 3.0                                 # mini urchins: Rocky Reef surface clusters


def urchin_body(col, r):
    """Urchin test (shell), drawn as a dome seen from the side: five pale ambulacral bands with
    rows of tube-foot pores curving over it, a darker underside, a rim of spine bosses. The
    spines themselves are drawn and animated in game (scripts/urchin.gd)."""
    c = ramp("urchin_" + col, URCHIN_COLS[col][0], dark=2, light=2)
    n = int(r * 2 + 3)
    cv = Canvas(n, n)
    cx = cy = n / 2 - 0.5
    cv.ellipse(cx, cy, r, r * 0.9, c[2])
    cv.ellipse(cx, cy + r * 0.35, r * 0.95, r * 0.55, c[1])                 # shaded underside
    for k in range(5):                                                       # ambulacral bands over the dome
        a0 = -math.pi / 2 + (k - 2) * 0.62
        for i in range(1, int(r * 1.6) + 1):
            t = i / (r * 1.6)
            a = a0 * (0.35 + 0.65 * t) + (-math.pi / 2) * (1 - t) * 0.65
            x, y = cx + math.cos(a) * r * t * 0.95, cy + math.sin(a) * r * t * 0.85
            cv.set(round(x), round(y), c[3] if i % 2 else c[4])
    for i in range(int(r * 2.2)):                                            # spine bosses round the rim
        a = math.pi + math.pi * i / max(1, int(r * 2.2) - 1)
        cv.set(round(cx + math.cos(a) * (r - 0.6)), round(cy + math.sin(a) * (r * 0.9 - 0.6)), c[3])
    cv.set(round(cx), round(cy - r * 0.55), c[4])                            # the apical disc catching light
    return finish(cv)


SPECIES = {
    # name: (frame fn, frames, manifest fields)
    "dolphin": (dolphin, DOLPHIN_FRAMES, dict(biome="reef", when="day", ai="traverse", disposition="friendly", hp=60, speed=70,
                swim_frames=DOLPHIN_FRAMES, fps=7, body=[16, 5], tilt=0.5,
                desc="Friendly dolphins: pods of 2-3 sweep across the reef in one direction, then leave.")),
    "sunfish": (sunfish, SWIM, dict(biome="reef", ai="cruise", disposition="friendly", hp=120, speed=9, band="upper",
                swim_frames=SWIM, fps=4, body=[18, 17], true_form="assets/creatures/sunfish_true.png",
                true_damage=600, true_wave=150,
                desc="Ocean sunfish: rare, enormous and slow, sculling its tall fins high in the water column. At noon "
                     "(12-1 PM) every sunfish becomes a true sunfish: a glowing golden sun that nothing can hurt. Touch "
                     "one and it pulses out a huge, fast wave in every direction (600 damage).")),
    "manta_ray": (manta_ray, MANTA_SWIM, dict(biome="reef", when="day", ai="cruise", disposition="friendly", hp=200, speed=14,
                band="upper", swim_frames=MANTA_SWIM, fps=3, body=[30, 10], drops=[["ray_whistle", 0.07, 1, 1]],
                desc="Manta ray: a huge, gentle blue-black ray with a white underside, twice the size of a bat ray. By "
                     "day it glides slowly through the upper water over every biome, beating its great wings. Passive.")),
    "lumpsucker": (lumpsucker, 2, dict(biome="kelp", ai="nester", disposition="friendly", hp=8, speed=18,
                   desc="Lumpsucker: lumpy little fish that builds an egg nest on a kelp frond, roams, then returns to it.")),
    "wrasse": (wrasse, 2, dict(biome="kelp", ai="school", disposition="friendly", hp=5,
               school={"count": [3, 5], "speed": 30, "jitter": 1.6, "span": [90, 60]},
               desc="Small wrasse: busy green-blue fish darting between kelp fronds in small groups.")),
    "damselfish": (damselfish, 2, dict(biome="kelp", ai="school", disposition="friendly", hp=5,
                   school={"count": [1, 2], "speed": 16, "jitter": 0.6, "span": [40, 30]},
                   desc="Orange damselfish (garibaldi): rare bright-orange loners or pairs guarding their own patch of kelp or rock.")),
    "kelp_perch": (kelp_perch, 2, dict(biome="kelp", ai="school", disposition="friendly", hp=5,
                   school={"count": [5, 9], "speed": 22, "jitter": 0.5, "span": [150, 70]},
                   desc="Kelp perch: silvery-olive schools gliding through the mid-water between the fronds.")),
    "dogfish": (dogfish, SWIM + 1, dict(biome="kelp", ai="bottom", disposition="friendly", hp=30, speed=30,
                buried_frame=SWIM, swim_frames=SWIM, fps=7, drops=[["sharkfin", 0.5, 1, 1]],
                desc="Dogfish: spotted bottom shark. Kicks up sand, buries itself, bursts away in a sand cloud when approached.")),
    "rockfish": (rockfish, 2, dict(biome="kelp", ai="territorial", disposition="passive", hp=30, damage=12, speed=34,
                 aggro_range=56, attack_range=10, attack_cooldown=1.3, contact_damage=8,
                 desc="Rockfish: spiny and territorial. Sits by its rock; touching it hurts, hitting it makes it defend its patch.")),
    "seabass": (seabass, SWIM, dict(biome="kelp", ai="cruise", disposition="friendly", hp=90, speed=40, band="open",
                swim_frames=SWIM, fps=6, flee=4.5, body=[12, 5], tilt=0.35,
                desc="Giant sea bass: big and slow, patrolling the open gaps in the forest.")),
}


for _c in ("red", "sand", "blue"):
    for _sz, _k in CRAB_SIZES.items():
        SPECIES[f"crab_{_c}_{_sz}"] = (
            (lambda f, c=_c, k=_k: crab(f, c, k)), 3,
            dict(biome="kelp", ai="crawler", disposition="friendly", hp=int(3 + 4 * _k), speed=int(16 + 10 * _k),
                 contact_damage=int(2 + 3 * _k),
                 group="crab", desc=f"{_c.title()} crab ({ {'s': 'small', 'm': 'medium', 'l': 'large'}[_sz] }): walks the "
                 "seabed and rocks, steps over ledges, pinches if you touch it, scuttles off when you come close, hides by rubble."))


ROCKY = dict(biome="rocky")
SPECIES.update({
    "lionfish": (lionfish, SWIM, dict(ROCKY, ai="", disposition="hostile", hp=45, damage=24, speed=42, aggro_range=110,
                 attack_range=14, attack_cooldown=0.8, contact_damage=22, swim_frames=SWIM, fps=5, body=[8, 5], tilt=0.25,
                 drops=[["poison_quill", 0.2, 1, 1]],
                 desc="Lionfish: big, banded and venomous. Notices you from far off and charges; its spines hit very hard. "
                      "By night the stronger black scorpionfish take their place on the Rocky Reef.")),
    "clownfish": (clownfish, 2, dict(ROCKY, ai="school", disposition="friendly", hp=4,
                  school={"count": [2, 4], "speed": 14, "jitter": 1.0, "span": [44, 26]},
                  desc="Clownfish: small orange-and-white groups circling rocks and pillar bases.")),
    "stonefish": (stonefish, 2, dict(ROCKY, ai="ambush", disposition="passive", hp=40, speed=40, contact_damage=22,
                  lunge=24, lunge_damage=26, lunge_speed=150, lunge_cd=2.4, venom=4.0, ground=True,
                  desc="Stonefish: camouflaged as a pebbly rock on the bottom. Come within 3 blocks and it bursts off the "
                       "seabed at you (26, and venom: 3 damage a second for 4 s); touching it is just as painful.")),
    "blenny": (blenny, 3, dict(ROCKY, ai="perch", disposition="friendly", hp=5, speed=40, ground=True, perch_frame=2, body=[3, 2],
               desc="Blenny: perches on rock tops, hops in short bursts, darts into crevices and peeks out.")),
    "rock_crab_orange": ((lambda f: crab(f, "orange", 1.0)), 3, dict(ROCKY, ai="crawler", temper="patrol", disposition="friendly",
                         hp=8, speed=20, contact_damage=6, group="rock_crab",
                         desc="Orange rock crab: the common crab, patrolling rock surfaces. Pinches when touched.")),
    "rock_crab_red": ((lambda f: crab(f, "crimson", 0.95)), 3, dict(ROCKY, ai="crawler", temper="aggressive", disposition="friendly",
                      hp=8, speed=30, contact_damage=8,
                      desc="Red crab: twitchy and aggressive; raises its claws and rushes you when you get close.")),
    "rock_crab_pebble": ((lambda f: crab(f, "pebble", 0.6, speckle=True)), 3, dict(ROCKY, ai="crawler", temper="still",
                         disposition="friendly", hp=3, speed=34, contact_damage=3,
                         desc="Pebble crab: tiny and speckled like the pebbles; sits still until you're right on it.")),
    "rock_crab_purple": ((lambda f: crab(f, "purple", 0.9)), 3, dict(ROCKY, ai="crawler", temper="hider", disposition="friendly",
                         hp=7, speed=26, contact_damage=5,
                         desc="Purple crab: unusual colouring; bolts into the nearest rock crevice when approached.")),
    "rock_crab_hermit": (hermit, 3, dict(ROCKY, ai="crawler", temper="hermit", disposition="friendly", hp=10, speed=8,
                         contact_damage=4, shell_frame=2,
                         desc="Hermit crab: trundles across the sand in a shell, withdraws into it when you come near.")),
    "giant_hermit": (giant_hermit, GIANT_HERMIT_FRAMES, dict(ROCKY, ai="giant_hermit", disposition="hostile", hp=900,
                     speed=24, notice=130, claw_damage=40, roll_damage=30, contact_damage=12, shell_k=0.1, fps=6,
                     reach=26, found="Rocky Reef sand, once the Dark Goliath is beaten", drops=[["crab_meat", 1.0, 3, 6]], only_drops=True,
                     desc="Giant Hermit Crab: a hermit crab the size of a boulder, living in a barnacled conch with an "
                          "anemone growing on it. It snaps a huge crusher claw at anything close; hurt it and it pulls "
                          "into its shell (taking only a tenth of the damage), then rolls at you before popping back "
                          "out. Found on the Rocky Reef's sand once the Dark Goliath is gone.")),
    "rock_crab_large": ((lambda f: crab(f, "rock", 1.9)), 3, dict(ROCKY, ai="crawler", temper="territorial", disposition="friendly",
                        hp=30, speed=22, contact_damage=14,
                        desc="Large rock crab: big and territorial; raises its claws and chases you off its boulder.")),
})
for _c in STAR_COLS:
    for _sz, _r in (("m", 11.0), ("l", 15.0)):
        SPECIES[f"seastar_{_c}_{_sz}"] = ((lambda f, c=_c, r=_r: seastar(f, c, r)), STAR_FRAMES, dict(
            ROCKY, ai="drift", disposition="friendly", hp=int(_r), speed=6, group="seastar", swim_frames=STAR_FRAMES,
            fps=1.6, body=[_r * 0.5, _r * 0.5],
            desc=f"{_c.title()} sea star: big as you are, drifting and slowly turning through open water, arms rippling."))


def build():
    out, entries = {}, []
    for name, (fn, n, extra) in SPECIES.items():
        cv = sheet([fn(i) for i in range(n)])
        out[name] = cv
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=n,
                            behaviour=extra["ai"], **({"drops": []} | extra)))
    for c, (bc, sc, tc) in URCHIN_COLS.items():
        for sz, r in URCHIN_SIZES.items():
            for fl in (False, True):
                name = f"urchin_{'float_' if fl else ''}{c}_{sz}"
                if not fl:
                    out[name] = urchin_body(c, r)
                EXPORT[name] = f"game/assets/creatures/urchin_{c}_{sz}.png"
                entries.append(dict(name=name, category="creature", file=f"assets/creatures/urchin_{c}_{sz}.png",
                    frames=1, ai="urchin", behaviour="urchin", drops=[["urchin_flesh", 1.0, 1, 1], ["urchin_spike", 1.0, 1, 1], ["spiky_mace", 0.04, 1, 1]], biome="rocky", disposition="friendly",
                    hp=int(6 + r * 3), speed=5 if fl else 0, radius=r, spike_len=round(r * 1.5 + 8, 1),
                    spikes=int(14 + r * 2.5), spike_col=sc, tip_col=tc, contact_damage=int(9 + r * 2.2),
                    floating=fl, group="urchin_float" if fl else "urchin",
                    desc=(f"{'Floating' if fl else 'Seabed'} sea urchin ({c}, {sz}): long spines pulse in and out; touching "
                          "extended spines hurts. Hit it with melee while the spines are pulled in." +
                          (" Drifts slowly through open water, rising and sinking." if fl else "") +
                          (" At night on the Rocky Reef surface there are far more of them, and they "
                           + ("drift" if fl else "creep") + " slowly toward you."))))
    for c, (bc, sc, tc) in URCHIN_COLS.items():                # mini urchins: small, in clusters on the rocks
        name = f"urchin_mini_{c}"
        out[name] = urchin_body(c, MINI_URCHIN_R)
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=1, ai="urchin",
            behaviour="urchin", drops=[["urchin_spike", 0.5, 1, 1], ["spiky_mace", 0.04, 1, 1]], biome="rocky", disposition="friendly", hp=8, speed=0,
            radius=MINI_URCHIN_R, spike_len=5.5, spikes=14, spike_col=sc, tip_col=tc, contact_damage=12, floating=False,
            group="urchin_mini",
            desc=f"Mini sea urchin ({c}): a thumb-sized urchin that grows in clusters of 3-6 on the ledges and boulders of "
                 "the Rocky Reef. Short spines that still sting (12): pick your way past them, don't just swim through."))
    out["lump_eggs"] = eggs()
    EXPORT["lump_eggs"] = "game/assets/creatures/lump_eggs.png"
    entries.append(dict(name="lump_eggs", category="fx", file="assets/creatures/lump_eggs.png",
                        desc="Lumpsucker egg nest, attached to a kelp frond; falls when the kelp breaks."))
    write_manifest("assets/creatures/fauna.json", tag(entries))
    items = list(out.values())
    W = sum(c.w + 3 for c in items) + 4
    LH = max(c.h for c in items) + 2
    lin = Canvas(W, LH)
    x = 2
    for c in items:
        lin.paste(c, x, LH - 1 - c.h)
        x += c.w + 3
    out["fauna_lineup"] = lin
    big = [out[n] for n in ("dolphin", "lionfish", "seabass", "dogfish")]
    bf = Canvas(max(c.w for c in big) + 4, sum(c.h + 3 for c in big) + 2)
    y = 2
    for c in big:
        bf.paste(c, 2, y)
        y += c.h + 3
    out["bigfish_frames"] = bf
    return out
