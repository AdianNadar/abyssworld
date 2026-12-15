"""RGBA pixel canvas with an emissive (glow) channel.

HD mode (K > 1, set by `py draw.py --hd`): every canvas keeps its logical size (w, h) and
logical coordinates, but stores K x K physical pixels per logical pixel. set/rect/draw_ascii
fill whole K x K blocks (the old look); ellipse / poly / line are rasterised per physical
pixel (finer curves and diagonals); shade.* runs per physical pixel (thin outlines, finer
light); `pset` draws single physical pixels for hand detail. K = 1 is the classic canvas.
"""
import numpy as np
from PIL import Image

from .palette import col

K = 1


def set_k(k):
    global K
    K = int(k)


class Canvas:
    def __init__(self, w, h):
        self.w, self.h = int(w), int(h)
        self.k = K
        self.px = np.zeros((self.h * K, self.w * K, 4), np.uint8)
        self.emit = np.zeros((self.h * K, self.w * K), np.float32)   # 0..1 per pixel

    # ------------------------------------------------------------- HD helpers
    @property
    def pw(self):
        return self.px.shape[1]

    @property
    def ph(self):
        return self.px.shape[0]

    def phys(self):
        """A k=1 canvas sharing this one's physical pixels (for per-pixel passes)."""
        c = Canvas.__new__(Canvas)
        c.k, c.w, c.h, c.px, c.emit = 1, self.pw, self.ph, self.px, self.emit
        return c

    def adopt(self, p):
        """Take the physical pixels of `p` (from phys()) back; sizes must match K multiples."""
        self.px, self.emit = p.px, p.emit
        self.w, self.h = p.px.shape[1] // self.k, p.px.shape[0] // self.k
        return self

    def pset(self, px, py, c, emit=None):
        """One physical pixel (HD detail). px, py in physical pixels."""
        px, py = int(px), int(py)
        if 0 <= px < self.pw and 0 <= py < self.ph:
            self.px[py, px] = col(c)
            if emit is not None:
                self.emit[py, px] = emit
            elif col(c)[3] == 0:
                self.emit[py, px] = 0

    # ------------------------------------------------------------- basics
    def inb(self, x, y):
        return 0 <= x < self.w and 0 <= y < self.h

    def set(self, x, y, c, emit=None):
        if self.inb(x, y):
            k = self.k
            x, y = int(x), int(y)
            self.px[y * k:(y + 1) * k, x * k:(x + 1) * k] = col(c)
            if emit is not None:
                self.emit[y * k:(y + 1) * k, x * k:(x + 1) * k] = emit
            elif col(c)[3] == 0:
                self.emit[y * k:(y + 1) * k, x * k:(x + 1) * k] = 0

    def get(self, x, y):
        k = self.k
        return tuple(int(v) for v in self.px[int(y) * k, int(x) * k]) if self.inb(x, y) else (0, 0, 0, 0)

    @property
    def opaque(self):
        return self.px[:, :, 3] > 0

    def copy(self):
        c = Canvas.__new__(Canvas)
        c.w, c.h, c.k = self.w, self.h, self.k
        c.px = self.px.copy()
        c.emit = self.emit.copy()
        return c

    # ------------------------------------------------------------- drawing
    def rect(self, x0, y0, x1, y1, c, fill=True, emit=None):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if fill or x in (x0, x1) or y in (y0, y1):
                    self.set(x, y, c, emit)

    def line(self, x0, y0, x1, y1, c, emit=None):
        k = self.k
        if k > 1:                                    # physical Bresenham with a k x k brush
            p = self.phys()
            x0, y0, x1, y1 = (int(round(v * k)) for v in (x0, y0, x1, y1))
            dx, dy = abs(x1 - x0), -abs(y1 - y0)
            sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
            err = dx + dy
            while True:
                for j in range(k):
                    for i in range(k):
                        p.set(x0 + i, y0 + j, c, emit)
                if x0 == x1 and y0 == y1:
                    break
                e2 = 2 * err
                if e2 >= dy:
                    err += dy
                    x0 += sx
                if e2 <= dx:
                    err += dx
                    y0 += sy
            return
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        err = dx + dy
        while True:
            self.set(x0, y0, c, emit)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                x0 += sx
            if e2 <= dx:
                err += dx
                y0 += sy

    def ellipse(self, cx, cy, rx, ry, c, fill=True, emit=None):
        k = self.k
        p = self.phys() if k > 1 else self
        for Y in range(int(cy - ry - 1) * k - k, int(cy + ry + 2) * k + k):
            for X in range(int(cx - rx - 1) * k - k, int(cx + rx + 2) * k + k):
                x, y = (X + 0.5) / k - 0.5, (Y + 0.5) / k - 0.5      # physical centre, logical units
                d = ((x - cx) / (rx + 0.5)) ** 2 + ((y - cy) / (ry + 0.5)) ** 2
                if d <= 1 and (fill or d > 1 - 2.2 / max(rx, ry, 1)):
                    p.set(X, Y, c, emit)

    def fill(self, x, y, c, emit=None):
        if self.k > 1:
            self.phys().fill(x * self.k, y * self.k, c, emit)
            return
        tgt = self.get(x, y)
        new = col(c)
        if tgt == new:
            return
        stack = [(x, y)]
        while stack:
            x, y = stack.pop()
            if self.inb(x, y) and self.get(x, y) == tgt:
                self.set(x, y, new, emit)
                stack += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]

    def replace(self, old, new, emit=None):
        m = np.all(self.px == np.array(col(old), np.uint8), axis=-1)
        self.px[m] = col(new)
        if emit is not None:
            self.emit[m] = emit

    def draw_ascii(self, rows, key, ox=0, oy=0, glow=None):
        """rows: list of strings. key: char -> colour. ' ' and '.' are transparent
        unless in key. glow: dict char -> emit strength (or a string of chars = 1.0)."""
        if isinstance(rows, str):
            rows = [r for r in rows.strip("\n").split("\n")]
        if isinstance(glow, str):
            glow = {ch: 1.0 for ch in glow}
        glow = glow or {}
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch in key:
                    self.set(ox + x, oy + y, key[ch], glow.get(ch, 0.0))
        return self

    @classmethod
    def from_ascii(cls, rows, key, glow=None):
        if isinstance(rows, str):
            rows = rows.strip("\n").split("\n")
        c = cls(max(len(r) for r in rows), len(rows))
        return c.draw_ascii(rows, key, glow=glow)

    def mirror_x(self, keep="left"):
        """Make symmetric: copy left half onto right (or vice versa)."""
        W = self.pw
        h = (self.w // 2) * self.k
        if keep == "left":
            self.px[:, W - h:] = self.px[:, :h][:, ::-1]
            self.emit[:, W - h:] = self.emit[:, :h][:, ::-1]
        else:
            self.px[:, :h] = self.px[:, W - h:][:, ::-1]
            self.emit[:, :h] = self.emit[:, W - h:][:, ::-1]
        return self

    def flip_x(self):
        self.px = self.px[:, ::-1].copy()
        self.emit = self.emit[:, ::-1].copy()
        return self

    def paste(self, other, ox, oy):
        if self.k == 1 and other.k == 1:
            for y in range(other.h):
                for x in range(other.w):
                    if other.px[y, x, 3]:
                        self.set(ox + x, oy + y, other.px[y, x], float(other.emit[y, x]))
            return self
        X0, Y0 = int(ox) * self.k, int(oy) * self.k              # HD: physical copy
        sx0, sy0 = max(0, -X0), max(0, -Y0)
        sx1, sy1 = min(other.pw, self.pw - X0), min(other.ph, self.ph - Y0)
        if sx1 <= sx0 or sy1 <= sy0:
            return self
        src = other.px[sy0:sy1, sx0:sx1]
        m = src[:, :, 3] > 0
        dst = self.px[Y0 + sy0:Y0 + sy1, X0 + sx0:X0 + sx1]
        dst[m] = src[m]
        self.emit[Y0 + sy0:Y0 + sy1, X0 + sx0:X0 + sx1][m] = other.emit[sy0:sy1, sx0:sx1][m]
        return self

    def pad(self, n):
        c = Canvas.__new__(Canvas)
        c.k, c.w, c.h = self.k, self.w + 2 * n, self.h + 2 * n
        m = n * self.k
        c.px = np.zeros((c.h * c.k, c.w * c.k, 4), np.uint8)
        c.emit = np.zeros((c.h * c.k, c.w * c.k), np.float32)
        c.px[m:m + self.ph, m:m + self.pw] = self.px
        c.emit[m:m + self.ph, m:m + self.pw] = self.emit
        return c

    # ------------------------------------------------------------- export
    def image(self, scale=1):
        im = Image.fromarray(self.px, "RGBA")
        return im.resize((self.pw * scale, self.ph * scale), Image.NEAREST) if scale > 1 else im

    def save(self, path, scale=1):
        self.image(scale).save(path)

    def glowmask(self):
        """Emissive pixels only (Terraria-style 'glowmask' texture for the engine)."""
        g = self.px.copy()
        g[:, :, 3] = (g[:, :, 3] * np.clip(self.emit, 0, 1)).astype(np.uint8)
        return Image.fromarray(g, "RGBA")

    def colours(self):
        """Distinct colours used (for palette discipline checks)."""
        ops = self.px[self.opaque]
        return sorted({tuple(int(v) for v in p) for p in ops})


def _trim(self, pad=0):
    ys, xs = np.nonzero(self.opaque)
    if len(xs) == 0:
        return self
    k = self.k
    xs, ys = xs // k, ys // k                        # logical bounds (HD: whole blocks)
    x0, x1 = max(0, xs.min() - pad), min(self.w - 1, xs.max() + pad)
    y0, y1 = max(0, ys.min() - pad), min(self.h - 1, ys.max() + pad)
    c = Canvas.__new__(Canvas)
    c.k, c.w, c.h = k, int(x1 - x0 + 1), int(y1 - y0 + 1)
    c.px = self.px[y0 * k:(y1 + 1) * k, x0 * k:(x1 + 1) * k].copy()
    c.emit = self.emit[y0 * k:(y1 + 1) * k, x0 * k:(x1 + 1) * k].copy()
    return c


def _poly(self, pts, c, emit=None):
    """Filled polygon (even-odd), pixel centres tested."""
    k = self.k
    if k > 1:                                        # HD: test physical pixel centres
        p = self.phys()
        _poly(p, [((x + 0.5) * k - 0.5, (y + 0.5) * k - 0.5) for x, y in pts], c, emit)
        return
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    for y in range(int(min(ys)) - 1, int(max(ys)) + 2):
        for x in range(int(min(xs)) - 1, int(max(xs)) + 2):
            inside = False
            j = len(pts) - 1
            for i in range(len(pts)):
                (xi, yi), (xj, yj) = pts[i], pts[j]
                if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi + 1e-9) + xi:
                    inside = not inside
                j = i
            if inside:
                self.set(x, y, c, emit)


Canvas.trim = _trim
Canvas.poly = _poly
