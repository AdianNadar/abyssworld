"""Blue water: the open top layer of the ocean, above everything else (Living Ocean). Sheets face right.
Stats + AI in assets/creatures/pelagic.json; the layer is run by game/scripts/pelagic.gd (bait balls
in bait_ball.gd, hunters spawned by it, never by spawns.txt).

Bait schools (ai baitball: 40-60 fish balls, ribbons and splits; sardine / anchovy reuse their sheets)
  mackerel        green-blue tiger-striped back, silver belly
  skipjack_tuna   bigger: purple-blue back, dark stripes along the silver belly
  flying_fish     blue-black, silver; frame 2 = wings spread (glides away from danger)
  mahi_juvenile   small barred gold-green mahi, round the seaweed rafts
Hunters (predator.gd)
  yellowfin_tuna  cruiser: dark blue back, yellow side stripe, long yellow sickle fins and finlets
  mahi_mahi       cruiser: the adult dolphinfish, blunt bull forehead, gold-green, blue spots
  mako_shark      cruiser: metallic indigo, snow-white belly, pointed snout, crescent tail (rare)
  thresher_shark  cruiser: bronze-grey, a tail lobe as long as its body; slaps bait balls (rare)
  blue_marlin     ai marlin: cobalt, pale stripes, a tall sail, a long bill; zips across the screen
  black_marlin    ai marlin: slate-black, rigid sticking-out pectorals, a lower sail
  sailfish        ai marlin: slim deep blue, a huge spotted sail the length of the back; zips across
Rafts: game/assets/decor/pelagic/raft_<n>.png (sargassum mats, 2 sway frames).
No drops: none were specified.
"""
import math
import random

from pixelkit import Canvas, ramp, shade, hd
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag
from art.creatures.fauna import bend, eye, finish, sheet, EYE
from art.creatures.arctic import body_fill
from art.creatures import sharks

HD_GRAIN = 0.035
EXPORT = {}
REVIEW = ["pelagic_lineup", "pelagic_frames", "pelagic_rafts"]
SWIM = 6
SILVER = (214, 222, 230)


def _ftail(cv, x, cy, f, col, h=2.0, l=2.6):
    t = (-1, 1)[f % 2]
    cv.poly([(x, cy), (x - l, cy - h + t * 0.5), (x - l * 0.45, cy + t * 0.3), (x - l, cy + h + t * 0.5)], col)


# ------------------------------------------------------------------ bait school fish
def krill(f):
    """Antarctic krill: a tiny see-through pink-orange shrimp curled a little, a black eye, a red gut
    line, legs paddling (f 0 / 1 = legs forward / back). Huge clouds of them under the Arctic ice."""
    cv = Canvas(6, 4)
    body = (236, 140, 112)
    pale = (250, 196, 170)
    for x, y in ((1, 1), (2, 1), (3, 1), (4, 1), (1, 2), (2, 2), (3, 2), (4, 2), (0, 2), (5, 1)):
        cv.set(x, y, body)
    cv.set(2, 1, pale); cv.set(3, 1, pale)              # glassy back
    cv.set(3, 2, (200, 60, 50))                         # the red gut
    cv.set(5, 1, (20, 16, 20))                          # eye
    cv.set(0, 1, (220, 120, 100))                       # tail fan flick
    for x in ((2, 4) if f == 0 else (1, 3)):            # paddling legs
        cv.set(x, 3, (210, 110, 96))
    return cv


def mackerel(f):
    """Atlantic mackerel: slim torpedo, iridescent green-blue back with wavy black tiger stripes, a
    silvery-blue flank and a pale belly."""
    s = ramp("mack_s", "#8ea6b8", dark=2, light=2)
    back = (44, 112, 110)
    cv = Canvas(13, 5)
    cv.ellipse(6.8, 2.4, 4.8, 1.5, s[2])
    cv.line(4, 3, 10, 3, s[3])
    _ftail(cv, 2.4, 2, f, s[1], h=1.8, l=2.2)
    cv = finish(cv)
    for x in range(3, 11):
        cv.set(x, 1, back)
    for x in (4, 6, 8):                                # tiger bars across the back
        cv.set(x, 1, (16, 28, 32))
        cv.set(x + 1, 2, (40, 70, 80))
    cv.set(10, 2, EYE)
    return cv


