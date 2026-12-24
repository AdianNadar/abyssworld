"""Armour icons, redrawn so every set looks like what it is made of (imported by items.py; replaces
the old shared HELM / MAIL / GREAVES grids). Same bevel shading as tool_art.py.

Base shapes (14 x 14): helmet = a dome with a face opening, chest = a torso with shoulder plates,
tail = a mermaid tail guard from a waist belt down to a fin. Each set reshapes and dresses them:

  coral        branching coral spikes on the helm, polyps, kelp-green trim, a pink coral fin
  wood         driftwood planks bound with cord
  iron         a knight's helm with a visor slit, rivets, a ridged breastplate, scale-plated tail
  isopod       segmented carapace bands, antennae on the helm, a fanned uropod tail
  crabplate    crab shell with red spikes, eye stalks on the helm, claw pauldrons
  julium       faceted pink crystal plate that glows, darkstone trim
  sea_leather  a deep-sea leather hood, stitching, a cross strap
  gold         polished gold with teal gems and bright trim
  royal        white fur hood with a gold circlet and blue gem, gold-trimmed fur coat and tail
  verdant      living turtle shell: green scutes outlined in dark seams, ochre rims
  titanium     riveted blue-steel plate with glowing cyan visor, core and stripes
"""
from pixelkit import ramp

from tool_art import S, shade, CORAL, POLYP, KELP, WOOD, CORD, IRON, LEATHER, GOLD, GEM, JUL, JULDARK, \
    TI, CYAN, CRAB, CRABRED, TIGRIP

ISO = ramp("arm2_isopod", "#a49cb4", dark=3, light=2)
ISODARK = ramp("arm2_isopod_dark", "#5e566e", dark=3, light=2)
SEAL = ramp("arm2_sealeather", "#2e5e66", dark=3, light=2)
SEALDARK = ramp("arm2_sealeather_strap", "#3a2e2a", dark=3, light=2)
STITCH = ramp("arm2_stitch", "#d8c890", dark=1, light=1)
FUR = ramp("arm2_fur", "#e4e8f0", dark=3, light=1)
ROYALGEM = ramp("arm2_royal_gem", "#3a78e8", dark=2, light=2)
TURTLE = ramp("arm2_turtle", "#4e9a4a", dark=3, light=2)
OCHRE = ramp("arm2_ochre", "#b08a3a", dark=3, light=2)
WOODARM = ramp("arm2_wood", "#9a6a40", dark=3, light=2)


# ---- base masks ---------------------------------------------------------------------------------
def helmet(top=1, face="open"):
    """A dome from row `top`; face = open (cheek guards round a face hole) / visor (slit) / hood."""
    parts = {}
    cy = top + 6.4
    for y in range(top, S - 1):
        for x in range(S):
            dx, dy = (x + 0.5 - 7.0) / 6.4, (y + 0.5 - cy) / 6.4
            if dx * dx + (min(dy, 0.0)) ** 2 <= 1.0 and y <= 12:
                parts[(x, y)] = "shell"
    if face == "open":                               # a T-shaped opening: eye line + nose-to-chin gap
        for x in range(3, 11):
            parts.pop((x, top + 6), None)
        for y in range(top + 7, 13):
            for x in range(6, 8):
                parts.pop((x, y), None)
        for x in range(3, 11):                       # a brow band over the eyes
            if (x, top + 5) in parts:
                parts[(x, top + 5)] = "trim"
    elif face == "visor":
        for x in range(3, 11):
            parts[(x, top + 6)] = "slit"
        for y in range(top + 7, 10):
            parts[(6, y)] = "slit"
            parts[(7, y)] = "slit"
    elif face == "hood":
        for y in range(top + 5, 13):
            for x in range(4, 10):
                if not ((x in (4, 9)) and y == top + 5):
                    parts.pop((x, y), None)
    for x in range(S):                               # the rim along the bottom edge
        for y in range(S - 1, -1, -1):
            if parts.get((x, y)) == "shell":
                parts[(x, y)] = "trim"
                break
    return parts


