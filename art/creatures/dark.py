"""Dark Caverns creatures -> game/assets/creatures/<name>.png + dark.json.
Sheets face right; frames side by side. Everything down here is hostile (alfonsino only once
provoked) and most of it glows: in the dark only the glow shows.

  gulper_eel        (predator.gd eel)       a black whip of an eel with a huge pelican mouth and a
                    glowing pink tail-tip lure; slides in, gulps (bites), backs off, comes again.
  lanternshark      (predator.gd hunter)    a small black shark, its belly and flanks dotted with blue
                    glowing photophores; hunts in twos and threes.
  loosejaw          (predator.gd ambusher)  a small black barracuda-like dragonfish with a long open
                    lower jaw and a glowing red cheek light; hangs still, then darts in and snaps.
  strawberry_squid  (predator.gd squid)     a small red squid speckled with glowing spots, one huge eye
                    and one small. Keeps its distance; if you come within 3 tiles it shoots a cloud
                    of ink (ink_cloud.gd: hurts while you're in it and leaves you Inked - your glow
                    snuffed out for 3 s) and jets away. Touching it hurts too.
  deep_angler       (predator.gd ambusher)  a big-headed black anglerfish with needle teeth and a
                    bright lure on a rod: it lights up the dark around it (light_k).
  alfonsino         (predator.gd shoal)     small red big-eyed fish in schools of 3-5; harmless until
                    you hit one, then the school bites.
  dark_goliath      (dark_goliath.gd)       boss #3: a giant grouper guarding its eggs in the grouper nests
                    (world.gd _dark_nests, grouper_nest.gd); fades in face-on (dark_goliath_front.png)
                    when a clutch is broken. Every hit leaves you Inked 1 s.
  dark_grouper_baby (creature.gd hover)     little dark groupers circling a nest's eggs (roam); scatter
                    when hit. Only breaking the eggs wakes the Goliath.
  dark_grouper_ally (not a creature entry)  the medium dark grouper of the Grouper Egg minion (ally.gd).
Frilled sharks (night.py) and ghost lice (wrecks_under.py) also live down here (spawns.txt [dark]).
No drops beyond the usual: every fish 1 fish guts, everything that glows biog (game_state.gd).
"""
import math

from art.creatures import sharks
from pixelkit import Canvas, ramp
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag

from art.creatures.fauna import bend, finish, sheet, eye, EYE
from art.creatures.arctic import body_fill

EXPORT = {}
REVIEW = ["dark_lineup"]
D = dict(biome="dark")
PINK = (255, 120, 190)
BLUE = (110, 200, 255)
RED = (255, 70, 60)
WHITE = (240, 240, 232)


# ---------------------------------------------------------------- gulper eel
GULP_SWIM = 6


def gulper_eel(f):
    """Gulper (pelican) eel: a long thin black body tapering to a whip of a tail ending in a
    glowing pink lure, and a head that is nearly all mouth: long thin jaws hinged far back,
    always hanging open on a dark stretchy membrane, needle teeth along the rims, a tiny eye
    right at the snout. 0-5 swim (a wave runs down the body, the jaw breathes), 6 gulp (the
    jaws gape their widest)."""
    b = ramp("gulper", "#2a2630", dark=2, light=2)
    pouch = ramp("gulper_pouch", "#4a3a48", dark=2, light=1)
    inside = (26, 8, 20)
    cv = Canvas(50, 28)
    cy = 11.0
    gulp = f == GULP_SWIM
    ph = (f % GULP_SWIM) / GULP_SWIM * math.tau
    x0, x1 = 2, 28
    mid = []
    for x in range(x0, x1 + 1):
        t = (x - x0) / (x1 - x0)                                     # 0 tail .. 1 head
        amp = 3.2 * (1.0 - t) ** 1.1 if not gulp else 1.0 * (1.0 - t)
        y = cy + math.sin(ph + t * 8.0) * amp
        r = 0.2 + 2.0 * min(1.0, t * 1.5)
        mid.append((x, y, r))
    for x, y, r in mid:
        for yy in range(round(y - r), round(y + r) + 1):
            cv.set(x, yy, b[3] if yy < y - r * 0.3 else b[2])
    hy = mid[-1][1]
    hx = 27                                                          # the jaw hinge, far back
    gape = 12.5 if gulp else 9.0 + 1.2 * math.sin(ph)
    tipx = 46 if gulp else 47
    lo = (tipx - 1, hy + gape)                                       # lower jaw tip
    cv.poly([(hx + 1, hy + 0.5), (tipx + 1, hy - 1), lo], inside)                    # the mouth: a V from the hinge
    cv.poly([(hx - 1, hy - 2.5), (tipx - 4, hy - 3.2), (tipx + 2, hy - 2.2), (tipx + 2, hy - 0.8),
             (hx + 2, hy + 0.6)], b[2])                              # upper jaw: a long thin plate
    cv.poly([(hx, hy + 1), lo, (lo[0] + 1, lo[1] + 1.4), (hx + 1, hy + 3)], b[3])   # lower jaw rod
    cv = finish(cv)
    for k in (2, 4):                                                 # the membrane's stretched folds
        t = k / 6
        cv.line(round(hx + 2 + (tipx - hx) * t * 0.9), round(hy), round(hx + (lo[0] - hx) * t),
                round(hy + (lo[1] - hy) * t), pouch[1])
    for x in range(hx + 6, tipx, 4):                                 # needle teeth along both rims
        cv.set(x, round(hy), WHITE)
        t = (x - hx) / (lo[0] - hx)
        cv.set(x, round(hy + (lo[1] - hy) * t) - 1, WHITE)
    cv.set(tipx, round(hy - 2.5), (210, 210, 230))                   # tiny eye at the snout
    cv.set(tipx - 1, round(hy - 2.5), (20, 16, 24))
    tx, ty, _ = mid[0]
    cv.set(tx - 1, round(ty), PINK, 1.0)                             # glowing tail lure
    cv.set(tx, round(ty), PINK, 1.0)
    cv.set(tx - 1, round(ty) - 1, (255, 200, 230), 0.8)
    return cv


