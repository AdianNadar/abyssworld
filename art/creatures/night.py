"""Night creatures (8 PM - 6 AM) -> game/assets/creatures/<name>.png + night.json.
Sheets face right; frames side by side.

Every surface at night (spawns.txt [night]):
  bat_ray           (creature.gd ai cruise, passive + contact)  a big grey-black ray with glowing white
                    eyes, flapping high in the water; stings if you swim into it, hunts you if hit.
  midnight_snapper  (creature.gd, hostile + relentless)  inky blue-black snapper with pale spots and a
                    glowing amber eye; chases and keeps biting.
  frilled_shark     (frilled_shark.gd: predator.gd hunter)  really rare. A long eel-like shark: only the
                    head (frilled gills, trident teeth) is a sprite, the body is drawn in game.
  moon_jelly        (jellyfish.gd, pack 3-4)  2 x 2 tile milky bell with four pink rings; stings on touch.
  highhat           (predator.gd shoal)  black-and-white striped, tall-finned; schools of 2-3.
Biome nights:
  flashlight_fish, glassy_sweeper, soldierfish   Beginner Reef night schools (fish_school.gd, `when` night)
  sculpin           Kelp Forest: big-headed, mottled, hostile, solo.
  leafy_seadragon   Kelp Forest: super rare, hides in the kelp; 30% Dragon Kelp. + leafy_seadragon_ride
                    (the mount sheet for Dragon Kelp).
  lemon_shark       Kelp Forest: a yellowish, slightly smaller bull shark (predator.gd hunter).
  woolly_sculpin    Arctic: the sculpin's shaggy cold-water cousin.
  icefish           Arctic: pale, see-through, duck-billed; hostile; drops 2-3 antifreeze.
  urchin_glow       Rocky Reef: a glowing urchin, 5-10 biog.   (glowing sea stars: art/creatures/starfish.py)
  port_jackson      Rocky Reef: a horn shark with a dark harness pattern; bites if you come close.
  scorpionfish      Rocky Reef: black scorpionfish (they replace the lionfish at night).
  hammerhead        The Wrecks: rare, stronger than a bull shark.
  cookie_cutter     The Wrecks: a small cigar shark that latches on (Sucked: -20% damage for 10 s).
The true sunfish of noon is in art/creatures/sunfish.py.
"""
import math
import random

from art.creatures import sharks
from pixelkit import Canvas, ramp, hd
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag
from art.creatures import fauna
from art.creatures.fauna import bend, finish, sheet, eye, SWIM
from art.creatures.arctic import body_fill

HD_GRAIN = 0.035
EXPORT = {}
REVIEW = ["night_lineup", "night_big"]
WHITE = (238, 240, 236)
TOOTH = (240, 236, 222)
MAW = (70, 22, 30)

SHARK_SWIM, SHARK_BITE = 6, 2


# ---------------------------------------------------------------- small school fish
def school_fish(f, L, H, body, fin, extra=None):
    """A small 2-frame school fish facing right (like fish.py's). extra(cv, cx, cy) adds markings."""
    cv = Canvas(L + 6, H + 4)
    cy = 1 + H / 2
    cx = 3 + L / 2
    cv.ellipse(cx, cy, L / 2 - 0.3, H / 2 - 0.3, body[2])
    cv.ellipse(cx + 0.5, cy + H * 0.22, L / 2 - 1.2, H / 4, body[3])
    t = 1 if f else -1
    cv.poly([(3.2, cy), (0.2, cy - 2 + t * 0.5), (0.2, cy + 2 + t * 0.5)], fin[2])
    cv.set(round(cx), 0, fin[2])
    cv.set(round(cx) - 1, 0, fin[2])
    if extra:
        extra(cv, cx, cy)
    hd.soft_light(cv)
    hd.scales(cv, body)
    return cv


def flashlight_fish(f):
    """Flashlight fish: inky black with a big bright light organ under the eye (it blinks it in
    game by the glow pulse), a pale lateral line and blue fin edges."""
    b = ramp("flash_b", "#1c2030", dark=2, light=2)
    fn = ramp("flash_f", "#2a3e66", dark=2, light=2)
    lite = (190, 250, 255)

    def marks(cv, cx, cy):
        for x in range(round(cx) - 3, round(cx) + 3):
            cv.set(x, round(cy), b[3])
    cv = school_fish(f, 9, 5, b, fn, marks)
    cx = 3 + 4.5
    cv = fauna.finish(cv, light=False)
    cv.set(round(cx + 2), 2, (30, 30, 40))                    # eye
    cv.set(round(cx + 2), 3, lite, 1.0)                       # the light organ
    cv.set(round(cx + 3), 3, lite, 1.0)
    cv.set(round(cx + 3), 4, (120, 220, 240), 0.7)
    return cv


def glassy_sweeper(f):
    """Glassy sweeper: a deep, coppery-gold little fish with a silvery glassy sheen and a big eye."""
    b = ramp("sweep_b", "#c88a4a", dark=2, light=2, hue_shift=0.02)
    fn = ramp("sweep_f", "#e0a060", dark=2, light=2)

    def marks(cv, cx, cy):
        for y in range(1, 6):
            cv.set(round(cx) - 2, y, b[4])                    # glassy sheen band
    cv = school_fish(f, 8, 6, b, fn, marks)
    cv = fauna.finish(cv, light=False)
    cv.set(9, 3, (20, 20, 30)); cv.set(9, 2, WHITE)
    return cv


def soldierfish(f):
    """Soldierfish: bright red, white-edged fins, huge dark night eyes."""
    b = ramp("soldier_b", "#d0302a", dark=2, light=2)
    fn = ramp("soldier_f", "#e85040", dark=2, light=2)

    def marks(cv, cx, cy):
        cv.set(round(cx) - 1, 0, (240, 230, 230))
        cv.set(round(cx), 0, (240, 230, 230))
    cv = school_fish(f, 10, 5, b, fn, marks)
    cv = fauna.finish(cv, light=False)
    cx = 3 + 5
    cv.set(round(cx + 2), 3, (16, 14, 20)); cv.set(round(cx + 3), 3, (16, 14, 20))
    cv.set(round(cx + 2), 2, (16, 14, 20)); cv.set(round(cx + 3), 2, (70, 60, 70))
    return cv


