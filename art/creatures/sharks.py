"""Shared shark drawing (the shark redo). Every shark is drawn straight from a spec, then:

  * swim_warp   a lateral S-wave seen from the side: each column behind the pivot is shifted by
                the wave (lifted a little, as if seen from slightly above) and squeezed toward the
                head by the local bend angle, so the tail visibly sweeps toward / away from you
                and the caudal fin foreshortens, instead of just bobbing up and down
  * open_jaw    a real hinged jaw: the lower jaw is cut out below the mouth line and rotated about
                the hinge, the mouth cavity, gums and both rows of teeth drawn in the gap
  * secondary motion in the spec drawing: pectorals stroke, dorsal tip and tail lobes lag

Frames: SWIM swim frames, then BITE jaw frames (open, wide, snap). The game shows the open
frame as the shark closes in, the wide frame just before contact and the snap frame on the bite
(predator.gd `jaws`).
"""
import math
import random

import numpy as np

from pixelkit import Canvas, ramp, shade, hd

SWIM = 10
BITE = 3
TOOTH = (246, 242, 230)
GUM = (196, 86, 98)
MOUTH = (58, 14, 24)
THROAT = (34, 8, 16)
SCAR = (168, 30, 38)
SCAR_HI = (232, 104, 100)


def swim_warp(cv, ph, pivot, amp, k, power=1.6, lift=0.55):
    kk = getattr(cv, "k", 1)
    H, W = cv.px.shape[:2]
    piv = int(pivot * kk)

    def lat(X):
        x = (X + 0.5) / kk - 0.5
        t = min(1.0, max(0.0, (pivot - x) / pivot))
        return amp * t ** power * math.sin(ph - (pivot - x) * k)

    dest = {}
    pos = float(piv)
    prev = lat(piv)
    for X in range(piv - 1, -1, -1):                      # walk the arc from the pivot to the tail
        L = lat(X)
        d = (L - prev) * kk
        prev = L
        pos -= 1.0 / math.sqrt(1.0 + d * d)              # foreshortened by the bend angle
        dest[X] = (int(round(pos)), int(round(L * lift * kk)))
    out = np.zeros_like(cv.px)
    oem = np.zeros_like(cv.emit)
    out[:, piv:] = cv.px[:, piv:]
    oem[:, piv:] = cv.emit[:, piv:]
    for X in range(0, piv):                               # tail first, so the body nearer the head wins
        dx, dy = dest[X]
        if dx < 0 or dx >= W:
            continue
        col = cv.px[:, X]
        ecol = cv.emit[:, X]
        a = col[:, 3] > 0
        ys = np.nonzero(a)[0]
        for y in ys:
            Y = y + dy
            if 0 <= Y < H:
                out[Y, dx] = col[y]
                oem[Y, dx] = ecol[y]
    cv.px, cv.emit = out, oem
    return cv


def _rot(p, h, g):
    dx, dy = p[0] - h[0], p[1] - h[1]
    return (h[0] + dx * math.cos(g) - dy * math.sin(g), h[1] + dx * math.sin(g) + dy * math.cos(g))


def open_jaw(cv, hinge, tip, g, gums=False, teeth_k=1.0, reach=4):
    """Drop the lower jaw by g radians about `hinge` (logical px). The mouth line runs from the
    hinge to `tip` (the front of the mouth under the snout)."""
    kk = getattr(cv, "k", 1)
    H, W = cv.px.shape[:2]
    hx, hy = hinge
    tx, ty = tip

    def ym(x):
        return hy + (ty - hy) * (x - hx) / max(1e-3, tx - hx)

    jaw = np.zeros((H, W), bool)                         # the lower jaw: below the mouth line, ahead of the hinge
    for X in range(int(hx * kk), W):
        x = (X + 0.5) / kk - 0.5
        for Y in range(H):
            y = (Y + 0.5) / kk - 0.5
            if y > ym(min(x, tx)) and cv.px[Y, X, 3] > 0 and (x <= tx + reach):
                jaw[Y, X] = True
    src = cv.px.copy()
    sem = cv.emit.copy()
    cv.px[jaw] = 0
    cv.emit[jaw] = 0
    tip2 = _rot(tip, hinge, g)
    cv.poly([hinge, (tx + 0.5, ty), (tip2[0] + 0.5, tip2[1] + 0.5)], MOUTH)   # the mouth cavity
    cv.poly([hinge, (hx + (tx - hx) * 0.35, ym(hx + (tx - hx) * 0.35) + 0.5),
             _rot((hx + (tx - hx) * 0.35, ym(hx + (tx - hx) * 0.35)), hinge, g)], THROAT)
    for Y in range(H):                                   # the jaw, rotated (inverse mapping, nearest)
        for X in range(W):
            x, y = (X + 0.5) / kk - 0.5, (Y + 0.5) / kk - 0.5
            sx, sy = _rot((x, y), hinge, -g)
            SX, SY = int(round((sx + 0.5) * kk - 0.5)), int(round((sy + 0.5) * kk - 0.5))
            if 0 <= SX < W and 0 <= SY < H and jaw[SY, SX]:
                cv.px[Y, X] = src[SY, SX]
                cv.emit[Y, X] = sem[SY, SX]
    # gums + teeth along the upper jaw, teeth along the rotated lower jaw
    x = hx + 2
    i = 0
    while x < tx - 0.5:
        y = ym(x)
        if gums:
            cv.set(round(x), round(y), GUM)
        if i % 2 == 0 or teeth_k > 1.0:
            cv.set(round(x), round(y + 1), TOOTH)
            if i % 2 == 0:
                cv.set(round(x), round(y + 2), TOOTH)
        lo = _rot((x, y + 1), hinge, g)
        if i % 2 == 1:
            cv.set(round(lo[0]), round(lo[1]), TOOTH)
            up = _rot((x, y), hinge, g)
            cv.set(round(up[0]), round(up[1] - 1), TOOTH)
        if gums:
            g2 = _rot((x, y + 2), hinge, g)
            cv.set(round(g2[0]), round(g2[1]), GUM)
        x += 1.0
        i += 1
    return cv


