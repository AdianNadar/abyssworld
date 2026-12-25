"""The Wrecks wildlife and the drowned -> game/assets/creatures/<name>.png + wrecks.json.

Sheets face right; frames side by side. Movement, momentum and attacks happen in game:
  hunter    bull shark   (predator.gd)  relentless pursuit, repeated heavy bites, long chases
  ambusher  barracuda    (predator.gd)  hovers and watches; line of sight -> dash past, reposition
  ghost     ghostfish    (predator.gd)  translucent, hovers then bursts; rams, darts back, again
  shoal     red snapper  (predator.gd)  tight schools; hurt one and the school turns on you
  octopus   octopus      (octopus.gd)   only the mantle is a sprite; 8 arms are drawn in game
  sailor    drowned      (sailor.gd)    body frames + a separate weapon arm sprite that the game
                                        rotates (cutlass swings, musket aims)
Every tuning number lives in the manifest entry (see SPECIES).
"""
import math
import random

from pixelkit import Canvas, ramp, shade
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag
from pixelkit.rig import capsule

from art.creatures.fauna import bend, eye, finish, sheet, EYE
from art.creatures.arctic import body_fill
from art.creatures import sharks

EXPORT = {}
REVIEW = ["wrecks_lineup", "wrecks_big", "drowned_frames"]
GHOST_EYE = (170, 255, 225)


# ---------------------------------------------------------------- bull shark
SHARK_SWIM, SHARK_BITE = 8, 2