# ---------------------------------------------------------------- sculpins
def sculpin(f, woolly=False):
    """Sculpin: a big flat head with cheek spines, huge fan pectorals, a tapering mottled body.
    woolly=True: the Arctic's woolly sculpin - olive-grey with pale blotches and shaggy tufts
    (cirri) all over its head."""
    if woolly:
        b = ramp("wsculpin", "#6e7458", dark=3, light=2)
        spot = ramp("wsculpin_s", "#c8c8a8", dark=1, light=1)
        fn = ramp("wsculpin_f", "#5a6048", dark=2, light=2)
        W, H, L = 20, 12, 15
    else:
        b = ramp("sculpin", "#8a4a32", dark=3, light=2, hue_shift=0.02)
        spot = ramp("sculpin_s", "#d89a5a", dark=1, light=1)
        fn = ramp("sculpin_f", "#a8583a", dark=2, light=2)
        W, H, L = 22, 12, 17
    cv = Canvas(W, H)
    cy = 7
    x0 = 2
    for x in range(x0, x0 + L):                               # body: wide head, thin tail
        t = (x - x0) / L
        r = 1.0 + 3.6 * t ** 0.7 if t < 0.8 else 4.6 - (t - 0.8) * 9
        cv.line(x, round(cy - r * 0.9), x, round(cy + r * 0.6), b[2])
        cv.set(x, round(cy + r * 0.6), b[3])
    t = 1 if f else -1
    cv.poly([(x0 + 1, cy), (0, cy - 3 + t), (0, cy + 2 + t)], fn[2])          # tail
    cv.poly([(x0 + 5, cy - 2), (x0 + 7, cy - 5), (x0 + 10, cy - 3)], fn[1])  # spiny first dorsal
    for x in (x0 + 6, x0 + 8):
        cv.set(x, cy - 5, fn[3])
    fx = x0 + L - 7
    cv.poly([(fx, cy), (fx - 4, cy + 4 + t * 0.5), (fx + 1, cy + 4), (fx + 3, cy + 1)], fn[2])   # fan pectoral
    cv.line(fx - 1, cy + 1, fx - 3, cy + 3, fn[3])
    rnd = random.Random(7 if woolly else 3)
    for _ in range(9):                                        # mottling
        x = rnd.randint(x0 + 2, x0 + L - 3)
        y = rnd.randint(cy - 3, cy + 1)
        if cv.get(x, y)[3]:
            cv.set(x, y, spot[1] if rnd.random() < 0.6 else b[0])
    hx = x0 + L - 1
    cv.set(hx - 3, cy - 4, b[1]); cv.set(hx - 4, cy - 5, b[3])               # cheek spine
    if woolly:
        for (dx, dy) in ((-2, -5), (-4, -5), (-1, -4), (-6, -4), (0, -2), (-3, 2)):   # shaggy cirri
            cv.set(hx + dx, cy + dy, spot[1])
            cv.set(hx + dx, cy + dy - 1, spot[0])
    hd.soft_light(cv)
    cv = finish(cv, light=False)
    cv.set(hx - 2, cy - 2, (240, 200, 90) if not woolly else (200, 230, 200))  # eye
    cv.set(hx - 1, cy - 2, (20, 18, 16))
    cv.line(hx - 2, cy + 1, hx, cy + 1, b[0])                                   # wide mouth
    return cv


# ---------------------------------------------------------------- icefish
def icefish(f):
    """Icefish: a pale, see-through white-blue fish (no red blood) with a long flat duck-bill
    snout, big silver eyes, a dark first dorsal and a long second one."""
    b = ramp("icefish", "#c8dce6", dark=2, light=2)
    fn = ramp("icefish_f", "#8aa8b8", dark=2, light=2)
    cv = Canvas(24, 10)
    cy = 5
    body_fill(cv, 3, 19, cy, lambda t: 0.8 + 2.6 * math.sin(min(1.0, t * 1.2) * math.pi * 0.85), b[3], b[2], b[4])
    cv.poly([(18, cy - 1), (23, cy), (23, cy + 1), (18, cy + 2)], b[2])        # the flat duck bill
    cv.line(19, cy + 1, 22, cy + 1, b[0])
    t = 1 if f else -1
    cv.poly([(4, cy), (0, cy - 3 + t), (0, cy + 3 + t)], fn[2])
    cv.poly([(12, cy - 2), (13, cy - 5), (15, cy - 2)], (40, 46, 60))           # dark first dorsal
    cv.line(5, cy - 2, 11, cy - 3, fn[2])                                       # long second dorsal
    cv.line(6, cy + 3, 12, cy + 3, fn[2])
    for x in range(6, 16, 2):                                                   # see-through: spine shows
        cv.set(x, cy, fn[1])
    hd.soft_light(cv)
    cv = finish(cv, light=False)
    cv.set(16, cy - 1, (200, 220, 235)); cv.set(17, cy - 1, (30, 40, 56))      # big silvery eye
    return cv


# ---------------------------------------------------------------- leafy seadragon
SEADRAGON_FRAMES = 4
RIDE_FRAMES = 6


def seadragon(f, n=SEADRAGON_FRAMES, k=1.0):
    """Leafy seadragon facing right: a thin armoured body with a long tube snout, covered in
    leaf-like appendages (yellow-green with ochre bands) that sway with the frames; a little
    transparent fin flutters on its back. k scales it (the ride sheet is k=1.7)."""
    body = ramp("sdrag_b", "#b8a040", dark=2, light=2, hue_shift=0.03)
    leaf = ramp("sdrag_l", "#8aa63a", dark=2, light=2, hue_shift=0.03)
    band = ramp("sdrag_band", "#c8743a", dark=1, light=1)
    W, H = int(38 * k) + 2, int(30 * k) + 2
    cv = Canvas(W, H)
    ph = f / n * math.tau

    def P(x, y):
        return (x * k + 1, y * k + 1)

    spine = []                                               # S-curved body: tail (left, curled) to head
    for i in range(23):
        t = i / 22
        x = 4 + t * 24
        y = 17 + math.sin(t * math.pi * 1.4 + 0.4) * 3.0 - t * 3 + (1 - t) ** 3 * 4 * math.sin(ph) * 0.4
        spine.append((x, y))
    for (x, y), i in zip(spine, range(23)):                  # leaves first (behind the body)
        if i % 3 == 1 and 0 < i < 21:
            sw = math.sin(ph + i * 0.8) * 1.6
            for sgn in (-1, 1):
                L = (7.5 if sgn < 0 else 8.5) * (0.55 + 0.45 * math.sin(i / 22 * math.pi))
                tip = (x - 1.5 + sw, y + sgn * L)
                mid = (x - 0.5 + sw * 0.5, y + sgn * L * 0.5)
                cv.poly([P(x - 1.2, y), P(mid[0] - 2.6, mid[1]), P(*tip), P(mid[0] + 2.4, mid[1]), P(x + 1.5, y)],
                        leaf[2] if sgn < 0 else leaf[1])     # a broad leaf
                cv.poly([P(tip[0] - 1.5, tip[1] - sgn * 1.2), P(tip[0] - 3.6, tip[1] - sgn * 0.2), P(tip[0], tip[1])],
                        leaf[3])                             # a lobe off each leaf
                cv.line(round(P(x, y)[0]), round(P(x, y)[1]), round(P(*tip)[0]), round(P(*tip)[1]), leaf[0])   # the leaf's rib
                tx, ty = P(*tip)
                cv.set(round(tx), round(ty), leaf[4])
    for i in range(len(spine) - 1):                          # the body
        (x0, y0), (x1, y1) = spine[i], spine[i + 1]
        r = 0.8 + 2.0 * math.sin(min(1.0, i / 18) * math.pi * 0.8)
        cx0, cy0 = P(x0, y0)
        cv.ellipse(cx0, cy0, max(0.7, r * k), max(0.7, r * k), body[2] if i % 3 else band[1])
    hx, hy = spine[-1]
    cv.ellipse(*P(hx + 1, hy - 0.5), 2.4 * k, 2.0 * k, body[2])            # head
    cv.poly([P(hx + 2, hy - 1), P(hx + 9, hy - 0.5), P(hx + 9, hy + 0.6), P(hx + 2, hy + 1)], body[2])   # tube snout
    for (dx, dy) in ((-1, -3), (1, -3.5)):                    # head leaves
        sw = math.sin(ph + dx) * 0.8
        cv.poly([P(hx + dx, hy - 1.5), P(hx + dx - 1 + sw, hy + dy - 3), P(hx + dx + 1.5, hy - 1.5)], leaf[2])
    fx, fy = spine[12]
    fl = math.sin(ph * 2) * 1.0                               # the little dorsal fin flutters
    cv.poly([P(fx - 2, fy - 2), P(fx, fy - 4 - fl), P(fx + 2, fy - 2)], (200, 220, 190, 150))
    hd.soft_light(cv)
    cv = finish(cv, light=False)
    ex, ey = P(hx + 1.2, hy - 1.2)
    cv.set(round(ex), round(ey), (30, 26, 20))
    cv.set(round(ex) + 1, round(ey), (220, 200, 120))
    return cv


