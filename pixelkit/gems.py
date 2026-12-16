"""Faceted crystals: one shared look for every gem in the game (julium, the crystal weapons,
the vent's magma charges). A shard is a pointed prism: a lit left face, a darker right face,
a bright edge where they meet, a darker rim and a glinting tip.

    shard(cv, bx, by, h, hw, rmp, lean=0, emit=None)   one shard standing on (bx, by)
    cluster(w, h, rmp, shards, emit=None)               a canvas of shards on its bottom row

`rmp` is a ramp list, dark -> light (at least 5 colours: 0 rim, 1 shadow face, 2 mid,
3 lit face, 4 edge / tip). `emit` (0..1) makes the shard glow (the glow mask); the edge and
tip glow brightest.
"""
from .canvas import Canvas


def shard(cv, bx, by, h, hw, rmp, lean=0.0, emit=None):
    """A pointed crystal prism standing on pixel (bx, by), h px tall, hw px half-wide at its
    base, its tip leaning `lean` px sideways. The top 35% tapers to the point."""
    top = max(1, h)
    for i in range(top):
        t = i / max(1, top - 1)                      # 0 base .. 1 tip
        y = by - i
        cx = bx + lean * t
        w = hw if t < 0.65 else hw * (1.0 - (t - 0.65) / 0.35)
        x0, x1 = round(cx - w), round(cx + w)
        mid = round(cx - w * 0.15)                  # the edge sits a little left of centre
        for x in range(x0, x1 + 1):
            if x == x0 or x == x1:
                c, e = rmp[0], 0.2
            elif x < mid:
                c, e = rmp[3], 0.55
            elif x == mid:
                c, e = rmp[4], 1.0
            else:
                c, e = rmp[1] if x > mid + 1 else rmp[2], 0.35
            if x1 - x0 <= 1:                         # the very tip: a single bright point
                c, e = rmp[4], 1.0
            cv.set(x, y, c, None if emit is None else emit * e)
    for i in range(1, top - 1, 3):                   # faint growth bands across the lit face
        t = i / max(1, top - 1)
        if t < 0.6:
            cx = bx + lean * t
            x = round(cx - hw * 0.6)
            if hw >= 2:
                cv.set(x, by - i, rmp[4], None if emit is None else emit * 0.8)


def cluster(w, h, rmp, shards, emit=None):
    """Canvas w x h with shards [(x, height, half_width, lean), ...] standing on its bottom
    row, drawn back to front in the given order."""
    cv = Canvas(w, h)
    for (x, sh, hw, lean) in shards:
        shard(cv, x, h - 1, sh, hw, rmp, lean, emit)
    return cv