def skipjack_tuna(f):
    """Skipjack tuna: a stout little tuna, purple-blue back, silver belly with 4 dark stripes."""
    s = ramp("skip_s", "#a4b0c4", dark=2, light=2)
    back = ramp("skip_b", "#3a3e78", dark=2, light=1)
    cv = Canvas(19, 8)
    body_fill(cv, 4, 17, 4, lambda t: 0.8 + 2.4 * math.sin(min(1.0, t * 1.05) * math.pi * 0.62) ** 0.8,
              back[1], back[2], s[3])
    cv.poly([(10, 1.5), (12, -0.2), (13, 1.6)], back[1])     # dorsal
    _ftail(cv, 4.6, 4, f, back[1], h=3.2, l=3.2)
    cv = finish(cv)
    for i, y in enumerate((4, 5, 5, 6)):                # belly stripes
        for x in range(5 + i, 13 - i):
            if cv.get(x, y)[3]:
                cv.set(x, y + (i % 2) * 0, (70, 76, 104) if (x + i) % 5 else s[2])
    for x in (6, 7, 8):                                 # finlets
        cv.set(x, 2, (240, 230, 140))
    cv.set(15, 3, EYE)
    return cv


def flying_fish(f):
    """Flying fish: slim, blue-black back, silver belly, a long lower tail lobe; frame 2 glides with the
    huge pectoral 'wings' spread wide (it bolts away from danger like this)."""
    s = ramp("fly_s", "#c8d4e4", dark=2, light=2)
    back = (30, 50, 104)
    cv = Canvas(16, 11)
    cy = 5
    glide = f == 2
    if glide:
        wing = ramp("fly_w", "#7aa4d8", dark=2, light=2)
        cv.poly([(9, cy - 0.5), (5, cy - 5.5), (2, cy - 5), (7, cy - 0.5)], wing[2])      # far wing up
        cv.poly([(9, cy + 0.5), (4, cy + 5.4), (1.5, cy + 4.6), (7, cy + 0.8)], wing[3])  # near wing down
    cv.ellipse(8.6, cy, 5.4, 1.4, s[3])
    t = 0 if glide else (-1, 1)[f % 2]
    cv.poly([(3.6, cy), (0.5, cy - 1.8 + t * 0.4), (2.0, cy + 0.2), (0, cy + 2.8 + t * 0.4)], s[1])   # long low lobe
    if not glide:
        cv.poly([(9, cy + 0.5), (6, cy + 2.5 + t * 0.5), (5, cy + 2)], (110, 140, 190))   # folded wing
    cv = finish(cv)
    for x in range(4, 14):
        cv.set(x, cy - 1, back)
    if glide:
        for (x, y) in ((4, cy - 4), (5, cy - 3), (3, cy + 3), (4, cy + 4)):               # wing veins
            cv.set(x, y, (60, 90, 150))
    cv.set(13, cy - 1, EYE)
    return cv


def mahi_juvenile(f):
    """Young mahi-mahi: a small gold-green fish with dark vertical bars and a blue-tipped back fin."""
    g = ramp("mahij", "#c8c040", dark=2, light=2)
    cv = Canvas(14, 6)
    cv.ellipse(7.4, 3, 5.2, 1.8, g[2])
    cv.ellipse(8, 4, 4, 0.7, g[4])
    cv.line(4, 1, 11, 1, (40, 120, 170))                 # the long back fin
    _ftail(cv, 2.6, 3, f, g[1], h=2.2, l=2.4)
    cv = finish(cv)
    for x in (4, 6, 8, 10):
        for y in (2, 3):
            if cv.get(x, y)[3]:
                cv.set(x, y, (70, 80, 40))
    cv.set(11, 2, EYE)
    return cv


# ------------------------------------------------------------------ hunters
TUNA_SWIM = SWIM


