"""King Crabnaut (the Rocky Reef arena boss) and his Crab Knights -> game/assets/creatures/.

The boss is built from parts that boss_crab.gd assembles and animates (front view, like the
crabs: claws out to the sides, eyes on stalks):
  body    carapace with a spiked rim, tubercles, mouthparts and a little gold crown
          (frame 0 mouth shut, 1 mouth open)
  arm_a   merus (upper arm), arm_b carpus (forearm), arm_c propodus (wrist): pivot at the left end
  claw    the great pincer: palm + fixed finger (serrated), pivot at the wrist (left middle)
  finger  the moving finger (dactyl), hinged at its left end
  thigh / shin  leg segments, pivot at the left end; shin ends in a dark point
  eye     a big glowing eyeball (the pupil is drawn in game, looking at you)
Three colourings, equally likely each summoning: dark purple, dark brown, dark grey; the
knights he calls match him. king_crabnaut.png is the assembled boss (Fishapedia picture).
Crab knight sheet (40 x 36, 6 frames, drawn like the reef crabs): 0-1 walk, 2 jump, 3 digging out, 4-5 claw hook attack.
knight_<col>_ally.png: the same knight redrawn at 70% (ALLY_K) for the Crabulet's ally (crab_ally.gd).
"""
import math
import random

from pixelkit import Canvas, ramp, shade
from pixelkit.catalog import write_manifest
from pixelkit.rig import capsule, ik
from art.creatures.rarity import tag

EXPORT = {}
REVIEW = ["crab_boss_parts", "crab_boss_lineup"]
COLS = {"purple": "#3a2148", "brown": "#46291a", "grey": "#393b42"}
BONE = ramp("crab_bone", "#d8cab0", dark=2, light=1)
GOLD = ramp("crown_gold", "#e0b440", dark=2, light=2)
GEM = (220, 40, 60)
SCLERA = ramp("crab_eye", "#f09a28", dark=2, light=1)


def R(col):
    return ramp("kc_" + col, COLS[col], dark=2, light=3, hue_shift=0.02)


def finish(cv):
    shade.light(cv, (-1, -1), hi=1, lo=1)
    return shade.outline(cv, darken=3)


