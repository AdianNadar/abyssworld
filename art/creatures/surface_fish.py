"""Surface fish batch: more variety over every surface biome except The Wrecks.
Sheets face right; frames side by side. Stats + AI in assets/creatures/surface_fish.json.

Rocky Reef
  cardinal_tetra       school   neon-striped little fish round the rocks
  sheephead            ""       hostile wrasse: fast, bites, not much health (creature.gd chase)
  parrotfish_stoplight ""       friendly grazer, pairs (group parrotfish)
  parrotfish_queen     ""       friendly grazer, pairs (group parrotfish)
  eagle_ray            cruise   small orange spotted eagle ray, gliding over the sand
  cuttlefish           hover    hangs over the rocks, fin skirt rippling, drifts off
  lingcod              ambush   big mottled ambusher: sits on rock, lunges when you're close
  sergeant_major       school   yellow-and-black barred damsels
  yellowtail_jack      school   fast silver streams
  goatfish             ""       friendly, roots along the sand with its barbels
Reef:   anthias, butterflyfish, moorish_idol (schools)
Kelp:   sardine, senorita (schools), opaleye (friendly, small groups)
Arctic: capelin, herring (schools), snailfish (friendly, near the floor)
No drops: none were specified.
"""
import math

from pixelkit import Canvas, ramp, shade
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag
from art.creatures.fauna import sheet, bend, eye, finish, SWIM, EYE

HD_GRAIN = 0.035
EXPORT = {}
REVIEW = ["surface_fish_lineup", "surface_fish_frames"]
WHITE = (240, 242, 238)
BLACK = (22, 20, 28)


def _tail(cv, x, cy, f, col, h=2.0, l=2.6, fork=False):
    t = (-1, 1)[f % 2]
    if fork:
        cv.poly([(x, cy), (x - l, cy - h + t * 0.5), (x - l * 0.45, cy + t * 0.3), (x - l, cy + h + t * 0.5)], col)
    else:
        cv.poly([(x, cy), (x - l, cy - h + t * 0.5), (x - l, cy + h + t * 0.5)], col)


# ------------------------------------------------------------------ small school fish (2 frames)
def cardinal_tetra(f):
    """Cardinal tetra: slim, an electric blue-green stripe along the top half, deep red underneath."""
    red = ramp("ctetra_r", "#d8243a", dark=2, light=2)
    neon = (70, 230, 255)
    cv = Canvas(11, 5)
    cv.ellipse(5.8, 2.2, 4.0, 1.6, red[2])
    cv.set(4, 0, red[1])
    _tail(cv, 2.2, 2, f, (220, 220, 230), h=1.6, l=2.2, fork=True)
    cv = finish(cv)
    for x in range(3, 10):
        cv.set(x, 1, neon)
    cv.set(9, 2, EYE)
    return cv


def sergeant_major(f):
    """Sergeant major: deep-bodied damsel, yellow back, five black bars, silvery belly."""
    y = ramp("sgt_y", "#f0d040", dark=2, light=2)
    s = ramp("sgt_s", "#c8d4dc", dark=1, light=1)
    cv = Canvas(12, 8)
    cy = 4
    cv.ellipse(6, cy, 4.2, 2.8, s[1])
    cv.ellipse(6, cy - 1.2, 4.0, 1.7, y[2])
    cv.poly([(3.5, cy - 2.2), (6, cy - 3.8), (8.5, cy - 2.4)], y[1])
    _tail(cv, 2.2, cy, f, s[0], h=2.2, l=2.4, fork=True)
    cv = finish(cv)
    for x in (3, 5, 7, 9):
        for yy in range(1, 7):
            if cv.get(x, yy)[3] and cv.get(x, yy)[:3] != BLACK:
                cv.set(x, yy, (30, 30, 36))
    cv.set(10, cy - 1, EYE)
    return cv


def yellowtail_jack(f):
    """Yellowtail jack: torpedo silver body, a yellow stripe nose to tail, a bright yellow forked tail."""
    s = ramp("ytj_s", "#a8b8c8", dark=2, light=2)
    yl = (250, 214, 60)
    cv = Canvas(15, 6)
    cv.ellipse(8, 3, 5.8, 1.8, s[2])
    cv.ellipse(8.5, 4, 4.5, 0.8, s[4])
    _tail(cv, 2.6, 3, f, yl, h=2.4, l=2.6, fork=True)
    cv = finish(cv)
    for x in range(3, 13):
        cv.set(x, 2, yl)
    cv.set(12, 2, EYE)
    return cv


def anthias(f):
    """Lyretail anthias: hot pink-orange, a lilac streak under the eye, long lyre tail tips."""
    o = ramp("anthias", "#ff7a5a", dark=2, light=2)
    lil = (200, 150, 255)
    cv = Canvas(12, 6)
    cv.ellipse(6.5, 3, 4.0, 1.9, o[2])
    cv.poly([(4.5, 1.4), (6, -0.2), (8, 1.2)], o[3])
    t = (-1, 1)[f]
    cv.poly([(2.6, 3), (0, 0.5 + t * 0.4), (1.2, 3), (0, 5.5 + t * 0.4)], o[1])
    cv = finish(cv)
    cv.set(9, 3, lil); cv.set(8, 4, lil)
    cv.set(9, 2, EYE)
    return cv


def butterflyfish(f):
    """Butterflyfish: a tall pale-yellow disc, a black eye band, a dark false eyespot by the tail, a pointed snout."""
    y = ramp("bfly", "#f4dc58", dark=2, light=2)
    w = ramp("bfly_w", "#f4f0e0", dark=1, light=1)
    cv = Canvas(12, 10)
    cy = 5
    cv.ellipse(5.8, cy, 3.6, 3.6, w[1])
    cv.ellipse(5.4, cy, 3.4, 3.3, y[2])
    cv.poly([(8.6, cy - 0.6), (11, cy + 0.2), (8.6, cy + 1.2)], y[2])
    _tail(cv, 2.2, cy, f, y[1], h=1.8, l=2.0)
    cv = finish(cv)
    for yy in range(1, 9):
        if cv.get(8, yy)[3]:
            cv.set(8, yy, BLACK)
    cv.set(9, cy - 1, (250, 250, 240))
    cv.set(9, cy, EYE)
    cv.set(3, cy - 1, BLACK); cv.set(3, cy, BLACK)
    return cv