def chest():
    parts = {}
    for y in range(1, 13):
        half = 6.5 if y <= 4 else 6.5 - (y - 4) * 0.42   # shoulders, then down to the waist
        for x in range(S):
            if abs(x + 0.5 - 7.0) <= half:
                parts[(x, y)] = "plate"
    for y in range(1, 4):                            # the neck
        for x in range(5, 9):
            if y < 3 or x in (6, 7):
                parts.pop((x, y), None)
    for y in range(1, 6):                            # shoulder plates
        for x in range(S):
            if (x <= 2 or x >= 11) and (x, y) in parts:
                parts[(x, y)] = "pauldron"
    for x in range(S):
        if (x, 12) in parts:
            parts[(x, 12)] = "trim"                  # the bottom hem
    for x in range(4, 10):                           # the collar round the neck
        for y in range(1, 5):
            if (x, y) in parts and any((x + dx, y + dy) not in parts and 4 <= x + dx <= 9 and 0 < y + dy < 4
                                       for dx, dy in ((1, 0), (-1, 0), (0, -1))):
                parts[(x, y)] = "trim"
    return parts


TAIL = [                                             # T belt, P tail body, F fluke
    "...TTTTTTTT...",
    "...TTTTTTTT...",
    "...PPPPPPPP...",
    "...PPPPPPPP...",
    "....PPPPPPP...",
    "....PPPPPP....",
    ".....PPPPP....",
    ".....PPPP.....",
    "......PPP.....",
    "....FFFFFF....",
    "..FFFFFFFFFF..",
    ".FFFFFFFFFFFF.",
    "FFFFF....FFFFF",
    "FFF........FFF",
]


def tail(fin_w=None):
    """A mermaid tail guard: belt, body narrowing to the stem, a fluke whose tips sweep down and out."""
    names = {"T": "trim", "P": "plate", "F": "fin"}
    return {(x, y): names[ch] for y, row in enumerate(TAIL) for x, ch in enumerate(row) if ch in names}


# ---- detail helpers -----------------------------------------------------------------------------
def _rows(parts, part, every, colour, start=0):
    return {(x, y): colour for (x, y), p in parts.items() if p == part and (y - start) % every == 0}


def _cols(parts, part, every, colour, start=0):
    return {(x, y): colour for (x, y), p in parts.items() if p == part and (x - start) % every == 0}


def _inner(parts, part):
    return [(x, y) for (x, y), p in parts.items() if p == part
            and all(parts.get((x + dx, y + dy)) == part for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))]


def _spots(parts, part, every, colour, phase=0):
    return {(x, y): colour for (x, y) in _inner(parts, part) if (x * 7 + y * 13 + phase) % every == 0}


def _glow(cv, cells):
    for x, y in cells:
        cv.set(x, y, cv.get(x, y), emit=0.6)
    return cv


# ---- sets ---------------------------------------------------------------------------------------
def coral():
    h = helmet(top=3)
    for x, top in ((2, 1), (4, 0), (7, 0), (9, 1), (11, 2)):      # coral branches over the dome
        for y in range(top, 4):
            h.setdefault((x, y), "spike")
        h.setdefault((x + 1, top), "spike")
    hov = _spots(h, "shell", 4, POLYP[2])
    c = chest()
    cov = _spots(c, "plate", 4, POLYP[2])
    cov.update(_spots(c, "plate", 6, CORAL[1], 3))
    t = tail()
    tov = _rows(t, "plate", 3, CORAL[2], 3)
    rp = {"shell": CORAL, "spike": CORAL, "trim": KELP, "plate": CORAL, "pauldron": CORAL, "fin": POLYP}
    return shade(h, rp, hov), shade(c, rp, cov), shade(t, rp, tov)


BONEA = ramp("arm_bone", "#e6dcc4", dark=3, light=1)
BONEDK = (70, 58, 48, 255)


