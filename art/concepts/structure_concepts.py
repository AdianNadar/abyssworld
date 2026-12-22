"""Concept pictures of the proposed underground structures (nothing here is in the game).

py art/concepts/structure_concepts.py  ->  art/out/concepts/<structure>.png (+ all.png contact sheet)

Each structure is laid out on a tile grid with the game's real terrain / wall atlases and decor
sprites, in small / medium / large versions side by side. Props that don't exist yet (merfolk
statue, obelisk, lures, sled, throne, altar) are rough stand-ins drawn here.
"""
import json
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
G = os.path.join(ROOT, "game")
OUT = os.path.join(ROOT, "art", "out", "concepts")
T = 8

MATS = ["sand", "coral", "reef", "cave", "hardsand", "goldsand", "mossrock", "sediment", "pebbles", "ice", "blueice",
        "silt", "frostrock", "wrecksand", "graverock", "hull", "deck", "beam", "sulphur", "magma", "glass", "iron",
        "marble", "plantmush", "deepfrost", "goldplate", "bone", "frostbrick", "mossbrick", "coralbrick", "gravebrick",
        "sandstone", "darkstone", "nestrock", "gold", "tiplate"]
M = {n: i for i, n in enumerate(MATS)}
NAT = 40

TER = Image.open(os.path.join(G, "assets/tiles/terrain_atlas.png")).convert("RGBA")
WAL = Image.open(os.path.join(G, "assets/tiles/walls_atlas.png")).convert("RGBA")
_cache = {}


def img(rel):
    if rel not in _cache:
        _cache[rel] = Image.open(os.path.join(G, "assets", rel)).convert("RGBA")
    return _cache[rel]


def frame(rel, n, i=0):
    im = img(rel)
    w = im.width // n
    return im.crop((i * w, 0, (i + 1) * w, im.height))


def decor(name):
    for f in ["ancient/ancient_decor", "structures/structures", "arctic/arctic_decor", "dark/dark_decor",
              "kelp_under/kelp_under"]:
        for d in json.load(open(os.path.join(G, "assets/decor/%s.json" % f))):
            if d["name"] == name:
                return img("decor/%s/%s.png" % (f.split("/")[0], name))
    return img("decor/%s.png" % name)


# ------------------------------------------------------------------ stand-in props (concept only)
def _px(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


MARBLE = [(58, 56, 62), (112, 108, 104), (168, 162, 152), (214, 208, 196), (236, 232, 222)]


def merfolk_statue():
    """A weathered marble merfolk guardian with a trident on a plinth (~18 x 40)."""
    im = _px(18, 40)
    d = ImageDraw.Draw(im)
    o, dk, md, lt, hi = MARBLE
    d.rectangle((2, 33, 15, 39), fill=md, outline=o)            # plinth
    d.line((3, 34, 14, 34), fill=hi)
    d.polygon([(6, 33), (11, 33), (12, 27), (10, 22), (7, 22), (5, 27)], fill=lt, outline=o)   # tail
    d.polygon([(4, 33), (7, 31), (6, 33)], fill=md, outline=o)
    d.polygon([(13, 33), (10, 31), (11, 33)], fill=md, outline=o)
    d.rectangle((6, 13, 11, 22), fill=lt, outline=o)            # torso
    d.line((7, 14, 7, 21), fill=hi)
    d.ellipse((6, 6, 11, 12), fill=lt, outline=o)               # head
    d.line((6, 7, 4, 13), fill=md)                              # hair
    d.line((11, 7, 13, 13), fill=md)
    d.line((12, 15, 15, 12), fill=lt)                           # arm up to the trident
    d.line((15, 2, 15, 32), fill=dk)                            # trident
    d.line((13, 2, 13, 5), fill=dk)
    d.line((17, 2, 17, 5), fill=dk)
    d.line((13, 5, 17, 5), fill=dk)
    d.line((5, 15, 3, 21), fill=lt)                             # other arm
    for x, y in [(8, 24), (10, 18), (7, 9)]:                    # cracks
        im.putpixel((x, y), dk)
    return im


def obelisk(h):
    """A tapering darkstone obelisk with glowing julium runes (returns sprite, glow)."""
    w = 18
    im, gl = _px(w, h), _px(w, h)
    d, g = ImageDraw.Draw(im), ImageDraw.Draw(gl)
    o, dk, md, lt = (14, 12, 24), (48, 42, 72), (78, 70, 108), (122, 112, 160)
    d.polygon([(4, h - 1), (13, h - 1), (11, 8), (8.5, 2), (6, 8)], fill=md, outline=o)
    d.line((6, 9, 5, h - 2), fill=lt)
    d.line((11, 9, 12, h - 2), fill=dk)
    d.rectangle((1, h - 6, 16, h - 1), fill=dk, outline=o)
    for y in range(14, h - 10, 7):                              # rune bands
        for x in (7, 8, 9, 10):
            if (x + y) % 3:
                im.putpixel((x, y), (120, 255, 220))
                g.ellipse((x - 2, y - 2, x + 2, y + 2), fill=(60, 220, 200, 140))
    im.putpixel((8, 4), (170, 255, 235))
    g.ellipse((5, 0, 12, 7), fill=(80, 240, 210, 170))
    return im, gl


def lure(length):
    """A hanging angler-style lure: a thin stalk ending in a glowing bulb (sprite, glow)."""
    im, gl = _px(11, length + 8), _px(11, length + 8)
    d, g = ImageDraw.Draw(im), ImageDraw.Draw(gl)
    for y in range(length):
        x = 5 + int(round(math.sin(y * 0.25) * 1.2))
        im.putpixel((x, y), (40, 34, 56))
    d.ellipse((2, length - 1, 8, length + 5), fill=(255, 236, 150), outline=(120, 90, 50))
    im.putpixel((4, length + 1), (255, 255, 230))
    g.ellipse((0, length - 3, 10, length + 7), fill=(255, 220, 120, 200))
    return im, gl


def sled():
    im = _px(26, 10)
    d = ImageDraw.Draw(im)
    d.rectangle((3, 2, 22, 5), fill=(122, 86, 58), outline=(54, 36, 26))
    d.line((4, 3, 21, 3), fill=(160, 120, 84))
    d.line((1, 8, 24, 8), fill=(170, 176, 186))
    d.line((24, 8, 25, 6), fill=(170, 176, 186))
    for x in (6, 12, 19):
        d.line((x, 6, x, 7), fill=(54, 36, 26))
    d.rectangle((8, 0, 15, 2), fill=(190, 210, 230), outline=(110, 130, 160))   # frosted bundle
    return im


def crate():
    im = _px(12, 10)
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 11, 9), fill=(118, 84, 56), outline=(50, 34, 24))
    d.line((0, 0, 11, 9), fill=(80, 56, 38))
    d.line((1, 4, 10, 4), fill=(150, 110, 76))
    return im