# ---------------------------------------------------------------- lanternshark
LS_SWIM = 6


def lanternshark(f):
    """Lanternshark: a small slim black shark, a pointed snout, two spined dorsals, and rows of
    blue glowing photophores along its belly and a stripe on each flank. 0-5 swim, 6 bite."""
    b = ramp("lanternshark", "#262a36", dark=2, light=2)
    bel = ramp("lanternshark_belly", "#343c4c", dark=1, light=1)
    cv = Canvas(28, 11)
    cy = 5
    bite = f == LS_SWIM
    ph = (f if not bite else 0) / LS_SWIM * math.tau
    body_fill(cv, 5, 23, cy, lambda t: 0.8 + 2.4 * math.sin(min(1.0, t * 1.1) * math.pi * 0.65) ** 0.9,
              b[1], b[2], bel[1])
    cv.poly([(21, cy - 1.5), (27, cy + 0.5), (21, cy + 2.2)], b[2])                       # pointed snout
    t = math.cos(ph)
    cv.poly([(6, cy), (1, cy - 4 + t), (3, cy + 0.5), (1.5, cy + 2.5 + t * 0.5)], b[1])     # tail (upper lobe long)
    cv.poly([(15, cy - 2), (16, cy - 5), (18, cy - 2)], b[1])                               # 1st dorsal
    cv.poly([(9, cy - 1.5), (10, cy - 4), (11.5, cy - 1.5)], b[1])                          # 2nd dorsal
    cv.poly([(17, cy + 2), (14, cy + 4.5 + t * 0.4), (16, cy + 2)], b[1])                  # pectoral
    bend(cv, ph if not bite else 0, 0.9, 19, k=0.25)
    cv = finish(cv)
    if bite:
        cv.line(22, cy + 2, 26, cy + 3, (30, 10, 16))
        cv.set(25, cy + 2, WHITE)
    else:
        cv.line(22, cy + 2, 25, cy + 2, (30, 10, 16))
    cv.set(22, cy - 1, (120, 220, 255), 0.9)                                                  # eye shine
    for x in range(8, 22, 2):                                                                 # belly photophores
        cv.set(x, cy + 2, BLUE, 1.0)
    for x in range(11, 19, 3):                                                                # flank stripe
        cv.set(x, cy, (80, 160, 240), 0.7)
    return cv


# ---------------------------------------------------------------- loosejaw
LJ_SWIM = 6


def loosejaw(f):
    """Stoplight loosejaw: a slim black dragonfish (a small barracuda shape) with a huge open
    lower jaw and no floor to its mouth, fangs at the tips, a glowing red light under the eye
    and a fainter green one behind it. 0-5 swim, 6 dash (rigid, jaw shut), 7 bite (jaw dropped)."""
    b = ramp("loosejaw", "#1e1a24", dark=2, light=2)
    cv = Canvas(34, 13)
    cy = 6
    dash = f == LJ_SWIM
    bite = f == LJ_SWIM + 1
    ph = (f if f < LJ_SWIM else 0) / LJ_SWIM * math.tau
    body_fill(cv, 5, 26, cy, lambda t: 0.7 + 2.0 * math.sin(min(1.0, t * 1.05) * math.pi * 0.6) ** 0.8,
              b[1], b[2], b[2])
    cv.poly([(25, cy - 2), (31, cy - 1), (30, cy + 0.5), (25, cy + 1)], b[2])              # head / upper jaw
    drop = 4 if bite else (0 if dash else 2)
    cv.line(25, cy + 1, 32, cy + 1 + drop, b[3])                                            # the loose lower jaw
    cv.line(25, cy + 2, 31, cy + 2 + drop, b[1])
    tl = 3.5 + (0 if dash else 1.2 * abs(math.cos(ph)))
    cv.poly([(6, cy), (6 - tl, cy - 3), (6 - tl * 0.4, cy), (6 - tl, cy + 3)], b[1])       # tail
    cv.poly([(9, cy - 1.5), (11, cy - 4), (12, cy - 1.5)], b[1])                            # dorsal (far back)
    cv.poly([(9, cy + 1.5), (11, cy + 4), (12, cy + 1.5)], b[1])                            # anal fin
    if not dash:
        bend(cv, ph, 1.2, 20, k=0.22)
    cv = finish(cv)
    cv.set(31, cy - 1, WHITE)                                                                # fang tips
    cv.set(32, cy + 1 + drop, WHITE)
    cv.set(28, cy - 1, (200, 200, 210))                                                     # eye
    cv.set(27, cy + 1, RED, 1.0)                                                             # the red cheek light
    cv.set(26, cy + 1, (255, 140, 110), 0.8)
    cv.set(23, cy, (110, 255, 150), 0.6)                                                     # faint green one
    return cv


