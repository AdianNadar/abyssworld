"""The Reef Colossus (boss, after the Dark Goliath; much harder than the Voltwing) -> parts in
game/assets/creatures/reef_colossus/ + reef_colossus.json.

A giant ancient sea turtle from the Kelp Forest: its shell has become a kelp-forest seabed -
boulders, kelp holdfasts, tall golden kelp with float bladders, algae mats and purple urchins
growing over the scutes. Drawn like the King Crabnaut: separate parts in flat ramp bands
(shade.light from the upper left, dark outline), assembled and animated by reef_colossus.gd.
Every part faces right; pivots are noted per part.
  shell_0..3   the shell and its kelp forest (4 sway frames); origin = centre
  shell_holes  dark openings drawn over the shell when the head and limbs are pulled in
  neck         thick folded neck, pivot at its left (inside the shell)
  head         the skull with brow, glowing eye and hooked upper beak, pivot at its left
  jaw          the lower jaw with a serrated edge, pivot at its left (hinge)
  flipper      the huge front flipper along +x, pivot at its left (shoulder)
  rear         the rear flipper, pivot at its left
  tail         the tail along -x, pivot at its right
  face         the head seen face-on (the flipper slam), origin = centre
Summoned with a Primal Kelp Fruit in the Kelp Forest; reef_colossus.gd.
"""
import math
import random

import numpy as np

from pixelkit import Canvas, ramp, shade
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag

EXPORT = {}
REVIEW = ["reef_colossus_parts", "rc_shell_spin", "primal_kelp", "sweet_leaves_pet"]
DIR = "game/assets/creatures/reef_colossus/"

HIDE = ramp("rc_hide", "#5e5e3a", dark=3, light=3, hue_shift=0.02)     # 0..6 leathery olive-brown
SCUTE = ramp("rc_scute", "#4a4228", dark=3, light=3, hue_shift=0.02)   # 0..6
ROCK = ramp("rc_rock", "#46525a", dark=2, light=3)                     # 0..5 kelp-forest stone
KELP = ramp("rc_kelp", "#8a7a2a", dark=2, light=2)                     # 0..4 golden giant kelp
BLADE = ramp("rc_blade", "#6f9a32", dark=2, light=2)                   # 0..4 green kelp blades
ALGAE = ramp("rc_algae", "#4e7a2e", dark=2, light=2)
URCHIN = ramp("rc_urchin", "#5a2a6a", dark=2, light=2)
BEAK = ramp("rc_beak", "#9a8a5a", dark=3, light=2)                     # 0..5
EYE = (255, 150, 40)
EYE_HOT = (255, 236, 170)


def finish(cv):
    shade.light(cv, (-1, -1), hi=1, lo=1)
    return shade.outline(cv, darken=3)


def _boulder(cv, x, y, rx, ry, rnd):
    cv.ellipse(x, y, rx, ry, ROCK[2])
    cv.ellipse(x - rx * 0.15, y - ry * 0.2, rx * 0.8, ry * 0.65, ROCK[3])
    cv.ellipse(x - rx * 0.35, y - ry * 0.45, rx * 0.35, ry * 0.2, ROCK[4])
    for _ in range(int(rx)):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0.2, 0.85)
        cv.set(round(x + math.cos(a) * rx * d), round(y + math.sin(a) * ry * d), ROCK[1])


def _urchin(cv, x, y, r):
    for k in range(12):
        a = k / 12 * math.tau
        cv.line(round(x), round(y), round(x + math.cos(a) * (r + 3)), round(y + math.sin(a) * (r + 3)), URCHIN[1])
    cv.ellipse(x, y, r, r, URCHIN[2])
    cv.ellipse(x - r * 0.3, y - r * 0.3, r * 0.45, r * 0.4, URCHIN[3])
    cv.set(round(x - r * 0.4), round(y - r * 0.4), URCHIN[4])


def _kelp(cv, x, y, ln, f, phase, rnd):
    """A golden giant kelp: a thick stipe rising from a holdfast, round float bladders and long
    ruffled blades that stream off to the side."""
    for k in range(7):                                         # the holdfast's root tangle
        a = math.pi * (0.05 + 0.9 * k / 6)
        cv.line(round(x), round(y), round(x + math.cos(a) * 8), round(y + math.sin(a) * 3), KELP[0])
    px, py = x, y
    for t in range(1, ln):
        u = t / ln
        nx = x + math.sin(u * 2.4 + f * 0.9 + phase) * u * 12
        ny = y - t
        cv.line(round(px), round(py), round(nx), round(ny), KELP[2])
        cv.set(round(nx) - 1, round(ny), KELP[3])
        cv.set(round(nx) + 1, round(ny), KELP[1])
        if t % 12 == 6:                                         # a bladder and its blade
            sd = 1 if (t // 12) % 2 else -1
            cv.ellipse(nx + sd * 3, ny, 2.5, 2.5, KELP[3])
            cv.set(round(nx + sd * 3) - 1, round(ny) - 1, KELP[4])
            for k in range(18):
                bx = nx + sd * (5 + k)
                by = ny - k * 0.9 + math.sin(k * 0.6 + f + phase) * 1.5
                w = 2.6 * math.sin((k + 1) / 19 * math.pi) + 0.6
                for j in range(-round(w), round(w) + 1):
                    cv.set(round(bx), round(by + j), BLADE[3] if j < 0 else (BLADE[2] if j < round(w) else BLADE[1]))
                if k % 3 == 0:
                    cv.set(round(bx), round(by - w) - 1, BLADE[4])
        px, py = nx, ny


# ---------------------------------------------------------------- drawing helpers
class _T:
    """Draws through a transform: p -> at + rot(ang) * ((p - piv) * k). Lets a part written in its
    own coordinates be re-rasterised smaller and at any angle (true pixel art at every frame,
    never a rotated bitmap). Ellipses keep their axes (fine for the small turns used here)."""
    def __init__(self, cv, k=1.0, ang=0.0, piv=(0, 0), at=(0, 0)):
        self.cv, self.k, self.piv, self.at = cv, k, piv, at
        self.ca, self.sa = math.cos(ang), math.sin(ang)

    def m(self, x, y):
        u, v = (x - self.piv[0]) * self.k, (y - self.piv[1]) * self.k
        return self.at[0] + self.ca * u - self.sa * v, self.at[1] + self.sa * u + self.ca * v

    def set(self, x, y, c, emit=None):
        X, Y = self.m(x, y)
        if emit is None:
            self.cv.set(round(X), round(Y), c)
        else:
            self.cv.set(round(X), round(Y), c, emit=emit)

    def get(self, x, y):
        X, Y = self.m(x, y)
        return self.cv.get(round(X), round(Y))

    def line(self, x0, y0, x1, y1, c):
        a, b = self.m(x0, y0), self.m(x1, y1)
        self.cv.line(round(a[0]), round(a[1]), round(b[0]), round(b[1]), c)

    def ellipse(self, cx, cy, rx, ry, c, emit=None):
        X, Y = self.m(cx, cy)
        if emit is None:
            self.cv.ellipse(X, Y, max(0.6, rx * self.k), max(0.6, ry * self.k), c)
        else:
            self.cv.ellipse(X, Y, max(0.6, rx * self.k), max(0.6, ry * self.k), c, emit=emit)

    def poly(self, pts, c):
        self.cv.poly([self.m(x, y) for x, y in pts], c)


def _boulder(cv, x, y, rx, ry, rnd):
    cv.ellipse(x, y, rx, ry, ROCK[1])
    cv.ellipse(x - rx * 0.1, y - ry * 0.15, rx * 0.88, ry * 0.75, ROCK[2])
    cv.ellipse(x - rx * 0.25, y - ry * 0.35, rx * 0.55, ry * 0.4, ROCK[3])
    cv.ellipse(x - rx * 0.4, y - ry * 0.5, rx * 0.2, ry * 0.15, ROCK[4])
    for _ in range(int(rx * 1.5)):                               # pitted stone
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0.2, 0.85)
        cv.set(round(x + math.cos(a) * rx * d), round(y + math.sin(a) * ry * d), ROCK[0] if rnd.random() < 0.5 else ROCK[1])
    for k in range(int(rx)):                                     # an algae fringe at its foot
        cv.set(round(x - rx + k * 2), round(y + ry * 0.7), ALGAE[2 if k % 2 else 3])


