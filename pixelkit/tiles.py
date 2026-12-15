"""Block/tile generator. One material definition -> seamless 16x16 textures,
then 16 auto-tile variants (Terraria-style edges) per texture.

Auto-tile mask bits (bit set = that neighbour is SOLID):
    1 = up, 2 = right, 4 = down, 8 = left
Atlas layout: column = mask (0..15), row = material * VARIANTS + variant.

Texture styles:
  pebble  - raised stones: lit top-left, shadow bottom-right
  porous  - holes (concave): shadow top-left, lit bottom-right  (coralstone)
  ripple  - horizontal wavy streaks (sand)
"""
import random

import numpy as np

from .canvas import Canvas
from .palette import step

S = 8   # art pixels per block (Terraria-like chunky density)


def _wset(cv, x, y, c):
    cv.set(x % cv.w, y % cv.h, c)


def block(rmp, seed=0, style="pebble", n=7, base=None):
    rnd = random.Random(seed)
    b = len(rmp) // 2 if base is None else base
    cv = Canvas(S, S)
    cv.rect(0, 0, S - 1, S - 1, rmp[b])
    if style == "strata":                      # compacted layers (hardened sand)
        off = rnd.randrange(S)
        for y in range(S):
            if (y + off) % 3 == 0:
                for x in range(S):
                    if rnd.random() < 0.8:
                        cv.set(x, y, rmp[b - 1])
            elif (y + off) % 3 == 1 and rnd.random() < 0.5:
                cv.set(rnd.randrange(S), y, rmp[b + 1])
        pebbles(cv, rmp, rnd, max(1, n // 2), "pebble", b)
        return cv
    if style == "ripple":
        for _ in range(n):
            x, y, L = rnd.randrange(S), rnd.randrange(S), rnd.randint(2, 4)
            for i in range(L):
                _wset(cv, x + i, y + (1 if 1 <= i < L - 1 else 0), rmp[b + 1])
                if i == L - 1:
                    _wset(cv, x + i + 1, y, rmp[b - 1])
        for _ in range(n // 2):
            _wset(cv, rnd.randrange(S), rnd.randrange(S), rmp[b - 1])
    else:
        pebbles(cv, rmp, rnd, n, style, b)
    return cv


def pebbles(cv, rmp, rnd, n, style="pebble", b=None, glint=False):
    b = len(rmp) // 2 if b is None else b
    for _ in range(n):
        x, y = rnd.randrange(S), rnd.randrange(S)
        w, h = rnd.choice([(1, 1), (2, 1), (1, 1), (2, 2)])
        fill = rmp[b - 1] if style == "porous" else rmp[b + 1]
        edge_a = rmp[b - 2] if style == "porous" else rmp[min(len(rmp) - 1, b + 2)]
        edge_b = rmp[b + 1] if style == "porous" else rmp[b - 1]
        for j in range(h):
            for i in range(w):
                _wset(cv, x + i, y + j, fill)
        _wset(cv, x, y, edge_a)
        for i in range(w):
            _wset(cv, x + i, y + h, edge_b)
        for j in range(h):
            _wset(cv, x + w, y + j, edge_b)
        if glint:
            _wset(cv, x, y, rmp[-1])
    return cv


def autotiles(base, rmp, lip=None, seed=0):
    """16 edge variants of one seamless texture. lip = ramp for a surface layer
    (algae / light sand) drawn on exposed tops."""
    ol = tuple(rmp[0])
    out = []
    for m in range(16):
        rnd = random.Random(seed * 31 + m)
        t = base.copy()
        n, e, s, w = (not (m & 1), not (m & 2), not (m & 4), not (m & 8))
        b = len(rmp) // 2
        # inner bevel: lit on top/left, shadowed bottom/right
        if w:
            for y in range(S):
                t.set(1, y, step(t.get(1, y), 1))
        if e:
            for y in range(S):
                t.set(S - 2, y, step(t.get(S - 2, y), -1))
        if s:
            for x in range(S):
                t.set(x, S - 2, step(t.get(x, S - 2), -1))
        if n:
            lr = lip or rmp
            lb = len(lr) // 2
            sc = max(1, S // 8)                # native HD tiles (S = 16): the lip keeps its depth
            for x in range(S):
                t.set(x, 1, lr[min(len(lr) - 1, lb + 2)] if rnd.random() < 0.75 else lr[lb + 1])
                if lip:
                    d = rnd.choice([0, 1, 1, 2]) * sc + (rnd.randint(0, sc - 1) if sc > 1 else 0)
                    for y in range(2, 2 + d):
                        t.set(x, y, lr[lb + 1] if y < 2 + sc else lr[lb])
                    t.set(x, 2 + d, lr[lb - 1])
                else:
                    t.set(x, 2, step(t.get(x, 2), 1))
        # outlines
        for x in range(S):
            if n:
                t.set(x, 0, step(lip[0], -1) if lip else ol)
            if s:
                t.set(x, S - 1, ol)
        for y in range(S):
            if w:
                t.set(0, y, ol)
            if e:
                t.set(S - 1, y, ol)
        # rounded outer corners
        for (cx, cy, ex, ey) in ((0, 0, n, w), (S - 1, 0, n, e), (0, S - 1, s, w), (S - 1, S - 1, s, e)):
            if ex and ey:
                dx = 1 if cx == 0 else -1
                dy = 1 if cy == 0 else -1
                t.set(cx, cy, None)
                t.set(cx + dx, cy + dy, step(lip[0], -1) if (lip and cy == 0) else ol)
        out.append(t)
    return out


def wall(base, tint=(18, 34, 58), k=0.42):
    """Background wall: darker, bluer, low-contrast copy of a texture."""
    w = base.copy()
    rgb = w.px[:, :, :3].astype(np.float32)
    w.px[:, :, :3] = np.clip(rgb * k + np.array(tint) * (1 - k) * 0.9, 0, 255).astype(np.uint8)
    return w


def atlas_grid(rows):
    """rows: list of lists of 16x16 canvases."""
    a = Canvas(S * max(len(r) for r in rows), S * len(rows))
    for j, r in enumerate(rows):
        for i, t in enumerate(r):
            a.paste(t, i * S, j * S)
    return a


def atlas(tiles):
    return atlas_grid([tiles])


def preview_map(grid, mats, variants=1):
    """Render an ASCII map with auto-tiling to check how edges join.
    grid: list of strings, char -> material index via mats dict {char: [16 tiles] or [[16]*variants]}."""
    H, W = len(grid), max(len(r) for r in grid)
    solid = lambda x, y: 0 <= y < H and 0 <= x < len(grid[y]) and grid[y][x] in mats
    cv = Canvas(W * S, H * S)
    for y in range(H):
        for x in range(len(grid[y])):
            ch = grid[y][x]
            if ch not in mats:
                continue
            m = (solid(x, y - 1) * 1) | (solid(x + 1, y) * 2) | (solid(x, y + 1) * 4) | (solid(x - 1, y) * 8)
            var = mats[ch][(x * 7 + y * 13) % len(mats[ch])]
            cv.paste(var[m], x * S, y * S)
    return cv
