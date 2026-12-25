"""Sunfish redo: two species x three sizes x three bite states, plus the true (noon) sun forms.

  sunfish            ocean sunfish (Mola mola): grey back, silver belly, pale yellow mottling,
                     a scalloped clavus (the rippling pseudo-tail)
  bumphead_sunfish   bumphead sunfish (Mola alexandrini): a warmer brown-grey with big white
                     blotches, a bony bump on the forehead and another on the chin, a smooth
                     round-edged clavus and a slightly taller disc

Each keeps the old sunfish's goofy look and swim (big round eye, little gaping beak, fins
sculling in opposition) with more detail: rough skin, fin rays, clavus ossicles, gill
opening, belly wrinkles, the odd parasite scrape.

Sizes: small (x0.65), medium (x1, the old size), large (x1.45). Bites (healed, pale-rimmed shark
bites; real sunfish carry them all their lives): none 70% / bitten 20% (a jagged crescent out of
the back) / double bitten 10% (and a big jagged chunk out of the lower front). The def's `looks` list holds every sheet
with its weight; creature.gd picks one per fish.

True sunfish (noon): each species has its own sun design, always unbitten (bitten sunfish heal for
the minute), every pixel emissive, plus a `sun_corona_<size>.png` sheet of rotating light rays
drawn additively behind it.
"""
import math
import random

import numpy as np

from pixelkit import Canvas, ramp
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag
from art.creatures.fauna import sheet, eye, finish, SWIM

EXPORT = {}
REVIEW = ["sunfish_lineup", "sunfish_true_lineup"]

SIZES = {"small": 0.65, "": 1.0, "large": 1.45}
SIZE_W = {"small": 0.3, "": 0.5, "large": 0.2}
BITES = {"": 0.7, "bitten": 0.2, "bitten2": 0.1}
CORONA_FRAMES = 8


class Sk:
    """Draw medium-size coordinates onto a canvas at scale k (shapes re-rasterised, not resampled)."""

    def __init__(self, cv, k):
        self.cv, self.k = cv, k

    def ellipse(self, cx, cy, rx, ry, c, **kw):
        self.cv.ellipse(cx * self.k, cy * self.k, max(0.6, rx * self.k), max(0.6, ry * self.k), c, **kw)

    def poly(self, pts, c, **kw):
        self.cv.poly([(x * self.k, y * self.k) for x, y in pts], c, **kw)

    def line(self, x0, y0, x1, y1, c):
        k = self.k
        self.cv.line(int(round(x0 * k)), int(round(y0 * k)), int(round(x1 * k)), int(round(y1 * k)), c)

    def set(self, x, y, c, *a):
        self.cv.set(int(round(x * self.k)), int(round(y * self.k)), c, *a)

    def get(self, x, y):
        return self.cv.get(int(round(x * self.k)), int(round(y * self.k)))


LOOK = {
    "sunfish": dict(back="#8e9ca8", belly="#d4dade", fin="#7c8a96", pale="#e8e0b0", skin="#6e7c88",
                    scar="#e6cfc8", bump=False, scallop=True, blotch=26, blotch_big=0,
                    t_back="#ffb020", t_belly="#ffe070", t_fin="#ff9a18", t_pale="#fffbe6", t_mark="#fff8d0"),
    "bumphead_sunfish": dict(back="#8a8476", belly="#d8d4c8", fin="#766e62", pale="#f2eee2", skin="#6c665a",
                             scar="#ecd4c8", bump=True, scallop=False, blotch=14, blotch_big=6,
                             t_back="#ff7a1a", t_belly="#ffc850", t_fin="#ff4a14", t_pale="#fff4d8", t_mark="#ffffff"),
}


