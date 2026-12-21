"""Sea sponges and training dummies (imported by items.py, which owns the item manifest: run
`py draw.py art/items/items.py`).

  sponge         Material: broken off the bright yellow sea sponges that grow (rarely) on any
                 floor, surface or underground. They grow back.
  dummy          Furniture (2 x 3): 10 sponges at the Coral Platform. A yellow sponge mermaid (big
                 head, body, tail) on a wooden stand. Hit it to read your damage (dummy.gd).
  large_dummy    Furniture (3 x 5): 100 sponges at the Coral Platform. The same, bigger.
World decor (kinds `sponge` 2 x 2 and `sponge_small` 1 x 1, assets/decor/sponge/) is drawn here too
and written to its own decor manifest by `decor()`."""
import math
import random

from pixelkit import Canvas, ramp, shade

sp = ramp("sea_sponge", "#f2cc2e", dark=3, light=2, hue_shift=0.02)     # 0 darkest .. 5 brightest
stand = ramp("dummy_stand", "#7a5232", dark=2, light=2)
seam = ramp("dummy_seam", "#b8862a", dark=1, light=1)
target = ramp("dummy_target", "#d8483a", dark=1, light=1)
INK = (40, 26, 18)


def _porous(cv, inside, seed, holes=0.07, light=(-1, -1)):
    """Fill every pixel where inside(x, y) with sponge: lit from the top-left, shadowed bottom-right,
    pitted with little cheese holes (a dark pit, a shadowed lip above, a lit lip below)."""
    rnd = random.Random(seed)
    pts = [(x, y) for y in range(cv.h) for x in range(cv.w) if inside(x, y)]
    if not pts:
        return
    on = set(pts)
    for (x, y) in pts:
        up = (x + light[0], y + light[1]) not in on
        dn = (x - light[0], y - light[1]) not in on
        cv.set(x, y, sp[4] if up else (sp[2] if dn else sp[3]))
    for (x, y) in pts:
        if rnd.random() < holes and (x, y - 1) in on and (x, y + 1) in on and (x - 1, y) in on and (x + 1, y) in on:
            big = rnd.random() < 0.3 and (x + 1, y + 1) in on
            cv.set(x, y, sp[0])
            if big:
                cv.set(x + 1, y, sp[1])
                cv.set(x, y + 1, sp[1])
            cv.set(x, y - 1, sp[2])
            if (x, y + (2 if big else 1)) in on:
                cv.set(x, y + (2 if big else 1), sp[5])


