"""Parallax background for Arctic Waters (each layer tiles horizontally, 480 wide, 300 tall).

Unlike the other biomes the layers hang from the TOP as well: the frozen surface is a solid
band (world.gd extends it upward with a colour fill) with glaciers hanging from it.
Every glacier is built from STRATA like real glacier ice: white / grey-white / blue-white
firn bands at the top, then the glowing glacial-blue core, darkening to deep blue toward the
keel. Band lines are wavy and tilted per berg, joined with dithered transitions and the odd
dark sediment line. The edges are lit from the upper left, the underside catches the light
coming through the ice, and the upper part is cut by crevasses. Shapes: tabular blocks with
terraced sides, pinnacles, domes and arches.
  arctic_far  : glaciers fading into the water haze, faint layered seabed.
  arctic_mid  : the brightest, most detailed glaciers with a luminous core.
  arctic_near : big dark glaciers framing the view (strata still visible), seabed stones.
  arctic_whale: a colossal whale silhouette that occasionally glides through the far layer.
"""
import math
import random

from pixelkit import Canvas
from pixelkit.catalog import write_manifest

W, H = 480, 300
EXPORT = {"arctic_far": "game/assets/bg/arctic_far.png", "arctic_mid": "game/assets/bg/arctic_mid.png",
          "arctic_near": "game/assets/bg/arctic_near.png", "arctic_whale": "game/assets/bg/arctic_whale.png"}
REVIEW = ["arctic_stack", "arctic_whale"]


# glacier strata, top (snow / firn) to bottom (deep keel). Index 4 is the glowing core band.
STRATA = [(238, 246, 250), (214, 226, 234), (190, 214, 234), (156, 200, 236), (118, 196, 246),
          (92, 160, 218), (66, 124, 188), (46, 92, 156), (32, 64, 118)]
SEDIMENT = (120, 140, 160)
RIM = (170, 230, 255)


def mix(c, d, k):
    return tuple(int(round(a + (b - a) * k)) for a, b in zip(c, d))


def profile(kind, t, rnd_knots):
    """Half-width fraction (0..1) of a glacier at depth fraction t."""
    if kind == "tabular":                               # wide block, irregular terraces, rounded-off base
        k = t * 6
        i = min(5, int(k))
        step = rnd_knots[i] if k - i > 0.25 else rnd_knots[i] + (rnd_knots[max(0, i - 1)] - rnd_knots[i]) * (1 - (k - i) / 0.25)
        base = math.sqrt(max(0.0, 1 - max(0.0, (t - 0.7) / 0.3) ** 2))
        return (1.0 - 0.3 * t) * step * base
    if kind == "pinnacle":
        k = t * 5
        i = min(4, int(k))
        f = rnd_knots[i] + (rnd_knots[i + 1] - rnd_knots[i]) * (k - i)
        return (1 - t) ** 1.1 * f
    if kind == "dome":
        return math.sqrt(max(0.0, 1 - t ** 2.4))
    return 1.0                                          # arch (legs cut in glacier())


