"""Shared helpers for the layered biome backgrounds (reef_bg, kelp_bg, rocky_bg + the hill layers).

Draw every shape of a layer in one `base` colour (wrapping across the 480 px tile edge with
`wrapx`), then `light()` turns the flat silhouettes into lit forms: a vertical gradient (sunlit at
the top, dimmer toward the seabed) in dithered bands, a rim light along every top edge, a softer
left edge and shaded right sides / undersides. Accents (glows, strata, windows) go on afterwards.
"""
import math
import random

import numpy as np

from pixelkit import Canvas
from pixelkit.rig import capsule

W, H = 480, 240


def mix(c, d, k):
    return tuple(int(round(a + (b - a) * k)) for a, b in zip(c, d))


def wrapx(fn, cv, x, *a, **kw):
    """Draws fn(cv, x, ...) and its copies one tile left / right, so shapes cross the seam cleanly."""
    for o in (-W, 0, W):
        fn(cv, x + o, *a, **kw)


def ridge(seed, base, amps):
    """Tiling hill line: heights per column (integer frequencies so the ends meet)."""
    rnd = random.Random(seed)
    ph = [rnd.uniform(0, 2 * math.pi) for _ in amps]
    return [base + sum(a * math.sin(2 * math.pi * k * x / W + p) for (k, a), p in zip(amps, ph)) for x in range(W)]


def hills(cv, hs, col):
    for x, h in enumerate(hs):
        cv.rect(x, max(0, int(H - h)), x, H - 1, col)


def ground_y(hs, x):
    return int(H - hs[int(x) % W])


def light(cv, base, top, bot, rim, shade, bands=7):
    """Recolours every `base` pixel: gradient top->bot (dithered bands), rim light on top edges,
    lighter left edges, shaded right edges and undersides (neighbours wrap horizontally)."""
    px = cv.px
    a = px[:, :, 3] > 0
    m = a & np.all(px[:, :, :3] == np.array(base, np.uint8), axis=2)
    yy, xx = np.mgrid[0:H, 0:W]
    chk = ((xx + yy) % 2) * 0.5
    t = np.clip(np.floor(yy / (H - 1) * bands + chk) / bands, 0, 1)[..., None]
    top_a, bot_a = np.array(top, np.float32), np.array(bot, np.float32)
    grad = top_a + (bot_a - top_a) * t
    up = np.zeros_like(a)
    up[1:] = a[:-1]
    up2 = np.zeros_like(a)
    up2[2:] = a[:-2]
    dn = np.zeros_like(a)
    dn[:-1] = a[1:]
    lf = np.roll(a, 1, axis=1)
    rt = np.roll(a, -1, axis=1)
    rim_a = np.array(rim, np.float32)
    sh_a = np.array(shade, np.float32)
    col = grad.copy()
    edge_l = m & ~lf & dn
    col[edge_l] = grad[edge_l] * 0.55 + rim_a * 0.45
    edge_r = m & ~rt
    col[edge_r] = grad[edge_r] * 0.45 + sh_a * 0.55
    under = m & ~dn
    col[under] = sh_a
    thick = dn & np.roll(dn, 1, axis=1) | dn & np.roll(dn, -1, axis=1)   # a body below: not a 1 px twig
    r2 = m & up & ~up2 & (chk > 0) & thick
    col[r2] = grad[r2] * 0.5 + rim_a * 0.5
    r1 = m & ~up & thick
    col[r1] = rim_a
    thin = m & ~thick
    col[thin] = grad[thin] * 0.85 + sh_a * 0.15            # twigs: just the gradient, a touch darker
    px[m, :3] = np.clip(col[m], 0, 255).astype(np.uint8)
    return cv


def specks(cv, n, col, seed, ymax, only_empty=True):
    rnd = random.Random(seed)
    for _ in range(n):
        x, y = rnd.randrange(W), rnd.randrange(4, ymax)
        if not only_empty or not cv.get(x, y)[3]:
            cv.set(x, y, col)


def dots_on(cv, n, col, seed, test, size=1):
    """Scatter n accents onto opaque pixels that pass test(x, y) (e.g. coral tips, sun flecks)."""
    rnd = random.Random(seed)
    tries = 0
    while n > 0 and tries < n * 60:
        tries += 1
        x, y = rnd.randrange(W), rnd.randrange(H)
        if cv.get(x, y)[3] and test(x, y):
            cv.rect(x, y, x + size - 1, y + size - 1, col)
            n -= 1


def top_edge(cv):
    a = cv.px[:, :, 3] > 0
    return lambda x, y: y > 0 and a[y, x] and not a[y - 1, x]