def _blobs(blobs):
    """inside() for a union of ellipses [(cx, cy, rx, ry)]."""
    def f(x, y):
        return any(((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1.0 for cx, cy, rx, ry in blobs)
    return f


# ------------------------------------------------------------------ world decor
def sponge_big(v):
    """The 2 x 2 sponge: a lumpy organic clump (drawn 14 x 14, 16 x 16 outlined)."""
    rnd = random.Random(40 + v)
    cv = Canvas(14, 14)
    blobs = [(7.0, 9.0, 6.4, 5.0), (4.5 + rnd.uniform(-0.6, 0.6), 5.5, 3.6, 4.4), (9.5 + rnd.uniform(-0.6, 0.6), 4.6, 3.4, 4.2)]
    if v == 1:
        blobs.append((7.0, 2.8, 2.4, 2.4))                     # a little tube on top
    _porous(cv, _blobs(blobs), 70 + v, holes=0.09)
    for (cx, cy) in ([(4.5, 2.6), (9.5, 1.6)] if v == 0 else [(7.0, 1.4)]):   # open tube mouths
        cv.set(int(cx), int(cy) + 1, sp[0])
        cv.set(int(cx) - 1, int(cy) + 1, sp[1])
    return shade.outline(cv, darken=3)


def sponge_small(v):
    """A 1 x 1 sponge beside the big one (drawn 6-7 px, outlined)."""
    rnd = random.Random(90 + v)
    w, h = [(6, 5), (6, 6), (5, 6)][v]
    cv = Canvas(w, h)
    _porous(cv, _blobs([(w / 2, h / 2 + 0.4, w / 2, h / 2), (w / 2 + rnd.uniform(-1, 1), h / 2 - 0.6, w / 2.6, h / 2.2)]),
            120 + v, holes=0.12)
    return shade.outline(cv, darken=3)


def decor():
    """name -> (canvas, kind, desc) for assets/decor/sponge/."""
    out = {}
    for v in range(2):
        out[f"sponge_big_{v}"] = (sponge_big(v), "sponge", "A bright yellow sea sponge, 2 x 2, pitted with holes like cheese. Breaks for a Sponge; grows back.")
    for v in range(3):
        out[f"sponge_small_{v}"] = (sponge_small(v), "sponge_small", "A little yellow sea sponge growing beside a big one. Breaks for a Sponge; grows back.")
    return out


# ------------------------------------------------------------------ items
SPONGE_ICON_BLOBS = [(5.5, 5.5, 5.2, 4.0), (3.5, 3.5, 2.8, 2.6), (7.5, 3.2, 2.8, 2.6)]


def sponge_icon():
    cv = Canvas(11, 9)
    _porous(cv, _blobs(SPONGE_ICON_BLOBS), 7, holes=0.12)
    return shade.outline(cv, darken=3)


def dummy(k, size=None):
    """The training dummy: a yellow sponge mermaid on a wooden stand. k = 1 (2 x 3 tiles, 16 x 24)
    or the large one k = 1.6 (3 x 5 tiles, 24 x 40). Drawn 2 px smaller and outlined."""
    W, H = (14, 22) if k == 1 else ((22, 38) if k < 3 else (60, 78))     # ultra: 10 x 10 tiles
    if size:                                                   # an inventory icon of a big one (fits the slot)
        W, H = size
    cv = Canvas(W, H)
    cx = W / 2
    s = (H - 2) / 20.0                                         # body units (20 tall)
    # the stand: a plank base and a post running up into the body
    base_h = max(2, round(1.6 * s))
    for y in range(H - base_h, H):
        for x in range(1, W - 1):
            cv.set(x, y, stand[3] if y == H - base_h else (stand[1] if x in (1, W - 2) else stand[2]))
    pw = 2 if k == 1 else 3
    for y in range(int(H * 0.5), H - base_h):
        for x in range(int(cx - pw / 2), int(cx - pw / 2) + pw):
            cv.set(x, y, stand[3] if x == int(cx - pw / 2) else stand[1])
    # the sponge mermaid: big head, round body, a tail curling down to one side with its fin
    head = (cx, 4.6 * s, 4.4 * s, 4.2 * s)
    body = (cx, 10.6 * s, 3.6 * s, 3.2 * s)
    tail = []
    for i in range(7):                                         # tapering tail, curling right
        t = i / 6.0
        tail.append((cx + 0.4 * s + 2.4 * s * t * t, (12.8 + 3.6 * t) * s, (2.6 - 1.7 * t) * s, (1.9 - 0.9 * t) * s))
    fin = [(cx + 3.6 * s, 16.2 * s, 1.3 * s, 2.2 * s), (cx + 4.6 * s, 17.4 * s, 2.0 * s, 1.0 * s)]
    arms = [(cx - 3.8 * s, 10.4 * s, 1.3 * s, 2.0 * s), (cx + 3.8 * s, 10.4 * s, 1.3 * s, 2.0 * s)]
    inside = _blobs([head, body] + tail + fin + arms)
    _porous(cv, inside, 300 + int(k * 10), holes=0.05 if k == 1 else 0.06)
    # stitched seams: neck and waist
    for (yy, rx) in ((round(8.2 * s), 2.6 * s), (round(12.9 * s), 2.2 * s)):
        for x in range(int(cx - rx), int(cx + rx) + 1):
            if inside(x, yy) and x % 2 == 0:
                cv.set(x, yy, seam[0])
    # a painted target on the chest (the small one is too small for it)
    tcx, tcy = cx - 0.5, 10.6 * s
    for y in (range(H) if k > 1 else []):
        for x in range(W):
            d = math.hypot(x + 0.5 - tcx - 0.5, y + 0.5 - tcy)
            if d < 1.0 * s + 0.6:
                cv.set(x, y, target[2] if d < 0.5 * s + 0.4 else (sp[4] if d < 0.85 * s + 0.4 else target[1]))
    # face: button eyes and a stitched smile
    ey = round(4.2 * s)
    ex = max(2, round(1.6 * s))
    for sx in (-1, 1):
        x = round(cx - 0.5 + sx * ex)
        cv.set(x, ey, INK)
        if k > 1:
            cv.set(x + 1, ey, INK)
            cv.set(x, ey + 1, INK)
            cv.set(x + 1, ey + 1, (90, 70, 50))
        cv.set(x - (0 if k > 1 else 0), ey - 1, sp[5])
    my = round(6.4 * s)
    for i, x in enumerate(range(round(cx - 1.4 * s), round(cx + 1.4 * s))):
        cv.set(x, my + (1 if 0 < i < round(2.8 * s) - 1 else 0), seam[0])
    return shade.outline(cv, darken=3)


def items():
    return [
        dict(id="sponge", name="Sponge", type="material",
             desc="A soft, bright yellow chunk of sea sponge, full of holes. Broken off the sea sponges that grow "
                  "(rarely) on the seabed and in caves; they grow back. 10 make a Training Dummy."),
        dict(id="dummy", name="Training Dummy", type="furniture", w=2, h=3, dummy=1,
             desc="A yellow sponge mermaid (2 x 3) on a wooden stand. Hit it to see the damage you deal: it never "
                  "breaks, just wobbles and sheds bits of sponge. You can swim through it."),
        dict(id="ultra_dummy", name="Ultra Training Dummy", type="furniture", w=10, h=10, dummy=3,
             sprite="assets/items/ultra_dummy_world.png",
             desc="A colossal yellow sponge mermaid (10 x 10) on a massive stand, built for testing boss-sized "
                  "hits and wide weapons. Shows every hit's damage and never breaks. You can swim through it."),
        dict(id="large_dummy", name="Large Training Dummy", type="furniture", w=3, h=5, dummy=2,
             sprite="assets/items/large_dummy_world.png",
             desc="A big yellow sponge mermaid (3 x 5) on a sturdy stand. Shows the damage you deal like the Training "
                  "Dummy, wobbling heavily with every hit. You can swim through it."),
    ]


def recipes():
    return [
        dict(output="dummy", count=1, inputs=[["sponge", 10]], station="coral_shelf"),
        dict(output="large_dummy", count=1, inputs=[["sponge", 100]], station="coral_shelf"),
        dict(output="ultra_dummy", count=1, inputs=[["sponge", 200]], station="coral_shelf"),
    ]


SOURCES = {
    "sponge": "Break a sea sponge (2 x 2 sponges and the little ones beside them; rare, on any floor, surface or underground). They grow back.",
}


def art(icon):
    """name -> canvas, exported as assets/items/<name>.png."""
    # the big dummies' item icons fit a slot (24 x 24); the placed dummy uses the *_world sprite
    return {"sponge": sponge_icon(), "dummy": dummy(1),
            "large_dummy": dummy(1.6, (16, 22)), "large_dummy_world": dummy(1.6),
            "ultra_dummy": dummy(4, (20, 22)), "ultra_dummy_world": dummy(4)}
