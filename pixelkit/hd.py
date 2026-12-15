"""HD detail helpers (canvas.K > 1). Every helper is a no-op on a classic 1x canvas, so a
script can call them unconditionally and its 1x output never changes.

They work on physical pixels:
  soft_light(cv)            two-step light / shade bands (the 1x look, with a finer gradient)
  texture(cv, colours, fn)  step the colour of interior pixels picked by fn(X, Y) (scales, rays...)
  scales(cv, colours)       a lattice of fine scale marks on a fish body
  rays(cv, colours)         fin rays (alternate rows / columns a step lighter)
  glint(cv, x, y)           a 1px catch-light in the top-right of logical pixel (x, y) (eyes)
  speckle(cv, colours, n)   scattered lighter / darker single pixels (grain, pores)
"""
import random

from .palette import col, step
from . import shade


def hd(cv):
    return getattr(cv, "k", 1) > 1


def soft_light(cv, direction=(-1, -1), hi=1, lo=1):
    if hd(cv):
        shade.light(cv, direction, hi=hi, lo=lo, depth=2)
    else:
        shade.light(cv, direction, hi=hi, lo=lo)
    return cv


def _set_of(colours):
    return {tuple(col(c)) for c in colours}


def texture(cv, colours, fn, amount=-1, interior=True):
    """Step (by `amount`) every physical pixel whose colour is in `colours` and fn(X, Y)."""
    if not hd(cv):
        return cv
    want = _set_of(colours)
    src = cv.px.copy()
    H, W = src.shape[:2]
    for Y in range(H):
        for X in range(W):
            c = tuple(int(v) for v in src[Y, X])
            if c not in want or not fn(X, Y):
                continue
            if interior and any(not (0 <= X + dx < W and 0 <= Y + dy < H) or src[Y + dy, X + dx, 3] == 0
                                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                continue
            cv.px[Y, X] = col(step(c, amount))
    return cv


def scales(cv, colours, amount=-1):
    """Small offset scale arcs: a darker pixel pair every 4 px, rows shifted by 2."""
    return texture(cv, colours, lambda X, Y: Y % 3 == 0 and X % 4 == (Y // 3 % 2) * 2, amount)


def rays(cv, colours, horizontal=True, amount=1):
    return texture(cv, colours, (lambda X, Y: Y % 2 == 0) if horizontal else (lambda X, Y: X % 2 == 0),
                   amount, interior=False)


def glint(cv, x, y, c=(255, 255, 255)):
    if hd(cv):
        k = cv.k
        cv.pset(x * k + k - 1, y * k, c)
    return cv


def speckle(cv, colours, n=20, seed=0, amount=1):
    if not hd(cv):
        return cv
    rnd = random.Random(seed)
    want = _set_of(colours)
    H, W = cv.px.shape[:2]
    pts = [(X, Y) for Y in range(H) for X in range(W) if tuple(int(v) for v in cv.px[Y, X]) in want]
    for X, Y in rnd.sample(pts, min(n, len(pts))):
        cv.px[Y, X] = col(step(tuple(int(v) for v in cv.px[Y, X]), amount if rnd.random() < 0.5 else -amount))
    return cv


def ramp_shift(cv, rmp, fn, amount=-1, interior=True):
    """Like texture(), but only moves colours along the given ramp (no new colours: safe for
    palette-swapped sheets)."""
    if not hd(cv):
        return cv
    cols = [tuple(col(c)) for c in rmp]
    idx = {c: i for i, c in enumerate(cols)}
    src = cv.px.copy()
    H, W = src.shape[:2]
    for Y in range(H):
        for X in range(W):
            c = tuple(int(v) for v in src[Y, X])
            if c not in idx or not fn(X, Y):
                continue
            if interior and any(not (0 <= X + dx < W and 0 <= Y + dy < H) or src[Y + dy, X + dx, 3] == 0
                                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                continue
            cv.px[Y, X] = cols[max(0, min(len(cols) - 1, idx[c] + amount))]
    return cv


def grain(p, density=0.06, seed=0):
    """Material grain on a physical canvas (any k): interior, non-glowing pixels step one
    shade lighter or darker at random. Used by `py draw.py --hd` for modules with HD_GRAIN."""
    import numpy as np
    rnd = random.Random(seed)
    src = p.px.copy()
    H, W = src.shape[:2]
    a = src[:, :, 3] > 0
    inner = a.copy()
    inner[1:, :] &= a[:-1, :]
    inner[:-1, :] &= a[1:, :]
    inner[:, 1:] &= a[:, :-1]
    inner[:, :-1] &= a[:, 1:]
    inner[0, :] = inner[-1, :] = False
    inner[:, 0] = inner[:, -1] = False
    ys, xs = np.nonzero(inner & (p.emit < 0.3))
    for Y, X in zip(ys, xs):
        if rnd.random() < density:
            c = tuple(int(v) for v in src[Y, X])
            p.px[Y, X] = col(step(c, 1 if rnd.random() < 0.45 else -1))
    return p


def smooth(cv):
    """Scale2x (EPX) on blocky art: every k x k block that is still one flat colour gets its
    corners rounded from its logical neighbours, so stair-step diagonals become clean 1px
    lines. Blocks already holding finer detail are left alone. No-op at 1x (k must be 2)."""
    import numpy as np
    if getattr(cv, "k", 1) != 2:
        return cv
    px, em = cv.px, cv.emit
    H, W = px.shape[0] // 2, px.shape[1] // 2
    tl = px[0::2, 0::2]
    flat = (tl == px[0::2, 1::2]).all(-1) & (tl == px[1::2, 0::2]).all(-1) & (tl == px[1::2, 1::2]).all(-1)
    lg = tl.copy()
    le = em[0::2, 0::2].copy()
    lg[lg[:, :, 3] == 0] = 0                      # every transparent pixel compares equal

    def at(y, x):
        return lg[y, x] if 0 <= y < H and 0 <= x < W else np.zeros(4, lg.dtype)

    def ate(y, x):
        return le[y, x] if 0 <= y < H and 0 <= x < W else 0.0

    eq = lambda a, b: bool((a == b).all())
    out, oe = px.copy(), em.copy()
    for y in range(H):
        for x in range(W):
            if not flat[y, x]:
                continue
            A, B, C, D = at(y - 1, x), at(y, x + 1), at(y, x - 1), at(y + 1, x)
            P = lg[y, x]
            for (dy, dx), (n1, n2, o1, o2, s1, s2) in (
                    ((0, 0), (C, A, D, B, (y, x - 1), (y - 1, x))),
                    ((0, 1), (A, B, C, D, (y - 1, x), (y, x + 1))),
                    ((1, 0), (D, C, B, A, (y + 1, x), (y, x - 1))),
                    ((1, 1), (B, D, A, C, (y, x + 1), (y + 1, x)))):
                if eq(n1, n2) and not eq(n1, o1) and not eq(n2, o2) and not eq(n1, P):
                    out[2 * y + dy, 2 * x + dx] = n1
                    oe[2 * y + dy, 2 * x + dx] = ate(*s1)
    cv.px[:], cv.emit[:] = out, oe
    return cv