# ---------------------------------------------------------------- sharks
def shark(f, W, H, x0, x1, radius, top, side, bel, dorsal, dorsal2, tail, pect, head=None, marks=None,
          gill_x=None, amp=3.2):
    """A side-view shark facing right (after wrecks.bull_shark): spindle body, crescent tail, first and
    second dorsal, pectoral + pelvic fins, gill slits, a swim wave; frames >= SHARK_SWIM bite.
    head(cv, cy, bite) / marks(cv, cy) add the species' own touches."""
    cv = Canvas(W, H)
    cy = H // 2
    bite = f >= SHARK_SWIM
    ph = (f if not bite else 1) / SHARK_SWIM * math.tau
    body_fill(cv, x0, x1, cy, radius, top[2], side[2], bel[2], hump=0.1)
    sw = math.cos(ph)
    tl = tail + 4 * abs(sw)
    cv.poly([(x0 + 3, cy - 1), (x0 - tl * 0.6, cy - tail - 2 * abs(sw)), (x0 - tl * 0.25, cy - 4), (x0 - 1, cy + 1),
             (x0 - tl * 0.45, cy + tail * 0.7 + abs(sw)), (x0 + 3, cy + 3)], side[1])
    dx, dh, dw = dorsal
    cv.poly([(dx, cy - radius(0.55) * 0.95), (dx + dw * 0.55, cy - radius(0.55) - dh), (dx + dw, cy - radius(0.55) * 0.95)], top[1])
    if dorsal2:
        ex, eh, ew = dorsal2
        cv.poly([(ex, cy - radius(0.2) * 0.9), (ex + ew * 0.5, cy - radius(0.2) - eh), (ex + ew, cy - radius(0.2) * 0.9)], top[1])
    pf = 2.0 * math.sin(ph + 1.0)
    px, pl = pect
    cv.poly([(px, cy + 4), (px - pl, cy + 4 + pl + pf), (px - pl * 0.5, cy + 4 + pl + pf), (px + 5, cy + 5)], side[1])
    cv.poly([(x0 + (x1 - x0) * 0.25, cy + 3), (x0 + (x1 - x0) * 0.2, cy + 7 + pf * 0.4), (x0 + (x1 - x0) * 0.3, cy + 4)], side[1])
    if marks:
        marks(cv, cy)
    gx = gill_x if gill_x is not None else int(x1 - (x1 - x0) * 0.22)
    for i in range(5):
        cv.line(gx + i * 2, cy - 3, gx - 1 + i * 2, cy + 2, top[0])
    bend(cv, ph, amp, int(x1 - (x1 - x0) * 0.2), k=0.075, power=1.3)
    if head:
        head(cv, cy, bite, f)
    return finish(cv)


def lemon_shark(f):
    """Lemon shark: a bull shark's build, a little smaller, sandy yellow-brown above and pale
    lemon below, a short broad snout, and a second dorsal almost as big as the first."""
    top = ramp("lemon_top", "#a8904a", dark=2, light=2)
    side = ramp("lemon_side", "#c8b05e", dark=2, light=2)
    bel = ramp("lemon_belly", "#eee2a8", dark=1, light=1)

    def rad(t):
        if t < 0.5:
            return 2.0 + 6.8 * (t / 0.5) ** 0.75
        return 8.8 * math.sqrt(max(0.0, 1 - ((t - 0.5) / 0.5) ** 2.4))

    def head(cv, cy, bite, f):
        if bite:
            gape = 4 if f == SHARK_SWIM else 6
            cv.poly([(64, cy + 3), (78, cy + 1), (77, cy + 3 + gape), (66, cy + 5 + gape * 0.6)], MAW)
            for x in range(66, 77, 2):
                cv.set(x, cy + 3, TOOTH)
                cv.set(x + 1, cy + 2 + gape, TOOTH)
        else:
            cv.line(65, cy + 4, 76, cy + 3, (90, 60, 30))
        cv.set(70, cy - 3, (230, 200, 80)); cv.set(71, cy - 3, (20, 20, 20))   # the lemon-yellow eye
    return shark(f, 82, 30, 12, 76, rad, top, side, bel, (42, 13, 11), (24, 8, 8), 9, (58, 9), head)