# ---------------------------------------------------------------- strawberry squid
SQ_SWIM = 4


def strawberry_squid(f):
    """Strawberry squid (cockeyed squid): a small strawberry-red squid, mantle pointing forward
    (it jets mantle-first), speckled with glowing white-blue spots; one huge bulging eye and
    one small one; arms trailing behind. 0-3 swim (the arms flutter), 4 jet (arms pressed
    together, mantle squeezed)."""
    r = ramp("strawberry", "#c42a3a", dark=2, light=2)
    cv = Canvas(26, 13)
    cy = 6
    jet = f == SQ_SWIM
    ph = (f if not jet else 0) / SQ_SWIM * math.tau
    squeeze = 0.8 if jet else 1.0
    cv.ellipse(17, cy, 6.5, 3.6 * squeeze, r[2])                                           # mantle
    cv.poly([(22, cy - 2.5 * squeeze), (25, cy), (22, cy + 2.5 * squeeze)], r[2])          # pointed tip
    cv.poly([(22, cy - 2), (24, cy - 4), (25, cy - 1)], r[1])                              # fins
    cv.poly([(22, cy + 2), (24, cy + 4), (25, cy + 1)], r[1])
    cv.ellipse(10, cy, 2.6, 2.4, r[2])                                                     # head
    for i in range(5):                                                                     # trailing arms
        ay = cy + (i - 2) * (0.6 if jet else 1.3)
        for x in range(1, 9):
            wob = 0.0 if jet else math.sin(ph + x * 0.7 + i) * 0.7 * (9 - x) / 8
            cv.set(x, round(ay + wob + (i - 2) * (8 - x) * (0.02 if jet else 0.12)), r[1] if i % 2 else r[2])
    cv = finish(cv)
    for (x, y) in ((14, cy - 2), (17, cy - 1), (20, cy - 2), (15, cy + 1), (19, cy + 2), (22, cy), (12, cy + 2),
                   (18, cy + 1), (16, cy - 3)):
        cv.set(x, y, (210, 235, 255), 0.85)                                                # glowing speckles
    eye(cv, 10, cy - 1, big=True)                                                          # the huge eye
    cv.set(11, cy + 2, (230, 230, 220))                                                    # ... and the small one
    cv.set(11, cy + 1, EYE)
    return cv


# ---------------------------------------------------------------- deep angler
ANG_SWIM = 4