def _urchin(cv, x, y, r):
    for k in range(10):
        a = k / 10 * math.tau
        cv.line(round(x), round(y), round(x + math.cos(a) * (r + 2)), round(y + math.sin(a) * (r + 2)), URCHIN[1])
    cv.ellipse(x, y, r, r, URCHIN[2])
    cv.set(round(x) - 1, round(y) - 1, URCHIN[4])


def _kelp(cv, x, y, ln, f, phase, lean=0.0):
    """A golden giant kelp: a stipe rising from a holdfast, float bladders and ruffled blades
    streaming off to alternate sides. `lean` bends it (the spin flings it sideways)."""
    for k in range(5):                                         # the holdfast's root tangle
        a = math.pi * (0.05 + 0.9 * k / 4)
        cv.line(round(x), round(y), round(x + math.cos(a) * 5), round(y + math.sin(a) * 2), KELP[0])
    px, py = x, y
    for t in range(1, ln):
        u = t / ln
        nx = x + math.sin(u * 2.4 + f * 0.9 + phase) * u * 8 + lean * u * u * ln * 0.8
        ny = y - t * (1.0 - abs(lean) * 0.35 * u)
        cv.line(round(px), round(py), round(nx), round(ny), KELP[2])
        cv.set(round(nx) - 1, round(ny), KELP[3])
        if t % 9 == 5:                                          # a bladder and its blade
            sd = 1 if (t // 9) % 2 else -1
            cv.ellipse(nx + sd * 2, ny, 1.6, 1.6, KELP[3])
            cv.set(round(nx + sd * 2), round(ny) - 1, KELP[4])
            for k in range(12):
                bx = nx + sd * (3 + k) + lean * k * 0.6
                by = ny - k * 0.8 + math.sin(k * 0.7 + f + phase) * 1.2
                w = 1.9 * math.sin((k + 1) / 13 * math.pi) + 0.4
                for j in range(-round(w), round(w) + 1):
                    cv.set(round(bx), round(by + j), BLADE[3] if j < 0 else (BLADE[2] if j < round(w) else BLADE[1]))
                if k % 3 == 0:
                    cv.set(round(bx), round(by - w) - 1, BLADE[4])
        px, py = nx, ny


# ---------------------------------------------------------------- shell (a real 3-D carapace)
# The shell is a half-ellipsoid (A long, B wide, H tall) covered in faceted pyramid scutes (a
# ridged keel down the middle, costals on the sides, serrated marginals round the rim), ray-cast
# pixel by pixel and lit from the upper left in flat ramp bands. The same model, turned about
# its vertical axis, gives the spin frames - so the spin is drawn, never a rotated bitmap.
A_, B_, H_ = 98.0, 74.0, 62.0
SW, SH = 236, 180
SCX, SCY = 118, 128                  # the rim centre inside the shell canvas
E0 = 0.2                            # latitude where the marginal band ends and the top plates begin
PLAST = ramp("rc_plast", "#8a7c4a", dark=3, light=2)
SPIN_N = 16


def _hash(a, b):
    v = np.sin(a * 12.9898 + b * 78.233) * 43758.5453
    return v - np.floor(v)


def _field(X, Y, Z):
    """Inside test + scute info at body points (px; X forward, Y toward the far side, Z up)."""
    xn, yn, zn = X / A_, Y / B_, Z / H_
    r = np.sqrt(xn * xn + yn * yn + zn * zn) + 1e-9
    rho = np.sqrt(xn * xn + yn * yn) + 1e-9
    e = np.arctan2(zn, rho)
    phi = np.arctan2(yn, xn)
    dx, dy = xn / r, yn / r
    top = e >= E0
    u, w = dx / math.cos(E0), dy / math.cos(E0)
    vert = top & (np.abs(w) < 0.3)
    # cell coords per band
    cu_v = (u + 1) / 2 * 5
    cu_c = (u + 1) / 2 * 4
    cu_m = (phi + math.pi) / math.tau * 26
    du = np.where(vert, cu_v - np.floor(cu_v) - 0.5, np.where(top, cu_c - np.floor(cu_c) - 0.5, cu_m - np.floor(cu_m) - 0.5))
    dv = np.where(vert, w / 0.6, np.where(top, (np.abs(w) - 0.3) / 0.7 - 0.5, (E0 - e) / (E0 + 0.16) - 0.5))
    cell = np.where(vert, np.floor(cu_v), np.where(top, np.floor(cu_c) + 10 * np.sign(w), np.floor(cu_m) + 40))
    # keel knobs sit toward the rear of each plate (snapping-turtle style)
    knob = np.where(vert, 0.14, np.where(top, 0.08, 0.0))
    mm = np.maximum(np.abs(du - knob), np.abs(dv))
    m = np.maximum(np.abs(du), np.abs(dv))
    peak = np.where(vert, 0.13, np.where(top, 0.075, 0.045))
    bump = peak * np.clip(1 - 2 * mm, 0, 1) ** 1.2
    seam = m > 0.43
    bump = np.where(seam, -0.015, bump)
    zone = np.where(vert, 1, np.where(top, 2, 0))
    # the rim: flat at the front, sawtooth teeth hanging down at the back
    rear = np.clip((-dx - 0.25) / 0.5, 0, 1)
    floor = -(0.07 + rear * 0.16 * np.clip(1 - 2 * np.abs(du), 0, 1)) * H_
    inside = (r <= 1 + bump) & (Z >= floor) & ((zone > 0) | (Z >= floor))
    pl = (Z < -0.07 * H_) & (Z >= -0.17 * H_) & ((X / (A_ * 0.86)) ** 2 + (Y / (B_ * 0.84)) ** 2 <= 1)
    return inside | pl, dict(r=r, bump=bump, seam=seam, zone=zone, m=m, cell=cell, e=e, phi=phi, plast=pl & ~inside)


def _sdf(X, Y, Z):
    inside, i = _field(X, Y, Z)
    return i["r"] - (1 + i["bump"])


def _render_shell(theta):
    """Ray-cast the carapace at turn angle theta -> (Canvas, depth map)."""
    xs = np.arange(SW) - SCX
    zs = SCY - np.arange(SH)
    gx, gz = np.meshgrid(xs.astype(float), zs.astype(float))
    ct, st = math.cos(theta), math.sin(theta)
    R = max(A_, B_) * 1.2
    hit = np.full(gx.shape, np.nan)
    box = (np.abs(gx) <= R) & (gz <= H_ * 1.2) & (gz >= -0.3 * H_)
    for t in np.arange(-R, R, 1.0):
        todo = box & np.isnan(hit)
        if not todo.any():
            break
        X = gx * ct + t * st
        Y = -gx * st + t * ct
        ins, _ = _field(X, Y, gz)
        hit[todo & ins] = t
    got = ~np.isnan(hit)
    lo = np.where(got, hit - 1.0, 0.0)
    hi = np.where(got, hit, 0.0)
    for _ in range(6):                                          # refine the surface depth
        mid = (lo + hi) / 2
        ins, _ = _field(gx * ct + mid * st, -gx * st + mid * ct, gz)
        hi = np.where(ins, mid, hi)
        lo = np.where(ins, lo, mid)
    t = hi
    X, Y, Z = gx * ct + t * st, -gx * st + t * ct, gz
    _, info = _field(X, Y, Z)
    h = 0.6                                                     # normals from the field
    nX = _sdf(X + h, Y, Z) - _sdf(X - h, Y, Z)
    nY = _sdf(X, Y + h, Z) - _sdf(X, Y - h, Z)
    nZ = _sdf(X, Y, Z + h) - _sdf(X, Y, Z - h)
    pl = info["plast"]
    nX = np.where(pl, 0.0, nX)
    nY = np.where(pl, -1.0 * ct * 0 + (-st * 0) - 1.0, nY)
    nZ = np.where(pl, -0.3, nZ)
    vx = nX * ct - nY * st                                      # into view space (x right, z up, t away)
    vt = nX * st + nY * ct
    vz = nZ
    nl = np.sqrt(vx * vx + vt * vt + vz * vz) + 1e-9
    L = np.array([-0.55, 0.7, -0.45])
    L = L / np.linalg.norm(L)
    lam = (vx * L[0] + vz * L[1] + vt * L[2]) / nl
    idx = np.clip(np.round(1.0 + (lam + 0.1) * 3.4), 1, 5).astype(int)
    m, seam, zone, e = info["m"], info["seam"], info["zone"], info["e"]
    ring = (np.floor(m * 9) % 2 == 1) & (m > 0.18) & ~seam
    idx = np.where(ring & (idx > 1), idx - 1, idx)
    idx = idx + np.where(_hash(info["cell"], 3.1) > 0.7, -1, 0)
    pit = _hash(np.round(info["phi"] * 60), np.round(e * 60)) > 0.9
    idx = np.where(pit, idx - 1, idx)
    idx = np.where(seam, 0, idx)
    idx = np.clip(idx, 0, 6)
    n1 = _hash(np.round(info["phi"] * 9), np.round(e * 9))
    algae = ((e > 0.9) & (n1 > 0.62)) | (seam & (e > E0) & (_hash(np.round(info["phi"] * 30), np.round(e * 30)) > 0.55))
    cv = Canvas(SW, SH)
    for yy, xx in zip(*np.nonzero(got)):
        if pl[yy, xx]:
            c = PLAST[int(np.clip(np.round(1.5 + lam[yy, xx] * 2.0), 1, 4))]
            if (xx - SCX) % 23 == 0:
                c = PLAST[1]
        elif algae[yy, xx] and not seam[yy, xx]:
            c = ALGAE[int(np.clip(idx[yy, xx] - 1, 1, 4))]
        elif algae[yy, xx]:
            c = ALGAE[1]
        else:
            c = SCUTE[int(idx[yy, xx])]
        cv.set(int(xx), int(yy), c)
    depth = np.where(got, t, np.inf)
    return cv, depth


def _top_point(u, w, theta):
    """Screen point + depth of the shell's upper surface above top-down spot (u, w) (-1..1)."""
    X, Y = u * A_ * 0.8, w * B_ * 0.8
    Z = H_ * math.sqrt(max(0.0, 1 - (X / A_) ** 2 - (Y / B_) ** 2)) + 3
    ct, st = math.cos(theta), math.sin(theta)
    return SCX + X * ct - Y * st, SCY - Z, X * st + Y * ct


# the kelp forest on its back: (u, w) top-down spots
BOULDERS = [(-0.55, -0.15, 9), (-0.2, 0.25, 12), (0.1, -0.2, 8), (0.4, 0.15, 10), (0.62, -0.25, 6), (-0.8, 0.3, 6)]
URCHINS = [(-0.4, -0.35), (0.25, -0.4), (0.75, 0.05)]
KELPS = [(-0.68, -0.05, 40, 0.0), (-0.3, -0.3, 58, 1.3), (0.05, 0.3, 48, 2.6), (0.35, -0.1, 62, 0.7), (0.7, 0.35, 36, 1.9)]
HOLES = [(1.0, 0.0, 0.0, 17, True), (-1.0, 0.0, 0.0, 7, False), (0.62, -0.78, -0.02, 8, False), (0.62, 0.78, -0.02, 8, False),
         (-0.7, -0.72, -0.02, 6, False), (-0.7, 0.72, -0.02, 6, False)]


def shell(f, theta=0.0, holes=False, spin=0.0):
    rnd = random.Random(11)
    base, depth = _render_shell(theta)
    back, front = Canvas(SW, SH), Canvas(SW, SH)
    items = []
    for (u, w, rr) in BOULDERS:
        items.append(("b", u, w, rr))
    for (u, w) in URCHINS:
        items.append(("u", u, w, 3))
    for it in items:
        x, y, d = _top_point(it[1], it[2], theta)
        tgt = back if d > 4 else front
        if it[0] == "b":
            _boulder(tgt, x, y, it[3] * 1.1, it[3] * 0.75, rnd)
        else:
            _urchin(tgt, x, y, it[3])
    if holes:                                                   # arched openings in the rim it pulled into
        ct, st = math.cos(theta), math.sin(theta)
        cut = Canvas(SW, SH)
        carve = Canvas(SW, SH)
        for (hx, hy, hz, r, eyes) in HOLES:
            X, Y = hx * A_ * (0.9 if eyes else 0.97), hy * B_ * 0.97
            x, nd = SCX + X * ct - Y * st, hx * st + hy * ct
            if nd > 0.3:                                        # on the far side: hidden
                continue
            face = min(1.0, max(0.25, -nd + 0.45))
            if eyes:                                            # the head opening: a big arch, like a real shell
                face = max(face, 0.75)
            rx, ry = max(2.0, r * face), r * (1.05 if eyes else 0.95)
            yb = SCY + 4                                        # the rim's lower edge
            if eyes:                                            # the head opening: carved out side-on, dark when it faces you
                if nd > -0.35:
                    carve.ellipse(x, yb, rx, ry, (255, 0, 255))
                else:
                    cut.ellipse(x, yb, rx, ry, (12, 10, 8))
                    cut.ellipse(x, yb - ry * 0.6, rx * 0.8, ry * 0.3, (24, 20, 14))
                continue
            cut.ellipse(x, yb, rx + 1, ry + 1, SCUTE[4])          # the arch's worn lip
            cut.ellipse(x, yb, rx, ry, (18, 15, 10))
            cut.ellipse(x, yb - ry * 0.35, rx * 0.7, ry * 0.4, (30, 26, 18))
            cut.ellipse(x, yb + 1, rx * 0.75, ry * 0.45, HIDE[1])   # the pulled-in limb skin
            cut.ellipse(x - rx * 0.15, yb, rx * 0.45, ry * 0.2, HIDE[2])
        m = base.px[:, :, 3] > 0
        cm = cut.px[:, :, 3] > 0
        sel = m & cm
        base.px[sel] = cut.px[sel]
        base.emit[sel] = cut.emit[sel]
        gone = carve.px[:, :, 3] > 0
        base.px[gone] = 0
        base.emit[gone] = 0
        near = np.zeros_like(gone)                              # strip slivers left round the cut
        ys, xs = np.nonzero(gone)
        if len(ys):
            near[max(0, ys.min() - 4):ys.max() + 5, max(0, xs.min() - 4):xs.max() + 5] = True
        for _ in range(3):
            op = base.px[:, :, 3] > 0
            nb = np.zeros(op.shape, int)
            for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
                nb += np.roll(np.roll(op, dy, 0), dx, 1)
            thin = op & near & (nb <= 1)
            base.px[thin] = 0
    cv = Canvas(SW, SH)
    cv.paste(back, 0, 0)
    cv.paste(base, 0, 0)
    cv.paste(front, 0, 0)
    cv = shade.outline(cv, darken=3)
    ks = []
    for (u, w, ln, ph) in KELPS:
        x, y, d = _top_point(u, w, theta)
        ks.append((d, x, y, ln, ph))
    for d, x, y, ln, ph in sorted(ks, reverse=True):            # far kelp first
        _kelp(cv, x, y + 2, ln, f, ph, lean=spin)
    cv = shade.outline(cv, darken=3)
    return _fit(cv, SW, SH)


def _fit(cv, w, h):
    """outline() pads by 1 when a shape touches the edge: crop back so frames keep their size."""
    if cv.w == w and cv.h == h:
        return cv
    out = Canvas(w, h)
    out.paste(cv, -(cv.w - w) // 2, -(cv.h - h) // 2)
    return out


# ---------------------------------------------------------------- head + jaw (frames by jaw opening)
K = 0.7                              # the whole boss is drawn at 70% of the first draft
HW, HH = 86, 86
HP = (6, 36)                         # the head pivot (neck join) inside a head frame
HEAD_FRAMES = 5


def _head_draw(cv):
    """Side-on skull, facing right, in its own coords (pivot (2, 34))."""
    skull = [(2, 22), (14, 8), (40, 2), (64, 6), (80, 18), (84, 34), (76, 46), (44, 52), (10, 50), (2, 40)]
    cv.poly(skull, HIDE[3])
    cv.poly([(6, 24), (18, 12), (40, 6), (62, 10), (74, 20), (40, 24), (10, 30)], HIDE[4])     # lit crown
    for j, (x, y, r) in enumerate(((22, 14, 6), (36, 10, 7), (52, 12, 6), (30, 22, 5), (46, 22, 6), (62, 20, 4))):
        cv.ellipse(x, y, r, r * 0.6, HIDE[5] if j % 2 else HIDE[4])                          # crown scales
        cv.line(x - r + 1, round(y + r * 0.6), x + r - 1, round(y + r * 0.6), HIDE[1])
    cv.poly([(34, 26), (72, 22), (74, 30), (40, 34)], HIDE[1])                                # the brow ridge
    cv.line(34, 25, 72, 21, HIDE[5])
    cv.ellipse(58, 34, 7, 5.5, (20, 12, 8))                                                  # eye socket
    cv.ellipse(58, 34, 5, 3.5, EYE, emit=1.0)
    cv.line(58, 31, 58, 37, (70, 20, 6))
    cv.set(56, 32, EYE_HOT, emit=1.0)
    rnd = random.Random(8)
    for _ in range(70):                                         # warts
        x, y = rnd.randint(4, 80), rnd.randint(8, 50)
        if cv.get(x, y)[3] and not (50 < x < 66 and 28 < y < 40):
            cv.set(x, y, HIDE[1] if rnd.random() < 0.6 else HIDE[5])
    cv.line(16, 30, 34, 46, HIDE[6])                                                         # old scars
    cv.line(17, 31, 35, 47, HIDE[1])
    beak = [(64, 26), (82, 24), (92, 34), (94, 44), (90, 52), (86, 46), (80, 42), (64, 44)]   # hooked upper beak
    cv.poly(beak, BEAK[3])
    cv.poly([(66, 28), (82, 26), (90, 34), (80, 34), (66, 34)], BEAK[4])
    cv.line(82, 24, 92, 34, BEAK[5])
    cv.poly([(88, 44), (94, 44), (90, 52)], BEAK[1])
    for k in range(5):                                          # serrated cutting edge
        cv.set(66 + k * 5, 44, BEAK[0])
    cv.ellipse(80, 30, 1.5, 1, (24, 18, 10))                    # nostril


def _jaw_draw(cv):
    """The lower jaw in its own coords, hinge at (2, 6)."""
    cv.poly([(2, 2), (64, 4), (76, 6), (70, 15), (40, 20), (4, 16)], HIDE[2])
    cv.poly([(4, 3), (64, 5), (72, 7), (40, 9), (6, 8)], HIDE[3])
    cv.poly([(40, 4), (64, 4), (76, 6), (70, 12), (42, 9)], BEAK[3])
    cv.poly([(4, 8), (60, 9), (50, 12), (8, 12)], (70, 22, 26))   # the gullet lining, seen when it gapes
    for k in range(6):
        cv.set(42 + k * 5, 3, BEAK[5])


def head_frame(j):
    """Head + lower jaw with the jaw open by j (0..1): the skull tips up a little, the jaw drops."""
    jc = Canvas(HW, HH)
    hinge = (HP[0] + 12 * K, HP[1] + 12 * K)
    _jaw_draw(_T(jc, K, j * 0.65, (2, 6), hinge))
    jc = _fit(finish(jc), HW, HH)
    hc = Canvas(HW, HH)
    _head_draw(_T(hc, K, -j * 0.22, (2, 34), HP))
    hc = _fit(finish(hc), HW, HH)
    out = Canvas(HW, HH)
    out.paste(jc, 0, 0)
    out.paste(hc, 0, 0)
    return out


# ---------------------------------------------------------------- neck
NW, NH = 56, 50
NP = (2, 26)                         # pivot (inside the shell)


def neck():
    """A short, massive neck of loose wrinkled hide: folds hanging in curved creases, a pale
    throat, and conical tubercles along the top (it emerges from under the shell's rim)."""
    cv = Canvas(NW, NH)
    top = lambda x: 6 + x * 0.1
    bot = lambda x: 46 - x * 0.16
    for x in range(2, 52):
        for y in range(round(top(x)), round(bot(x))):
            v = (y - top(x)) / (bot(x) - top(x))
            c = HIDE[3] if v < 0.15 else (HIDE[2] if v < 0.6 else (HIDE[1] if v < 0.82 else PLAST[1]))
            cv.set(x, y, c)
    for i in range(6):                                          # curved skin folds
        x0 = 8 + i * 7
        for y in range(round(top(x0)) + 2, round(bot(x0)) - 1):
            v = (y - top(x0)) / (bot(x0) - top(x0))
            dx = round(math.sin(v * math.pi) * 3)
            cv.set(x0 + dx, y, HIDE[1])
            cv.set(x0 + dx, y, HIDE[0])
            cv.set(x0 + dx + 1, y, HIDE[3] if v < 0.5 else HIDE[2])
    for x in range(4, 50, 3):                                   # throat creases
        cv.set(x, round(bot(x)) - 2, PLAST[1])
    rnd = random.Random(5)
    for x in (12, 26, 40):                                      # a few warty tubercles on top
        y = round(top(x)) + 2
        cv.ellipse(x, y, 2.2, 1.6, HIDE[4])
        cv.set(x - 1, y - 1, HIDE[5])
    for _ in range(50):
        x, y = rnd.randint(4, 50), rnd.randint(8, 32)
        if cv.get(x, y)[3]:
            cv.set(x, y, HIDE[1] if rnd.random() < 0.7 else HIDE[5])
    return _fit(finish(cv), NW, NH)


# ---------------------------------------------------------------- limbs (frames by angle)
FLIP_L, FLIP_W = 84, 28
REAR_L, REAR_W = 46, 17
FLIP_A = (-1.5, 0.1, 27)             # first angle, step, frames
REAR_A = (0.3, 0.1, 13)
TAIL_A = (-0.2, 0.05, 9)


def _paddle(cv, L, W, claws):
    """A sea-turtle flipper along +x from the shoulder (0, 0): a rounded root, the blade widest a
    third out and swept back to a point in a gentle curve. Three bands (lit leading edge, hide,
    shaded trailing edge), a row of plates along the leading edge, a few spots, one claw."""
    wd = lambda u: W * (0.4 + 0.6 * math.sin(math.pi / 2 * min(1.0, u / 0.4))) * max(0.0, 1 - u ** 1.7) ** 0.75 + 0.6
    bend = lambda u: W * 0.35 * u * u                           # the blade sweeps back (down) toward the tip
    N = 40
    lead = [(u * L, bend(u) - wd(u) * 0.22) for u in (i / N for i in range(N + 1))]
    trail = [(u * L, bend(u) + wd(u) * 0.78) for u in (i / N for i in range(N + 1))]
    cv.ellipse(1, bend(0) + W * 0.04, W * 0.22, W * 0.24, HIDE[2])   # the rounded shoulder
    cv.poly(lead + trail[::-1], HIDE[3])
    mid = [(x, (yl + yt) / 2 - 1) for (x, yl), (_, yt) in zip(lead, trail)]
    cv.poly(lead + mid[::-1], HIDE[4])                          # the lit upper half
    tr2 = [(x, yt - max(1.0, (yt - ym) * 0.35)) for (x, yt), (_, ym) in zip(trail, mid)]
    cv.poly(tr2 + trail[::-1], HIDE[2])                         # the shaded trailing edge
    for (x0, y0), (x1, y1) in zip(lead, lead[1:]):              # the lit leading edge
        cv.line(x0, y0 + 1, x1, y1 + 1, HIDE[5])
    for k in range(6):                                          # plates along the leading edge
        u = 0.12 + k * 0.12
        w = wd(u)
        x, y = u * L, bend(u) - w * 0.22 + 2.5
        pw = max(1.5, 4.5 * (1 - u))
        cv.poly([(x - pw, y), (x, y - 1), (x + pw, y), (x + pw * 0.6, y + 2), (x - pw * 0.6, y + 2)], HIDE[5])
        cv.line(x - pw * 0.6, y + 2, x + pw * 0.6, y + 2, HIDE[2])
    rnd = random.Random(L)
    for _ in range(int(L / 6)):                                 # mottled spots on the blade
        u = rnd.uniform(0.1, 0.75)
        y = bend(u) + rnd.uniform(-0.1, 0.4) * wd(u)
        cv.set(u * L, y, HIDE[1] if rnd.random() < 0.6 else HIDE[4])
    for c in range(claws):                                      # a hooked claw on the leading edge
        u = 0.38 + c * 0.14
        x, y = u * L, bend(u) - wd(u) * 0.22
        for k in range(4):
            cv.set(x + k, y - 1 - k * 0.6 + k * k * 0.2, BEAK[4] if k < 2 else BEAK[2])


def paddle_frames(L, W, claws, spec):
    a0, st, n = spec
    S = 2 * (L + 6)
    out = Canvas(S * n, S)
    for i in range(n):
        c = Canvas(S, S)
        _paddle(_T(c, 1.0, a0 + i * st, (0, 0), (S / 2, S / 2)), L, W, claws)
        out.paste(_fit(finish(c), S, S), i * S, 0)
    return out, S


def _tail_draw(cv):
    cv.poly([(0, -6), (0, 6), (-18, 4), (-30, 0), (-18, -3)], HIDE[2])
    cv.poly([(0, -5), (-18, -2), (-28, 0), (0, 0)], HIDE[3])
    for k in range(3):
        cv.set(-5 - k * 7, -3 + k, HIDE[5])
        cv.set(-5 - k * 7, -2 + k, HIDE[1])


def tail_frames():
    a0, st, n = TAIL_A
    S = 70
    out = Canvas(S * n, S)
    for i in range(n):
        c = Canvas(S, S)
        _tail_draw(_T(c, 1.0, a0 + i * st, (0, 0), (S / 2, S / 2)))
        out.paste(_fit(finish(c), S, S), i * S, 0)
    return out, S


BARB_N, BARB_S = 16, 36


def kelp_barb(ang):
    """A barbed kelp blade spat by the Colossus (one frame per heading): a thick golden-green
    blade with a dark-red hooked tip and thorns down both edges."""
    cv = Canvas(BARB_S, BARB_S)
    t = _T(cv, 1.0, ang, (0, 0), (BARB_S / 2, BARB_S / 2))
    L = 15
    up = [(x, -3.4 * math.sin(math.pi * (x + L) / (2 * L + 1)) - 0.5) for x in range(-L, L + 1)]
    dn = [(x, 3.4 * math.sin(math.pi * (x + L) / (2 * L + 1)) + 0.5) for x in range(-L, L + 1)]
    t.poly(up + dn[::-1], BLADE[2])
    t.poly(up + [(x, 0) for x, _ in up[::-1]], BLADE[3])
    t.line(-L, 0, L - 2, 0, KELP[3])                           # the midrib
    for x in range(-L + 3, L - 2, 4):                           # thorns on both edges
        t.poly([(x, -3.2), (x + 2, -3.2), (x - 1, -6.5)], PK[3])
        t.poly([(x + 2, 3.2), (x + 4, 3.2), (x + 1, 6.5)], PK[2])
    t.poly([(L - 4, -2.6), (L + 4, 0), (L - 4, 2.6)], PK[3])         # the hooked tip
    t.set(L + 2, 0, PK[4])
    return _fit(finish(cv), BARB_S, BARB_S)


PK = ramp("primal_kelp", "#7a1e2a", dark=3, light=2)      # 0..5 dark red
FRUIT = ramp("primal_fruit", "#e0403a", dark=2, light=3)   # 0..5


def primal_kelp(f):
    """Primal Kelp: a huge, fat, dark-red kelp (24 x 112) with broad ruffled blades and one
    glowing reddish fruit hanging near the top. Frames sway."""
    W, H = 30, 112
    cv = Canvas(W, H)
    base = W // 2
    for y in range(H - 1, 4, -1):
        t = (H - 1 - y) / H
        sway = math.sin(t * 3.2 + f * 1.1) * 4.0 * t
        x = base + sway
        for dx in range(-2, 3):                             # a thick stipe
            cv.set(round(x + dx), y, PK[2] if abs(dx) < 2 else PK[1])
        if y % 9 == 0 and y < H - 8:                        # broad blades alternating sides
            side = 1 if (y // 9) % 2 else -1
            for k in range(14):
                bx = x + side * (2 + k)
                by = y - k * 0.6 + math.sin(k * 0.9 + f) * 1.2
                hw = 3.5 * math.sin(k / 13 * math.pi) + 0.8
                for j in range(-round(hw), round(hw) + 1):
                    cv.set(round(bx), round(by + j), PK[3] if j < 0 else PK[2])
                cv.set(round(bx), round(by - hw), PK[4])
    fx, fy = base + math.sin(3.0 + f * 1.1) * 3.0 + 4, 22
    cv.line(round(fx - 3), fy - 6, round(fx), fy - 2, PK[1])
    cv.ellipse(fx, fy, 4.5, 5.5, FRUIT[2])
    cv.ellipse(fx - 1, fy - 1, 2.5, 3, FRUIT[4])
    cv.set(round(fx) - 1, fy - 2, FRUIT[5], emit=1.0)
    for y in range(fy - 5, fy + 6):
        for x in range(round(fx) - 5, round(fx) + 6):
            if cv.get(x, y)[3] and cv.get(x, y)[:3] in (tuple(FRUIT[2]), tuple(FRUIT[4])):
                cv.emit[y, x] = 0.6
    return shade.outline(cv, darken=3)


TSHELL = ramp("pet_turtle", "#b8483a", dark=2, light=2)    # 0..4 reddish
TSKIN = ramp("pet_turtle_skin", "#7aa05a", dark=2, light=2)


def baby_turtle(f, ground):
    """Sweet Leaves: a reddish baby sea turtle in a black cap and little round glasses.
    Swimming frames paddle; ground frames sit with flippers tucked."""
    cv = Canvas(20, 14)
    ph = f / 4 * math.tau
    cy = 8
    if not ground:
        fa = math.sin(ph) * 3
        cv.poly([(9, cy + 1), (14, cy + 4 + fa), (11, cy + 4 + fa)], TSKIN[2])     # front flipper
        cv.poly([(4, cy + 1), (1, cy + 3 - fa * 0.5), (3, cy + 4 - fa * 0.5)], TSKIN[1])
    else:
        cv.poly([(10, cy + 2), (13, cy + 4), (10, cy + 4)], TSKIN[2])
        cv.poly([(4, cy + 2), (2, cy + 4), (5, cy + 4)], TSKIN[1])
    cv.ellipse(8, cy, 6, 4, TSHELL[2])                       # shell
    cv.ellipse(7, cy - 1, 4, 2, TSHELL[3])
    for x in (5, 8, 11):
        cv.set(x, cy - 1, TSHELL[0])
    cv.line(2, cy + 3, 14, cy + 3, TSKIN[1])
    hy = cy - 2 + (0 if ground else round(math.sin(ph) * 0.6))
    cv.ellipse(15, hy, 3, 2.5, TSKIN[2])                     # head
    cv.line(13, hy - 3, 18, hy - 3, (24, 24, 30))            # black cap + brim
    cv.line(14, hy - 4, 17, hy - 4, (24, 24, 30))
    cv.line(17, hy - 2, 19, hy - 2, (24, 24, 30))
    cv.set(15, hy, (30, 30, 36))                             # glasses: two dark rims and a bridge
    cv.set(17, hy, (30, 30, 36))
    cv.set(16, hy, (60, 60, 70))
    cv.set(15, hy - 1, (200, 230, 255))
    cv.set(17, hy - 1, (200, 230, 255))
    cv.set(18, hy + 1, TSKIN[0])
    return shade.outline(cv, darken=3)



# rig: offsets from the shell's rim centre (SCX, SCY), shared with reef_colossus.gd via the manifest
RIG = {"tail": [-96, 6], "neck": [70, -10], "head": [118, -10], "flipper": [54, 10], "rear": [-64, 10],
       "flipper_far": [42, 4], "rear_far": [-54, 5]}


def _ang_i(spec, a):
    a0, st, n = spec
    return max(0, min(n - 1, round((a - a0) / st)))


def _cell(sheet, S, i):
    c = Canvas(S, S)
    c.paste(sheet, -i * S, 0)
    return c


def _pose(p, f=0, flip=0.3, rear=0.8, jaw=0, tucked=-1):
    W, H = 360, 230
    cv = Canvas(W, H)
    ox, oy = 120, 140                       # where the shell's rim centre goes
    at = lambda k: (ox + RIG[k][0], oy + RIG[k][1])
    put = lambda c, xy, piv: cv.paste(c, round(xy[0] - piv[0]), round(xy[1] - piv[1]))
    if tucked >= 0:
        put(_cell(p["shell_spin"], SW, tucked), (ox, oy), (SCX, SCY))
        return cv
    FS, RS = p["_fs"], p["_rs"]
    dim = lambda c: _dim(c)
    put(dim(_cell(p["flipper"], FS, _ang_i(FLIP_A, flip - 0.5))), at("flipper_far"), (FS / 2, FS / 2))
    put(dim(_cell(p["rear"], RS, _ang_i(REAR_A, rear + 0.3))), at("rear_far"), (RS / 2, RS / 2))
    put(p["neck"], at("neck"), NP)
    put(p[f"shell_{f % 4}"], (ox, oy), (SCX, SCY))
    put(_cell(p["tail"], p["_ts"], _ang_i(TAIL_A, 0.0)), at("tail"), (p["_ts"] / 2, p["_ts"] / 2))
    hc = Canvas(HW, HH)
    hc.paste(p["head"], -jaw * HW, 0)
    put(hc, at("head"), HP)
    put(_cell(p["flipper"], FS, _ang_i(FLIP_A, flip)), at("flipper"), (FS / 2, FS / 2))
    put(_cell(p["rear"], RS, _ang_i(REAR_A, rear)), at("rear"), (RS / 2, RS / 2))
    return cv


def _dim(c):
    c = c.copy()
    c.px[:, :, :3] = (c.px[:, :, :3].astype(float) * 0.7).astype(np.uint8)
    return c


def _parts():
    p = {f"shell_{i}": shell(i) for i in range(4)}
    spin = Canvas(SW * SPIN_N, SH)
    for i in range(SPIN_N):
        spin.paste(shell(i % 4, theta=i / SPIN_N * math.tau, holes=True, spin=0.0), i * SW, 0)
    p["shell_spin"] = spin
    heads = Canvas(HW * HEAD_FRAMES, HH)
    for i in range(HEAD_FRAMES):
        heads.paste(head_frame(i / (HEAD_FRAMES - 1)), i * HW, 0)
    p["head"] = heads
    p["neck"] = neck()
    p["flipper"], p["_fs"] = paddle_frames(FLIP_L, FLIP_W, 1, FLIP_A)
    p["rear"], p["_rs"] = paddle_frames(REAR_L, REAR_W, 0, REAR_A)
    p["tail"], p["_ts"] = tail_frames()
    return p


SIZE = 0.5                           # the whole boss is exported at half the drawn size (_half)


def _half(cv):
    """Halves a canvas, pixel-art style: each 2x2 block becomes one pixel, opaque when at least two
    of its four are; its colour is the one most of them share, ties going to the darkest (so the
    outline survives). Glow takes the block's brightest."""
    px = cv.px
    H, W = px.shape[0] // 2 * 2, px.shape[1] // 2 * 2
    b = px[:H, :W].reshape(H // 2, 2, W // 2, 2, 4).transpose(0, 2, 1, 3, 4).reshape(H // 2, W // 2, 4, 4)
    op = b[..., 3] > 0
    rgb = b[..., :3].astype(np.int32)
    eq = (rgb[:, :, :, None, :] == rgb[:, :, None, :, :]).all(-1) & op[:, :, :, None] & op[:, :, None, :]
    lum = rgb.sum(-1)
    score = np.where(op, eq.sum(-1) * 1000 - lum, -10 ** 9)
    pick = score.argmax(-1)
    out = np.take_along_axis(b, pick[..., None, None], 2)[:, :, 0, :].copy()
    out[op.sum(-1) < 2] = 0
    em = cv.emit[:H, :W].reshape(H // 2, 2, W // 2, 2).max(axis=(1, 3))
    em[op.sum(-1) < 2] = 0
    c = Canvas(W // 2, H // 2)
    c.px[:] = out
    c.emit[:] = em
    return c


def _hv(v):
    return [round(float(x) * SIZE) for x in v]


def build():
    p = _parts()
    out = {}
    poses = [_pose(p, 0, 0.2, 0.8), _pose(p, 2, 0.9, 1.1, jaw=2), _pose(p, 1, -1.4, 0.6, jaw=4),
             _pose(p, 0, tucked=0), _pose(p, 0, tucked=3), _pose(p, 0, tucked=6)]
    poses = [_half(c) for c in poses]
    for k, cv in p.items():
        if k.startswith("_"):
            continue
        EXPORT[f"rc_{k}"] = DIR + f"{k}.png"
        out[f"rc_{k}"] = _half(cv)
    rev = Canvas(180 * 2, 115 * 3)
    for i, c in enumerate(poses):
        rev.paste(c, (i % 2) * 180, (i // 2) * 115)
    out["reef_colossus_parts"] = rev
    barbs = Canvas(BARB_S * BARB_N, BARB_S)
    for i in range(BARB_N):
        barbs.paste(kelp_barb(i / BARB_N * math.tau), i * BARB_S, 0)
    EXPORT["rc_barb"] = DIR + "barb.png"
    out["rc_barb"] = barbs
    EXPORT["rc_assembled"] = DIR + "assembled.png"
    out["rc_assembled"] = poses[0]
    entry = dict(name="reef_colossus", category="creature", file="assets/creatures/reef_colossus/assembled.png", frames=1,
                 parts="assets/creatures/reef_colossus/", rig={k: _hv(v) for k, v in RIG.items()},
                 shell_centre=_hv([SCX, SCY]), spin_frames=SPIN_N,
                 head_frames=HEAD_FRAMES, head_pivot=_hv(HP), neck_pivot=_hv(NP),
                 flipper_frames=list(FLIP_A), rear_frames=list(REAR_A), tail_frames=list(TAIL_A),
                 head_pt=_hv([34, -4]), mouth_pt=_hv([62, 8]), tail_pt=_hv([-22, 0]),
                 behaviour="reef_colossus", ai="reef_colossus", disposition="hostile", boss=True,
                 boss_n=6, title="The Reef Colossus", biome="kelp", hp=14000, speed=47, boost_speed=255,
                 contact_damage=60, spin_damage=80, spin_speed=230, bounce_damage=85, slam_damage=90,
                 slam_radius=255, wave_damage=50, wave_radius=94, plant_damage=40, plants=6, plants2=9, plant_bursts=2, barb_frames=BARB_N, suck_pull=160, suck_speed=145, bite_damage=110,
                 phase2=0.35, head_r=12, tail_r=7, neck_bite_damage=70, neck_reach=34,
                 found="Summoned with a Primal Kelp Fruit in the Kelp Forest (after the Dark Goliath)",
                 drops=[["verdant_shell", 1.0, 20, 27], ["colossus_trophy", 1.0, 1, 1]],
                 chance_drops=[["sweet_leaves", 0.5, 1], ["kelp_gun", 0.5, 1]], only_drops=True,
                 desc="The Reef Colossus: a sea turtle so ancient a kelp forest grows on its shell. Every part of it can be hurt, "
                      "but tucked in its shell it takes only a tenth of the damage. Get too close and its neck shoots "
                      "out for a snapping bite. It pulls into its shell and spins along the seabed at you, or "
                      "ricochets off the floor and walls, every impact a shockwave; it rears up, raises its front "
                      "flippers and slams out a huge shockwave; it boosts straight at you, spits bursts of barbed "
                      "kelp blades, and charges with its jaws agape, sucking you in for a crushing bite. Below 35% health it is faster and spits more.")
    write_manifest("assets/creatures/reef_colossus.json", tag([entry]))
    kelp = Canvas(30 * 4, 112)
    for i in range(4):
        kelp.paste(primal_kelp(i), i * 30, 0)
    EXPORT["primal_kelp"] = "game/assets/decor/primal_kelp.png"
    pet = Canvas(20 * 6, 14)
    for i in range(4):
        pet.paste(baby_turtle(i, False), i * 20, 0)
    for i in range(2):
        pet.paste(baby_turtle(i, True), (4 + i) * 20, 0)
    EXPORT["sweet_leaves_pet"] = "game/assets/creatures/sweet_leaves_pet.png"
    out.update(primal_kelp=kelp, sweet_leaves_pet=pet)
    return out