def _bite(cv, k, cx, cy, r, ang, scar):
    """A healed shark bite: a scalloped crescent (a few overlapping tooth arcs) cut out of the
    sprite around (cx, cy) in medium coords, its edge rimmed with pale scar tissue."""
    arcs = [(cx + math.cos(ang + a) * r * 0.35, cy + math.sin(ang + a) * r * 0.35, r * (0.62 if a else 0.8))
            for a in (-0.9, -0.45, 0.0, 0.45, 0.9)]
    H, W = cv.px.shape[0] // cv.k, cv.px.shape[1] // cv.k
    cut = np.zeros((H, W), bool)
    X, Y = np.meshgrid(np.arange(W) + 0.5, np.arange(H) + 0.5)
    for j, (ax, ay, ar) in enumerate(arcs):
        dx, dy = X - ax * k, Y - ay * k
        th = np.arctan2(dy, dx)
        teeth = max(7, round(ar * k * 1.3))                  # serrated: a jag per tooth round the arc
        saw = np.abs(((th * teeth / math.tau + j * 0.37) % 1.0) - 0.5) * 2   # 0 at a tooth tip .. 1 between
        cut |= np.hypot(dx, dy) <= ar * k * (0.8 + 0.32 * saw)
    rim = np.zeros_like(cut)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            rim |= np.roll(np.roll(cut, dy, 0), dx, 1)
    for y in range(H):
        for x in range(W):
            if cut[y, x]:
                cv.set(x, y, (0, 0, 0, 0))
            elif rim[y, x] and cv.get(x, y)[3]:
                cv.set(x, y, scar)