def hammerhead(f):
    """Great hammerhead: long and powerful, bronze-grey above, white below, a towering sickle
    first dorsal, and the hammer: the broad flat head blade seen side-on as a tall crescent at
    the snout, an eye at its tip."""
    top = ramp("hh_top", "#6c7480", dark=2, light=2)
    side = ramp("hh_side", "#8e96a0", dark=2, light=2, hue_shift=0.01)
    bel = ramp("hh_belly", "#e2e2dc", dark=1, light=1)

    def rad(t):
        if t < 0.55:
            return 2.0 + 7.4 * (t / 0.55) ** 0.8
        return 9.4 * math.sqrt(max(0.0, 1 - ((t - 0.55) / 0.45) ** 2.0)) + (1.5 if t > 0.93 else 0)

    def head(cv, cy, bite, f):
        hx = 96
        cv.poly([(hx - 5, cy - 3), (hx - 1, cy - 11), (hx + 2, cy - 11), (hx + 2, cy + 9), (hx - 1, cy + 9), (hx - 5, cy + 3)],
                top[2])                                           # the hammer blade
        cv.line(hx + 2, cy - 10, hx + 2, cy + 8, side[3])
        cv.line(hx - 1, cy + 9, hx + 1, cy + 9, bel[1])
        cv.set(hx, cy - 10, (20, 20, 26)); cv.set(hx + 1, cy - 10, (80, 80, 90))   # eye on the blade's tip
        if bite:
            gape = 4 if f == SHARK_SWIM else 6
            cv.poly([(82, cy + 4), (93, cy + 3), (92, cy + 4 + gape), (84, cy + 5 + gape * 0.6)], MAW)
            for x in range(84, 92, 2):
                cv.set(x, cy + 4, TOOTH)
                cv.set(x + 1, cy + 3 + gape, TOOTH)
    return shark(f, 104, 38, 16, 94, rad, top, side, bel, (50, 22, 12), (26, 8, 7), 13, (74, 10), head, amp=3.8)