# ------------------------------------------------------------------ shapes (all single colour)
def kelp(cv, x, ground, h, col, seed, thick=1.0, sway=6.0, leaf=4.0, bladders=True):
    """Giant kelp: wavy stipe, alternating blades, gas bladders."""
    rnd = random.Random(seed)
    ph = rnd.uniform(0, 6)
    prev = (x, ground)
    for i, t in enumerate(range(1, int(h), 2)):
        p = (x + math.sin(t * 0.05 + ph) * sway * t / h, ground - t)
        capsule(cv, prev, p, 0.7 * thick, col)
        if i % 4 == 0 and t > 6:
            side = 1 if (i // 4) % 2 else -1
            L = leaf * thick * rnd.uniform(0.7, 1.3)
            capsule(cv, p, (p[0] + side * L, p[1] - L * 0.5), 0.8 * thick, col)
        if bladders and i % 7 == 3:
            cv.ellipse(p[0], p[1], 1.2 * thick, 1.2 * thick, col)
        prev = p


def bull_kelp(cv, x, ground, h, col, seed, thick=1.0):
    """Bull kelp: a thin whip-like stipe, a round float at the top and long streamers trailing off."""
    rnd = random.Random(seed)
    lean = rnd.uniform(-0.25, 0.25)
    prev = (x, ground)
    for t in range(1, int(h), 2):
        p = (x + lean * t + math.sin(t * 0.04) * 3, ground - t)
        capsule(cv, prev, p, 0.5 * thick, col)
        prev = p
    cv.ellipse(prev[0], prev[1], 2.6 * thick, 2.3 * thick, col)
    for k in range(5):
        L = rnd.uniform(14, 30) * thick
        d = rnd.choice((-1, 1))
        q0 = prev
        for s in range(1, int(L), 2):
            q = (prev[0] + d * s * 0.9, prev[1] + math.sin(s * 0.25 + k) * 2 + s * 0.15 * (k - 2))
            capsule(cv, q0, q, 0.45 * thick, col)
            q0 = q


def feather_kelp(cv, x, ground, h, col, seed, thick=1.0):
    """Feather boa kelp: a strap stipe fringed all the way up with short dense leaves."""
    rnd = random.Random(seed)
    ph = rnd.uniform(0, 6)
    prev = (x, ground)
    for t in range(1, int(h), 2):
        p = (x + math.sin(t * 0.07 + ph) * 4, ground - t)
        capsule(cv, prev, p, 0.6 * thick, col)
        if t % 4 == 1:
            for side in (-1, 1):
                L = 2.5 * thick * (1 - t / h * 0.5)
                cv.line(round(p[0]), round(p[1]), round(p[0] + side * L), round(p[1] - L * 0.4), col)
        prev = p


def sea_palm(cv, x, ground, h, col, seed, thick=1.0):
    """Sea palm: short stout trunk with a crown of drooping fronds."""
    rnd = random.Random(seed)
    top = (x + rnd.uniform(-3, 3), ground - h)
    capsule(cv, (x, ground), top, 1.4 * thick, col)
    for k in range(9):
        a = math.pi * (0.1 + 0.8 * k / 8)
        L = rnd.uniform(8, 14) * thick
        q0 = top
        for s in range(1, int(L)):
            q = (top[0] - math.cos(a) * s, top[1] - math.sin(a) * s * 0.6 + (s / L) ** 2 * L * 0.7)
            capsule(cv, q0, q, 0.5 * thick, col)
            q0 = q


def grass(cv, x0, x1, ground_fn, col, seed, h=6):
    """Eelgrass meadow: short bent blades between x0 and x1."""
    rnd = random.Random(seed)
    for x in range(int(x0), int(x1), 2):
        g = ground_fn(x)
        L = rnd.randint(max(2, h // 2), h)
        bend = rnd.uniform(-0.5, 0.5)
        for s in range(L):
            cv.set(round(x + bend * s * s / L) % W, g - s, col)


def boulder(cv, x, ground, rx, ry, col):
    cv.ellipse(x, ground, rx, ry, col)


def fan(cv, x, ground, r, col, seed):
    """Sea fan: a short trunk splitting into a branching half-disc."""
    rnd = random.Random(seed)

    def br(px, py, a, L, d):
        if d == 0 or L < 2:
            return
        qx, qy = px + math.cos(a) * L, py - math.sin(a) * L
        cv.line(round(px), round(py), round(qx), round(qy), col)
        for s in (-1, 1):
            br(qx, qy, a + s * rnd.uniform(0.25, 0.5), L * 0.72, d - 1)
    cv.rect(int(x), int(ground - r * 0.25), int(x) + 1, int(ground), col)
    for k in range(5):
        br(x, ground - r * 0.25, math.pi * (0.2 + 0.6 * k / 4), r * 0.42, 5)


def brain(cv, x, ground, rx, ry, col):
    cv.ellipse(x, ground, rx, ry, col)


def table(cv, x, ground, w, h, col):
    cv.rect(int(x - 1), int(ground - h), int(x + 1), int(ground), col)
    cv.ellipse(x, ground - h, w, max(2, w * 0.18), col)


def tower(cv, x, ground, w, h, col):
    """Merfolk tower: tapered body, dome, spire."""
    for y in range(int(ground - h), int(ground) + 1):
        t = (ground - y) / h
        half = w / 2 * (1 - 0.25 * t)
        cv.rect(int(x - half), y, int(x + half), y, col)
    d = w / 2 * 0.8
    cv.ellipse(x, ground - h, d, d * 0.9, col)
    cv.rect(int(x), int(ground - h - d * 1.7), int(x), int(ground - h - d * 0.8), col)


def column(cv, x, ground, w, h, col, broken, seed=0):
    rnd = random.Random(seed)
    cv.rect(int(x), int(ground - h), int(x + w - 1), int(ground), col)
    cv.rect(int(x - 1), int(ground - 2), int(x + w), int(ground), col)
    if broken:
        for i in range(w):
            for yy in range(int(ground - h), int(ground - h + rnd.randint(0, 3))):
                cv.set(int(x) + i, yy, None)
    else:
        cv.rect(int(x - 1), int(ground - h - 2), int(x + w), int(ground - h - 1), col)


def arch(cv, cx, ground, r_out, r_in, col, broken=False):
    cy = ground - int(r_out * 0.9)
    for y in range(int(cy - r_out), int(cy) + 1):
        for x in range(int(cx - r_out), int(cx + r_out) + 1):
            d = math.hypot(x - cx, y - cy)
            if r_in <= d <= r_out and not (broken and x > cx + r_in * 0.3 and y < cy - r_in * 0.6):
                cv.set(x, y, col)
    cv.rect(int(cx - r_out), int(cy), int(cx - r_in), int(ground), col)
    cv.rect(int(cx + r_in), int(cy), int(cx + r_out), int(ground), col)


def pillar(cv, x, ground, w, h, col, seed, rough=1.0, broken=False, cap=False):
    """Eroded stone pillar: taper, wobbly sides, flared base, optional broken top / capstone."""
    rnd = random.Random(seed)
    lean = rnd.uniform(-6, 6)
    wob = [rnd.uniform(-1, 1) * rough for _ in range(int(h) // 3 + 2)]
    for y in range(int(ground - h), int(ground) + 1):
        t = (ground - y) / h
        half = w / 2 * (1.0 - 0.22 * t) * (1 + 0.6 * (1 - t) ** 6) + wob[int((ground - y) // 3)] * 0.9
        cx = x + math.sin(t * 2.0 + seed) * rough * 2.5 + t * lean
        cv.rect(int(cx - half), y, int(cx + half), y, col)
    top = int(ground - h)
    if broken:
        for i in range(int(w) + 2):
            for yy in range(top, top + rnd.randint(0, 4)):
                cv.set(int(x - w / 2) + i, yy, None)
    if cap:
        cv.ellipse(x + lean, top, w * 0.85, 3 + w * 0.15, col)


def mesa(cv, x, ground, w, h, col, seed):
    """Flat-topped butte with steep, slightly stepped sides."""
    rnd = random.Random(seed)
    steps = [rnd.uniform(0.9, 1.1) for _ in range(6)]
    for y in range(int(ground - h), int(ground) + 1):
        t = (ground - y) / h
        half = w / 2 * (1 + 0.5 * (1 - t) ** 3) * steps[min(5, int(t * 6))]
        cv.rect(int(x - half), y, int(x + half), y, col)


def rock_arch(cv, x, ground, w, h, col, seed):
    """Natural stone arch: one mass with a rounded opening, thick legs, a thinner uneven span."""
    rnd = random.Random(seed)
    ph = rnd.uniform(0, 6)
    x0 = x - w / 2
    for xx in range(int(x0 - w * 0.12), int(x0 + w * 1.12) + 1):
        t = (xx - x0) / w
        if t < 0 or t > 1:                                     # flared feet
            f = 1 - min(abs(t), abs(t - 1)) / 0.12
            top = ground - h * 0.45 * f
            cv.rect(xx, int(top), xx, int(ground), col)
            continue
        top = ground - h - math.sin(t * math.pi) * h * 0.08 + math.sin(t * 9 + ph) * 1.5
        hole = h * 0.78 * math.sin(t * math.pi) ** 0.55          # the rounded opening
        cv.rect(xx, int(top), xx, int(ground - hole), col)


def strata(cv, col, base_col_test, seed, gap=5):
    """Wavy horizontal layer lines through rock pixels (base_col_test(rgb) says which pixels are rock)."""
    rnd = random.Random(seed)
    ph = [rnd.uniform(0, 6) for _ in range(3)]
    for y in range(H):
        for x in range(W):
            p = cv.get(x, y)
            if not p[3] or not base_col_test(p[:3]):
                continue
            w = y + 1.6 * math.sin(x * 0.05 + ph[0]) + 0.8 * math.sin(x * 0.13 + ph[1])
            if int(w) % gap == 0 and (x * 7 + y) % 5:
                cv.set(x, y, col)


# ------------------------------------------------------------------ seabed critters (drawn after light(), own colours)
def flat(test, half=3):
    """A top-edge test that only passes where the ground runs on (within a pixel) half px each way."""
    return lambda x, y: test(x, y) and all(test((x + d) % W, y) or test((x + d) % W, y - 1) or test((x + d) % W, y + 1)
                                           for d in (-half, half))


def on_tops(cv, n, seed, test, fn, gap=10):
    """Calls fn(x, y) at n random flat top-edge pixels (test from top_edge) at least gap px apart."""
    test = flat(test)
    rnd = random.Random(seed)
    got, tries = [], 0
    while len(got) < n and tries < n * 200:
        tries += 1
        x, y = rnd.randrange(W), rnd.randrange(4, H)
        if cv.get(x, y)[3] and test(x, y) and all(abs(x - gx) > gap or abs(y - gy) > gap for gx, gy in got):
            got.append((x, y))
            fn(x, y, rnd)
    return got


def urchin(cv, x, y, r, col, spine):
    """Long-spined sea urchin sitting on a top edge at (x, y): round test + radiating spines."""
    cy = y - r + 1
    for i in range(14):
        a = -math.pi * (i / 13)                       # upper half fan
        L = r + 2.5 + (i % 3) * 1.5
        ex, ey = x + math.cos(a) * L, cy + math.sin(a) * L
        cv.line(int(round(x)), int(round(cy)), int(round(ex)), int(round(ey)), spine)
    cv.ellipse(int(round(x)), int(round(cy)), r, r * 0.8, col)


def starfish(cv, x, y, r, col):
    """Sea star draped over a ledge edge: five stubby arms seen at a slant."""
    for i in range(5):
        a = -math.pi / 2 + i * 2 * math.pi / 5
        cv.line(x, y - 1, int(round(x + math.cos(a) * r)), int(round(y - 1 + math.sin(a) * r * 0.45)), col)
    cv.rect(x - 1, y - 2, x + 1, y, col)


def crab(cv, x, y, s, col, rnd):
    """Side-on crab: flat shell, claws up, legs to the ground."""
    cv.ellipse(x, y - s, s * 1.6, s * 0.8, col)
    for side in (-1, 1):
        for k in range(3):
            lx = x + side * (s * 0.6 + k * s * 0.5)
            cv.line(int(lx), int(y - s * 0.6), int(lx + side * s * 0.5), y, col)
        cx = int(x + side * s * 1.9)
        cv.line(int(x + side * s), int(y - s), cx, int(y - s * 2.2), col)
        cv.ellipse(cx, int(y - s * 2.4), s * 0.6, s * 0.5, col)


def grouper(cv, x, y, s, col, rnd):
    """Big fish resting on a ledge, side-on (faces a random way)."""
    d = rnd.choice((-1, 1))
    for i in range(int(s * 3)):
        t = i / (s * 3)
        h = s * (min(1, t * 2.5) ** 0.6) * (1 - max(0, t - 0.85) * 3)
        xx = x - d * s * 1.5 + d * i
        cv.rect(int(xx), int(y - 1 - h * 1.6), int(xx), int(y - 1), col)
    tx = x - d * s * 1.5
    poly_fill(cv, [(tx, y - s * 0.9), (tx - d * s * 0.9, y - s * 1.8), (tx - d * s * 0.9, y)], col)


def anemone(cv, x, y, s, col, rnd):
    """Plumose anemone: a stalk and a puffy crown of tentacles."""
    cv.rect(x - 1, int(y - s), x + 1, y, col)
    for i in range(9):
        a = -math.pi * (0.1 + 0.8 * i / 8)
        cv.line(x, int(y - s), int(x + math.cos(a) * s * 0.9), int(y - s + math.sin(a) * s * 0.9), col)


def poly_fill(cv, pts, col):
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    for yy in range(int(min(ys)), int(math.ceil(max(ys))) + 1):
        for xx in range(int(min(xs)), int(math.ceil(max(xs))) + 1):
            inside, j = False, len(pts) - 1
            for i in range(len(pts)):
                xi, yi = pts[i]
                xj, yj = pts[j]
                if (yi > yy + 0.5) != (yj > yy + 0.5) and xx + 0.5 < (xj - xi) * (yy + 0.5 - yi) / (yj - yi + 1e-9) + xi:
                    inside = not inside
                j = i
            if inside:
                cv.set(xx % W, yy, col)