def yellowfin_tuna(f):
    """Yellowfin tuna: a big fast torpedo, navy-black back, a golden stripe along the side, a silver
    belly, long yellow sickle second dorsal + anal fins and a row of yellow finlets. 0-5 swim, 6 bite."""
    back = ramp("yft_b", "#22305c", dark=2, light=2)
    s = ramp("yft_s", "#c8d2dc", dark=2, light=2)
    yl = (250, 214, 44)
    cv = Canvas(40, 20)
    cy = 10
    bite = f == TUNA_SWIM
    ph = (f if not bite else 1) / TUNA_SWIM * math.tau
    body_fill(cv, 6, 37, cy, lambda t: 0.7 + 4.6 * math.sin(math.pi * min(0.96, t ** 1.2)) ** 0.8,
              back[1], back[2], s[3])
    cv.poly([(19, cy - 4), (21, cy - 7.5), (23, cy - 4.6)], back[1])                  # first dorsal
    sw = math.sin(ph - 1.0) * 0.8
    cv.poly([(15, cy - 3.6), (11 - sw, cy - 9), (18, cy - 4.0)], yl)                  # long sickle 2nd dorsal
    cv.poly([(15, cy + 3.2), (11 + sw, cy + 8.5), (18, cy + 3.6)], yl)                  # and anal
    tl = 4 + 0.8 * abs(math.cos(ph))
    cv.poly([(7, cy), (7 - tl, cy - 6.5), (7 - tl * 0.35, cy), (7 - tl, cy + 6.5)], back[1])   # crescent tail
    cv.poly([(29, cy + 1), (20, cy + 2.5 + sw), (22, cy + 3.5 + sw)], back[1])        # long pectoral
    bend(cv, ph, 1.4, 30, k=0.2)
    cv = finish(cv)
    for x in range(9, 33):                                                            # the gold stripe
        y = cy - 1 - (1 if 14 < x < 28 else 0)
        if cv.get(x, y)[3]:
            cv.set(x, y, yl)
    for x in (8, 10, 12):                                                              # finlets
        for y in (cy - 3, cy + 3):
            if cv.get(x, y)[3]:
                cv.set(x, y, yl)
    if bite:
        cv.line(33, cy + 1, 37, cy + 2, (40, 20, 26))
    cv.set(33, cy - 1, (220, 226, 236)); cv.set(34, cy - 1, EYE)
    return cv


def mahi_mahi(f):
    """Mahi-mahi (dolphinfish) adult: a long, tapering, compressed body in electric gold-green fading to
    yellow, scattered blue spots, a blunt square bull forehead, a blue fin running the whole back and a
    deeply forked yellow tail. 0-5 swim, 6 bite."""
    g = ramp("mahi_g", "#7ec040", dark=2, light=2)
    y = ramp("mahi_y", "#f0d040", dark=2, light=2)
    blue = (40, 110, 200)
    cv = Canvas(46, 20)
    cy = 10
    bite = f == SWIM
    ph = (f if not bite else 1) / SWIM * math.tau
    body_fill(cv, 6, 38, cy, lambda t: 0.6 + 5.4 * math.sin(min(1.0, t * 1.0) * math.pi * 0.55) ** 0.9,
              g[1], g[2], y[3])
    cv.poly([(34, cy - 6), (39, cy - 6), (40, cy - 2), (39, cy + 3), (34, cy + 4)], g[2])   # the square forehead
    sw = math.sin(ph - 1.2) * 0.6
    pts = [(38, cy - 6.2)]
    for i in range(10):
        x = 38 - i * 3.0
        pts.append((x, cy - 8.2 + i * 0.35 + (sw if i > 6 else 0)))
    pts += [(8, cy - 2.4), (38, cy - 5.2)]
    cv.poly(pts, blue)                                                                 # the long back fin
    cv.poly([(26, cy + 3.4), (10, cy + 5.6), (9, cy + 3)], y[1])                       # long anal fin
    tl = 6 + 1.0 * abs(math.cos(ph))
    cv.poly([(7, cy), (7 - tl, cy - 7), (7 - tl * 0.3, cy - 0.2), (7 - tl, cy + 7)], y[2])    # forked tail
    cv.poly([(32, cy + 2), (26, cy + 4 + sw), (28, cy + 5 + sw)], y[1])                # pectoral
    bend(cv, ph, 1.6, 32, k=0.2)
    cv = finish(cv)
    rnd = random.Random(7)
    for _ in range(16):                                                                # the blue spots
        x, yy = rnd.randint(12, 34), rnd.randint(cy - 3, cy + 2)
        if cv.get(x, yy)[3] and cv.get(x, yy)[:3] != (0, 0, 0):
            cv.set(x, yy, (60, 140, 220))
    if bite:
        cv.line(36, cy + 2, 40, cy + 3, (40, 20, 26))
    cv.set(36, cy - 1, (230, 230, 220)); cv.set(37, cy - 1, EYE)
    return cv


MARLIN_SWIM = SWIM