def moorish_idol(f):
    """Moorish idol: a white-yellow-black banded triangle with a long trailing dorsal streamer."""
    w = ramp("idol_w", "#f2eee0", dark=1, light=1)
    yl = (248, 210, 50)
    cv = Canvas(13, 13)
    cy = 7
    cv.ellipse(6.5, cy, 3.6, 3.4, w[1])
    cv.poly([(8.6, cy - 0.4), (11.5, cy + 0.6), (8.6, cy + 1.6)], yl)
    sway = (-1, 1)[f] * 0.6
    cv.line(6, cy - 3, round(2 + sway), 0, w[1])
    cv.line(5, cy - 3, round(1 + sway), 1, w[0])
    _tail(cv, 3, cy, f, BLACK, h=1.6, l=2.0)
    cv = finish(cv)
    for x in (5, 6):
        for yy in range(2, 12):
            if cv.get(x, yy)[3] and cv.get(x, yy)[:3] != (0, 0, 0):
                cv.set(x, yy, BLACK)
    for yy in range(4, 11):
        if cv.get(3, yy)[3]:
            cv.set(3, yy, yl)
    cv.set(9, cy - 1, EYE)
    return cv


def sardine(f):
    """Sardine: slim, blue-green back, flashing silver flanks with a row of dark spots."""
    s = ramp("sardine", "#c4d0dc", dark=2, light=2)
    back = (58, 104, 140)
    cv = Canvas(12, 5)
    cv.ellipse(6.5, 2.4, 4.6, 1.5, s[3])
    _tail(cv, 2.2, 2, f, s[1], h=1.6, l=2.0, fork=True)
    cv = finish(cv)
    for x in range(3, 11):
        cv.set(x, 1, back)
    for x in (5, 7):
        cv.set(x, 2, s[0])
    cv.set(10, 2, EYE)
    return cv


def senorita(f):
    """Senorita: a slender cigar-shaped yellow-orange wrasse with a black spot at the tail base."""
    y = ramp("senorita", "#f0a030", dark=2, light=2)
    cv = Canvas(13, 5)
    cv.ellipse(7, 2.3, 5.2, 1.4, y[2])
    cv.line(4, 3, 10, 3, y[4])
    _tail(cv, 2.0, 2, f, y[1], h=1.4, l=1.8)
    cv = finish(cv)
    cv.set(2, 2, BLACK); cv.set(3, 2, BLACK)
    cv.set(11, 2, EYE)
    return cv


def capelin(f):
    """Capelin: small slender smelt, olive-green back, silver sides, a pale belly."""
    s = ramp("capelin", "#b8c8c4", dark=2, light=2)
    back = (90, 120, 92)
    cv = Canvas(11, 4)
    cv.ellipse(6, 2, 4.2, 1.2, s[3])
    _tail(cv, 2.0, 2, f, s[1], h=1.4, l=1.8, fork=True)
    cv = finish(cv)
    for x in range(3, 10):
        cv.set(x, 1, back)
    cv.set(9, 1, EYE)
    return cv


def herring(f):
    """Atlantic herring: deeper than a capelin, steel-blue back, bright silver flank."""
    s = ramp("herring", "#c8d4e0", dark=2, light=2)
    back = (60, 88, 128)
    cv = Canvas(13, 6)
    cv.ellipse(7, 3, 5.0, 1.9, s[3])
    cv.ellipse(7.5, 4, 3.6, 0.8, s[4])
    _tail(cv, 2.4, 3, f, s[1], h=2.0, l=2.4, fork=True)
    cv = finish(cv)
    for x in range(3, 12):
        cv.set(x, 1, back)
    cv.set(11, 2, EYE)
    return cv


# ------------------------------------------------------------------ bigger swimmers (6-frame swims)
def sheephead(f):
    """California sheephead (male): black head and tail, a broad pink-red middle, a white chin,
    a bulging forehead and buck teeth. 6-frame swim."""
    pk = ramp("sheep_r", "#e05050", dark=2, light=2)
    bk = ramp("sheep_k", "#2a2630", dark=1, light=2)
    cv = Canvas(26, 13)
    cy = 7
    ph = f / SWIM * math.tau
    cv.ellipse(12, cy, 9, 4.2, pk[2])
    cv.ellipse(20, cy - 0.5, 4.5, 4.0, bk[2])                         # black head
    cv.ellipse(20.5, cy - 3, 3, 1.8, bk[3])                           # bulging forehead
    cv.ellipse(20.5, cy + 2.8, 3.0, 1.2, WHITE)                       # white chin
    cv.poly([(5, cy - 2), (12, cy - 5.6), (18, cy - 3.6)], pk[1])     # long dorsal
    cv.poly([(7, cy + 3), (11, cy + 5.4), (14, cy + 3.4)], pk[1])
    tl = 3.2 + 1.2 * abs(math.cos(ph))
    cv.ellipse(5, cy, 3, 2.8, bk[2])                                   # black rear
    cv.poly([(3, cy), (3 - tl, cy - 3.4), (3 - tl * 0.6, cy), (3 - tl, cy + 3.4)], bk[1])
    pf = 1.2 * math.sin(ph + 1)
    cv.poly([(16, cy + 1), (13, cy + 2.6 + pf), (14, cy + 3.4 + pf), (17, cy + 2)], pk[3])
    bend(cv, ph, 1.2, 16, k=0.3)
    cv = finish(cv)
    eye(cv, 21, cy - 1)
    cv.set(24, cy + 1, WHITE); cv.set(25, cy + 1, WHITE)              # buck teeth
    return cv


PARROT = {
    # body, scale edges, face marks, fins
    "stoplight": ("#3aa868", "#e85a8a", "#f4d040", "#e0a03a"),
    "queen": ("#2c8ccc", "#3ad0b0", "#ff9a4a", "#7ad0f0"),
}