def bull_shark(f):
    """Bull shark (~2.6x the player's length): thick, muscular body, broad blunt snout, tall
    first dorsal, big pectorals. Grey above, sharply pale below. 0-7: powerful full-body
    undulation with a big tail sweep; 8-9: bite (jaws thrust open, teeth bared)."""
    top = ramp("bs_top", "#646e74", dark=2, light=2)
    side = ramp("bs_side", "#8a949a", dark=2, light=2)
    bel = ramp("bs_belly", "#dcdcd2", dark=1, light=1)
    tooth = (240, 236, 222)
    cv = Canvas(92, 34)
    cy = 17
    bite = f >= SHARK_SWIM
    ph = (f if not bite else 1) / SHARK_SWIM * math.tau
    x0, x1 = 14, 86

    def rad(t):                                             # thick torso right up to a broad snout
        if t < 0.5:
            return 2.2 + 7.6 * (t / 0.5) ** 0.75
        return 9.8 * math.sqrt(max(0.0, 1 - ((t - 0.5) / 0.5) ** 2.6))
    body_fill(cv, x0, x1, cy, rad, top[2], side[2], bel[2], hump=0.1)
    sw = math.cos(ph)
    tl = 10 + 4 * abs(sw)                                   # tall crescent tail
    cv.poly([(x0 + 3, cy - 1), (x0 - tl * 0.6, cy - 12 - 2 * abs(sw)), (x0 - tl * 0.25, cy - 4), (x0 - 1, cy + 1),
             (x0 - tl * 0.45, cy + 9 + abs(sw)), (x0 + 3, cy + 3)], side[1])
    cv.poly([(46, cy - 8.5), (53, cy - 18), (58, cy - 8.5)], top[1])          # tall first dorsal
    cv.poly([(24, cy - 4.5), (27, cy - 8), (29, cy - 4.5)], top[1])          # second dorsal
    pf = 2.0 * math.sin(ph + 1.0)
    cv.poly([(64, cy + 5), (54, cy + 15 + pf), (59, cy + 15 + pf), (69, cy + 6)], side[1])   # pectoral
    cv.poly([(30, cy + 4), (26, cy + 8 + pf * 0.4), (33, cy + 5)], side[1])  # pelvic
    for i in range(5):                                      # gill slits
        cv.line(70 + i * 2, cy - 3, 69 + i * 2, cy + 2, top[0])
    bend(cv, ph, 3.6, 70, k=0.075, power=1.3)
    if bite:
        gape = 5 if f == SHARK_SWIM else 7
        cv.poly([(73, cy + 3), (90, cy + 1), (89, cy + 3 + gape), (75, cy + 5 + gape * 0.6)], (70, 22, 30))
        for x in range(75, 89, 2):
            cv.set(x, cy + 3 - (x - 75) // 8, tooth)
            cv.set(x + 1, cy + 2 + gape - (x - 75) // 9, tooth)
    cv = finish(cv)
    if not bite:
        cv.line(74, cy + 4, 86, cy + 3, (60, 30, 36))       # the down-turned mouth
    cv.set(80, cy - 3, (20, 20, 26)); cv.set(81, cy - 3, (60, 60, 70))     # small cold eye
    return cv


# ---------------------------------------------------------------- barracuda
BARR_SWIM = 6


def barracuda(f):
    """Great barracuda (~1.5x the player): long, narrow, silver-grey with dark diagonal bars
    and black blotches near the tail, a pointed head with a jutting underbite full of fangs,
    two small dorsals, forked tail. 0-5: swim; 6: dash (rigid, fins tucked); 7: bite."""
    b = ramp("barr", "#9aa4aa", dark=3, light=2)
    bel = ramp("barr_belly", "#e2e6e6", dark=1, light=1)
    cv = Canvas(52, 14)
    cy = 7
    dash = f == BARR_SWIM
    bite = f == BARR_SWIM + 1
    ph = (f if f < BARR_SWIM else 0) / BARR_SWIM * math.tau
    body_fill(cv, 7, 46, cy, lambda t: 1.0 + 2.6 * math.sin(min(1.0, t * 1.05) * math.pi * 0.62) ** 0.8,
              b[1], b[2], bel[1])
    cv.poly([(42, cy - 1.5), (51, cy + 0.5), (51, cy + 1.5), (42, cy + 2.5)], b[2])   # long pointed head
    for i in range(6):                                      # dark diagonal bars
        x = 14 + i * 4.5
        cv.line(round(x), cy - 3, round(x - 2), cy, b[0])
    for x in (10, 13):
        cv.set(x, cy + 1, (30, 32, 36))
    tl = 4 + (0 if dash else 1.5 * abs(math.cos(ph)))
    cv.poly([(8, cy), (8 - tl, cy - 4), (8 - tl * 0.45, cy), (8 - tl, cy + 4)], b[1])   # forked tail
    cv.poly([(31, cy - 3), (33, cy - 5.5), (35, cy - 3)], b[1])               # 1st dorsal
    cv.poly([(16, cy - 2.5), (17, cy - 4.5), (19, cy - 2.5)], b[1])           # 2nd dorsal
    if not dash:
        pf = math.sin(ph + 1)
        cv.poly([(39, cy + 1.5), (35, cy + 3.5 + pf), (37, cy + 4 + pf)], bel[0])
        bend(cv, ph, 1.3, 40, k=0.2)
    cv = finish(cv)
    gape = 2 if bite else 0
    cv.line(43, cy + 1, 51, cy + 1 + gape, (40, 20, 26))     # mouth line
    for x in range(44, 51, 2):                               # the fangs that always show
        cv.set(x, cy + 1 + (gape if x > 47 else 0), (240, 240, 232))
    if bite:
        cv.set(50, cy + 3, (240, 240, 232)); cv.set(48, cy + 3, (240, 240, 232))
    cv.set(45, cy - 1, (220, 200, 120)); cv.set(46, cy - 1, EYE)
    return cv


# ---------------------------------------------------------------- swordfish
def swordfish(f):
    """Swordfish (a stronger barracuda, same frames): a heavy torpedo body, dark blue-black back
    over a silver belly, a long flat sword of a bill, a tall stiff crescent dorsal and a deep
    crescent tail. 0-5: swim; 6: dash (rigid, fins tucked); 7: bite (bill swipe, mouth open)."""
    b = ramp("sword", "#3a4a6a", dark=3, light=2)
    bel = ramp("sword_belly", "#c8d0d8", dark=1, light=1)
    cv = Canvas(62, 18)
    cy = 9
    dash = f == BARR_SWIM
    bite = f == BARR_SWIM + 1
    ph = (f if f < BARR_SWIM else 0) / BARR_SWIM * math.tau
    body_fill(cv, 8, 44, cy, lambda t: 1.0 + 3.4 * math.sin(min(1.0, t * 1.1) * math.pi * 0.6) ** 0.7,
              b[1], b[2], bel[1])
    cv.poly([(40, cy - 2.5), (46, cy - 0.5), (46, cy + 1.5), (40, cy + 3)], b[2])      # head
    tilt = -1 if bite else 0
    cv.line(45, cy, 61, cy + tilt, b[3])                     # the sword
    cv.line(45, cy + 1, 57, cy + 1 + tilt, b[2])
    tl = 5 + (0 if dash else 1.8 * abs(math.cos(ph)))
    cv.poly([(9, cy), (9 - tl, cy - 6), (9 - tl * 0.3, cy), (9 - tl, cy + 6)], b[1])   # deep crescent tail
    dh = 4.5 if dash else 7
    cv.poly([(28, cy - 3), (31, cy - 3 - dh), (35, cy - 3.5)], b[0])                  # tall crescent dorsal
    cv.poly([(13, cy - 2), (14, cy - 3.5), (15, cy - 2)], b[1])                       # small 2nd dorsal
    if not dash:
        pf = math.sin(ph + 1)
        cv.poly([(37, cy + 2), (31, cy + 5 + pf), (34, cy + 5.5 + pf)], b[1])          # long pectoral
        bend(cv, ph, 1.2, 40, k=0.18)
    cv = finish(cv)
    if bite:
        cv.line(41, cy + 2, 45, cy + 3, (40, 20, 26))
    cv.set(42, cy - 1, (180, 200, 230)); cv.set(43, cy - 1, EYE)                      # big eye
    return cv


# ---------------------------------------------------------------- ghostfish
GHOST_SWIM = 6


def ghostfish(f):
    """Ghostfish: a pale, half-transparent spectral fish with long veil fins that billow,
    its spine showing through, and glowing eyes. The game draws it see-through with an
    additive glow and a fading trail."""
    b = ramp("ghost", "#c4d4d6", dark=2, light=2)
    fin = ramp("ghost_fin", "#9cb8c0", dark=2, light=1)
    cv = Canvas(26, 16)
    cy = 8
    ph = f / GHOST_SWIM * math.tau
    w = math.sin(ph)
    for k in range(3):                                      # veil tail: long ribbons that trail and wave
        a = -0.5 + k * 0.5
        pts = [(7, cy + a * 1.5)]
        for i in range(1, 7):
            pts.append((7 - i * 1.2, cy + a * (2 + i * 0.9) + math.sin(ph - i * 0.7) * i * 0.35))
        for p0, p1 in zip(pts, pts[1:]):
            cv.line(round(p0[0]), round(p0[1]), round(p1[0]), round(p1[1]), fin[1 + (k % 2)])
    cv.ellipse(13, cy, 7, 3.6, b[2])
    cv.poly([(17, cy - 3), (23, cy - 0.5), (23, cy + 1.5), (17, cy + 3.5)], b[2])   # blunt spectral head
    for i in range(4):                                       # tall ragged dorsal fin
        x = 9 + i * 2
        cv.line(x, cy - 3, x - 1 + round(w * 0.6), cy - 6 - (i % 2) + round(abs(w) * 0.5), fin[2])
    cv.line(10, cy + 3, 8 + round(w), cy + 6, fin[1])        # trailing ventral wisp
    cv.line(14, cy + 3, 12 + round(w), cy + 6, fin[1])
    cv = finish(cv)
    cv.line(7, cy, 17, cy, b[0])                             # spine showing through
    for x in range(9, 17, 2):
        cv.set(x, cy - 1, b[1]); cv.set(x, cy + 1, b[1])
    cv.set(20, cy - 1, GHOST_EYE, 1.0); cv.set(21, cy - 1, (255, 255, 255), 1.0)
    cv.set(19, cy - 1, GHOST_EYE, 0.6)
    cv.line(19, cy + 2, 22, cy + 2, b[0])                    # thin grim mouth
    return cv


# ---------------------------------------------------------------- red snapper
SNAP_SWIM = 4


def red_snapper(f):
    """Red snapper: deep-bodied, rosy red fading to pink-silver below, a sloping forehead,
    darker red fins, and a big eye. 0-3: swim; 4: bite (mouth open)."""
    b = ramp("snap", "#c84a46", dark=2, light=2)
    bel = ramp("snap_belly", "#ecaaa2", dark=1, light=1)
    fin = ramp("snap_fin", "#9a2e34", dark=1, light=1)
    cv = Canvas(22, 13)
    cy = 6
    bite = f == SNAP_SWIM
    ph = (f if not bite else 0) / SNAP_SWIM * math.tau
    cv.ellipse(10, cy, 7.5, 4.2, b[2])
    cv.ellipse(11, cy + 2.4, 6, 1.6, bel[1])
    cv.poly([(15, cy - 3.5), (20, cy - 0.5), (20, cy + 1.5), (15, cy + 3)], b[2])   # sloping head
    cv.poly([(6, cy - 3.5), (11, cy - 6), (15, cy - 4)], fin[1])                 # spiny dorsal
    cv.poly([(8, cy + 3.5), (10, cy + 6), (12, cy + 3.5)], fin[1])
    t = math.cos(ph)
    tl = 3 + 1.2 * abs(t)
    cv.poly([(3.5, cy), (3.5 - tl, cy - 3.2), (3.5 - tl * 0.5, cy), (3.5 - tl, cy + 3.2)], fin[1])
    pf = math.sin(ph + 1)
    cv.poly([(14, cy + 1), (11, cy + 2.5 + pf), (12, cy + 3.5 + pf)], bel[0])
    bend(cv, ph, 0.8, 14, k=0.35)
    cv = finish(cv)
    if bite:
        cv.set(20, cy + 1, (60, 16, 22)); cv.set(19, cy + 1, (60, 16, 22)); cv.set(20, cy + 2, b[1])
    eye(cv, 17, cy - 1, big=True)
    return cv


# ---------------------------------------------------------------- octopus body
OCTO_FRAMES = 4
OCTO_W, OCTO_H = 26, 28
OCTO_SKIRT = 24              # y of the skirt base = the node origin in game (arms start here)


def octo_stubs():
    """Arm-root ends (x offset from centre, at the skirt line) shared with octopus.gd."""
    return [round(-10.5 + k * 3.0, 1) for k in range(8)]


def octopus(f):
    """Octopus seen from the front, mantle up: a big round mottled mantle pinched in at the
    neck, a head with two eyes bulging out past its sides (gold, horizontal slit pupils),
    and eight thick arm roots fanning out underneath (the game draws the rest of each arm
    from the skirt line). 0 relaxed, 1 inflated, 2 contracted (jetting), 3 angry (darker,
    papillae spiking, eye horns up)."""
    b = ramp("octo", "#a4483a", dark=3, light=2)
    under = ramp("octo_under", "#d08a70", dark=1, light=1)
    cx = 13
    arms = Canvas(OCTO_W, OCTO_H)                             # roots: each with its own dark rim
    order = sorted(range(8), key=lambda k: -abs(k - 3.5))     # outer first, inner on top
    for k in order:
        ex = octo_stubs()[k]
        x0, x1 = cx + (k - 3.5) * 1.1, cx + ex
        for pas, (rr, col) in enumerate(((2.2, b[0]), (1.4, b[2] if k % 2 else b[1]))):
            for t in range(9):
                u = t / 8
                x = x0 + (x1 - x0) * (u ** 0.7)
                y = 18.5 + u * (OCTO_SKIRT - 18.5)
                r = rr - u * 0.5
                arms.ellipse(x, y, r, r, col)
        if 2 <= k <= 5:
            arms.set(round(x1), OCTO_SKIRT - 1, under[2])       # a sucker peeking out
    body = Canvas(OCTO_W, OCTO_H)
    rx, ry, my = [(7.0, 7.4, 8.0), (7.8, 8.0, 7.6), (5.8, 8.4, 7.4), (7.0, 7.4, 8.0)][f]
    body.ellipse(cx, 16.8, 4.6, 3.0, b[2])                    # head, narrower than the mantle
    body.ellipse(cx, my, rx, ry, b[2])                        # the mantle
    rnd = random.Random(7)
    for _ in range(9):                                        # mottling: soft dark blotches
        x, y = rnd.uniform(cx - rx + 2, cx + rx - 2), rnd.uniform(my - ry + 2, my + ry - 2)
        for dx, dy in ((0, 0), (1, 0), (0, 1)):
            if body.get(round(x) + dx, round(y) + dy)[3]:
                body.set(round(x) + dx, round(y) + dy, b[1])
    for _ in range(6):                                        # pale warts
        x, y = rnd.uniform(cx - rx + 2, cx + rx - 2), rnd.uniform(my - ry + 2, my + ry - 2)
        body.set(round(x), round(y), b[3])
    if f == 3:                                                # papillae spike up when angry
        for x, h in ((cx - 4, 2), (cx - 1, 3), (cx + 2, 3), (cx + 5, 2)):
            body.line(x, round(my - ry), x, round(my - ry - h), b[1])
    ey = 16 - (1 if f == 3 else 0)
    for ex in (cx - 5.5, cx + 5.5):                           # eye mounds bulge out past the head
        body.ellipse(ex, ey, 2.4, 2.3, b[3])
        if f == 3:
            body.set(round(ex), ey - 3, b[2]); body.set(round(ex), ey - 4, b[1])   # eye horns
    shade.light(body, (-1, -1), hi=1, lo=1)
    body = shade.outline(body, darken=3)
    cv = Canvas(OCTO_W, OCTO_H)
    cv.paste(arms, 0, 0)
    cv.paste(body, 0, 0)
    for ex in (round(cx - 5.5), round(cx + 5.5)):
        for dx in (-1, 0, 1):
            cv.set(ex + dx, ey - 1, (230, 196, 108))          # gold iris
            cv.set(ex + dx, ey + 1, (196, 150, 70))
            cv.set(ex + dx, ey, (20, 14, 16))                 # horizontal slit pupil
        cv.set(ex - 1, ey - 1, (255, 240, 180))               # catch-light
    cv.set(cx + 3, 19, b[0]); cv.set(cx + 4, 19, b[1])        # siphon
    return cv


# ---------------------------------------------------------------- the drowned
DW, DH = 36, 40
SHOULDER = (20, 14)          # where the weapon arm attaches (frame px, facing right)
SAIL_SWIM, SAIL_IDLE = 8, 4
F_LUNGE, F_BRACE, F_RECOIL = 12, 13, 14


def _limb(cv, a, b, r, col):
    capsule(cv, a, b, r, col)


def drowned(f, kind):
    """A drowned sailor, facing right. Frames 0-7 swim (ghostly flutter kick, the far arm
    strokes, coat / shirt tails and hair trail behind), 8-11 hover (legs dangle and drift),
    12 lunge, 13 brace (aiming), 14 recoil. The weapon arm is a separate sprite."""
    skin = ramp("dr_skin", "#9aaca0", dark=3, light=1)
    eye_glow = GHOST_EYE
    if kind == "cutlass":
        shirt = ramp("dr_shirt", "#a29e8a", dark=3, light=1)
        stripe = ramp("dr_stripe", "#4e5a6a", dark=1, light=1)
        legs = ramp("dr_trousers", "#6a604c", dark=2, light=1)
        cloth = ramp("dr_band", "#7a3c3a", dark=2, light=1)
    else:
        shirt = ramp("dr_coat", "#3c4a5e", dark=3, light=2)
        stripe = ramp("dr_cuff", "#8a7c56", dark=1, light=1)
        legs = ramp("dr_breeches", "#5a5446", dark=2, light=1)
        cloth = ramp("dr_hat", "#2c2e36", dark=2, light=1)
    cv = Canvas(DW, DH)
    swim = f < SAIL_SWIM
    ph = (f / SAIL_SWIM if swim else (f - SAIL_SWIM) / SAIL_IDLE) * math.tau
    lean = {F_LUNGE: 0.55, F_BRACE: 0.05, F_RECOIL: -0.3}.get(f, 0.38 if swim else 0.08)
    hip = (16.0, 25.0)
    sh = (hip[0] + math.sin(lean) * 11, hip[1] - math.cos(lean) * 11)
    head = (sh[0] + math.sin(lean) * 5 + 0.5, sh[1] - math.cos(lean) * 5)
    # --- legs: flutter kick while swimming; dangling and drifting while hovering
    for side, shade_k in ((1, 0), (-1, 1)):
        if swim:
            ka = 0.75 + 0.42 * math.sin(ph + (0 if side > 0 else math.pi))
            kn = 0.35 + 0.3 * max(0.0, math.sin(ph + 1.2 + (0 if side > 0 else math.pi)))
        else:
            ka = 0.25 + 0.12 * math.sin(ph + (0 if side > 0 else 2.0)) + (0.5 if f == F_LUNGE else 0)
            kn = 0.25 + 0.15 * math.sin(ph + 1 + side)
        ka += lean * 0.3
        knee = (hip[0] - math.sin(ka) * 8, hip[1] + math.cos(ka) * 8)
        foot = (knee[0] - math.sin(ka + kn) * 7, knee[1] + math.cos(ka + kn) * 7)
        col = legs[2 - shade_k]
        lc = Canvas(DW, DH)
        _limb(lc, hip, knee, 1.7, col)
        _limb(lc, knee, foot, 1.3, col if kind == "musket" else skin[2 - shade_k])   # ragged trousers -> bare shins
        if kind == "cutlass":
            _limb(lc, knee, (knee[0] - math.sin(ka + kn) * 2.5, knee[1] + math.cos(ka + kn) * 2.5), 1.5, col)
        lc.set(round(foot[0]) + 1, round(foot[1]), skin[1 - shade_k] if kind == "cutlass" else (30, 28, 30))
        lc = shade.outline(lc, darken=3)
        if side > 0:
            far_leg = lc
        else:
            near_leg = lc
    # --- far arm: swimming stroke / reaching / bracing the musket
    if swim:
        aa = 1.2 + 1.3 * math.sin(ph)
    else:
        aa = {F_BRACE: -1.15, F_LUNGE: 0.4, F_RECOIL: 0.9}.get(f, 0.6 + 0.25 * math.sin(ph))
    elbow = (sh[0] - 1 + math.cos(aa) * 5, sh[1] + math.sin(aa) * 5)
    hand = (elbow[0] + math.cos(aa + 0.7) * 5, elbow[1] + math.sin(aa + 0.7) * 5)
    arm = Canvas(DW, DH)
    _limb(arm, (sh[0] - 1, sh[1]), elbow, 1.4, shirt[1])
    _limb(arm, elbow, hand, 1.2, skin[1])
    arm = shade.outline(arm, darken=3)
    # --- torso, coat / shirt, trailing tails
    body = Canvas(DW, DH)
    _limb(body, hip, sh, 3.6, shirt[2])
    flutter = math.sin(ph * (1 if swim else 1)) * (1.5 if swim else 0.8)
    trail = 1.0 if swim else 0.5
    tails = [(hip[0] + 2, hip[1] - 2), (hip[0] - 3, hip[1] - 3), (hip[0] - 8 * trail - 3, hip[1] + 4 + flutter),
             (hip[0] - 6 * trail - 2, hip[1] + 6 + flutter * 0.6), (hip[0] - 3, hip[1] + 4 + flutter * 0.4),
             (hip[0] + 2, hip[1] + 3)]
    if kind == "musket":                                     # long coat with split tails
        tails = [(hip[0] + 3, hip[1] - 4), (hip[0] - 3, hip[1] - 5), (hip[0] - 10 * trail - 4, hip[1] + 7 + flutter),
                 (hip[0] - 7 * trail - 4, hip[1] + 6 + flutter * 0.5), (hip[0] - 6 * trail - 3, hip[1] + 9 + flutter),
                 (hip[0] - 1, hip[1] + 6), (hip[0] + 3, hip[1] + 4)]
    body.poly(tails, shirt[1])
    for i in range(3):                                       # ragged hem
        t = (i + 0.5) / 3
        x = tails[2][0] + (tails[-2][0] - tails[2][0]) * t
        y = tails[2][1] + (tails[-2][1] - tails[2][1]) * t
        body.set(round(x), round(y) + 1, shirt[1])
    if kind == "cutlass":                                    # faded stripes across the shirt
        for k in range(-2, 3):
            y0 = (hip[1] + sh[1]) / 2 + k * 2.4
            body.line(round(hip[0] - 3 + (sh[0] - hip[0]) * (0.5 - k * 0.2)), round(y0),
                      round(hip[0] + 3 + (sh[0] - hip[0]) * (0.5 - k * 0.2)), round(y0), stripe[1])
        body.set(round(sh[0]) - 1, round(sh[1]) + 4, skin[1])   # a tear showing pale skin
    else:
        body.line(round(sh[0]) + 2, round(sh[1]) + 1, round(hip[0]) + 3, round(hip[1]) - 1, stripe[1])   # coat facing
        body.set(round(sh[0]) + 2, round(sh[1]) + 4, stripe[2]); body.set(round(sh[0]) + 2, round(sh[1]) + 7, stripe[2])
    shade.light(body, (-1, -1), hi=1, lo=1)
    body = shade.outline(body, darken=3)
    # --- head: gaunt, pale, sunken eyes that glow; hair drifting back; bandana / tricorn
    hd = Canvas(DW, DH)
    hx, hy = head
    hd.ellipse(hx, hy, 3.4, 3.8, skin[2])
    hd.set(round(hx) + 3, round(hy) + 1, skin[1])            # jaw
    hd.set(round(hx) + 2, round(hy) + 3, skin[0])
    hdrift = math.sin(ph + 0.5) * (1.5 if swim else 0.8)
    for i in range(4):                                       # lank hair drifting behind
        hd.line(round(hx - 2), round(hy - 2 + i), round(hx - 6 - i * 0.5), round(hy + i + hdrift), (60, 64, 60))
    if kind == "cutlass":
        hd.line(round(hx - 3), round(hy - 3), round(hx + 3), round(hy - 3), cloth[2])   # bandana
        hd.line(round(hx - 3), round(hy - 2), round(hx + 2), round(hy - 2), cloth[1])
        hd.line(round(hx - 4), round(hy - 2), round(hx - 7), round(hy + hdrift - 1), cloth[1])   # knot tails
    else:
        hd.poly([(hx - 6, hy - 3), (hx, hy - 7.5), (hx + 6, hy - 3), (hx, hy - 4)], cloth[2])   # tricorn
        hd.line(round(hx - 6), round(hy - 3), round(hx + 6), round(hy - 3), cloth[1])
    shade.light(hd, (-1, -1), hi=1, lo=1)
    hd = shade.outline(hd, darken=3)
    ex, ey = round(hx) + 1, round(hy)
    hd.set(ex, ey, eye_glow, 1.0); hd.set(ex + 2, ey, eye_glow, 0.8)   # glowing eyes in dark sockets
    hd.set(ex, ey - 1, (30, 34, 36)); hd.set(ex + 2, ey - 1, (30, 34, 36))
    hd.set(ex + 1, ey + 2, (34, 30, 34))                     # a gaping mouth
    for layer in (far_leg, arm, near_leg, body, hd) if f != F_BRACE else (far_leg, near_leg, body, hd, arm):
        cv.paste(layer, 0, 0)
    return cv


def weapon_arm(kind):
    """The sword / gun arm, drawn pointing right from the shoulder pivot at (2, mid)."""
    skin = ramp("dr_skin", "#9aaca0", dark=3, light=1)
    sl = ramp("dr_shirt", "#a29e8a", dark=3, light=1) if kind == "cutlass" else ramp("dr_coat", "#3c4a5e", dark=3, light=2)
    steel = ramp("dr_steel", "#a2aaae", dark=2, light=2)
    rust = ramp("wk_rust", "#8a5236", dark=2, light=1)
    wood = ramp("wk_wood", "#6e5a46", dark=3, light=2)
    if kind == "cutlass":
        cv = Canvas(28, 9)
        my = 4
        _limb(cv, (2, my), (7, my + 1), 1.4, sl[1])          # upper arm (ragged sleeve)
        _limb(cv, (7, my + 1), (11, my), 1.2, skin[2])       # forearm
        cv.ellipse(12, my, 1.5, 1.5, skin[2])                # fist
        cv.line(13, my - 2, 13, my + 2, (140, 120, 60))      # brass guard
        for i in range(13):                                  # curved, notched cutlass blade
            x = 14 + i
            y = my - round((i / 12) ** 2 * 2.5)
            cv.set(x, y, steel[3]); cv.set(x, y + 1, steel[2] if i % 4 else rust[1])
        cv.set(27, my - 3, steel[3])
        return shade.outline(cv, darken=3)
    cv = Canvas(32, 9)
    my = 4
    _limb(cv, (2, my), (6, my + 2), 1.5, sl[1])
    _limb(cv, (6, my + 2), (10, my + 1), 1.2, skin[2])
    cv.poly([(4, my + 1), (11, my - 0.5), (11, my + 2.5), (5, my + 3.5)], wood[2])   # stock at the shoulder
    cv.line(10, my, 30, my, (52, 56, 60))                    # long barrel
    cv.line(10, my + 1, 24, my + 1, wood[1])                 # fore-stock
    cv.set(14, my - 1, (60, 62, 64)); cv.set(9, my - 1, (70, 70, 74))   # lock / hammer
    cv.ellipse(10, my + 1, 1.4, 1.3, skin[2])                # trigger hand
    cv.ellipse(19, my + 2, 1.3, 1.2, skin[1])                # supporting hand
    cv.set(30, my - 1, (52, 56, 60)); cv.set(31, my, (30, 30, 34))
    return shade.outline(cv, darken=3)


# ---------------------------------------------------------------- species table
B = dict(biome="wrecks")
SAIL_FRAMES = SAIL_SWIM + SAIL_IDLE + 3
SPECIES = {
    "bull_shark": (sharks.bull_shark, sharks.SWIM + sharks.BITE, dict(B, ai="hunter", disposition="hostile", hp=260, speed=26,
                burst=96, accel=70, turn=2.2, attack_turn=2.8, damage=36, notice=170, attack_range=12, attack_cooldown=0.9,
                give_up=420, chase_time=22.0, rest=5.0, swim_frames=sharks.SWIM, bite_frame=sharks.SWIM, fps=6.0,
                jaws={"open": sharks.SWIM, "wide": sharks.SWIM + 1, "snap": sharks.SWIM + 2, "open_at": 44},
                skins=["assets/creatures/bull_shark.png", "assets/creatures/bull_shark_b.png", "assets/creatures/bull_shark_c.png"],
                body=[36, 9], body_off=-2, mouth=42, climb=0.6, tilt=0.6, flip_cd=0.9, behind=0.3, turn_keep=0.62,
                drops=[["sharkfin", 0.5, 1, 1]],
                desc="Bull shark: a thick, muscular predator more than twice your length with a broad blunt snout and a "
                     "tall dorsal, often carrying old red scars. The first natural hunter that truly hunts you: it picks you up from far off, pursues "
                     "over long distances with powerful tail strokes, bites hard, swings round and comes back again. "
                     "Uncommon by day, the most dangerous thing in the Wrecks; at night more of them roam the "
                     "wrecks, and the rare hammerhead is stronger still.")),
    "barracuda": (barracuda, BARR_SWIM + 2, dict(B, ai="ambusher", disposition="hostile", hp=55, speed=14, burst=210,
                accel=380, turn=3.0, damage=20, sight=150, attack_range=10, attack_cooldown=2.4, swim_frames=BARR_SWIM,
                dash_frame=BARR_SWIM, bite_frame=BARR_SWIM + 1, fps=5.0, body=[18, 3], body_off=0, mouth=24, climb=0.9,
                tilt=0.9, flip_cd=0.3, behind=0.25, turn_keep=0.5, drops=[["fleeting_charm", 0.05, 1, 1]],
                desc="Barracuda: long, narrow and silver with a jutting jaw of fangs. Hangs almost still near the wrecks, "
                     "watching. The moment it has a clear line to you it rockets in, snaps once and carries on straight "
                     "past, then swims off and lines up again. It never simply chases.")),
    "swordfish": (swordfish, BARR_SWIM + 2, dict(B, ai="marlin", disposition="hostile", hp=130, speed=16, burst=300,
                accel=480, turn=3.0, damage=34, attack_range=14, attack_cooldown=2.0, swim_frames=BARR_SWIM,
                dash_frame=BARR_SWIM, bite_frame=BARR_SWIM + 1, fps=5.0, body=[22, 4], body_off=0, mouth=30, climb=0.9,
                tilt=0.9, flip_cd=0.3, behind=0.25, turn_keep=0.5, drops=[],
                desc="Swordfish: a heavy blue-black torpedo with a silver belly, a tall crescent fin and a long flat "
                     "sword of a bill. It doesn't stop for anything: it streaks across from one side to the other, "
                     "running through any fish in its way, and slashes you hard if you're in its path. Only seen on "
                     "the Wrecks surface after the Dark Goliath has fallen.")),
    "ghostfish": (ghostfish, GHOST_SWIM, dict(B, ai="ghost", disposition="hostile", hp=24, speed=20, burst=125, accel=240,
                turn=6.0, damage=11, notice=120, attack_range=8, attack_cooldown=1.3, swim_frames=GHOST_SWIM, fps=6.0,
                body=[6, 3], body_off=1, mouth=11, climb=1.3, tilt=1.3, flip_cd=0.15, behind=0.1, turn_keep=0.85,
                pack=[2, 3], alpha=0.72, drops=[["fish_soul", 0.25, 1, 1]],
                desc="Ghostfish: pale, see-through spectral fish trailing veil fins and a faint ghost-light, spine "
                     "showing, eyes glowing. They hang motionless, then burst away in jerky darts, change direction in "
                     "an instant and ram you in small groups, dart back, and come again.")),
    "red_snapper": (red_snapper, SNAP_SWIM + 1, dict(B, ai="shoal", disposition="passive", hp=16, speed=16, burst=78,
                accel=160, turn=5.0, damage=7, attack_range=7, attack_cooldown=1.1, anger_time=11.0, alert_range=130,
                swim_frames=SNAP_SWIM, bite_frame=SNAP_SWIM, fps=6.0, body=[6, 3], body_off=0, mouth=10, climb=1.0,
                tilt=1.0, flip_cd=0.12, behind=0.12, turn_keep=0.85, pack=[5, 8], drops=[["snapper_glove", 0.03, 1, 1]],
                desc="Red snapper: rosy red schooling fish with big eyes, common around the wrecks. Harmless in tight "
                     "schools - until you hit one. Then the whole school nearby turns on you and bites together, before "
                     "it calms down and regroups.")),
    "octopus": (octopus, OCTO_FRAMES, dict(B, ai="octopus", disposition="hostile", hp=70, speed=22, jet=120, damage=9,
                grab_damage=5, grab_time=1.6, notice=70, reach=36, attack_cooldown=2.2, arm_len=24, body=[6, 6],
                skirt_y=OCTO_SKIRT - OCTO_H // 2, roots=octo_stubs(), arm_col="#a4483a", arm_dark="#3c1416", sucker="#f0c0aa", drops=[["ink_sack", 0.05, 1, 1]],
                desc="Red octopus: lurks on wreck timber and rocks, its skin shifting to match what it clings to. Eight arms "
                     "move on their own, curling, reaching and gripping the surface as it crawls. Come close and it "
                     "lashes out, grabbing you and holding on while it squeezes, then jets off into the wreckage in a "
                     "cloud of ink.")),
    "drowned_cutlass": (lambda f: drowned(f, "cutlass"), SAIL_FRAMES, dict(B, ai="sailor", disposition="hostile",
                weapon="cutlass", hp=120, speed=30, chase=46, damage=24, notice=120, reach=24, windup=0.5, swing=0.16,
                recover=0.55, attack_cooldown=1.0, swim_frames=SAIL_SWIM, idle_frames=SAIL_IDLE, lunge_frame=F_LUNGE,
                brace_frame=F_BRACE, recoil_frame=F_RECOIL, shoulder=list(SHOULDER), arm="assets/creatures/drowned_cutlass_arm.png",
                body=[5, 12], drops=[["ghostly_curse", 0.05, 1, 1]],
                desc="Drowned sailor (cutlass): the ghost of a deckhand in a torn striped shirt and bandana, pale and "
                     "gaunt with glowing eyes, hair and shirt tails drifting. Floats through the wrecks with a weightless "
                     "flutter, finds its way to you around the timbers, then raises its cutlass, holds it back and slashes "
                     "in a wide arc.")),
    "drowned_musket": (lambda f: drowned(f, "musket"), SAIL_FRAMES, dict(B, ai="sailor", disposition="hostile",
                weapon="musket", hp=90, speed=26, chase=34, damage=16, notice=170, keep=[70, 120], aim=0.85, reload=1.8,
                shot_speed=125, swim_frames=SAIL_SWIM, idle_frames=SAIL_IDLE, lunge_frame=F_LUNGE, brace_frame=F_BRACE,
                recoil_frame=F_RECOIL, shoulder=list(SHOULDER), arm="assets/creatures/drowned_musket_arm.png", body=[5, 12],
                drops=[["ghostly_curse", 0.05, 1, 1]],
                desc="Drowned sailor (musket): a long-coated, tricorned ghost that keeps its distance. It levels its musket "
                     "and visibly aims - a glint gathers at the muzzle - then fires a glowing spectral ball. Too close and it "
                     "backs off or slips behind wreckage to line up another shot.")),
}


def build():
    out, entries = {}, []
    for name, (fn, n, extra) in SPECIES.items():
        frames = [fn(i) for i in range(n)]
        cv = sheet(frames)
        out[name] = cv
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=len(frames),
                            behaviour=extra["ai"], **extra) | ({} if "drops" in extra else {"drops": []}))
    for sk in ("b", "c"):                   # bull shark scar variants (manifest `skins`)
        name = f"bull_shark_{sk}"
        out[name] = sheet([sharks.bull_shark(i, sk) for i in range(sharks.SWIM + sharks.BITE)])
        EXPORT[name] = f"game/assets/creatures/{name}.png"
    for kind in ("cutlass", "musket"):
        name = f"drowned_{kind}_arm"
        out[name] = weapon_arm(kind)
        EXPORT[name] = f"game/assets/creatures/{name}.png"
    for e in entries:                       # 1 in 20 of everything in The Wrecks drops a ghost pearl fragment
        if e.get("category") == "creature":
            e["drops"] = list(e.get("drops", [])) + [["ghost_pearl_fragment", 0.05, 1, 1]]
    write_manifest("assets/creatures/wrecks.json", tag(entries))
    lin_keys = list(SPECIES)
    W = sum(out[k].w // SPECIES[k][1] + 3 for k in lin_keys) + 4
    LH = max(out[k].h for k in lin_keys) + 2
    lin = Canvas(W, LH)
    x = 2
    for k in lin_keys:
        c = out[k]
        fw = c.w // SPECIES[k][1]
        fr = Canvas(fw, c.h)
        fr.px = c.px[:, :fw].copy()
        fr.emit = c.emit[:, :fw].copy()
        lin.paste(fr, x, LH - 1 - c.h)
        x += fw + 3
    out["wrecks_lineup"] = lin
    big = ["bull_shark", "barracuda", "swordfish", "ghostfish", "red_snapper", "octopus"]
    bf = Canvas(max(out[k].w for k in big) + 4, sum(out[k].h + 3 for k in big) + 2)
    y = 2
    for k in big:
        bf.paste(out[k], 2, y)
        y += out[k].h + 3
    out["wrecks_big"] = bf
    dr = Canvas(DW * SAIL_FRAMES + 4, DH * 2 + 20)
    dr.paste(out["drowned_cutlass"], 2, 2)
    dr.paste(out["drowned_musket"], 2, DH + 4)
    dr.paste(out["drowned_cutlass_arm"], 4, DH * 2 + 8)
    dr.paste(out["drowned_musket_arm"], 40, DH * 2 + 8)
    out["drowned_frames"] = dr
    return out