def marlin(f, kind):
    """Marlin: a huge spear-billed torpedo. Blue: cobalt back with pale-blue vertical stripes, a tall sail
    that runs low along the back, long pectorals laid back. Black: slate-black, faint stripes, a lower sail
    and the rigid pectorals that stick straight out (they can't fold them). 0-5 swim, 6 zoom (fins down)."""
    if kind == "blue":
        back = ramp("bmar_b", "#1e3c8c", dark=2, light=2)
        stripe = (130, 180, 240)
        sail_h = 14
    elif kind == "sail":                                  # sailfish: slimmer, a huge spotted sail along the back
        back = ramp("sail_b", "#24508e", dark=2, light=2)
        stripe = (150, 196, 240)
        sail_h = 20
    else:
        back = ramp("kmar_b", "#2a2e3c", dark=2, light=2)
        stripe = (90, 110, 140)
        sail_h = 9
    s = ramp(kind + "_mar_s", "#d0d8e2", dark=2, light=2)
    cv = Canvas(96, 32)
    cy = 17
    zoom = f == MARLIN_SWIM
    ph = (f if not zoom else 0) / MARLIN_SWIM * math.tau
    girth = 4.6 if kind == "sail" else 5.8
    body_fill(cv, 12, 70, cy, lambda t: 0.7 + girth * math.sin(math.pi * min(0.97, t ** 1.25)) ** 0.85,
              back[1], back[2], s[3])
    cv.line(69, cy, 95, cy, back[3])                                              # the bill
    cv.line(69, cy + 1, 88, cy + 1, back[2])
    sw = 0.0 if zoom else math.sin(ph - 1.0) * 0.8
    sh = sail_h * (0.45 if zoom else 1.0)
    if kind == "sail":                                    # a tall sail the length of the back, rounded on top
        top = cy - 4.4
        prof = [0.55, 0.9, 1.0, 0.97, 0.9, 0.8, 0.68, 0.55, 0.42, 0.3]   # a fan: tall in front, sloping back
        pts = [(60, top)]
        for i, k in enumerate(prof):
            pts.append((58 - i * 3.9, top - sh * k + (sw if i > 5 else 0)))
        pts += [(20, cy - 3.2), (60, cy - 3.6)]
        cv.poly(pts, back[2])
        for i in range(1, len(prof) - 1):                 # the fin rays
            x = int(58 - i * 3.9)
            cv.line(x, int(top), x - 1, int(top - sh * prof[i]) + 1, back[1])
    else:
        pts = [(60, cy - 5.5), (56, cy - 5.5 - sh), (52, cy - 5.6 - sh * 0.9)]             # the sail: tall at the front,
        for i in range(1, 8):                                                           # then running low along the back
            pts.append((52 - i * 4.4, cy - 5.6 - sh * (0.5 - i * 0.05) + (sw if i > 4 else 0)))
        pts += [(20, cy - 3.6), (60, cy - 4.5)]
        cv.poly(pts, back[1])
    tl = 9 + (0 if zoom else 1.6 * abs(math.cos(ph)))
    cv.poly([(13, cy), (13 - tl, cy - 10), (13 - tl * 0.3, cy), (13 - tl, cy + 10)], back[1])   # the crescent tail
    if kind == "black" or not zoom:
        if kind == "black":                                                             # rigid: straight out and down
            cv.poly([(55, cy + 3), (50, cy + 12), (48, cy + 11.5), (52, cy + 3)], back[1])
        else:
            cv.poly([(56, cy + 3), (44, cy + 7 + sw), (46, cy + 8 + sw)], back[1])
    cv.poly([(30, cy + 4.5), (24, cy + 8.5), (22, cy + 5)], back[1])                    # anal fin
    if not zoom:
        bend(cv, ph, 1.6, 56, k=0.15)
    cv = finish(cv)
    for x in range(24, 60, 4):                                                          # pale vertical stripes
        for yy in range(cy - 4, cy + 2):
            p = cv.get(x, yy)
            if p[3] and p[:3] != (0, 0, 0):
                cv.set(x, yy, stripe)
    if kind == "sail" and not zoom:                       # dark spots on the sail
        for i, x in enumerate(range(24, 58, 4)):
            for yy in range(cy - 4 - int(sh) + 3, cy - 6, 4):
                yy2 = yy + (2 if i % 2 else 0)
                p = cv.get(x + 2, yy2)
                if p[3] and p[:3] != (0, 0, 0):
                    cv.set(x + 2, yy2, (12, 22, 58))
    cv.set(64, cy - 1, (230, 236, 240)); cv.set(65, cy - 1, EYE); cv.set(65, cy, EYE)
    return cv


