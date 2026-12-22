"""Underground structure dressing -> game/assets/decor/structures/*.png + structures.json.

kind (where world.gd places it):
  stal_<biome>  stalactites and hanging ceiling rubble, one rock colour per biome
                (reef, kelp, rocky, arctic, wrecks); every underground ceiling
  reef_pillar   weathered reef-stone pillars studded with glowing polyps (reef: glowing clearing)
  ice_pillar    ancient carved ice pillars, whole and broken (arctic: ice shrine)
  igloo_furn    an abandoned living space: ice bed, table, pot and a cold lamp (arctic: igloo)
  moss_drape    long moss hanging from the roof of the moss monster lair (kelp)
  moss_mound    lumpy moss heaps with faint glowing spores (kelp: moss monster lair)
  bone_spike    bones jutting from the ground at angles (wrecks: bone cave)
  rib_arch      great rib bones arching out of the floor (wrecks: bone cave)
  bone_big      giant bones: a huge skull, a femur, a jawbone, great ribs (wrecks: bone cave)
  gold_pile     heaps of gold coins with glints (wrecks: treasure shrine)
  treasure      a goblet, a crown, a gem casket, glinting (wrecks: treasure shrine)
  crate / frozen_crate  supply crates (kelp forager camp / arctic frozen expedition)
  sled          an expedition sled (arctic: frozen expedition)
  ice_throne    the Ice Palace throne
  obelisk       rune-lit darkstone obelisks (dark: crystal grotto)
  lure          glowing angler lures hanging from the roof (dark: lantern hall)
  coral_altar   the Sunken Coral Temple altar (reef)
  lab_scrap     wreckage round the S.E.A.P. lab: bent titanium plates, a dead probe, a cable coil,
                a dented drum, a broken pipe, a snapped antenna, a sparking junction box
"""
import math
import random

from pixelkit import Canvas, ramp, shade
from pixelkit.catalog import write_manifest

EXPORT = {}
REVIEW = ["structures_lineup"]

STAL = {"reef": ramp("st_reef", "#3e5a7a", dark=2, light=2), "kelp": ramp("st_kelp", "#8a6a44", dark=2, light=2),
        "rocky": ramp("st_rocky", "#8a5a3e", dark=2, light=2), "arctic": ramp("st_arctic", "#7ea6c8", dark=2, light=2),
        "wrecks": ramp("st_wrecks", "#55595f", dark=2, light=2)}
reefst = ramp("st_reefstone", "#5a7896", dark=2, light=2)
polyp = ramp("st_polyp", "#3cf0d8", dark=1, light=2)
ice = ramp("st_ice", "#a6d4ee", dark=3, light=2)
moss = ramp("st_moss", "#4e7a34", dark=3, light=2)
spore = ramp("st_spore", "#c8f05a", dark=1, light=2)
bone = ramp("st_bone", "#cdc4ac", dark=3, light=1)
gold = ramp("st_gold", "#d8a830", dark=3, light=2)
gem = ramp("st_gem", "#e0306a", dark=2, light=2)
wood = ramp("st_wood", "#6e5a46", dark=2, light=2)
WHITE = (255, 255, 240)
ti = ramp("st_titanium", "#5a7aa8", dark=3, light=2)                   # riveted blue steel (Mat.TIPLATE)
rust = ramp("st_rust", "#8a5a3a", dark=2, light=1)
cable = ramp("st_cable", "#2a3340", dark=1, light=2)
LAB_GLOW = (120, 210, 255)


def finish(cv, darken=3, light=True):
    if light:
        shade.light(cv, (-1, -1), hi=1, lo=1)
    return shade.outline(cv, darken=darken, skip_emissive=True).trim()


# ------------------------------------------------------------------ stalactites
def stalactite(rp, seed, h, w):
    """A tapering stalactite hanging from its top edge (drips of lighter rock down one side)."""
    rnd = random.Random(seed)
    cv = Canvas(w + 2, h + 1)
    cx = (w + 1) / 2 + rnd.uniform(-0.6, 0.6)
    for y in range(h):
        t = y / h
        half = (w / 2) * (1 - t) ** 1.25 + 0.3
        bend = math.sin(t * 2.0 + seed) * 0.8 * t
        for x in range(cv.w):
            d = x - (cx + bend)
            if abs(d) <= half:
                c = rp[3] if d < -half * 0.3 else rp[2] if d < half * 0.4 else rp[1]
                if rnd.random() < 0.06:
                    c = rp[1]
                cv.set(x, y, c)
    return finish(cv, light=False)