def parrotfish(f, kind):
    """Parrotfish: chunky, blunt-headed, a fused beak, big scales edged in a second colour,
    coloured face marks. Stoplight = green, pink edging, a yellow gill spot; queen = blue-green,
    aqua scales, orange face stripes. 6-frame swim."""
    bc, ec, mc, fc = PARROT[kind]
    b = ramp(f"parrot_{kind}", bc, dark=2, light=2)
    e = ramp(f"parrot_{kind}_e", ec, dark=1, light=1)
    m = ramp(f"parrot_{kind}_m", mc, dark=1, light=1)
    fn = ramp(f"parrot_{kind}_f", fc, dark=1, light=1)
    cv = Canvas(26, 14)
    cy = 7
    ph = f / SWIM * math.tau
    cv.ellipse(12, cy, 9.5, 4.8, b[2])
    cv.ellipse(19.5, cy - 0.5, 3.6, 4.0, b[2])                        # blunt head
    cv.poly([(5, cy - 3), (12, cy - 6.2), (18, cy - 4)], fn[1])       # dorsal
    cv.poly([(8, cy + 4), (12, cy + 6.2), (15, cy + 4)], fn[1])
    tl = 3.4 + 1.4 * abs(math.cos(ph))
    cv.poly([(3.5, cy), (3.5 - tl, cy - 3.6), (3.5 - tl * 0.7, cy), (3.5 - tl, cy + 3.6)], fn[1])
    pf = 1.2 * math.sin(ph + 1)
    cv.poly([(16, cy + 1), (13, cy + 2.8 + pf), (14, cy + 3.6 + pf), (17, cy + 2)], fn[2])
    bend(cv, ph, 1.1, 16, k=0.28)
    cv = finish(cv)
    for x in range(6, 18, 3):                                          # scale edging
        for yy in range(cy - 3, cy + 4, 2):
            if cv.get(x, yy)[3] and cv.get(x, yy)[:3] != (0, 0, 0):
                cv.set(x, yy, e[1])
    if kind == "stoplight":
        cv.ellipse(17, cy - 3, 1.2, 1.0, m[1])                         # the yellow "stoplight" spot
    else:
        cv.line(19, cy + 1, 22, cy - 1, m[1])                          # orange face stripes
        cv.line(18, cy + 3, 22, cy + 1, m[1])
    cv.set(23, cy, (236, 236, 220)); cv.set(23, cy + 1, (200, 200, 190))   # the beak
    eye(cv, 21, cy - 2)
    return cv


def goatfish(f):
    """Yellow goatfish: a slim pale body with a yellow stripe and tail, two chin barbels that
    work the sand. 6-frame swim."""
    w = ramp("goat", "#e8dcc8", dark=2, light=2)
    yl = ramp("goat_y", "#f2c83a", dark=1, light=1)
    cv = Canvas(22, 9)
    cy = 4
    ph = f / SWIM * math.tau
    cv.ellipse(10.5, cy, 8, 2.6, w[2])
    cv.poly([(16, cy - 1.6), (20, cy + 0.4), (16, cy + 2.4)], w[2])
    cv.poly([(7, cy - 2), (9, cy - 4.2), (11, cy - 2)], w[1])
    tl = 3 + abs(math.cos(ph))
    cv.poly([(3, cy), (3 - tl, cy - 3), (3 - tl * 0.5, cy), (3 - tl, cy + 3)], yl[1])
    bend(cv, ph, 0.9, 14, k=0.3)
    cv = finish(cv)
    for x in range(4, 17):
        cv.set(x, cy, yl[1])
    wig = round(math.sin(ph * 2))
    cv.line(18, cy + 2, 20, cy + 4 + wig, yl[2])                       # barbels
    cv.line(17, cy + 2, 19, cy + 4 - wig, yl[0])
    eye(cv, 17, cy - 1)
    return cv


def opaleye(f):
    """Opaleye: an olive-green oval with two pale spots on the back and bright blue-green eyes."""
    g = ramp("opal", "#4a6a40", dark=2, light=2)
    cv = Canvas(20, 11)
    cy = 5
    ph = f / SWIM * math.tau
    cv.ellipse(10, cy, 7, 3.6, g[2])
    cv.poly([(5, cy - 2), (10, cy - 4.8), (14, cy - 3)], g[1])
    cv.poly([(7, cy + 3), (10, cy + 4.8), (12, cy + 3)], g[1])
    tl = 2.8 + abs(math.cos(ph))
    cv.poly([(3.4, cy), (3.4 - tl, cy - 2.8), (3.4 - tl * 0.6, cy), (3.4 - tl, cy + 2.8)], g[1])
    bend(cv, ph, 0.9, 13, k=0.3)
    cv = finish(cv)
    cv.set(8, cy - 2, (230, 236, 210)); cv.set(11, cy - 2, (230, 236, 210))
    cv.set(15, cy - 1, (90, 230, 200)); cv.set(16, cy - 1, EYE)
    return cv


def snailfish(f):
    """Snailfish: a soft, tadpole-shaped pale-pink fish, big head, the body tapering into one long
    fin skirt that ripples. 6-frame swim."""
    p = ramp("snail_f", "#e8b0b8", dark=2, light=2)
    cv = Canvas(18, 9)
    cy = 4
    ph = f / SWIM * math.tau
    cv.ellipse(13, cy, 3.8, 3.2, p[2])
    cv.poly([(13, cy - 3), (1, cy - 0.6), (1, cy + 0.8), (13, cy + 3)], p[2])
    for i in range(10):                                                # rippling fin skirt
        x = 3 + i
        a = 0.9 * math.sin(ph - i * 0.7)
        cv.set(x, round(cy - 2.0 + i * 0.12 + a), p[1])
        cv.set(x, round(cy + 2.0 - i * 0.12 - a), p[1])
    bend(cv, ph, 0.8, 11, k=0.35)
    cv = finish(cv)
    cv.set(15, cy - 1, EYE)
    cv.set(14, cy + 2, p[4])
    return cv


EAGLE_SWIM = 8