def mola(f, sp, k=1.0, bites=0, true=False):
    L = LOOK[sp]
    if true:
        back = ramp(sp + "_t_back", L["t_back"], dark=3, light=2, hue_shift=0.03)
        belly = ramp(sp + "_t_belly", L["t_belly"], dark=1, light=1)
        fin = ramp(sp + "_t_fin", L["t_fin"], dark=2, light=2, hue_shift=0.03)
        pale = ramp(sp + "_t_pale", L["t_pale"], dark=1, light=1)
        skin = ramp(sp + "_t_skin", L["t_fin"], dark=2, light=1)
    else:
        back = ramp(sp + "_back", L["back"], dark=3, light=2)
        belly = ramp(sp + "_belly", L["belly"], dark=1, light=1)
        fin = ramp(sp + "_fin", L["fin"], dark=2, light=2)
        pale = ramp(sp + "_pale", L["pale"], dark=1, light=1)
        skin = ramp(sp + "_skin", L["skin"], dark=1, light=1)
    bump = L["bump"]
    real = Canvas(round(58 * k) + 2, round(84 * k) + 2)
    cv = Sk(real, k)
    cx, cy = 30, 42
    ph = f / SWIM * math.tau
    sw = math.sin(ph)
    disc_ry = 20.5 if bump else 19
    tips = {}
    # fins first (behind the body): dorsal leans back / forward, anal the opposite way
    for sgn, lean in ((-1, sw), (1, -sw)):
        tall = 29 + 4 * abs(math.cos(ph)) + (1.5 if bump else 0)
        tip = (cx - 4 + lean * 9, cy + sgn * tall)
        tips[sgn] = tip
        base0 = (cx - 11, cy + sgn * 12)
        base1 = (cx + 3, cy + sgn * 15)
        cv.poly([base0, tip, base1], fin[2])
        cv.poly([base0, ((base0[0] + tip[0]) / 2 - 1, (base0[1] + tip[1]) / 2), tip], fin[1])   # trailing edge shade
        for t in (0.3, 0.55, 0.8):                                    # fin rays, base to tip
            bx = base0[0] + (base1[0] - base0[0]) * t
            by = base0[1] + (base1[1] - base0[1]) * t
            cv.line(bx, by, bx + (tip[0] - bx) * 0.78, by + (tip[1] - by) * 0.78, fin[1])
        cv.set(tip[0], tip[1], pale[1])
        cv.set(tip[0] + 0.6, tip[1] + sgn * 1.2, pale[0])
    # body disc
    cv.ellipse(cx, cy, 21, disc_ry, back[2])
    cv.ellipse(cx + 1, cy + 7, 18, 10, belly[1])
    cv.ellipse(cx + 2, cy + 10, 14, 6, belly[2])
    if bump:
        cv.ellipse(cx + 11, cy - 14, 8, 4.6, back[2])                  # the forehead bump, swelling out of the disc
        cv.ellipse(cx + 16, cy + 10.5, 3.4, 2.8, belly[1])              # the chin bump
    # clavus: the rippling pseudo-tail along the back edge
    if L["scallop"]:
        for i in range(9):
            yy = cy - 16 + i * 4
            bulge = 4 + 1.5 * math.sin(ph * 2 + i * 0.9)
            cv.ellipse(cx - 20 - bulge * 0.5, yy, bulge, 2.6, fin[2])
            cv.set(cx - 20 - bulge, yy, pale[1])                       # ossicle at each scallop tip
            cv.set(cx - 21, yy + 2, fin[1])                            # the groove between scallops
    else:                                                              # bumphead: one smooth rounded lobe, rippling
        for i in range(36):
            yy = cy - 17 + i
            u = (yy - cy) / 18.0
            bulge = (4.6 + 1.0 * math.sin(ph * 2 + i * 0.25)) * math.sqrt(max(0.0, 1 - u * u))
            cv.line(cx - 19, yy, cx - 19 - bulge, yy, fin[2])
            if i % 4 == 1:
                cv.set(cx - 18.5 - bulge, yy, pale[1])                 # ossicles along the edge
    cv.ellipse(cx - 19, cy, 3, 17, back[2])
    if not true:
        # countershade: a dithered band where the grey back meets the belly
        for x in range(cx - 16, cx + 19):
            yb = cy + 7 - 10 * math.sqrt(max(0.0, 1 - ((x - cx - 1) / 18) ** 2))
            if cv.get(x, yb)[3]:
                cv.set(x, yb, back[1])
        # rough skin: darker grain patches over the back
        rng = random.Random(11 if bump else 7)
        for _ in range(40 if k > 0.8 else 14):
            a, r = rng.uniform(math.pi * 0.95, math.pi * 2.05), rng.uniform(0.25, 0.9)
            x, y = cx - 2 + math.cos(a) * r * 18, cy - 1 + math.sin(a) * r * 16
            if cv.get(x, y)[3]:
                cv.set(x, y, skin[1] if rng.random() < 0.6 else back[1])
        # mottling / blotches
        rng = random.Random(5)
        for _ in range(L["blotch"]):
            a, r = rng.uniform(0, math.tau), rng.uniform(0, 0.85)
            x, y = cx - 3 + math.cos(a) * r * 17, cy + math.sin(a) * r * 15
            col = pale[1] if rng.random() < 0.55 else belly[2]
            cv.set(x, y, col)
            if rng.random() < 0.4:
                cv.set(x + 1, y, col)
        for _ in range(L["blotch_big"]):                                   # bumphead: big white blotches
            a, r = rng.uniform(0, math.tau), rng.uniform(0.2, 0.8)
            x, y = cx - 6 + math.cos(a) * r * 13, cy - 3 + math.sin(a) * r * 12
            if x < cx + 7:
                cv.ellipse(x, y, 1.6, 1.1, pale[1])
        # belly sheen: a faint silver crease low on the belly
        if k > 0.8:
            for x in range(cx - 7, cx + 6):
                if x % 3:
                    cv.set(x, cy + 13.5 + 0.02 * (x - cx) ** 2, belly[2])
        # parasite scrapes (a couple of little pale nicks)
        if k > 0.8:
            for (x, y) in ((cx - 9, cy - 8), (cx - 13, cy + 3)):
                cv.set(x, y, pale[0]); cv.set(x + 1, y, pale[1])
    else:                                                          # the sun: white-hot core -> gold -> fiery rim
        hot = (255, 252, 230)
        for y in range(real.h):
            for x in range(real.w):
                if not real.get(x, y)[3]:
                    continue
                ux, uy = x / k, y / k
                r = math.hypot((ux - cx - 2) / 21, (uy - cy - 1) / (disc_ry + 1))
                if r > 1.05:
                    continue
                if r < 0.32:
                    col = hot
                elif r < 0.55:
                    col = pale[1]
                elif r < 0.74:
                    col = belly[1]
                elif r < 0.9:
                    col = back[3]
                else:
                    col = back[2]
                real.set(x, y, col)
        rng = random.Random(9)
        for _ in range(int(16 * k * k)):                           # sunspot flares on the rim band
            a = rng.uniform(0, math.tau)
            cv.set(cx + 2 + math.cos(a) * 17, cy + 1 + math.sin(a) * 15.5, pale[2])
    # pectoral fin flutter + gill opening
    pf = 2.5 * math.sin(ph * 2)
    cv.ellipse(cx + 6, cy + 3 + pf * 0.6, 3.2, 1.8, belly[0])
    cv.set(cx + 3, cy + 3 + pf * 0.6, fin[1])
    cv.line(cx + 4.5, cy + 2.4 + pf * 0.6, cx + 8, cy + 2.6 + pf * 0.6, belly[1])   # pectoral rays
    cv.line(cx + 10, cy - 1, cx + 10, cy + 3, back[0])                 # gill slit
    cv.line(cx + 11, cy - 1, cx + 11, cy + 2, back[3])                 # its pale rim
    # bites (cut before the outline, so the outline wraps the healed edge)
    if bites >= 1 and not true:
        _bite(real, k, cx - 9, cy - 19, 8.0, -1.9, ramp(sp + "_scar", L["scar"], dark=1, light=1)[1])
    if bites >= 2 and not true:                    # a big chunk out of the lower front, under the face
        _bite(real, k, cx + 17, cy + 15, 14.0, 2.2, ramp(sp + "_scar", L["scar"], dark=1, light=1)[1])
    real = finish(real)
    cv = Sk(real, k)
    # snout: the little beak, gaping
    gape = 1 if f in (1, 2) else 0
    cv.set(cx + 21, cy + 3, back[0]); cv.set(cx + 21, cy + 4 + gape / k, back[0])
    cv.set(cx + 20, cy + 4, pale[0])
    cv.set(cx + 20, cy + 2, pale[1])                                   # beak lip
    eye(real, round((cx + 14) * k), round((cy - 4) * k), big=True)
    if true:                                       # a little sun: the whole fish glows, its markings white-hot
        opaque = real.px[:, :, 3] > 0
        real.emit[opaque] = 0.6
        bright = (real.px[:, :, 0].astype(int) + real.px[:, :, 1] + real.px[:, :, 2]) > 580
        real.emit[bright & opaque] = 1.0
    return real


