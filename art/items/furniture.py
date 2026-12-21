"""Furniture sets, building extras and the Workshop / Kiln stations (imported by items.py, which
owns the item manifest: run `py draw.py art/items/items.py`).

Nine sets share one recipe structure but not one sprite: every set has its own material
painter (surface texture, edge light, translucency), its own trim on top (`crown`), its own
drips underneath (`under`) and its own way of standing (`base`: legs, block, trunk, crystal...).
Pieces per set: chair 1x2, table 3x2, door 1x3 (+ open), chest 2x2 (closed / half / open frames
for the 0.2 s lid animation), sofa 3x2 (two kelp cushions), lamp 1x3 (on / off), chandelier 3x2
(hangs from a ceiling, chain or rope), lantern 1x1.

Sprites are the world sprites (1 px outline around w*8 x h*8 cells); the UI icon is the same
image (HD in the inventory via items.py AUTO_HD)."""
import random
import zlib

from pixelkit import Canvas, ramp, shade
from pixelkit import hd

# ------------------------------------------------------------------ the eight sets
SETS = [
    dict(key="frost", name="Frost Rock", mat="frost_rock", light="9cc4f0",
         b=ramp("fur_frost", "#7a8ea6", dark=3, light=2, hue_shift=0.015), a=ramp("fur_frostcap", "#c4e0f4", dark=2, light=2)),
    dict(key="glacial", name="Glacial Ice", mat="blue_ice", light="5ee8ff", alpha=165,
         b=ramp("fur_glacial", "#4e9ad8", dark=2, light=3, hue_shift=0.01), a=ramp("fur_glacial_hi", "#a8ecff", dark=2, light=2)),
    dict(key="mossy", name="Mossy Rock", mat="mossy_rock", light="8ee070",
         b=ramp("fur_mossy", "#5a6458", dark=3, light=2, hue_shift=0.01), a=ramp("fur_moss", "#5ca830", dark=2, light=2)),
    dict(key="coral", name="Coral", mat="coral", light="ff8aa8",
         b=ramp("fur_coral", "#b4609a", dark=3, light=2), a=ramp("fur_polyp", "#f6a0b8", dark=2, light=2)),
    dict(key="grave", name="Grave Rock", mat="grave_rock", light="9cf0d8",
         b=ramp("fur_grave", "#565a66", dark=3, light=2, hue_shift=0.01), a=ramp("fur_ghost", "#7ee0c8", dark=2, light=2)),
    dict(key="sandstone", name="Sandstone", mat="sandstone", light="ffbe6a",
         b=ramp("fur_sandstone", "#c89e6c", dark=3, light=2, hue_shift=0.02), a=ramp("fur_sandtrim", "#e8cc98", dark=2, light=2)),
    dict(key="wood", name="Wooden", mat="wood", light="ffd75e",
         b=ramp("fur_wood", "#8a5a3a", dark=3, light=2, hue_shift=0.02), a=ramp("fur_rope", "#c4b088", dark=2, light=2)),
    dict(key="glass", name="Glass", mat="glass_block", light="dcecff", alpha=60,
         b=ramp("fur_glass", "#a8d4e8", dark=2, light=3, hue_shift=0.01), a=ramp("fur_glass_hi", "#dcf2fc", dark=2, light=2)),
    dict(key="gold", name="Gold", mat="gold_plated", light="ffe08a", bar="gold_bar",
         b=ramp("fur_gold", "#d8a838", dark=3, light=2, hue_shift=0.03), a=ramp("fur_gold_gem", "#d83848", dark=2, light=2)),
    dict(key="titanium", name="Titanium", mat="titanium_brick", light="80d8ff", bar="titanium_bar",
         b=ramp("fur_titanium", "#8a98a8", dark=3, light=2, hue_shift=-0.02), a=ramp("fur_ti_glow", "#40c8ff", dark=2, light=2)),
]
BY = {s["key"]: s for s in SETS}
PIECES = ["chair", "table", "door", "chest", "sofa", "lamp", "chandelier", "lantern"]
iron = ramp("fur_iron", "#8c98a4", dark=2, light=2)
kelp = ramp("fur_cushion", "#4c9a3c", dark=2, light=2, hue_shift=0.02)
woodr = BY["wood"]["b"]
bulb_off = (70, 74, 86)


def item_id(st, piece):
    if st["key"] == "wood" and piece == "lantern":
        return "glow_lantern"              # the old Glow Lantern became the Wooden Lantern (saves keep it)
    return f"{st['key']}_{piece}"