def eagle_ray(f):
    """Small orange eagle ray, seen side-on from a little above: a rust-orange disc with white
    spots, a projecting duck-bill snout, wings beating slowly (far wing behind, near wing in
    front, tips lagging), a long thin whip tail."""
    b = ramp("eagle", "#d8702a", dark=2, light=2)
    bel = ramp("eagle_b", "#f4e8dc", dark=2, light=1)
    cv = Canvas(64, 34)
    cx, cy = 30, 17
    ph = f / EAGLE_SWIM * math.tau
    beat = math.sin(ph)
    lag = math.sin(ph - 0.9)
    tw = round(math.sin(ph + 1.5) * 1.5)
    cv.line(cx - 12, cy + 1, cx - 29, cy + 2 + tw, b[1])                                # whip tail
    span = 13
    far_tip = (cx - 3 + beat * 3, cy - 3 - span * (0.55 + 0.45 * lag))
    far_mid = (cx + 2 + beat * 1.5, cy - 3 - span * (0.35 + 0.35 * beat))
    cv.poly([(cx + 10, cy - 2), far_mid, far_tip, (cx - 12, cy)], b[1])
    cv.ellipse(cx, cy, 13, 4.2, b[2])
    cv.ellipse(cx + 2, cy + 1.6, 10, 2.0, bel[1])
    near_tip = (cx - 3 - beat * 3, cy + 4 + span * (0.55 - 0.45 * lag))
    near_mid = (cx + 2 - beat * 1.5, cy + 4 + span * (0.35 - 0.35 * beat))
    cv.poly([(cx + 11, cy + 1), near_mid, near_tip, (cx - 12, cy + 2)], b[3])
    cv.line(cx + 9, cy + 2, round(near_mid[0]), round(near_mid[1]), b[4])
    cv.ellipse(cx + 13, cy - 0.5, 3.4, 3.0, b[2])                                        # domed head
    cv.poly([(cx + 15, cy - 1), (cx + 21, cy + 0.4), (cx + 21, cy + 1.6), (cx + 15, cy + 2)], b[2])   # duck-bill snout
    cv = finish(cv)
    for (x, y) in ((-6, -2), (-2, 0), (2, -2), (6, -1), (-4, 2), (4, 1), (0, -3), (8, -3)):
        if cv.get(cx + x, cy + y)[3]:
            cv.set(cx + x, cy + y, WHITE)
    for k in (0.3, 0.6):                                                                 # spots on the near wing
        x = round(cx + 3 + (near_tip[0] - cx - 3) * k)
        y = round(cy + 4 + (near_tip[1] - cy - 4) * k)
        if cv.get(x, y)[3]:
            cv.set(x, y, WHITE)
    eye(cv, cx + 14, cy - 2)
    return cv


CUTTLE_SWIM = 6


def cuttlefish(f):
    """Cuttlefish (big, pale): a broad oval mantle, chalky white with a pearly blush and faint
    grey-mauve zebra stripes, a full rippling fin skirt round both edges, a heavy head with a
    big W-pupil eye, eight arms bunched forward and curling; the stripes pass along like a
    flickering colour wave as it swims."""
    b = ramp("cuttle", "#d8d2cc", dark=3, light=2)
    st = ramp("cuttle_s", "#9a8a96", dark=1, light=1)
    pale = ramp("cuttle_p", "#f4eee8", dark=1, light=1)
    cv = Canvas(40, 18)
    cy = 9
    ph = f / CUTTLE_SWIM * math.tau
    for x in range(3, 28):                                             # fin skirt: a solid band, a wave running back
        u = (x - 15) / 12.5
        if abs(u) >= 1:
            continue
        e = 5.0 * math.sqrt(1 - u * u)
        a = math.sin(ph - x * 0.55) * 0.8
        fw = 1.6 * math.sqrt(1 - u * u) + 0.4
        for y in range(round(cy - e - fw + a), round(cy + e + fw - a) + 1):
            cv.set(x, y, pale[0])
    cv.ellipse(15, cy, 12.5, 5.0, b[3])                                 # mantle
    cv.ellipse(15, cy + 2.4, 11, 2.0, b[2])                             # shaded underside
    cv.ellipse(28, cy + 0.3, 4.4, 3.8, b[3])                            # head
    for t in range(9):                                                 # arms: a tapering bunch, tips curling
        x = 31 + t
        half = 2.6 * (1 - t / 10)
        curl = 0.9 * math.sin(ph + t * 0.5) * t / 8
        mid = round(cy + 0.5 + curl)
        for y in range(round(cy + 0.5 - half + curl), round(cy + 0.5 + half + curl) + 1):
            if t >= 4 and (y == mid or (t >= 7 and abs(y - mid) == 2)):
                continue                                               # the bunch splits into separate arm tips
            cv.set(x, y, b[2] if (y + t) % 3 == 0 else b[3])
    cv = finish(cv)
    for x in range(6, 26, 3):                                          # thin slanted stripes, a passing colour wave
        k = 0.5 + 0.5 * math.sin(ph * 2 - x * 0.5)
        if k < 0.25:
            continue
        for yy in range(cy - 4, cy):
            xx = x + (yy - cy + 4) // 2
            if cv.get(xx, yy)[3]:
                cv.set(xx, yy, st[1] if k > 0.65 else st[2])
    for x in range(6, 25, 4):                                          # pearly shimmer
        cv.set(x, cy + 1, pale[2])
    cv.set(27, cy - 2, (236, 220, 150)); cv.set(28, cy - 2, (236, 220, 150)); cv.set(29, cy - 2, (236, 220, 150))
    cv.set(27, cy - 1, EYE); cv.set(28, cy - 2, EYE); cv.set(29, cy - 1, EYE)   # gold eye, W pupil
    return cv


def lingcod(f):
    """Lingcod: big, long and heavy-headed, mottled brown-green with copper blotches, a huge
    mouth of teeth. Frame 0 = resting on the rock, frame 1 = gills flare, mouth cracks."""
    b = ramp("ling", "#6a6a44", dark=3, light=2)
    m = ramp("ling_m", "#b07a3a", dark=1, light=1)
    cv = Canvas(46, 15)
    cy = 8
    cv.ellipse(22, cy, 17, 4.6, b[3])
    cv.ellipse(23, cy + 2.6, 14, 1.6, b[4])                            # paler belly
    cv.ellipse(37, cy - 0.5, 6, 4.4, b[3])                             # big head
    gape = f == 1
    cv.poly([(39, cy), (45, cy + (0.4 if gape else 1)), (45, cy + 2), (39, cy + 3.4)], b[2])
    cv.poly([(8, cy - 3), (20, cy - 6.4), (32, cy - 4)], b[2])          # long spiny dorsal
    cv.poly([(10, cy + 3), (20, cy + 6), (28, cy + 3.4)], b[2])
    cv.poly([(5, cy), (0, cy - 4), (1.6, cy), (0, cy + 4)], b[2])        # tail
    cv.poly([(31, cy + 2), (27, cy + 5.4), (30, cy + 6), (33, cy + 3)], m[0])   # pectoral
    cv = finish(cv)
    import random
    rnd = random.Random(31)
    for _ in range(34):                                                 # mottling
        x, y = rnd.randrange(5, 41), rnd.randrange(cy - 4, cy + 3)
        if cv.get(x, y)[3] and cv.get(x, y)[:3] != (0, 0, 0):
            cv.set(x, y, m[rnd.randrange(3)] if rnd.random() < 0.5 else b[1])
    cv.line(39, cy + 2, 44, cy + 2 - (1 if gape else 0), BLACK)       # mouth line
    for x in (40, 42, 44):
        cv.set(x, cy + 1 + (0 if not gape else -1), WHITE)              # teeth
    if gape:
        cv.line(34, cy - 2, 34, cy + 3, b[0])                          # gill flare
    eye(cv, 38, cy - 2)
    return cv


