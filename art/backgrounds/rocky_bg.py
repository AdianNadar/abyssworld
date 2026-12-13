"""Parallax background for the Rocky Reef (each layer tiles horizontally, 480 wide).

  rocky_far  : hazy blue-teal ranks of enormous stone pillars and pinnacles.
  rocky_mid  : nearer pillars with eroded / broken tops, stacked boulders, warm rust rim light.
  rocky_near : darkest: huge rounded boulders and pillar bases framing the view.
Same layer layout as reef_bg (ridge offsets in world.gd BIOMES).
"""
import math
import random

from pixelkit import Canvas
from pixelkit.catalog import write_manifest

from art.backgrounds.reef_bg import W, H, mounds, rim, specks

EXPORT = {"rocky_far": "game/assets/bg/rocky_far.png", "rocky_mid": "game/assets/bg/rocky_mid.png",
          "rocky_near": "game/assets/bg/rocky_near.png"}
REVIEW = ["rocky_stack"]


def pillar(cv, x, ground, w, h, col, seed, rough=1.0, broken=False, cap=False):
    """Tall stone pillar: slight taper, wobbly eroded sides, optional broken top / cap stone."""
    rnd = random.Random(seed)
    lean = rnd.uniform(-6, 6)
    wob = [rnd.uniform(-1, 1) * rough for _ in range(h // 3 + 2)]
    for y in range(ground - h, ground + 1):
        t = (ground - y) / h
        k = (ground - y) // 3
        half = w / 2 * (1.0 - 0.22 * t) * (1 + 0.6 * (1 - t) ** 6) + wob[k] * 0.9   # flared base
        cx = x + math.sin(t * 2.0 + seed) * rough * 2.5 + t * lean
        cv.rect(int(cx - half), y, int(cx + half), y, col)
    top = ground - h
    if broken:                                     # jagged, eroded top
        for i in range(int(w) + 2):
            d = rnd.randint(0, 4)
            for yy in range(top, top + d):
                cv.set(int(x - w / 2) + i, yy, None)
    if cap:                                        # wider capstone (hoodoo)
        cv.ellipse(x, top, w * 0.85, 3 + w * 0.15, col)


def boulder(cv, x, ground, w, h, col):
    cv.ellipse(x, ground, w, h, col)


def build():
    rnd = random.Random(31)
    # far: hazy pinnacle forest
    fc, fr = (86, 72, 66), (122, 98, 80)
    far = Canvas(W, H)
    mounds(far, fc, 58, [(1, 7), (3, 4), (7, 2)], 41)
    for i in range(13):
        x = (i * W / 13 + rnd.uniform(-8, 8)) % W
        pillar(far, x, H - 54, rnd.uniform(7, 22), rnd.randint(60, 175), fc, 600 + i, rough=0.8,
               broken=rnd.random() < 0.5, cap=rnd.random() < 0.2)
    rim(far, fr)
    specks(far, 60, (190, 180, 160), 42, H - 70)

    # mid: nearer pillars + stacked boulders, warm rim
    mc, mr = (78, 52, 38), (156, 100, 62)
    mid = Canvas(W, H)
    mounds(mid, mc, 42, [(2, 6), (5, 3), (9, 2)], 43)
    for i in range(7):
        x = (i * W / 7 + rnd.uniform(-18, 18)) % W
        pillar(mid, x, H - 40, rnd.uniform(14, 34), rnd.randint(60, 185), mc, 700 + i, rough=1.4,
               broken=rnd.random() < 0.6, cap=rnd.random() < 0.3)
    for i in range(8):
        bx, by = rnd.uniform(0, W), H - 40
        r = rnd.uniform(8, 16)
        boulder(mid, bx, by, r, r * 0.7, mc)
        if rnd.random() < 0.5:                     # stacked rock on top
            boulder(mid, bx + rnd.uniform(-3, 3), by - r * 0.9, r * 0.6, r * 0.45, mc)
    rim(mid, mr)

    # near: darkest boulders and pillar bases
    nc = (42, 26, 18)
    near = Canvas(W, H)
    mounds(near, nc, 22, [(3, 6), (6, 4), (11, 2)], 45)
    for i in range(7):
        r = rnd.uniform(14, 30)
        boulder(near, rnd.uniform(0, W), H - 20, r, r * 0.6, nc)
    for i in range(4):
        pillar(near, rnd.uniform(0, W), H - 18, rnd.uniform(18, 30), rnd.randint(150, 230), nc, 800 + i, rough=2.0,
               broken=True)

    write_manifest("assets/bg/rocky_bg.json", [
        {"name": "rocky_far", "category": "background", "file": "assets/bg/rocky_far.png", "parallax": 0.1,
         "desc": "Rocky Reef far layer: hazy blue-teal ranks of colossal stone pillars."},
        {"name": "rocky_mid", "category": "background", "file": "assets/bg/rocky_mid.png", "parallax": 0.25,
         "desc": "Rocky Reef mid layer: eroded pillars and stacked boulders with warm rust rim light."},
        {"name": "rocky_near", "category": "background", "file": "assets/bg/rocky_near.png", "parallax": 0.45,
         "desc": "Rocky Reef near layer: darkest boulders and pillar bases framing the view."}])
    stack = Canvas(W, H)
    stack.px[:, :, :3] = (40, 86, 108)
    stack.px[:, :, 3] = 255
    stack.paste(far, 0, -20)
    stack.paste(mid, 0, 10)
    stack.paste(near, 0, 40)
    return {"rocky_far": far, "rocky_mid": mid, "rocky_near": near, "rocky_stack": stack}