def ceiling_rubble(rp, seed):
    """A clump of loose rocks wedged under the ceiling, a couple of chips hanging off it."""
    rnd = random.Random(seed)
    cv = Canvas(16, 9)
    for i in range(4):
        x, y = rnd.uniform(3, 12), rnd.uniform(1, 3)
        cv.ellipse(round(x), round(y), rnd.randint(2, 3), rnd.randint(1, 2), rp[2 if i % 2 else 1])
    for i in range(2):
        x = rnd.randint(4, 11)
        cv.line(x, 3, x + rnd.randint(-1, 1), 5 + rnd.randint(0, 2), rp[1])
    return finish(cv)


# ------------------------------------------------------------------ pillars
def reef_pillar(seed, h=40, broken=False):
    rnd = random.Random(seed)
    w = 12
    cv = Canvas(w + 4, h + 2)
    top = rnd.randint(6, 14) if broken else 0
    for y in range(top, h):
        flare = 2 if y > h - 4 or y < top + 4 and not broken else 0
        for x in range(2 - flare, w + 2 + flare):
            c = reefst[3] if x < 5 else reefst[2] if x < w else reefst[1]
            if (y + x // 3) % 7 == 0:
                c = reefst[1]
            cv.set(x, y, c)
    if broken:
        for x in range(2, w + 2):
            for y in range(top, top + rnd.randint(0, 3)):
                cv.set(x, y, (0, 0, 0, 0))
    for i in range(9):                                  # glowing polyps on the stone
        x, y = rnd.randint(3, w), rnd.randint(top + 3, h - 3)
        cv.set(x, y, polyp[2], emit=1.0)
        cv.set(x + 1, y, polyp[1], emit=0.6)
        cv.set(x, y - 1, polyp[3], emit=0.8)
    return finish(cv)


def ice_pillar(seed, h=44, broken=False):
    rnd = random.Random(seed)
    w = 12
    cv = Canvas(w + 6, h + 2)
    top = rnd.randint(10, 18) if broken else 0
    for y in range(top, h):
        cap = y < top + 4 and not broken
        base = y > h - 5
        ext = 3 if cap or base else 0
        for x in range(3 - ext, w + 3 + ext):
            c = ice[4] if x < 6 else ice[3] if x < w else ice[2]
            if not cap and not base and (x - 3) % 4 == 0:
                c = ice[2]                               # carved flutes
            cv.set(x, y, c)
    for y in (top + 5 if not broken else top + 2, h // 2 + 3):    # ancient carved bands
        for x in range(3, w + 3):
            cv.set(x, y, ice[1] if (x + y) % 3 else ice[5], emit=0.5 if (x + y) % 3 == 0 else None)
    if broken:
        for x in range(0, w + 6):
            for y in range(top, top + rnd.randint(0, 4)):
                cv.set(x, y, (0, 0, 0, 0))
    return finish(cv)


# ------------------------------------------------------------------ igloo furniture
def ice_bed():
    cv = Canvas(22, 9)
    cv.rect(1, 3, 20, 8, ice[3])
    cv.rect(1, 7, 20, 8, ice[2])
    cv.rect(2, 1, 6, 3, ice[4])                          # a frozen pillow
    cv.rect(8, 2, 19, 4, (150, 140, 120))                # an old fur, frozen stiff
    return finish(cv)


def ice_table():
    cv = Canvas(16, 10)
    cv.rect(0, 1, 15, 3, ice[4])
    cv.rect(2, 4, 3, 9, ice[2])
    cv.rect(12, 4, 13, 9, ice[2])
    cv.rect(5, 0, 7, 1, (120, 110, 100))                 # a bowl left behind
    return finish(cv)


def ice_pot():
    cv = Canvas(9, 9)
    cv.ellipse(4, 5, 4, 3, ice[2])
    cv.rect(2, 1, 6, 2, ice[3])
    return finish(cv)


def ice_lamp():
    cv = Canvas(7, 14)
    cv.rect(3, 4, 3, 13, ice[2])
    cv.rect(1, 12, 5, 13, ice[3])
    cv.ellipse(3, 2, 2, 2, (200, 240, 255), emit=1.0)
    return finish(cv)


# ------------------------------------------------------------------ moss
def moss_drape(seed, h):
    rnd = random.Random(seed)
    cv = Canvas(11, h + 1)
    for k in range(3):
        x0 = 2 + k * 3 + rnd.uniform(-0.6, 0.6)
        L = int(h * rnd.uniform(0.55, 1.0))
        for y in range(L):
            x = round(x0 + math.sin(y * 0.4 + k) * 0.9)
            cv.set(x, y, moss[2 + (y // 3 + k) % 2])
            if y % 4 == 1:
                cv.set(x + 1, y, moss[1])
        cv.set(round(x0), L, spore[2], emit=0.9)
    return finish(cv, darken=2, light=False)


def moss_mound(seed, w=20):
    rnd = random.Random(seed)
    cv = Canvas(w + 2, 11)
    for i in range(5):
        x = rnd.uniform(3, w - 2)
        cv.ellipse(round(x), 8, rnd.randint(3, 5), rnd.randint(2, 4), moss[2 + i % 2])
    for i in range(7):
        x, y = rnd.randint(2, w - 1), rnd.randint(4, 9)
        if cv.get(x, y)[3]:
            cv.set(x, y, spore[2], emit=0.8)
    return finish(cv)


# ------------------------------------------------------------------ bones
def bone_line(cv, x0, y0, x1, y1, thick=1):
    for o in range(thick):
        cv.line(round(x0) + o, round(y0), round(x1) + o, round(y1), bone[3])
    cv.set(round(x1), round(y1) - 1, bone[4])
    cv.set(round(x1) + thick, round(y1), bone[4])


def bone_spike(seed):
    """Bones jutting up out of the ground at angles."""
    rnd = random.Random(seed)
    cv = Canvas(20, 22)
    for i in range(rnd.randint(2, 3)):
        x0 = rnd.uniform(4, 15)
        a = rnd.uniform(-0.6, 0.6)
        L = rnd.uniform(9, 19)
        bone_line(cv, x0, 21, x0 + math.sin(a) * L, 21 - math.cos(a) * L, 2)
    return finish(cv)


def rib_arch(seed, w=30, h=24):
    """Great curved ribs arching out of the floor."""
    rnd = random.Random(seed)
    cv = Canvas(w + 2, h + 2)
    for i in range(3):
        x0 = 3 + i * (w - 6) / 2
        hh = h - abs(i - 1) * 5 + rnd.uniform(-2, 1)
        for k in range(int(hh * 2)):
            t = k / (hh * 2)
            x = x0 + math.sin(t * 2.4) * 6
            y = h - t * hh
            cv.set(round(x), round(y), bone[3])
            cv.set(round(x) + 1, round(y), bone[2])
    return finish(cv)


def giant_skull():
    """A huge half-buried skull (some great sea beast): domed crown, two dark sockets, teeth."""
    cv = Canvas(38, 26)
    cv.ellipse(18, 13, 16, 11, bone[3])
    cv.ellipse(18, 9, 13, 7, bone[4])
    cv.rect(6, 18, 32, 25, bone[2])
    for cx in (11, 25):
        cv.ellipse(cx, 12, 4, 4, (34, 30, 34))
        cv.ellipse(cx, 13, 2, 2, (20, 18, 22))
    cv.ellipse(18, 18, 2, 2, (40, 36, 40))
    for x in range(9, 30, 3):
        cv.rect(x, 22, x + 1, 25, bone[4])
    cv.line(4, 25, 34, 25, bone[1])
    for (x, y) in ((24, 4), (25, 5), (26, 5), (27, 6)):
        cv.set(x, y, bone[2])                          # a crack in the crown
    return finish(cv)


def giant_femur(seed):
    """A giant thigh bone lying on the floor, knobbed at both ends."""
    rnd = random.Random(seed)
    cv = Canvas(48, 16)
    cv.rect(8, 6, 40, 10, bone[3])
    cv.line(8, 6, 40, 6, bone[4])
    for cx in (6, 42):
        cv.ellipse(cx, 5, 4, 4, bone[3])
        cv.ellipse(cx, 11, 4, 4, bone[3])
        cv.ellipse(cx, 5, 2, 2, bone[4])
    for i in range(3):
        x = rnd.randint(12, 36)
        cv.set(x, 8, bone[1])
    cv.line(2, 15, 46, 15, bone[1])
    return finish(cv)


def giant_jaw():
    """A huge jawbone stuck in the floor, rows of long teeth along its top."""
    cv = Canvas(44, 18)
    for x in range(2, 42):
        t = (x - 2) / 39
        y = round(10 + math.sin(t * math.pi) * -3)
        cv.rect(x, y, x, y + 5, bone[3])
        cv.set(x, y, bone[4])
        if x % 4 == 0 and 4 < x < 40:
            cv.line(x, y - 1, x, y - 5, bone[4])
            cv.set(x, y - 6, (240, 236, 222))
    cv.line(1, 17, 43, 17, bone[1])
    return finish(cv)


def great_ribs():
    """A sea giant's rib cage: a thick spine along the floor and four heavy curved ribs."""
    cv = Canvas(50, 38)
    cv.rect(2, 33, 47, 36, bone[2])
    cv.line(2, 33, 47, 33, bone[3])
    for i, x0 in enumerate((6, 17, 28, 39)):
        h = 30 - abs(i - 1.5) * 3
        for k in range(int(h * 3)):
            t = k / (h * 3)
            x = x0 + math.sin(t * 2.3) * 7
            y = 33 - t * h
            w = 3 if t < 0.7 else 2
            for o in range(w):
                cv.set(round(x) + o, round(y), bone[4] if o == 0 else bone[3])
        cv.ellipse(x0 + 1, 34, 2, 2, bone[4])          # vertebra knob
    return finish(cv)


# ------------------------------------------------------------------ treasure
def glint(cv, x, y):
    cv.set(x, y, WHITE, emit=1.0)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        cv.set(x + dx, y + dy, gold[5], emit=0.7)


def gold_pile(seed, w=22, h=10):
    rnd = random.Random(seed)
    cv = Canvas(w + 2, h + 2)
    for y in range(h):
        half = (w / 2) * math.sqrt(1 - ((h - y) / h) ** 2) if y > 0 else 0
        for x in range(round(w / 2 + 1 - half), round(w / 2 + 1 + half)):
            cv.set(x, y + 1, gold[2 + (x * 3 + y * 5 + seed) % 3])
    for i in range(w // 5):
        x, y = rnd.randint(3, w - 2), rnd.randint(h // 2, h)
        cv.set(x, y, gold[1])
    for i in range(3):
        x, y = rnd.randint(4, w - 3), rnd.randint(h // 2 + 1, h - 1)
        glint(cv, x, y)
    return finish(cv, light=False)


def goblet():
    cv = Canvas(9, 12)
    cv.rect(1, 0, 7, 4, gold[3])
    cv.rect(2, 5, 6, 5, gold[2])
    cv.rect(4, 6, 4, 9, gold[2])
    cv.rect(2, 10, 6, 11, gold[3])
    cv.set(3, 2, gem[3], emit=0.5)
    glint(cv, 5, 1)
    return finish(cv)


def crown():
    cv = Canvas(13, 9)
    cv.rect(1, 4, 11, 8, gold[3])
    for x in (1, 4, 6, 8, 11):
        cv.line(x, 4, x, 1 if x in (1, 6, 11) else 2, gold[4])
    for x in (3, 6, 9):
        cv.set(x, 6, gem[3], emit=0.6)
    glint(cv, 6, 1)
    return finish(cv)


def casket():
    cv = Canvas(16, 11)
    cv.rect(1, 4, 14, 10, wood[2])
    cv.rect(1, 1, 14, 4, wood[3])
    cv.rect(1, 4, 14, 4, gold[3])
    cv.rect(7, 4, 8, 6, gold[4])
    for x in (3, 6, 10, 12):
        cv.set(x, 0, gold[3])
    glint(cv, 4, 0)
    glint(cv, 11, 1)
    return finish(cv)


# ------------------------------------------------------------------ S.E.A.P. lab scrap
def bent_plate(seed, w=14):
    rnd = random.Random(seed)
    cv = Canvas(w + 2, 9)
    kink = rnd.randint(4, w - 4)
    for x in range(w):
        y0 = 5 - (min(x, kink) * 0.0 + max(0, x - kink) * 0.45 * (1 if seed % 2 else 0.6))
        for y in range(int(y0), int(y0) + 3):
            cv.set(x + 1, y, ti[3] if y == int(y0) else ti[2])
        if x % 5 == 2:
            cv.set(x + 1, int(y0) + 1, ti[4])                # rivets
        if rnd.random() < 0.18:
            cv.set(x + 1, int(y0) + 2, rust[2])
    return finish(cv)


def dead_probe():
    cv = Canvas(16, 11)
    cv.ellipse(8, 6, 6, 4, ti[2])
    cv.ellipse(8, 5, 5, 2.5, ti[3])
    cv.ellipse(8, 6, 2, 2, (30, 34, 40))                    # the dark, dead eye
    cv.set(9, 5, (70, 90, 110))
    cv.line(2, 9, 0, 10, ti[1])                             # bent legs
    cv.line(14, 9, 15, 10, ti[1])
    cv.line(5, 10, 4, 10, ti[1])
    cv.set(4, 3, rust[2])
    cv.set(12, 7, rust[1])
    return finish(cv)


def cable_coil():
    cv = Canvas(14, 6)
    for i in range(3):
        cv.ellipse(5 + i * 2, 3.5, 4, 2, cable[1 + i % 2])
        cv.ellipse(5 + i * 2, 3.5, 2.5, 1, (0, 0, 0, 0))
    cv.line(10, 3, 13, 4, cable[2])
    cv.set(13, 4, (255, 200, 90))                           # bare copper end
    return finish(cv)


def drum():
    cv = Canvas(10, 12)
    cv.rect(1, 1, 8, 11, ti[2])
    for x in range(1, 9):
        cv.set(x, 1, ti[4])
        cv.set(x, 4, ti[1])
        cv.set(x, 8, ti[1])
    cv.rect(1, 5, 8, 6, (220, 190, 60))                     # warning stripe
    cv.set(3, 6, (30, 30, 30))
    cv.set(6, 5, (30, 30, 30))
    cv.set(7, 2, rust[2])
    cv.set(8, 9, rust[1])
    cv.set(6, 10, rust[2])
    return finish(cv)


def broken_pipe():
    cv = Canvas(20, 7)
    for x in range(1, 18):
        for y in range(2, 6):
            cv.set(x, y, ti[3] if y == 2 else (ti[1] if y == 5 else ti[2]))
    for y in range(1, 7):                                   # a flange
        cv.set(5, y, ti[4] if y < 3 else ti[2])
    cv.ellipse(18, 3.5, 1.5, 2.2, (25, 28, 34))             # the open, jagged end
    cv.set(17, 1, ti[2])
    cv.set(18, 6, ti[2])
    return finish(cv)


def antenna():
    cv = Canvas(9, 20)
    cv.rect(2, 16, 6, 19, ti[2])
    cv.line(4, 16, 4, 6, ti[3])
    cv.line(4, 6, 7, 2, ti[3])                               # snapped and bent over
    cv.line(2, 10, 6, 10, ti[2])
    cv.set(7, 1, (255, 90, 80), emit=0.8)                    # a red light, still blinking
    return finish(cv)


def junction_box():
    cv = Canvas(12, 10)
    cv.rect(1, 1, 10, 9, ti[2])
    cv.rect(2, 2, 8, 2, ti[3])
    cv.rect(3, 5, 8, 8, (20, 24, 30))                        # the door hangs open
    cv.set(5, 6, LAB_GLOW, emit=1.0)                         # sparks inside
    cv.set(7, 5, (230, 250, 255), emit=1.0)
    cv.set(6, 7, LAB_GLOW, emit=0.7)
    cv.line(11, 3, 11, 9, ti[1])
    return finish(cv)


# ------------------------------------------------------------------ new structure props (size-varied structures)
steel = ramp("st_steel", "#8a96a6", dark=2, light=2)
dkst = ramp("st_obelisk", "#3a3450", dark=2, light=2)
rune = ramp("st_rune", "#5af0d8", dark=1, light=2)
lure_g = ramp("st_lure", "#ffd86a", dark=2, light=2)
cbrick = ramp("st_cbrick", "#a0627e", dark=2, light=2)
cglow = {"pink": ramp("st_cpink", "#ff78c0", dark=1, light=2), "cyan": ramp("st_ccyan", "#70ffe6", dark=1, light=2)}


def _crate_at(cv, ox, oy, w, h, frost):
    cv.rect(ox, oy, ox + w - 1, oy + h - 1, wood[2])
    for y in range(oy + 3, oy + h - 1, 3):
        cv.line(ox + 1, y, ox + w - 2, y, wood[1])
    cv.line(ox + 2, oy + 1, ox + w - 3, oy + h - 2, wood[3])
    cv.rect(ox, oy, ox + 1, oy + h - 1, wood[1])
    cv.rect(ox + w - 2, oy, ox + w - 1, oy + h - 1, wood[1])
    cv.line(ox, oy, ox + w - 1, oy, wood[3])
    if frost:
        cv.line(ox, oy, ox + w - 1, oy, ice[4])
        cv.line(ox + 1, oy + 1, ox + w - 2, oy + 1, ice[3])
        for x in range(ox + 1, ox + w - 1, 3):
            cv.set(x, oy + 2, ice[3])
        cv.set(ox + w - 2, oy + h - 3, ice[4])
        cv.set(ox + 2, oy + h - 4, ice[4])


def crate(kind, frost=False):
    if kind == 0:
        cv = Canvas(12, 10)
        _crate_at(cv, 0, 0, 12, 10, frost)
    elif kind == 1:
        cv = Canvas(15, 17)
        _crate_at(cv, 0, 7, 12, 10, frost)
        _crate_at(cv, 5, 0, 9, 8, frost)
    else:
        cv = Canvas(22, 10)
        _crate_at(cv, 0, 0, 12, 10, frost)
        _crate_at(cv, 12, 3, 9, 7, frost)
    return finish(cv)


def sled():
    cv = Canvas(30, 13)
    cv.line(1, 11, 25, 11, steel[3])                    # runners
    cv.line(25, 11, 27, 9, steel[3])
    cv.set(27, 8, steel[4])
    for x in (5, 13, 21):
        cv.line(x, 8, x, 10, wood[1])
    cv.rect(3, 6, 24, 8, wood[2])                       # bed
    cv.line(3, 6, 24, 6, wood[3])
    cv.rect(6, 1, 20, 5, (120, 108, 88))                 # a canvas bundle, frozen
    cv.line(6, 1, 20, 1, (156, 142, 116))
    for x in (9, 16):
        cv.line(x, 1, x, 5, (80, 64, 44))                # rope ties
    cv.line(6, 1, 20, 1, ice[4])
    cv.set(8, 2, ice[4])
    cv.set(18, 2, ice[3])
    cv.line(0, 6, 2, 6, wood[1])                        # pull handle
    return finish(cv)


def ice_throne():
    cv = Canvas(24, 32)
    cv.rect(5, 6, 18, 31, ice[3])                        # back
    for i, x in enumerate((5, 8, 11, 14, 17)):
        cv.line(x, 6, x + 1, 6 - (5 if i == 2 else 3 if i in (1, 3) else 1), ice[4])
    cv.line(7, 8, 7, 19, ice[4])
    cv.line(16, 8, 16, 19, ice[2])
    cv.rect(1, 19, 22, 23, ice[4])                       # seat
    cv.line(1, 23, 22, 23, ice[2])
    cv.rect(2, 24, 6, 31, ice[2])
    cv.rect(17, 24, 21, 31, ice[2])
    cv.rect(0, 14, 2, 19, ice[3])                        # arm rests
    cv.rect(21, 14, 23, 19, ice[3])
    cv.ellipse(11, 4, 1, 1, (200, 245, 255), emit=1.0)   # a cold gem in the crest
    cv.set(11, 11, ice[5], emit=0.6)
    cv.set(12, 14, ice[5], emit=0.6)
    return finish(cv)


def obelisk(h):
    w = 16
    cv = Canvas(w, h)
    for y in range(4, h - 5):
        half = 2.5 + 3.0 * (y - 4) / (h - 9)
        for x in range(round(w / 2 - half), round(w / 2 + half)):
            cv.set(x, y, dkst[3] if x < w / 2 - half + 2 else dkst[2] if x < w / 2 + half - 2 else dkst[1])
    for y in range(0, 4):                               # pyramidion
        for x in range(round(w / 2 - y * 0.7 - 0.5), round(w / 2 + y * 0.7 + 0.5)):
            cv.set(x, y, dkst[3])
    cv.rect(1, h - 5, w - 2, h - 1, dkst[2])            # base step
    cv.line(1, h - 5, w - 2, h - 5, dkst[3])
    for y in range(9, h - 8, 5):                        # glowing rune bands
        for x in range(w // 2 - 2, w // 2 + 2):
            if (x * 3 + y) % 4:
                cv.set(x, y, rune[2], emit=1.0)
    cv.set(w // 2, 1, rune[3], emit=1.0)
    cv.set(w // 2 - 1, 2, rune[2], emit=0.8)
    return finish(cv)


def lure(seed, length):
    rnd = random.Random(seed)
    cv = Canvas(11, length + 8)
    ph = rnd.uniform(0, 6)
    for y in range(length):
        x = 5 + round(math.sin(y * 0.3 + ph) * 1.2)
        cv.set(x, y, (46, 40, 64))
    bx = 5 + round(math.sin(length * 0.3 + ph) * 1.2)
    cv.ellipse(bx, length + 3, 3, 3, lure_g[2], emit=0.9)
    cv.ellipse(bx, length + 3, 2, 2, lure_g[3], emit=1.0)
    cv.set(bx - 1, length + 2, lure_g[4], emit=1.0)
    return finish(cv, light=False)


def coral_altar():
    cv = Canvas(22, 24)
    cv.rect(2, 13, 19, 23, cbrick[2])                   # coral brick block
    cv.line(2, 13, 19, 13, cbrick[3])
    for y in (17, 21):
        cv.line(2, y, 19, y, cbrick[1])
    for x, y in ((8, 14), (14, 14), (5, 18), (11, 18), (17, 18), (8, 22), (14, 22)):
        cv.line(x, y, x, y + 2, cbrick[1])
    cv.rect(0, 11, 21, 12, cbrick[3])                    # top slab
    for i, (x, y) in enumerate(((5, 4), (8, 1), (11, 3), (14, 0), (17, 5))):    # glowing coral on top
        g = cglow["pink" if i % 2 else "cyan"]
        cv.line(11, 10, x, y, g[1], emit=0.6)
        cv.set(x, y, g[3], emit=1.0)
        cv.set(x + 1, y, g[2], emit=0.9)
    return finish(cv)


def build():
    items = {}

    def add(name, cv, kind, desc, sway=0.0):
        items[name] = dict(cv=cv, kind=kind, desc=desc, sway=sway)

    names = {"reef": "reef stone", "kelp": "sandstone", "rocky": "red sediment", "arctic": "frost rock", "wrecks": "grave rock"}
    for b, rp in STAL.items():
        for i, (h, w) in enumerate(((10, 5), (17, 7), (26, 9))):
            add(f"stal_{b}_{i}", stalactite(rp, 10 * i + len(b), h, w), f"stal_{b}",
                f"A {names[b]} stalactite hanging from the cave roof.")
        add(f"stal_{b}_rubble", ceiling_rubble(rp, len(b)), f"stal_{b}",
            f"Loose {names[b]} rubble wedged under the cave roof.")
    add("reef_pillar_0", reef_pillar(1), "reef_pillar", "A weathered reef-stone pillar studded with glowing polyps.")
    add("reef_pillar_1", reef_pillar(2, 34), "reef_pillar", "A weathered reef-stone pillar studded with glowing polyps.")
    add("ice_pillar_0", ice_pillar(1), "ice_pillar", "An ancient carved ice pillar from a forgotten shrine.")
    add("ice_pillar_1", ice_pillar(2, 40, True), "ice_pillar", "A broken ancient ice pillar, its top long shattered.")
    add("ice_bed", ice_bed(), "igloo_furn", "An ice bed with a frozen fur on it: someone lived here once.")
    add("ice_table", ice_table(), "igloo_furn", "A table carved from ice, a bowl still on it.")
    add("ice_pot", ice_pot(), "igloo_furn", "An ice pot, frozen solid.")
    add("ice_lamp", ice_lamp(), "igloo_furn", "A cold lamp of glowing ice.")
    for i, h in enumerate((14, 22, 30)):
        add(f"moss_drape_{i}", moss_drape(i + 3, h), "moss_drape", "Long moss hanging from the roof of a moss monster lair.", 0.5)
    for i in range(3):
        add(f"moss_mound_{i}", moss_mound(i + 7, 16 + i * 4), "moss_mound", "A lumpy heap of moss with faintly glowing spores.")
    for i in range(3):
        add(f"bone_spike_{i}", bone_spike(i + 11), "bone_spike", "Bones jutting from the ground of a bone cave.")
    add("rib_arch_0", rib_arch(1), "rib_arch", "Great ribs arching out of the cave floor.")
    add("rib_arch_1", rib_arch(2, 22, 18), "rib_arch", "Great ribs arching out of the cave floor.")
    add("giant_skull", giant_skull(), "bone_big", "The huge skull of some great sea beast, half sunk in the floor of a bone cave.")
    add("giant_femur", giant_femur(4), "bone_big", "A giant thigh bone lying across the floor of a bone cave.")
    add("giant_jaw", giant_jaw(), "bone_big", "A huge jawbone stuck in the floor, its long teeth still in place.")
    add("great_ribs", great_ribs(), "bone_big", "Great ribs of a sea giant arching high out of the floor of a bone cave.")
    for i in range(3):
        add(f"gold_pile_{i}", gold_pile(i + 1, 14 + i * 6, 6 + i * 2), "gold_pile", "A heap of gold coins, glinting in the dark.")
    add("goblet", goblet(), "treasure", "A golden goblet set with a ruby.")
    add("crown", crown(), "treasure", "A gold crown, its gems still bright.")
    add("casket", casket(), "treasure", "A gold-bound casket spilling glinting treasure.")
    add("lab_plate_0", bent_plate(1), "lab_scrap", "A bent, riveted titanium plate torn off the S.E.A.P. lab.")
    add("lab_plate_1", bent_plate(2, 18), "lab_scrap", "A bent, riveted titanium plate torn off the S.E.A.P. lab.")
    add("lab_probe", dead_probe(), "lab_scrap", "A dead S.E.A.P. probe, its eye gone dark, half sunk in the sand.")
    add("lab_cable", cable_coil(), "lab_scrap", "A coil of heavy lab cable with a bare copper end.")
    add("lab_drum", drum(), "lab_scrap", "A dented titanium drum with a faded warning stripe.")
    add("lab_pipe", broken_pipe(), "lab_scrap", "A snapped length of titanium pipe.")
    add("lab_antenna", antenna(), "lab_scrap", "A snapped antenna, its red light still blinking.")
    add("lab_box", junction_box(), "lab_scrap", "A burst junction box, still sparking blue inside.")
    for i in range(3):
        add(f"crate_{i}", crate(i), "crate", "Old wooden supply crates left behind at an underground camp.")
        add(f"frozen_crate_{i}", crate(i, True), "frozen_crate", "Supply crates of a lost expedition, frosted over in the Arctic underground.")
    add("sled", sled(), "sled", "An expedition sled with a frozen canvas bundle still roped to it.")
    add("ice_throne", ice_throne(), "ice_throne", "The throne of the Ice Palace, carved from blue ice, a cold gem glowing in its crest.")
    for i, h in enumerate((30, 34, 38)):
        add(f"obelisk_{i}", obelisk(h), "obelisk", "A darkstone obelisk carved with glowing runes, deep in a julium grotto.")
    for i, n in enumerate((5, 9, 14, 20)):
        add(f"lure_{i}", lure(i, n), "lure", "A glowing angler lure dangling from the roof of a lantern hall: something waits in the dark.")
    add("coral_altar", coral_altar(), "coral_altar", "A coral brick altar crowned with glowing coral, in the Sunken Coral Temple.")

    manifest, out = [], {}
    for name, it in items.items():
        cv = it["cv"]
        EXPORT[name] = f"game/assets/decor/structures/{name}.png"
        out[name] = cv
        manifest.append({"name": name, "category": "decor", "kind": it["kind"], "desc": it["desc"],
                         "file": f"assets/decor/structures/{name}.png", "w": int(cv.w), "h": int(cv.h),
                         "sway": it["sway"], "front": False, "glow": bool((cv.emit > 0).any())})
    write_manifest("assets/decor/structures/structures.json", manifest)
    W = sum(out[k].w + 3 for k in items) + 4
    H = max(out[k].h for k in items) + 4
    lin = Canvas(W, H)
    x = 2
    for k in items:
        c = out[k]
        hang = items[k]["kind"].startswith("stal") or items[k]["kind"] in ("moss_drape", "lure")
        lin.paste(c, x, 2 if hang else H - 2 - c.h)
        x += c.w + 3
    out["structures_lineup"] = lin
    return out