# ------------------------------------------------------------------ batch 2
def blue_green_damsel(f):
    """Blue-green damselfish: a deep little body, glowing apple-green on top fading to sky blue."""
    g = ramp("bgdamsel", "#5ae0b0", dark=2, light=2)
    bl = ramp("bgdamsel_b", "#5ab4f0", dark=1, light=1)
    cv = Canvas(10, 7)
    cy = 3
    cv.ellipse(5, cy + 0.4, 3.4, 2.5, bl[1])
    cv.ellipse(5, cy - 0.4, 3.2, 1.7, g[2])
    cv.poly([(3, cy - 1.8), (5, cy - 3.2), (7, cy - 1.8)], g[3])
    _tail(cv, 1.8, cy, f, g[1], h=2.0, l=1.8, fork=True)
    cv = finish(cv)
    cv.set(8, cy - 1, EYE)
    return cv


def golden_herodant(f):
    """Golden herodant: a sleek, high-backed school fish of polished gold with a white-gold belly
    flash and a deep forked tail."""
    g = ramp("herodant", "#f0b828", dark=2, light=3)
    cv = Canvas(14, 7)
    cy = 3
    cv.ellipse(7.5, cy, 5.2, 2.4, g[2])
    cv.ellipse(8, cy + 1.4, 4, 0.9, g[5])
    cv.poly([(5, cy - 2), (7.5, cy - 3.6), (9.5, cy - 2)], g[1])
    _tail(cv, 2.6, cy, f, g[1], h=2.6, l=2.6, fork=True)
    cv = finish(cv)
    cv.line(4, cy, 11, cy - 1, g[4])
    cv.set(12, cy - 1, EYE)
    return cv


def anchovy(f):
    """Anchovy: tiny and slender, a translucent green-grey back over a bright silver side stripe."""
    s = ramp("anchovy", "#a8b8b0", dark=2, light=2)
    cv = Canvas(10, 4)
    cv.ellipse(5.5, 1.8, 4.0, 1.1, s[2])
    _tail(cv, 1.8, 2, f, s[1], h=1.3, l=1.6, fork=True)
    cv = finish(cv)
    for x in range(3, 9):
        cv.set(x, 2, s[4])
    cv.set(8, 1, EYE)
    return cv


def striped_croaker(f):
    """Striped croaker: bold horizontal stripes - orange back, a black band, a yellow band, a black
    band, an orange belly - and a black-edged yellow tail."""
    cv = Canvas(14, 8)
    cy = 4
    o = ramp("croaker_o", "#f07a1a", dark=2, light=2)
    cv.ellipse(7.5, cy, 5.4, 2.8, o[2])
    cv.poly([(5, cy - 2.4), (8, cy - 4), (10, cy - 2.4)], (24, 22, 26))
    _tail(cv, 2.4, cy, f, (246, 206, 40), h=2.4, l=2.4)
    cv = finish(cv)
    bands = {cy - 1: (24, 22, 26), cy: (250, 214, 40), cy + 1: (24, 22, 26)}
    for y, c in bands.items():
        for x in range(3, 13):
            p = cv.get(x, y)
            if p[3] and sum(p[:3]) > 120:
                cv.set(x, y, c)
    cv.set(11, cy - 1, (240, 240, 236)); cv.set(12, cy - 1, EYE)
    return cv


def hatchetfish(f):
    """Hatchetfish: a flat, silver-white fish shaped like a hatchet blade - a straight back, a deep
    sharp keel of a belly reaching forward under the head, a thin tail stalk with a little forked
    tail, huge upturned eyes, a dark dorsal stripe and a row of pale blue light organs along the keel."""
    s = ramp("hatchet", "#d6e0ea", dark=3, light=2)
    cv = Canvas(20, 18)
    cy = 6
    # blade: straight back from tail stalk to head, keel dropping deep under the front half
    cv.poly([(5, cy - 0.6), (14, cy - 3.6), (17.6, cy - 2.6), (18.4, cy), (17, cy + 2.4), (14, cy + 7.6),
             (11, cy + 9.4), (9, cy + 7), (6.6, cy + 2.6), (5, cy + 1.2)], s[3])
    cv.poly([(8.6, cy + 3), (15, cy + 1.6), (13.4, cy + 7), (11, cy + 8.6)], s[4])     # bright keel
    cv.poly([(6, cy - 0.2), (14, cy - 3.2), (16, cy - 2.4), (14, cy - 1.4), (6.6, cy + 0.8)], s[1])   # dark back
    cv.poly([(9, cy - 2), (11, cy - 4.4), (12.6, cy - 2.6)], s[2])                     # little dorsal fin
    cv.poly([(12, cy + 2), (9.4, cy + 4 + (f % 2)), (10.4, cy + 4.8 + (f % 2)), (12.6, cy + 3)], s[2])   # pectoral
    for k in range(3):                                                                 # silver scale bands
        cv.line(9 + k * 2, cy + 1, 8 + k * 2, cy + 5, s[3])
    _tail(cv, 5.2, cy + 0.3, f, s[2], h=2.6, l=3.6, fork=True)
    cv = finish(cv)
    for x, y in ((9, cy + 7), (10, cy + 8), (11, cy + 8), (12, cy + 7), (13, cy + 6), (14, cy + 4), (15, cy + 3)):
        if cv.get(x, y)[3]:
            cv.set(x, y, (150, 214, 255))                                              # light organs
    for x, y in ((15, cy - 1), (16, cy - 1), (15, cy), (16, cy)):                     # huge eye
        cv.set(x, y, (24, 28, 38))
    cv.set(16, cy - 2, (250, 252, 255)); cv.set(15, cy - 2, (190, 204, 216))
    return cv


