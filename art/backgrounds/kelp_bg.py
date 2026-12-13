"""Parallax background for the Kelp Forest (each layer tiles horizontally, 480 wide).

  kelp_far  : a hazy wall of distant kelp in green-teal, sun-dappled crowns.
  kelp_mid  : thick kelp stands and boulders, darker olive-green.
  kelp_near : closest, darkest: huge kelp trunks and rock that frame the view.
Same layer layout as reef_bg (ridge offsets in world.gd BIOMES).
"""
import random

from pixelkit import Canvas
from pixelkit.catalog import write_manifest

from art.backgrounds.reef_bg import W, H, mounds, kelp_silhouette, rim, specks

EXPORT = {"kelp_far": "game/assets/bg/kelp_far.png", "kelp_mid": "game/assets/bg/kelp_mid.png",
          "kelp_near": "game/assets/bg/kelp_near.png"}
REVIEW = ["kelp_stack"]


def boulder(cv, x, ground, w, h, col):
    cv.ellipse(x, ground, w, h, col)


def build():
    rnd = random.Random(11)
    # far: dense hazy forest wall
    fc, fr = (24, 60, 48), (40, 84, 56)
    far = Canvas(W, H)
    mounds(far, fc, 64, [(1, 8), (3, 5), (6, 3)], 21)
    for i in range(26):
        x = (i * W / 26 + rnd.uniform(-6, 6)) % W
        kelp_silhouette(far, x, H - 60, rnd.randint(120, 200), fc, 300 + i, thick=1.0)
    rim(far, fr)
    specks(far, 70, (120, 170, 90), 22, H - 70)          # drifting motes / kelp bits catching light

    # mid: thick stands and boulders
    mc, mr = (16, 42, 32), (28, 62, 38)
    mid = Canvas(W, H)
    mounds(mid, mc, 46, [(2, 7), (4, 4), (9, 2)], 23)
    for i in range(7):
        boulder(mid, rnd.uniform(0, W), H - 44, rnd.uniform(10, 22), rnd.uniform(6, 12), mc)
    for i in range(16):
        x = (i * W / 16 + rnd.uniform(-10, 10)) % W
        kelp_silhouette(mid, x, H - 44, rnd.randint(130, 210), mc, 400 + i, thick=1.7)
    rim(mid, mr)

    # near: darkest framing trunks
    nc = (8, 24, 18)
    near = Canvas(W, H)
    mounds(near, nc, 24, [(3, 7), (6, 4), (11, 2)], 25)
    for i in range(8):
        boulder(near, rnd.uniform(0, W), H - 22, rnd.uniform(14, 30), rnd.uniform(8, 14), nc)
    for i in range(9):
        x = (i * W / 9 + rnd.uniform(-12, 12)) % W
        kelp_silhouette(near, x, H - 22, rnd.randint(170, 236), nc, 500 + i, thick=2.6)

    write_manifest("assets/bg/kelp_bg.json", [
        {"name": "kelp_far", "category": "background", "file": "assets/bg/kelp_far.png", "parallax": 0.1,
         "desc": "Kelp Forest far layer: hazy green wall of distant kelp with drifting motes."},
        {"name": "kelp_mid", "category": "background", "file": "assets/bg/kelp_mid.png", "parallax": 0.25,
         "desc": "Kelp Forest mid layer: thick olive kelp stands and boulders."},
        {"name": "kelp_near", "category": "background", "file": "assets/bg/kelp_near.png", "parallax": 0.45,
         "desc": "Kelp Forest near layer: darkest kelp trunks and rocks framing the view."}])
    stack = Canvas(W, H)
    stack.px[:, :, :3] = (40, 88, 70)
    stack.px[:, :, 3] = 255
    stack.paste(far, 0, -20)
    stack.paste(mid, 0, 10)
    stack.paste(near, 0, 40)
    return {"kelp_far": far, "kelp_mid": mid, "kelp_near": near, "kelp_stack": stack}