def closed_mouth(cv, hinge, tip, line_col, show_teeth=True, snap=False):
    hx, hy = hinge
    tx, ty = tip
    n = int(tx - hx)
    for i in range(n + 1):
        x = hx + i
        y = hy + (ty - hy) * i / max(1, n)
        cv.set(round(x), round(y), line_col)
        if show_teeth and (i % 3 == 1 or (snap and i % 2 == 0)) and 2 < i < n:
            cv.set(round(x), round(y + 1), TOOTH)            # lower teeth showing over the lip
            if snap:
                cv.set(round(x + 1), round(y - 1), TOOTH)    # interlocked
    return cv


def fin(cv, root_a, root_b, tip, col, edge=None, lag=(0.0, 0.0)):
    t = (tip[0] + lag[0], tip[1] + lag[1])
    cv.poly([root_a, t, root_b], col)
    if edge:
        cv.line(round(t[0]), round(t[1]), round(root_b[0]), round(root_b[1]), edge)   # dusky trailing edge
    return t


def body(cv, x0, x1, cy, rad, top, side, belly, hump=0.1, belly_k=0.85, seed=1):
    """Spindle body column by column with countershading: a dark dorsal ridge, the back, a soft
    sheen band, the flank, a crisp wavy countershade line and a pale belly."""
    kk = getattr(cv, "k", 1)
    for X in range(x0 * kk, (x1 + 1) * kk):
        x = (X + 0.5) / kk - 0.5
        t = min(1.0, max(0.0, (x - x0) / max(1, x1 - x0)))
        r = rad(t)
        if r <= 0.2:
            continue
        up = r * (1 + hump * math.sin(t * math.pi))
        dn = r * belly_k
        line = 0.6 + 0.04 * math.sin(x * 0.45) + 0.03 * math.sin(x * 0.13 + 1)
        for Y in range(int(round((cy - up) * kk)), int(round((cy + dn) * kk)) + kk):
            y = (Y + 0.5) / kk - 0.5
            q = (y - (cy - up)) / max(1.0, up + dn)
            if q < 0.07:
                c = top[1]
            elif q < 0.42:
                c = top[2]
            elif q < line:
                c = side[2]
            elif q < line + 0.05:
                c = belly[1]
            elif q < 0.94:
                c = belly[2]
            else:
                c = belly[1]
            cv.pset(X, Y, c)


def mottle(cv, box, cols, n, seed):
    rnd = random.Random(seed)
    x0, y0, x1, y1 = box
    for _ in range(n):
        x, y = rnd.randrange(x0, x1), rnd.randrange(y0, y1)
        p = cv.get(x, y)
        if p[3] and sum(p[:3]) < 520:
            cv.set(x, y, cols[rnd.randrange(len(cols))])


def scar(cv, pts):
    """A healed red scar: a jagged line with a lighter raised edge above it."""
    for (a, b) in zip(pts, pts[1:]):
        cv.line(round(a[0]), round(a[1]) - 1, round(b[0]), round(b[1]) - 1, SCAR_HI)
    for (a, b) in zip(pts, pts[1:]):
        cv.line(round(a[0]), round(a[1]), round(b[0]), round(b[1]), SCAR)


# ---------------------------------------------------------------- bull shark
BULL_SCARS = {
    # one long slash across the flank
    "a": [[(60, 13), (63, 16), (66, 18), (70, 22)]],
    # three: a raked bite behind the dorsal + a nick by the gills
    "b": [[(38, 14), (41, 19)], [(42, 13), (45, 18)], [(46, 13), (49, 18)], [(74, 21), (77, 23)]],
    # one: a hooked scar low on the side + a short one on the back
    "c": [[(52, 23), (56, 21), (60, 22), (63, 20)], [(70, 11), (73, 13)]],
}