def deep_angler(f):
    """Deep angler: a big, lumpy black anglerfish. A huge head with a jutting underbite, the jaw
    crammed with long crooked fangs that poke out even when it is shut, warty skin pitted with
    pale tubercles, a ragged crest of spines, a small sunken eye that glows a sickly white, a
    gill slit, ragged fins, and a thick rod from its brow to a bright frilled lure. 0-3 hover
    (fins, jaw and lure bob), 4 dash (rod back, jaws shut), 5 bite (jaws wide open)."""
    import random as _r
    b = ramp("angler", "#24202a", dark=2, light=2)
    inside = (30, 6, 16)
    cv = Canvas(36, 28)
    cy = 17
    dash = f == ANG_SWIM
    bite = f == ANG_SWIM + 1
    ph = (f if f < ANG_SWIM else 0) / ANG_SWIM * math.tau
    sw = math.sin(ph)
    cv.poly([(6, cy - 2), (0, cy - 6 + sw), (2, cy - 1), (0, cy + 1), (2, cy + 2), (0, cy + 6 + sw),
             (6, cy + 3)], b[1])                                                            # ragged tail
    for i, x in enumerate(range(8, 16, 2)):                                                 # ragged crest of spines
        cv.line(x, cy - 7, x - 1, cy - 10 - (i % 2) * 2 + round(sw * 0.5), b[1])
    cv.ellipse(15, cy, 10.5, 8, b[2])                                                       # huge head / body
    cv.ellipse(13, cy - 3, 7.5, 4, b[3])                                                    # domed back
    gape = 10 if bite else (1.0 if dash else 5.0 + 0.8 * sw)
    lj = (31, cy - 1 - gape * 0.35)                                                         # underbite: the lower jaw juts past
    cv.poly([(16, cy), (29, cy - 3), (lj[0], lj[1] + gape * 0.2 + 1.5), (30, cy + 3 + gape),
             (18, cy + 5 + gape * 0.6)], inside)                                            # the maw
    cv.poly([(15, cy - 1), (28, cy - 4), (29, cy - 2.5), (17, cy + 1)], b[3])               # upper lip
    cv.poly([(17, cy + 4 + gape * 0.5), (30, cy + 2 + gape), (lj[0] + 1, cy + 2.5 + gape),
             (31, cy + 4.5 + gape), (18, cy + 7 + gape * 0.5)], b[2])                       # heavy lower jaw
    cv.poly([(11, cy + 5), (7, cy + 9 + math.sin(ph + 1)), (10, cy + 9.5), (13, cy + 6)], b[1])   # ragged pectoral
    cv = finish(cv)
    rnd = _r.Random(13)
    for _ in range(26):                                                                     # warts and pits
        x, y = rnd.uniform(6, 25), rnd.uniform(cy - 7, cy + 6)
        c = cv.get(round(x), round(y))
        if c[3] and c[:3] != inside and sum(c[:3]) < 260:
            cv.set(round(x), round(y), b[4] if rnd.random() < 0.55 else b[0])
    for x in range(7, 15, 2):                                                               # lateral line
        cv.set(x, cy + 1 + (x % 4 == 1), b[4])
    cv.line(14, cy - 2, 14, cy + 3, b[0])                                                   # gill slit
    cv.line(18, round(cy + 4 + gape * 0.5), 31, round(cy + 2.5 + gape), b[4])              # the lower jaw's lip
    cv.line(16, cy, 28, cy - 3, b[4])                                                       # the upper lip
    fang = WHITE
    up = [(19, 4), (22, 2), (25, 5), (28, 3)]                                               # long crooked fangs
    for x, L in up:
        y0 = round(cy - 4 + (29 - x) * 0.25)
        for k in range(L):
            cv.set(x + (1 if k == L - 1 and x % 4 == 0 else 0), y0 + 1 + k, fang)
    lo = [(20, 5), (23, 3), (26, 6), (29, 3), (31, 5)]
    for x, L in lo:
        y0 = round(cy + 3 + gape - (x - 18) * 0.15)
        for k in range(L):
            cv.set(x - (1 if k == L - 1 and x % 4 == 1 else 0), y0 - 1 - k, fang)
    cv.set(21, cy - 6, (40, 30, 40))                                                        # sunken socket
    cv.set(22, cy - 6, (40, 30, 40))
    cv.set(20, cy - 5, (232, 236, 214), 0.7)                                                # sickly glowing eye
    cv.set(21, cy - 5, (14, 10, 16))
    cv.set(22, cy - 5, (232, 236, 214), 0.7)
    cv.set(21, cy - 4, (180, 186, 160), 0.4)
    bob = sw * 1.2
    pts = []                                                                                # the rod, from the brow
    for i in range(11):
        t = i / 10
        x = 17 + (13 if not dash else 6) * t
        y = cy - 8 - 9 * math.sin(t * math.pi * 0.85) + (bob * t)
        pts.append((x, y))
    for i, (x, y) in enumerate(pts):
        cv.set(round(x), round(y), (78, 70, 88))
        if i < 3:
            cv.set(round(x), round(y) + 1, (60, 54, 70))                                    # thick at the base
    lx, ly = round(pts[-1][0]), round(pts[-1][1]) + 1                                        # the lure
    for dy in range(-4, 6):                                                                 # a soft halo round the lure
        for dx in range(-4, 6):
            r = math.hypot(dx - 0.5, dy - 0.5)
            if 1.6 < r <= 4.4 and not cv.get(lx + dx, ly + dy)[3]:
                a = int(150 * (1 - (r - 1.6) / 2.8) + 40)
                cv.set(lx + dx, ly + dy, (140, 255, 240, a), 1.0)
    for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1), (-1, 0), (2, 0), (-1, 1), (2, 1), (0, -1), (1, -1), (0, 2), (1, 2)):
        cv.set(lx + dx, ly + dy, (240, 255, 252) if 0 <= dx <= 1 and 0 <= dy <= 1 else (150, 250, 236), 1.0)
    for k, dx in enumerate((-1, 1, 2)):                                                     # dangling frills
        for dy in range(2, 4 + k % 2):
            cv.set(lx + dx, ly + dy + round(sw * 0.4 * k), (90, 210, 200), 0.6)
    return cv


# ---------------------------------------------------------------- alfonsino
ALF_SWIM = 4


def alfonsino(f):
    """Splendid alfonsino: a small deep-red fish, silvery-pink belly, an enormous golden-ringed
    eye and a deeply forked tail. 0-3 swim, 4 bite."""
    r = ramp("alfonsino", "#d0302a", dark=2, light=2)
    bel = ramp("alfonsino_belly", "#f09080", dark=1, light=1)
    cv = Canvas(17, 10)
    cy = 5
    bite = f == ALF_SWIM
    ph = (f if not bite else 0) / ALF_SWIM * math.tau
    body_fill(cv, 4, 13, cy, lambda t: 1.0 + 2.6 * math.sin(min(1.0, t * 1.05) * math.pi * 0.7), r[1], r[2], bel[1])
    cv.poly([(12, cy - 2), (16, cy), (12, cy + 2.5)], r[2])
    t = math.cos(ph)
    cv.poly([(4, cy), (0, cy - 4 + t * 0.6), (2, cy), (0, cy + 4 + t * 0.6)], r[1])        # forked tail
    cv.poly([(7, cy - 2.5), (9, cy - 5), (11, cy - 2.5)], r[1])                             # dorsal
    bend(cv, ph, 0.6, 11, k=0.4)
    cv = finish(cv)
    eye(cv, 12, cy - 1, big=True)
    cv.set(11, cy - 2, (255, 210, 90))                                                       # golden eye ring
    cv.set(13, cy, (255, 210, 90))
    if bite:
        cv.set(16, cy + 1, (40, 10, 16))
    return cv