def frozen(sp):
    """Sprite under a sheet of ice (frosted tint + pale rim)."""
    a = np.array(sp).astype(float)
    a[..., :3] = a[..., :3] * 0.55 + np.array([150, 190, 225]) * 0.45
    return Image.fromarray(a.clip(0, 255).astype("uint8"))


def throne():
    im = _px(22, 30)
    d = ImageDraw.Draw(im)
    o, dk, md, lt = (36, 60, 110), (70, 120, 180), (120, 180, 230), (200, 236, 255)
    d.polygon([(4, 29), (4, 6), (7, 0), (11, 4), (15, 0), (18, 6), (18, 29)], fill=md, outline=o)   # back
    d.rectangle((1, 18, 21, 22), fill=lt, outline=o)            # seat
    d.rectangle((2, 22, 5, 29), fill=dk, outline=o)
    d.rectangle((17, 22, 20, 29), fill=dk, outline=o)
    d.line((7, 7, 7, 17), fill=lt)
    d.line((14, 7, 14, 17), fill=dk)
    return im


def altar():
    """A coral-brick altar topped with a glowing coral (sprite, glow)."""
    im, gl = _px(20, 22), _px(20, 22)
    d, g = ImageDraw.Draw(im), ImageDraw.Draw(gl)
    d.rectangle((2, 12, 17, 21), fill=(150, 96, 120), outline=(60, 34, 56))
    d.line((3, 13, 16, 13), fill=(200, 140, 160))
    d.line((2, 16, 17, 16), fill=(100, 60, 86))
    for i, (x, y) in enumerate([(6, 11), (9, 4), (12, 9), (14, 6), (8, 8)]):
        d.line((10, 11, x, y), fill=(255, 120, 190) if i % 2 else (120, 255, 230))
        g.ellipse((x - 3, y - 3, x + 3, y + 3), fill=(255, 140, 210, 150) if i % 2 else (120, 255, 230, 150))
    return im, gl


def chain_sprite(n):
    im = _px(4, n * T)
    for y in range(0, n * T, 3):
        ImageDraw.Draw(im).rectangle((1, y, 2, y + 1), outline=(120, 118, 126))
    return im


def rope_sprite(n):
    im = _px(3, n * T)
    for y in range(n * T):
        im.putpixel((1, y), (110, 140, 60) if y % 3 else (80, 104, 44))
    return im


# ------------------------------------------------------------------ scene
class Scene:
    def __init__(self, w, h, rock, wall, ocean, ambient=0.72, seed=1):
        self.w, self.h = w, h
        self.solid = {(x, y): rock for x in range(w) for y in range(h)}
        self.wall = {(x, y): wall for x in range(w) for y in range(h)}
        self.rock, self.wall_mat = rock, wall
        self.ocean, self.ambient = ocean, ambient
        self.back, self.front, self.glows, self.lights = [], [], [], []
        self.r = random.Random(seed)

    # carving / building
    def carve(self, cx, cy, rx, ry, rough=0.18):
        for y in range(int(cy - ry - 2), int(cy + ry + 3)):
            for x in range(int(cx - rx - 2), int(cx + rx + 3)):
                d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
                if d < 1.0 - self.r.uniform(0, rough):
                    self.solid.pop((x, y), None)

    def box(self, x0, y0, x1, y1, mat=None):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if mat is None:
                    self.solid.pop((x, y), None)
                else:
                    self.solid[(x, y)] = mat

    def walls(self, x0, y0, x1, y1, mat):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.wall[(x, y)] = mat

    def put(self, x, y, mat, chance=1.0):
        if self.r.random() < chance:
            self.solid[(x, y)] = mat

    # props: x in tiles (centre), floor = the floor row (sprite sits on top of it)
    def prop(self, sp, x, floor, front=False, glow=None, dx=0):
        px = int(x * T + 4 - sp.width / 2) + dx
        py = floor * T - sp.height
        (self.front if front else self.back).append((sp, px, py))
        if glow is not None:
            self.glows.append((glow, px, py))

    def hang(self, sp, x, ceil, glow=None):
        px = int(x * T + 4 - sp.width / 2)
        py = (ceil + 1) * T
        self.back.append((sp, px, py))
        if glow is not None:
            self.glows.append((glow, px, py))

    def light(self, x, y, r, col):
        self.lights.append((x * T + 4, y * T + 4, r * T, col))

    def chest(self, x, floor, kind="wood_chest"):
        self.prop(img("items/%s.png" % kind), x + 0.5, floor, front=True)

    # rendering
    def render(self):
        if getattr(self, "fy", None) is not None:              # nothing hollow under the floor
            for y in range(self.fy + 2, self.h):
                for x in range(self.w):
                    self.solid.setdefault((x, y), self.rock)
        W, H = self.w * T, self.h * T
        top, bot = self.ocean
        grad = np.linspace(0, 1, H)[:, None, None]
        bg = (np.array(top) * (1 - grad) + np.array(bot) * grad) * np.ones((H, W, 3))
        im = Image.fromarray(np.concatenate([bg, np.full((H, W, 1), 255)], 2).astype("uint8"), "RGBA")
        for (x, y), m in self.wall.items():
            v = (x * 7 + y * 13) % 3
            im.alpha_composite(WAL.crop((v * T, m * T, v * T + T, m * T + T)), (x * T, y * T))
        for sp, px, py in self.back:
            im.alpha_composite(sp, (px, py))
        for (x, y), m in self.solid.items():
            k = 0
            k |= 1 if (x, y - 1) in self.solid or y == 0 else 0
            k |= 2 if (x + 1, y) in self.solid or x == self.w - 1 else 0
            k |= 4 if (x, y + 1) in self.solid or y == self.h - 1 else 0
            k |= 8 if (x - 1, y) in self.solid or x == 0 else 0
            v = (x * 5 + y * 11) % 3
            im.alpha_composite(TER.crop((k * T, (m * 3 + v) * T, k * T + T, (m * 3 + v) * T + T)), (x * T, y * T))
        for sp, px, py in self.front:
            im.alpha_composite(sp, (px, py))
        # light: ambient + lights + every glow, multiplied in; glows added on top
        lm = np.full((H, W, 3), self.ambient)
        yy, xx = np.mgrid[0:H, 0:W]
        for lx, ly, lr, col in self.lights:
            f = np.clip(1 - np.hypot(xx - lx, yy - ly) / lr, 0, 1) ** 1.6
            lm += f[..., None] * np.array(col) / 255.0
        a = np.array(im).astype(float)
        a[..., :3] *= np.clip(lm, 0, 1.15)
        im = Image.fromarray(a.clip(0, 255).astype("uint8"), "RGBA")
        add = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        for g, px, py in self.glows:
            add.alpha_composite(g, (px, py))
        a = np.array(im).astype(float)
        b = np.array(add).astype(float)
        a[..., :3] += b[..., :3] * (b[..., 3:] / 255.0) * 0.8
        return Image.fromarray(a.clip(0, 255).astype("uint8"), "RGBA")