def corona(f, k, sp_col=((255, 255, 236), (255, 214, 96), (255, 140, 30))):
    """The true sunfish's sun: a soft halo and two rings of tapered light rays (long and short,
    shimmering), turning a little each frame so the sheet loops. Drawn additively in game."""
    R = int(96 * k)
    size = 2 * R + 2
    cv = Canvas(size, size)
    c0 = size / 2
    Y, X = np.mgrid[0:size, 0:size] + 0.5
    dx, dy = X - c0, Y - c0
    r = np.hypot(dx, dy)
    a = np.arctan2(dy, dx)
    n = 14
    turn = f / CORONA_FRAMES * (math.tau / n)
    bayer = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
    dith = np.tile(bayer, (size // 4 + 1, size // 4 + 1))[:size, :size]
    halo = np.clip(1 - (r - R * 0.24) / (R * 0.36), 0, 1) ** 1.6   # starts at the disc's edge: in game the
    halo *= np.clip((r - R * 0.19) / (R * 0.05), 0, 1)           # corona draws over the fish, so its middle is hollow
    rays = np.zeros_like(r)
    for ring, (cnt, reach, width, off) in enumerate(((n, 1.0, 0.11, 0.0), (n, 0.68, 0.08, math.pi / n))):
        for i in range(cnt):
            th = turn * (1 if ring == 0 else -0.6) + off + i * math.tau / cnt
            shimmer = 0.85 + 0.15 * math.sin(f / CORONA_FRAMES * math.tau * 2 + i * 1.7)
            d = np.angle(np.exp(1j * (a - th)))
            L = R * reach * shimmer
            w = width * np.clip(1 - r / L, 0, 1)            # tapers to a point
            body = (np.abs(d) < w) & (r > R * 0.22) & (r < L)
            fade = np.clip(1 - r / L, 0, 1) ** 0.7
            rays = np.maximum(rays, np.where(body, fade * (1 - np.abs(d) / np.maximum(w, 1e-6)) ** 0.5, 0))
    v = np.maximum(halo * 0.85, rays)
    q = np.floor(v * 5 + dith) / 5                          # 5 dithered steps: pixel-art light, no smooth blur
    q = np.clip(q, 0, 1)
    hot, gold, amber = (np.array(c, float) for c in sp_col)
    col = np.where(q[..., None] > 0.6, hot + (gold - hot) * ((1 - q[..., None]) / 0.4),
                   gold + (amber - gold) * ((0.6 - q[..., None]) / 0.6))
    for y in range(size):
        for x in range(size):
            if q[y, x] > 0:
                cv.set(x, y, (int(col[y, x, 0]), int(col[y, x, 1]), int(col[y, x, 2]), int(255 * min(1.0, q[y, x] * 1.1))))
    return cv


def _strip(frames):
    w, h = max(c.w for c in frames), max(c.h for c in frames)
    cv = Canvas(w * len(frames), h)
    for i, c in enumerate(frames):
        cv.paste(c, i * w + (w - c.w) // 2, (h - c.h) // 2)
    return cv


SPECIES = {
    "sunfish": dict(biome="reef", ai="cruise", disposition="friendly", hp=120, speed=9, band="upper",
                    swim_frames=SWIM, fps=4, body=[18, 17], true_damage=600, true_wave=150,
                    desc="Ocean sunfish: rare, enormous and slow, a grey disc sculling its tall fins high in the water "
                         "column with a goofy look on its face. Small, medium or large, and many carry old shark "
                         "bites. At noon (12-1 PM) every sunfish becomes a true sunfish: a blazing golden sun, its "
                         "bites healed, that nothing can hurt. Touch one and it pulses out a huge, fast wave in "
                         "every direction (600 damage)."),
    "bumphead_sunfish": dict(biome="reef", ai="cruise", disposition="friendly", hp=130, speed=9, band="upper",
                             swim_frames=SWIM, fps=4, body=[18, 18], true_damage=600, true_wave=150,
                             desc="Bumphead sunfish: a warmer brown-grey sunfish splashed with white blotches, with "
                                  "a bony bump on its forehead and another on its chin and a smooth round clavus. "
                                  "Small, medium or large, often scarred by old bites. At noon it becomes a true "
                                  "sunfish, a fiery orange sun nothing can hurt; touch it and a huge wave rings out "
                                  "(600 damage)."),
}


def build():
    out, entries = {}, []
    for sk, k in SIZES.items():
        name = "sun_corona" + ("_" + sk if sk else "")
        out[name] = _strip([corona(i, k) for i in range(CORONA_FRAMES)])
        EXPORT[name] = f"game/assets/creatures/{name}.png"
    lineup, tl = [], []
    for sp, extra in SPECIES.items():
        looks = []
        for sk, k in SIZES.items():
            tname = sp + ("_" + sk if sk else "") + "_true"
            out[tname] = sheet([mola(i, sp, k, true=True) for i in range(SWIM)])
            EXPORT[tname] = f"game/assets/creatures/{tname}.png"
            tl.append(out[tname])
            for bi, (bk, bw) in enumerate(BITES.items()):
                name = sp + ("_" + sk if sk else "") + ("_" + bk if bk else "")
                out[name] = sheet([mola(i, sp, k, bites=bi) for i in range(SWIM)])
                EXPORT[name] = f"game/assets/creatures/{name}.png"
                lineup.append(out[name])
                looks.append(dict(file=f"assets/creatures/{name}.png", w=round(SIZE_W[sk] * bw, 3), k=k,
                                  true=f"assets/creatures/{tname}.png",
                                  corona="assets/creatures/sun_corona" + ("_" + sk if sk else "") + ".png"))
        entries.append(dict(name=sp, category="creature", file=f"assets/creatures/{sp}.png", frames=SWIM,
                            behaviour="cruise", true_form=f"assets/creatures/{sp}_true.png",
                            corona="assets/creatures/sun_corona.png", corona_frames=CORONA_FRAMES,
                            looks=looks, **extra))
    write_manifest("assets/creatures/sunfish.json", tag(entries))

    def grid(cvs, cols):
        fw = [c.w // SWIM for c in cvs]
        cw, ch = max(fw) + 4, max(c.h for c in cvs) + 4
        g = Canvas(cw * cols, ch * ((len(cvs) + cols - 1) // cols))
        for i, c in enumerate(cvs):
            f0 = Canvas(c.w // SWIM, c.h)
            f0.px = c.px[:, :(c.w // SWIM) * c.k].copy()
            f0.emit = c.emit[:, :(c.w // SWIM) * c.k].copy()
            g.paste(f0, (i % cols) * cw + 2, (i // cols) * ch + ch - 2 - c.h)
        return g
    out["sunfish_lineup"] = grid(lineup, 9)
    out["sunfish_true_lineup"] = grid(tl, 3)
    return out