# ---------------------------------------------------------------- dark grouper (the Dark Goliath + its babies)
GOL_SWIM = 4
GLOW_SPOT = (150, 230, 255)
GOL_EYE = (225, 255, 170)


def dark_grouper(f, k=1.0, boss=True):
    """A deep-cave grouper: the Wrecks grouper's shape (heavy deep body, huge underslung mouth,
    rounded fins and tail) in near-black slate-violet, a spiny dorsal, pale scars, a row of
    glowing blue spots along each flank and pale glowing eyes. k scales it (the Dark Goliath ~2,
    a baby ~0.55). Frames 0-3 slow swim; 4 jaw half open (the warning); 5 jaw wide (gulp /
    suction: the throat glows); 6 jaw shut hard (the chomp). Babies stop at 4 (bite)."""
    top = ramp("dgr_top", "#1c1826", dark=2, light=1)
    side = ramp("dgr_side", "#322a42", dark=2, light=2)
    bel = ramp("dgr_belly", "#5c5270", dark=1, light=1)
    blot = [(22, 18, 32), (46, 38, 60), (58, 50, 74)]
    W, Hh = round(48 * k), round(30 * k)
    cv = Canvas(W, Hh)
    cy = Hh * 0.52
    x0, x1 = round(7 * k), round(40 * k)
    rad = lambda t: (2.5 + 7.8 * math.sin(math.pi * min(1.0, 0.18 + t * 0.95)) ** 0.7) * k
    swim = f < GOL_SWIM
    cv.poly([(x0 + 3, cy - 3 * k), (1 * k, cy - 7.5 * k), (1 * k, cy + 7.5 * k), (x0 + 3, cy + 3 * k)], side[1])  # rounded tail
    cv.ellipse(1.5 * k, cy, 2.0 * k, 7.0 * k, side[1])
    cv.poly([(13 * k, cy - 7 * k), (17 * k, cy - 11.5 * k), (31 * k, cy - 10.5 * k), (35 * k, cy - 7 * k)], top[1])
    for i in range(7):                                                                        # spiny dorsal
        sx = 15 + i * 2.6
        h = (13.8 - abs(i - 2.5) * 0.8) * k
        cv.line(round(sx * k), round(cy - 9 * k), round((sx - 0.8) * k), round(cy - h), top[0])
    cv.poly([(15 * k, cy + 6 * k), (20 * k, cy + 10.5 * k), (26 * k, cy + 9.5 * k), (27 * k, cy + 6 * k)], side[1])  # anal fin
    body_fill(cv, x0, x1, cy, rad, top[2], side[2], bel[1], hump=0.14)
    cv.ellipse(39 * k, cy + 0.5 * k, 6.0 * k, 7.0 * k, side[2])                              # massive head
    gape = {GOL_SWIM: 3.0, GOL_SWIM + 1: 7.0, GOL_SWIM + 2: 0.0}.get(f, 0.8) * k
    if not boss and f >= GOL_SWIM:
        gape = 3.5 * k
    hinge = (38 * k, cy + 3 * k)                                                              # the jaw drops open
    tip = (46.5 * k, cy + 1.2 * k + gape)                                                    # from its hinge
    if gape > 1.0 * k:                                                                        # the maw
        cv.poly([hinge, (40 * k, cy + 0.6 * k), (47 * k, cy - 0.6 * k), tip], (36, 10, 22))
        if f == GOL_SWIM + 1 and boss:                                                        # the throat glows
            cv.ellipse(41.5 * k, cy + 1.5 * k + gape * 0.3, 1.6 * k, 1.6 * k, (120, 60, 170), emit=0.55)
    cv.poly([(37 * k, cy + 0.6 * k), (47.5 * k, cy - 1.2 * k), (47.5 * k, cy + 0.4 * k), (39 * k, cy + 1.8 * k)], side[3])  # upper lip
    cv.poly([(hinge[0] - 1.5 * k, hinge[1] - 0.5 * k), tip, (tip[0] - 0.5 * k, tip[1] + 2.2 * k),
             (hinge[0] - 1 * k, hinge[1] + 2.4 * k)], bel[1])                                 # heavy lower jaw
    cv.ellipse(28 * k, cy + 2.2 * k, 3.8 * k, 2.2 * k, side[1])                              # pectoral fin
    import random
    rnd = random.Random(11)
    for i in range(int(70 * k * k)):                                                          # blotches
        x = rnd.uniform(x0, x1 + 3 * k)
        y = cy + rnd.uniform(-9, 8) * k
        if cv.get(round(x), round(y))[3] and cv.get(round(x), round(y))[:3] != (36, 10, 22):
            c = blot[rnd.randrange(3)]
            cv.set(round(x), round(y), c)
            if k > 0.7 and rnd.random() < 0.5 and cv.get(round(x) + 1, round(y))[3]:
                cv.set(round(x) + 1, round(y), c)
    if k > 1.2:                                                                               # old pale scars
        for (sx, sy, L) in ((22, -4, 5), (31, 1, 4), (16, 2, 3)):
            for j in range(round(L * k)):
                px, py = round(sx * k + j), round(cy + sy * k + j * 0.45)
                if cv.get(px, py)[3]:
                    cv.set(px, py, (96, 88, 112))
    if swim:
        bend(cv, f / GOL_SWIM * math.tau, 3.0 * k, pivot=round(30 * k), k=0.2)
    cv = finish(cv)
    n = 9 if boss else 4                                                                      # glowing flank spots
    for i in range(n):
        t = (i + 0.5) / n
        x = round((x0 + 2 * k) + (x1 - x0 - 2 * k) * t)
        y = round(cy - 0.5 * k + math.sin(t * math.pi) * -0.8 * k)
        if cv.get(x, y)[3]:
            cv.set(x, y, GLOW_SPOT, 0.9)
            if boss and i % 2 == 0 and cv.get(x, y + round(3 * k))[3]:
                cv.set(x, y + round(3 * k), GLOW_SPOT, 0.7)
    if boss and gape > 1.0 * k:                                                               # small pale teeth
        for j in range(4):
            t = (j + 0.5) / 4
            cv.set(round((40 + 6.5 * t) * k), round(cy + (1.6 - 2.0 * t) * k), (210, 206, 190))
            cv.set(round(hinge[0] + (tip[0] - hinge[0]) * (0.25 + 0.7 * t)), round(hinge[1] + (tip[1] - hinge[1]) * (0.25 + 0.7 * t)) - 1,
                   (210, 206, 190))
    ex, ey = round(41 * k), round(cy - 3.5 * k)                                               # pale glowing eye
    if boss:
        cv.ellipse(ex, ey, 1.6 * k, 1.4 * k, GOL_EYE, emit=1.0)
        cv.set(ex + round(0.6 * k), ey, (20, 26, 10))
        cv.set(ex + round(0.6 * k), ey + 1, (20, 26, 10))
    else:
        cv.set(ex, ey, GOL_EYE, 1.0)
        cv.set(ex + 1, ey, (20, 26, 10))
    return cv