def _hex(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def light_ramp(st):
    c = _hex(st["light"])
    return [tuple(int(v * k) for v in c) for k in (0.55, 0.8, 1.0)] + [tuple(min(255, int(v + (255 - v) * 0.6)) for v in c)]


# ------------------------------------------------------------------ the painter
class Paint:
    """Draws one piece of one set on a canvas with a 1 px margin (for the outline)."""

    def __init__(self, st, w, h, seed=0):
        self.st, self.k = st, st["key"]
        self.b, self.a = st["b"], st["a"]
        self.cv = Canvas(w + 2, h + 2)
        self.rr = random.Random(zlib.crc32(st["key"].encode()) % 997 + seed)
        self.alpha = st.get("alpha")

    def c(self, col, alpha=None):
        a = alpha if alpha is not None else self.alpha
        return tuple(col[:3]) + (a,) if a is not None else col

    def px(self, x, y, col, alpha=None, emit=None):
        self.cv.set(x + 1, y + 1, self.c(col, alpha), emit)

    def clear(self, x, y):
        self.cv.set(x + 1, y + 1, None)

    def has(self, x, y):
        return self.cv.inb(x + 1, y + 1) and self.cv.px[(y + 1) * self.cv.k, (x + 1) * self.cv.k, 3] > 0

    # one material pixel: the set's texture, lit from the top-left
    def mat(self, x, y, x0, y0, x1, y1, vertical=False):
        b, a, k, rr = self.b, self.a, self.k, self.rr
        top, bot, lef, rig = y == y0, y == y1, x == x0, x == x1
        i = 3
        if top or (lef and not bot):
            i = 4
        if bot or (rig and not top):
            i = 2 if not bot else 1
        col = b[i]
        alpha = None
        if k == "frost":
            if not (top or bot or lef or rig) and rr.random() < 0.14:
                col = b[2]
            if top:
                col = a[2] if rr.random() < 0.7 else a[3]          # a frosted crust on every top
        elif k == "glacial":
            if top or lef:
                col, alpha = a[1], 215
            elif bot or rig:
                col, alpha = b[2], 200
            elif (x - y) % 6 == 0 or (x - y) % 6 == 1 and (x + y) % 3 == 0:
                col, alpha = a[2], 190                              # inner streaks of light
        elif k == "mossy":
            if not (top or bot or lef or rig) and rr.random() < 0.16:
                col = b[2]
            if y - y0 <= (0 if rr.random() < 0.55 else 1):
                col = a[3] if y == y0 else a[2]                     # moss over the tops
        elif k == "coral":
            if not (top or bot or lef or rig):
                r = rr.random()
                col = b[1] if r < 0.1 else (a[3] if r < 0.15 else col)   # pores and pale polyps
        elif k == "grave":
            if not (top or bot or lef or rig) and rr.random() < 0.1:
                col = b[2]
        elif k == "sandstone":
            if not (top or bot):
                band = ((y - y0) // 2) % 2 if not vertical else ((x - x0) // 2) % 2
                col = b[3] if band else b[4]
                if (y - y0) % 4 == 3 and not vertical:
                    col = b[2]                                    # carved grooves
        elif k == "wood":
            if not (top or bot):
                if vertical:
                    seam = (x - x0) % 3 == 2
                    col = b[2] if seam else (b[3] if (y + x * 5) % 7 else b[2])
                else:
                    seam = (y - y0) % 3 == 2
                    col = b[2] if seam else (b[3] if (x + y * 5) % 7 else b[2])   # planks + grain
                if lef and not vertical:
                    col = b[4]
        elif k in ("gold", "titanium"):                                     # polished plates: a sheen band and rivets
            if not (top or bot or lef or rig):
                col = b[4] if (x - y) % 9 in (0, 1) else (b[3] if (x + y) % 5 else b[2])
                if (x - x0) % 6 == 2 and (y - y0) % 6 == 2:
                    col = b[1]
        elif k == "glass":
            if top or lef or bot or rig:
                col, alpha = (a[2] if (top or lef) else b[2]), 205       # a visible frame
            else:
                col, alpha = b[4], 60
                if (x - y) % 7 in (0, 1) and (x + y) % 11 < 6:
                    col, alpha = a[3], 150                          # sheen
        self.px(x, y, col, alpha)

    def slab(self, x0, y0, x1, y1, vertical=False):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.mat(x, y, x0, y0, x1, y1, vertical)
        if self.k == "grave":                                  # chipped corners and a crack
            for (cx, cy) in ((x0, y0), (x1, y0), (x0, y1), (x1, y1)):
                if self.rr.random() < 0.5 and x1 - x0 > 1 and y1 - y0 > 1:
                    self.clear(cx, cy)
            if x1 - x0 >= 4 and y1 - y0 >= 3:
                x, y = self.rr.randint(x0 + 1, x1 - 1), y0 + 1
                for _ in range(min(4, y1 - y0 - 1)):
                    self.px(x, y, self.b[0])
                    x = max(x0 + 1, min(x1 - 1, x + self.rr.choice((-1, 0, 1))))
                    y += 1
        if self.k == "coral" and x1 - x0 >= 2 and y1 - y0 >= 2:   # grown, rounded corners
            for (cx, cy) in ((x0, y0), (x1, y0)):
                self.clear(cx, cy)

    def post(self, x0, y0, x1, y1):
        self.slab(x0, y0, x1, y1, vertical=True)

    # trim along the top edge y (the row above a slab)
    def crown(self, x0, x1, y, tall=2):
        b, a, k, rr = self.b, self.a, self.k, self.rr
        if k == "frost":                                        # frost crystals on a crust
            for x in range(x0, x1 + 1):
                if (x - x0) % 4 == 1:
                    self.px(x, y, a[3])
                    if tall > 1:
                        self.px(x, y - 1, a[4])
        elif k == "glacial":                                    # jagged crystal spikes
            for x in range(x0, x1 + 1):
                hgt = [1, tall + 1, 2, 0][(x - x0) % 4]
                for j in range(min(hgt, tall + 1)):
                    self.px(x, y - j, a[2] if j else b[4], 200)
        elif k == "mossy":                                      # moss tufts and a sprig
            for x in range(x0, x1 + 1):
                if rr.random() < 0.55:
                    self.px(x, y, a[2] if rr.random() < 0.5 else a[3])
            sx = (x0 + x1) // 2
            for j in range(tall):
                self.px(sx + (j % 2), y - j, a[3])
        elif k == "coral":                                      # little branching antlers
            for bx in range(x0 + 1, x1, 4):
                self.px(bx, y, b[3])
                self.px(bx, y - 1, b[4])
                self.px(bx - 1, y - min(2, tall), a[3])
                self.px(bx + 1, y - min(2, tall), a[3])
                if tall > 1:
                    self.px(bx - 1, y - 1, b[3])
                    self.px(bx + 1, y - 1, b[3])
        elif k == "grave":                                      # pointed gothic finials
            for fx in (x0, x1):
                for j in range(tall + 1):
                    self.px(fx, y - j, b[3] if j < tall else b[4])
            mid = (x0 + x1) // 2
            for j in range(tall):
                self.px(mid, y - j, b[2])
        elif k == "sandstone":                                  # stepped, carved cresting
            for x in range(x0, x1 + 1):
                if (x - x0) % 4 in (1, 2):
                    self.px(x, y, b[4])
                    if tall > 1 and (x - x0) % 8 in (1, 2):
                        self.px(x, y - 1, a[2])
        elif k == "wood":                                       # rounded post caps
            for fx in (x0, x1):
                self.px(fx, y, b[4])
        elif k == "glass":                                      # little bead finials
            for fx in (x0, x1):
                self.px(fx, y, a[3], 220)
        elif k in ("gold", "titanium"):                                       # knob finials and a red gem in the middle
            for fx in (x0, x1):
                self.px(fx, y, b[4])
                if tall > 1:
                    self.px(fx, y - 1, b[3])
            if x1 - x0 >= 4:
                mid = (x0 + x1) // 2
                self.px(mid, y, a[2])
                self.px(mid, y - 1, a[3])

    # drips under an edge (row y)
    def under(self, x0, x1, y):
        k, a, rr = self.k, self.a, self.rr
        if k in ("frost", "glacial"):
            for x in range(x0 + 1, x1, 3):
                if rr.random() < 0.7:
                    n = rr.randint(1, 2)
                    for j in range(n):
                        self.px(x, y + j, a[2] if j == n - 1 else a[1], 220)
        elif k == "mossy":
            for x in range(x0, x1 + 1):
                if rr.random() < 0.3:
                    for j in range(rr.randint(1, 2)):
                        self.px(x, y + j, a[1] if j else a[2])

    # how a piece stands between x0..x1 from row y0 to the floor y1
    def base(self, x0, x1, y0, y1, wide=False):
        k = self.k
        if k in ("wood", "glass"):                              # two thin legs and a brace
            lw = 1 if k == "glass" else 2
            self.post(x0, y0, x0 + lw - 1, y1)
            self.post(x1 - lw + 1, y0, x1, y1)
            if wide or k == "wood":
                by = (y0 + y1) // 2 + 1
                for x in range(x0 + lw, x1 - lw + 1):
                    self.px(x, by, self.b[2] if k == "wood" else self.a[2], 190 if k == "glass" else None)
                if k == "wood":                                   # rope lashing at the joints
                    self.px(x0 + lw, by - 1, self.a[3])
                    self.px(x1 - lw, by - 1, self.a[3])
        elif k == "frost":                                      # heavy squared legs
            self.post(x0, y0, x0 + 1, y1)
            self.post(x1 - 1, y0, x1, y1)
            if wide:
                self.post((x0 + x1) // 2 - 1, y0, (x0 + x1) // 2 + 1, y1)
        elif k == "glacial":                                    # tapering crystal legs
            for (lx, dx) in ((x0, 1), (x1, -1)):
                for y in range(y0, y1 + 1):
                    t = (y - y0) / max(1, y1 - y0)
                    w = 2 if t < 0.5 else 1
                    for i in range(w):
                        self.px(lx + i * dx, y, self.a[1] if i == 0 else self.b[3], 200)
        elif k == "mossy":                                      # boulder feet
            for (lx, rx) in ((x0, x0 + 2), (x1 - 2, x1)):
                self.slab(lx, y0, rx, y1)
            if wide:
                self.under(x0 + 3, x1 - 3, y0)
        elif k == "coral":                                      # one branching trunk
            cx = (x0 + x1) // 2
            self.post(cx - 1, y0 + 1, cx, y1)
            for j in range(0, min(3, y1 - y0)):
                self.px(cx - 2 - j, y0 + j, self.b[3])
                self.px(cx + 1 + j, y0 + j, self.b[3])
            for x in range(cx - 3, cx + 3):                      # a coral foot
                self.px(x, y1, self.b[2])
            if wide:
                for lx in (x0, x1):
                    for y in range(y0, min(y0 + 3, y1)):
                        self.px(lx, y, self.b[3])
                    self.px(lx, min(y0 + 3, y1), self.a[3])
        elif k == "grave":                                      # solid plinth with a pointed arch
            self.slab(x0, y0, x1, y1)
            cx = (x0 + x1) // 2
            hw = max(1, (x1 - x0) // 2 - 2)
            ah = max(2, y1 - y0 - 1)
            for y in range(y1 - ah + 1, y1 + 1):
                t = (y - (y1 - ah)) / ah
                half = max(0, int(round(hw * min(1.0, t * 1.6))))
                for x in range(cx - half, cx + half + (1 if (x1 - x0) % 2 else 0) + 1):
                    if x0 < x < x1:
                        self.px(x, y, self.b[0])
        elif k in ("gold", "titanium"):                                       # curved legs on ball feet
            for (lx, dx) in ((x0, 1), (x1, -1)):
                self.post(lx, y0, lx + (1 if dx > 0 else -1) * 0, y1 - 1)
                self.px(lx + dx, y0, self.b[3])
                self.px(lx, y1, self.b[4])
                self.px(lx + dx, y1, self.b[3])
            if wide:
                by = (y0 + y1) // 2
                for x in range(x0 + 1, x1):
                    self.px(x, by, self.b[2])
        elif k == "sandstone":                                  # stepped pedestal
            cx0, cx1 = (x0 + x1) // 2 - 1, (x0 + x1 + 1) // 2 + 1
            if wide:
                cx0, cx1 = x0 + (x1 - x0) // 3, x1 - (x1 - x0) // 3
            self.slab(cx0, y0, cx1, y1)
            self.slab(max(x0, cx0 - 2), y1 - 1, min(x1, cx1 + 2), y1)

    def glow(self, x, y, i=2, on=True):
        lr = light_ramp(self.st)
        if on:
            self.px(x, y, lr[i], 255, emit=1.0 if i >= 2 else 0.7)
        else:
            self.px(x, y, bulb_off if i < 3 else (92, 96, 110), 255)

    def done(self):
        st = self.st
        cv = self.cv
        before = cv.px[:, :, 3] > 0
        cv = shade.outline(hd.smooth(cv), darken=3)
        if st.get("alpha") is not None:                         # translucent sets: a faint outline
            import numpy as np
            new = (cv.px[:, :, 3] > 0) & ~np.pad(before, ((0, cv.px.shape[0] - before.shape[0]), (0, cv.px.shape[1] - before.shape[1])))
            cv.px[:, :, 3] = np.where(new, 150 if st["key"] == "glass" else 210, cv.px[:, :, 3])
        return cv


# ------------------------------------------------------------------ the pieces
def chair(st):
    p = Paint(st, 8, 16, 1)
    k = st["key"]
    back_top = {"coral": 2, "grave": 2, "glacial": 2, "mossy": 2}.get(k, 1)
    if k == "wood":                                             # ladder back
        p.post(0, back_top, 1, 9)
        for y in (back_top + 1, back_top + 4):
            for x in range(2, 4):
                p.px(x, y, p.b[3])
        p.post(3, back_top, 3, 9)
    elif k == "glass":
        p.post(0, back_top, 0, 9)
        p.post(3, back_top, 3, 9)
        for y in range(back_top, 9):
            for x in range(1, 3):
                p.px(x, y, p.b[4], 55)
        p.slab(0, back_top, 3, back_top)
    else:
        p.slab(0, back_top, 2 if k != "grave" else 3, 9, vertical=True)
    if k == "grave":                                            # pointed back
        p.px(1, back_top - 1, p.b[3])
        p.px(2, back_top - 1, p.b[3])
        p.px(1, back_top - 2, p.b[4])
    else:
        p.crown(0, 2 if k != "glass" else 3, back_top - 1, tall=1)
    p.slab(0, 9, 7, 10)
    p.under(0, 7, 11)
    if k in ("sandstone", "grave", "mossy"):
        p.base(0, 7, 11, 15)
    elif k == "coral":
        p.base(1, 6, 11, 15)
    else:
        p.base(0, 7, 11, 15)
    return p.done()


def table(st):
    p = Paint(st, 24, 16, 2)
    k = st["key"]
    p.slab(0, 3, 23, 5)
    p.crown(0, 23, 2, tall=1)
    if k in ("wood", "sandstone", "frost"):                        # an apron under the top
        p.slab(2, 6, 21, 6)
    p.under(1, 22, 6 if k not in ("wood", "sandstone", "frost") else 7)
    y0 = 6 if k not in ("wood", "sandstone", "frost") else 7
    if k in ("coral", "sandstone", "grave"):
        p.base(4 if k == "coral" else 6, 19 if k == "coral" else 17, y0, 15, wide=True)
    else:
        p.base(2, 21, y0, 15, wide=True)
    if k == "coral":                                             # a sprig of coral on the top
        for (x, y) in ((17, 1), (17, 0), (16, -1), (18, -1)):
            p.px(x, y + 1, p.a[3])
    if k == "glass":                                             # a glass bowl on the table
        for (x, y) in ((10, 1), (11, 2), (12, 2), (13, 1), (11, 1), (12, 1)):
            p.px(x, y, p.a[2], 170)
    return p.done()


def door(st, open_):
    k = st["key"]
    w = 8                                                        # open = the empty frame + the panel swung edge-on
    p = Paint(st, w, 24, 3)
    top = 0
    if open_:
        p.slab(0, 0, w - 1, 1)                                   # lintel
        p.slab(w - 1, 2, w - 1, 23)                              # far post
        p.slab(0, 2, 2, 23, vertical=k == "wood")                # the door itself, swung open against the near post
        for y in range(3, 23):
            p.px(2, y, p.b[1])                                   # its shadowed inner edge
        return p.done()
    if k == "grave" and not open_:                             # pointed arch top
        top = 2
        for x in range(w):
            d = abs(x - 3.5)
            for y in range(int(d * 0.6) + (0 if d < 2 else 1), 3):
                p.mat(x, y, 0, 0, w - 1, 23)
    p.slab(0, top, w - 1, 23, vertical=k == "wood")
    b, a = p.b, p.a
    if k == "wood":                                              # iron bands and a rope pull
        for y in (4, 18):
            for x in range(w):
                p.px(x, y, iron[2])
            p.px(1, y, iron[4])
        p.px(6, 11, a[3]); p.px(6, 12, a[2]); p.px(5, 13, a[2])
    elif k == "coral":
        for (x, y) in ((6, 11), (5, 10), (6, 12)):
            p.px(x, y, a[3])
        for x in range(w):
            if p.rr.random() < 0.6:
                p.px(x, 0, b[4])
    elif k == "frost":
        for y in (2, 12, 21):                                    # iron studs, a frosted lintel
            p.px(2, y, iron[3]); p.px(5, y, iron[3])
        p.px(6, 12, iron[4])
    elif k == "glacial":
        for (x, y) in ((2, 5), (3, 4), (4, 3), (3, 14), (4, 13), (5, 12)):
            p.px(x, y, a[3], 230)                                 # facets
        p.px(6, 12, a[4], 240)
    elif k == "mossy":
        for y in range(2, 22, 5):                                # carved panels, moss in the grooves
            for x in range(1, w - 1):
                p.px(x, y, b[2] if p.rr.random() < 0.6 else a[1])
        p.px(6, 12, b[5])
        p.under(0, w - 1, 0)
    elif k == "grave":
        p.px(6, 12, a[2], 255, 0.6)                              # a ghostly handle
        for y in range(6, 20, 4):
            p.px(1, y, b[1])
    elif k == "sandstone":
        for x in range(1, w - 1):                                # an inset panel
            p.px(x, 3, b[2]); p.px(x, 20, b[2])
        for y in range(3, 21):
            p.px(1, y, b[2]); p.px(w - 2, y, b[4])
        p.px(5, 12, a[3])
    elif k == "glass":
        for y in range(1, 23):
            p.px(3, y, a[2], 120)                                  # the mullion
        p.px(6, 12, a[4], 230)
    return p.done()


def chest(st, frame):
    """frame 0 closed, 1 lid half up, 2 open."""
    k = st["key"]
    p = Paint(st, 16, 16, 4)
    b, a = p.b, p.a
    p.slab(0, 7, 15, 15)                                         # body
    if k == "wood":
        for x in range(16):
            p.px(x, 11, b[2])
    lid_h = 4
    if frame == 0:
        ly = 3
        p.slab(0, ly, 15, ly + lid_h - 1)
    elif frame == 1:
        ly = 1
        for x in range(1, 15):
            p.px(x, 6, (20, 16, 28))                              # dark gap under the lid
        p.slab(0, ly, 15, ly + lid_h - 1)
    else:
        for x in range(1, 15):                                   # the open mouth, loot glinting
            for y in (6, 7):
                p.px(x, y, (22, 18, 30) if y == 6 else (40, 32, 48))
        for (x, y) in ((4, 6), (9, 6), (12, 7)):
            p.px(x, y, (255, 214, 90))
        for x in range(16):                                      # the lid seen from below, tipped back
            p.px(x, 2, b[1])
        p.slab(0, 0, 15, 1)
    if frame == 0 or frame == 1:
        top = ly
        if k in ("wood", "frost", "grave"):                      # iron corner straps
            for y in range(top, 16):
                if y < top + lid_h or y >= 7:
                    p.px(1, y, iron[2] if k != "grave" else b[1])
                    p.px(14, y, iron[2] if k != "grave" else b[1])
        if k == "coral":
            p.crown(1, 14, top - 1, tall=1)
        elif k == "mossy":
            for x in range(16):
                if p.rr.random() < 0.6:
                    p.px(x, top, a[3])
            p.under(0, 15, top + lid_h)
        elif k == "sandstone":
            for x in range(2, 14):
                p.px(x, top, b[5] if (x // 2) % 2 else b[4])
        elif k == "glacial":
            p.crown(1, 14, top - 1, tall=1)
        elif k == "grave":
            p.crown(0, 15, top - 1, tall=1)
        elif k == "frost":
            for x in range(0, 16, 3):
                p.px(x, top, a[4])
        # the lock
        lk = (iron[2], iron[4]) if k not in ("grave", "glass", "glacial") else ((a[1], a[3]) if k != "grave" else (b[1], a[2]))
        p.px(7, top + lid_h - 1, lk[0]); p.px(8, top + lid_h - 1, lk[1])
        p.px(7, 7, lk[0]); p.px(8, 7, lk[1]); p.px(7, 8, lk[0]); p.px(8, 8, lk[0])
    else:
        lk = iron[3] if k not in ("glass", "glacial") else a[2]
        p.px(7, 7, lk); p.px(8, 7, lk)
    if k == "glass":                                             # its contents show through
        for (x, y) in ((4, 12), (5, 12), (5, 11), (10, 13), (11, 13), (11, 12)):
            p.px(x, y, (200, 160, 90), 160)
    return p.done()


def cushion_px(p, x0, x1, y0, y1):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if (x in (x0, x1)) and (y in (y0, y1)):
                continue                                          # soft rounded corners
            c = kelp[3]
            if y == y0 or x == x0:
                c = kelp[4]
            elif y == y1 or x == x1:
                c = kelp[1]
            elif (x - x0) == (x1 - x0) // 2 or (x + y) % 3 == 0 and y < y1 - 1:
                c = kelp[2]                                       # leaf veins
            p.px(x, y, c, 255)


def sofa(st):
    k = st["key"]
    p = Paint(st, 24, 16, 5)
    p.slab(3, 2, 20, 8, vertical=k == "wood")                      # back
    p.crown(3, 20, 1, tall=1)
    p.slab(0, 5, 3, 13)                                           # arms
    p.slab(20, 5, 23, 13)
    p.slab(1, 9, 22, 13)                                          # seat base
    cushion_px(p, 4, 11, 6, 10)
    cushion_px(p, 12, 19, 6, 10)
    if k in ("wood", "glass"):
        p.base(1, 22, 14, 15)
    elif k == "coral":
        for x in (2, 3, 20, 21):
            p.px(x, 14, p.b[2]); p.px(x, 15, p.b[2])
        for x in (11, 12):
            p.px(x, 14, p.b[2]); p.px(x, 15, p.a[2])
    else:
        p.slab(1, 14, 22, 15)
    if k == "mossy":
        p.under(0, 23, 14)
    return p.done()


def lamp(st, on):
    k = st["key"]
    p = Paint(st, 8, 24, 6)
    p.slab(1, 21, 6, 23)                                          # foot
    p.post(3, 9, 4, 20)                                           # pole
    if k == "wood":
        p.px(3, 14, p.a[3]); p.px(4, 15, p.a[3])
    if k in ("coral",):
        p.px(2, 13, p.b[3]); p.px(1, 12, p.a[3]); p.px(5, 16, p.b[3]); p.px(6, 15, p.a[3])
    # the shade / head
    if k in ("wood", "sandstone", "mossy", "frost"):
        for y in range(1, 7):
            inset = (6 - y) // 2 if k != "frost" else 0
            for x in range(inset, 8 - inset):
                p.mat(x, y, inset, 1, 7 - inset, 6)
        p.crown(1, 6, 0, tall=1)
        for x in range(2, 6):
            p.glow(x, 7, 2 if x in (3, 4) else 1, on)
        p.glow(3, 8, 3, on); p.glow(4, 8, 2, on)
    elif k == "grave":                                            # a lantern head with a pointed roof
        for y in range(0, 3):
            for x in range(3 - y, 5 + y):
                p.px(x, y, p.b[3] if y else p.b[4])
        p.slab(1, 3, 6, 8)
        for y in range(4, 8):
            for x in range(2, 6):
                p.glow(x, y, 3 if (x, y) in ((3, 5), (4, 6)) else 2, on)
    elif k == "coral":                                            # a flower bulb on branches
        for (x, y) in ((1, 3), (6, 3), (0, 2), (7, 2)):
            p.px(x, y, p.b[3])
        for y in range(2, 8):
            for x in range(2, 6):
                p.glow(x, y, 3 if (x + y) % 3 == 0 else 2, on)
        for x in range(1, 7):
            p.px(x, 8, p.b[2])
        p.px(3, 1, p.b[4]); p.px(4, 1, p.b[4])
    else:                                                          # glacial / glass: an orb
        for y in range(1, 9):
            for x in range(1, 7):
                if (x in (1, 6)) and (y in (1, 8)):
                    continue
                edge = x in (1, 6) or y in (1, 8)
                if edge:
                    p.px(x, y, p.a[2], 210)
                else:
                    p.glow(x, y, 3 if (x, y) in ((3, 4), (4, 5)) else 2, on)
        if k == "glacial":
            p.crown(1, 6, 0, tall=1)
    return p.done()


def chandelier(st):
    k = st["key"]
    p = Paint(st, 24, 16, 7)
    b, a = p.b, p.a
    for x in range(10, 14):                                       # ceiling mount
        p.px(x, 0, b[2])
    for y in range(1, 5):
        p.px(11, y, iron[2] if k != "glass" else a[2], 220 if k == "glass" else None)
        p.px(12, y, iron[3] if k != "glass" else a[3], 220 if k == "glass" else None)
    p.slab(9, 5, 14, 7)                                           # hub
    for x in range(1, 23):                                        # arms
        p.mat(x, 8, 1, 8, 22, 8)
    for (x0, x1) in ((1, 3), (20, 22)):
        for x in range(x0, x1 + 1):
            p.mat(x, 7, x0, 7, x1, 8)
    for cx in (2, 7, 16, 21):                                     # cups and lights
        p.px(cx - 1, 6, b[3]); p.px(cx, 6, b[3]); p.px(cx + 1, 6, b[3])
        p.glow(cx, 5, 2); p.glow(cx, 4, 3); p.glow(cx, 3, 2)
        if k != "glass":
            p.px(cx - 1, 5, b[4])
    p.glow(11, 9, 2); p.glow(12, 9, 3)
    # what hangs below, the set's own touch
    if k in ("glacial", "glass"):
        for (x, n) in ((4, 3), (11, 5), (12, 4), (19, 3)):
            for j in range(n):
                p.px(x, 9 + j, a[2] if j < n - 1 else a[4], 200)
    elif k == "mossy":
        p.under(1, 22, 9)
    elif k == "frost":
        p.under(1, 22, 9)
    elif k == "coral":
        for bx in (5, 18):
            for j in range(3):
                p.px(bx, 9 + j, b[3])
            p.px(bx - 1, 12, a[3]); p.px(bx + 1, 12, a[3])
    elif k == "grave":
        for (x, y) in ((1, 9), (22, 9), (11, 10), (12, 10)):
            p.px(x, y, b[4])
        p.px(11, 11, b[3]); p.px(12, 11, b[3]); p.px(11, 12, b[4])
    elif k == "sandstone":
        for x in range(6, 18, 3):
            p.px(x, 9, a[2])
    elif k == "wood":
        for x in (6, 17):
            p.px(x, 9, a[3]); p.px(x, 10, a[2])
    return p.done()


def lantern(st):
    k = st["key"]
    p = Paint(st, 8, 10, 8)
    b, a = p.b, p.a
    rc = iron[2] if k not in ("glass", "glacial") else a[2]
    p.px(3, 0, rc); p.px(4, 0, rc); p.px(2, 1, rc); p.px(5, 1, rc)       # ring
    if k == "grave":
        for y in range(2, 4):
            for x in range(3 - (y - 2), 5 + (y - 2)):
                p.px(x, y, b[4] if y == 2 else b[3])
        p.slab(1, 4, 6, 4)
    elif k == "coral":
        p.slab(1, 2, 6, 3)
        p.px(1, 1, a[3]); p.px(6, 1, a[3])
    elif k == "sandstone":
        p.slab(2, 2, 5, 2)
        p.slab(1, 3, 6, 3)
    else:
        p.slab(1, 2, 6, 3)
    y0 = 4 if k != "grave" else 5
    for y in range(y0, 9):
        for x in range(1, 7):
            edge = x in (1, 6)
            if edge:
                if k in ("glass", "glacial"):
                    p.px(x, y, a[2], 210)
                else:
                    p.mat(x, y, 1, y0, 6, 8, vertical=True)
            else:
                p.glow(x, y, 3 if (x, y) in ((3, 6), (4, 6), (3, 7)) else 2)
    p.slab(1, 9, 6, 9)
    if k == "wood":
        p.px(1, 5, a[3]); p.px(6, 5, a[3])
    if k == "mossy":
        p.px(1, 2, a[3]); p.px(2, 2, a[2]); p.px(6, 3, a[3])
    if k == "frost":
        p.px(2, 2, a[4]); p.px(5, 2, a[4])
    return p.done()


# ------------------------------------------------------------------ building extras
def kelp_cushion():
    p = Paint(BY["wood"], 10, 7)
    cushion_px(p, 0, 9, 1, 6)
    for (x, y) in ((1, 0), (2, 0), (8, 0)):                         # leafy tips at the seams
        p.px(x, y, kelp[4], 255)
    return p.done()


def any_sand():
    """Icon for the 'any sand' recipe ingredient: four sands side by side in one heap."""
    p = Paint(BY["sandstone"], 12, 10)
    cols = [ramp("as1", "#e4cf9c", dark=2, light=1), ramp("as2", "#e6a434", dark=2, light=1),
            ramp("as3", "#b8864e", dark=2, light=1), ramp("as4", "#a49a86", dark=2, light=1)]
    for x in range(12):
        hgt = 3 + int(5 * (1 - abs(x - 5.5) / 6.5))
        r = cols[x // 3]
        for y in range(10 - hgt, 10):
            p.px(x, y, r[3] if y == 10 - hgt else (r[2] if (x + y) % 4 else r[1]), 255)
    return p.done()


def fence(tall, left, right):
    """A wooden fence cell (8 px, 1 px spare each side for joining onto a pole). Every cell has
    its own pointed post; rails run to the edges that join a fence (or one step further onto a
    pole). No outline pass: drawn with its own dark edges so joined pieces stay seamless."""
    H = 16 if tall else 8
    cv = Canvas(10, H)
    b = woodr
    rails = (4, 10) if tall else (3,)
    for y in range(H):                                            # post, pointed on top
        for x in (4, 5):
            if y == 0 and x == 5:
                continue
            c = b[4] if x == 4 else b[2]
            if y == 0:
                c = b[5]
            cv.set(x, y, c)
        if y > 0:
            cv.set(3, y, b[0])
            cv.set(6, y, b[0])
    cv.set(3, 1, b[0]); cv.set(6, 1, b[0])
    for ry in rails:
        xa = 0 if left == 2 else (1 if left else 3)
        xb = 9 if right == 2 else (8 if right else 6)
        for x in range(xa, xb + 1):
            if 3 <= x <= 6:
                continue
            cv.set(x, ry - 1, b[0])
            cv.set(x, ry, b[4] if (x * 3) % 7 else b[3])
            cv.set(x, ry + 1, b[2])
            cv.set(x, ry + 2, b[0])
    for y in range(H - 1, H):
        for x in range(3, 7):
            cv.set(x, y, b[1])
    return cv


def pole(top):
    """A wood pole cell, ~70% of a block wide; the top piece of a stack is pointed."""
    cv = Canvas(10, 8)
    b = woodr
    for y in range(8):
        if top and y < 3:
            half = [0, 1, 2][y]
            xs = range(5 - half, 5 + half + 1) if half else range(4, 6)
        else:
            xs = range(2, 8)
        for x in xs:
            edge_l, edge_r = x == min(xs), x == max(xs)
            c = b[0] if (edge_l or edge_r) else (b[4] if x == min(xs) + 1 else (b[2] if (x + y * 3) % 5 == 0 else b[3]))
            cv.set(x, y, c)
    if not top:
        for x in range(3, 7):
            cv.set(x, 0, b[2])                                    # a little joint ring
    return cv


def workshop():
    """4 x 2 workbench (32 x 16) with a pipe column rising to 3 tiles (24 px) on the right: a
    wooden worktable, a circular saw blade through the top, a lamp on the pipe and a small
    stool tucked underneath."""
    p = Paint(BY["wood"], 32, 24, 9)
    b, a = woodr, BY["wood"]["a"]
    # pipe (behind the table)
    for y in range(0, 12):
        for x in range(26, 30):
            c = iron[3] if x == 27 else (iron[1] if x == 29 else iron[2])
            p.px(x, y, c, 255)
    for x in range(25, 31):
        p.px(x, 1, iron[3], 255)                                   # flange + rivets
        p.px(x, 6, iron[2], 255)
    p.px(25, 1, iron[4], 255); p.px(30, 6, iron[1], 255)
    for (x, y) in ((27, 0), (28, 0)):
        p.px(x, y, (40, 44, 52), 255)                              # the open end
    # the lamp on the pipe
    for x in (23, 24, 25):
        p.px(x, 3, iron[2], 255)
    for x in range(21, 25):
        p.px(x, 4, iron[3], 255)
    p.glow(21, 5, 2); p.glow(22, 5, 3); p.glow(23, 5, 3); p.glow(24, 5, 2)
    # tools hanging on the pipe
    p.px(30, 8, iron[4], 255); p.px(30, 9, b[3]); p.px(30, 10, b[3])
    # tabletop
    p.slab(0, 10, 31, 12)
    for x in range(0, 32, 6):
        p.px(x, 11, b[2])
    # saw blade through a slot in the top
    cx, cy = 12, 11
    for y in range(cy - 3, cy + 1):
        for x in range(cx - 3, cx + 4):
            d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
            if d <= 3.4:
                c = iron[3] if d > 2.4 else (iron[4] if (x + y) % 2 else iron[2])
                if d > 2.9 and (x + y) % 2 == 0:
                    c = iron[4]                                    # teeth
                p.px(x, y, c, 255)
    p.px(cx, cy - 1, iron[1], 255)
    # a plank and shavings on the top
    for x in range(17, 23):
        p.px(x, 9, b[4] if x < 22 else b[2])
    p.px(4, 9, a[3]); p.px(5, 9, a[2]); p.px(8, 9, b[4])
    # legs, a lower shelf
    p.post(1, 13, 2, 23)
    p.post(29, 13, 30, 23)
    p.post(15, 13, 16, 23)
    for x in range(17, 29):
        p.px(x, 18, b[3])
        p.px(x, 19, b[2])
    for (x, y) in ((19, 17), (20, 17), (21, 16), (24, 17), (25, 17)):
        p.px(x, y, iron[3] if x > 22 else b[4])                     # boxes / a hammer on the shelf
    # the stool tucked under the left half
    for x in range(5, 12):
        p.px(x, 17, b[4] if x < 11 else b[2])
        p.px(x, 18, b[2])
    for y in range(19, 24):
        p.px(5, y, b[3]); p.px(11, y, b[2])
    for y in range(13, 17):
        p.px(5, y, b[3])                                            # its back
    return p.done()


def kiln():
    """2 x 3 brick kiln: a domed firebox with a glowing mouth, a chimney and a glass bottle."""
    p = Paint(BY["sandstone"], 16, 24, 10)
    br = ramp("kiln_brick", "#9a4e3a", dark=3, light=2)
    for y in range(0, 9):                                         # chimney
        for x in range(9, 13):
            p.px(x, y, br[3] if (y + (x // 2)) % 3 else br[2], 255)
        p.px(9, y, br[4], 255); p.px(12, y, br[1], 255)
    for x in range(8, 14):
        p.px(x, 0, br[4], 255)
    for y in range(7, 24):                                        # dome
        for x in range(16):
            dy = (y - 15) / 9.0
            dx = (x - 7.5) / 8.0
            if y < 15 and dx * dx + dy * dy > 1.0:
                continue
            course = y % 3 == 2
            joint = (x + (y // 3) * 2) % 4 == 3
            c = br[1] if (course or joint) else (br[4] if x < 4 or y < 10 else br[3])
            p.px(x, y, c, 255)
    lr = [(120, 30, 10), (220, 90, 20), (255, 160, 40), (255, 230, 140)]
    for y in range(15, 22):                                       # the glowing mouth
        for x in range(4, 12):
            if y == 15 and x in (4, 11):
                continue
            i = 3 if (y > 18 and 6 <= x <= 9) else (2 if y > 16 else 1)
            p.px(x, y, lr[i], 255, emit=0.6 + 0.13 * i)
    for x in range(3, 13):
        p.px(x, 22, br[2], 255)
        p.px(x, 23, br[1], 255)
    for (x, y) in ((2, 6), (3, 6), (2, 7), (3, 7), (2, 5)):         # a glass bottle cooling on top
        p.px(x, y + 2, (190, 230, 245), 200)
    return p.done()


# ------------------------------------------------------------------ the Crumpler
crabp = ramp("fur_crabplate", "#7a4a2c", dark=2, light=3)            # King Crabnaut's shell (as crab gear)
CRUMP_HEAD = 3                                                     # ram head height (px)


def crumpler(rams=True):
    """2 x 3 crushing press. The frame: a supercrab-plate housing on top (rivets, a pressure
    gauge, two steam vents), iron guide posts down both sides and a heavy iron bed on feet.
    The two rams (rod + 6 px head) are drawn by crumpler.gd so they can pump; with rams=True
    they are painted in their rest place (the inventory icon)."""
    p = Paint(BY["wood"], 16, 24, 11)
    for y in range(1, 6):                                         # housing
        for x in range(16):
            c = crabp[3] if y > 1 else crabp[5]
            if x in (0, 15) or y == 5:
                c = crabp[1]
            elif x in (1,) or y == 2:
                c = crabp[4]
            p.px(x, y, c, 255)
    for x in (2, 13):
        p.px(x, 3, crabp[5], 255)                                 # rivets
        p.px(x, 4, crabp[0], 255)
    for (x, y) in ((7, 2), (8, 2), (6, 3), (9, 3), (7, 4), (8, 4)):   # pressure gauge
        p.px(x, y, iron[4], 255)
    p.px(7, 3, (240, 236, 220), 255); p.px(8, 3, (200, 40, 30), 255)
    for vx in (3, 11):                                            # steam vents on top
        p.px(vx, 0, iron[2], 255); p.px(vx + 1, 0, iron[3], 255)
    for y in range(6, 21):                                        # guide posts
        p.px(0, y, iron[1], 255); p.px(1, y, iron[3] if y % 4 else iron[4], 255)
        p.px(14, y, iron[2], 255); p.px(15, y, iron[1], 255)
    for x in range(16):                                           # bed + feet
        p.px(x, 21, iron[4] if 1 < x < 14 else iron[3], 255)
        p.px(x, 22, iron[2], 255)
    for x in (0, 1, 2, 13, 14, 15):
        p.px(x, 23, iron[1], 255)
    for x in range(3, 13):
        p.px(x, 23, (40, 44, 52), 255)                            # a dark gap under the bed
    p.px(14, 20, crabp[3], 255); p.px(15, 20, crabp[2], 255)       # a little chute lip
    if rams:
        for rx in (2, 8):
            for y in range(6, 8):
                p.px(rx + 2, y, iron[3], 255); p.px(rx + 3, y, iron[2], 255)
            _crump_head(p, rx, 8)
    return p.done()


def _crump_head(p, rx, y0):
    for dy in range(CRUMP_HEAD):
        for x in range(rx, rx + 6):
            c = crabp[4] if dy == 0 else (crabp[2] if dy == CRUMP_HEAD - 1 else crabp[3])
            if x in (rx, rx + 5):
                c = crabp[1]
            p.px(x, y0 + dy, c, 255)
    p.px(rx + 1, y0 + CRUMP_HEAD - 1, iron[4], 255)                # a steel striking face
    for x in range(rx + 1, rx + 5):
        p.px(x, y0 + CRUMP_HEAD - 1, iron[3], 255)


def crumpler_ram():
    """One ram head (6 x 3, plus the 1 px outline); its rod is drawn by crumpler.gd."""
    p = Paint(BY["wood"], 6, CRUMP_HEAD, 12)
    _crump_head(p, 0, 0)
    return p.done()


# ------------------------------------------------------------------ manifest data
def items():
    out = []
    for st in SETS:
        n, k = st["name"], st["key"]
        lc = st["light"]
        d = {
            "chair": dict(type="furniture", w=1, h=2, desc=f"A {n.lower()} chair. Somewhere to rest your fins."),
            "table": dict(type="furniture", w=3, h=2, desc=f"A {n.lower()} table for your home."),
            "door": dict(type="furniture", w=1, h=3, door=True, sprite=f"assets/items/{k}_door.png",
                         sprite_open=f"assets/items/{k}_door_open.png",
                         desc="Blocks the way when closed. Right-click to open or close."),
            "chest": dict(type="furniture", w=2, h=2, chest=30,
                          lid_frames=[f"assets/items/{k}_chest_half.png", f"assets/items/{k}_chest_open.png"],
                          desc="Storage for 30 stacks. Right-click to open. Mine it to pick it up; whatever is inside spills out."),
            "sofa": dict(type="furniture", w=3, h=2, desc=f"A {n.lower()} sofa with two soft kelp cushions."),
            "lamp": dict(type="furniture", w=1, h=3, lamp=True, light=1.2, light_col=lc, light_at=[4, 6],
                         sprite_off=f"assets/items/{k}_lamp_off.png",
                         desc=f"A standing lamp with its own {n.lower()} glow. Right-click to switch it on or off."),
            "chandelier": dict(type="furniture", w=3, h=2, hang=True, light=1.6, light_col=lc, light_at=[12, 6],
                               desc=f"A hanging {n.lower()} chandelier. Place it under a ceiling, a chain or a rope."),
            "lantern": dict(type="light", light=2.2, place=True, light_col=lc,
                            desc="Held: widens your light. Click: place it on a floor, a ceiling, a wall, or the end of "
                                 "a chain or rope. Dig to pick back up."),
        }
        for piece in PIECES:
            pid = item_id(st, piece)
            name = f"{n} {piece.capitalize()}"
            if piece == "lantern" and k == "wood":
                name = "Wooden Lantern"
            out.append(dict(id=pid, name=name, furniture_set=k, **d[piece]))
    out += [
        dict(id="kelp_cushion", name="Kelp Cushion", type="throwable", kind="cushion",
             desc="A soft, leafy cushion woven from kelp rope. Two go on every sofa. Throw it (left click): it drifts a "
                  "few blocks and floats there for 20 s (5 at most at once). Hit it, swim into it or let an ally bump it "
                  "and it bursts in a puff of kelp, dealing 7 damage to creatures close by. Just for fun."),
        dict(id="workshop", name="Workshop", type="furniture", w=4, h=3, heights=[2, 2, 2, 3], station=True,
             light_col="ffd75e", light=0.8, light_at=[23, 6],
             desc="Crafting station (4 x 2, its pipe stands 3 tall): a worktable with a saw. Stand near it to make "
                  "furniture of rock, ice, coral, sandstone and wood. It also does everything a Coral Platform does, so the platform is no longer needed."),
        dict(id="kiln", name="Kiln", type="furniture", w=2, h=3, station=True, light_col="ff8a30",
             desc="Crafting station: a brick kiln with a roaring mouth. Stand near it to make glass furniture."),
        dict(id="crumpler", name="Crumpler", type="furniture", w=2, h=3, station=True, chest=1, crumpler=True,
             sprite="assets/items/crumpler_frame.png", ram="assets/items/crumpler_ram.png",
             desc="A steam press with two slow-pumping rams (2 wide, 3 tall). Right-click it, put anything in its "
                  "one slot and close your bag: the rams crush it into the same number of Reef Rock in 2 seconds (coral becomes Coral Blocks: the only way to make them)."),
        dict(id="wood_fence", name="Wooden Fence", type="furniture", w=1, h=2, fence="tall",
             desc="Decor (2 tall) you can swim through, like a background wall. Fences join up when placed side by "
                  "side, and join onto wood poles."),
        dict(id="short_fence", name="Short Wooden Fence", type="furniture", w=1, h=1, fence="short",
             desc="A low fence (1 tall), decor you can swim through. Joins neighbouring fences and wood poles."),
        dict(id="wood_pole", name="Wood Pole", type="furniture", w=1, h=1, fence="pole",
             desc="A thin wooden pole, decor you can swim through. Place more on top to make it taller; the top "
                  "is always pointed. Fences join onto it."),
        dict(id="frost_brick", name="Frost Rock Bricks", type="block", tile=27,
             desc="Crafted frost rock bricks: a building block. Also makes Frost Rock Brick Walls."),
        dict(id="mossy_brick", name="Mossy Rock Bricks", type="block", tile=28,
             desc="Crafted mossy rock bricks: a building block. Also makes Mossy Rock Brick Walls."),
        dict(id="coral_brick", name="Coral Bricks", type="block", tile=29,
             desc="Crafted coral bricks: a building block. Also makes Coral Brick Walls."),
        dict(id="grave_brick", name="Grave Rock Bricks", type="block", tile=30,
             desc="Crafted grave rock bricks: a building block. Also makes Grave Rock Brick Walls."),
        dict(id="sandstone", name="Sandstone", type="block", tile=31,
             desc="Smooth carved sandstone, made from any sand and reef rock. A building block and the Sandstone furniture material."),
        dict(id="frost_brick_wall", name="Frost Rock Brick Wall", type="wall", wall=27, desc="Background wall of frost rock bricks."),
        dict(id="mossy_brick_wall", name="Mossy Rock Brick Wall", type="wall", wall=28, desc="Background wall of mossy rock bricks."),
        dict(id="coral_brick_wall", name="Coral Brick Wall", type="wall", wall=29, desc="Background wall of coral bricks."),
        dict(id="grave_brick_wall", name="Grave Rock Brick Wall", type="wall", wall=30, desc="Background wall of grave rock bricks."),
        dict(id="any_sand", name="Any Sand", type="group", group=["sand", "golden_sand", "hardsand", "wreck_sand"],
             desc="Recipe ingredient: any sand works - Sand, Golden Sand, Hardened Sand or Wreck Sand."),
    ]
    return out


def recipes():
    out = []
    for st in SETS:
        k, m = st["key"], st["mat"]
        glass = k == "glass"
        bench = "kiln" if glass else "workshop"
        shelf = "kiln" if glass else "coral_shelf"
        r = {
            "chair": ([[m, 4]], shelf if k == "coral" else bench),
            "table": ([[m, 8]], shelf if k == "coral" else bench),
            "door": ([[m, 6]], shelf if k == "coral" else bench),
            "chest": ([[m, 8], [st.get("bar", "iron_bar"), 2]], shelf if k in ("wood", "coral", "glass") else bench),
            "sofa": ([[m, 8], ["kelp_cushion", 2]], bench),
            "lamp": ([[m, 4], ["biog", 1]], bench),
            "chandelier": ([[m, 1], ["biog", 5], ["glass_block", 5], ["chain", 1]], bench),
            "lantern": ([["biog", 3], [m, 3]], shelf if k in ("wood", "coral", "glass") else bench),
        }
        for piece in PIECES:
            ins, sta = r[piece]
            if piece == "chandelier" and glass:
                ins = [["glass_block", 6], ["biog", 5], ["chain", 1]]   # 1 matching block + 5 glass
            out.append(dict(output=item_id(st, piece), count=1, inputs=ins, station=sta))
    S = "coral_shelf"
    for rock, brick in (("frost_rock", "frost_brick"), ("mossy_rock", "mossy_brick"), ("coralstone", "coral_brick"),
                        ("grave_rock", "grave_brick")):
        out.append(dict(output=brick, count=5, inputs=[[rock, 4], ["pebbles", 1]], station=S))
        out.append(dict(output=brick + "_wall", count=4, inputs=[[brick, 1]], station=S))
    out += [
        dict(output="sandstone", count=1, inputs=[["any_sand", 1], ["reefrock", 1]], station=S),
        dict(output="kelp_cushion", count=1, inputs=[["kelp_rope", 10]], station="loom"),
        dict(output="workshop", count=1, inputs=[["chain", 20], ["wood", 30], ["iron_bar", 3]], station=S),
        dict(output="kiln", count=1, inputs=[["glass_block", 10], ["iron_bar", 4], ["charged_crystal", 5]], station=S),
        dict(output="crumpler", count=1, inputs=[["iron_bar", 10], ["supercrab_plate", 5]], station="workshop"),
        dict(output="wood_fence", count=2, inputs=[["wood", 1]], station=S),
        dict(output="short_fence", count=4, inputs=[["wood", 1]], station=S),
        dict(output="wood_pole", count=4, inputs=[["wood", 1]], station=S),
    ]
    return out


def art():
    """name -> canvas; every name is exported as assets/items/<name>.png."""
    out = {}
    for st in SETS:
        k = st["key"]
        out[f"{k}_chair"] = chair(st)
        out[f"{k}_table"] = table(st)
        out[f"{k}_door"] = door(st, False)
        out[f"{k}_door_open"] = door(st, True)
        out[f"{k}_chest"] = chest(st, 0)
        out[f"{k}_chest_half"] = chest(st, 1)
        out[f"{k}_chest_open"] = chest(st, 2)
        out[f"{k}_sofa"] = sofa(st)
        out[f"{k}_lamp"] = lamp(st, True)
        out[f"{k}_lamp_off"] = lamp(st, False)
        out[f"{k}_chandelier"] = chandelier(st)
        out[item_id(st, "lantern")] = lantern(st)
    out["kelp_cushion"] = kelp_cushion()
    out["any_sand"] = any_sand()
    out["workshop"] = workshop()
    out["kiln"] = kiln()
    out["crumpler"] = crumpler(True)
    out["crumpler_frame"] = crumpler(False)
    out["crumpler_ram"] = crumpler_ram()
    for tall, nm in ((True, "wood_fence"), (False, "short_fence")):
        for left in (0, 1, 2):
            for right in (0, 1, 2):
                out[f"fence/{nm}_{left}{right}"] = fence(tall, left, right)
        out[nm] = fence(tall, 1, 1)
    out["fence/wood_pole_top"] = pole(True)
    out["fence/wood_pole_mid"] = pole(False)
    out["wood_pole"] = pole(True)
    return out