def bone():
    """Bone set: a fish-skull helm with dark eye sockets, a ribcage chest, a vertebra tail."""
    rp = {"shell": BONEA, "spike": BONEA, "trim": BONEA, "plate": BONEA, "pauldron": BONEA, "fin": BONEA, "slit": BONEA}
    h = helmet(top=2)
    for x, top in ((3, 1), (6, 0), (9, 1)):                       # little bone crests
        h.setdefault((x, top), "spike")
    hov = {(x, y): BONEDK for (x, y) in ((4, 4), (5, 4), (8, 4), (9, 4), (4, 5), (9, 5))}   # eye sockets
    c = chest()
    cov = _rows(c, "plate", 2, BONEDK, 1)                          # gaps between the ribs
    t = tail()
    tov = _rows(t, "plate", 3, BONEA[1], 1)                        # vertebra joints
    return shade(h, rp, hov), shade(c, rp, cov), shade(t, rp, tov)


def wood():
    rp = {"shell": WOODARM, "trim": CORD, "plate": WOODARM, "pauldron": WOODARM, "fin": WOODARM, "slit": WOOD}
    h = helmet(top=1)
    c = chest()
    t = tail()
    hov = _cols(h, "shell", 3, WOODARM[2], 1)                      # planks
    cov = _cols(c, "plate", 3, WOODARM[2], 1)
    cov.update({(x, 7): CORD[3] for (x, y), p in c.items() if p == "plate" and y == 7})   # a cord band
    tov = _rows(t, "plate", 3, WOODARM[2], 1)
    tov.update(_cols(t, "fin", 2, WOODARM[2]))
    return shade(h, rp, hov), shade(c, rp, cov), shade(t, rp, tov)


