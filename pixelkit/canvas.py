"""RGBA pixel canvas with an emissive (glow) channel."""
import numpy as np
from PIL import Image

from .palette import col


class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = np.zeros((h, w, 4), np.uint8)
        self.emit = np.zeros((h, w), np.float32)   # 0..1 per pixel

    # ------------------------------------------------------------- basics
    def inb(self, x, y):
        return 0 <= x < self.w and 0 <= y < self.h

    def set(self, x, y, c, emit=None):
        if self.inb(x, y):
            self.px[y, x] = col(c)
            if emit is not None:
                self.emit[y, x] = emit
            elif col(c)[3] == 0:
                self.emit[y, x] = 0

    def get(self, x, y):
        return tuple(int(v) for v in self.px[y, x]) if self.inb(x, y) else (0, 0, 0, 0)

    @property
    def opaque(self):
        return self.px[:, :, 3] > 0

    def copy(self):
        c = Canvas(self.w, self.h)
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
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                d = ((x - cx) / (rx + 0.5)) ** 2 + ((y - cy) / (ry + 0.5)) ** 2
                if d <= 1 and (fill or d > 1 - 2.2 / max(rx, ry, 1)):
                    self.set(x, y, c, emit)

    def fill(self, x, y, c, emit=None):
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
        h = self.w // 2
        if keep == "left":
            self.px[:, self.w - h:] = self.px[:, :h][:, ::-1]
            self.emit[:, self.w - h:] = self.emit[:, :h][:, ::-1]
        else:
            self.px[:, :h] = self.px[:, self.w - h:][:, ::-1]
            self.emit[:, :h] = self.emit[:, self.w - h:][:, ::-1]
        return self

    def flip_x(self):
        self.px = self.px[:, ::-1].copy()
        self.emit = self.emit[:, ::-1].copy()
        return self

    def paste(self, other, ox, oy):
        for y in range(other.h):
            for x in range(other.w):
                if other.px[y, x, 3]:
                    self.set(ox + x, oy + y, other.px[y, x], float(other.emit[y, x]))
        return self

    def pad(self, n):
        c = Canvas(self.w + 2 * n, self.h + 2 * n)
        c.px[n:n + self.h, n:n + self.w] = self.px
        c.emit[n:n + self.h, n:n + self.w] = self.emit
        return c

    # ------------------------------------------------------------- export
    def image(self, scale=1):
        im = Image.fromarray(self.px, "RGBA")
        return im.resize((self.w * scale, self.h * scale), Image.NEAREST) if scale > 1 else im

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
    x0, x1 = max(0, xs.min() - pad), min(self.w - 1, xs.max() + pad)
    y0, y1 = max(0, ys.min() - pad), min(self.h - 1, ys.max() + pad)
    c = Canvas(x1 - x0 + 1, y1 - y0 + 1)
    c.px = self.px[y0:y1 + 1, x0:x1 + 1].copy()
    c.emit = self.emit[y0:y1 + 1, x0:x1 + 1].copy()
    return c


def _poly(self, pts, c, emit=None):
    """Filled polygon (even-odd), pixel centres tested."""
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