def bull_shark(f, scars="a"):
    """Bull shark (~2.8x your length): heavy and deep-bodied, a broad blunt snout, small eyes, a
    tall triangular first dorsal, big pectorals. Slate grey above, a crisp countershade line,
    off-white below, dusky fin tips. Old red scars (BULL_SCARS: one long slash / a raked bite +
    a nick / a hook + a nick). 0-9 swim, 10 open, 11 wide, 12 snap."""
    top = ramp("bs2_top", "#5a6670", dark=3, light=2)
    side = ramp("bs2_side", "#808c94", dark=2, light=2)
    bel = ramp("bs2_belly", "#e4e2d8", dark=2, light=1)
    cv = Canvas(108, 44)
    cy = 20
    bite = f >= SWIM
    stage = f - SWIM if bite else -1
    ph = (f if not bite else 2.5) / SWIM * math.tau
    x0, x1 = 18, 100

    def rad(t):
        if t < 0.6:
            return 1.7 + 8.6 * math.sin(t / 0.6 * math.pi / 2) ** 1.25
        u = (t - 0.6) / 0.4
        return 10.3 * max(0.0, 1 - u ** 1.9) ** 0.62 + 2.0 * u ** 2.5       # broad head, blunt snout

    lag = math.sin(ph - 1.4)                                               # secondary motion
    # far-side pectoral, darker, behind the body
    pa = 0.18 * math.sin(ph + 0.6)
    fin(cv, (73, cy + 4), (65, cy + 5), (63 - 4 * pa, cy + 13 + 3 * pa), top[1])
    # caudal fin: a broad crescent, long upper lobe with a notch near the tip, shorter lower lobe;
    # the lobe tips lag the beat
    cv.poly([(x0 + 3, cy - 2.4), (x0 - 2, cy - 7), (x0 - 8, cy - 12 + lag), (x0 - 15, cy - 18 + 2 * lag),
             (x0 - 13, cy - 14 + 1.6 * lag), (x0 - 11, cy - 13 + 1.4 * lag), (x0 - 7, cy - 7 + 0.6 * lag),
             (x0 - 5, cy - 1), (x0 - 8, cy + 4 - 0.5 * lag), (x0 - 12, cy + 10 - lag), (x0 - 4, cy + 6),
             (x0 + 3, cy + 2.4)], top[2])
    cv.line(x0 - 15, round(cy - 18 + 2 * lag), x0 - 11, round(cy - 13 + 1.4 * lag), top[0])   # dusky tip
    cv.line(x0 - 12, round(cy + 10 - lag), x0 - 8, round(cy + 6), top[0])
    body(cv, x0, x1, cy, rad, top, side, bel, hump=0.14)
    # first dorsal (tip sways), second dorsal, anal, pelvic
    fin(cv, (50, cy - 10), (64, cy - 10), (56 - 1.4 * lag, cy - 24), top[2], edge=top[0])
    fin(cv, (28, cy - 4.5), (33, cy - 4.5), (29 - 0.6 * lag, cy - 9.5), top[2], edge=top[0])
    fin(cv, (30, cy + 3.5), (35, cy + 3.5), (29 + 0.5 * lag, cy + 8), top[2], edge=top[0])
    fin(cv, (41, cy + 6.5), (47, cy + 6.5), (39 - 0.6 * lag, cy + 12), top[2], edge=top[0])
    # near pectoral: a big swept fin that strokes
    pa = 0.2 * math.sin(ph + 0.9)
    pt = fin(cv, (77, cy + 5), (66, cy + 7.5), (61 - 6 * pa, cy + 19 + 4 * pa), top[2], edge=top[0])
    cv.line(76, cy + 6, round(pt[0]) + 1, round(pt[1]) - 1, side[3])         # leading edge catches light
    mottle(cv, (30, cy - 9, 80, cy - 3), [top[1], top[3]], 34, 3)
    for sc in BULL_SCARS[scars]:
        scar(cv, sc)
    for i in range(5):                                                      # gill slits
        x = 76 + i * 2
        cv.line(x, cy - 3, x - 1, cy + 2, top[1])
    for (x, y) in ((92, cy + 1), (95, cy), (93, cy - 2), (90, cy - 1)):
        cv.set(x, y, top[1])                                               # snout pores
    # bite: lunge a touch, jaw drops
    hinge, tip = (84, cy + 6.5), (98, cy + 5)
    swim_warp(cv, ph, 72, 7.5 if not bite else 3.0, 0.085, power=1.5)
    if stage == 0:
        open_jaw(cv, hinge, tip, 0.32)
    elif stage == 1:
        open_jaw(cv, hinge, tip, 0.58, gums=True)
    hd.soft_light(cv)
    cv = shade.outline(cv, darken=3)
    if not bite or stage == 2:
        closed_mouth(cv, hinge, tip, (64, 28, 36), snap=stage == 2)
    cv.set(95, cy + 3, top[0])                                             # nostril
    ex, ey = 89, cy - 3                                                    # small cold eye with a pale rim
    cv.set(ex, ey, (14, 14, 20)); cv.set(ex + 1, ey, (14, 14, 20)); cv.set(ex, ey - 1, (60, 62, 70))
    cv.set(ex + 1, ey - 1, (200, 210, 214))
    if stage == 2:                                                          # the snap: a flick of water at the jaws
        for (x, y) in ((101, cy + 1), (103, cy + 4), (101, cy + 7)):
            cv.set(x, y, (220, 236, 244))
    return cv


# ================================================================ generic spec-driven shark
def _edges(S, x):
    t = min(1.0, max(0.0, (x - S["x0"]) / max(1, S["x1"] - S["x0"])))
    r = S["rad"](t)
    return S["cy"] - r * (1 + S.get("hump", 0.1) * math.sin(t * math.pi)), S["cy"] + r * S.get("belly_k", 0.85)


def _top(S, x):
    return _edges(S, x)[0]


def _bot(S, x):
    return _edges(S, x)[1]


