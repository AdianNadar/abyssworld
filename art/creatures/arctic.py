"""Arctic Waters wildlife -> game/assets/creatures/<name>.png + arctic.json.

Sheets face right; frames side by side. Big animals get long, multi-phase cycles plus
dedicated action frames, and the game adds momentum, pitch and quick flip turns on top
(game/scripts/swimmer.gd). Young animals (walrus calf, young sea spider) are drawn at their own
size through `Scaled`, which maps the adult drawing code onto a smaller canvas, so they are
real small sprites rather than shrunken images. Parts that must move independently are NOT
baked into sprites:
  * lion's mane jellyfish: only the bell is a sprite; tentacles and oral arms are verlet
    chains drawn in game/scripts/jellyfish.gd (colours in the manifest).
  * giant sea spider: only the carapace is a sprite; the 8 legs (3-segment IK) and the two
    claws are drawn in game/scripts/sea_spider.gd.

ai:
  flock    penguins     (swimmer.gd)  packs of 2-5, loose formation, curious, bolt when close
  stalker  G. shark     (swimmer.gd)  slow straight cruise, fades into the dark, bites when near
  charger  walrus       (swimmer.gd)  territorial, winds up and charges tusks-first, repositions
  pod      narwhal      (swimmer.gd)  pods of 2-3; hurt one and the whole pod charges you
  jelly    lion's mane  (jellyfish.gd) drifts and pulses; bell is the only weak point
  spider   sea spider   (sea_spider.gd) walks the seabed; raises claws and swipes
  school   char / cod   (fish_school.gd)
Every number that tunes a behaviour lives in the manifest entry (see SPECIES). Swimmers:
climb = steepest pitch they can swim at (rad), behind = seconds the goal must stay behind them
before they turn round, flip_cd = minimum seconds between turns, turn_keep = speed kept on a turn.
"""
import math
import random

from pixelkit import Canvas, ramp, shade
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag

from art.creatures.fauna import bend, eye, finish, sheet, EYE

EXPORT = {}
REVIEW = ["arctic_lineup", "arctic_big"]
SWIM = 8


def body_fill(cv, x0, x1, cy, radius, top, side, belly, hump=0.0):
    """Fill a spindle body column by column: radius(t) gives the half-height at t (0 tail,
    1 nose). Dark back, mid flank, pale belly."""
    kk = getattr(cv, "k", 1)                       # HD: filled per physical pixel
    for X in range(x0 * kk, (x1 + 1) * kk):
        x = (X + 0.5) / kk - 0.5
        t = min(1.0, max(0.0, (x - x0) / max(1, x1 - x0)))
        r = radius(t)
        if r <= 0.2:
            continue
        up = r * (1 + hump * math.sin(t * math.pi))
        for Y in range(int(round((cy - up) * kk)), int(round((cy + r) * kk)) + kk):
            k = (Y / kk - (cy - up)) / max(1.0, up + r)
            cv.pset(X, Y, top if k < 0.3 else (side if k < 0.68 else belly))


class Scaled:
    """Draws adult-scale coordinates onto a smaller canvas (k < 1): shapes are re-rasterised
    at the small size, so a calf is a clean small sprite, not a downsampled image."""

    def __init__(self, cv, k):
        self.cv, self.k = cv, k

    def ellipse(self, cx, cy, rx, ry, c, **kw):
        self.cv.ellipse(cx * self.k, cy * self.k, max(0.6, rx * self.k), max(0.6, ry * self.k), c, **kw)

    def poly(self, pts, c, **kw):
        self.cv.poly([(x * self.k, y * self.k) for x, y in pts], c, **kw)

    def line(self, x0, y0, x1, y1, c, **kw):
        k = self.k
        self.cv.line(round(x0 * k), round(y0 * k), round(x1 * k), round(y1 * k), c, **kw)

    def set(self, x, y, c, *a):
        self.cv.set(round(x * self.k), round(y * self.k), c, *a)

    def get(self, x, y):
        return self.cv.get(round(x * self.k), round(y * self.k))


