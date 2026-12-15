"""Shading helpers: outlines, directional light, rim light, dithering.

All operations read from a snapshot and write the result, so they never
cascade into themselves.
"""
import numpy as np

from .palette import col, step, ramp_of, OUTLINE

N4 = [(0, -1), (1, 0), (0, 1), (-1, 0)]
N8 = N4 + [(1, 1), (1, -1), (-1, 1), (-1, -1)]


def _lum(c):
    return 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]


def outline(cv, color=None, darken=3, diagonal=False, skip_emissive=False):
    """Add a 1px outline OUTSIDE the shape. color=None -> a darkened version of the
    neighbouring pixel's colour (coloured outlines, Terraria-style). color='ink' ->
    the global near-black. Grows the canvas by 1px if the shape touches an edge,
    so always use the return value: cv = shade.outline(cv)."""
    a = cv.opaque
    if a[0].any() or a[-1].any() or a[:, 0].any() or a[:, -1].any():
        cv = cv.pad(1)
    src = cv.copy()
    nbs = N8 if diagonal else N4
    for y in range(cv.h):
        for x in range(cv.w):
            if src.px[y, x, 3]:
                continue
            found = []
            for dx, dy in nbs:
                nx, ny = x + dx, y + dy
                if src.inb(nx, ny) and src.px[ny, nx, 3]:
                    if skip_emissive and src.emit[ny, nx] > 0.5:
                        continue
                    found.append(src.get(nx, ny))
            if not found:
                continue
            if color == "ink":
                c = OUTLINE
            elif color is not None:
                c = col(color)
            else:
                c = min((step(f, -darken) for f in found), key=_lum)
            cv.set(x, y, c, 0.0)
    return cv


def _edge_mask(src, dx, dy, by_ramp):
    """True where an opaque pixel's neighbour at (x+dx, y+dy) is empty (or another material)."""
    h, w = src.h, src.w
    a = src.opaque
    pad = np.zeros((h + 2, w + 2), bool)
    pad[1:-1, 1:-1] = a
    nb = pad[1 + dy:1 + dy + h, 1 + dx:1 + dx + w]
    edge = a & ~nb
    if by_ramp:
        for y in range(h):
            for x in range(w):
                if a[y, x] and not edge[y, x]:
                    nx, ny = x + dx, y + dy
                    if src.inb(nx, ny):
                        r1, r2 = ramp_of(src.get(x, y)), ramp_of(src.get(nx, ny))
                        if r1 is not None and r2 is not None and r1 is not r2:
                            edge[y, x] = True
    return edge


