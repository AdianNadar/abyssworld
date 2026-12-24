"""Parallax background for the Kelp Forest: 4 lit layers (480 wide, tile horizontally).

  kelp_far  : hazy rolling hills under a distant forest canopy of varied heights with clearings;
              sun-dappled crowns.
  kelp_far2 : rocky hills and outcrops; giant kelp in clumps, bull kelp, sea palms on the rocks.
  kelp_mid  : the richest layer: giant kelp, bull kelp with floats and streamers, feather boa kelp,
              sea palms, eelgrass meadows, boulders with anemones and urchins, a stone arch;
              kelp lit golden-olive where the sun reaches.
  kelp_near : darkest framing: holdfast rocks, a few thick trunks, broad weed fronds, eelgrass.
Drawn flat, then lit by bg_kit.light.
"""
import random

from pixelkit import Canvas
from pixelkit.catalog import write_manifest

from art.backgrounds import bg_kit as K
from art.backgrounds.reef_bg import stack

W, H = K.W, K.H
EXPORT = {"kelp_far": "game/assets/bg/kelp_far.png", "kelp_far2": "game/assets/bg/kelp_far2.png",
          "kelp_mid": "game/assets/bg/kelp_mid.png", "kelp_near": "game/assets/bg/kelp_near.png"}
REVIEW = ["kelp_stack"]


def clumps(rnd, n, spread):
    """Clump centres with gaps (clearings) between them."""
    xs, x = [], rnd.uniform(0, W)
    for i in range(n):
        xs.append(x % W)
        x += W / n * rnd.uniform(0.6, 1.4)
    return [(cx, spread) for cx in xs]


def layer_far():
    c = (50, 50, 51)
    cv = Canvas(W, H)
    hs = K.ridge(21, 70, [(1, 11), (2, 7), (5, 3)])
    K.hills(cv, hs, c)
    rnd = random.Random(22)
    for cx, sp in clumps(rnd, 7, 26):
        for k in range(rnd.randint(3, 6)):
            x = cx + rnd.uniform(-sp, sp)
            K.wrapx(K.kelp, cv, x, K.ground_y(hs, x) + 2, rnd.randint(110, 190), c, 300 + int(x), 1.5, 5.0, 4.0)
        for k in range(rnd.randint(3, 5)):                      # the canopy spreading at the top
            x = cx + rnd.uniform(-sp * 1.4, sp * 1.4)
            K.wrapx(K.boulder, cv, x, rnd.uniform(2, 22), rnd.uniform(8, 20), rnd.uniform(2.5, 5), c)
    for i in range(3):
        x = rnd.uniform(0, W)
        K.wrapx(K.mesa, cv, x, K.ground_y(hs, x) + 4, rnd.uniform(24, 40), rnd.uniform(16, 30), c, 30 + i)
    K.light(cv, c, (62, 112, 76), (40, 84, 58), (96, 146, 90), (34, 74, 52))
    tops = K.top_edge(cv)
    K.dots_on(cv, 90, (120, 170, 96), 23, lambda x, y: y < 110 and tops(x, y))    # sun on the crowns
    K.specks(cv, 60, (130, 180, 100), 24, H - 90)
    return cv


def layer_far2():
    c = (50, 50, 52)
    cv = Canvas(W, H)
    hs = K.ridge(31, 58, [(2, 9), (3, 6), (8, 2)])
    K.hills(cv, hs, c)
    rnd = random.Random(32)
    for i in range(7):                                          # outcrops
        x = rnd.uniform(0, W)
        K.wrapx(K.boulder, cv, x, K.ground_y(hs, x) + 3, rnd.uniform(8, 18), rnd.uniform(6, 12), c)
    for cx, sp in clumps(rnd, 5, 18):
        for k in range(rnd.randint(2, 5)):
            x = cx + rnd.uniform(-sp, sp)
            K.wrapx(K.kelp, cv, x, K.ground_y(hs, x) + 2, rnd.randint(120, 190), c, 400 + int(x), 1.6, 6.0, 4.5)
    for i in range(4):
        x = rnd.uniform(0, W)
        K.wrapx(K.bull_kelp, cv, x, K.ground_y(hs, x) + 2, rnd.randint(70, 130), c, 450 + i, 1.0)
    for i in range(5):
        x = rnd.uniform(0, W)
        K.wrapx(K.sea_palm, cv, x, K.ground_y(hs, x) + 1, rnd.randint(10, 18), c, 470 + i, 1.0)
    K.light(cv, c, (46, 92, 62), (28, 64, 46), (88, 132, 76), (24, 56, 40))
    tops = K.top_edge(cv)
    K.dots_on(cv, 50, (110, 150, 80), 33, lambda x, y: y < 130 and tops(x, y))
    return cv