# ------------------------------------------------------------------ sharks (sharks.py spec drawer)
def _mako_after(cv, c):
    ex, ey = c["S"]["eye"]
    cv.set(ex - 1, ey, (8, 8, 14)); cv.set(ex, ey + 1, (8, 8, 14)); cv.set(ex + 1, ey + 1, (8, 8, 14))   # big black eye


MAKO = dict(
    name="mako", W=78, H=30, cy=14, x0=13, x1=72, rad=sharks._blunt(6.0, 0.6, at=0.5, q=1.4, e=0.8), hump=0.08,
    belly_k=0.9, cols=("#28388a", "#3c56b0", "#f2f4f6", "#24327a"),
    tail=dict(up=(11, 11), lo=(10, 10)), dorsal=(33, 42, 37, 10), dorsal2=(20, 22, 19, 2),
    anal=(21, 23, 20, 2), pelvic=(28, 31, 27, 3), pect=(52, 12, 8), gills=(54, 5, 1.6, 6),
    jaw=((60, 17), (70, 16)), eye=(64, 12), after=_mako_after, pivot=50, amp=4.0, k=0.11, big_eye=True)
# mako: metallic indigo-blue, crisp snow-white belly, a sharp conical snout, a big black eye, crescent tail


def _tiger_marks(cv, c):
    cy = c["cy"]
    dark = (40, 38, 30)
    rnd = random.Random(31)
    for i in range(13):                                         # tiger bars: bold, slanted, down to the belly line
        x0 = 28 + i * 5.6 + rnd.uniform(-1.0, 1.0)
        L = rnd.uniform(9, 13) if i < 10 else rnd.uniform(6, 9)
        for k in range(int(L)):
            x = round(x0 - k * 0.4)
            y = cy - 11 + k
            for xx in (x, x + 1):
                p = cv.get(xx, y)
                if p[3] and sum(p[:3]) < 500:
                    cv.set(xx, y, dark)
    for _ in range(30):                                         # spots over the head
        x, y = rnd.randrange(86, 106), rnd.randrange(cy - 9, cy + 1)
        p = cv.get(x, y)
        if p[3] and sum(p[:3]) < 500:
            cv.set(x, y, dark)


def _tiger_after(cv, c):
    ex, ey = c["S"]["eye"]
    cv.set(ex, ey, (14, 14, 18)); cv.set(ex + 1, ey, (14, 14, 18)); cv.set(ex, ey - 1, (200, 190, 150), 0.5)


TIGER = dict(
    name="tiger", W=118, H=44, cy=21, x0=20, x1=110, rad=sharks._blunt(9.8, 3.6, at=0.56, q=2.2, e=0.55), hump=0.09,
    belly_k=0.9, cols=("#6a6a56", "#8e8c72", "#ebe6d4", "#5c5c4a"),
    tail=dict(up=(19, 17), lo=(11, 9)), dorsal=(52, 65, 57, 15), dorsal2=(31, 35, 30, 4),
    anal=(33, 37, 31, 4), pelvic=(43, 48, 41, 5), pect=(79, 19, 13), gills=(82, 5, 2.2, 8), marks=_tiger_marks,
    jaw=((91, 27), (108, 26)), eye=(99, 18), after=_tiger_after, pivot=76, amp=6.0, k=0.075, power=1.4)
# tiger: the biggest, a broad blunt square snout, olive-grey with dark slanted tiger bars, a long upper tail lobe


def _thresh_after(cv, c):
    ex, ey = c["S"]["eye"]
    cv.set(ex - 1, ey, (12, 12, 18)); cv.set(ex, ey - 1, (12, 12, 18))     # the thresher's big eye


THRESHER = dict(
    name="thresh", W=116, H=40, cy=26, x0=56, x1=108, rad=sharks._blunt(6.6, 2.8, at=0.52, q=1.9, e=0.6), hump=0.1,
    cols=("#5e4c64", "#7e6c84", "#ece6e2", "#56465c"),
    tail=dict(kind="thresh", up=(54, 11), lo=(6, 5)), dorsal=(76, 85, 79, 10), dorsal2=(61, 63, 60, 2),
    anal=(62, 64, 61, 2), pelvic=(70, 73, 69, 3), pect=(92, 14, 10), gills=(93, 5, 1.6, 6),
    jaw=((98, 29), (106, 28.5)), eye=(101, 24), after=_thresh_after, pivot=92, amp=3.6, k=0.11, big_eye=True)
