"""Far hill layers for the biomes whose own art stays (The Wrecks, Arctic Waters): the farthest
biome layer, behind their existing far / mid / near paintings.

  wreck_hills  : murky rolling dunes with half-buried hull humps and mast stumps.
  arctic_hills : snow-capped seabed mounds with ice boulders, pale rim light.
"""
import math
import random

from pixelkit import Canvas
from pixelkit.catalog import write_manifest

from art.backgrounds import bg_kit as K
from art.backgrounds.reef_bg import stack

W, H = K.W, K.H
EXPORT = {"wreck_hills": "game/assets/bg/wreck_hills.png", "arctic_hills": "game/assets/bg/arctic_hills.png"}
REVIEW = ["hills_stack"]


def wreck_hills():
    c = (70, 70, 71)
    cv = Canvas(W, H)
    hs = K.ridge(101, 80, [(1, 14), (2, 9), (5, 3)])
    K.hills(cv, hs, c)
    rnd = random.Random(102)
    for i in range(5):                                          # hull humps poking from the dunes
        x = rnd.uniform(0, W)
        g = K.ground_y(hs, x)
        L = rnd.uniform(40, 80)
        for xx in range(int(x - L / 2), int(x + L / 2)):
            t = (xx - (x - L / 2)) / L
            hh = L * 0.2 * max(0.0, math.sin(t * math.pi)) ** 0.7
            cv.rect(xx % W, int(g - hh), xx % W, g + 2, c)
        if rnd.random() < 0.7:                                  # a mast stump
            mx = x + rnd.uniform(-L * 0.2, L * 0.2)
            mh = rnd.uniform(16, 40)
            lean = rnd.uniform(-0.3, 0.3)
            for k in range(int(mh)):
                cv.rect(int(mx + lean * k) % W, int(g - L * 0.15 - k), int(mx + lean * k + 1) % W, int(g - L * 0.15 - k), c)
    K.light(cv, c, (48, 62, 70), (34, 44, 52), (70, 86, 94), (30, 38, 46))
    K.specks(cv, 30, (90, 110, 116), 103, H - 100)
    return cv


def arctic_hills():
    c = (70, 70, 72)
    cv = Canvas(W, H)
    hs = K.ridge(111, 76, [(1, 12), (3, 7), (7, 3)])
    K.hills(cv, hs, c)
    rnd = random.Random(112)
    for i in range(10):
        x = rnd.uniform(0, W)
        r = rnd.uniform(5, 14)
        K.wrapx(K.boulder, cv, x, K.ground_y(hs, x) + 2, r, r * 0.7, c)
    K.light(cv, c, (62, 98, 134), (44, 74, 108), (96, 130, 164), (38, 64, 96))
    tops = K.top_edge(cv)
    K.dots_on(cv, 120, (118, 150, 180), 113, tops)              # snow on the crests
    return cv


def build():
    wh, ah = wreck_hills(), arctic_hills()
    write_manifest("assets/bg/hills_bg.json", [
        {"name": "wreck_hills", "category": "background", "file": "assets/bg/wreck_hills.png", "parallax": 0.05,
         "desc": "The Wrecks farthest layer: murky rolling dunes with half-buried hull humps and mast stumps."},
        {"name": "arctic_hills", "category": "background", "file": "assets/bg/arctic_hills.png", "parallax": 0.05,
         "desc": "Arctic Waters farthest layer: snow-capped seabed mounds and ice boulders under a pale rim light."}])
    return {"wreck_hills": wh, "arctic_hills": ah, "hills_stack": stack((43, 61, 74), (20, 30, 38), [wh])}