OCEAN = {"reef": ((14, 40, 62), (3, 10, 28)), "kelp": ((22, 46, 30), (4, 12, 8)), "rocky": ((24, 34, 42), (5, 8, 12)),
         "arctic": ((16, 40, 70), (3, 10, 26)), "dark": ((10, 9, 20), (2, 2, 6))}


def scene(biome, w, h, seed, ambient=0.75):
    rock, wall = {"reef": ("reef", "reef"), "kelp": ("hardsand", "hardsand"), "rocky": ("sediment", "sediment"),
                  "arctic": ("frostrock", "deepfrost"), "dark": ("darkstone", "darkstone")}[biome]
    return Scene(w, h, M[rock], M[wall], OCEAN[biome], ambient, seed)


SIZES = {"S": 0, "M": 1, "L": 2}


# ------------------------------------------------------------------ organic helpers (round 2)
def noise_fn(seed, scale=1.0):
    """Smooth 2-D noise in about -1..1 (a few random sine waves)."""
    r = random.Random(seed)
    waves = [(r.uniform(-1, 1) * scale, r.uniform(-1, 1) * scale, r.uniform(0, math.tau), r.uniform(0.4, 1.0))
             for _ in range(6)]
    tot = sum(w[3] for w in waves)
    return lambda x, y: sum(a * math.sin(fx * x + fy * y + ph) for fx, fy, ph, a in [(w[0], w[1], w[2], w[3]) for w in waves]) / tot


def blob(s, cx, cy, rx, ry, amp=0.28, seed=0, flat_floor=None):
    """Carve an organic cave: the ellipse's edge wobbles with noise; flat_floor keeps rows >= it solid."""
    n = noise_fn(seed + 7, 0.35)
    for y in range(int(cy - ry * 1.5), int(cy + ry * 1.5) + 1):
        for x in range(int(cx - rx * 1.5), int(cx + rx * 1.5) + 1):
            if flat_floor is not None and y >= flat_floor:
                continue
            d = math.hypot((x - cx) / rx, (y - cy) / ry)
            if d < 1.0 + amp * n(x, y):
                s.solid.pop((x, y), None)


def cwall(s, x0, y0, x1, y1, mat, skip=None):
    """Crafted (built) wall rows behind a structure."""
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if skip is None or not skip(x, y):
                s.wall[(x, y)] = mat + NAT


def ground(s, x0, x1, fy, mat, depth=3):
    """A level pad: solid from fy down, open above it (the structure's floor)."""
    for x in range(x0, x1 + 1):
        for y in range(fy, fy + depth):
            s.solid[(x, y)] = mat


def clear(s, x0, y0, x1, y1):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            s.solid.pop((x, y), None)


def fence(s, x0, x1, floor):
    for x in range(x0, x1 + 1):
        nm = "wood_fence_%d%d" % (0 if x == x0 else 1, 0 if x == x1 else 1)
        s.prop(img("items/fence/%s.png" % nm), x, floor, front=True)


def pole(s, x, floor, n):
    for i in range(n):
        s.prop(img("items/fence/wood_pole_%s.png" % ("top" if i == n - 1 else "mid")), x, floor - i)


def flag(s, x, floor, col):
    s.prop(frame("items/flag_%s_wave.png" % col, 6, 2), x, floor)


def banner(s, x, ceil, col):
    s.hang(frame("items/banner_%s_wave.png" % col, 6, 1), x, ceil)


def moss(s, x0, x1, y_ceil, chance=0.4):
    for x in range(x0, x1 + 1):
        if s.r.random() < chance:
            s.hang(decor("moss_drape_%d" % s.r.randint(0, 2)), x, y_ceil)


def roof_line(s, x, y_from):
    """The first open row under the rock above (x, y_from going up), i.e. the ceiling cell."""
    y = y_from
    while y > 0 and (x, y) not in s.solid:
        y -= 1
    return y


def floor_line(s, x, y_from):
    y = y_from
    while y < s.h - 1 and (x, y) not in s.solid:
        y += 1
    return y


def stal(s, kind, x0, x1, y_mid, chance=0.35, n=3):
    for x in range(x0, x1 + 1, 2):
        if s.r.random() < chance:
            c = roof_line(s, x, y_mid)
            if s.solid.get((x, c)) == s.rock and (x, c + 2) not in s.solid:   # natural rock only
                s.hang(decor("%s_%d" % (kind, s.r.randint(0, n - 1))), x, c)


# ------------------------------------------------------------------ new stand-in props (round 2)
def gold_rubble(r):
    """Gold rubble: spilled coins, a cracked gold plate and broken brick (stand-in)."""
    im = _px(18, 9)
    d = ImageDraw.Draw(im)
    d.polygon([(1, 8), (5, 3), (9, 5), (12, 2), (17, 8)], fill=(170, 120, 40), outline=(90, 56, 20))
    for _ in range(16):
        x, y = r.randint(2, 15), r.randint(4, 7)
        d.rectangle((x, y, x + 1, y), fill=r.choice([(255, 214, 90), (232, 176, 60), (255, 240, 160)]))
    d.polygon([(10, 8), (13, 4), (16, 8)], fill=(214, 190, 140), outline=(110, 92, 64))   # a broken brick
    return im


def brick_rubble(r, ramp):
    """A heap of broken bricks of one material (stand-in)."""
    o, dk, md, lt = ramp
    im = _px(16, 8)
    d = ImageDraw.Draw(im)
    for x, y, w_, h_ in [(1, 4, 5, 4), (5, 2, 6, 6), (10, 4, 5, 4), (7, 0, 4, 3)]:
        d.rectangle((x, y, x + w_ - 1, y + h_ - 1), fill=md, outline=o)
        d.line((x + 1, y + 1, x + w_ - 2, y + 1), fill=lt)
        if r.random() < 0.5:
            d.point((x + 2, y + h_ - 2), fill=dk)
    return im