# thresher: bronze-purple-grey, white belly, a short snout, big eye, and the scythe of a tail


# ------------------------------------------------------------------ seaweed rafts (decor)
def raft(v, f):
    """A floating sargassum mat: a tangle of olive-gold leafy fronds bristling with round air bladders,
    a few leafy strands trailing below. f = sway frame (the strands swing)."""
    rnd = random.Random(40 + v)
    w = (46, 60, 36)[v]
    cv = Canvas(w, 22)
    ol = ramp("sarg", "#b89a30", dark=3, light=2)
    for i in range(int(w * 1.1)):                       # the mat: overlapping blobs, thick in the middle
        x = rnd.uniform(3, w - 3)
        k = 1 - abs(x - w / 2) / (w / 2)
        y = 4.5 + rnd.uniform(-1.2, 1.2) * k
        cv.ellipse(x, y, rnd.uniform(1.4, 2.8), rnd.uniform(0.8, 1.3) + k * 1.0, ol[rnd.choice((2, 2, 3, 4))])
    cv = shade.outline(cv, darken=2)
    for i in range(5 + v * 2):                          # hanging leafy strands (no outline: light and loose)
        x = rnd.uniform(5, w - 5)
        ln = rnd.uniform(5, 13)
        sway = (1 if f else -1) * rnd.uniform(0.6, 1.8)
        for j in range(1, int(ln)):
            px = x + sway * (j / ln) ** 1.5 + math.sin(j * 0.9 + i) * 0.5
            cv.set(round(px), 7 + j, ol[2] if j < ln * 0.6 else ol[1])
            if j % 2 == 0:                              # little leaf blades off the stem
                cv.set(round(px) + (1 if (i + j) % 4 == 0 else -1), 7 + j, ol[3])
    for i in range(int(w * 0.7)):                       # air bladders: little golden beads
        x, y = rnd.uniform(3, w - 3), rnd.uniform(2, 7)
        if cv.get(round(x), round(y))[3]:
            cv.set(round(x), round(y), (240, 214, 96))
    return cv


# ------------------------------------------------------------------ species table
O = dict(biome="ocean")
BAIT = dict(O, ai="baitball", disposition="friendly", hp=5)
CRUISER = dict(ai="cruiser", disposition="passive", accel=90, turn=2.6, attack_turn=3.2, close=0, snap_chance=0.0,
               attack_cooldown=1.0, give_up=320, chase_time=10.0, rest=6.0, climb=0.9, tilt=0.6, flip_cd=0.35,
               behind=0.2, turn_keep=0.6)
