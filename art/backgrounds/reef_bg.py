"""Parallax background for the Beginner Reef: 4 lit layers (480 wide, tile horizontally).

  bg_far  : rolling hills lost in the haze, colossal tree corals, merfolk towers with faint lit
            windows, rock spires and table-coral mesas.
  bg_far2 : nearer hills carpeted in a coral forest: tree corals, sea fans, brain domes, table
            corals, kelp and a ruined arch; faint glowing polyps.
  bg_mid  : big coral heads, fans, broken columns, tube clusters, kelp stands; muted pink /
            purple / orange coral tips and anemones catch the light.
  bg_near : darkest framing layer: huge brain-coral heads, fans, kelp and branch corals.
  rays    : sunlight shafts (additive in-game, legacy).
Every layer is drawn flat, then lit by bg_kit.light (gradient, rim light, shaded undersides).
The helpers below the imports (mounds, flat, kelp_silhouette, rim, specks) are shared with the
other biome scripts.
"""
import math
import random

import numpy as np

from pixelkit import Canvas
from pixelkit.catalog import write_manifest
from pixelkit.decor import branch_coral, tree_coral
from pixelkit.rig import capsule

from art.backgrounds import bg_kit as K

W, H = 480, 240
EXPORT = {"bg_far": "game/assets/bg/bg_far.png", "bg_far2": "game/assets/bg/bg_far2.png",
          "bg_mid": "game/assets/bg/bg_mid.png", "bg_near": "game/assets/bg/bg_near.png",
          "rays": "game/assets/bg/rays.png"}
REVIEW = ["bg_stack"]


# ------------------------------------------------------------------ shared helpers (other scripts)
def mounds(cv, col, base, amps, seed):
    rnd = random.Random(seed)
    ph = [rnd.uniform(0, 6.28) for _ in amps]
    for x in range(W):
        h = base + sum(a * math.sin(2 * math.pi * k * x / W + p) for (k, a), p in zip(amps, ph))
        for y in range(max(0, int(cv.h - h)), cv.h):
            cv.set(x, y, col)


def flat(s, col):
    s.px[s.opaque] = list(col) + [255]
    s.emit[:] = 0
    return s


def kelp_silhouette(cv, x, ground, h, col, seed, thick=1.0):
    K.kelp(cv, x, ground, h, col, seed, thick)


def rim(cv, col):
    a = cv.opaque.copy()
    for y in range(1, cv.h):
        for x in range(W):
            if a[y, x] and not a[y - 1, x] and cv.emit[y, x] == 0:
                cv.set(x, y, col)


def specks(cv, n, col, seed, ymax):
    K.specks(cv, n, col, seed, ymax)