# ---------------------------------------------------------------- carapace
def body(col, mouth=False):
    b = R(col)
    cv = Canvas(66, 40)
    cx, cy = 33, 20
    rim = []                                                   # the shell outline: wide, flat-topped, spiked front rim
    for i in range(41):
        a = math.pi + math.pi * i / 40                           # top half: left -> right
        rx, ry = 30, 15
        x = cx + rx * math.cos(a)
        y = cy + 2 + ry * math.sin(a) * (0.8 + 0.2 * abs(math.cos(a)))
        rim.append((x, y))
    under = [(cx + 27, cy + 6), (cx + 20, cy + 12), (cx + 8, cy + 15), (cx - 8, cy + 15), (cx - 20, cy + 12), (cx - 27, cy + 6)]
    cv.poly(rim + under, b[3])
    for i in range(7):                                         # spikes along the front-top rim
        t = (i + 0.5) / 7
        a = math.pi + math.pi * t
        x = cx + 30 * math.cos(a)
        y = cy + 2 + 15 * math.sin(a) * (0.8 + 0.2 * abs(math.cos(a)))
        nx, ny = math.cos(a), math.sin(a)
        L = 4 if i in (0, 6) else 3
        cv.poly([(x - ny * 2 - nx, y + nx * 2 - ny), (x + ny * 2 - nx, y - nx * 2 - ny), (x + nx * L, y + ny * L)], b[4])
    for sx in (-1, 1):                                         # big side horns
        cv.poly([(cx + sx * 26, cy - 2), (cx + sx * 27, cy + 4), (cx + sx * 35, cy - 4)], b[4])
    cv.ellipse(cx, cy + 9, 22, 6, b[2])                         # the darker front face / underside band
    cv.ellipse(cx, cy - 4, 20, 7, b[4])                         # raised dome
    cv.ellipse(cx - 4, cy - 7, 10, 3, b[5])                     # gloss
    rnd = random.Random(7)
    for _ in range(26):                                        # tubercles: bumps with a lit top and dark foot
        a = rnd.uniform(math.pi * 1.05, math.pi * 1.95)
        d = rnd.uniform(0.35, 0.92)
        x = int(cx + 27 * d * math.cos(a))
        y = int(cy + 1 + 12 * d * math.sin(a))
        cv.set(x, y, b[5])
        cv.set(x, y + 1, b[1])
    for sx in (-1, 1):                                         # grooves (the regions of a crab's back)
        for k in range(8):
            cv.set(cx + sx * (6 + k), cy - 2 + k // 2, b[2])
    # mouthparts: two plated maxillipeds with a slit (open: parted, with bristles)
    gap = 3 if mouth else 0
    for sx in (-1, 1):
        x0 = cx + sx * (2 + gap // 2)
        cv.poly([(x0, cy + 6), (x0 + sx * 6, cy + 7), (x0 + sx * 5, cy + 14), (x0, cy + 15)], b[2])
        cv.line(x0 + sx * 1, cy + 8, x0 + sx * 4, cy + 8, b[3])
        cv.line(x0 + sx * 1, cy + 11, x0 + sx * 4, cy + 11, b[1])
    if mouth:
        cv.rect(cx - 1, cy + 6, cx + 1, cy + 15, (40, 8, 16))
        for y in range(cy + 7, cy + 15, 2):
            cv.set(cx - 1, y, BONE[2]); cv.set(cx + 1, y + 1, BONE[2])
    else:
        cv.line(cx, cy + 6, cx, cy + 15, b[0])
    for sx in (-1, 1):                                         # eye sockets the stalks rise from
        cv.ellipse(cx + sx * 8, cy - 10, 2.5, 1.5, b[0])
    cv = finish(cv)
    # the little crown, perched between the eyes
    crown = [(cx - 5, cy - 11), (cx + 5, cy - 11), (cx + 5, cy - 15), (cx + 3, cy - 13), (cx + 1, cy - 17),
             (cx, cy - 14), (cx - 1, cy - 17), (cx - 3, cy - 13), (cx - 5, cy - 15)]
    cv.poly(crown, GOLD[2])
    cv.line(cx - 5, cy - 11, cx + 5, cy - 11, GOLD[0])
    cv.line(cx - 4, cy - 12, cx + 4, cy - 12, GOLD[3])
    for x, y in ((cx - 5, cy - 15), (cx + 5, cy - 15), (cx - 1, cy - 17), (cx + 1, cy - 17)):
        cv.set(x, y, GOLD[4])
    cv.set(cx, cy - 12, GEM)
    cv.set(cx - 3, cy - 12, (60, 120, 220))
    cv.set(cx + 3, cy - 12, (60, 120, 220))
    return cv


# ---------------------------------------------------------------- limbs
def segment(col, w, h, r0, r1, spines=0, bands=False):
    """A limb segment lying along +x from (2, h/2): tapers r0 -> r1, with spines on top."""
    b = R(col)
    cv = Canvas(w, h)
    y = h / 2 - 0.5
    for x in range(2, w - 1):
        t = (x - 2) / (w - 3)
        r = r0 + (r1 - r0) * t
        for yy in range(int(y - r), int(y + r) + 1):
            if abs(yy - y) <= r:
                cv.set(x, yy, b[3] if yy <= y else b[2])
    for x in range(3, w - 2, 3):
        cv.set(x, int(y - 1), b[4])
    if bands:
        cv.line(w - 4, int(y - r1), w - 4, int(y + r1), b[1])
    for i in range(spines):
        x = 4 + i * (w - 8) // max(1, spines - 1) if spines > 1 else w // 2
        t = (x - 2) / (w - 3)
        r = r0 + (r1 - r0) * t
        cv.set(x, int(y - r) - 1, BONE[2])
        cv.set(x + 1, int(y - r) - 2, BONE[3])
    return finish(cv)


def shin(col):
    b = R(col)
    cv = Canvas(26, 8)
    cv.poly([(2, 1), (14, 1.5), (24, 3.5), (24, 4.5), (14, 6), (2, 6.5)], b[3])
    cv.line(3, 2, 15, 2, b[4])
    cv.line(3, 5, 14, 5, b[2])
    cv.line(19, 3, 24, 4, (30, 22, 30))                         # the dark claw-tip
    cv.set(9, 1, BONE[3]); cv.set(15, 1, BONE[3])
    return finish(cv)


def claw(col):
    """Palm + fixed finger. Wrist at (2, 11). Fingers point right; teeth face down."""
    b = R(col)
    cv = Canvas(44, 24)
    cv.ellipse(13, 11, 11, 8, b[3])                            # the swollen palm
    cv.ellipse(12, 9, 8, 4, b[4])
    cv.ellipse(10, 7, 4, 1.5, b[5])
    cv.poly([(19, 5), (32, 6), (40, 9), (42, 12), (36, 12), (26, 12), (20, 13)], b[3])   # fixed finger (upper jaw)
    cv.line(22, 7, 38, 9, b[4])
    for x in range(24, 40, 3):                                 # serrated teeth along the bite
        cv.set(x, 13, BONE[2]); cv.set(x + 1, 13, BONE[3])
    cv.line(38, 10, 42, 12, BONE[1])
    for x, y in ((6, 6), (9, 15), (15, 16), (5, 12)):           # knobbly armour
        cv.set(x, y, b[5])
    return finish(cv)


def finger(col):
    """Moving finger (lower jaw), hinged at (2, 3), teeth on top."""
    b = R(col)
    cv = Canvas(26, 10)
    cv.poly([(1, 1), (12, 2), (22, 4), (24, 6), (18, 6.5), (8, 7), (1, 6)], b[2])
    cv.line(3, 3, 18, 4, b[3])
    for x in range(6, 20, 3):
        cv.set(x, 1, BONE[2]); cv.set(x + 1, 1, BONE[3])
    cv.line(20, 5, 24, 6, BONE[1])
    return finish(cv)


def eyeball():
    """Amber glowing eye with a dark red rim and veins; the slit pupil is drawn in game."""
    cv = Canvas(11, 11)
    cv.ellipse(5, 5, 4.5, 4.5, (120, 24, 18), emit=0.4)
    cv.ellipse(5, 5, 3.6, 3.6, SCLERA[2], emit=0.85)
    cv.ellipse(4.5, 4.5, 2.2, 2.0, SCLERA[3], emit=1.0)
    for x, y in ((8, 5), (7, 8), (2, 7), (3, 2), (8, 3)):         # veins
        cv.set(x, y, (170, 30, 20), emit=0.5)
    cv = shade.outline(cv, darken=3)
    for x in range(1, 10):                                     # a heavy brow lid over the top: a glare
        cv.set(x, 1 if 2 < x < 8 else 2, (24, 12, 20))
    return cv


# ---------------------------------------------------------------- crab knight
EYE = (16, 16, 26)                 # the reef crabs' eye colour (art/creatures/fauna.py)
KNIGHT_FRAMES = 6
ALLY_K = 0.7                       # the Crabulet's knight is 30% smaller than the boss's


class _Scaled:
    """Draws on a canvas with every coordinate (and radius) multiplied by k, so the knight can be
    re-rasterised smaller instead of shrunk as a bitmap. Single pixels stay single pixels."""
    def __init__(self, cv, k):
        self.cv, self.k = cv, k

    def _p(self, v):
        return round(v * self.k)

    def set(self, x, y, c, emit=None):
        self.cv.set(self._p(x), self._p(y), c, emit=emit) if emit is not None else self.cv.set(self._p(x), self._p(y), c)

    def line(self, x0, y0, x1, y1, c):
        self.cv.line(self._p(x0), self._p(y0), self._p(x1), self._p(y1), c)

    def ellipse(self, cx, cy, rx, ry, c):
        self.cv.ellipse(cx * self.k, cy * self.k, max(0.6, rx * self.k), max(0.6, ry * self.k), c)

    def poly(self, pts, c):
        self.cv.poly([(x * self.k, y * self.k) for x, y in pts], c)


def knight(col, f, k=1.0):
    """A Crab Knight, drawn like the reef's crabs (fauna.py crab(): wide oval shell, stick legs,
    round pincers on thin arms, eyes on top) but big, armoured and standing tall on its legs:
    a spiked shell rim, a gold-tipped crest and eyes on stalks. Frames: 0-1 walk, 2 jump (legs
    tucked), 3 digging out (claws up), 4 attack wind-up (right claw cocked high and open),
    5 attack hook (right claw swung out low, snapped shut; left claw guarding)."""
    b = R(col)
    cv = _Scaled(Canvas(round(52 * k), round(36 * k)), k)
    cx, sy = 25.5, 22.0                                        # shell centre
    rx, ry = 12.0, 6.5
    jump, raised, wind, hook = f == 2, f == 3, f == 4, f == 5
    for i in range(4):                                         # legs: 4 a side, fanning out (crab style)
        lift = ((i + f) % 2) * 2 if f < 2 else 0
        for sx in (-1, 1):
            x0 = cx + sx * (3 + i * 2.6)
            kx = cx + sx * (11 + i * 3.4)                        # knees arch up and out, feet splay wide
            ky = sy - 3 + i * 1.6 - (2 if jump else lift)
            if jump:
                x1, y1 = cx + sx * (13 + i * 3.2), sy + 7 + i
            else:
                x1, y1 = cx + sx * (13 + i * 3.6), 35 - lift
            cv.line(round(x0), round(sy + 3), round(kx), round(ky), b[1])
            cv.line(round(kx), round(ky), round(x1), round(y1), b[1] if i % 2 else b[2])
    cv.ellipse(cx, sy, rx, ry, b[2])                           # the shell
    cv.ellipse(cx, sy + 3.5, rx * 0.72, 2.2, b[1])             # underside
    cv.ellipse(cx - 1, sy - 2, rx * 0.72, ry * 0.5, b[3])
    cv.ellipse(cx - 3, sy - 3, 3.5, 1.2, b[4])
    for i in range(7):                                         # spiked front rim (its armour)
        t = (i + 0.5) / 7
        a = math.pi + math.pi * t
        x = cx + rx * math.cos(a)
        y = sy + ry * math.sin(a)
        cv.set(round(x), round(y) - 1, BONE[2])
    cv.poly([(cx - 2, sy - 6), (cx + 2, sy - 6), (cx, sy - 11)], b[3])   # the knight's crest
    cv.set(round(cx), round(sy - 11), GOLD[3])
    cv.set(round(cx), round(sy - 10), GOLD[2])
    for sx in (-1, 1):                                         # eyes up on stalks, like the reef crabs'
        ex = cx + sx * 4.5
        cv.line(round(ex), round(sy - 5), round(ex + sx), round(sy - 9), b[2])
        cv.ellipse(ex + sx, sy - 10.5, 1.8, 1.8, (236, 228, 214))

    def claw(sx, ax, ay, open_, big=1.0):
        sh = (cx + sx * 9, sy - 1)
        el = ((sh[0] + ax) / 2 + sx * 2, (sh[1] + ay) / 2 + 2)
        cv.line(round(sh[0]), round(sh[1]), round(el[0]), round(el[1]), b[1])     # thin crab arms
        cv.line(round(el[0]), round(el[1]), round(ax), round(ay + 2), b[1])
        cv.ellipse(ax, ay, 3.6 * big, 2.9 * big, b[3])                             # round pincer
        cv.ellipse(ax - sx * 0.8, ay - 0.8, 1.5, 1.0, b[4])
        if open_:                                                                  # jaw open: a gap and a tooth
            cv.set(round(ax + sx * 3), round(ay - 3), b[3])
            cv.set(round(ax + sx * 4), round(ay - 4), BONE[2])
            cv.set(round(ax + sx * 3), round(ay - 1), b[0])
        else:
            cv.set(round(ax + sx * 3.5), round(ay), BONE[2])

    if wind:
        claw(-1, cx - 16, sy - 8, False)                       # guarding
        claw(1, cx + 13, sy - 15, True, 1.15)                  # cocked high, open
    elif hook:
        claw(-1, cx - 15, sy - 6, False)
        claw(1, cx + 22, sy + 1, False, 1.15)                  # hooked out low and shut
    else:
        for sx in (-1, 1):
            ax, ay = (cx + sx * 16, sy - 13) if raised else (cx + sx * 17, sy - 8)
            claw(sx, ax, ay, raised)
    cv.cv = finish(cv.cv)
    for sx in (-1, 1):                                         # pupils (dark, like every crab's), an amber glint
        ex = round(cx + sx * 4.5 + sx)
        cv.set(ex, round(sy - 10), EYE)
        cv.set(ex, round(sy - 11), EYE)
        cv.set(ex - sx, round(sy - 11), SCLERA[3], emit=0.8)
    return cv.cv


def sheet(frames):
    w = max(f.w for f in frames)
    h = max(f.h for f in frames)
    cv = Canvas(w * len(frames), h)
    for i, f in enumerate(frames):
        cv.paste(f, i * w, 0)
    return cv


def _rot_paste(dst, src, pivot, at, ang):
    """Paste src rotated by ang (radians) so its pivot lands on `at` (nearest-neighbour)."""
    ca, sa = math.cos(ang), math.sin(ang)
    R_ = int(math.hypot(src.w, src.h)) + 2
    for y in range(-R_, R_):
        for x in range(-R_, R_):
            u = ca * x + sa * y + pivot[0]                     # inverse rotate
            v = -sa * x + ca * y + pivot[1]
            ui, vi = int(round(u)), int(round(v))
            if 0 <= ui < src.w and 0 <= vi < src.h and src.px[vi, ui, 3] > 0:
                X, Y = at[0] + x, at[1] + y
                if dst.inb(X, Y):
                    dst.px[Y, X] = src.px[vi, ui]
                    dst.emit[Y, X] = src.emit[vi, ui]


def assembled(parts, col):
    """The boss standing, for the Fishapedia / encyclopedia (same layout as the game rig)."""
    b = R(col)
    cv = Canvas(124, 80)
    cx, cy = 62, 46                                            # body centre; floor at y 70
    for side in (-1, 1):
        for i in range(4):
            hip = (cx + side * (12 + i * 4), cy + 8)
            foot = (cx + side * (26 + i * 7), 78)
            knee = ik(hip, foot, 20, 22, side)
            a1 = math.atan2(knee[1] - hip[1], knee[0] - hip[0])
            a2 = math.atan2(foot[1] - knee[1], foot[0] - knee[0])
            _rot_paste(cv, parts["thigh"], (2, 4), (round(hip[0]), round(hip[1])), a1)
            _rot_paste(cv, parts["shin"], (2, 4), (round(knee[0]), round(knee[1])), a2)
    bd = parts["body"]
    for x in range(bd.w):
        for y in range(bd.h):
            if bd.px[y, x, 3]:
                cv.px[cy - 20 + y, cx - 33 + x] = bd.px[y, x]
    for side in (-1, 1):                                       # eyes on stalks
        sx, sy = cx + side * 8, cy - 10
        ex, ey = cx + side * 11, cy - 22
        cv.line(sx, sy, ex, ey + 3, b[1])
        cv.line(sx + side, sy, ex + side, ey + 3, b[2])
        e = parts["eye"]
        cv.paste(e, ex - 5, ey - 5)
        cv.set(ex + side, ey, (20, 6, 10)); cv.set(ex + side, ey + 1, (20, 6, 10))
    for side in (-1, 1):                                       # arms held out, claws raised
        sh = (cx + side * 24, cy + 2)
        el = (cx + side * 32, cy - 14)
        md = (cx + side * 46, cy - 8)
        wr = (cx + side * 50, cy - 19)
        a1 = math.atan2(el[1] - sh[1], el[0] - sh[0])
        a2 = math.atan2(md[1] - el[1], md[0] - el[0])
        a3 = math.atan2(wr[1] - md[1], wr[0] - md[0])
        _rot_paste(cv, parts["arm_a"], (2, 5), sh, a1)
        _rot_paste(cv, parts["arm_b"], (2, 5), el, a2)
        _rot_paste(cv, parts["arm_c"], (2, 6), md, a3)
        if side > 0:
            _rot_paste(cv, parts["claw"], (2, 11), wr, -(math.pi / 2 - 0.5))
        else:
            cl = parts["claw"].copy().flip_x()
            _rot_paste(cv, cl, (cl.w - 3, 11), wr, math.pi / 2 - 0.5)
    return cv.trim(1)


def build():
    out = {}
    entries = []
    parts_by = {}
    for col in COLS:
        p = {"body": None, "arm_a": segment(col, 22, 11, 4.0, 3.4, spines=3), "arm_b": segment(col, 20, 11, 3.8, 3.4, spines=2),
             "arm_c": segment(col, 16, 13, 4.6, 4.0, spines=1, bands=True),
             "claw": claw(col), "finger": finger(col), "thigh": segment(col, 22, 9, 3.0, 2.4, spines=2, bands=True),
             "shin": shin(col), "eye": eyeball()}
        p["body"] = sheet([body(col), body(col, True)])
        parts_by[col] = p
        for k, cv in p.items():
            name = f"crab_boss/{col}_{k}"
            out[name.replace("/", "_")] = cv
            EXPORT[name.replace("/", "_")] = f"game/assets/creatures/{name}.png"
        kn = sheet([knight(col, f) for f in range(KNIGHT_FRAMES)])
        out[f"crab_knight_{col}"] = kn
        EXPORT[f"crab_knight_{col}"] = f"game/assets/creatures/crab_boss/knight_{col}.png"
        out[f"crab_knight_{col}_ally"] = sheet([knight(col, f, ALLY_K) for f in range(KNIGHT_FRAMES)])
        EXPORT[f"crab_knight_{col}_ally"] = f"game/assets/creatures/crab_boss/knight_{col}_ally.png"
    one = {k: (v if k != "body" else body("purple")) for k, v in parts_by["purple"].items()}
    pic = assembled(one, "purple")
    out["king_crabnaut"] = pic
    EXPORT["king_crabnaut"] = "game/assets/creatures/king_crabnaut.png"
    kpic = knight("purple", 0)
    out["crab_knight"] = kpic
    EXPORT["crab_knight"] = "game/assets/creatures/crab_knight.png"
    entries.append(dict(name="king_crabnaut", category="creature", file="assets/creatures/king_crabnaut.png", frames=1,
                        behaviour="boss_crab", ai="boss_crab", biome="rocky", disposition="hostile", boss=True, boss_n=1,
                        title="King Crabnaut", hp=1900, contact_damage=10, pincer_damage=25, slam_damage=20,
                        slam_radius=40, speed=38, dash=150, colours=list(COLS), body=[26, 15],
                        drops=[["supercrab_plate", 1.0, 5, 10], ["crab_meat", 1.0, 9, 9], ["crab_relic", 1.0, 1, 1], ["crab_axe", 1.0, 1, 1]],
                        drop_one=["crab_lance", "sand_launcher", "crabulet", "crabarang"], only_drops=True,
                        parts="assets/creatures/crab_boss/",
                        desc="King Crabnaut: a colossal crab (12 x 8 blocks) wearing a little gold crown, sleeping in "
                             "the ancient marble arena beneath the Rocky Reef until its statue is struck. Scuttles on "
                             "the floor and the ceiling, swings and slams its great claws, leaps between floor and "
                             "roof, and at half health hides in its shell and calls three Crab Knights. Comes in dark "
                             "purple, dark brown or dark grey. Drops 5-10 Supercrab Plates, 9 Crab Meat, the Shiny Gold Relic "
                             "and one of the Crab Lance, Sand Launcher or Crabulet (each equally likely)."))
    entries.append(dict(name="crab_knight", category="creature", file="assets/creatures/crab_knight.png", frames=1,
                        behaviour="crab_knight", ai="crab_knight", biome="rocky", disposition="hostile", hp=120,
                        contact_damage=15, speed=46, colours=list(COLS), body=[12, 14], drops=[], only_drops=True,
                        sheet="assets/creatures/crab_boss/knight_", sheet_frames=KNIGHT_FRAMES,
                        desc="Crab Knight: a big armoured crab with a spiked, crested shell and eyes on stalks, called up out of the floor by "
                             "King Crabnaut. Scuttles and hops at you and hooks you with its claws up close. While any knight lives, "
                             "the king can't be hurt. Matches the king's colour."))
    write_manifest("assets/creatures/crab_boss.json", tag(entries))
    # review: all parts of each colouring + the lineup
    W = 4 + sum(c.w + 3 for c in parts_by["purple"].values())
    H = 4 + sum(max(c.h for c in parts_by[col].values()) + 3 for col in COLS)
    rv = Canvas(W, H)
    y = 2
    for col in COLS:
        x = 2
        for cv in parts_by[col].values():
            rv.paste(cv, x, y)
            x += cv.w + 3
        y += max(c.h for c in parts_by[col].values()) + 3
    out["crab_boss_parts"] = rv
    lin = Canvas(pic.w + 3 * 54 + 3 * 40 + 10, max(pic.h, 40) + 4)
    lin.paste(pic, 2, 2)
    for i, col in enumerate(COLS):
        lin.paste(knight(col, 0), pic.w + 6 + i * 54, lin.h - 38)
        lin.paste(knight(col, 0, ALLY_K), pic.w + 6 + 3 * 54 + i * 40, lin.h - 2 - knight(col, 0, ALLY_K).h)    # the Crabulet ally size
    out["crab_boss_lineup"] = lin
    return out