def port_jackson(f):
    """Port Jackson shark (a horn shark): stout, cream-grey with a dark 'harness' of bands
    over the back and through the eye, a blunt piglike head with a high brow ridge, two
    spined dorsal fins; it noses along the bottom."""
    top = ramp("pj_top", "#8a8070", dark=2, light=2)
    side = ramp("pj_side", "#b4a890", dark=2, light=2)
    bel = ramp("pj_belly", "#e4dccb", dark=1, light=1)
    dark = (52, 40, 34)

    def rad(t):
        if t < 0.6:
            return 1.6 + 5.4 * (t / 0.6) ** 0.8
        return 7.0 * math.sqrt(max(0.0, 1 - ((t - 0.6) / 0.4) ** 3.0)) + (1.0 if t > 0.88 else 0)

    def marks(cv, cy):
        for (x, w) in ((44, 3), (30, 3), (20, 2)):                # the harness bands
            for y in range(cy - 7, cy + 3):
                for xx in range(x - (y - cy) // 3, x - (y - cy) // 3 + w):
                    if cv.get(xx, y)[3]:
                        cv.set(xx, y, dark)
        for (dx, dy) in ((0, 0), (1, 0), (2, 1)):
            cv.set(52 + dx, cy - 2 + dy, dark)                    # the dark stripe through the eye

    def head(cv, cy, bite, f):
        cv.line(51, cy - 6, 55, cy - 5, top[3])                   # brow ridge
        cv.set(53, cy - 3, (230, 220, 200)); cv.set(54, cy - 3, (20, 20, 20))
        cv.set(40, cy - 11, (230, 220, 200)); cv.set(26, cy - 8, (230, 220, 200))   # dorsal spines
        if bite:
            gape = 2 if f == SHARK_SWIM else 4
            cv.poly([(55, cy + 3), (59, cy + 2), (59, cy + 3 + gape), (56, cy + 4 + gape)], MAW)
            cv.set(57, cy + 3, TOOTH)
    return shark(f, 62, 26, 8, 58, rad, top, side, bel, (36, 8, 8), (23, 6, 6), 6, (46, 8), head, marks, gill_x=46, amp=2.4)


# ---------------------------------------------------------------- scorpionfish
SCORP_SWIM = 4


def scorpionfish(f):
    """Black scorpionfish: deep-bodied, charcoal-black with mottled grey, a huge spiny head,
    ragged venomous dorsal spines, fringed fins and a mean red eye."""
    b = ramp("scorp", "#2a2628", dark=2, light=3)
    fn = ramp("scorp_f", "#3a3236", dark=2, light=2)
    cv = Canvas(28, 18)
    cy = 10
    ph = f / SCORP_SWIM * math.tau
    body_fill(cv, 5, 24, cy, lambda t: 1.6 + 4.6 * math.sin(min(1.0, t * 1.15) * math.pi * 0.8), b[2], b[3], b[4])
    t = math.sin(ph)
    cv.poly([(6, cy), (1, cy - 4 + t), (1, cy + 4 + t), (5, cy + 2)], fn[2])           # ragged tail
    for i, x in enumerate(range(9, 22, 2)):                                           # the venomous spines
        h = 6 + (i % 3) + (2 if i == 3 else 0)
        cv.line(x, cy - 4, x - 1, round(cy - 4 - h * 0.7), fn[3])
        cv.set(x - 1, round(cy - 4 - h * 0.7), b[5])
    cv.poly([(9, cy - 4), (21, cy - 5), (22, cy - 3), (9, cy - 3)], fn[1])            # web between them
    cv.poly([(19, cy + 2), (14, cy + 7 + t * 0.6), (18, cy + 8), (21, cy + 3)], fn[2])   # fringed pectoral
    rnd = random.Random(11)
    for _ in range(16):
        x, y = rnd.randint(7, 23), rnd.randint(cy - 4, cy + 3)
        if cv.get(x, y)[3]:
            cv.set(x, y, b[4] if rnd.random() < 0.5 else b[1])
    for (x, y) in ((22, cy - 4), (24, cy - 3), (23, cy + 2)):                         # head spines / cirri
        cv.set(x, y - 1, b[4])
    hd.soft_light(cv)
    cv = finish(cv, light=False)
    cv.set(22, cy - 2, (220, 40, 40)); cv.set(23, cy - 2, (20, 10, 10))              # mean red eye
    cv.line(23, cy + 1, 26, cy, b[0])                                                 # big down-turned mouth
    return cv


# ---------------------------------------------------------------- cookie cutter
COOKIE_SWIM = 2


def cookie_cutter(f):
    """Cookie cutter shark: a small brown cigar of a shark with a dark collar behind the head,
    big round eyes, a sucker-lipped mouth and a belly that glows green (its photophores).
    Frame 2 = latched on: the round mouth gaping wide."""
    b = ramp("cookie", "#6a5040", dark=2, light=2)
    bel = ramp("cookie_b", "#9a8270", dark=1, light=1)
    cv = Canvas(18, 8)
    cy = 4
    body_fill(cv, 3, 15, cy, lambda t: 0.8 + 2.0 * math.sin(min(1.0, t * 1.1) * math.pi * 0.75), b[2], b[2], bel[1])
    t = 1 if f == 1 else -1
    cv.poly([(4, cy), (0, cy - 2 + t * 0.5), (1, cy), (0, cy + 2 + t * 0.5)], b[1])
    cv.line(11, cy - 2, 11, cy + 2, b[0])                                              # the dark collar
    cv.line(12, cy - 2, 12, cy + 1, b[0])
    cv.poly([(7, cy - 2), (8, cy - 3), (9, cy - 2)], b[1])
    hd.soft_light(cv)
    cv = finish(cv, light=False)
    for x in range(4, 14):                                                            # glowing green belly
        if cv.get(x, cy + 2)[3]:
            cv.set(x, cy + 2, (120, 255, 150), 0.8)
    cv.set(14, cy - 1, (200, 210, 160)); cv.set(15, cy - 1, (14, 14, 14))
    if f == 2:
        cv.ellipse(16.5, cy + 0.5, 1.6, 1.8, (110, 40, 44))
        cv.set(16, cy + 1, TOOTH); cv.set(17, cy, TOOTH)
    return cv


# ---------------------------------------------------------------- bat ray
BAT_SWIM = 6


def bat_ray(f):
    """Bat ray, seen side-on from a little above: a broad grey-black disc (far wing behind, near
    wing in front) beating slowly up and down, a raised head with two horn-like lobes and big
    eyes that glow white, and a long whip tail with a stinger near its base."""
    b = ramp("batray", "#3e3e46", dark=2, light=2)
    bel = ramp("batray_b", "#8a8a94", dark=1, light=1)
    cv = Canvas(66, 34)
    cx, cy = 34, 17
    ph = f / BAT_SWIM * math.tau
    beat = math.sin(ph)
    cv.line(cx - 12, cy + 1, 1, cy + 4 + round(math.sin(ph + 1.5) * 1.5), b[1])   # whip tail
    cv.line(cx - 12, cy + 2, 3, cy + 5 + round(math.sin(ph + 1.5) * 1.5), b[0])
    cv.poly([(cx - 14, cy + 1), (cx - 18, cy - 1), (cx - 16, cy + 2)], bel[1])      # the stinger
    span = 13
    far_tip = (cx - 4 + beat * 3, cy - 3 - span * (0.55 + 0.45 * beat))
    cv.poly([(cx + 10, cy - 2), far_tip, (cx - 13, cy)], b[1])                     # far wing (behind)
    cv.ellipse(cx, cy, 15, 4.5, b[2])                                              # the body
    cv.ellipse(cx + 2, cy + 1.5, 12, 2.2, bel[1])
    near_tip = (cx - 3 - beat * 3, cy + 4 + span * (0.55 - 0.45 * beat))
    cv.poly([(cx + 11, cy + 1), near_tip, (cx - 13, cy + 2)], b[3])                # near wing (in front)
    cv.line(round(cx + 9), cy + 2, round(near_tip[0]), round(near_tip[1]), b[4])  # its leading edge catches light
    cv.ellipse(cx + 15, cy - 1, 4.5, 3.2, b[2])                                    # raised head
    cv.poly([(cx + 18, cy - 3), (cx + 23, cy - 2), (cx + 19, cy)], b[2])          # cephalic lobes
    cv.poly([(cx + 18, cy + 1), (cx + 22, cy + 2), (cx + 18, cy + 2)], b[1])
    hd.soft_light(cv)
    cv = finish(cv, light=False)
    for (x, y) in ((cx + 16, cy - 3), (cx + 17, cy - 3), (cx + 16, cy - 2)):    # big white glowing eyes
        cv.set(x, y, (245, 250, 255), 1.0)
    cv.set(cx + 14, cy - 3, (220, 230, 240), 0.8)
    return cv


# ---------------------------------------------------------------- midnight snapper
MID_SWIM = 4


def midnight_snapper(f):
    """Midnight snapper: an inky blue-black snapper speckled with pale blue, a forked tail edged in
    white, a big jaw of teeth and a glowing amber eye."""
    b = ramp("midsnap", "#1a2040", dark=2, light=2)
    fn = ramp("midsnap_f", "#24305a", dark=2, light=2)
    cv = Canvas(22, 12)
    cy = 6
    ph = f / MID_SWIM * math.tau
    body_fill(cv, 4, 19, cy, lambda t: 1.2 + 3.4 * math.sin(min(1.0, t * 1.1) * math.pi * 0.82), b[2], b[2], b[3])
    cv.poly([(5, cy), (0, cy - 4), (2, cy), (0, cy + 4)], fn[2])
    cv.set(0, cy - 4, WHITE); cv.set(0, cy + 4, WHITE)
    cv.poly([(8, cy - 3), (11, cy - 6), (16, cy - 4)], fn[1])
    cv.poly([(9, cy + 3), (12, cy + 5), (14, cy + 3)], fn[1])
    rnd = random.Random(4)
    for _ in range(10):
        x, y = rnd.randint(6, 17), rnd.randint(cy - 3, cy + 2)
        if cv.get(x, y)[3]:
            cv.set(x, y, (150, 180, 230))
    bend(cv, ph, 1.2, 16, k=0.3)
    hd.soft_light(cv)
    cv = finish(cv, light=False)
    cv.set(17, cy - 1, (255, 190, 70), 1.0)                     # glowing amber eye
    cv.line(18, cy + 2, 21, cy + 1, (230, 230, 220))            # teeth
    return cv


# ---------------------------------------------------------------- highhat
HAT_SWIM = 4


def highhat(f):
    """High-hat: a little drum fish banded black and white along its length, with a towering
    first dorsal like a top hat. Frames 0-3 swim, 4 bite."""
    blk = (26, 24, 28)
    wht = ramp("highhat_w", "#e8e6e0", dark=2, light=1)
    cv = Canvas(18, 16)
    cy = 10
    bite = f >= HAT_SWIM
    ph = (f if not bite else 0) / HAT_SWIM * math.tau
    body_fill(cv, 3, 15, cy, lambda t: 1.0 + 2.8 * math.sin(min(1.0, t * 1.12) * math.pi * 0.8), wht[2], wht[2], wht[2])
    for y in range(cy - 4, cy + 4):                                 # black stripes along the body
        if (y - cy) % 3 == 0:
            for x in range(3, 17):
                if cv.get(x, y)[3]:
                    cv.set(x, y, blk)
    cv.poly([(4, cy), (0, cy - 3), (0, cy + 3)], blk)
    cv.poly([(9, cy - 3), (8, cy - 10 + math.sin(ph) * 0.6), (10, cy - 10), (12, cy - 3)], blk)   # the top hat
    cv.line(9, cy - 9, 10, cy - 9, wht[1])
    cv.poly([(5, cy - 2), (6, cy - 4), (8, cy - 3)], blk)
    bend(cv, ph, 0.8, 13, k=0.35)
    hd.soft_light(cv)
    cv = finish(cv, light=False)
    cv.set(14, cy - 1, (20, 18, 20)); cv.set(13, cy - 1, wht[1])
    if bite:
        cv.poly([(15, cy + 1), (18, cy), (18, cy + 2)], MAW)
    return cv


# ---------------------------------------------------------------- frilled shark
FRILL_SWIM, FRILL_BITE = 2, 2


def frilled_head(f):
    """The frilled shark's head (its long body is drawn in game, frilled_shark.gd): a flat,
    snake-like head with a wide mouth right at the front, rows of tiny trident teeth, a cold
    silver eye and six frilly gill folds rippling dark red behind it. 0-1 swim, 2-3 bite."""
    b = ramp("frill", "#5a4e44", dark=2, light=2)
    gill = ramp("frill_gill", "#8a3a3a", dark=2, light=1)
    cv = Canvas(30, 16)
    cy = 8
    bite = f >= FRILL_SWIM
    for x in range(2, 27):                                       # flat head + neck, joining the body at x=2
        t = (x - 2) / 24
        r = 3.6 - t * 0.6 if t < 0.75 else 3.2 * math.sqrt(max(0.0, 1 - ((t - 0.75) / 0.25) ** 2))
        cv.line(x, round(cy - r), x, round(cy + r * 0.9), b[2])
        cv.set(x, round(cy - r), b[1])
        cv.set(x, round(cy + r * 0.9), b[3])
    for i in range(6):                                           # the frills
        x = 4 + i * 2
        rip = math.sin(f * 1.7 + i) * 0.8
        cv.line(x, cy - 4, x - 1, round(cy + 4 + rip), gill[2] if i % 2 else gill[1])
        cv.set(x - 1, round(cy + 4 + rip), gill[3])
    if bite:
        gape = 3 if f == FRILL_SWIM else 5
        cv.poly([(19, cy), (28, cy - 1), (28, cy + gape), (20, cy + 2)], MAW)
        for x in range(20, 28, 2):
            cv.set(x, cy - 1 + (x - 20) // 8, TOOTH)
            cv.set(x + 1, cy + gape - 1, TOOTH)
    else:
        cv.line(20, cy + 1, 27, cy, (40, 28, 26))
        for x in range(22, 27, 2):
            cv.set(x, cy + 1, TOOTH)
    hd.soft_light(cv)
    cv = finish(cv, light=False)
    cv.set(22, cy - 2, (200, 210, 220)); cv.set(23, cy - 2, (20, 20, 26))
    return cv


# ---------------------------------------------------------------- moon jelly
MOON_FRAMES = 4


def moon_jelly(f):
    """Moon jelly bell (the fringe and oral arms are simulated in game by jellyfish.gd): a wide
    milky-blue translucent dome with four pink horseshoe rings showing through, contracting
    through the frames; it glows faintly."""
    c = f / (MOON_FRAMES - 1)
    cv = Canvas(18, 10)
    cx, cy = 8.5, 7
    rx = 7.6 - 1.2 * c
    ry = 5.0 + 0.8 * c
    for y in range(10):
        for x in range(18):
            dx, dy = (x - cx) / rx, (y - cy) / ry
            if dx * dx + dy * dy <= 1.0 and y <= cy + 0.5:
                edge = dx * dx + dy * dy > 0.62
                cv.set(x, y, (200, 225, 245, 230 if edge else 150), 0.45 if edge else 0.25)
    for k in range(4):                                         # the four pink rings
        gx = cx - 4.5 + k * 3 + (0.4 if k > 1 else -0.4) * c
        for (dx, dy) in ((0, 0), (1, 0), (-0.4, 1), (1.4, 1)):
            x, y = round(gx + dx), round(cy - 2.5 + dy)
            if cv.get(x, y)[3]:
                cv.set(x, y, (240, 160, 200, 240), 0.6)
    for x in range(round(cx - rx) + 1, round(cx + rx)):
        cv.set(x, round(cy), (230, 245, 255, 240), 0.6)        # the rim
    return cv


# ---------------------------------------------------------------- glowing urchin / sea star
def urchin_glow_body():
    fauna.URCHIN_COLS.setdefault("glow", ("#1a4a5a", "#3ab0c0", "#c0fff4"))
    cv = fauna.urchin_body("glow", fauna.URCHIN_SIZES["m"])
    for y in range(cv.h):
        for x in range(cv.w):
            p = cv.get(x, y)
            if p[3] and sum(p[:3]) > 300:
                cv.set(x, y, p, 0.9)
            elif p[3] and sum(p[:3]) > 140:
                cv.set(x, y, p, 0.4)
    return cv


def seastar_glow(f):
    fauna.STAR_COLS.setdefault("glow", "#2ac8b4")
    cv = fauna.seastar(f, "glow", 12.0)
    for y in range(cv.h):
        for x in range(cv.w):
            p = cv.get(x, y)
            if p[3] and sum(p[:3]) > 330:
                cv.set(x, y, p, 1.0)
            elif p[3] and sum(p[:3]) > 200:
                cv.set(x, y, p, 0.55)
    return cv


# ---------------------------------------------------------------- the table
N = dict(biome="night")
SPECIES = {
    # name: (frame fn, frames, manifest fields)
    "flashlight_fish": (flashlight_fish, 2, dict(biome="reef", ai="school", disposition="friendly", hp=5, when="night",
                school={"count": [5, 9], "speed": 22, "jitter": 1.2, "span": [120, 60]}, drops=[],
                desc="Flashlight fish: little black fish that only come out at night, each with a bright light organ "
                     "under its eye. Their schools twinkle over the Beginner Reef in the dark.")),
    "glassy_sweeper": (glassy_sweeper, 2, dict(biome="reef", ai="school", disposition="friendly", hp=5, when="night",
                school={"count": [7, 12], "speed": 16, "jitter": 0.5, "span": [110, 50]}, drops=[],
                desc="Glassy sweeper: deep-bodied coppery fish with a glassy sheen. They hide in reef caves by day and "
                     "drift out in big, tight schools at night.")),
    "soldierfish": (soldierfish, 2, dict(biome="reef", ai="school", disposition="friendly", hp=5, when="night",
                school={"count": [3, 6], "speed": 18, "jitter": 0.8, "span": [90, 50]}, drops=[],
                desc="Soldierfish: bright red night fish with huge dark eyes, cruising the reef in small groups after "
                     "dark.")),
    "sculpin": ((lambda f: sculpin(f)), 2, dict(biome="kelp", ai="", disposition="hostile", hp=40, damage=16, speed=40,
                aggro_range=80, attack_range=10, attack_cooldown=1.2, drops=[],
                desc="Sculpin: a big-headed, mottled ambush fish that comes up onto the Kelp Forest floor at night. "
                     "Alone and bad-tempered: it notices you as far off as a spikefin does and bites hard (16).")),
    "woolly_sculpin": ((lambda f: sculpin(f, True)), 2, dict(biome="arctic", ai="", disposition="hostile", hp=40,
                damage=16, speed=38, aggro_range=80, attack_range=10, attack_cooldown=1.2, drops=[],
                desc="Woolly sculpin: the sculpin's shaggy Arctic cousin, olive-grey with pale blotches and tufts all "
                     "over its head. Out on the Arctic floor at night; just as aggressive (16).")),
    "icefish": (icefish, 2, dict(biome="arctic", ai="", disposition="hostile", hp=35, damage=14, speed=44,
                aggro_range=100, attack_range=10, attack_cooldown=1.2, alpha=0.85, drops=[["antifreeze", 1.0, 2, 3]],
                desc="Icefish: a pale, see-through Arctic fish with a flat duck-bill snout - its blood has no red in it "
                     "and never freezes. Aggressive at night (it notices you from a medium distance). Drops 2-3 "
                     "antifreeze.")),
    "leafy_seadragon": ((lambda f: seadragon(f)), SEADRAGON_FRAMES, dict(biome="kelp", ai="hide",
                disposition="friendly", hp=40, speed=14, swim_frames=SEADRAGON_FRAMES, fps=3, body=[8, 5],
                drops=[["dragon_kelp", 0.3, 1, 1]], only_drops=True,
                desc="Leafy seadragon: a super rare night visitor to the Kelp Forest, its body hung with leaf-shaped "
                     "fins so it looks like a drifting piece of kelp. It hides in the kelp and slips away when you "
                     "come close. 30% chance to leave Dragon Kelp, which calls one to ride.")),
    "lemon_shark": ((lambda f: sharks.shark(f, sharks.LEMON)), sharks.SWIM + sharks.BITE, dict(biome="kelp", ai="hunter", disposition="hostile", hp=200,
                speed=26, burst=92, accel=70, turn=2.3, attack_turn=2.9, damage=30, notice=160, attack_range=11,
                attack_cooldown=0.9, give_up=400, chase_time=20.0, rest=5.0, swim_frames=sharks.SWIM,
                bite_frame=sharks.SWIM, jaws={"open": sharks.SWIM, "wide": sharks.SWIM + 1, "snap": sharks.SWIM + 2, "open_at": 42}, fps=8.0, body=[32, 7], body_off=-2, mouth=38, climb=0.6, tilt=0.6, flip_cd=0.85,
                behind=0.3, turn_keep=0.62, drops=[],
                desc="Lemon shark: a sandy-yellow shark, a little smaller than a bull shark, that hunts the Kelp Forest "
                     "at night just like one: spots you from far off, pursues, bites (30), swings round and comes again.")),
    "blacktip_reef_shark": ((lambda f: sharks.shark(f, sharks.BLACKTIP)), sharks.SWIM + sharks.BITE, dict(biome="rocky", ai="hunter",
                disposition="hostile", hp=150, speed=30, burst=104, accel=80, turn=2.6, attack_turn=3.1, damage=24, notice=150,
                attack_range=10, attack_cooldown=0.85, give_up=360, chase_time=16.0, rest=4.0, pack=[1, 2], swim_frames=sharks.SWIM,
                bite_frame=sharks.SWIM, jaws={"open": sharks.SWIM, "wide": sharks.SWIM + 1, "snap": sharks.SWIM + 2, "open_at": 36}, fps=8.5,
                body=[28, 6], body_off=-2, mouth=33, climb=0.6, tilt=0.6, flip_cd=0.8, behind=0.3, turn_keep=0.62, drops=[], when="night",
                desc="Blacktip reef shark: a small, quick sandy-grey shark with every fin dipped in black. Ones and twos "
                     "patrol the Rocky Reef after dark, hunting the reef fish, and they come for you too (24).")),
    "urchin_glow": (None, 1, None),          # built below (urchin.gd entry)
    "port_jackson": ((lambda f: sharks.shark(f, sharks.PORT_JACKSON)), sharks.SWIM + sharks.BITE, dict(biome="rocky", ai="grouper", disposition="hostile",
                hp=120, speed=12, burst=70, accel=60, turn=2.2, attack_turn=2.8, damage=20, close=44, notice=60,
                attack_range=9, attack_cooldown=1.1, give_up=220, chase_time=8.0, rest=4.0, bottom=True,
                swim_frames=sharks.SWIM, bite_frame=sharks.SWIM, jaws={"open": sharks.SWIM, "wide": sharks.SWIM + 1, "snap": sharks.SWIM + 2, "open_at": 30}, fps=6.5, body=[24, 6], body_off=-1, mouth=28,
                climb=0.6, tilt=0.5, flip_cd=0.6, behind=0.3, turn_keep=0.65, drops=[],
                desc="Port Jackson shark: a stout horn shark with a dark harness pattern and spined fins, nosing along "
                     "the Rocky Reef seabed at night. Leave it be - but come too close and it bites (20).")),
    "scorpionfish": (scorpionfish, SCORP_SWIM, dict(biome="rocky", ai="", disposition="hostile", hp=70, damage=30,
                speed=44, aggro_range=110, attack_range=14, attack_cooldown=0.8, contact_damage=26,
                swim_frames=SCORP_SWIM, fps=5, body=[9, 5], tilt=0.25, drops=[],
                desc="Black scorpionfish: at night these replace the Rocky Reef's lionfish - bigger, blacker and "
                     "meaner - and they lurk in its tunnels day and night. Spots you from far off and charges; "
                     "its spines hit even harder (30).")),
    "hammerhead": ((lambda f: sharks.shark(f, sharks.HAMMER)), sharks.SWIM + sharks.BITE, dict(biome="wrecks", ai="hunter", disposition="hostile", hp=380,
                speed=28, burst=110, accel=80, turn=2.4, attack_turn=3.0, damage=46, notice=190, attack_range=12,
                attack_cooldown=0.85, give_up=460, chase_time=26.0, rest=4.0, swim_frames=sharks.SWIM,
                bite_frame=sharks.SWIM, jaws={"open": sharks.SWIM, "wide": sharks.SWIM + 1, "snap": sharks.SWIM + 2, "open_at": 50}, fps=8.0, body=[40, 8], body_off=-2, mouth=46, climb=0.65, tilt=0.6,
                flip_cd=0.8, behind=0.3, turn_keep=0.65, drops=[],
                desc="Hammerhead: a rare night hunter over The Wrecks, longer and stronger than a bull shark, its "
                     "flat hammer of a head sweeping the water. It hunts like a bull shark, only harder (46).")),
    "cookie_cutter": (cookie_cutter, COOKIE_SWIM + 1, dict(biome="wrecks", ai="latch", disposition="hostile", hp=12,
                speed=52, aggro_range=120, attack_range=6, latch_time=10.0, latch_frame=COOKIE_SWIM, body=[5, 2],
                drops=[],
                desc="Cookie cutter shark: a small brown shark with a glowing belly, uncommon over The Wrecks at night. "
                     "It darts at you to latch on: kill it before it reaches you, or it sticks to you for 10 s "
                     "(Sucked: you deal 20% less damage), then dies and falls off.")),
    "bat_ray": (bat_ray, BAT_SWIM, dict(N, ai="cruise", disposition="passive", hp=90, speed=16, band="upper",
                contact_damage=14, damage=18, aggro_range=140, attack_range=14, attack_cooldown=1.2, swim_frames=BAT_SWIM,
                fps=3, body=[15, 5], drops=[],
                desc="Bat ray: a big grey-black ray with glowing white eyes, flapping slowly through the upper water of "
                     "every biome at night. It never comes for you, but its stinger hurts (14) if you swim into it - "
                     "and hit it, and it hunts you down (18).")),
    "midnight_snapper": (midnight_snapper, MID_SWIM, dict(N, ai="", disposition="hostile", hp=30, damage=12, speed=56,
                aggro_range=120, attack_range=10, attack_cooldown=0.7, relentless=True, swim_frames=MID_SWIM, fps=6,
                drops=[],
                desc="Midnight snapper: an inky blue-black snapper with a glowing amber eye, out in every biome at night. "
                     "Very aggressive: it chases you down and keeps on biting.")),
    "highhat": (highhat, HAT_SWIM + 1, dict(N, ai="shoal", disposition="passive", hp=14, speed=16, burst=76, accel=160,
                turn=5.0, damage=7, attack_range=7, attack_cooldown=1.1, anger_time=11.0, alert_range=110,
                swim_frames=HAT_SWIM, bite_frame=HAT_SWIM, fps=6.0, body=[5, 3], body_off=0, mouth=8, climb=1.0,
                tilt=1.0, flip_cd=0.12, behind=0.12, turn_keep=0.85, pack=[2, 3], drops=[],
                desc="High-hat: a little black-and-white striped drum fish with a towering first dorsal, schooling in "
                     "twos and threes in every biome at night. Like red snappers: hit one and they all turn on you.")),
    "frilled_shark": (None, sharks.FRILL_SWIM + sharks.BITE, dict(N, ai="frilled", disposition="hostile", hp=300, speed=22,
                burst=88, accel=70, turn=2.6, attack_turn=3.2, damage=60, notice=150, attack_range=10, attack_cooldown=1.0,
                give_up=420, chase_time=20.0, rest=5.0, swim_frames=sharks.FRILL_SWIM, bite_frame=sharks.FRILL_SWIM, fps=4.0,
                jaws={"open": sharks.FRILL_SWIM, "wide": sharks.FRILL_SWIM + 1, "snap": sharks.FRILL_SWIM + 2, "open_at": 36},
                body=[12, 4], body_off=13, mouth=26, climb=0.8, tilt=0.8, flip_cd=0.5, behind=0.3, turn_keep=0.7,
                length=96, girth=4.2, body_col="#5a4e44", back_col="#3e342e", belly_col="#8a7c6c", fin_col="#4a3e36",
                drops=[],
                desc="Frilled shark: a living fossil from the deep, really rare, up in every biome at night. Long and "
                     "eel-like, it winds through the water with frilly red gills and a mouth full of tiny trident teeth. "
                     "It hunts you down and its bite does a ton of damage (60).")),
    "moon_jelly": (moon_jelly, MOON_FRAMES, dict(N, ai="jelly", disposition="passive", hp=20, speed=4, fps=1.4,
                bell=[7, 4], root_w=6.0, contact_damage=6, tentacles=12, tentacle_len=9, oral_arms=4, sting_cd=0.9,
                tentacle_col="#d8ecff", tentacle_tip="#f4faff", arm_col="#e8b8d8", arm_hi="#fff0fa",
                light_col="#b8d8ff", pack=[3, 4], clump=True, drops=[["biog_ball", 0.5, 1, 1]], only_drops=True,
                desc="Moon jelly: a milky, softly glowing bell two blocks wide with four pink rings, drifting slowly in "
                     "clumps of 3-4 through every biome at night. Passive, but touching one stings (6). Drops nothing.")),
}


def build():
    out, entries = {}, []
    for name, (fn, n, extra) in SPECIES.items():
        if name == "urchin_glow":
            continue
        if name == "frilled_shark":
            fn = sharks.frilled_head
        cv = sheet([fn(i) for i in range(n)])
        out[name] = cv
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        e = dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=n,
                 behaviour=extra["ai"] or "chase", **extra)
        if e["biome"] == "wrecks":                         # 1 in 20 of everything in The Wrecks: a ghost pearl fragment
            e["drops"] = list(e["drops"]) + [["ghost_pearl_fragment", 0.05, 1, 1]]
        entries.append(e)
    # glowing urchin: urchin.gd, like the seabed urchins, plus its glow and 5-10 biog
    r = fauna.URCHIN_SIZES["m"]
    out["urchin_glow"] = urchin_glow_body()
    EXPORT["urchin_glow"] = "game/assets/creatures/urchin_glow.png"
    entries.append(dict(name="urchin_glow", category="creature", file="assets/creatures/urchin_glow.png", frames=1,
                        ai="urchin", behaviour="urchin", biome="rocky", disposition="friendly", hp=int(6 + fauna.URCHIN_R0["m"] * 3), speed=0,
                        radius=r, spike_len=round((r / fauna.URCHIN_K * 1.5 + 8) * fauna.URCHIN_K, 1), spikes=int((14 + r / fauna.URCHIN_K * 2.5) * 0.8), spike_col="#3ab0c0",
                        tip_col="#c0fff4", contact_damage=int(9 + fauna.URCHIN_R0["m"] * 2.2), floating=False, glow_light="#7af0e0",
                        drops=[["urchin_flesh", 1.0, 1, 1], ["urchin_spike", 1.0, 1, 1], ["biog", 1.0, 5, 10],
                               ["spiky_mace", 0.04, 1, 1]], only_drops=True,
                        desc="Glowing sea urchin: a rare-ish night urchin of the Rocky Reef, its shell and spines lit "
                             "teal. Like every urchin at night it creeps toward you. Drops 5-10 biog."))
    # Dragon Kelp's ride sheet (a bigger seadragon)
    out["leafy_seadragon_ride"] = sheet([seadragon(i, RIDE_FRAMES, 1.7) for i in range(RIDE_FRAMES)])
    EXPORT["leafy_seadragon_ride"] = "game/assets/creatures/leafy_seadragon_ride.png"
    write_manifest("assets/creatures/night.json", tag(entries))
    small = [k for k in out if out[k].h <= 20]
    big = [k for k in out if out[k].h > 20]
    for key, names in (("night_lineup", small), ("night_big", big)):
        Wd = max(out[k].w for k in names) + 4
        cv = Canvas(Wd, sum(out[k].h + 3 for k in names) + 2)
        y = 2
        for k in names:
            cv.paste(out[k], 2, y)
            y += out[k].h + 3
        out[key] = cv
    return out