def iron():
    rp = {"shell": IRON, "trim": IRON, "slit": TIGRIP, "plate": IRON, "pauldron": IRON, "fin": IRON}
    h = helmet(top=1, face="visor")
    for y in range(0, 3):
        h[(7, y)] = "crest"                                       # a ridge crest
    rp["crest"] = LEATHER
    c = chest()
    t = tail()
    hov = {xy: IRON[5] for xy, p in h.items() if p == "trim" and xy[0] % 3 == 1}   # rivets
    cov = {(x, y): IRON[5] for (x, y), p in c.items() if p == "plate" and x == 7 and 4 <= y <= 11}   # the ridge
    cov.update({(x, y): IRON[5] for (x, y), p in c.items() if p == "pauldron" and (x + y) % 3 == 0})
    tov = {(x, y): IRON[2] for (x, y), p in t.items() if p == "plate" and (x + (y // 2)) % 2 == 0 and y % 2 == 0}
    return shade(h, rp, hov), shade(c, rp, cov), shade(t, rp, tov)


def isopod():
    rp = {"shell": ISO, "trim": ISODARK, "plate": ISO, "pauldron": ISO, "fin": ISO, "feeler": ISODARK}
    h = helmet(top=3)
    for i, (x, y) in enumerate(((4, 2), (3, 1), (2, 0), (9, 2), (10, 1), (11, 0))):   # antennae
        h[(x, y)] = "feeler"
    c = chest()
    t = tail(fin_w=6.4)
    hov = _rows(h, "shell", 2, ISO[1], 4)                          # carapace segments
    cov = _rows(c, "plate", 2, ISO[1], 1)
    cov.update(_rows(c, "pauldron", 2, ISO[1], 1))
    tov = _rows(t, "plate", 2, ISO[1], 0)
    tov.update(_cols(t, "fin", 2, ISO[2]))                         # uropod fan ribs
    return shade(h, rp, hov), shade(c, rp, cov), shade(t, rp, tov)


def crabplate():
    rp = {"shell": CRAB, "trim": CRABRED, "plate": CRAB, "pauldron": CRABRED, "fin": CRABRED, "stalk": CRAB,
          "eye": TIGRIP, "spike": CRABRED}
    h = helmet(top=3)
    for x in (4, 9):                                              # eye stalks
        h[(x, 2)] = "stalk"
        h[(x, 1)] = "stalk"
        h[(x, 0)] = "eye"
    for x in (1, 12):
        h[(x, 5)] = "spike"
    c = chest()
    for x, y in ((0, 0), (13, 0), (1, 0), (12, 0)):               # claw tips rising off the shoulders
        c[(x, y)] = "spike"
    t = tail()
    hov = _spots(h, "shell", 5, CRABRED[3])
    cov = {(x, y): CRAB[1] for (x, y), p in c.items() if p == "plate" and x == 7 and y >= 4}
    cov.update(_spots(c, "plate", 5, CRABRED[3], 2))
    tov = _rows(t, "plate", 2, CRAB[1], 1)
    return shade(h, rp, hov), shade(c, rp, cov), shade(t, rp, tov)


def julium():
    rp = {"shell": JUL, "trim": JULDARK, "plate": JUL, "pauldron": JUL, "fin": JUL, "slit": JULDARK}
    h = helmet(top=1)
    c = chest()
    t = tail()
    facet = lambda parts, part: {(x, y): JUL[4] for (x, y), p in parts.items() if p == part and (x - y) % 4 == 0}
    hov, cov, tov = facet(h, "shell"), facet(c, "plate"), facet(t, "plate")
    cov.update(facet(c, "pauldron"))
    tov.update(facet(t, "fin"))
    out = []
    for parts, ov in ((h, hov), (c, cov), (t, tov)):
        cv = shade(parts, rp, ov)
        out.append(_glow(cv, [xy for xy, p in parts.items() if p in ("shell", "plate", "pauldron", "fin")]))
    return tuple(out)


def sea_leather():
    rp = {"shell": SEAL, "trim": SEALDARK, "plate": SEAL, "pauldron": SEALDARK, "fin": SEAL, "strap": SEALDARK}
    h = helmet(top=0, face="hood")
    h[(7, 0)] = "shell"
    c = chest()
    for (x, y) in list(c):                                        # a cross strap, shoulder to hip
        if c[(x, y)] == "plate" and abs((x - 3) - (y - 3)) <= 0:
            c[(x, y)] = "strap"
    t = tail()
    hov = {xy: STITCH[1] for xy, p in h.items() if p == "trim" and xy[0] % 2 == 0}
    cov = {(x, y): STITCH[1] for (x, y), p in c.items() if p == "plate" and x == 7 and y % 2 == 0}
    tov = {(x, y): STITCH[1] for (x, y), p in t.items() if p == "plate" and x == 7 and y % 2 == 1}
    return shade(h, rp, hov), shade(c, rp, cov), shade(t, rp, tov)


def gold():
    rp = {"shell": GOLD, "trim": GOLD, "plate": GOLD, "pauldron": GOLD, "fin": GOLD, "gem": GEM}
    h = helmet(top=1)
    h[(7, 3)] = "gem"
    h[(6, 3)] = "gem"
    c = chest()
    for xy in ((6, 6), (7, 6), (6, 7), (7, 7)):
        c[xy] = "gem"
    t = tail()
    t[(6, 4)] = "gem"
    t[(7, 4)] = "gem"
    hov = {xy: GOLD[1] for xy, p in h.items() if p == "trim" and xy[0] % 2 == 0}   # engraved rim
    cov = {xy: GOLD[1] for xy, p in c.items() if p == "trim" and xy[0] % 2 == 0}
    tov = _rows(t, "plate", 3, GOLD[2], 2)
    return shade(h, rp, hov), shade(c, rp, cov), shade(t, rp, tov)


def royal():
    rp = {"shell": FUR, "trim": FUR, "plate": FUR, "pauldron": FUR, "fin": FUR, "band": GOLD, "gem": ROYALGEM}
    h = helmet(top=1, face="hood")
    for x in range(2, 12):                                        # the gold circlet across the brow
        if (x, 5) in h:
            h[(x, 5)] = "band"
    h[(7, 5)] = "gem"
    h[(6, 5)] = "gem"
    c = chest()
    for y in range(3, 13):                                        # gold trim down the front
        if (7, y) in c:
            c[(7, y)] = "band"
    for x in range(S):
        if c.get((x, 12)) == "trim":
            c[(x, 12)] = "band"
    t = tail()
    for y in (0, 4, 7):
        for x in range(S):
            if (x, y) in t and t[(x, y)] != "fin":
                t[(x, y)] = "band"
    fluff = lambda parts, part: _spots(parts, part, 3, FUR[2])    # fur texture
    return shade(h, rp, fluff(h, "shell")), shade(c, rp, fluff(c, "plate")), shade(t, rp, fluff(t, "plate"))


def verdant():
    rp = {"shell": TURTLE, "trim": OCHRE, "plate": TURTLE, "pauldron": TURTLE, "fin": TURTLE}

    def scutes(parts, part):                                      # hex seams
        ov = {}
        for (x, y), p in parts.items():
            if p != part:
                continue
            r = y % 4
            if r == 0 or (r in (1, 2, 3) and (x + (2 if (y // 4) % 2 else 0)) % 4 == 0):
                ov[(x, y)] = TURTLE[1]
        return ov
    h, c, t = helmet(top=1), chest(), tail()
    cov = scutes(c, "plate")
    cov.update(scutes(c, "pauldron"))
    return shade(h, rp, scutes(h, "shell")), shade(c, rp, cov), shade(t, rp, scutes(t, "plate"))


def titanium():
    rp = {"shell": TI, "trim": TI, "slit": CYAN, "plate": TI, "pauldron": TI, "fin": TI, "core": CYAN}
    h = helmet(top=1, face="visor")
    c = chest()
    for xy in ((6, 6), (7, 6), (6, 7), (7, 7)):
        c[xy] = "core"
    t = tail()
    for x in range(S):
        for y in (3, 6):
            if t.get((x, y)) == "plate":
                t[(x, y)] = "core"
    hov = {xy: TI[5] for xy, p in h.items() if p == "trim" and xy[0] % 3 == 1}
    cov = {xy: TI[5] for xy, p in c.items() if p == "pauldron" and (xy[0] + xy[1]) % 3 == 0}
    cov.update({xy: TI[5] for xy, p in c.items() if p == "trim" and xy[0] % 3 == 1})
    out = []
    for parts, ov in ((h, hov), (c, cov), (t, {})):
        cv = shade(parts, rp, ov)
        out.append(_glow(cv, [xy for xy, p in parts.items() if p in ("slit", "core")]))
    return tuple(out)


SETS = {
    "coral": (coral, ("coral_helmet", "coral_chestplate", "coral_tail")),
    "wood": (wood, ("wood_helmet", "wood_chestplate", "wood_tail")),
    "bone": (bone, ("bone_helmet", "bone_chestplate", "bone_tail")),
    "iron": (iron, ("iron_helmet", "iron_chestplate", "iron_tail")),
    "isopod": (isopod, ("isopod_helmet", "isopod_chestplate", "isopod_tail")),
    "crabplate": (crabplate, ("crabplate_helmet", "crabplate_chestpiece", "crabplate_legs")),
    "julium": (julium, ("julium_helmet", "julium_chestplate", "julium_tail")),
    "sea_leather": (sea_leather, ("sea_leather_helmet", "sea_leather_chestplate", "sea_leather_tail")),
    "gold": (gold, ("gold_helmet", "gold_chestplate", "gold_tail")),
    "royal": (royal, ("royal_helmet", "royal_coat", "royal_tail")),
    "verdant": (verdant, ("verdant_helmet", "verdant_plastron", "verdant_tail")),
    "titanium": (titanium, ("titanium_helmet", "titanium_chestplate", "titanium_tail")),
}


def art(outline):
    out = {}
    for fn, ids in SETS.values():
        for k, cv in zip(ids, fn()):
            out[k] = outline(cv, darken=3)
    return out