def shark(f, S, swim=SWIM):
    """Draw one frame of a shark from spec S (see the species below). Frames 0..swim-1 swim,
    then BITE jaw frames (open, wide, snap) unless S["bite"] is False; extra frames are handled
    by S["extra"](cv, f, ctx) returning a canvas."""
    cols = S["cols"]
    top = ramp(S["name"] + "_top", cols[0], dark=3, light=2)
    side = ramp(S["name"] + "_side", cols[1], dark=2, light=2)
    bel = ramp(S["name"] + "_belly", cols[2], dark=2, light=1)
    fc = ramp(S["name"] + "_fin", cols[3] if len(cols) > 3 else cols[0], dark=3, light=2)
    cv = Canvas(S["W"], S["H"])
    cy = S["cy"]
    bite = f >= swim
    stage = f - swim if bite else -1
    ph = (f if not bite else swim * 0.25) / swim * math.tau
    lag = math.sin(ph - 1.4)
    ctx = dict(top=top, side=side, bel=bel, fin=fc, cy=cy, ph=ph, lag=lag, f=f, bite=bite, stage=stage, S=S)
    x0, x1 = S["x0"], S["x1"]
    # far pectoral (behind the body)
    if "pect" in S:
        rx, ln, dr = S["pect"]
        pa = 0.18 * math.sin(ph + 0.6)
        fin(cv, (rx - 2, _bot(S, rx - 2) - 1), (rx - 9, _bot(S, rx - 9) - 1),
            (rx - 10 - ln * 0.35 - 3 * pa, _bot(S, rx) + dr * 0.75 + 2 * pa), fc[1])
    # tail
    tl = S["tail"]
    up_l, up_h, lo_l, lo_h = tl["up"][0], tl["up"][1], tl["lo"][0], tl["lo"][1]
    pt, pb = _top(S, x0 + 2), _bot(S, x0 + 2)
    if tl.get("kind") == "thresh":                           # thresher: an upper lobe as long as the body, a whip
        n = 14
        top_pts, bot_pts = [], []
        for i in range(n + 1):
            u = i / n
            x = x0 + 3 - up_l * u
            y = cy - 1.5 - up_h * (u ** 1.6) + lag * 3.0 * math.sin(u * math.pi * 0.9) * u
            w = max(0.9, 4.2 * (1 - u) ** 0.7)          # a broad scythe that narrows to a whip tip
            top_pts.append((x, y - w * 0.55))
            bot_pts.append((x, y + w * 0.45))
        cv.poly(top_pts + bot_pts[::-1], fc[2])
        cv.poly([(x0 + 3, pb), (x0 - 1, cy + 1), (x0 - lo_l, cy + lo_h - lag), (x0 - lo_l * 0.3, cy + lo_h * 0.4)], fc[2])
        for i in range(n - 3, n + 1):
            p = top_pts[i]
            cv.set(round(p[0]), round(p[1]), tl.get("tip", fc[0]))
    elif tl.get("kind") == "long":                           # nurse / horn style: long low upper lobe
        cv.poly([(x0 + 3, pt), (x0 - up_l * 0.5, cy - up_h * 0.7 + lag * 0.6), (x0 - up_l, cy - up_h + lag),
                 (x0 - up_l + 2, cy - up_h + 2.5 + lag), (x0 - up_l * 0.4, cy + 1 + lag * 0.5),
                 (x0 - lo_l, cy + lo_h - lag * 0.5), (x0 - 1, pb + 0.5), (x0 + 3, pb)], fc[2])
    else:                                                    # crescent: long notched upper lobe + lower lobe
        cv.poly([(x0 + 3, pt), (x0 - up_l * 0.15, pt - up_h * 0.3), (x0 - up_l * 0.55, cy - up_h * 0.68 + lag),
                 (x0 - up_l, cy - up_h + 2 * lag), (x0 - up_l * 0.86, cy - up_h * 0.78 + 1.6 * lag),
                 (x0 - up_l * 0.72, cy - up_h * 0.72 + 1.4 * lag), (x0 - up_l * 0.45, cy - up_h * 0.38 + 0.6 * lag),
                 (x0 - up_l * 0.32, cy), (x0 - lo_l * 0.65, cy + lo_h * 0.45 - 0.5 * lag), (x0 - lo_l, cy + lo_h - lag),
                 (x0 - lo_l * 0.35, cy + lo_h * 0.6), (x0 + 3, pb)], fc[2])
        cv.line(round(x0 - up_l), round(cy - up_h + 2 * lag), round(x0 - up_l * 0.72), round(cy - up_h * 0.72 + 1.4 * lag),
                tl.get("tip", fc[0]))
        if tl.get("low_tip"):
            cv.line(round(x0 - lo_l), round(cy + lo_h - lag), round(x0 - lo_l * 0.6), round(cy + lo_h * 0.55), tl["low_tip"])
    body(cv, x0, x1, cy, S["rad"], top, side, bel, hump=S.get("hump", 0.1), belly_k=S.get("belly_k", 0.85))
    # fins on the body
    for key in ("dorsal", "dorsal2"):
        if key in S:
            xa, xb, tx, h = S[key][:4]
            tip_col = S[key][4] if len(S[key]) > 4 else fc[0]
            sway = (1.4 if key == "dorsal" else 0.6) * lag
            t = fin(cv, (xa, _top(S, xa) + 1), (xb, _top(S, xb) + 1), (tx - sway, _top(S, tx) - h), fc[2], edge=fc[0])
            if tip_col != fc[0]:
                cv.poly([(t[0] - 1.6, t[1] + 2.6), t, (t[0] + 1.8, t[1] + 2.8)], tip_col)
    for key in ("anal", "pelvic"):
        if key in S:
            xa, xb, tx, h = S[key][:4]
            fin(cv, (xa, _bot(S, xa) - 1), (xb, _bot(S, xb) - 1), (tx + (0.5 if key == "anal" else -0.6) * lag,
                _bot(S, tx) + h), fc[2], edge=fc[0])
    if "marks" in S:
        S["marks"](cv, ctx)
    if "pect" in S:                                          # near pectoral: strokes
        rx, ln, dr = S["pect"]
        pa = 0.2 * math.sin(ph + 0.9)
        pt_ = fin(cv, (rx, _bot(S, rx) - 1.5), (rx - ln * 0.45, _bot(S, rx - ln * 0.45) - 1),
                  (rx - ln - 5 * pa, _bot(S, rx) + dr + 3 * pa), fc[2], edge=fc[0])
        if "pect_tip" in S:
            cv.poly([(pt_[0] + 1.5, pt_[1] - 2.5), pt_, (pt_[0] + 2.5, pt_[1] - 1)], S["pect_tip"])
        cv.line(round(rx - 1), round(_bot(S, rx)), round(pt_[0]) + 1, round(pt_[1]) - 1, side[3])
    if "gills" in S:
        gx, n, gap, gh = S["gills"]
        for i in range(n):
            x = gx + i * gap
            cv.line(round(x), round(cy - gh * 0.6), round(x - 1), round(cy + gh * 0.4), top[1])
    if "mottle" in S:
        box, n, seed = S["mottle"]
        mottle(cv, box, [top[1], top[3]], n, seed)
    pivot = S.get("pivot", x0 + (x1 - x0) * 0.68)
    swim_warp(cv, ph, pivot, S.get("amp", 5.0) * (0.45 if bite else 1.0), S.get("k", 0.085), power=S.get("power", 1.5))
    hinge, tip = S["jaw"]
    if stage == 0:
        open_jaw(cv, hinge, tip, S.get("open", 0.3), reach=S.get("jaw_reach", 4))
    elif stage == 1:
        open_jaw(cv, hinge, tip, S.get("wide", 0.55), gums=True, reach=S.get("jaw_reach", 4))
    hd.soft_light(cv)
    cv = shade.outline(cv, darken=3)
    if not bite or stage == 2:
        closed_mouth(cv, hinge, tip, S.get("mouth_col", (64, 28, 36)), show_teeth=S.get("show_teeth", True), snap=stage == 2)
    ex, ey = S["eye"]
    ec = S.get("eye_col", (14, 14, 20))
    cv.set(ex, ey, ec); cv.set(ex + 1, ey, (14, 14, 20)); cv.set(ex + 1, ey - 1, (210, 216, 220))
    if S.get("big_eye"):
        cv.set(ex, ey + 1, (14, 14, 20)); cv.set(ex + 1, ey + 1, ec); cv.set(ex - 1, ey, (14, 14, 20))
    if "after" in S:
        S["after"](cv, ctx)
    if stage == 2:
        for (dx, dy) in ((2, -3), (4, 0), (2, 3)):
            cv.set(round(tip[0]) + dx, round(tip[1]) + dy, (220, 236, 244))
    return cv