def light(cv, direction=(-1, -1), hi=1, lo=1, depth=1, by_ramp=False, mask=None):
    """Directional shading. Pixels whose neighbour toward the light is empty get
    `hi` steps lighter; pixels facing away get `lo` steps darker. depth>1 widens
    the bands (later bands get half strength). mask limits the effect."""
    dx, dy = direction
    src = cv.copy()
    out = cv.px.copy()
    lit = np.zeros((cv.h, cv.w), int)
    for d in range(1, depth + 1):
        e_hi = _edge_mask_n(src, dx, dy, d, by_ramp)
        e_lo = _edge_mask_n(src, -dx, -dy, d, by_ramp)
        k_hi = hi if d == 1 else max(1, hi // 2) if hi else 0
        k_lo = lo if d == 1 else max(1, lo // 2) if lo else 0
        lit[(e_hi) & (lit == 0)] = k_hi
        lit[(e_lo) & (lit == 0) & ~e_hi] = -k_lo
    for y in range(cv.h):
        for x in range(cv.w):
            k = lit[y, x]
            if k and src.px[y, x, 3] and (mask is None or mask[y, x]):
                out[y, x] = step(src.get(x, y), int(k))
    cv.px = out
    return cv


def _edge_mask_n(src, dx, dy, n, by_ramp):
    """Pixels exactly n steps from an edge in direction (dx,dy)."""
    m = _edge_mask(src, dx * n, dy * n, by_ramp) if n == 1 else None
    if n == 1:
        return m
    # pixels whose n-th neighbour is empty but whose (n-1)-th isn't counted already
    h, w = src.h, src.w
    a = src.opaque
    pad = np.zeros((h + 2 * n, w + 2 * n), bool)
    pad[n:-n, n:-n] = a
    nb = pad[n + dy * n:n + dy * n + h, n + dx * n:n + dx * n + w]
    return a & ~nb


def inner_outline(cv, darken=2, diagonal=False):
    """Darken the shape's own boundary pixels (outline drawn INSIDE the silhouette)."""
    src = cv.copy()
    nbs = N8 if diagonal else N4
    for y in range(cv.h):
        for x in range(cv.w):
            if not src.px[y, x, 3]:
                continue
            if any(not src.inb(x + dx, y + dy) or not src.px[y + dy, x + dx, 3] for dx, dy in nbs):
                cv.px[y, x] = step(src.get(x, y), -darken)
    return cv


def rim(cv, direction=(1, 1), color=None, strength=1, emit=0.0):
    """Back/rim light on edges facing `direction` (e.g. a glow source behind)."""
    dx, dy = direction
    src = cv.copy()
    e = _edge_mask(src, dx, dy, False)
    for y, x in zip(*np.nonzero(e)):
        cv.set(x, y, color if color is not None else step(src.get(x, y), strength),
               emit if emit else float(src.emit[y, x]))
    return cv


BAYER4 = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


def dither(cv, frm, to, x0=0, y0=0, x1=None, y1=None, density=0.5, gradient=None):
    """Replace colour `frm` with `to` in a rect using an ordered (Bayer) pattern.
    density 0.5 = checkerboard. gradient='down'|'up'|'left'|'right' ramps density
    across the rect (0 -> density)."""
    x1 = cv.w - 1 if x1 is None else x1
    y1 = cv.h - 1 if y1 is None else y1
    f = col(frm)
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if cv.get(x, y) != f:
                continue
            d = density
            if gradient:
                t = {"down": (y - y0) / max(1, y1 - y0), "up": (y1 - y) / max(1, y1 - y0),
                     "right": (x - x0) / max(1, x1 - x0), "left": (x1 - x) / max(1, x1 - x0)}[gradient]
                d = density * t
            if BAYER4[y % 4, x % 4] < d:
                cv.set(x, y, to, float(cv.emit[y, x]))
    return cv


def clean_orphans(cv):
    """Remove single isolated pixels of a colour surrounded by one other colour
    ('pillow shading' noise / stray pixels). Returns number changed."""
    src = cv.copy()
    n = 0
    for y in range(1, cv.h - 1):
        for x in range(1, cv.w - 1):
            c = src.get(x, y)
            if not c[3]:
                continue
            nb = [src.get(x + dx, y + dy) for dx, dy in N4]
            if all(v == nb[0] for v in nb) and nb[0] != c and nb[0][3]:
                cv.set(x, y, nb[0], float(src.emit[y, x]))
                n += 1
    return n


# ------------------------------------------------------------------ HD (canvas.K > 1)
# Every pass above runs on the physical pixels of an HD canvas: outlines one physical pixel
# thin, light bands half as wide. Logical rect arguments (dither) are scaled up.
def _hd(fn, pad_first=False, rect_args=False):
    def run(cv, *a, **kw):
        if getattr(cv, "k", 1) == 1:
            return fn(cv, *a, **kw)
        k = cv.k
        if pad_first:                       # outline may need room: grow one logical pixel
            o = cv.opaque
            if o[0].any() or o[-1].any() or o[:, 0].any() or o[:, -1].any():
                cv = cv.pad(1)
        if rect_args and len(a) > 2:             # positional x0, y0, x1, y1
            a = list(a)
            for i in range(2, min(6, len(a))):
                if a[i] is not None:
                    a[i] = a[i] * k + (k - 1 if i >= 4 else 0)
        if rect_args:
            for key in ("x0", "y0"):
                if key in kw and kw[key] is not None:
                    kw[key] = kw[key] * k
            for key in ("x1", "y1"):
                if key in kw and kw[key] is not None:
                    kw[key] = kw[key] * k + k - 1
        if "mask" in kw and kw["mask"] is not None:
            kw["mask"] = np.kron(kw["mask"], np.ones((k, k), bool)).astype(bool)
        p = cv.phys()
        r = fn(p, *a, **kw)
        if isinstance(r, type(p)) and r is not p:
            p = r
        cv.adopt(p)
        return cv if not isinstance(r, int) or isinstance(r, bool) else r
    run.__doc__ = fn.__doc__
    return run


outline = _hd(outline, pad_first=True)
light = _hd(light)
inner_outline = _hd(inner_outline)
rim = _hd(rim)
dither = _hd(dither, rect_args=True)
_clean = clean_orphans


def clean_orphans(cv):
    if getattr(cv, "k", 1) == 1:
        return _clean(cv)
    return _clean(cv.phys())