def glacier(cv, x, w, depth, seed, kind, fog, fogc, dark=1.0, top=0, shade_to=(0, 0, 0)):
    """Draw one stratified glacier hanging from row `top`."""
    rnd = random.Random(seed)
    knots = [rnd.uniform(0.82, 1.08) for _ in range(7)]
    tilt = rnd.uniform(-0.12, 0.12)
    band_h = max(3.0, depth / rnd.uniform(16.0, 22.0))           # thin strata
    ph = rnd.uniform(0, 6.28)
    sed = {rnd.randrange(2, 8) for _ in range(2)}       # which band lines carry sediment
    cracks = [(x + rnd.uniform(-0.35, 0.35) * w, rnd.uniform(0.18, 0.4) * depth) for _ in range(rnd.randint(1, 3))]
    nz = [rnd.uniform(-1, 1) for _ in range(depth // 5 + 3)]
    nzr = [rnd.uniform(-1, 1) for _ in range(depth // 5 + 3)]

    def noise(arr, y):                                  # smooth 1-D value noise (5-row cells)
        i, f = y // 5, (y % 5) / 5
        f = f * f * (3 - 2 * f)
        return arr[i] + (arr[i + 1] - arr[i]) * f
    mask = {}
    for y in range(depth):
        t = y / depth
        half = w / 2 * profile(kind, t, knots)
        cx = x + math.sin(t * 2.2 + seed) * w * 0.05
        if half < 0.6:
            continue
        jl = noise(nz, y) * w * 0.07 + (1 if y % 7 < 2 and rnd.random() < 0.3 else 0)   # ragged, faceted edges
        jr = noise(nzr, y) * w * 0.07
        for xx in range(int(round(cx - half - jl)), int(round(cx + half + jr)) + 1):
            if kind == "arch":                          # an ice arch: a rounded hole under a bridge
                ay = (t - 0.42) / 0.58
                if ay > 0 and ((xx - cx) / (half * 0.55)) ** 2 + ((1 - ay) * 1.6) ** 2 < 1.0 + 0.6 * ay:
                    continue
                if t > 0.55 and abs(xx - cx) > half * (1.0 - (t - 0.55) * 0.7):
                    continue
            mask[(xx, y)] = (cx, half)
    for (xx, y), (cx, half) in mask.items():
        t = y / depth
        u = (y + math.sin(xx * 0.09 + ph) * band_h * 0.35 + (xx - x) * tilt) / band_h
        band = int(u)
        frac = u - band
        i = min(len(STRATA) - 1, int(t * (len(STRATA) - 0.5) + 0.6 * math.sin(band * 1.7 + seed)))
        i = max(0, i)
        c = STRATA[i]
        if band % 2:                                    # alternating fine layers
            c = mix(c, (255, 255, 255), 0.13)
        nxt = STRATA[min(len(STRATA) - 1, i + 1)]
        if frac > 0.8 and (xx + y) % 2 == 0:            # dithered hand-off to the band below
            c = nxt
        if frac < 0.09 and band in sed:
            c = mix(c, SEDIMENT, 0.55)                  # dark sediment line between strata
        inner = min(abs(xx - cx) / max(1.0, half), 1.0)
        glow = max(0.0, 1 - inner * 1.25) * max(0.0, math.sin(min(1.0, t * 1.4) * math.pi))
        c = mix(c, (150, 226, 255), 0.45 * glow)       # luminous glacial core
        # lighting: upper-left edges bright, right edges and the keel darker, underside rim glows
        left = (xx - 1, y) not in mask
        right = (xx + 1, y) not in mask
        below = (xx, y + 1) not in mask
        if left:
            c = mix(c, (250, 252, 255), 0.45)
        elif right:
            c = mix(c, (20, 40, 80), 0.35)
        if below and y > 3:
            c = RIM if t > 0.3 else mix(c, RIM, 0.5)
        for (kx, ky) in cracks:                         # crevasses in the upper ice
            if y < ky and abs(xx - (kx + (ky - y) * 0.15)) < 0.6 + (ky - y) / ky * 0.8:
                c = mix(c, (60, 100, 150), 0.6)
        c = mix(c, shade_to, 1 - dark)
        c = mix(c, fogc, fog)
        cv.set(xx % W, y + top, c)


def ceiling(cv, base, seed, fog, fogc, dark=1.0, shade_to=(0, 0, 0)):
    """The frozen surface: horizontal strata, snow-white on top to blue at its underside."""
    rnd = random.Random(seed)
    ph = [rnd.uniform(0, 6.28) for _ in range(3)]
    for x in range(W):
        h = base + 3 * math.sin(2 * math.pi * 2 * x / W + ph[0]) + 2 * math.sin(2 * math.pi * 7 * x / W + ph[1])
        for y in range(0, int(h)):
            t = y / max(1, h)
            i = min(5, int(t * 5 + 0.5 * math.sin(x * 0.05 + ph[2])))
            c = STRATA[i] if y < int(h) - 1 else RIM
            if (x + y) % 2 and t * 5 % 1 > 0.85:
                c = STRATA[min(5, i + 1)]
            c = mix(mix(c, shade_to, 1 - dark), fogc, fog)
            cv.set(x, y, c)


def floor(cv, cols, base, amps, seed):
    """Layered seabed: a pale silt top band, then darker sediment below."""
    rnd = random.Random(seed)
    ph = [rnd.uniform(0, 6.28) for _ in amps]
    for x in range(W):
        h = base + sum(a * math.sin(2 * math.pi * k * x / W + p) for (k, a), p in zip(amps, ph))
        y0 = max(0, int(H - h))
        for y in range(y0, H):
            d = y - y0
            c = cols[0] if d < 2 else (cols[1] if d < 6 + int(2 * math.sin(x * 0.07)) else cols[2])
            cv.set(x, y, c)


def specks(cv, n, col, seed):
    rnd = random.Random(seed)
    for _ in range(n):
        x, y = rnd.randrange(W), rnd.randrange(30, H - 40)
        if not cv.px[y, x, 3]:
            cv.set(x, y, col)


def whale():
    """Bowhead-like whale silhouette, 150 px: a vast dark shape for the far distance."""
    cv = Canvas(150, 46)
    col = (14, 28, 48)
    cv.ellipse(70, 22, 52, 14, col)
    cv.ellipse(110, 21, 30, 16, col)                     # huge bowed head
    cv.poly([(20, 20), (4, 12), (0, 8), (10, 20), (0, 32), (4, 30), (20, 25)], col)  # flukes
    cv.ellipse(18, 22, 12, 6, col)
    cv.poly([(92, 30), (104, 44), (110, 42), (100, 30)], col)   # pectoral flipper
    return cv


def build():
    rnd = random.Random(77)
    kinds = ["tabular", "pinnacle", "dome", "arch", "tabular", "pinnacle"]
    # far: hazy, faded into the water
    far_fog = (70, 120, 170)
    far = Canvas(W, H)
    ceiling(far, 14, 1, 0.55, far_fog)
    for i in range(10):
        x = (i * W / 10 + rnd.uniform(-10, 10)) % W
        k = kinds[rnd.randrange(len(kinds))]
        glacier(far, x, rnd.uniform(26, 56), rnd.randint(50, 150), 100 + i, k, 0.55, far_fog, top=8)
    floor(far, [(110, 150, 186), (76, 116, 156), (58, 96, 138)], 28, [(1, 5), (4, 2)], 2)
    specks(far, 50, (170, 210, 235), 3)

    # mid: the brightest, most detailed glaciers
    mid_fog = (40, 80, 130)
    mid = Canvas(W, H)
    ceiling(mid, 18, 4, 0.18, mid_fog)
    for i in range(5):
        x = (i * W / 5 + rnd.uniform(-20, 20)) % W
        k = ["tabular", "pinnacle", "arch", "dome", "tabular"][i]
        glacier(mid, x, rnd.uniform(48, 86), rnd.randint(80, 180), 200 + i, k, 0.18, mid_fog, top=12)
    floor(mid, [(96, 128, 160), (60, 90, 124), (40, 64, 96)], 20, [(2, 4), (6, 2)], 5)
    for i in range(8):                                   # ice blocks and boulders resting on the seabed
        bx, r = rnd.uniform(0, W), rnd.uniform(5, 12)
        ice = rnd.random() < 0.6
        mid.ellipse(bx, H - 20, r, r * 0.7, (120, 170, 214) if ice else (64, 84, 108))
        mid.ellipse(bx - r * 0.3, H - 20 - r * 0.3, r * 0.5, r * 0.3, (180, 216, 240) if ice else (90, 110, 132))

    # near: big dark glaciers, strata still visible
    near_fog = (10, 22, 40)
    near = Canvas(W, H)
    navy = (8, 20, 40)
    ceiling(near, 16, 7, 0.0, near_fog, dark=0.3, shade_to=navy)
    for i in range(3):
        x = (i * W / 3 + rnd.uniform(-30, 30)) % W
        glacier(near, x, rnd.uniform(40, 70), rnd.randint(60, 110), 300 + i, ["pinnacle", "tabular", "dome"][i], 0.0, near_fog,
                dark=0.3, top=10, shade_to=navy)
    floor(near, [(40, 56, 76), (22, 32, 48), (12, 20, 32)], 12, [(3, 5), (7, 2)], 8)

    wh = whale()
    write_manifest("assets/bg/arctic_bg.json", [
        {"name": "arctic_far", "category": "background", "file": "assets/bg/arctic_far.png", "parallax": 0.1,
         "desc": "Arctic Waters far layer: stratified glaciers (white firn to glacial blue) fading into the water haze; faint layered seabed."},
        {"name": "arctic_mid", "category": "background", "file": "assets/bg/arctic_mid.png", "parallax": 0.25,
         "desc": "Arctic Waters mid layer: bright layered glaciers (tabular, pinnacle, arch, dome) with white-to-deep-blue strata, a glowing core, crevasses and light catching their undersides; ice blocks on the seabed."},
        {"name": "arctic_near", "category": "background", "file": "assets/bg/arctic_near.png", "parallax": 0.45,
         "desc": "Arctic Waters near layer: huge dark glaciers framing the top of the view, strata still faintly visible."},
        {"name": "arctic_whale", "category": "background", "file": "assets/bg/arctic_whale.png",
         "desc": "Distant whale silhouette: every minute or two a colossal shape glides slowly through the far layer."}])
    stack = Canvas(W, H)
    stack.px[:, :, :3] = (10, 30, 58)
    stack.px[:, :, 3] = 255
    stack.paste(far, 0, -30)
    stack.paste(wh, 200, 150)
    stack.paste(mid, 0, -10)
    stack.paste(near, 0, 20)
    return {"arctic_far": far, "arctic_mid": mid, "arctic_near": near, "arctic_whale": wh, "arctic_stack": stack}