def frames(S, swim=SWIM, bite=True):
    return [shark(i, S, swim) for i in range(swim + (BITE if bite else 0))]


# ---------------------------------------------------------------- species
def _blunt(peak, tip, at=0.6, p=1.25, q=1.9, e=0.62, base=1.6):
    def rad(t):
        if t < at:
            return base + (peak - base) * math.sin(t / at * math.pi / 2) ** p
        u = (t - at) / (1 - at)
        return peak * max(0.0, 1 - u ** q) ** e + tip * u ** 2.5
    return rad


WHITE_TIP = (246, 248, 246)
BLACK_TIP = (22, 22, 28)


def _whitetip_after(cv, c):
    pass


WHITETIP = dict(
    name="wt2", W=74, H=32, cy=15, x0=13, x1=68, rad=_blunt(6.4, 2.4, at=0.55, q=1.8, e=0.55), hump=0.08,
    cols=("#6a6e70", "#8c9294", "#dcdcd4", "#62686c"),
    tail=dict(up=(11, 12), lo=(7, 6), tip=WHITE_TIP), dorsal=(31, 40, 34, 10, WHITE_TIP), dorsal2=(20, 23, 20, 4),
    anal=(21, 24, 20, 3), pelvic=(27, 31, 26, 4), pect=(48, 12, 9), gills=(49, 5, 1.6, 6),
    jaw=((55, 18.5), (66, 18)), eye=(60, 13), pivot=48, amp=4.4, k=0.11,
    mottle=((20, 9, 52, 14), 12, 4))
# whitetip: slender brownish-grey, a broad blunt flat snout, white tips on the first dorsal and upper tail


def _leadgrey_marks(cv, c):
    S = c["S"]
    for x in range(28, 50):                                  # the pale flank flash running back from the belly
        y = round(c["cy"] + 2.0 - (x - 28) * 0.06)
        if cv.get(x, y)[3]:
            cv.set(x, y, c["bel"][2])
            if x < 44:
                cv.set(x, y - 1, c["bel"][1])