SPECIES = {
    "krill_school": (krill, 2, dict(BAIT, biome="arctic", group="krill", school={"count": [50, 70], "speed": 24, "span": [200, 70]},
              desc="Krill: tiny glassy pink-orange shrimp in drifting clouds of hundreds just under the Arctic ice. "
                   "Nearly everything up there eats them: penguins, belugas, squid and the little fish schools.")),
    "mackerel": (mackerel, 2, dict(BAIT, school={"count": [40, 56], "speed": 34, "span": [240, 90]},
                 desc="Atlantic mackerel: iridescent green-blue backs striped like tigers over silver bellies, in huge "
                      "flashing schools high in the open water. Tuna, mahi-mahi, marlin and dolphins come up for them.")),
    "skipjack_tuna": (skipjack_tuna, 2, dict(BAIT, school={"count": [24, 34], "speed": 40, "span": [260, 100]},
                      desc="Skipjack tuna: stout little purple-backed tuna with dark stripes along their silver bellies, "
                           "racing through the top of the ocean in big schools. Marlin and makos chase them.")),
    "flying_fish": (flying_fish, 3, dict(BAIT, school={"count": [26, 38], "speed": 42, "span": [240, 50], "style": "flyer"},
                    desc="Flying fish: slim blue-backed fish that keep to the very top of the ocean. When something "
                         "comes for them they throw out their huge wing-like fins and glide off in every direction.")),
    "mahi_juvenile": (mahi_juvenile, 2, dict(BAIT, school={"count": [14, 22], "speed": 44, "span": [140, 60], "style": "raft"},
                      desc="Young mahi-mahi: small barred gold-green fish that dart about in fast schools round the floating "
                           "seaweed rafts near the top. They go their own way as they grow into big lone hunters.")),
    "yellowfin_tuna": (yellowfin_tuna, TUNA_SWIM + 1, dict(O, **CRUISER, band_lock=True, hp=70, speed=34, burst=170, damage=14,
                       attack_range=8, swim_frames=TUNA_SWIM, bite_frame=TUNA_SWIM, fps=9.0, body=[14, 4], body_off=0,
                       mouth=17, drops=[],
                       desc="Yellowfin tuna: big, fast torpedoes with navy backs, a golden stripe and long yellow sickle "
                            "fins, hunting in small packs through the top of the ocean and tearing into the bait balls. "
                            "They leave you alone unless you hit one.")),
    "mahi_mahi": (mahi_mahi, SWIM + 1, dict(O, **dict(CRUISER, close=64, snap_chance=4.0), band_lock=True, hp=55,
                  speed=32, burst=160, damage=12, attack_range=8,
                  swim_frames=SWIM, bite_frame=SWIM, fps=9.0, body=[16, 4], body_off=0, mouth=19, drops=[],
                  desc="Mahi-mahi: a big, electric gold-green hunter with blue spots, a blunt square forehead and a fin "
                       "down its whole back. Adults roam the top of the ocean alone or in pairs, charging into schools "
                       "of mackerel and flying fish. Swim close and it goes for you, but it won't follow you down out of "
                       "the top layer.")),
    "mako_shark": ((lambda f: sharks.shark(f, MAKO)), sharks.SWIM + sharks.BITE, dict(O, **dict(CRUISER, close=110,
                   snap_chance=3.0, give_up=600, chase_time=25.0), hp=140, speed=30,
                   burst=190, damage=22, attack_range=10, swim_frames=sharks.SWIM, bite_frame=sharks.SWIM,
                   jaws={"open": sharks.SWIM, "wide": sharks.SWIM + 1, "snap": sharks.SWIM + 2, "open_at": 34},
                   fps=9.0, body=[22, 5], body_off=-1, mouth=29, drops=[],
                   desc="Shortfin mako: a rare, sleek, metallic-indigo shark with a snow-white belly, a pointed snout "
                        "and big black eyes - the fastest shark in the sea. It keeps to the top of the ocean, rocketing "
                        "into the bait balls. Come near and it goes for you - and it follows you down, wherever you swim.")),
    "tiger_shark": ((lambda f: sharks.shark(f, TIGER)), sharks.SWIM + sharks.BITE, dict(O, **dict(CRUISER, close=90,
                    snap_chance=3.0, give_up=500, chase_time=20.0, accel=70, turn=2.1, attack_turn=2.7, flip_cd=0.6),
                    biome="wrecks", band_lock=True, hp=480, speed=26, burst=170, damage=52, attack_range=13,
                    swim_frames=sharks.SWIM, bite_frame=sharks.SWIM,
                    jaws={"open": sharks.SWIM, "wide": sharks.SWIM + 1, "snap": sharks.SWIM + 2, "open_at": 46},
                    fps=6.0, body=[38, 9], body_off=-2, mouth=44, drops=[],
                    desc="Tiger shark: the biggest and strongest shark in the sea - olive-grey with dark tiger bars "
                         "and a broad, blunt head. It patrols the top of the water over The Wrecks, eating "
                         "constantly: schooling fish, makos, dolphins, anything. Stay deep - come close and it comes "
                         "for you, and its bite is savage (52).")),
    "thresher_shark": ((lambda f: sharks.shark(f, THRESHER)), sharks.SWIM + sharks.BITE, dict(O, **dict(CRUISER,
                       close=72, snap_chance=3.0), band_lock=True, hp=150,
                       speed=24, burst=150, damage=16, attack_range=10, slap=[3, 30], swim_frames=sharks.SWIM,
                       bite_frame=sharks.SWIM, jaws={"open": sharks.SWIM, "wide": sharks.SWIM + 1, "snap": sharks.SWIM + 2,
                       "open_at": 30}, fps=8.0, body=[20, 5], body_off=4, mouth=26, drops=[],
                       desc="Thresher shark: a rare bronze-grey shark with big eyes and a scythe of a tail as long as its "
                            "body. It whips the tail into a bait ball and stuns a handful of fish at once, then eats them. "
                            "Swim close and it turns on you, but it won't follow you down out of the top layer.")),
    "blue_marlin": ((lambda f: marlin(f, "blue")), MARLIN_SWIM + 1, dict(O, ai="marlin", disposition="hostile", hp=170,
                    speed=40, burst=330, accel=520, turn=2.2, damage=60, swim_frames=MARLIN_SWIM, dash_frame=MARLIN_SWIM,
                    fps=8.0, body=[26, 5], body_off=0, mouth=40, climb=0.8, tilt=0.7, flip_cd=0.4, behind=0.25,
                    turn_keep=0.5, zoom_len=520, zoom_you=0.12, drops=[],
                    desc="Blue marlin: a rare giant of the open ocean, cobalt with pale stripes, a tall sail and a long "
                         "spear of a bill. It cruises fast, then rockets straight through the bait balls, spearing "
                         "every fish in its path, then it's gone. Get in its way and it hits for 60.")),
    "black_marlin": ((lambda f: marlin(f, "black")), MARLIN_SWIM + 1, dict(O, ai="marlin", disposition="hostile", hp=190,
                     speed=40, burst=350, accel=560, turn=2.0, damage=70, swim_frames=MARLIN_SWIM, dash_frame=MARLIN_SWIM,
                     fps=8.0, body=[26, 5], body_off=0, mouth=40, climb=0.8, tilt=0.7, flip_cd=0.4, behind=0.25,
                     turn_keep=0.5, zoom_len=560, zoom_you=0.15, drops=[],
                     desc="Black marlin: a rare slate-black giant with a lower sail and stiff pectoral fins it can't "
                          "fold. The fastest thing in the sea: it zooms through schools and skewers whatever it "
                          "meets, then it's gone. In its path it hits for 70.")),
    "sailfish": ((lambda f: marlin(f, "sail")), MARLIN_SWIM + 1, dict(O, ai="marlin", disposition="hostile", hp=120,
                 speed=40, burst=310, accel=520, turn=2.4, damage=45, swim_frames=MARLIN_SWIM, dash_frame=MARLIN_SWIM,
                 fps=8.0, body=[24, 4], body_off=0, mouth=40, climb=0.8, tilt=0.7, flip_cd=0.4, behind=0.25,
                 turn_keep=0.5, drops=[],
                 desc="Sailfish: a slim, deep-blue billfish with a huge spotted sail along its whole back and a long "
                      "spear of a bill. It streaks across the top of the ocean from one side to the other, running "
                      "through any fish in its way, and hits you for 45 if you're in its path.")),
}