def layer_mid():
    c, ck = (50, 50, 53), (51, 50, 53)                          # rock / kelp (kelp lit golden-olive)
    cv = Canvas(W, H)
    hs = K.ridge(41, 46, [(2, 7), (4, 4), (9, 2)])
    K.hills(cv, hs, c)
    rnd = random.Random(42)
    K.wrapx(K.rock_arch, cv, 330, K.ground_y(hs, 330) + 2, 46, 36, c, 7)
    for i in range(6):
        x = rnd.uniform(0, W)
        r = rnd.uniform(9, 18)
        K.wrapx(K.boulder, cv, x, K.ground_y(hs, x) + 3, r, r * 0.7, c)
        if rnd.random() < 0.5:
            K.wrapx(K.boulder, cv, x + rnd.uniform(-3, 3), K.ground_y(hs, x) + 3 - r * 0.8, r * 0.55, r * 0.4, c)
    for cx, sp in clumps(rnd, 4, 14):                           # giant kelp, in clumps
        for k in range(rnd.randint(2, 3)):
            x = cx + rnd.uniform(-sp, sp)
            K.wrapx(K.kelp, cv, x, K.ground_y(hs, x) + 2, rnd.randint(120, 200), ck, 500 + int(x), 1.7, 7.0, 4.5)
    for i in range(4):
        x = rnd.uniform(0, W)
        K.wrapx(K.bull_kelp, cv, x, K.ground_y(hs, x) + 2, rnd.randint(90, 150), ck, 540 + i, 1.3)
    for i in range(4):
        x = rnd.uniform(0, W)
        K.wrapx(K.feather_kelp, cv, x, K.ground_y(hs, x) + 2, rnd.randint(50, 100), ck, 560 + i, 1.2)
    for i in range(5):
        x = rnd.uniform(0, W)
        K.wrapx(K.sea_palm, cv, x, K.ground_y(hs, x) + 1, rnd.randint(14, 24), ck, 580 + i, 1.3)
    for i in range(5):                                          # eelgrass meadows
        x0 = rnd.uniform(0, W)
        K.grass(cv, x0, x0 + rnd.uniform(20, 50), lambda x: K.ground_y(hs, x) + 1, ck, 600 + i, 8)
    K.light(cv, c, (34, 72, 50), (16, 42, 30), (72, 116, 66), (14, 36, 26))
    K.light(cv, ck, (52, 78, 36), (24, 46, 22), (130, 146, 70), (18, 36, 18))
    for i in range(12):                                         # anemones and urchins on the rocks
        x = rnd.uniform(0, W)
        g = K.ground_y(hs, x)
        col = rnd.choice(((170, 80, 90), (190, 110, 60), (110, 70, 140)))
        for k in range(4):
            cv.set(int(x + k - 2) % W, g - 1 - (k % 2), col)
    return cv


def layer_near():
    c, ck = (50, 50, 54), (51, 50, 54)
    cv = Canvas(W, H)
    hs = K.ridge(51, 24, [(3, 7), (6, 4), (11, 2)])
    K.hills(cv, hs, c)
    rnd = random.Random(52)
    for i in range(6):
        x = rnd.uniform(0, W)
        r = rnd.uniform(14, 30)
        K.wrapx(K.boulder, cv, x, K.ground_y(hs, x) + 4, r, r * 0.6, c)
    for i, x in enumerate((40, 70, 230, 380)):                  # a few thick trunks, not a fence
        K.wrapx(K.kelp, cv, x + rnd.uniform(-8, 8), K.ground_y(hs, x) + 2, rnd.randint(170, 236), ck, 700 + i, 2.6, 8.0, 5.0)
    for i in range(3):
        x = rnd.uniform(0, W)
        K.wrapx(K.feather_kelp, cv, x, K.ground_y(hs, x) + 2, rnd.randint(70, 120), ck, 720 + i, 1.8)
    for i in range(6):
        x0 = rnd.uniform(0, W)
        K.grass(cv, x0, x0 + rnd.uniform(24, 60), lambda x: K.ground_y(hs, x) + 1, ck, 740 + i, 12)
    K.light(cv, c, (16, 38, 28), (7, 20, 14), (36, 70, 44), (5, 16, 11))
    K.light(cv, ck, (20, 38, 20), (8, 20, 10), (60, 80, 40), (6, 14, 8))
    return cv


def build():
    far, far2, mid, near = layer_far(), layer_far2(), layer_mid(), layer_near()
    write_manifest("assets/bg/kelp_bg.json", [
        {"name": "kelp_far", "category": "background", "file": "assets/bg/kelp_far.png", "parallax": 0.08,
         "desc": "Kelp Forest far layer: hazy rolling hills and mesas under a distant canopy of kelp in clumps and clearings, sun on the crowns."},
        {"name": "kelp_far2", "category": "background", "file": "assets/bg/kelp_far2.png", "parallax": 0.18,
         "desc": "Kelp Forest second layer: rocky hills and outcrops, giant kelp clumps, bull kelp and sea palms."},
        {"name": "kelp_mid", "category": "background", "file": "assets/bg/kelp_mid.png", "parallax": 0.3,
         "desc": "Kelp Forest mid layer: giant kelp, bull kelp with floats and streamers, feather boa kelp, sea palms, eelgrass meadows, boulders with anemones and urchins, a stone arch; kelp lit golden-olive."},
        {"name": "kelp_near", "category": "background", "file": "assets/bg/kelp_near.png", "parallax": 0.48,
         "desc": "Kelp Forest near layer: darkest; holdfast rocks, a few thick kelp trunks, feather boa kelp and eelgrass."}])
    return {"kelp_far": far, "kelp_far2": far2, "kelp_mid": mid, "kelp_near": near,
            "kelp_stack": stack((82, 133, 77), (33, 71, 43), [far, far2, mid, near])}