LEAD_GREY = dict(
    name="lg2", W=78, H=32, cy=15, x0=12, x1=72, rad=_blunt(6.0, 0.8, at=0.5, q=1.5, e=0.75), hump=0.1,
    cols=("#3c4448", "#566064", "#d8dad2", "#363e42"),
    tail=dict(up=(12, 13), lo=(8, 8), tip=BLACK_TIP, low_tip=BLACK_TIP),
    dorsal=(32, 42, 36, 11, BLACK_TIP), dorsal2=(20, 23, 20, 4, BLACK_TIP), anal=(22, 25, 21, 3), pelvic=(29, 33, 28, 4),
    pect=(50, 13, 10), pect_tip=BLACK_TIP, gills=(52, 5, 1.6, 6), marks=_leadgrey_marks,
    jaw=((58, 18), (69, 17)), eye=(63, 13), pivot=50, amp=4.6, k=0.105, mottle=((20, 9, 55, 13), 10, 6))
# lead grey: dark slate, a pointed snout, every fin tipped black, a pale flank flash


BLACKTIP = dict(
    name="bt2", W=70, H=30, cy=14, x0=12, x1=65, rad=_blunt(5.8, 1.6, at=0.52, q=1.6, e=0.65), hump=0.08,
    cols=("#8a8478", "#a8a294", "#ecece2", "#7e786c"),
    tail=dict(up=(11, 12), lo=(7, 7), tip=BLACK_TIP, low_tip=BLACK_TIP),
    dorsal=(29, 38, 32, 10, BLACK_TIP), dorsal2=(19, 22, 19, 4, BLACK_TIP), anal=(20, 23, 19, 3), pelvic=(26, 30, 25, 4),
    pect=(46, 12, 9), pect_tip=BLACK_TIP, gills=(48, 5, 1.5, 6), marks=_leadgrey_marks,
    jaw=((52, 17), (63, 16.5)), eye=(57, 12), pivot=45, amp=4.4, k=0.115, mottle=((18, 8, 50, 12), 8, 4))
# blacktip reef: small sandy-grey reef shark, every fin dipped in black, a pale band along the flank


def _lemon_after(cv, c):
    ex, ey = c["S"]["eye"]
    cv.set(ex, ey, (240, 210, 60))                          # the lemon-yellow eye


LEMON = dict(
    name="lm2", W=88, H=36, cy=17, x0=14, x1=82, rad=_blunt(8.4, 3.0, at=0.58, q=2.1, e=0.55), hump=0.1,
    cols=("#a08a4a", "#c4ac62", "#f0e4ae", "#988246"),
    tail=dict(up=(12, 14), lo=(8, 8)), dorsal=(42, 52, 46, 13), dorsal2=(24, 32, 27, 11),     # second dorsal nearly as big
    anal=(26, 31, 25, 4), pelvic=(34, 39, 33, 5), pect=(62, 13, 11), gills=(62, 5, 1.8, 7),
    jaw=((68, 21.5), (80, 20.5)), eye=(73, 15), after=_lemon_after, pivot=60, amp=5.6, k=0.09,
    mottle=((24, 9, 70, 15), 24, 7))
# lemon: sandy yellow-brown, a short broad snout, two near-equal dorsals, yellow eye


def _hammer_blade(cv, c):
    cy = c["cy"]
    hx = 99
    t, s, b = c["top"], c["side"], c["bel"]
    cv.poly([(hx - 7, cy - 4), (hx - 3, cy - 12), (hx + 1, cy - 13), (hx + 2, cy - 11), (hx + 2, cy + 7), (hx + 1, cy + 9),
             (hx - 3, cy + 8), (hx - 7, cy + 3)], t[2])     # the hammer blade, foreshortened
    cv.line(hx + 2, cy - 11, hx + 2, cy + 7, s[3])
    cv.line(hx - 3, cy + 8, hx + 1, cy + 9, b[1])
    cv.line(hx - 3, cy - 12, hx + 1, cy - 13, t[1])


def _hammer_after(cv, c):
    cy = c["cy"]
    hx = 99
    cv.set(hx, cy - 11, (16, 16, 22)); cv.set(hx + 1, cy - 11, (200, 206, 214))   # the eye at the blade tip


HAMMER = dict(
    name="hh2", W=108, H=44, cy=21, x0=18, x1=96, rad=_blunt(9.0, 4.0, at=0.56, q=2.0, e=0.6), hump=0.12,
    cols=("#6e7480", "#929aa4", "#e2e2dc", "#666c78"),
    tail=dict(up=(16, 17), lo=(9, 8)), dorsal=(48, 58, 50, 22), dorsal2=(28, 32, 27, 5),     # towering sickle dorsal
    anal=(30, 35, 28, 6), pelvic=(40, 45, 38, 6), pect=(76, 16, 12), gills=(76, 5, 2, 8),
    jaw=((82, 25.5), (93, 25)), eye=(96, 12), marks=_hammer_blade, after=_hammer_after, jaw_reach=0, pivot=72, amp=6.2, k=0.08,
    mottle=((30, 10, 80, 17), 24, 9))
# hammerhead: long bronze-grey body, a towering sickle first dorsal, the hammer blade at the snout


