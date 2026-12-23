"""Wall-mounted light sprites (imported by items.py): `<id>_wall.png` (+ `_wall_glow.png`).

Every placeable light gets a version for a block on its LEFT (the engine mirrors it for a block on
the right): a riveted wall plate flush against the block and a bracket arm, with
  lanterns  hanging from the end of the arm by their ring, and
  torches   (Glow Patch, Titanium Torch) leaning out of a cup at the end of a braced arm.
Built from each light's finished icon, so a resprite carries over. items.json gets
  wall_sprite  the sheet,
  wall_off     [x, y] of the sheet's top-left from the cell's top-left (left mount),
  wall_light   [x, y] of the light / flame in the sheet.
"""
import numpy as np

from pixelkit import Canvas, ramp

from material_art import IRON, GOLD, TI

LANTERNS = ["frost_lantern", "glacial_lantern", "mossy_lantern", "coral_lantern", "grave_lantern",
            "sandstone_lantern", "glow_lantern", "glass_lantern", "gold_lantern", "titanium_lantern"]
TORCHES = ["glow_patch", "titanium_torch"]
LIGHTS = LANTERNS + TORCHES

INK = (16, 20, 34, 255)
BRASS = ramp("sconce_brass", "#b08a48", dark=2, light=2)


def _metal(lid):
    return GOLD if lid.startswith("gold") else TI if lid.startswith("titanium") else \
        BRASS if lid in ("sandstone_lantern", "glow_patch") else IRON


def _six(r):
    n = len(r)
    return [r[min(n - 1, round(i * (n - 1) / 5))] for i in range(6)]


def _plate(cv, y0, y1, m):
    """A riveted plate against the wall, x 0..2, rows y0..y1 (outline included)."""
    cv.rect(0, y0, 2, y1, INK)
    for y in range(y0 + 1, y1):
        cv.set(1, y, m[3] if y < (y0 + y1) // 2 else m[2])
    cv.set(1, y0 + 1, m[5]); cv.set(1, y1 - 1, m[1])


def _shear(src, lean):
    """Lean a sprite: each row above the base shifts right by (rows above base) * lean px."""
    k = src.k
    shift = [int(round((src.h - 1 - y) * lean)) for y in range(src.h)]
    out = Canvas(src.w + max(shift), src.h)
    for y in range(src.h):
        s = shift[y] * k
        out.px[y * k:(y + 1) * k, s:s + src.pw] = src.px[y * k:(y + 1) * k]
        out.emit[y * k:(y + 1) * k, s:s + src.pw] = src.emit[y * k:(y + 1) * k]
    return out


def lantern_wall(icon, m):
    """Lantern (10 x 12 with outline): arm at the top, the lantern hung from its end."""
    cv = Canvas(15, 16)
    _plate(cv, 0, 7, m)
    for x in range(3, 11):                       # the arm: a two-tone bar between outlines
        cv.set(x, 0, INK); cv.set(x, 3, INK)
        cv.set(x, 1, m[4] if x < 7 else m[3]); cv.set(x, 2, m[2])
    for y in range(4):
        cv.set(11, y, INK)
    cv.set(3, 4, INK); cv.set(4, 4, INK); cv.set(3, 5, INK)     # brace under the arm
    cv.set(4, 4, m[2])
    cv.set(10, 4, INK)                           # hook down to the ring
    cv.paste(icon, 5, 4)
    return cv, [-1, -8], [10, 11]


def torch_wall(icon, m):
    """Torch (10 x 14 with outline): leans out of a cup on a braced arm."""
    t = _shear(icon, 0.17)
    cv = Canvas(3 + t.w, t.h + 3)
    base = t.h - 2                               # the torch's foot row in the sheet
    cv.paste(t, 2, 0)
    _plate(cv, base - 3, base + 3, m)
    for x in range(3, 8):                        # arm along the foot
        cv.set(x, base + 1, INK); cv.set(x, base + 3, INK)
        cv.set(x, base + 2, m[3])
    for x in range(4, 8):                        # the cup round the foot
        cv.set(x, base, m[4] if x < 6 else m[2])
    cv.set(3, base, INK); cv.set(8, base, INK); cv.set(8, base + 1, INK); cv.set(8, base + 2, INK)
    return cv, [-1, -(base - 4)], [9, 4]


def art(out):
    """out: the finished item canvases. Returns {"<id>_wall": canvas} and fills META."""
    res = {}
    for lid in LIGHTS:
        if lid not in out:
            continue
        m = _six(_metal(lid))
        cv, off, light = (lantern_wall if lid in LANTERNS else torch_wall)(out[lid], m)
        res[lid + "_wall"] = cv
        META[lid] = {"wall_sprite": f"assets/items/{lid}_wall.png", "wall_off": off, "wall_light": light}
    return res


META = {}