def peppered_bream(f):
    """Peppered bream: a deep silver-grey bream peppered all over with fine dark specks, a dusky
    edge to its fins. 6-frame swim."""
    s = ramp("pbream", "#b0b8bc", dark=2, light=2)
    cv = Canvas(20, 12)
    cy = 6
    ph = f / SWIM * math.tau
    cv.ellipse(10, cy, 7, 4.2, s[2])
    cv.poly([(5, cy - 3), (10, cy - 5.6), (14, cy - 3.4)], s[1])
    cv.poly([(7, cy + 3.4), (10, cy + 5.4), (12, cy + 3.6)], s[1])
    tl = 2.8 + abs(math.cos(ph))
    cv.poly([(3.4, cy), (3.4 - tl, cy - 3), (3.4 - tl * 0.6, cy), (3.4 - tl, cy + 3)], s[1])
    bend(cv, ph, 0.9, 13, k=0.3)
    cv = finish(cv)
    import random
    rnd = random.Random(7)
    for _ in range(26):
        x, y = rnd.randrange(4, 17), rnd.randrange(cy - 3, cy + 4)
        if cv.get(x, y)[3] and sum(cv.get(x, y)[:3]) > 200:
            cv.set(x, y, s[0])
    eye(cv, 15, cy - 1)
    return cv


def humpback_perch(f):
    """White humpback perch: a pale, almost white perch with a high humped back behind the head,
    pearly sheen and faint grey bars. 6-frame swim."""
    w = ramp("hperch", "#e8ecec", dark=3, light=1)
    cv = Canvas(20, 13)
    cy = 8
    ph = f / SWIM * math.tau
    cv.ellipse(10, cy, 7, 3.6, w[3])
    cv.ellipse(11, cy - 2.6, 4.6, 3.0, w[3])                           # the hump
    cv.poly([(6, cy - 3), (10, cy - 6.6), (14, cy - 4.4)], w[2])
    cv.poly([(7, cy + 3), (10, cy + 5), (12, cy + 3)], w[2])
    tl = 2.8 + abs(math.cos(ph))
    cv.poly([(3.4, cy), (3.4 - tl, cy - 3), (3.4 - tl * 0.6, cy), (3.4 - tl, cy + 3)], w[2])
    bend(cv, ph, 0.9, 13, k=0.3)
    cv = finish(cv)
    for x in (8, 12):
        for y in range(cy - 2, cy + 2):
            if cv.get(x, y)[3] and sum(cv.get(x, y)[:3]) > 500:
                cv.set(x, y, w[2])
    eye(cv, 16, cy - 1)
    return cv


MANTIS_FRAMES = 4      # 0-1 walk, 2 wind-up (club cocked back), 3 strike (club shot forward)


def mantis_shrimp(f):
    """Peacock mantis shrimp, side-on and big: a tall, rounded, segmented body (each plate shaded
    and rimmed) that tapers back to a fan tail of blue paddles edged red; a leopard-spotted green
    carapace, orange antennal flaps, two banded stalked eyes, red walking legs, feathery orange
    swimmerets and a heavy orange club with a pale smasher. Frame 2 cocks the club up and back,
    frame 3 punches it out forward with a flash."""
    g = ramp("mantis_g", "#36b05a", dark=3, light=3)
    tq = ramp("mantis_t", "#2ac8b0", dark=2, light=2)
    r = ramp("mantis_r", "#e83a34", dark=2, light=2)
    o = ramp("mantis_o", "#f89028", dark=2, light=2)
    bl = ramp("mantis_b", "#2a6ae8", dark=2, light=3)
    cv = Canvas(50, 24)
    fy = 22                                                      # floor line
    lift = f % 2 if f < 2 else 0
    # swimmerets + walking legs first (behind the body)
    for i in range(5):
        x = 12 + i * 4
        cv.line(x, fy - 7, x - 2, fy - 3, o[2])
        cv.set(x - 3, fy - 3, o[3])
    for i in range(3):
        x = 32 + i * 3
        up = (i + lift) % 2 if f < 2 else 0
        cv.line(x, fy - 7, x - 1, fy - 3 - up, r[1])
        cv.line(x - 1, fy - 3 - up, x, fy - up, r[2])
    # tail fan
    cv.poly([(8, fy - 11), (1, fy - 17), (0, fy - 13), (3, fy - 9), (8, fy - 8)], bl[3])
    cv.poly([(8, fy - 9), (0, fy - 6), (2, fy - 10)], bl[2])
    cv.poly([(9, fy - 10), (4, fy - 12), (5, fy - 9)], tq[2])                    # telson
    # abdomen: six plates, growing taller toward the head, arched
    for i in range(6):
        t = i / 5
        x = 10 + i * 3.6
        ry = 3.0 + 2.2 * t
        y = fy - 10 - math.sin(t * math.pi) * 1.5 - t * 0.6
        cv.ellipse(x, y, 2.6, ry, g[3])
        cv.ellipse(x - 0.4, y - ry * 0.45, 1.8, ry * 0.4, g[4])                 # lit top
        cv.line(round(x + 2), round(y - ry + 1), round(x + 2), round(y + ry - 1), g[1])   # plate seam
    # carapace + head
    cv.ellipse(36, fy - 11, 6.2, 5.0, g[3])
    cv.ellipse(35, fy - 13.5, 4.6, 2.0, g[5])
    cv.ellipse(42, fy - 12, 3.0, 3.0, tq[3])                                   # head
    cv.poly([(43, fy - 14), (49, fy - 17), (47, fy - 13)], o[3])                # antennal flap
    cv.poly([(43, fy - 13), (48, fy - 12), (46, fy - 11)], o[2])
    # club (raptorial appendage)
    if f == 2:
        cv.line(41, fy - 9, 39, fy - 14, r[2]); cv.line(42, fy - 9, 40, fy - 14, r[2])
        cv.ellipse(38.5, fy - 16, 2.2, 1.8, o[3])
        club = (37, fy - 17)
    elif f == 3:
        cv.line(42, fy - 9, 47, fy - 9, r[2]); cv.line(42, fy - 8, 47, fy - 8, r[2])
        cv.ellipse(48, fy - 8.5, 1.8, 2.2, o[3])
        club = (49, fy - 9)
    else:
        cv.line(42, fy - 9, 45, fy - 6, r[2]); cv.line(43, fy - 9, 46, fy - 6, r[2])
        cv.ellipse(46, fy - 5, 2.0, 1.6, o[3])
        club = (47, fy - 6)
    cv = finish(cv)
    rnd = __import__("random").Random(5)
    for _ in range(16):                                         # leopard spots on the carapace + plates
        x, y = rnd.randrange(12, 41), rnd.randrange(fy - 15, fy - 7)
        p = cv.get(x, y)
        if p[3] and p[1] > p[0] + 30:
            cv.set(x, y, bl[4] if rnd.random() < 0.5 else (250, 220, 90))
    for i in range(6):                                          # red rims under the plates
        x = round(10 + i * 3.6)
        for y in range(fy - 6, fy - 3):
            if cv.get(x, y)[3] and cv.get(x, y + 1)[3] == 0:
                cv.set(x, y, r[3]); break
    for i in range(7):                                          # dark seams between the plates + carapace edge
        x = round(12 + i * 3.6) if i < 6 else 31
        col = [cv.get(x, y) for y in range(cv.h)]
        ys = [y for y, p in enumerate(col) if p[3]]
        if ys:
            top = ys[0]
            for y in range(top + 1, top + 7):
                if cv.get(x, y)[3] and cv.get(x, y)[1] > 90:
                    cv.set(x, y, g[1])
    for x in range(10, 40):                                      # pale turquoise belly band
        for y in range(cv.h - 1, 0, -1):
            p = cv.get(x, y)
            if p[3] and p[1] > p[0] + 40 and p[1] > 100:
                cv.set(x, y - 1, tq[4])
                break
    cv.set(club[0], club[1], (250, 240, 210))                   # the smasher
    for (ex, ey) in ((43, fy - 17), (45, fy - 18)):             # stalked, banded eyes
        cv.line(ex - 1, ey + 3, ex, ey + 1, tq[1])
        cv.set(ex, ey, (240, 90, 200)); cv.set(ex + 1, ey, (90, 230, 140)); cv.set(ex, ey - 1, (250, 240, 140))
        cv.set(ex + 1, ey - 1, (60, 40, 80))
    cv.set(1, fy - 15, (250, 220, 90)); cv.set(2, fy - 14, r[3])  # tail fan eye-spots
    if f == 3:
        for (x, y) in ((49, fy - 12), (47, fy - 12), (49, fy - 5)):
            cv.set(x, y, (255, 255, 230))
    return cv