def _pj_marks(cv, c):
    cy = c["cy"]
    dark = (54, 40, 34)
    for (x, w) in ((46, 3), (32, 3), (21, 2)):              # the harness bands, slanting back
        for y in range(cy - 9, cy + 4):
            for xx in range(x - (y - cy) // 3, x - (y - cy) // 3 + w):
                p = cv.get(xx, y)
                if p[3] and sum(p[:3]) < 560:
                    cv.set(xx, y, dark)
    for (dx, dy) in ((0, 0), (1, 0), (2, 1), (3, 1)):
        cv.set(54 + dx, cy - 3 + dy, dark)                  # the band through the eye


def _pj_after(cv, c):
    cy = c["cy"]
    cv.line(54, cy - 6, 58, cy - 5, c["top"][3])            # the high brow ridge
    cv.set(56, cy - 5, c["top"][4])
    for (x, y) in ((41, cy - 13), (27, cy - 10)):           # dorsal spines
        cv.set(x, y, (236, 228, 206)); cv.set(x, y + 1, (236, 228, 206))


PORT_JACKSON = dict(
    name="pj2", W=68, H=30, cy=15, x0=10, x1=63, rad=_blunt(7.2, 3.6, at=0.62, q=2.8, e=0.5), hump=0.16, belly_k=0.8,
    cols=("#8c8270", "#b6aa92", "#e6dece", "#7a705e"),
    tail=dict(kind="long", up=(12, 6), lo=(6, 4)), dorsal=(37, 44, 39, 7), dorsal2=(24, 29, 25, 6),
    anal=(18, 22, 17, 3), pelvic=(27, 32, 26, 4), pect=(48, 11, 9), gills=(47, 5, 1.4, 5), marks=_pj_marks,
    jaw=((55, 18.5), (62, 18.5)), eye=(56, 13), after=_pj_after, show_teeth=False, pivot=44, amp=3.4, k=0.12,
    open=0.25, wide=0.45)
# port jackson: stout cream-grey horn shark, dark harness bands, high brow ridge, spined dorsals, blunt pig snout


def _nurse_after(cv, c):
    cy = c["cy"]
    cv.line(73, cy + 4, 74, cy + 7, c["top"][0])            # barbels
    cv.line(71, cy + 5, 71, cy + 8, c["top"][0])


NURSE = dict(
    name="ns2", W=82, H=30, cy=16, x0=24, x1=76, rad=_blunt(7.0, 4.4, at=0.62, q=3.0, e=0.5), hump=0.05, belly_k=0.75,
    cols=("#7a5e3c", "#9c7c54", "#d4bc92", "#70563a"),
    tail=dict(kind="long", up=(22, 6), lo=(10, 3)), dorsal=(37, 45, 40, 8), dorsal2=(28, 34, 30, 6),
    anal=(27, 32, 26, 3), pelvic=(37, 42, 36, 4), pect=(61, 13, 9), gills=(62, 5, 1.5, 4),
    jaw=((66, 19), (75, 19)), eye=(70, 14), after=_nurse_after, show_teeth=False, pivot=56, amp=3.6, k=0.09,
    mottle=((30, 11, 66, 18), 30, 12), open=0.25, wide=0.42)
# nurse: tawny, broad flat head, tiny eye, barbels, rounded dorsals set far back, long tail, no lower lobe


def _gs_marks(cv, c):
    cy = c["cy"]
    sc = (140, 130, 118)
    rnd = random.Random(11)
    for _ in range(170):                                    # wrinkled, mottled hide
        x, y = rnd.uniform(24, 138), rnd.uniform(cy - 13, cy + 8)
        p = cv.get(round(x), round(y))
        if p[3]:
            cv.set(round(x), round(y), c["top"][0] if rnd.random() < 0.55 else c["side"][3])
    for (sx, sy, L) in ((58, cy - 6, 9), (84, cy - 3, 12), (96, cy - 8, 7), (40, cy - 2, 6)):   # old pale scars
        for i in range(L):
            cv.set(sx + i, round(sy + math.sin(i * 0.5) * 0.8), sc)


def _gs_after(cv, c):
    cy = c["cy"]
    ex, ey = c["S"]["eye"]
    cv.set(ex, ey, (196, 214, 210), 0.6); cv.set(ex + 1, ey, (150, 176, 176), 0.4)   # clouded, faintly glowing eye
    cv.set(ex, ey - 1, (60, 70, 74))
    for i in range(4):                                      # the copepod trailing from the eye
        cv.set(ex - (i // 2), ey + 1 + i, (226, 222, 200) if i < 2 else (190, 186, 168))


GREENLAND = dict(
    name="gs2", W=152, H=48, cy=23, x0=20, x1=144, rad=_blunt(13.8, 5.0, at=0.58, q=3.0, e=0.5), hump=0.07, belly_k=0.9,
    cols=("#2e2a28", "#4a4440", "#6e665e", "#2a2624"),
    tail=dict(up=(20, 16), lo=(10, 9)), dorsal=(66, 78, 71, 7), dorsal2=(43, 51, 46, 5),    # small dorsals set back
    anal=(38, 44, 37, 4), pelvic=(52, 60, 50, 6), pect=(114, 18, 12), gills=(116, 4, 2, 6), marks=_gs_marks,
    jaw=((122, 29.5), (142, 27.5)), eye=(133, 18), after=_gs_after, pivot=104, amp=7.0, k=0.055, power=1.4,
    open=0.26, wide=0.5)
# greenland: huge dark cigar, small dorsals far back, underslung toothy jaw, clouded eye + copepod, scars


BLUE = (90, 170, 255)


def _ls_after(cv, c):
    cy = c["cy"]
    cv.set(23, cy - 1, (120, 220, 255), 0.9)                 # eye shine
    for x in range(8, 23, 2):                                # belly photophores
        y = cy + 2
        for yy in (y, y + 1):
            if cv.get(x, yy)[3] and cv.get(x, yy + 1)[3]:
                cv.set(x, yy, BLUE, 1.0)
                break
    for x in range(11, 20, 3):                               # flank stripe
        cv.set(x, cy, (80, 160, 240), 0.7)


LANTERN = dict(
    name="ls2", W=32, H=14, cy=6, x0=6, x1=28, rad=_blunt(3.0, 0.4, at=0.5, q=1.4, e=0.8, base=0.8), hump=0.08,
    cols=("#20242e", "#2c3240", "#3a4252", "#1c2028"),
    tail=dict(up=(6, 6), lo=(3, 3)), dorsal=(15, 18, 16, 3, (200, 210, 230)), dorsal2=(10, 12, 10, 2, (200, 210, 230)),
    pelvic=(12, 14, 12, 1.5), pect=(20, 5, 3), jaw=((23, 7.6), (27, 7.2)), eye=(23, 5), big_eye=True,
    after=_ls_after, pivot=18, amp=1.8, k=0.22, open=0.4, wide=0.7)
# lanternshark: tiny slim black shark, pointed snout, white dorsal spines, glowing blue belly lights


def _dog_marks(cv, c):
    for (x, y) in ((12, 9), (15, 11), (18, 8), (21, 10), (24, 8), (27, 10), (30, 8), (10, 11), (16, 9), (33, 9),
                   (20, 12), (26, 12)):
        p = cv.get(x, y)
        if p[3]:
            cv.set(x, y, c["top"][0])                        # catshark spots


DOGFISH = dict(
    name="dg2", W=42, H=18, cy=8, x0=8, x1=38, rad=_blunt(3.6, 1.2, at=0.5, q=1.6, e=0.7, base=1.0), hump=0.06,
    cols=("#b09468", "#c8ac80", "#ecdcbc", "#a08660"),
    tail=dict(kind="long", up=(8, 3), lo=(5, 2)), dorsal=(16, 20, 17, 4), dorsal2=(10, 13, 11, 3),
    anal=(11, 14, 10, 2), pelvic=(17, 20, 16, 2), pect=(28, 6, 5), marks=_dog_marks, gills=(29, 4, 1, 3),
    jaw=((31, 10), (37, 10)), eye=(33, 7), pivot=26, amp=2.4, k=0.2, show_teeth=False)
# dogfish (catshark): slender, sandy, dark-spotted, a long low tail, cat-like eye


# ---------------------------------------------------------------- frilled shark head
FRILL_SWIM = 2


def frilled_head(f):
    """Frilled shark head (its long eel body is drawn in game, frilled_shark.gd): a flat,
    snake-like head with the mouth right at the front, needle-fine trident teeth, a cold silver
    eye and six ruffled dark-red gill frills that ripple, the first one meeting under the throat.
    0-1 swim, 2 open, 3 wide, 4 snap."""
    b = ramp("frill2", "#5a4e44", dark=3, light=2)
    gill = ramp("frill2_gill", "#9a3a3e", dark=2, light=2)
    cv = Canvas(32, 18)
    cy = 9
    bite = f >= FRILL_SWIM
    stage = f - FRILL_SWIM if bite else -1
    for x in range(2, 29):                                       # flat head + neck, joining the body at x=2
        t = (x - 2) / 26
        r = 3.8 - t * 0.6 if t < 0.72 else 3.3 * math.sqrt(max(0.0, 1 - ((t - 0.72) / 0.28) ** 1.6))
        for y in range(round(cy - r), round(cy + r * 0.95) + 1):
            q = (y - (cy - r)) / max(1.0, r * 1.95)
            cv.set(x, y, b[1] if q < 0.15 else b[2] if q < 0.62 else b[4])
    for i in range(6):                                           # the frills, rippling one after another
        x = 5 + i * 2.2
        rip = math.sin(f * 1.9 + i * 0.9) * 0.9
        cv.line(round(x), cy - 4, round(x - 1 + rip * 0.4), round(cy + 4.5 + rip), gill[2] if i % 2 else gill[1])
        cv.set(round(x - 1 + rip * 0.4), round(cy + 5 + rip), gill[3])
        cv.set(round(x + 1), cy - 3, gill[4])
    cv.line(17, cy + 4, 22, cy + 4, gill[1])                     # the first frill meets under the throat
    hinge, tip = (17, cy + 1.2), (29, cy + 0.4)
    if stage == 0:
        open_jaw(cv, hinge, tip, 0.35)
    elif stage == 1:
        open_jaw(cv, hinge, tip, 0.65, gums=True, teeth_k=2.0)
    hd.soft_light(cv)
    cv = shade.outline(cv, darken=3)
    if not bite or stage == 2:
        closed_mouth(cv, hinge, tip, (40, 26, 24), snap=stage == 2)
    cv.set(23, cy - 2, (210, 218, 226)); cv.set(24, cy - 2, (16, 16, 22)); cv.set(24, cy - 3, (240, 244, 248))
    return cv