# ---------------------------------------------------------------- small fish / penguins
def penguin(f):
    """Penguin, ~0.7x the player's length. 0-5 flipper stroke (flippers are wings: a strong
    down-back sweep, a feathered recovery), 6 = glide with flippers tucked."""
    blk = ramp("pen_black", "#262a36", dark=2, light=2)
    wht = ramp("pen_white", "#e8eef2", dark=2, light=1)
    org = ramp("pen_orange", "#f0a030", dark=1, light=1)
    cv = Canvas(24, 14)
    cy = 7
    ph = f / 6 * math.tau
    cv.ellipse(11, cy, 8.6, 3.9, blk[2])
    cv.ellipse(12, cy + 1.6, 7.2, 2.3, wht[2])                                 # white front
    cv.ellipse(18, cy - 0.6, 3.6, 3.0, blk[2])                                 # head
    cv.poly([(20.5, cy - 1.2), (23.8, cy + 0.1), (20.5, cy + 0.6)], blk[1])    # bill
    cv.set(21, cy, org[1]); cv.set(22, cy, org[1])                             # bill stripe
    cv.set(16, cy + 1, org[2]); cv.set(17, cy + 1, org[1]); cv.set(16, cy + 2, org[1])   # neck patch
    cv.poly([(3.5, cy - 1), (0, cy + 0.5), (3.5, cy + 1.5)], blk[1])           # tail
    k = 0.6 * math.sin(ph + 0.8)
    cv.poly([(3.5, cy + 2), (1.2, cy + 3.5 + k), (4.5, cy + 3)], (232, 170, 150))   # trailing feet
    if f == 6:
        a = 2.95                                                               # tucked along the side
        L = 6.0
    else:
        a = math.pi - 0.15 + 0.95 * math.sin(ph)                               # sweep down-back / up
        L = 6.0 + 0.8 * math.cos(ph)
    sx, sy = 14, cy - 0.5
    tx, ty = sx + math.cos(a) * L, sy + math.sin(a) * L
    nx, ny = -math.sin(a) * 1.3, math.cos(a) * 1.3
    cv.poly([(sx + nx, sy + ny), (tx, ty), (sx - nx, sy - ny)], blk[0])
    cv.line(round(sx), round(sy + 1), round(tx), round(ty), wht[0])            # pale trailing edge
    cv = finish(cv)
    cv.set(19, cy - 1, (250, 250, 250)); cv.set(20, cy - 1, EYE)
    return cv


def char(f):
    """Arctic char: silver-grey with a darker back, pink-orange belly, pale spots, and the
    char's white-edged lower fins."""
    b = ramp("char", "#8a98a4", dark=2, light=2)
    pk = ramp("char_belly", "#e88a6a", dark=1, light=1)
    cv = Canvas(15, 8)
    cy = 4
    ph = f / 4 * math.tau
    cv.ellipse(7.5, cy, 5.6, 2.0, b[2])
    cv.line(3, cy - 2, 11, cy - 2, b[1])
    cv.line(4, cy + 1, 10, cy + 1, pk[1])
    cv.line(5, cy + 2, 9, cy + 2, pk[0])
    cv.poly([(6, cy - 1.5), (7.5, cy - 3.5), (9, cy - 1.5)], b[1])
    t = math.sin(ph)
    cv.poly([(2.2, cy), (0, cy - 2 + t * 0.6), (0, cy + 2 + t * 0.6)], b[1])
    cv.set(8, cy + 3, (246, 246, 240)); cv.set(5, cy + 3, (246, 246, 240))   # white fin edges
    bend(cv, ph, 0.7, 11, k=0.45)
    cv = finish(cv)
    for x, y in ((5, cy - 1), (8, cy), (10, cy - 1)):
        cv.set(x, y, pk[2])
    cv.set(12, cy - 1, EYE)
    return cv


def cod(f):
    """Atlantic cod: heavier, mottled grey-brown-olive, pale lateral line, three dorsal and
    two anal fins, a chin barbel."""
    b = ramp("cod", "#7a7a5e", dark=3, light=2)
    pale = ramp("cod_pale", "#d8d4bc", dark=1, light=1)
    cv = Canvas(25, 12)
    cy = 6
    ph = f / 4 * math.tau
    cv.ellipse(12, cy, 9.5, 3.6, b[2])
    cv.ellipse(12.5, cy + 2.2, 7.5, 1.3, pale[1])
    cv.poly([(19, cy - 2.5), (24, cy + 0.5), (19, cy + 3)], b[2])               # head
    for x0, x1 in ((15, 19), (10, 14), (6, 9)):                                 # three dorsals
        cv.poly([(x0, cy - 3), ((x0 + x1) / 2, cy - 5), (x1, cy - 3)], b[1])
    for x0, x1 in ((10, 14), (6, 9)):                                           # two anals
        cv.poly([(x0, cy + 3), ((x0 + x1) / 2, cy + 4.6), (x1, cy + 3)], b[1])
    t = math.cos(ph)
    tl = 3 + 1.2 * abs(t)
    cv.poly([(3, cy), (3 - tl, cy - 3.2), (3 - tl * 0.7, cy), (3 - tl, cy + 3.2)], b[1])
    rnd = random.Random(3)
    for _ in range(14):
        x, y = rnd.uniform(5, 19), rnd.uniform(cy - 3, cy + 1)
        if cv.get(round(x), round(y))[3]:
            cv.set(round(x), round(y), b[1] if rnd.random() < 0.6 else b[3])
    pf = math.sin(ph)
    cv.poly([(17, cy + 1), (14, cy + 2.5 + pf), (15, cy + 3.5 + pf)], b[1])     # pectoral
    bend(cv, ph, 1.0, 18, k=0.3)
    cv = finish(cv)
    cv.line(6, cy, 18, cy - 1, pale[2])                                         # lateral line
    cv.set(22, cy + 3, b[0]); cv.set(22, cy + 4, b[0])                          # barbel
    eye(cv, 20, cy - 1)
    return cv


# ---------------------------------------------------------------- Greenland shark
SHARK_SWIM, SHARK_BITE = 8, 2


