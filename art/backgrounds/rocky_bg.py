"""Parallax background for the Rocky Reef: 4 lit layers (480 wide, tile horizontally).

  rocky_far  : hazy blue-grey hills, flat-topped buttes and distant pinnacles with faint strata.
  rocky_far2 : hoodoos with cap stones, natural stone arches and mesas, grey-mauve, layered strata.
  rocky_mid  : eroded pillars (broken tops, cracks, strata), ledges with weed tufts, stacked
               boulders; warm rust rim light, orange sponges and red urchins.
  rocky_near : darkest: huge rounded boulders, pillar bases and a broken arch framing the view.
Drawn flat, then lit by bg_kit.light; strata and cracks are cut in afterwards.
"""
import random

from pixelkit import Canvas
from pixelkit.catalog import write_manifest

from art.backgrounds import bg_kit as K
from art.backgrounds.reef_bg import stack

W, H = K.W, K.H
EXPORT = {"rocky_far": "game/assets/bg/rocky_far.png", "rocky_far2": "game/assets/bg/rocky_far2.png",
          "rocky_mid": "game/assets/bg/rocky_mid.png", "rocky_near": "game/assets/bg/rocky_near.png"}
REVIEW = ["rocky_stack"]


def darker_lines(cv, k, seed, gap, ymin=0):
    """Strata: darken rock pixels along wavy horizontal lines (keeps the lit colours underneath)."""
    import math
    rnd = random.Random(seed)
    ph = [rnd.uniform(0, 6) for _ in range(2)]
    for y in range(ymin, H):
        for x in range(W):
            r, g, b, a = cv.get(x, y)
            if not a:
                continue
            w = y + 1.8 * math.sin(x * 0.045 + ph[0]) + 0.9 * math.sin(x * 0.12 + ph[1])
            if int(w) % gap == 0 and (x * 7 + y) % 6:
                cv.set(x, y, (int(r * k), int(g * k), int(b * k)))


def cracks(cv, n, seed, k=0.6):
    rnd = random.Random(seed)
    made = 0
    while made < n:
        x, y = rnd.randrange(W), rnd.randrange(20, H - 30)
        if not cv.get(x, y)[3]:
            continue
        made += 1
        for s in range(rnd.randint(6, 16)):
            p = cv.get(x % W, y)
            if not p[3]:
                break
            cv.set(x % W, y, (int(p[0] * k), int(p[1] * k), int(p[2] * k)))
            x += rnd.choice((-1, 0, 0, 1))
            y += 1


def layer_far():
    c = (60, 60, 61)
    cv = Canvas(W, H)
    hs = K.ridge(61, 72, [(1, 12), (2, 8), (6, 3)])
    K.hills(cv, hs, c)
    rnd = random.Random(62)
    for i in range(4):
        x = (i * W / 4 + rnd.uniform(-30, 30)) % W
        K.wrapx(K.mesa, cv, x, K.ground_y(hs, x) + 6, rnd.uniform(40, 70), rnd.uniform(30, 60), c, 60 + i)
    for i in range(9):
        x = rnd.uniform(0, W)
        K.wrapx(K.pillar, cv, x, K.ground_y(hs, x) + 6, rnd.uniform(6, 16), rnd.randint(50, 150), c, 600 + i, 0.6,
                rnd.random() < 0.5, rnd.random() < 0.2)
    K.light(cv, c, (76, 104, 116), (56, 76, 88), (110, 136, 144), (50, 68, 80))
    darker_lines(cv, 0.9, 63, 7)
    K.specks(cv, 50, (150, 176, 180), 64, H - 90)
    return cv


def layer_far2():
    c = (60, 60, 62)
    cv = Canvas(W, H)
    hs = K.ridge(71, 60, [(2, 9), (3, 6), (7, 2)])
    K.hills(cv, hs, c)
    rnd = random.Random(72)
    K.wrapx(K.rock_arch, cv, 120, K.ground_y(hs, 120) + 3, 60, 70, c, 3)
    K.wrapx(K.rock_arch, cv, 390, K.ground_y(hs, 390) + 3, 40, 46, c, 4)
    for i in range(3):
        x = rnd.uniform(0, W)
        K.wrapx(K.mesa, cv, x, K.ground_y(hs, x) + 4, rnd.uniform(30, 50), rnd.uniform(24, 44), c, 70 + i)
    for i in range(8):                                          # hoodoos
        x = rnd.uniform(0, W)
        K.wrapx(K.pillar, cv, x, K.ground_y(hs, x) + 4, rnd.uniform(8, 16), rnd.randint(40, 110), c, 700 + i, 1.0,
                False, True)
    K.light(cv, c, (92, 90, 100), (64, 60, 70), (138, 128, 132), (54, 50, 60))
    darker_lines(cv, 0.86, 73, 6)
    return cv