def build():
    out, entries = {}, []
    for name, (fn, n, extra) in SPECIES.items():
        cv = sheet([fn(i) for i in range(n)])
        out[name] = cv
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=n,
                            behaviour=extra["ai"] or "wander", **({"drops": []} | extra)))
    write_manifest("assets/creatures/pelagic.json", tag(entries))
    rafts = []
    for v in range(3):
        cv = sheet([raft(v, f) for f in range(2)])
        out[f"raft_{v}"] = cv
        EXPORT[f"raft_{v}"] = f"game/assets/decor/pelagic/raft_{v}.png"
        rafts.append(cv)
    items = [out[k] for k in SPECIES]
    W = sum(c.w // max(1, SPECIES[k][1]) + 3 for c, k in zip(items, SPECIES)) + 4
    LH = max(c.h for c in items) + 2
    lin = Canvas(W, LH)
    x = 2
    for c, k in zip(items, SPECIES):
        fw = c.w // SPECIES[k][1]
        one = Canvas(fw, c.h)
        one.px = c.px[:, :fw * getattr(c, "k", 1)].copy()
        lin.paste(one, x, LH - 1 - c.h)
        x += fw + 3
    out["pelagic_lineup"] = lin
    big = [out[k] for k in ("tiger_shark", "yellowfin_tuna", "mahi_mahi", "mako_shark", "thresher_shark", "blue_marlin", "black_marlin",
                            "flying_fish")]
    bf = Canvas(max(c.w for c in big) + 4, sum(c.h + 3 for c in big) + 2)
    y = 2
    for c in big:
        bf.paste(c, 2, y)
        y += c.h + 3
    out["pelagic_frames"] = bf
    rc = Canvas(max(c.w for c in rafts) + 4, sum(c.h + 3 for c in rafts) + 2)
    y = 2
    for c in rafts:
        rc.paste(c, 2, y)
        y += c.h + 3
    out["pelagic_rafts"] = rc
    return out