def goliath_front(f):
    """The Dark Goliath head-on, staring at you (it appears like this, then turns): a huge round
    face, the spiny dorsal fanned over it, pectoral fins out either side, two pale glowing eyes
    and a wide grim mouth. 0 mouth shut, 1 mouth gaping (throat glowing)."""
    top = ramp("dgr_top", "#1c1826", dark=2, light=1)
    side = ramp("dgr_side", "#322a42", dark=2, light=2)
    bel = ramp("dgr_belly", "#5c5270", dark=1, light=1)
    cv = Canvas(70, 62)
    cx, cy = 35, 33
    for i in range(9):                                                                        # the spiny dorsal, fanned
        a = math.pi * (0.22 + 0.56 * i / 8)
        cv.line(cx, cy - 14, round(cx - math.cos(a) * 26), round(cy - 14 - math.sin(a) * 16), top[0])
    cv.poly([(cx - 20, cy - 16), (cx - 8, cy - 27), (cx + 8, cy - 27), (cx + 20, cy - 16)], top[1])
    for s in (-1, 1):                                                                         # pectoral fins
        cv.poly([(cx + s * 20, cy + 2), (cx + s * 33, cy + 4), (cx + s * 34, cy + 12), (cx + s * 21, cy + 12)], side[1])
    cv.poly([(cx - 8, cy + 20), (cx, cy + 28), (cx + 8, cy + 20)], side[1])                  # anal fin below
    cv.ellipse(cx, cy, 24, 22, side[2])                                                      # the great face
    cv.ellipse(cx, cy - 8, 20, 12, top[2])
    cv.ellipse(cx, cy + 12, 16, 9, bel[1])
    import random
    rnd = random.Random(12)
    blot = [(22, 18, 32), (46, 38, 60), (58, 50, 74)]
    for i in range(150):                                                                      # blotches
        x, y = round(rnd.uniform(cx - 23, cx + 23)), round(rnd.uniform(cy - 20, cy + 20))
        if cv.get(x, y)[3]:
            cv.set(x, y, blot[rnd.randrange(3)])
    for (sx, sy, dx, dy, L) in ((-14, -12, 1, 0.5, 6), (9, -3, 1, -0.4, 5)):                 # pale scars
        for j in range(L):
            cv.set(round(cx + sx + j * dx), round(cy + sy + j * dy), (96, 88, 112))
    gape = f == 1
    if gape:                                                                                  # the maw, wide open
        cv.ellipse(cx, cy + 9, 15, 8, bel[1])
        cv.ellipse(cx, cy + 9, 13, 6, (36, 10, 22))
        cv.ellipse(cx, cy + 11, 4, 3, (120, 60, 170), emit=0.55)
    else:                                                                                     # grim shut lips
        for x in range(cx - 15, cx + 16):
            t = (x - cx) / 15
            y = round(cy + 7 + 2.5 * t * t)
            cv.set(x, y - 1, side[1])
            cv.set(x, y, (30, 12, 24))
            cv.set(x, y + 1, (30, 12, 24) if abs(t) < 0.85 else bel[1])
            cv.set(x, y + 2, bel[2])
    cv = finish(cv)
    if gape:
        for j in range(7):                                                                    # small pale teeth
            x = cx - 11 + j * 3.6
            cv.set(round(x), cy + 4 + round(abs(x - cx) * 0.12), (210, 206, 190))
            cv.set(round(x + 1.5), cy + 14 - round(abs(x - cx) * 0.12), (210, 206, 190))
    for s in (-1, 1):                                                                         # the eyes, staring
        ex, ey = cx + s * 13, cy - 7
        cv.ellipse(ex, ey, 3.6, 3.2, GOL_EYE, emit=1.0)
        cv.set(ex, ey - 1, (20, 26, 10)); cv.set(ex, ey, (20, 26, 10)); cv.set(ex, ey + 1, (20, 26, 10))
    for (x, y) in ((-19, 2), (-16, 6), (-20, 9), (19, 2), (16, 6), (20, 9), (-6, -14), (6, -14)):   # glowing spots
        if cv.get(cx + x, cy + y)[3]:
            cv.set(cx + x, cy + y, GLOW_SPOT, 0.9)
    return cv