def layer_mid():
    c = (60, 60, 63)
    cv = Canvas(W, H)
    hs = K.ridge(81, 44, [(2, 6), (5, 3), (9, 2)])
    K.hills(cv, hs, c)
    rnd = random.Random(82)
    for i in range(7):
        x = (i * W / 7 + rnd.uniform(-18, 18)) % W
        w = rnd.uniform(14, 32)
        h = rnd.randint(60, 180)
        K.wrapx(K.pillar, cv, x, K.ground_y(hs, x) + 3, w, h, c, 800 + i, 1.4, rnd.random() < 0.6, rnd.random() < 0.3)
        for k in range(rnd.randint(1, 2)):                      # ledges sticking out
            ly = K.ground_y(hs, x) - rnd.uniform(0.3, 0.8) * h
            side = rnd.choice((-1, 1))
            K.wrapx(K.boulder, cv, x + side * w * 0.55, ly, w * 0.35, 2.5, c)
    for i in range(9):
        x = rnd.uniform(0, W)
        r = rnd.uniform(8, 16)
        K.wrapx(K.boulder, cv, x, K.ground_y(hs, x) + 3, r, r * 0.7, c)
        if rnd.random() < 0.5:
            K.wrapx(K.boulder, cv, x + rnd.uniform(-3, 3), K.ground_y(hs, x) + 3 - r * 0.9, r * 0.6, r * 0.45, c)
    K.light(cv, c, (104, 78, 62), (64, 42, 32), (178, 122, 78), (48, 30, 24))
    darker_lines(cv, 0.82, 83, 5)
    cracks(cv, 40, 84)
    tops = K.top_edge(cv)
    K.dots_on(cv, 40, (70, 110, 60), 85, tops)                  # weed tufts on ledges and tops
    K.dots_on(cv, 20, (200, 110, 50), 86, tops)                 # orange sponges
    K.dots_on(cv, 14, (150, 40, 50), 87, tops, 2)               # red urchins
    K.on_tops(cv, 16, 880, tops, lambda x, y, r: K.urchin(cv, x, y, r.choice((2, 3)), (92, 30, 52), (62, 22, 40)))
    K.on_tops(cv, 8, 881, tops, lambda x, y, r: K.starfish(cv, x, y, 3, (210, 96, 60)))
    K.on_tops(cv, 6, 882, tops, lambda x, y, r: K.crab(cv, x, y, 2, (150, 70, 50), r), 30)
    K.on_tops(cv, 5, 883, tops, lambda x, y, r: K.grouper(cv, x, y, 4, (120, 62, 48), r), 40)
    K.on_tops(cv, 8, 884, tops, lambda x, y, r: K.anemone(cv, x, y, 4, (226, 140, 150), r), 25)
    return cv


def layer_near():
    c = (60, 60, 64)
    cv = Canvas(W, H)
    hs = K.ridge(91, 22, [(3, 6), (6, 4), (11, 2)])
    K.hills(cv, hs, c)
    rnd = random.Random(92)
    for i in range(7):
        r = rnd.uniform(14, 32)
        x = rnd.uniform(0, W)
        K.wrapx(K.boulder, cv, x, K.ground_y(hs, x) + 4, r, r * 0.6, c)
    for i in range(3):
        x = rnd.uniform(0, W)
        K.wrapx(K.pillar, cv, x, K.ground_y(hs, x) + 2, rnd.uniform(20, 32), rnd.randint(150, 230), c, 900 + i, 2.0, True)
    K.light(cv, c, (52, 36, 28), (26, 16, 12), (96, 64, 44), (18, 11, 8))
    darker_lines(cv, 0.8, 93, 6)
    cracks(cv, 20, 94)
    tops = K.top_edge(cv)                                       # silhouettes: urchins, crabs, resting fish
    K.on_tops(cv, 12, 980, tops, lambda x, y, r: K.urchin(cv, x, y, r.choice((3, 4)), (30, 14, 20), (22, 10, 14)), 14)
    K.on_tops(cv, 5, 981, tops, lambda x, y, r: K.crab(cv, x, y, 3, (34, 18, 14), r), 40)
    K.on_tops(cv, 4, 982, tops, lambda x, y, r: K.grouper(cv, x, y, 6, (30, 20, 16), r), 60)
    K.on_tops(cv, 6, 983, tops, lambda x, y, r: K.starfish(cv, x, y, 4, (90, 40, 28)), 30)
    K.on_tops(cv, 6, 984, tops, lambda x, y, r: K.anemone(cv, x, y, 6, (60, 30, 34), r), 30)
    return cv


def build():
    far, far2, mid, near = layer_far(), layer_far2(), layer_mid(), layer_near()
    write_manifest("assets/bg/rocky_bg.json", [
        {"name": "rocky_far", "category": "background", "file": "assets/bg/rocky_far.png", "parallax": 0.08,
         "desc": "Rocky Reef far layer: hazy blue-grey hills, flat-topped buttes and distant pinnacles with faint strata."},
        {"name": "rocky_far2", "category": "background", "file": "assets/bg/rocky_far2.png", "parallax": 0.18,
         "desc": "Rocky Reef second layer: hoodoos with cap stones, natural stone arches and mesas, layered strata."},
        {"name": "rocky_mid", "category": "background", "file": "assets/bg/rocky_mid.png", "parallax": 0.3,
         "desc": "Rocky Reef mid layer: eroded pillars with strata and cracks, ledges with weed tufts, stacked boulders; warm rust rim light, orange sponges and red urchins."},
        {"name": "rocky_near", "category": "background", "file": "assets/bg/rocky_near.png", "parallax": 0.48,
         "desc": "Rocky Reef near layer: darkest; huge boulders, pillar bases and a broken stone arch framing the view."}])
    return {"rocky_far": far, "rocky_far2": far2, "rocky_mid": mid, "rocky_near": near,
            "rocky_stack": stack((20, 102, 133), (8, 48, 82), [far, far2, mid, near])}