# ------------------------------------------------------------------ reef pieces
def coral_tree(cv, x, ground, col, seed, size):
    t = flat(tree_coral([col] * 5, seed, size), col).trim()
    for o in (-W, 0, W):
        cv.paste(t, int(x - t.w // 2 + o), int(ground - t.h + 4))


def coral_branch(cv, x, ground, col, seed, size):
    s = flat(branch_coral([col] * 5, seed, size), col).trim()
    for o in (-W, 0, W):
        cv.paste(s, int(x - s.w // 2 + o), int(ground - s.h + 3))


def tubes(cv, x, ground, col, seed, n=5, h=16):
    rnd = random.Random(seed)
    for i in range(n):
        tx = x + (i - n / 2) * 3 + rnd.uniform(-1, 1)
        th = h * rnd.uniform(0.5, 1.0)
        cv.rect(int(tx), int(ground - th), int(tx) + 1, int(ground), col)
        cv.rect(int(tx) - 1, int(ground - th), int(tx) + 2, int(ground - th) + 1, col)


def layer_far():
    c = (40, 40, 41)                              # draw colour (recoloured by light)
    cv = Canvas(W, H)
    hs = K.ridge(1, 74, [(1, 12), (2, 8), (5, 3)])
    K.hills(cv, hs, c)
    rnd = random.Random(2)
    for i, x in enumerate((40, 180, 320, 440)):
        coral_tree(cv, x, K.ground_y(hs, x), c, 20 + i, rnd.uniform(4.2, 5.4))
    for x, h in ((112, 118), (365, 96), (250, 70)):
        K.wrapx(K.tower, cv, x, K.ground_y(hs, x) + 4, 18, h, c)
    for i, x in enumerate((215, 470)):
        K.wrapx(K.pillar, cv, x, K.ground_y(hs, x) + 4, 16, 104 + i * 22, c, i, 0.5)
    for x in (70, 290, 410):
        K.wrapx(K.table, cv, x, K.ground_y(hs, x) + 2, 18, 22, c)
    K.light(cv, c, (36, 82, 120), (20, 54, 90), (58, 112, 150), (18, 48, 82))
    for x, h in ((112, 118), (365, 96), (250, 70)):              # faint lit windows
        g = K.ground_y(hs, x) + 4
        for j in range(6, h - 6, 10):
            for s in (-1, 1):
                cv.rect(int(x + s * 3), g - j - 3, int(x + s * 3), g - j - 2, (70, 150, 170))
    K.specks(cv, 70, (80, 160, 190), 3, H - 90)
    return cv


def layer_far2():
    c = (40, 40, 42)
    cv = Canvas(W, H)
    hs = K.ridge(4, 62, [(2, 9), (3, 6), (7, 2)])
    K.hills(cv, hs, c)
    rnd = random.Random(5)
    K.wrapx(K.arch, cv, 300, K.ground_y(hs, 300) + 3, 30, 21, c, True)
    for i, x in enumerate((60, 225, 410)):
        coral_tree(cv, x, K.ground_y(hs, x), c, 40 + i, rnd.uniform(3.0, 3.8))
    for i in range(5):
        x = rnd.uniform(0, W)
        K.wrapx(K.fan, cv, x, K.ground_y(hs, x) + 1, rnd.uniform(16, 24), c, 60 + i)
    cp = (41, 40, 42)
    for i in range(9):
        x = rnd.uniform(0, W)
        K.wrapx(K.brain, cv, x, K.ground_y(hs, x) + 3, rnd.uniform(8, 16), rnd.uniform(6, 10), cp)
    for i in range(6):
        x = rnd.uniform(0, W)
        K.wrapx(K.table, cv, x, K.ground_y(hs, x) + 2, rnd.uniform(10, 18), rnd.uniform(10, 20), c)
    for i in range(4):
        x = rnd.uniform(0, W)
        K.wrapx(K.kelp, cv, x, K.ground_y(hs, x) + 2, rnd.randint(70, 130), c, 80 + i, 1.2)
    K.light(cv, c, (32, 76, 114), (20, 54, 86), (58, 110, 148), (16, 44, 74))
    K.light(cv, cp, (50, 66, 112), (32, 46, 84), (84, 104, 150), (26, 38, 70))
    K.dots_on(cv, 40, (60, 170, 170), 7, K.top_edge(cv))          # glowing polyps on the crests
    K.dots_on(cv, 18, (150, 90, 150), 8, K.top_edge(cv))
    return cv


def layer_mid():
    c = (40, 40, 43)
    cv = Canvas(W, H)
    hs = K.ridge(9, 48, [(2, 7), (4, 4), (9, 2)])
    K.hills(cv, hs, c)
    rnd = random.Random(10)
    for x, h, br in ((120, 62, True), (136, 44, True), (420, 72, False), (438, 36, True)):
        K.wrapx(K.column, cv, x, K.ground_y(hs, x) + 2, 7, h, c, br, x)
    for i, x in enumerate((70, 300)):
        coral_tree(cv, x, K.ground_y(hs, x), c, 140 + i, rnd.uniform(2.6, 3.2))
    cp, ct = (41, 40, 43), (42, 40, 43)            # coloured corals get their own light
    for i in range(8):
        x = rnd.uniform(0, W)
        K.wrapx(K.brain, cv, x, K.ground_y(hs, x) + 4, rnd.uniform(10, 20), rnd.uniform(7, 12), cp)
    for i in range(3):
        x = rnd.uniform(0, W)
        K.wrapx(K.table, cv, x, K.ground_y(hs, x) + 2, rnd.uniform(14, 22), rnd.uniform(14, 24), ct)
    for i in range(5):
        x = rnd.uniform(0, W)
        K.wrapx(K.fan, cv, x, K.ground_y(hs, x) + 1, rnd.uniform(18, 28), c, 160 + i)
    for i in range(5):
        x = rnd.uniform(0, W)
        K.wrapx(tubes, cv, x, K.ground_y(hs, x) + 2, c, 170 + i, rnd.randint(4, 7), rnd.randint(12, 22))
    for i in range(5):
        x = rnd.uniform(0, W)
        coral_branch(cv, x, K.ground_y(hs, x), c, 180 + i, rnd.uniform(1.1, 1.7))
    for i, x in enumerate((20, 165, 385, 465)):
        K.wrapx(K.kelp, cv, x, K.ground_y(hs, x) + 2, rnd.randint(100, 160), c, 190 + i, 1.7)
    K.light(cv, c, (18, 46, 82), (8, 26, 50), (50, 102, 140), (5, 20, 40))
    K.light(cv, cp, (62, 42, 100), (34, 24, 64), (110, 76, 150), (24, 16, 44))
    K.light(cv, ct, (26, 78, 96), (14, 46, 62), (64, 140, 150), (10, 34, 46))
    for y in range(H):                                          # brain-coral grooves on the purple domes
        for x in range(W):
            r, g, b, al = cv.get(x, y)
            if al and r > g + 12 and math.sin(x * 0.9 + math.sin(y * 0.7) * 2.2) > 0.7:
                cv.set(x, y, (int(r * 0.7), int(g * 0.7), int(b * 0.75)))
    tops = K.top_edge(cv)
    for i, col in enumerate(((150, 70, 110), (120, 70, 150), (170, 104, 70), (60, 140, 140))):
        K.dots_on(cv, 34, col, 200 + i, tops)                    # coral tips catching the light
    for i in range(10):                                         # anemone clumps on the hills
        x = rnd.uniform(0, W)
        g = K.ground_y(hs, x)
        col = rnd.choice(((130, 60, 100), (70, 120, 130), (140, 100, 60)))
        for k in range(5):
            cv.set(int(x + k - 2) % W, g - 1 - (k % 2), col)
    return cv


def layer_near():
    c = (40, 40, 44)
    cv = Canvas(W, H)
    hs = K.ridge(12, 26, [(3, 7), (6, 4), (11, 2)])
    K.hills(cv, hs, c)
    rnd = random.Random(13)
    for i, x in enumerate((95, 300)):
        coral_tree(cv, x, K.ground_y(hs, x) + 4, c, 90 + i, rnd.uniform(2.8, 3.6))
    for i in range(5):
        x = rnd.uniform(0, W)
        K.wrapx(K.brain, cv, x, K.ground_y(hs, x) + 6, rnd.uniform(16, 26), rnd.uniform(10, 15), c)
    for i in range(3):
        x = rnd.uniform(0, W)
        K.wrapx(K.fan, cv, x, K.ground_y(hs, x) + 2, rnd.uniform(26, 36), c, 120 + i)
    for i, x in enumerate((30, 150, 255, 340, 450)):
        K.wrapx(K.kelp, cv, x, K.ground_y(hs, x) + 2, rnd.randint(140, 220), c, 70 + i, 2.4)
    K.light(cv, c, (12, 34, 62), (5, 16, 32), (30, 66, 100), (4, 12, 26))
    K.dots_on(cv, 24, (90, 50, 80), 130, K.top_edge(cv))
    return cv


def build():
    far, far2, mid, near = layer_far(), layer_far2(), layer_mid(), layer_near()
    rays = Canvas(320, 180)                                      # legacy ray texture (unused in game)
    rnd = random.Random(7)
    a = np.zeros((180, 320), np.float32)
    for i in range(5):
        x0, w = rnd.uniform(0, 320), rnd.uniform(8, 22)
        xs = np.arange(320)
        for y in range(180):
            d = np.abs(((xs - (x0 + y * 0.35)) + 160) % 320 - 160)
            a[y] = np.maximum(a[y], np.where(d < w / 2, max(0.0, 1 - y / 150) * np.where(d < w / 4, 0.55, 0.3), 0))
    rays.px[:, :, :3] = (150, 220, 255)
    rays.px[:, :, 3] = (np.ceil(a * 3) / 3 * 34).astype(np.uint8)

    write_manifest("assets/bg/bg.json", [
        {"name": "bg_far", "category": "background", "file": "assets/bg/bg_far.png", "parallax": 0.08,
         "desc": "Beginner Reef far layer: hazy rolling hills, colossal tree corals, merfolk towers with faint lit windows, rock spires and table-coral mesas."},
        {"name": "bg_far2", "category": "background", "file": "assets/bg/bg_far2.png", "parallax": 0.18,
         "desc": "Beginner Reef second layer: hills carpeted in a coral forest (tree corals, sea fans, brain domes, table corals, kelp) around a ruined arch, faint glowing polyps."},
        {"name": "bg_mid", "category": "background", "file": "assets/bg/bg_mid.png", "parallax": 0.3,
         "desc": "Beginner Reef mid layer: big coral heads, sea fans, broken columns, tube clusters and kelp; pink, purple and orange coral tips and anemones catch the light."},
        {"name": "bg_near", "category": "background", "file": "assets/bg/bg_near.png", "parallax": 0.48,
         "desc": "Beginner Reef near layer: darkest; huge brain-coral heads, sea fans, kelp and branch corals framing the playfield."},
        {"name": "rays", "category": "background", "file": "assets/bg/rays.png", "parallax": 0.0,
         "desc": "Sunlight shafts texture (legacy; the game draws rays with a shader)."}])
    return {"bg_far": far, "bg_far2": far2, "bg_mid": mid, "bg_near": near, "rays": rays,
            "bg_stack": stack((28, 92, 140), (10, 40, 80), [far, far2, mid, near])}


def stack(top, bot, layers, offs=(-30, -6, 14, 40)):
    """Review picture: the layers over a water gradient, as they sit at spawn."""
    cv = Canvas(W, H)
    for y in range(H):
        cv.px[y, :, :3] = K.mix(top, bot, y / H)
    cv.px[:, :, 3] = 255
    for L, o in zip(layers, offs):
        cv.paste(L, 0, o)
    return cv