SANDSTONE_RAMP = [(70, 50, 34), (140, 106, 70), (196, 158, 108), (228, 200, 150)]
CORAL_RAMP = [(54, 28, 48), (110, 62, 96), (160, 98, 132), (210, 150, 176)]
FROST_RAMP = [(30, 50, 86), (80, 120, 170), (140, 186, 226), (210, 236, 255)]


def hang_crystal(name):
    return decor(name).transpose(Image.FLIP_TOP_BOTTOM)


def mini_obelisk():
    return obelisk(40)


# ------------------------------------------------------------------ ROCKY: the lost city (round 2)
def rocky_ruins(size):
    """A district of the drowned city, built square and true, then broken in whole sections:
    S a pillared shrine, M a temple, L a temple between two houses joined by a wooden walkway.
    Sandstone brick, marble columns floor to roof, beam lintels, banners, flags, a wooden scaffold
    shoring up the damage, gold rubble and broken sandstone where it fell."""
    k = SIZES[size]
    w = [32, 46, 78][k]
    h = [22, 26, 30][k]
    s = scene("rocky", w, h, 200 + k, 0.6)
    fy = h - 5
    s.fy = fy
    cx = w // 2
    blob(s, cx, fy - h * 0.32, w / 2 - 3, h * 0.42, 0.22, 200 + k, flat_floor=fy)
    ground(s, 3, w - 4, fy, M["sandstone"], 1)

    def column(x, y0, y1):                                   # marble column, base + capital of sandstone
        for y in range(y0, y1 + 1):
            s.solid[(x, y)] = M["marble"]
        for dx in (-1, 0, 1):
            s.solid[(x + dx, y1 + 1)] = M["sandstone"]
            s.solid[(x + dx, y0 - 1)] = M["sandstone"]

    def shrine(tx, half, height, cols, broken=None):
        top = fy - height
        for i in range(2):                                   # two-step plinth
            for x in range(tx - half - 1 + i, tx + half + 2 - i):
                s.solid[(x, fy - 1 - i)] = M["sandstone"]
        base = fy - 2
        cwall(s, tx - half + 1, top + 1, tx + half - 1, base - 1, M["sandstone"])
        for x in cols:
            column(x, top + 2, base - 2)
        for x in range(tx - half - 1, tx + half + 2):        # entablature: brick slab + beam
            s.solid[(x, top)] = M["sandstone"]
            s.solid[(x, top + 1)] = M["beam"] if tx - half <= x <= tx + half else M["sandstone"]
        for i in range(1, 4):                                # pediment in even steps
            for x in range(tx - half + i * 2, tx + half - i * 2 + 1):
                s.solid[(x, top - i)] = M["sandstone"]
        if broken:                                           # a whole corner fell in, cleanly
            x0, x1, y0 = broken
            clear(s, x0, top - 4, x1, y0)
            for x in range(x0, x1 + 1):
                s.wall.pop((x, top + 1), None)
        return top, base

    if size == "S":
        top, base = shrine(cx, 9, 13, [cx - 7, cx - 3, cx + 3, cx + 7])
        s.prop(merfolk_statue(), cx, base, front=True)
        banner(s, cx - 5, top + 1, "blue")
        banner(s, cx + 5, top + 1, "blue")
        s.prop(gold_rubble(s.r), cx + 10, fy, front=True)
        s.prop(decor("fish_statue_2"), cx - 12, fy, front=True)
    else:
        half = 12
        top, base = shrine(cx, half, 17, [cx - 10, cx - 6, cx + 6, cx + 10],
                           broken=(cx + 8, cx + half + 1, fy - 12))
        s.prop(merfolk_statue(), cx, base, front=True)
        s.prop(decor("fish_statue_0"), cx - 3, base, front=True)
        s.prop(decor("fish_statue_1"), cx + 3, base, front=True)
        s.prop(decor("marble_lamp"), cx - 8, base, front=True)
        s.light(cx - 8, base - 3, 6, (140, 180, 220))
        banner(s, cx - 8, top + 1, "red")
        banner(s, cx - 4, top + 1, "red")
        # the wooden scaffold propping up the fallen corner
        sx = cx + half + 1
        for y in range(fy - 12, fy):
            s.solid[(sx, y)] = M["beam"]
        for x in range(cx + 7, sx + 1):
            s.solid[(x, fy - 12)] = M["deck"]
        fence(s, cx + 8, sx - 1, fy - 12)
        s.prop(brick_rubble(s.r, SANDSTONE_RAMP), cx + 9, base, front=True)
        s.prop(gold_rubble(s.r), cx + 11, fy, front=True)
        s.prop(brick_rubble(s.r, SANDSTONE_RAMP), cx + 14, fy, front=True)
        s.chest(cx + 2, base, "gold_chest")
        flag(s, cx - half - 4, fy, "red")
    if size == "L":
        def house(x0, x1, storeys, collapse=False):
            for st in range(storeys):
                f = fy - st * 6
                for y in range(f - 6, f):
                    for x in (x0, x1):
                        door = st == 0 and y >= f - 3 and x == (x1 if x0 < cx else x0)
                        if not door:
                            s.solid[(x, y)] = M["sandstone"]
                for x in range(x0, x1 + 1):
                    s.solid[(x, f - 6)] = M["deck"] if st < storeys - 1 else M["sandstone"]
                cwall(s, x0 + 1, f - 5, x1 - 1, f - 1, M["sandstone"],
                      skip=lambda xx, yy, f=f: (xx - x0) % 4 == 2 and yy in (f - 4, f - 3))   # windows
                s.prop(img("items/sandstone_table.png"), (x0 + x1) // 2, f, front=True)
                s.hang(img("items/sandstone_lantern.png"), (x0 + x1) // 2 + 2, f - 6,
                       glow=img("items/sandstone_lantern_glow.png"))
                s.light((x0 + x1) // 2 + 2, f - 4, 5, (255, 200, 140))
            if collapse:                                      # the roof and top storey caved in
                clear(s, x0 + 2, fy - storeys * 6, x1, fy - 7)
                for x in range(x0 + 2, x1):
                    s.wall.pop((x, fy - storeys * 6 + 1), None)
                s.prop(brick_rubble(s.r, SANDSTONE_RAMP), x0 + 3, fy, front=True)
                s.prop(gold_rubble(s.r), x1 - 2, fy, front=True)
            banner(s, x0 + 2, fy - storeys * 6, "yellow")

        house(5, 14, 2)
        house(w - 15, w - 6, 2, collapse=True)
        for x in range(15, cx - 13):                          # wooden walkway to the temple
            s.solid[(x, fy - 7)] = M["deck"]
        fence(s, 15, cx - 14, fy - 7)
        pole(s, 17, fy, 3)
    stal(s, "stal_rocky", 4, w - 5, fy - 4, 0.3)
    s.light(cx, fy - 8, w / 2, (40, 46, 56))
    return s


def rocky_opening(size):
    """Wider openings, done organically: a broad, uneven cavern with natural rock columns where
    stalactites met stalagmites, ledges along the walls and a silted floor."""
    k = SIZES[size]
    w, h = [40, 56, 72][k], [24, 28, 32][k]
    s = scene("rocky", w, h, 230 + k, 0.62)
    blob(s, w / 2, h / 2, w / 2 - 4, h / 2 - 3, 0.3, 230 + k)
    for i in range(k + 1):                                    # hourglass rock columns
        x = int(w * (i + 1) / (k + 2)) + s.r.randint(-2, 2)
        top, bot = roof_line(s, x, h // 2), floor_line(s, x, h // 2)
        for y in range(top, bot + 1):
            t = abs((y - (top + bot) / 2) / max(1, (bot - top) / 2))
            wd = int(round(t * 2.4))                          # thin waist, wide ends
            for dx in range(-wd, wd + 1):
                s.solid[(x + dx, y)] = M["sediment"] if abs(dx) < wd or wd == 0 else M["pebbles"]
    n = noise_fn(240 + k, 0.4)
    for x in range(4, w - 4):                                 # ledges along the cave walls
        for side in (-1, 1):
            pass
    for x in range(3, w - 3):                                 # silt drifts on the floor
        f = floor_line(s, x, h // 2)
        if n(x, 0) > 0.2 and (x, f - 1) not in s.solid:
            s.solid[(x, f - 1)] = M["silt"]
    stal(s, "stal_rocky", 4, w - 5, h // 2, 0.45)
    for x in range(4, w - 4, 3):
        f = floor_line(s, x, h // 2)
        if s.r.random() < 0.3:
            s.prop(decor(s.r.choice(["rocky_floor_0", "rocky_floor_1", "marble_chunk_0", "column_stump_0"]))
                   if False else decor(s.r.choice(["marble_chunk_0", "column_stump_0", "marble_chunk_2"])), x, f, front=True)
    s.light(w / 2, h / 2, w / 2, (40, 46, 56))
    return s


# ------------------------------------------------------------------ ARCTIC (round 2)
def frozen_expedition(size):
    """An expedition camp locked in the ice: a timber-framed plank hut with a pitched deck roof under
    snow-ice, a fenced yard with a sled and crates, a flag on a pole, lanterns on posts. Ice has grown
    over one side in a smooth bulge. M adds a scaffold over a dig pit; L a second hut and a lookout."""
    k = SIZES[size]
    w = [30, 44, 62][k]
    h = [22, 24, 28][k]
    s = scene("arctic", w, h, 300 + k, 0.64)
    fy = h - 5
    s.fy = fy
    blob(s, w / 2, fy - h * 0.3, w / 2 - 3, h * 0.38, 0.22, 300 + k, flat_floor=fy)
    ground(s, 3, w - 4, fy, M["ice"], 1)

    def hut(x0, x1):
        for y in range(fy - 7, fy):
            for x in range(x0, x1 + 1):
                if x in (x0, x1):
                    if not (x == x1 and y >= fy - 3):
                        s.solid[(x, y)] = M["beam"]
                else:
                    s.solid.pop((x, y), None)
        cwall(s, x0 + 1, fy - 7, x1 - 1, fy - 1, M["hull"])
        for x in range(x0, x1 + 1):
            s.solid[(x, fy - 7)] = M["beam"]
        mid = (x0 + x1) / 2
        for i in range(1, 4):                                  # pitched roof, snow on top
            for x in range(x0 - 1 + i, x1 + 2 - i):
                s.solid[(x, fy - 7 - i)] = M["deck"]
            s.solid[(x0 - 1 + i, fy - 8 - i)] = M["ice"]
            s.solid[(x1 + 1 - i, fy - 8 - i)] = M["ice"]
        for x in range(int(mid) - 1, int(mid) + 2):
            s.solid[(x, fy - 11)] = M["ice"]
        s.prop(img("items/wood_table.png"), x0 + 3, fy, front=True)
        s.prop(img("items/wood_chair.png"), x0 + 1, fy, front=True)
        s.hang(img("items/frost_lantern.png"), int(mid), fy - 7, glow=img("items/frost_lantern_glow.png"))
        s.light(int(mid), fy - 4, 6, (150, 200, 255))
        for i, nm in enumerate(["icicle_1", "icicle_3", "icicle_0"]):
            s.hang(decor(nm), x1 + 1 - i, fy - 9 + i)

    hx = 6
    hut(hx, hx + 9)
    ice_n = noise_fn(310 + k, 0.5)                              # ice grown over the hut's back corner
    for y in range(fy - 10, fy):
        for x in range(hx - 3, hx + 3):
            if math.hypot((x - hx + 1) / 3.2, (y - fy + 5) / 5.5) < 1 + 0.25 * ice_n(x, y):
                s.solid[(x, y)] = M["blueice"] if (x + y) % 5 else M["ice"]
    s.chest(hx + 5, fy, "frost_chest")
    yard = hx + 12
    fence(s, yard, yard + 7, fy)
    s.prop(frozen(sled()), yard + 3, fy, front=True)
    s.prop(frame("items/white_flag_wave.png", 6, 3), yard + 10, fy)
    s.prop(frozen(crate()), yard + 5, fy, front=True, dx=6)
    if k >= 1:                                                # a scaffold over a dig pit
        px = w - 12
        clear(s, px, fy, px + 4, fy + 2)
        for y in range(fy - 6, fy):
            s.solid[(px - 1, y)] = M["beam"]
            s.solid[(px + 5, y)] = M["beam"]
        for x in range(px - 1, px + 6):
            s.solid[(x, fy - 6)] = M["deck"]
        s.back.append((rope_sprite(7), (px + 2) * T + 3, (fy - 5) * T))
        fence(s, px - 1, px + 5, fy - 6)
        s.prop(frozen(crate()), px + 2, fy + 3, front=True)
    if k == 2:
        hut(w // 2 + 2, w // 2 + 10)
        s.prop(decor("ice_chunk_2"), w // 2, fy, front=True)
    for x in range(4, w - 4, 4):
        if s.r.random() < 0.25 and (x, fy - 1) not in s.solid:
            s.prop(decor("frozen_gravel_%d" % s.r.randint(0, 2)), x, fy, front=True)
    stal(s, "icicle", 4, w - 5, fy - 4, 0.3, 7)
    return s


def ice_palace(size):
    """(Liked as is.) A ruined palace of blue ice and frost brick: throne hall, spires, gallery."""
    k = SIZES[size]
    w = [30, 46, 66][k]
    h = [26, 34, 38][k]
    s = scene("arctic", w, h, 60 + k, 0.64)
    fy = h - 5
    s.fy = fy
    cx = w // 2
    blob(s, cx, fy - h / 2 + 4, w / 2 - 3, h / 2 - 3, 0.18, 60 + k, flat_floor=fy)
    s.box(3, fy, w - 4, fy + 1, M["frostbrick"])
    hx = 10
    for y in range(fy - 11, fy):
        for x in range(cx - hx, cx + hx + 1):
            if x in (cx - hx, cx + hx) and not (y >= fy - 4):
                s.solid[(x, y)] = M["blueice"]
            elif (x, y) in s.solid:
                s.solid.pop((x, y))
            s.wall[(x, y)] = M["frostbrick"]
    for i in range(4):
        for x in range(cx - hx + i, cx + hx + 1 - i):
            if not (i == 0 and x in (cx + 4, cx + 5)):
                s.put(x, fy - 12 - i, M["blueice"])
    s.prop(throne(), cx, fy, front=True)
    for x in (cx - 7, cx + 7):
        s.prop(decor("ice_pillar_0"), x, fy)
    s.hang(img("items/glacial_chandelier.png"), cx, fy - 12, glow=img("items/glacial_chandelier_glow.png"))
    s.light(cx, fy - 8, 9, (120, 180, 255))
    s.chest(cx + 3, fy, "glacial_chest")

    def spire(x, top):
        for y in range(top, fy):
            wd = max(0, (y - top) // 5)
            for xx in range(x - wd, x + wd + 1):
                s.put(xx, y, M["blueice"] if abs(xx - x) == wd else M["frostbrick"], 0.97)
        s.put(x, top - 1, M["ice"])

    if k >= 1:
        spire(cx - hx - 4, fy - 22)
        spire(cx + hx + 4, fy - 20)
    if k == 2:
        spire(6, fy - 14)
        spire(w - 7, fy - 15)
        for x in range(cx - hx + 3, cx + hx - 2):
            s.put(x, fy - 16, M["frostbrick"], 0.9)
        s.prop(decor("ice_pillar_1"), cx - 5, fy - 16)
        s.prop(decor("ice_pillar_1"), cx + 5, fy - 16)
    for x in range(4, w - 4, 3):
        if s.r.random() < 0.25:
            s.prop(decor("ice_plate_%d" % s.r.randint(0, 2)), x, fy, front=True)
    return s


# ------------------------------------------------------------------ DARK CAVERNS (round 2)
def obelisk_chamber(size):
    """A small crystal grotto (at most 10 blocks tall): a squat rune-lit obelisk on a darkstone step,
    the chamber packed with julium - on the floor, the walls and hanging from the roof."""
    k = SIZES[size]
    w, h = [18, 22, 26][k], [12, 13, 14][k]
    s = scene("dark", w, h, 400 + k, 0.3)
    fy = h - 2
    s.fy = fy
    cx = w // 2
    blob(s, cx, fy - 4, w / 2 - 3, 4.6, 0.2, 400 + k, flat_floor=fy)
    ground(s, 2, w - 3, fy, M["darkstone"], 1)
    for x in range(cx - 2, cx + 3):
        s.solid[(x, fy - 1)] = M["darkstone"]
    sp, gl = obelisk([32, 36, 40][k])
    s.prop(sp, cx, fy - 1, glow=gl)
    for yy in range(0, 5, 2):
        s.light(cx, fy - 2 - yy, 3.5, (150, 200, 220))
    sizes = ["short", "tall", "large"]
    for x in range(3, w - 3):                                  # packed: every floor spot that fits
        if abs(x - cx) <= 2:
            continue
        f = floor_line(s, x, fy - 3)
        s.prop(decor("julium_%s_%d" % (s.r.choice(sizes), s.r.randint(0, 1))), x, f, front=True)
        s.light(x, f - 1, 2.2, (70, 140, 255))
        c = roof_line(s, x, fy - 4)
        if s.r.random() < 0.7 and (x, c) in s.solid:
            s.hang(hang_crystal("julium_%s_%d" % (s.r.choice(sizes[:2]), s.r.randint(0, 1))), x, c)
            s.light(x, c + 1, 2.2, (70, 140, 255))
    if k >= 1:
        s.chest(cx + 3, fy, "grave_chest")
    return s


def lantern_hall(size):
    """A low, tight hall lit only by hanging lures - a deep-angler ambush spot. Smaller now."""
    k = SIZES[size]
    w = [22, 30, 38][k]
    h = 13
    s = scene("dark", w, h, 420 + k, 0.22)
    fy = h - 3
    s.fy = fy
    blob(s, w / 2, fy - 3, w / 2 - 3, 3.6, 0.25, 420 + k, flat_floor=fy)
    ground(s, 2, w - 3, fy, M["darkstone"], 1)
    for x in range(4, w - 4, 2):
        c = roof_line(s, x, fy - 3)
        if s.r.random() < 0.55 and (x, c) in s.solid:
            sp, gl = lure(s.r.randint(4, 14))
            s.hang(sp, x, c, glow=gl)
            s.light(x, c + 2, 3.5, (180, 150, 60))
    for x in range(3, w - 3, 3):
        if s.r.random() < 0.4:
            s.prop(decor(s.r.choice(["stalag_dark_0", "stalag_dark_1", "fish_bones_0", "fish_bones_2"])), x, fy, front=True)
    s.prop(frame("creatures/deep_angler.png", 6), w // 2, fy - 2)
    return s


# ------------------------------------------------------------------ REEF (round 2)
def coral_temple(size):
    """A sunken temple of coral brick with a wooden frame: beam posts and lintels, deck floors, coral
    columns, blue banners, the glowing altar. Coral has grown back over the broken side (rubble and
    glowing coral in the gap). S shrine, M two floors, L two floors and a side gallery."""
    k = SIZES[size]
    w = [30, 40, 56][k]
    h = [22, 30, 30][k]
    s = scene("reef", w, h, 500 + k, 0.6)
    fy = h - 4
    s.fy = fy
    cx = w // 2
    blob(s, cx, fy - h * 0.38, w / 2 - 3, h * 0.45, 0.22, 500 + k, flat_floor=fy)
    ground(s, 3, w - 4, fy, M["reef"], 1)
    hw = 10
    floors = [fy] + ([fy - 10] if k else [])
    for i, f in enumerate(floors):
        cwall(s, cx - hw + 1, f - 9, cx + hw - 1, f - 1, M["coralbrick"])
        for y in range(f - 9, f):
            for x in (cx - hw, cx + hw):
                if not (i == 0 and y >= f - 3):               # ground-floor doorways both sides
                    s.solid[(x, y)] = M["beam"]
        for x in range(cx - hw, cx + hw + 1):                 # deck floor / brick roof + beam
            s.solid[(x, f - 10)] = M["coralbrick"] if i == len(floors) - 1 else M["deck"]
            s.solid[(x, f - 9)] = M["beam"] if x in (cx - hw, cx + hw, cx) else s.solid.get((x, f - 9), None) or M["beam"]
            if x not in (cx - hw, cx + hw, cx):
                s.solid.pop((x, f - 9), None)
        if i == 0 and k:
            for x in (cx + 5, cx + 6):
                s.solid.pop((x, f - 10), None)                # a hatch up to the next floor
        for x in (cx - 6, cx + 6):
            s.prop(decor("reef_pillar_%d" % (i % 2)), x, f)
        banner(s, cx - 3, f - 9, "blue")
        banner(s, cx + 3, f - 9, "blue")
    for i in range(1, 4):                                    # stepped brick roof
        for x in range(cx - hw + i * 2, cx + hw - i * 2 + 1):
            s.solid[(x, floors[-1] - 10 - i)] = M["coralbrick"]
    f0 = floors[0]
    for x in (cx - hw, cx + hw):                              # coral doors in the doorways
        s.prop(img("items/coral_door.png"), x, f0, front=True)
    s.prop(img("items/coral_table.png"), cx - 6, f0, front=True, dx=-4)
    s.prop(img("items/coral_chair.png"), cx - 8, f0, front=True)
    s.prop(img("items/coral_chair.png").transpose(Image.FLIP_LEFT_RIGHT), cx - 3, f0, front=True)
    s.prop(img("items/coral_shelf.png"), cx + 4, f0, front=True)       # the Coral Platform
    s.prop(img("items/anvil.png"), cx + 7, f0, front=True)
    for f in floors:                                          # chains from the ceiling beams, lanterns on two
        for j, x in enumerate((cx - 8, cx - 1, cx + 8)):
            n = 3 if j != 1 else 2
            s.back.append((chain_sprite(n), x * T + 2, (f - 8) * T))
            if j != 1:
                s.prop(img("items/coral_lantern.png"), x, f - 8 + n + 2, glow=img("items/coral_lantern_glow.png"))
                s.light(x, f - 8 + n + 1, 4, (255, 170, 210))
    sp, gl = altar()
    s.prop(sp, cx, floors[-1], front=True, glow=gl)
    s.light(cx, floors[-1] - 2, 6, (220, 120, 200))
    s.chest(cx + 1, floors[0], "coral_chest")
    gx = cx + hw + 1                                          # the broken side, regrown with coral
    if k == 2:
        for y in range(fy - 7, fy):
            for x in range(gx, gx + 10):
                s.solid.pop((x, y), None)
        cwall(s, gx, fy - 7, gx + 9, fy - 1, M["coralbrick"], skip=lambda x, y: x > gx + 5 and y < fy - 4)
        for x in range(gx, gx + 10):
            s.solid[(x, fy - 8)] = M["coralbrick"] if x < gx + 5 else s.solid.get((x, fy - 8), M["reef"])
        s.solid[(gx + 9, fy - 1)] = M["beam"]
        for y in range(fy - 8, fy):
            s.solid[(gx + 10, y)] = M["beam"]
    for x in range(cx + hw + 1, w - 4):
        if s.r.random() < 0.5:
            nm = s.r.choice(["polyps_cyan", "branch_glow", "tube_glow", "polyps_magenta", "fan_violet"])
            gp = os.path.join(G, "assets/decor/%s_glow.png" % nm)
            s.prop(decor(nm), x, fy, front=True, glow=img("decor/%s_glow.png" % nm) if os.path.exists(gp) else None)
    s.prop(brick_rubble(s.r, CORAL_RAMP), cx + hw + 2, fy, front=True)
    s.prop(decor("rubble_coral_1") if False else brick_rubble(s.r, CORAL_RAMP), cx - hw - 3, fy, front=True)
    for x in range(4, cx - hw - 1):
        if s.r.random() < 0.4:
            s.prop(decor(s.r.choice(["polyps_green", "seagrass_1", "fan_red"])), x, fy, front=True)
    return s


# ------------------------------------------------------------------ KELP (round 2)
def tree(s, x, fy, height, spread, rng):
    """A wooden underground tree: a 2-wide beam trunk that thins, roots of beam along the floor,
    diagonal branches, and a canopy of glowing leaves / plant mush hanging from them."""
    top = fy - height
    for y in range(top, fy):
        s.solid[(x, y)] = M["beam"]
        if y > top + height // 3:
            s.solid[(x + 1, y)] = M["beam"]
    for d in (-1, 1):                                         # roots
        n = rng.randint(2, 4)
        for i in range(1, n + 1):
            s.solid[(x + (0 if d < 0 else 1) + d * i, fy - (1 if i < n else 0))] = M["beam"]
    tips = []
    for b in range(spread):                                   # branches
        d = -1 if b % 2 == 0 else 1
        y0 = top + 2 + b * max(2, height // (spread + 2))
        L = rng.randint(3, 5)
        for i in range(1, L + 1):
            q = (x + (0 if d < 0 else 1) + d * i, y0 - i // 2)
            s.solid[q] = M["beam"]
        tips.append((x + (0 if d < 0 else 1) + d * L, y0 - L // 2))
    tips.append((x, top))
    for tx, ty in tips:                                       # canopy clumps on the tips
        for dy in range(-2, 1):
            for dx in range(-2, 3):
                if abs(dx) + abs(dy) <= 3 and rng.random() < 0.85:
                    s.solid[(tx + dx, ty + dy - 1)] = M["plantmush"]
        s.hang(decor("algae_clump_%d" % rng.randint(0, 3)).transpose(Image.FLIP_TOP_BOTTOM), tx + 1, ty)
        s.light(tx, ty - 2, 4, (110, 220, 120))


def under_forest(size):
    """A mini underground forest: a wide cavern with wooden trees of mixed heights, roots over the
    floor, glowing canopies, kelp and leafy undergrowth. L adds a treehouse platform with a fence,
    a rope up and the chest."""
    k = SIZES[size]
    w = [34, 48, 64][k]
    h = [24, 28, 32][k]
    s = scene("kelp", w, h, 600 + k, 0.58)
    fy = h - 4
    s.fy = fy
    blob(s, w / 2, fy - h * 0.38, w / 2 - 3, h * 0.45, 0.25, 600 + k, flat_floor=fy)
    ground(s, 3, w - 4, fy, M["plantmush"], 1)
    xs = [[10, 22], [9, 20, 34], [8, 19, 31, 44, 55]][k]
    hs = [[12, 9], [14, 10, 16], [12, 17, 10, 19, 11]][k]
    for x, hh in zip(xs, hs):
        tree(s, x, fy, hh, 3 if hh > 12 else 2, s.r)
    if k == 2:                                                # a treehouse in the tallest
        tx = xs[3]
        py = fy - 11
        for x in range(tx - 4, tx + 6):
            s.solid[(x, py)] = M["deck"]
        fence(s, tx - 4, tx - 2, py)
        fence(s, tx + 3, tx + 5, py)
        s.back.append((rope_sprite(10), (tx - 3) * T + 3, (py + 1) * T))
        s.chest(tx + 1, py, "wood_chest")
        s.hang(img("items/glow_lantern.png"), tx + 4, py - 4, glow=img("items/glow_lantern_glow.png"))
    elif k == 1:
        s.chest(xs[1] + 3, fy, "wood_chest")
    for x in range(4, w - 4):
        if (x, fy - 1) not in s.solid and s.r.random() < 0.35:
            s.prop(decor(s.r.choice(["leafy_0", "leafy_2", "leafy_4", "kelp_0", "kelp_1", "algae_clump_1"])), x, fy, front=True)
    s.light(w / 2, fy - 6, w / 2, (40, 60, 40))
    return s


def forager_camp(size):
    """(Fine as is, a little more wood.) A forager's camp on a deck platform with a fence, crates,
    farm plots of kelp, a lantern on a rope, a flag on a pole and an Algae Vat."""
    k = SIZES[size]
    w = [32, 44, 60][k]
    h = 22
    s = scene("kelp", w, h, 120 + k, 0.6)
    fy = h - 5
    s.fy = fy
    blob(s, w / 2, fy - 6, w / 2 - 3, 7.5, 0.22, 120 + k, flat_floor=fy)
    ground(s, 3, w - 4, fy, M["hardsand"], 1)
    s.box(6, fy - 1, w // 2 + 2, fy - 1, M["deck"])
    s.solid[(6, fy - 2)] = M["beam"]
    fence(s, 7, 9, fy - 1)
    s.prop(img("items/wood_table.png"), 12, fy - 1, front=True)
    s.prop(img("items/wood_chair.png"), 10, fy - 1, front=True)
    s.chest(w // 2 - 2, fy - 1)
    s.back.append((rope_sprite(5), 14 * T + 3, (fy - 12) * T))
    s.prop(img("items/glow_lantern.png"), 14, fy - 6, glow=img("items/glow_lantern_glow.png"))
    s.light(14, fy - 6, 6, (255, 220, 140))
    flag(s, w // 2 + 4, fy - 1, "green")
    plots = [w // 2 + 6] + ([w // 2 + 12] if k else []) + ([w // 2 + 18, w // 2 + 24] if k == 2 else [])
    for x in plots:
        for dx in range(4):
            s.solid[(x + dx, fy)] = M["plantmush"]
            s.prop(decor("kelp_%d" % s.r.randint(0, 2)), x + dx, fy)
        fence(s, x - 1, x - 1, fy)
    for i in range(1 + k):
        s.prop(crate(), 4 + i, fy, front=True, dx=i * 3)
    return s


# ------------------------------------------------------------------ sheets
STRUCTS = [
    ("rocky_ruins", "Rocky - Lost city (S pillared shrine / M temple + scaffold / L temple + two houses + walkway)", rocky_ruins),
    ("rocky_opening", "Rocky - Wider openings (organic galleries, hourglass rock columns, silt drifts)", rocky_opening),
    ("frozen_expedition", "Arctic - Frozen Expedition (timber hut, fenced yard, flag; M dig scaffold; L 2nd hut)", frozen_expedition),
    ("ice_palace", "Arctic - Ice Palace Ruin (unchanged)", ice_palace),
    ("obelisk_chamber", "Dark Caverns - Crystal obelisk grotto (max 10 tall, packed with julium)", obelisk_chamber),
    ("lantern_hall", "Dark Caverns - Angler's Lantern Hall (smaller)", lantern_hall),
    ("coral_temple", "Reef - Sunken Coral Temple (coral brick + timber frame, banners, regrown broken side)", coral_temple),
    ("under_forest", "Kelp - Underground forest (wooden trees, glowing canopies; L treehouse)", under_forest),
    ("forager_camp", "Kelp - Forager's Camp (more wood: fence, flag pole)", forager_camp),
]


def sheet(name, title, fn, scale=2):
    shots = [fn(sz).render() for sz in "SML"]
    gap = 12
    W = sum(s.width for s in shots) + gap * 4
    H = max(s.height for s in shots) + 30
    out = Image.new("RGBA", (W, H), (12, 14, 20, 255))
    d = ImageDraw.Draw(out)
    d.text((gap, 6), title, fill=(230, 230, 230))
    x = gap
    for sz, s in zip("SML", shots):
        out.alpha_composite(s, (x, 24 + H - 30 - s.height))
        d.text((x + 2, 24 + H - 30 - s.height), sz, fill=(255, 220, 120))
        x += s.width + gap
    out = out.resize((W * scale, H * scale), Image.NEAREST)
    out.save(os.path.join(OUT, name + ".png"))
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    for f in os.listdir(OUT):                                  # (old round's sheets go)
        if f.endswith(".png"):
            os.remove(os.path.join(OUT, f))
    pics = [sheet(*s) for s in STRUCTS]
    W = max(p.width for p in pics)
    H = sum(p.height for p in pics)
    allp = Image.new("RGBA", (W, H), (12, 14, 20, 255))
    y = 0
    for p in pics:
        allp.alpha_composite(p, (0, y))
        y += p.height
    allp.save(os.path.join(OUT, "all.png"))
    print("concepts ->", OUT)


if __name__ == "__main__":
    main()