# ------------------------------------------------------------------ species table
R = dict(biome="rocky")
SCHOOL = dict(ai="school", disposition="friendly", hp=5)
SPECIES = {
    # rocky reef
    "cardinal_tetra": (cardinal_tetra, 2, dict(R, **SCHOOL, school={"count": [6, 10], "speed": 18, "jitter": 0.8, "span": [70, 36]},
                       desc="Cardinal tetra: tight little schools of neon-striped red fish flickering round the rocks of the Rocky Reef.")),
    "sergeant_major": (sergeant_major, 2, dict(R, **SCHOOL, school={"count": [4, 7], "speed": 16, "jitter": 0.9, "span": [80, 40]},
                       desc="Sergeant major: yellow-backed damsels with five black bars, in loose groups over the rocks.")),
    "yellowtail_jack": (yellowtail_jack, 2, dict(R, **SCHOOL, school={"count": [5, 9], "speed": 34, "jitter": 0.4, "span": [200, 70]},
                        desc="Yellowtail jack: fast silver schools with a yellow stripe and tail, streaming through the open water above the Rocky Reef.")),
    "sheephead": (sheephead, SWIM, dict(R, ai="", disposition="hostile", hp=22, damage=14, speed=70, aggro_range=120,
                  attack_range=10, attack_cooldown=0.8, swim_frames=SWIM, fps=8, body=[9, 4], tilt=0.4,
                  desc="Sheephead wrasse: a black-headed, pink-bodied wrasse with buck teeth. Very fast and quick to "
                       "come for you, biting again and again, but it doesn't take much to bring one down.")),
    "parrotfish_stoplight": ((lambda f: parrotfish(f, "stoplight")), SWIM, dict(R, ai="", disposition="friendly", hp=30,
                             speed=22, swim_frames=SWIM, fps=5, body=[10, 5], tilt=0.3, pack=[1, 2], group="parrotfish",
                             desc="Stoplight parrotfish: a chunky green parrotfish with pink-edged scales and a yellow "
                                  "spot by its gills, grazing the rocks alone or in pairs. Harmless.")),
    "parrotfish_queen": ((lambda f: parrotfish(f, "queen")), SWIM, dict(R, ai="", disposition="friendly", hp=30,
                         speed=22, swim_frames=SWIM, fps=5, body=[10, 5], tilt=0.3, pack=[1, 2], group="parrotfish",
                         desc="Queen parrotfish: blue-green with aqua scales and orange stripes across its face, "
                              "grazing the rocks alone or in pairs. Harmless.")),
    "goatfish": (goatfish, SWIM, dict(R, ai="", disposition="friendly", hp=16, speed=20, swim_frames=SWIM, fps=5,
                 body=[8, 3], tilt=0.25, pack=[2, 3],
                 desc="Yellow goatfish: pale with a yellow stripe and tail, working the sand in small groups with the "
                      "two barbels under its chin. Harmless.")),
    "eagle_ray": (eagle_ray, EAGLE_SWIM, dict(R, ai="cruise", disposition="friendly", hp=50, speed=16, band="open",
                  swim_frames=EAGLE_SWIM, fps=3, body=[13, 5],
                  desc="Orange eagle ray: a small rust-orange eagle ray dotted with white spots, with a duck-bill snout "
                       "and a long whip of a tail, gliding slowly over the Rocky Reef. Harmless.")),
    "cuttlefish": (cuttlefish, CUTTLE_SWIM, dict(R, ai="hover", disposition="friendly", hp=20, speed=10, roam=[40, 18],
                   swim_frames=CUTTLE_SWIM, fps=6, body=[16, 6],
                   desc="Cuttlefish: a big pale cuttlefish that hangs over the rocks with its fin skirt rippling, faint stripes "
                        "flickering over its chalky-white back, then "
                        "drifts off to a new spot. Hit it and it darts away. Harmless.")),
    "lingcod": (lingcod, 2, dict(R, ai="ambush", disposition="passive", hp=90, speed=40, contact_damage=16,
                lunge=36, lunge_damage=32, lunge_speed=170, lunge_cd=2.6, ground=True, body=[18, 5],
                desc="Lingcod: a big, heavy-headed ambusher mottled like the rock it lies on. It sits perfectly still "
                     "on the Rocky Reef until you come within about 4 blocks, then lunges off the rock at you (32). "
                     "Touching it hurts too.")),
    # beginner reef
    "anthias": (anthias, 2, dict(biome="reef", **SCHOOL, school={"count": [5, 9], "speed": 20, "jitter": 1.2, "span": [90, 44]},
                desc="Lyretail anthias: hot pink-orange reef fish with long lyre tails, dancing in busy schools just above the coral.")),
    "butterflyfish": (butterflyfish, 2, dict(biome="reef", **SCHOOL, school={"count": [2, 3], "speed": 12, "jitter": 0.7, "span": [50, 30]},
                      desc="Butterflyfish: tall yellow discs with a black eye band and a false eyespot, poking about the reef in pairs and threes.")),
    "moorish_idol": (moorish_idol, 2, dict(biome="reef", **SCHOOL, school={"count": [2, 4], "speed": 14, "jitter": 0.5, "span": [70, 40]},
                     desc="Moorish idol: white, yellow and black banded fish trailing a long streamer from the dorsal fin, in small groups.")),
    # kelp forest
    "sardine": (sardine, 2, dict(biome="kelp", **SCHOOL, school={"count": [9, 14], "speed": 30, "jitter": 0.5, "span": [220, 80]},
                desc="Sardine: big flashing silver schools sweeping through the open water of the Kelp Forest.")),
    "senorita": (senorita, 2, dict(biome="kelp", **SCHOOL, school={"count": [3, 6], "speed": 22, "jitter": 1.4, "span": [80, 50]},
                 desc="Senorita: slender cigar-shaped yellow wrasse with a black tail spot, picking round the kelp in small groups.")),
    "opaleye": (opaleye, SWIM, dict(biome="kelp", ai="", disposition="friendly", hp=18, speed=24, swim_frames=SWIM, fps=6,
                body=[7, 4], tilt=0.3, pack=[2, 4],
                desc="Opaleye: olive-green with two pale spots on its back and bright blue-green eyes, nibbling the "
                     "kelp in small groups. Harmless.")),
    # arctic waters
    "capelin": (capelin, 2, dict(biome="arctic", **SCHOOL, school={"count": [10, 16], "speed": 24, "jitter": 0.6, "span": [200, 70]},
                desc="Capelin: small silver-green smelt in big shimmering schools under the Arctic ice.")),
    "herring": (herring, 2, dict(biome="arctic", **SCHOOL, school={"count": [7, 12], "speed": 28, "jitter": 0.4, "span": [220, 80]},
                desc="Atlantic herring: steel-blue and silver, schooling through the open Arctic water.")),
    "snailfish": (snailfish, SWIM, dict(biome="arctic", ai="", disposition="friendly", hp=12, speed=12, swim_frames=SWIM,
                  fps=5, body=[6, 3], tilt=0.2,
                  desc="Snailfish: a soft, pale-pink, tadpole-shaped fish rippling slowly along near the Arctic seafloor. Harmless.")),
    # batch 2
    "blue_green_damselfish": (blue_green_damsel, 2, dict(biome="reef", **SCHOOL, school={"count": [5, 9], "speed": 18, "jitter": 1.0, "span": [80, 40]},
                              desc="Blue-green damselfish: small green-and-sky-blue damsels in busy schools over the reef and in its caves.")),
    "golden_herodant": (golden_herodant, 2, dict(biome="reef", **SCHOOL, school={"count": [4, 7], "speed": 26, "jitter": 0.6, "span": [140, 60]},
                        desc="Golden herodant: a rare school of sleek, polished-gold fish flashing through the Beginner Reef.")),
    "anchovy": (anchovy, 2, dict(biome="arctic", **SCHOOL, school={"count": [12, 18], "speed": 26, "jitter": 0.6, "span": [200, 70]},
                desc="Anchovy: tiny silver-striped fish in dense schools, out in the Arctic water and down in its caves.")),
    "striped_croaker": (striped_croaker, 2, dict(biome="any", **SCHOOL, school={"count": [4, 7], "speed": 18, "jitter": 0.7, "span": [100, 46]},
                        desc="Striped croaker: bold orange, black and yellow stripes running nose to tail, schooling in every biome.")),
    "hatchetfish": (hatchetfish, 2, dict(biome="wrecks", **SCHOOL, school={"count": [14, 22], "speed": 16, "jitter": 0.9, "span": [170, 72]},
                    desc="Hatchetfish: flat, silver-white fish shaped like hatchet blades, with huge upturned "
                         "eyes, gathering in big shimmering schools over the wrecks and in the caves below. Harmless.")),
    "peppered_bream": (peppered_bream, SWIM, dict(biome="reef", ai="", disposition="friendly", hp=18, speed=18,
                       swim_frames=SWIM, fps=5, body=[7, 4], tilt=0.3,
                       desc="Peppered bream: a deep silver bream speckled all over with dark pepper spots, swimming "
                            "alone through the reef caves. Harmless.")),
    "humpback_perch": (humpback_perch, SWIM, dict(biome="reef", ai="", disposition="friendly", hp=18, speed=18,
                       swim_frames=SWIM, fps=5, body=[7, 4], tilt=0.3,
                       desc="White humpback perch: a pale, pearly perch with a high hump behind its head, drifting "
                            "alone through the reef caves. Harmless.")),
    "mantis_shrimp": (mantis_shrimp, MANTIS_FRAMES, dict(biome="any", ai="crawler", temper="mantis", side_view=True,
                      disposition="hostile", hp=80, speed=6, notice=80, strike_range=22, strike_damage=40,
                      wind_up=0.35, attack_cooldown=1.8, wind_frame=2, strike_frame=3, body=[18, 6],
                      desc="Mantis shrimp: a rare, huge and dazzling crustacean - green, red, orange and blue - "
                           "creeping slowly over the floors of every underground. It can't swim and walks very "
                           "slowly, but get close and it cocks its club and strikes with savage force (40). "
                           "Keep your distance.")),
}


def build():
    out, entries = {}, []
    for name, (fn, n, extra) in SPECIES.items():
        cv = sheet([fn(i) for i in range(n)])
        out[name] = cv
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=n,
                            behaviour=extra["ai"] or "wander", **({"drops": []} | extra)))
    write_manifest("assets/creatures/surface_fish.json", tag(entries))
    items = list(out.values())
    W = sum(c.w + 3 for c in items) + 4
    LH = max(c.h for c in items) + 2
    lin = Canvas(W, LH)
    x = 2
    for c in items:
        lin.paste(c, x, LH - 1 - c.h)
        x += c.w + 3
    out["surface_fish_lineup"] = lin
    big = [out[n] for n in ("sheephead", "parrotfish_stoplight", "parrotfish_queen", "eagle_ray", "cuttlefish", "lingcod",
                            "goatfish", "opaleye", "snailfish")]
    bf = Canvas(max(c.w for c in big) + 4, sum(c.h + 3 for c in big) + 2)
    y = 2
    for c in big:
        bf.paste(c, 2, y)
        y += c.h + 3
    out["surface_fish_frames"] = bf
    return out
