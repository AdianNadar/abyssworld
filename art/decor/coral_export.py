"""Coral redo: export every reviewed coral type into the game.

Renders each type's sprites (every colour x size x mount x VARIANTS random versions) with the same
functions as the review sheets, packs them into one sheet per type and writes the manifest:

  game/assets/decor/coral/<type>.png      packed sprites
  game/assets/decor/coral/coral.json      [{type, name, category, file, desc, soft, cols, sprites: [...]}]

Sprite entry: mount floor / wall / ceil, size (blocks tall, or blocks out from the wall), col (colour
index into the type's 7), glow (the type's one neon variant: lights up, drops biog), family (warm /
pale / cool, for biome colour schemes), v (variant), rect [x, y, w, h] on the sheet.
Wall sprites grow out of a rock face on their RIGHT (the game mirrors them for the other side);
floor sprites stand on their bottom row, ceiling sprites hang from their top row.

  py draw.py art/decor/coral_export.py      (slow: ~1900 sprites; CORAL_ONLY=brain,tube re-exports just those)
"""
import importlib
import json
import os
import sys

import numpy as np
from PIL import Image

from art.decor.coral_palette import TYPE_COLS, GLOW, PAL
from art.decor.coral_shelf import ROCK

EXPORT = {}
REVIEW = []
GAME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "assets", "decor", "coral")
VARIANTS = 2
SHEET_W = 1024

# type -> (module, floor fn, floor sizes, wall fn or None, ceiling sizes (floor fn with hang=True), desc, soft)
TYPES = {
    "brain": ("coral_brain", "brain", (1, 2, 3), None, (), "Brain coral: maze-ridged domes, sometimes two colonies grown together.", False),
    "boulder": ("coral_boulder", "boulder", (1, 2, 3), None, (), "Boulder (star) coral: knobbly massive heads packed with polyp cups.", False),
    "tube": ("coral_tube", "tube_coral", (1, 2, 3), None, (), "Tube coral: clusters of hollow flared tubes.", False),
    "shelf": ("coral_shelf", "shelf", (1, 2, 3), "wall_shelf", (), "Elephant-ear shelf: stacked lobed caps on stalks; jutting half-caps on walls.", False),
    "table": ("coral_table", "table", (1, 2, 3), "wall_table", (), "Table coral: thin flat plates on stalks; braced plates on walls.", False),
    "lettuce": ("coral_lettuce", "lettuce", (1, 2, 3), "wall_lettuce", (), "Lettuce coral: ruffled pleated sheets in rosettes.", False),
    "scroll": ("coral_scroll", "scroll", (1, 2, 3), None, (), "Scroll coral: funnel-flared spirals.", False),
    "staghorn": ("coral_staghorn", "staghorn", (1, 2, 3), "wall_staghorn", (), "Staghorn: forking antler branches with pale tips.", False),
    "cauliflower": ("coral_cauliflower", "cauliflower", (1, 2, 3), "wall_cauliflower", (), "Cauliflower coral: rounded bushes of stubby knobs.", False),
    "seafan": ("coral_seafan", "seafan", (1, 2, 3, 4), "wall_seafan", (), "Giant sea fan: flat lattice fans on short stalks.", True),
    "softtree": ("coral_softtree", "softtree", (1, 2, 3, 4), "wall_softtree", (1, 2, 3), "Soft tree coral: translucent trunks topped with polyp bunches.", True),
    "seawhip": ("coral_seawhip", "seawhip", (1, 2, 3, 4), "wall_seawhip", (1, 2, 3), "Sea whip: clumps of long fuzzy whips.", True),
    "redwhip": ("coral_redwhip", "redwhip", (1, 2, 3), "wall_redwhip", (), "Red whip / wire coral: long thin whips, some corkscrewed.", True),
    "black": ("coral_black", "black", (1, 2, 3), "wall_black", (), "Black coral: feathery bottlebrush stems.", True),
    "fire": ("coral_fire", "fire", (1, 2, 3), "wall_fire", (), "Fire coral: mustard blades with white crusted tips.", False),
    "toadstool": ("coral_toadstool", "toadstool", (1, 2, 3), None, (), "Toadstool leather coral: thick caps furred with polyps.", True),
    "xenia": ("coral_xenia", "xenia", (1, 2, 3), "wall_xenia", (), "Xenia: pulsing pom-poms of feathery polyps on short stalks.", True),
    "flowerpot": ("coral_flowerpot", "flowerpot", (1, 2, 3), "wall_flowerpot", (), "Flowerpot coral: domes hidden under daisy-crowned polyps.", True),
    "galaxy": ("coral_galaxy", "galaxy", (1, 2, 3), "wall_galaxy", (), "Galaxy coral: mounds bristling with raised star cups.", False),
    "anemone": ("coral_anemone", "anemone", (1, 2, 3), "wall_anemone", (), "Anemone: a fleshy column crowned with long curling tentacles.", True),
    "mushroom": ("coral_mushroom", "mushroom", (1, 2, 3), "wall_mushroom", (1, 2, 3), "Mushroom disc: clusters of striped or spotted discs on short stalks.", False),
}
WARM = {"coral_red", "orange", "neon_orange", "gold", "ochre", "rust", "rust_b", "tan", "peach", "olive", "rose_n", "rose"}
PALE = {"cream", "cream_n", "lilac", "sky", "mint", "tan_b"}
ROCK_RGB = {tuple(c[:3]) for c in ROCK}