def gshark(f):
    """Greenland shark, a slow, menacing giant (~5x the player's length). Massive cigar body,
    broad blunt head, underslung jaw that always shows a row of lower teeth, small dorsals
    set far back, heavy pectorals, long upper tail lobe. Old pale scars and mottling; a
    clouded, faintly glowing eye with the trailing copepod. Frames 0-7: slow full-body
    undulation; 8-9: bite (the jaw drops wide, both tooth rows bared)."""
    top = ramp("gs_top", "#2c2927", dark=2, light=1)
    side = ramp("gs_side", "#4a4440", dark=2, light=2)
    bel = ramp("gs_belly", "#6e665e", dark=1, light=1)
    scar = (138, 128, 118)
    tooth = (226, 220, 200)
    cv = Canvas(150, 46)
    cy = 22
    bite = f >= SHARK_SWIM
    ph = (f if not bite else 2) / SHARK_SWIM * math.tau
    x0, x1 = 18, 143

    def rad(t):                                             # thick right to a broad, blunt head
        if t < 0.55:
            return 3.0 + 10.6 * (t / 0.55) ** 0.7
        return 13.6 * math.sqrt(max(0.0, 1 - ((t - 0.55) / 0.45) ** 3.2))
    body_fill(cv, x0, x1, cy, rad, top[1], side[2], bel[1], hump=0.07)
    sw = math.cos(ph)
    tl = 13 + 6 * abs(sw)                                   # heterocercal tail: long upper lobe
    cv.poly([(x0 + 3, cy - 2), (x0 - tl * 0.75, cy - 14 - 3 * abs(sw)), (x0 - tl * 0.45, cy - 8), (x0 - 1, cy + 1),
             (x0 - tl * 0.45, cy + 8 + abs(sw)), (x0 + 4, cy + 3)], side[1])
    cv.poly([(66, cy - 11.5), (72, cy - 18), (78, cy - 12)], top[1])             # 1st dorsal
    cv.poly([(42, cy - 8), (47, cy - 12.5), (51, cy - 8)], top[1])               # 2nd dorsal
    pf = 2.0 * math.sin(ph + 1.2)
    cv.poly([(112, cy + 8), (100, cy + 19 + pf), (107, cy + 18 + pf), (118, cy + 9)], side[1])   # heavy pectoral
    cv.poly([(54, cy + 8), (47, cy + 14 + pf * 0.5), (60, cy + 9)], side[1])     # pelvic
    rnd = random.Random(11)
    for _ in range(130):                                    # mottling
        x, y = rnd.uniform(24, 138), rnd.uniform(cy - 12, cy + 7)
        if cv.get(round(x), round(y))[3]:
            cv.set(round(x), round(y), top[0] if rnd.random() < 0.55 else side[3])
    for (sx, sy, L) in ((58, cy - 6, 9), (84, cy - 3, 12), (96, cy - 8, 7), (40, cy - 2, 6)):   # old scars
        for i in range(L):
            cv.set(sx + i, round(sy + math.sin(i * 0.5) * 0.8), scar)
    for i in range(4):                                      # gill slits
        cv.line(116 + i * 2, cy - 1, 115 + i * 2, cy + 4, top[0])
    bend(cv, ph, 3.2, 120, k=0.056, power=1.35)
    if bite:                                                # jaw drops: a dark maw, both tooth rows
        gape = 6 if f == SHARK_SWIM else 9
        cv.poly([(122, cy + 5), (145, cy + 2), (144, cy + 4 + gape), (124, cy + 7 + gape * 0.5)], (60, 18, 26))
        for x in range(125, 144, 2):
            cv.set(x, cy + 4 - (x - 125) // 9, tooth)
            cv.set(x + 1, cy + 3 + gape - (x - 125) // 10, tooth)
    cv = finish(cv)
    if not bite:                                            # underslung mouth, lower teeth showing
        cv.line(122, cy + 7, 141, cy + 5, (40, 14, 20))
        for x in range(124, 141, 2):
            cv.set(x, cy + 6 - (x - 122) // 10, tooth)
    cv.set(133, cy - 5, (196, 214, 210), 0.6); cv.set(134, cy - 5, (150, 176, 176), 0.4)   # clouded eye
    cv.set(133, cy - 6, (60, 70, 74))
    for i in range(4):                                      # copepod trailing from the eye
        cv.set(133 - (i // 2), cy - 4 + i, (226, 222, 200) if i < 2 else (190, 186, 168))
    return cv


# ---------------------------------------------------------------- walrus
WAL_SWIM, WAL_CHARGE = 8, 2


def walrus(f, k=1.0, calf=False):
    """Walrus, about twice the player's length and very bulky: thick folded skin, pale
    scars, a bristly whisker pad and long ivory tusks. Frames 0-7: heavy stroke (hind
    flippers sweep alternately, fore flippers row, the body rolls); 8-9: charge (head down,
    tusks levelled forward, fore flippers tucked, hind flippers in a power stroke)."""
    skin = ramp("wal_calf" if calf else "wal_skin", "#9a7a6a" if calf else "#a8705a", dark=3, light=2)
    pale = ramp("wal_pale", "#e0b8a0", dark=1, light=1)
    tusk = ramp("wal_tusk", "#ece2c8", dark=2, light=1)
    real = Canvas(round(88 * k), round(42 * k))
    cv = Scaled(real, k)
    hk = 1.22 if calf else 1.0                                # calves: big head, short body
    charge = f >= WAL_SWIM
    ph = ((f - WAL_SWIM) * 3 if charge else f) / WAL_SWIM * math.tau
    cy = 19
    roll = math.sin(ph) * 0.8

    def rad(t):                                              # heavy torpedo, fat shoulders
        if t < 0.62:
            return 3.5 + 9.5 * (t / 0.62) ** 0.6
        return 13.0 - 3.0 * ((t - 0.62) / 0.38) ** 2
    if k == 1.0:
        body_fill(real, 6, 52, cy, rad, skin[1], skin[2], skin[3], hump=0.05)
    else:
        body_fill(real, round(10 * k), round(52 * k), cy * k, lambda t: rad(t) * k, skin[1], skin[2], skin[3], hump=0.05)
    cv.ellipse(34, cy + 7 + roll, 14, 3.2, skin[3])                            # lit belly (rolls)
    hx, hy = (60, cy + 5) if charge else (57, cy + 2)
    cv.ellipse(hx - 5, (hy + cy) / 2 + 1, 8, 11, skin[2])                       # thick neck
    cv.ellipse(hx, hy, 9.5 * hk, 8.5 * hk, skin[2])                             # head
    mx, my = hx + 6, hy + 4
    cv.ellipse(mx, my, 5.5 * hk, 4.6 * hk, pale[1])                             # whisker pad
    # hind flippers: alternate lateral sweeps -> seen as fanning / narrowing paddles
    for k, (sgn, off) in enumerate(((-1, 0.0), (1, math.pi))):
        sweep = math.cos(ph + off)
        L = 9 + 4 * sweep if not charge else 13
        spread = 4 + 3 * abs(sweep)
        base = (8, cy + sgn * 2)
        tip = (base[0] - L, cy + sgn * (spread + 2))
        cv.poly([(base[0], base[1] - 2.5), (tip[0], tip[1] - 2.2), (tip[0] - 1.5, tip[1] + 2.2), (base[0], base[1] + 2.5)],
                skin[1] if k == 0 else skin[2])
        for j in (-1.5, 0, 1.5):                                                # digits
            cv.set(round(tip[0]), round(tip[1] + j), skin[0])
    # fore flipper: rows back on the power stroke, feathers forward on recovery
    if charge:
        fa, fl = 2.75, 11
    else:
        fa, fl = 2.0 + 0.85 * math.sin(ph), 12 + 1.5 * math.cos(ph)
    sx, sy = 42, cy + 7
    tx, ty = sx + math.cos(fa) * fl, sy + math.sin(fa) * fl
    nx, ny = -math.sin(fa) * 3, math.cos(fa) * 3
    cv.poly([(sx + nx, sy + ny), (tx + nx * 0.6, ty + ny * 0.6), (tx - nx * 0.6, ty - ny * 0.6), (sx - nx, sy - ny)], skin[1])
    # skin folds: a few deep creases curving round the neck and shoulders, pale scars on the back
    if not calf:                                                                # adults: folds and scars
        for i, x in enumerate((40, 45, 49)):
            h = 10 - i
            for y in range(int(cy - h), int(cy + h * 0.7)):
                q = (y - cy) / h
                cv.set(round(x - 2.0 * q * q), y, skin[1])
        rnd = random.Random(4)
        for _ in range(5):
            x, y = rnd.uniform(16, 38), rnd.uniform(cy - 10, cy - 4)
            cv.line(round(x), round(y), round(x + rnd.choice((-2, 2))), round(y + 1), pale[0])
    else:
        cv.line(44, cy - 7, 44, cy + 5, skin[1])                                # one soft neck crease
    bend(real, ph, 1.3 * k, 46 * k, k=0.16 / k, power=1.4)
    real = finish(real)
    cv = Scaled(real, k)
    # tusks: from under the whisker pad; down-and-back while swimming, levelled in a charge
    if calf:                                                                    # calves: just tusk nubs
        real.set(round((mx - 1) * k), round((my + 4) * k) + 1, tusk[2])
        real.set(round((mx + 1) * k), round((my + 4) * k) + 1, tusk[1])
        real.set(round(hx * k) - 1, round((hy - 3) * k), (20, 14, 16))         # big dark eye
        real.set(round(hx * k), round((hy - 3) * k), (20, 14, 16))
        real.set(round(hx * k) - 1, round((hy - 3) * k) - 1, (200, 190, 190))
        return real
    if charge:
        tusks = [((mx - 1, my + 3), (mx + 15, my + 9)), ((mx + 1, my + 3), (mx + 17, my + 7))]
    else:
        tusks = [((mx - 2, my + 3), (mx - 5, my + 16)), ((mx, my + 3), (mx - 2, my + 17))]
    for (a, b) in tusks:
        cv.line(round(a[0]), round(a[1]), round(b[0]), round(b[1]), tusk[2])
        cv.line(round(a[0]) + 1, round(a[1]), round(b[0]) + 1, round(b[1]) - (1 if charge else 0), tusk[1])
    for (dx, dy) in ((1, -1), (3, 0), (4, 2), (2, 1), (0, 1), (3, -2)):         # bristles
        cv.set(mx + dx, my + dy, skin[0])
    cv.set(hx - 1, hy - 4, (20, 14, 16)); cv.set(hx, hy - 4, (60, 40, 40))     # small eye
    return real


def walrus_calf(f):
    """Walrus calf (~1.4x the player's length): greyer and smoother than the adults, a short
    plump body, a big round head with a large dark eye, a small whisker pad and tusk nubs.
    Same stroke cycle as the adult (0-7) and a head-down butt (8-9)."""
    skin = ramp("wal_calf", "#9a7a6a", dark=3, light=2)
    pale = ramp("wal_pale", "#e0b8a0", dark=1, light=1)
    cv = Canvas(48, 26)
    charge = f >= WAL_SWIM
    ph = ((f - WAL_SWIM) * 3 if charge else f) / WAL_SWIM * math.tau
    cy = 12
    roll = math.sin(ph) * 0.5

    def rad(t):
        return 2.0 + 5.2 * math.sin(min(1.0, t * 1.15) * math.pi * 0.55)
    body_fill(cv, 5, 29, cy, rad, skin[1], skin[2], skin[3], hump=0.06)
    cv.ellipse(19, cy + 4 + roll, 8, 1.8, skin[3])                              # belly
    hx, hy = (36, cy + 3) if charge else (35, cy + 1)
    cv.ellipse(30, (hy + cy) / 2 + 0.5, 4.5, 6.5, skin[2])                      # neck
    cv.ellipse(hx, hy, 6.2, 5.8, skin[2])                                       # big round head
    cv.ellipse(hx - 1, hy - 3, 3.5, 1.5, skin[3])                               # light on the crown
    mx, my = hx + 3.5, hy + 2.5
    cv.ellipse(mx, my, 3.2, 2.6, pale[1])                                       # whisker pad
    for k, off in enumerate((0.0, math.pi)):                                    # hind flippers
        sweep = math.cos(ph + off)
        L = 6 + 2.5 * sweep if not charge else 8
        sp = 2.5 + 2 * abs(sweep)
        sgn = -1 if k == 0 else 1
        tip = (5 - L, cy + sgn * (sp + 1))
        cv.poly([(6, cy + sgn * 1 - 1.5), (tip[0], tip[1] - 1.5), (tip[0] - 1, tip[1] + 1.5), (6, cy + sgn * 1 + 1.5)],
                skin[1] if k == 0 else skin[2])
    fa, fl = (2.75, 7) if charge else (2.0 + 0.85 * math.sin(ph), 7.5 + math.cos(ph))
    sx, sy = 25, cy + 4
    tx, ty = sx + math.cos(fa) * fl, sy + math.sin(fa) * fl
    nx, ny = -math.sin(fa) * 1.8, math.cos(fa) * 1.8
    cv.poly([(sx + nx, sy + ny), (tx + nx * 0.6, ty + ny * 0.6), (tx - nx * 0.6, ty - ny * 0.6), (sx - nx, sy - ny)], skin[1])
    bend(cv, ph, 0.9, 28, k=0.28, power=1.4)
    cv = finish(cv)
    ex, ey = round(hx), round(hy - 2)
    cv.set(ex, ey, (24, 16, 18)); cv.set(ex + 1, ey, (24, 16, 18)); cv.set(ex, ey + 1, (24, 16, 18)); cv.set(ex + 1, ey + 1, (40, 28, 30))
    cv.set(ex, ey, (210, 200, 200))                                             # catchlight
    for (dx, dy) in ((0, -1), (2, 0), (1, 1), (3, -1)):                         # bristles
        cv.set(round(mx) + dx, round(my) + dy, skin[0])
    cv.set(round(mx) - 1, round(my) + 3, (236, 228, 208)); cv.set(round(mx) + 1, round(my) + 3, (220, 212, 190))   # tusk nubs
    cv.set(round(mx) + 1, round(my) - 2, skin[0])                               # nostril
    return cv


# ---------------------------------------------------------------- narwhal
def narwhal(f):
    """Narwhal: rounded whale body, small bulbous head, mottled grey-black back over a pale
    belly, the long spiralled tusk, heart-shaped flukes. Whales beat their flukes up and
    down, so the body wave is vertical; the head and tusk stay steady."""
    back = ramp("nar_back", "#7c8894", dark=3, light=2)
    bel = ramp("nar_belly", "#d4dce2", dark=1, light=1)
    tusk = ramp("nar_tusk", "#e8dcbc", dark=2, light=1)
    cv = Canvas(112, 28)
    cy = 13
    ph = f / SWIM * math.tau
    x0, x1 = 10, 76

    def rad(t):
        if t < 0.55:
            return 1.8 + 6.4 * (t / 0.55) ** 0.9
        return 8.2 * math.sqrt(max(0.0, 1 - ((t - 0.55) / 0.45) ** 3.0))
    body_fill(cv, x0, x1, cy, rad, back[1], back[2], bel[1], hump=0.08)
    flk = 4.5 * math.cos(ph)
    cv.poly([(x0 + 2, cy), (x0 - 6, cy - 5 - flk * 0.4), (x0 - 9, cy - 3 - flk * 0.3), (x0 - 5, cy),
             (x0 - 9, cy + 3 - flk * 0.3), (x0 - 6, cy + 5 - flk * 0.4)], back[1])         # heart-shaped flukes
    fp = 1.6 * math.sin(ph + 1)
    cv.poly([(64, cy + 4), (58, cy + 9 + fp), (62, cy + 9 + fp), (67, cy + 5)], back[1])  # flipper
    rnd = random.Random(8)
    for _ in range(60):                                                                    # dark mottling
        x, y = rnd.uniform(14, 72), rnd.uniform(cy - 8, cy + 2)
        if cv.get(round(x), round(y))[3] and y < cy + 1 + (x - 14) * 0.02:
            cv.set(round(x), round(y), back[0] if rnd.random() < 0.6 else back[1])
    bend(cv, ph, 3.2, 62, k=0.11, power=1.6)
    cv = finish(cv)
    # spiral tusk (left-handed helix: diagonal bands)
    tx0, ty0, tx1, ty1 = 76, cy - 1, 111, cy - 4
    n = tx1 - tx0
    for i in range(n + 1):
        x = tx0 + i
        y = ty0 + (ty1 - ty0) * i / n
        cv.set(x, round(y), tusk[2] if (i % 4) < 2 else tusk[1])
        if i < n * 0.55:
            cv.set(x, round(y) + 1, tusk[1] if (i % 4) < 2 else tusk[0])
    cv.set(70, cy - 2, EYE)
    return cv


# ---------------------------------------------------------------- lion's mane bell
JELLY_FRAMES = 6


def jelly_bell(f):
    """Lion's mane bell: a broad, slightly flattened dome with a scalloped 8-lobed margin,
    deep red radial folds over translucent orange, a warm glowing core. Frames contract the
    bell (narrower, taller) and relax it again; tentacles are drawn in game."""
    dome = ramp("lm_dome", "#e8823e", dark=2, light=2)
    fold = ramp("lm_fold", "#a8302c", dark=1, light=1)
    rim = ramp("lm_rim", "#f6c8a0", dark=1, light=1)
    cv = Canvas(34, 22)
    ph = f / JELLY_FRAMES * math.tau
    c = 0.5 - 0.5 * math.cos(ph)                         # 0 relaxed .. 1 contracted
    cx, by = 16.5, 15
    rx, ry = 14.5 - 3.5 * c, 8.5 + 3.0 * c
    for y in range(int(by - ry) - 1, by + 1):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - by) / ry
            if dx * dx + dy * dy <= 1.0:
                cv.set(x, y, dome[2] if dy < -0.55 else dome[1])
    for i in range(8):                                   # scalloped lobes hang below the margin
        lx = cx - rx + (i + 0.5) * (2 * rx / 8)
        cv.ellipse(lx, by + 1, rx / 8 + 0.3, 1.6, rim[1])
    for i in range(7):                                   # radial folds
        a = math.pi + (i + 0.5) * math.pi / 7
        for t in (0.35, 0.55, 0.75, 0.9):
            cv.set(round(cx + math.cos(a) * rx * t), round(by + math.sin(a) * ry * t), fold[1])
    cv.ellipse(cx, by - ry * 0.45, rx * 0.35, ry * 0.3, dome[3], emit=0.35)   # glowing core
    cv.set(round(cx - rx * 0.45), round(by - ry * 0.7), rim[2], 0.25)       # sheen
    cv.set(round(cx - rx * 0.35), round(by - ry * 0.78), rim[2], 0.25)
    return shade.outline(cv, darken=2)


# ---------------------------------------------------------------- giant sea spider carapace
def spider_body(f, k=1.0):
    """Giant sea spider (spider crab) carapace, seen head-on like the other crabs: a broad
    pear-shaped shell crusted with spines and pale blotches, two rostral horns, eyes on short
    stalks, mouthparts working. Legs and claws are drawn in game. Frame 2 = threat (eyes up)."""
    sh = ramp("sp_shell", "#8c5034", dark=3, light=2)
    bl = ramp("sp_blot", "#c88a5a", dark=1, light=1)
    real = Canvas(round(40 * k), round(30 * k))
    cv = Scaled(real, k)
    cx = 19.5
    cv.ellipse(cx, 18, 15, 10, sh[2])
    cv.ellipse(cx, 11, 10, 7, sh[2])
    cv.ellipse(cx, 22, 11, 4.5, sh[1])                                          # underside shadow
    for sx in (-1, 1):
        cv.line(round(cx + sx * 2), 5, round(cx + sx * 5), 0, sh[1])            # rostral horns
    rnd = random.Random(21)
    for _ in range(18 if k == 1.0 else 6):                                      # pale blotches
        x, y = rnd.uniform(cx - 12, cx + 12), rnd.uniform(8, 22)
        if cv.get(round(x), round(y))[3]:
            cv.set(round(x), round(y), bl[1]); cv.set(round(x) + 1, round(y), bl[0])
    for i in range(16):                                                         # spines round the rim
        a = math.pi * (1.05 + i / 15 * 0.9)
        rx, ry = 15.5, 11
        x, y = cx + math.cos(a) * rx * (0.95 if i % 2 else 1.0), 17 + math.sin(a) * ry
        cv.set(round(x), round(y), sh[3])
        cv.set(round(x + math.cos(a)), round(y + math.sin(a)), sh[4])
    shade.light(real, (-1, -1), hi=1, lo=1)
    real = shade.outline(real, darken=3)
    cv = Scaled(real, k)
    up = 2 if f == 2 else 0
    for sx in (-1, 1):
        ex = round(cx + sx * 4)
        cv.line(ex, 7, ex + sx, 4 - up, sh[1])                                  # eye stalks
        cv.set(ex + sx, 3 - up, (24, 16, 14)); cv.set(ex + sx, 2 - up, (230, 140, 60))
    if k == 1.0:
        for i, x in enumerate(range(round(cx) - 2, round(cx) + 3)):             # mouthparts
            cv.set(x, 24 + ((i + f) % 2), sh[0])
    return real


# ---------------------------------------------------------------- species table
A = dict(biome="arctic")
SPECIES = {
    "penguin": (penguin, 7, dict(A, ai="flock", disposition="friendly", hp=14, speed=34, dash=95, accel=110,
                turn=4.5, swim_frames=6, glide_frame=6, fps=9, body=[7, 3], body_off=0, mouth=11, tilt=1.15, climb=1.15, flip_cd=0.25, behind=0.12, turn_keep=0.85, pack=[2, 5], curious=70, shy=30,
                desc="Penguins: packs of 2-5 in loose formation. Flipper strokes then long glides, rolling to follow their "
                     "path; curious swimmers that come close, then burst away. Completely harmless.")),
    "greenland_shark": (gshark, SHARK_SWIM + SHARK_BITE, dict(A, ai="stalker", disposition="hostile", hp=380,
                speed=10.5, burst=45, accel=13.5, turn=0.9, attack_turn=1.6, damage=40, notice=130, attack_range=18,
                attack_cooldown=1.6, approaches=6, give_up=260, rest=6.0, swim_frames=SHARK_SWIM, bite_frame=SHARK_SWIM, fps=2.0,
                body=[60, 11], body_off=-4, mouth=64, tilt=0.42, climb=0.42, flip_cd=2.4, behind=0.7, turn_keep=0.55, sink_dark=True,
                drops=[["sharkfin", 0.5, 1, 1]],
                desc="Greenland shark: a slow, scarred giant five times your length, with a clouded, faintly glowing "
                     "eye and a jaw full of teeth. It cruises the deep water, sometimes sinking into the dark. When it "
                     "notices you it turns, surges and bites, swings round and comes back again and again; it only gives "
                     "up once you get well away.")),
    "walrus": (walrus, WAL_SWIM + WAL_CHARGE, dict(A, ai="charger", disposition="hostile", hp=240, speed=26, charge=140,
                accel=55, turn=2.4, damage=42, aggro_range=130, windup=0.5, chase_time=15.0, leash=360, attack_range=16,
                attack_cooldown=0.9, swim_frames=WAL_SWIM, charge_frame=WAL_SWIM, fps=3.6, body=[24, 11], body_off=-10, mouth=24, tusk=36, tilt=0.55, climb=0.55, flip_cd=1.0, behind=0.35, turn_keep=0.6,
                calves=[1, 2], calf="walrus_calf",
                desc="Walrus: huge, bulky and very aggressive. Usually trailed by one or two calves. Come anywhere near and "
                     "it turns on you, lowers its head and charges tusks-first, again and again; touch a calf and it comes "
                     "for you. Tusk hits are brutal.")),
    "walrus_calf": (walrus_calf, WAL_SWIM + WAL_CHARGE, dict(A, ai="charger", disposition="hostile",
                hp=60, speed=30, charge=110, accel=70, turn=3.2, damage=14, aggro_range=90, windup=0.45, chase_time=8.0, leash=200,
                attack_range=8, attack_cooldown=1.0, swim_frames=WAL_SWIM, charge_frame=WAL_SWIM, fps=4.5, body=[13, 6],
                body_off=-4, mouth=16, tusk=18, tilt=0.65, climb=0.65, flip_cd=0.6, behind=0.25, turn_keep=0.7, young=True,
                desc="Walrus calf: greyer, big-headed and tusk-less, tagging along behind its mother. Feisty: it joins her "
                     "charges and butts you itself, and hurting it brings the mother down on you.")),
    "narwhal": (narwhal, SWIM, dict(A, ai="pod", disposition="passive", hp=150, speed=17, charge=92, accel=30, turn=1.0,
                damage=26, attack_range=12, attack_cooldown=1.8, anger_time=16.0, alert_range=220, pack=[2, 3],
                swim_frames=SWIM, fps=3.0, body=[33, 6], body_off=-19, mouth=54, tilt=0.5, climb=0.5, flip_cd=1.5, behind=0.5, turn_keep=0.6,
                desc="Narwhal: elegant pods of 2-3 travelling together with slow fluke strokes. Passive, until you hurt "
                     "one: then the whole pod turns and charges with their spiral tusks until it cools off.")),
    "lions_mane": (jelly_bell, JELLY_FRAMES, dict(A, ai="jelly", disposition="passive", hp=40, speed=5, fps=1.1,
                bell=[11, 6], contact_damage=9, tentacles=14, tentacle_len=62, oral_arms=5, sting_cd=0.7,
                tentacle_col="#ffa066", tentacle_tip="#ffe2c4", arm_col="#c8483a", arm_hi="#f08a5a", drops=[["biog_ball", 1.0, 1, 3]],
                desc="Lion's mane jellyfish: a glowing orange bell trailing tentacles twice your length. The bell pulses "
                     "it gently along; every tentacle sways on its own and lags behind turns. Bell and tentacles both "
                     "sting. Only the bell can be hurt; when it dies the tentacles go limp and drift down. At night "
                     "far more of them gather in the Arctic's open water.")),
    "sea_spider": (spider_body, 3, dict(A, ai="spider", disposition="hostile", hp=180, speed=16, rush=34, damage=30,
                aggro_range=72, swipe_range=40, windup=0.7, swipe_time=0.45, attack_cooldown=1.6, chase_time=5.0,
                leash=150, threat_frame=2, leg_span=56, leg_len=[20, 26], body=[13, 9], drops=[["crab_meat", 0.25, 1, 1]],
                leg_col="#a45e38", leg_dark="#5e3424", leg_band="#e4c098", claw_col="#c07040", claw_tip="#2a1a16",
                desc="Giant sea spider: an enormous spider crab with legs far longer than you are tall. Walks the seabed "
                     "on eight independently stepping legs, pauses, then patrols on. Get close and it rears up, claws "
                     "raised, and swings them outward in a wide, readable sweep that hits very hard.")),
    "sea_spider_young": (lambda f: spider_body(f, 0.45), 3, dict(A, ai="spider", disposition="hostile", hp=45, speed=20,
                rush=40, damage=11, aggro_range=56, swipe_range=18, windup=0.5, swipe_time=0.35, attack_cooldown=1.2,
                chase_time=4.0, leash=100, threat_frame=2, leg_span=26, leg_len=[9, 12], body=[6, 4], scale=0.45, young=True,
                leg_col="#b06a42", leg_dark="#5e3424", leg_band="#ecc8a0", claw_col="#c87a48", claw_tip="#2a1a16",
                desc="Young sea spider: a small spider crab picking over the silt on spindly legs. Rears and snips at you "
                     "like the adults, just much weaker.")),
    "arctic_char": (char, 4, dict(A, ai="school", disposition="friendly", hp=5, swim_frames=4,
                    school={"count": [5, 12], "speed": 22, "jitter": 0.5, "span": [150, 60]},
                    desc="Arctic char: silver-grey schools of 5-12 with pink-orange bellies, weaving around the ice.")),
    "cod": (cod, 4, dict(A, ai="school", disposition="friendly", hp=8, swim_frames=4,
            school={"count": [1, 3], "speed": 12, "jitter": 0.3, "span": [90, 36]},
            desc="Atlantic cod: heavy mottled fish alone or in twos and threes, keeping low near rocks; swims off when approached.")),
}


def build():
    out, entries = {}, []
    for name, (fn, n, extra) in SPECIES.items():
        frames = [fn(i) for i in range(n)]
        cv = sheet(frames)
        out[name] = cv
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=len(frames),
                            behaviour=extra["ai"], **({"drops": []} | extra)))
    write_manifest("assets/creatures/arctic.json", tag(entries))
    items = list(out.values())
    W = sum(c.w // SPECIES[k][1] + 3 for k, c in out.items()) + 4
    LH = max(c.h for c in items) + 2
    lin = Canvas(W, LH)
    x = 2
    for k, c in out.items():
        fw = c.w // SPECIES[k][1]
        fr = Canvas(fw, c.h)
        fr.px = c.px[:, :fw].copy()
        fr.emit = c.emit[:, :fw].copy()
        lin.paste(fr, x, LH - 1 - c.h)
        x += fw + 3
    out["arctic_lineup"] = lin
    big = ["greenland_shark", "walrus", "walrus_calf", "narwhal", "penguin", "lions_mane", "sea_spider", "sea_spider_young", "cod"]
    bw = max(out[k].w for k in big)
    bf = Canvas(min(bw, 900) + 4, sum(out[k].h + 3 for k in big) + 2)
    y = 2
    for k in big:
        bf.paste(out[k], 2, y)
        y += out[k].h + 3
    out["arctic_big"] = bf
    return out