# ---------------------------------------------------------------- species table
SPECIES = {
    "gulper_eel": (gulper_eel, GULP_SWIM + 1, dict(D, ai="eel", disposition="hostile", hp=80, speed=20, burst=72,
                   accel=110, turn=3.0, attack_turn=3.8, damage=26, notice=120, attack_range=10, attack_cooldown=1.8,
                   swim_frames=GULP_SWIM, bite_frame=GULP_SWIM, fps=5.0, body=[13, 3], body_off=-3, mouth=21,
                   climb=1.4, tilt=1.4, flip_cd=0.3, behind=0.2, turn_keep=0.8, drops=[["depth_gauge", 0.02, 1, 1]],
                   desc="Gulper eel: a long, thin black eel that is almost all mouth - long jaws that always hang wide open on a stretchy pouch - "
                        "with a whip of a tail ending in a glowing pink lure. It winds through the Dark Caverns; when it "
                        "sees you it slides in and gulps, then backs off and comes again.")),
    "lanternshark": ((lambda f: sharks.shark(f, sharks.LANTERN)), sharks.SWIM + sharks.BITE, dict(D, ai="hunter", disposition="hostile", hp=70, speed=24, burst=88,
                     accel=90, turn=3.0, attack_turn=3.6, damage=18, notice=140, attack_range=9, attack_cooldown=1.1,
                     give_up=300, chase_time=14.0, rest=4.0, swim_frames=sharks.SWIM, bite_frame=sharks.SWIM, fps=8.0,
                     jaws={"open": sharks.SWIM, "wide": sharks.SWIM + 1, "snap": sharks.SWIM + 2, "open_at": 22},
                     body=[11, 3], body_off=0, mouth=13, climb=0.8, tilt=0.8, flip_cd=0.4, behind=0.25,
                     turn_keep=0.62, pack=[2, 3], drops=[["depth_gauge", 0.02, 1, 1]],
                     desc="Lanternshark: a small, slim black shark whose belly and flanks are dotted with glowing blue "
                          "lights. They hunt the Dark Caverns in twos and threes, picking you up from far off and "
                          "coming back again and again.")),
    "loosejaw": (loosejaw, LJ_SWIM + 2, dict(D, ai="ambusher", disposition="hostile", hp=35, speed=12, burst=190,
                 accel=360, turn=3.2, damage=16, sight=130, attack_range=9, attack_cooldown=2.2, swim_frames=LJ_SWIM,
                 dash_frame=LJ_SWIM, bite_frame=LJ_SWIM + 1, fps=5.0, body=[11, 2], body_off=0, mouth=16, climb=0.9,
                 tilt=0.9, flip_cd=0.3, behind=0.25, turn_keep=0.5, drops=[["depth_gauge", 0.02, 1, 1]],
                 desc="Loosejaw: a small black dragonfish, like a little barracuda, with a huge open lower jaw and a "
                      "glowing red light under its eye. It hangs still in the dark, then darts in a straight line, "
                      "snaps once and shoots on past.")),
    "strawberry_squid": (strawberry_squid, SQ_SWIM + 1, dict(D, ai="squid", disposition="hostile", hp=30, speed=16,
                         burst=130, accel=220, turn=5.0, contact_damage=12, notice=110, ink_range=24, ink_cd=5.0,
                         flee_time=2.5, ink_life=2.0, ink_radius=14, ink_dps=8, inked_time=3.0,
                         swim_frames=SQ_SWIM, jet_frame=SQ_SWIM, fps=5.0, body=[8, 3], body_off=0, mouth=12,
                         climb=1.4, tilt=1.2, flip_cd=0.15, behind=0.1, turn_keep=0.85, drops=[["depth_gauge", 0.02, 1, 1]],
                         desc="Strawberry squid: a small red squid speckled with glowing spots, one eye huge and one "
                              "small. It keeps its distance; come within 3 tiles and it squirts a cloud of ink and jets "
                              "away. The ink hurts while you are in it and leaves you Inked: your glow snuffed out for "
                              "3 s. Touching the squid hurts too.")),
    "deep_angler": (deep_angler, ANG_SWIM + 2, dict(D, ai="ambusher", disposition="hostile", hp=120, speed=6, burst=150,
                    accel=260, turn=2.5, damage=34, sight=110, attack_range=12, attack_cooldown=2.8,
                    swim_frames=ANG_SWIM, dash_frame=ANG_SWIM, bite_frame=ANG_SWIM + 1, fps=3.0, body=[10, 7],
                    body_off=3, mouth=14, climb=0.6, tilt=0.6, flip_cd=0.5, behind=0.3, turn_keep=0.6,
                    light_col="bff8f0", light_k=1.9, light_energy=2.8, drops=[["depth_gauge", 0.02, 1, 1], ["metal_detector", 0.05, 1, 1]],
                    desc="Deep angler: a big, lumpy black anglerfish with a jutting jaw crammed with long crooked fangs and "
                         "a small eye that glows a sickly white. The bright "
                         "lure on its rod lights up the caverns all around it - follow the light and it lunges.")),
    "dark_goliath": ((lambda f: dark_grouper(f, 2.0)), GOL_SWIM + 3, dict(
        D, ai="dark_goliath", disposition="hostile", boss=True, boss_n=3, title="The Dark Goliath", hp=4900,
        speed=20, lunge=250, contact_damage=30, gulp_damage=55, chomp_damage=75, rock_damage=32, suction=300,
        inked_time=1.0, phase2=0.5, found="Grouper nests (Dark Caverns)", body=[40, 17], mouth=44, swim_frames=GOL_SWIM, fps=2.5, front="assets/creatures/dark_goliath_front.png",
        drops=[["sea_leather", 1.0, 10, 20], ["fish_guts", 1.0, 80, 150], ["goliath_eye", 1.0, 1, 2],
               ["tasty_egg", 1.0, 10, 15], ["grouper_egg", 0.1, 1, 1],
               ["goliath_trophy", 1.0, 1, 1]], only_drops=True,
        desc="The Dark Goliath: a giant grouper as big as King Crabnaut - the biggest thing in the sea - near-black, "
             "scarred, a row of glowing blue spots down each flank. It guards its eggs in the grouper nests of the "
             "Dark Caverns: break a clutch and its face fades out of the dark, staring at you, before it turns on "
             "you. It is slow, but every hit is huge and leaves you Inked for 1 s. Its jaw slowly gapes before it "
             "lunges to gulp you; it opens wide and sucks you in; it melts into the dark and fades back in, face "
             "on, right beside you before it lunges; it rams the cave and brings the roof down; it belches ink. "
             "Below half health it gets faster, chains its attacks and coughs up loosejaws. Drops 10-20 Sea "
             "Leather, 80-150 Fish Guts and 1 or 2 Goliath Eyes.")),
    "dark_grouper_baby": ((lambda f: dark_grouper(f, 0.55, boss=False)), GOL_SWIM + 1, dict(
        D, ai="hover", disposition="friendly", hp=40, speed=10, roam=[80, 26], body=[9, 5], swim_frames=GOL_SWIM,
        fps=4.0, group="dark_grouper_baby", found="Grouper nests (Dark Caverns)", drops=[], only_drops=True,
        desc="Dark grouper baby: a little near-black grouper with glowing spots, circling the eggs in a grouper "
             "nest. Harmless - it scatters when you come at it. "
             "Drops nothing.")),
    "alfonsino": (alfonsino, ALF_SWIM + 1, dict(D, ai="shoal", disposition="passive", hp=16, speed=18, burst=82,
                  accel=170, turn=5.0, damage=8, attack_range=7, attack_cooldown=1.1, anger_time=10.0, alert_range=120,
                  swim_frames=ALF_SWIM, bite_frame=ALF_SWIM, fps=6.0, body=[5, 3], body_off=0, mouth=8, climb=1.0,
                  tilt=1.0, flip_cd=0.12, behind=0.12, turn_keep=0.85, pack=[3, 5], drops=[["depth_gauge", 0.02, 1, 1]],
                  desc="Alfonsino: small deep-red fish with enormous golden-ringed eyes, in schools of 3-5. "
                       "Harmless until you hit one - then the whole school turns on you and bites.")),
}


def build():
    out, entries = {}, []
    for name, (fn, n, extra) in SPECIES.items():
        cv = sheet([fn(i) for i in range(n)])
        out[name] = cv
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=n,
                            behaviour=extra["ai"], **extra))
    write_manifest("assets/creatures/dark.json", tag(entries))
    out["dark_goliath_front"] = sheet([goliath_front(i) for i in range(2)])   # its face-on stare (dark_goliath.gd)
    EXPORT["dark_goliath_front"] = "game/assets/creatures/dark_goliath_front.png"
    out["dark_grouper_ally"] = sheet([dark_grouper(i, 1.0, boss=False) for i in range(GOL_SWIM)])   # Grouper Egg minion (ally.gd)
    EXPORT["dark_grouper_ally"] = "game/assets/creatures/dark_grouper_ally.png"
    lin = Canvas(4 + sum(out[k].w + 6 for k in SPECIES), max(out[k].h for k in SPECIES) + 4)
    x = 2
    for k in SPECIES:
        lin.paste(out[k], x, 2)
        x += out[k].w + 6
    out["dark_lineup"] = lin
    return out