def family(body):
    return "warm" if body in WARM else "pale" if body in PALE else "cool"


class _Shade:
    """Stands in for pixelkit.shade inside a coral module: drops the review rock strip before the
    outline, so wall sprites come out as coral only."""

    def __init__(self, real):
        self.real = real

    def outline(self, cv, *a, **k):
        px = cv.px
        rgb = px[:, :, :3]
        m = np.zeros(px.shape[:2], bool)
        for c in ROCK_RGB:
            m |= (rgb[:, :, 0] == c[0]) & (rgb[:, :, 1] == c[1]) & (rgb[:, :, 2] == c[2])
        px[m, 3] = 0
        return self.real.outline(cv, *a, **k)

    def __getattr__(self, n):
        return getattr(self.real, n)


def _call(fn, r, b, seed, acc, **kw):
    try:
        return fn(r, b, seed, acc=acc, **kw)
    except TypeError:
        return fn(r, b, seed, **kw)                                       # (shelf: no accent ramp)


def render_type(t):
    mod_name, ffn, fsizes, wfn, csizes, desc, soft = TYPES[t]
    mod = importlib.import_module("art.decor." + mod_name)
    mod.shade = _Shade(mod.shade)
    floor_fn = getattr(mod, ffn)
    wall_fn = getattr(mod, wfn) if wfn else None
    out = []
    for ci, (label, body, acc) in enumerate(TYPE_COLS[t]):
        r, a = PAL[body], PAL[acc]
        if hasattr(mod, "SPOTS"):
            mod.SPOTS[0] = "spots" in label
        glow = GLOW.get(t) == label
        base = {"col": ci, "label": label, "glow": glow, "family": family(body),
                "light": "#%02x%02x%02x" % tuple(a[min(5, len(a) - 1)][:3])}
        jobs = [("floor", s) for s in fsizes] + ([("wall", s) for s in (1, 2, 3)] if wall_fn else []) \
            + [("ceil", s) for s in csizes]
        for mount, s in jobs:
            for v in range(VARIANTS):
                seed = 1000 + ci * 97 + s * 13 + v * 5 + {"floor": 0, "wall": 1, "ceil": 2}[mount] * 3
                if mount == "floor":
                    cv = _call(floor_fn, r, s, seed, a)
                elif mount == "wall":
                    cv = _call(wall_fn, r, s, seed, a)
                else:
                    cv = _call(floor_fn, r, s, seed, a, hang=True)
                out.append((dict(base, mount=mount, size=s, v=v), cv.image(1)))
    return desc, soft, out


def pack(items):
    """Shelf-pack PIL images; returns (sheet, rects)."""
    order = sorted(range(len(items)), key=lambda i: -items[i].height)
    x = y = row_h = 0
    rects = [None] * len(items)
    for i in order:
        im = items[i]
        if x + im.width > SHEET_W:
            x, y, row_h = 0, y + row_h + 1, 0
        rects[i] = (x, y, im.width, im.height)
        x += im.width + 1
        row_h = max(row_h, im.height)
    sheet = Image.new("RGBA", (SHEET_W, y + row_h + 1), (0, 0, 0, 0))
    for i, im in enumerate(items):
        sheet.paste(im, rects[i][:2])
    return sheet, rects


def build():
    os.makedirs(GAME, exist_ok=True)
    only = [a for a in os.environ.get("CORAL_ONLY", "").split(",") if a in TYPES]
    path = os.path.join(GAME, "coral.json")
    old = {}
    if only and os.path.exists(path):
        old = {e["type"]: e for e in json.load(open(path))}
    types = []
    for t in TYPES:
        if only and t not in only:
            if t in old:
                types.append(old[t])
            continue
        desc, soft, out = render_type(t)
        sheet, rects = pack([im for _, im in out])
        sheet.save(os.path.join(GAME, t + ".png"))
        sprites = [dict(e, rect=list(rc)) for (e, _), rc in zip(out, rects)]
        types.append({"type": t, "name": "coral_" + t, "category": "decor", "kind": "coral",
                      "file": "assets/decor/coral/%s.png" % t, "desc": desc, "soft": soft,
                      "sheet": "res://assets/decor/coral/%s.png" % t,
                      "cols": [lab for lab, _, _ in TYPE_COLS[t]], "sprites": sprites})
        print(t, len(sprites), sheet.size, flush=True)
    json.dump(types, open(path, "w"), indent=0)
    print(path)
    return {}
