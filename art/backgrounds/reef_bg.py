"""Parallax background for the Sunken Gardens (each layer tiles horizontally, 480 wide).

  bg_far  : colossal silhouettes: giant coral trees, ruined merfolk towers with faint lit
            windows, rock spires, drifting bioluminescent specks. Nearly water-coloured.
  bg_mid  : big coral, broken columns & arches, kelp stands. Darker.
  bg_near : closest layer, darkest: huge kelp stalks and coral heads framing the view.
  rays    : sunlight shafts (additive in-game).
"""
import math
import random

import numpy as np

from pixelkit import Canvas
from pixelkit.catalog import write_manifest
from pixelkit.decor import branch_coral, tree_coral
from pixelkit.rig import capsule

W, H = 480, 240
EXPORT = {"bg_far": "game/assets/bg/bg_far.png", "bg_mid": "game/assets/bg/bg_mid.png",
          "bg_near": "game/assets/bg/bg_near.png", "rays": "game/assets/bg/rays.png"}
REVIEW = ["bg_stack"]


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


def tower(cv, x, ground, w, h, col, win):
    """Ruined merfolk tower: tapered body, domed cap (sometimes broken), lit windows."""
    for y in range(ground - h, ground):
        t = (ground - y) / h
        half = w / 2 * (1 - 0.25 * t)
        cv.rect(int(x - half), y, int(x + half), y, col)
    dome_r = w / 2 * 0.8
    cv.ellipse(x, ground - h, dome_r, dome_r * 0.9, col)
    cv.rect(int(x), int(ground - h - dome_r * 1.6), int(x), int(ground - h - dome_r * 0.8), col)   # spire
    for j in range(3, h - 4, 9):
        for i in (-1, 1):
            wx = int(x + i * w * 0.18)
            cv.rect(wx, ground - j - 3, wx, ground - j - 1, win)


def column(cv, x, ground, w, h, col, broken):
    cv.rect(x, ground - h, x + w - 1, ground, col)
    cv.rect(x - 1, ground - h - 2, x + w, ground - h - 1, col)         # capital
    cv.rect(x - 1, ground - 2, x + w, ground, col)                      # base
    if broken:
        for i in range(w + 2):
            cv.set(x - 1 + i, ground - h - 2, None)
            if i % 2:
                cv.set(x - 1 + i, ground - h - 1, None)


def arch(cv, cx, ground, r_out, r_in, col, broken=True):
    cy = ground - int(r_out * 0.9)
    for y in range(cy - r_out, cy + 1):
        for x in range(cx - r_out, cx + r_out + 1):
            d = math.hypot(x - cx, y - cy)
            if r_in <= d <= r_out and not (broken and x > cx + r_in * 0.3 and y < cy - r_in * 0.6):
                cv.set(x, y, col)
    cv.rect(cx - r_out, cy, cx - r_in, ground, col)                      # legs
    cv.rect(cx + r_in, cy, cx + r_out, ground, col)


def spire(cv, x, ground, w, h, col, seed):
    rnd = random.Random(seed)
    for y in range(ground - h, ground + 1):
        t = (ground - y) / h
        half = max(0.5, w / 2 * (1 - t) ** 0.8 + rnd.uniform(-0.6, 0.6))
        cv.rect(int(x - half), y, int(x + half), y, col)


def kelp_silhouette(cv, x, ground, h, col, seed, thick=1.0):
    rnd = random.Random(seed)
    ph = rnd.uniform(0, 6)
    prev = (x, ground)
    for i, t in enumerate(range(1, h, 2)):
        p = (x + math.sin(t * 0.05 + ph) * 6 * t / h, ground - t)
        capsule(cv, prev, p, 0.7 * thick, col)
        if i % 4 == 0 and t > 6:
            side = 1 if (i // 4) % 2 else -1
            capsule(cv, p, (p[0] + side * 4 * thick, p[1] - 2 * thick), 0.8 * thick, col)
        if i % 7 == 3:
            cv.ellipse(p[0], p[1], 1.2 * thick, 1.2 * thick, col)             # float bladder
        prev = p


def rim(cv, col):
    a = cv.opaque.copy()
    for y in range(1, cv.h):
        for x in range(W):
            if a[y, x] and not a[y - 1, x] and cv.emit[y, x] == 0:
                cv.set(x, y, col)


def specks(cv, n, col, seed, ymax):
    rnd = random.Random(seed)
    for _ in range(n):
        x, y = rnd.randrange(W), rnd.randrange(4, ymax)
        if not cv.get(x, y)[3]:
            cv.set(x, y, col)


def build():
    # ---------------- far: colossal, almost water-coloured
    fc, fr = (14, 44, 76), (22, 60, 96)
    far = Canvas(W, H)
    mounds(far, fc, 70, [(1, 14), (2, 9), (5, 4)], 1)
    rnd = random.Random(2)
    for i, x in enumerate((40, 170, 300, 420)):
        t = flat(tree_coral([fc] * 5, 20 + i, rnd.uniform(4.0, 5.2)), fc).trim()
        far.paste(t, x - t.w // 2, H - 66 - t.h + 6)
    for x, h in ((110, 120), (360, 96)):
        tower(far, x, H - 62, 20, h, fc, (40, 110, 140))
    for i, x in enumerate((250, 460)):
        spire(far, x, H - 60, 26, 110 + i * 20, fc, i)
    rim(far, fr)
    specks(far, 60, (60, 150, 180), 3, H - 80)

    # ---------------- mid: big coral, ruins, kelp stands
    mc, mr = (9, 30, 56), (16, 46, 78)
    mid = Canvas(W, H)
    mounds(mid, mc, 52, [(2, 10), (3, 6), (7, 3)], 4)
    for i, x in enumerate((60, 200, 330)):
        t = flat(tree_coral([mc] * 5, 40 + i, rnd.uniform(2.6, 3.4)), mc).trim()
        mid.paste(t, x - t.w // 2, H - 48 - t.h + 6)
    arch(mid, 270, H - 44, 30, 20, mc)
    for x, h, br in ((120, 60, True), (136, 44, True), (420, 70, False), (440, 38, True)):
        column(mid, x, H - 46, 6, h, mc, br)
    for i, x in enumerate((20, 160, 380, 465)):
        kelp_silhouette(mid, x, H - 44, rnd.randint(90, 150), mc, 50 + i, thick=1.6)
    for i in range(10):
        s = flat(branch_coral([mc] * 5, 60 + i, rnd.uniform(1.0, 1.6)), mc).trim()
        mid.paste(s, rnd.randrange(0, W - s.w), H - 46 - s.h + 4)
    rim(mid, mr)
    # faint coloured accents so the mid layer isn't monochrome
    for i in range(7):
        c = rnd.choice([(70, 36, 78), (78, 40, 60), (28, 70, 78)])
        s = flat(branch_coral([c] * 5, 80 + i, 0.9), c).trim()
        mid.paste(s, rnd.randrange(0, W - s.w), H - 44 - s.h + 3)

    # ---------------- near: darkest framing layer
    nc = (7, 21, 40)
    near = Canvas(W, H)
    mounds(near, nc, 26, [(3, 8), (5, 5), (9, 2)], 6)
    for i, x in enumerate((30, 140, 250, 330, 440)):
        kelp_silhouette(near, x, H - 22, rnd.randint(140, 220), nc, 70 + i, thick=2.4)
    for i, x in enumerate((95, 200, 290, 400)):
        t = flat(tree_coral([nc] * 5, 90 + i, rnd.uniform(2.6, 3.4)), nc).trim()
        near.paste(t, x - t.w // 2, H - 24 - t.h + 6)

    # ---------------- rays
    rays = Canvas(320, 180)
    rnd = random.Random(7)
    a = np.zeros((180, 320), np.float32)
    for i in range(5):
        x0, w = rnd.uniform(0, 320), rnd.uniform(8, 22)
        for y in range(180):
            fade = max(0.0, 1 - y / 150)
            for x in range(320):
                d = abs(((x - (x0 + y * 0.35)) + 160) % 320 - 160)
                if d < w / 2:
                    a[y, x] = max(a[y, x], fade * (0.55 if d < w / 4 else 0.3))
    rays.px[:, :, :3] = (150, 220, 255)
    rays.px[:, :, 3] = (np.ceil(a * 3) / 3 * 34).astype(np.uint8)

    write_manifest("assets/bg/bg.json", [
        {"name": "bg_far", "category": "background", "file": "assets/bg/bg_far.png", "parallax": 0.1,
         "desc": "Far layer: colossal tree corals, ruined merfolk towers with faint lit windows, rock spires, bioluminescent specks."},
        {"name": "bg_mid", "category": "background", "file": "assets/bg/bg_mid.png", "parallax": 0.25,
         "desc": "Mid layer: large coral trees, a broken stone arch, fallen columns, kelp stands, muted colour accents."},
        {"name": "bg_near", "category": "background", "file": "assets/bg/bg_near.png", "parallax": 0.45,
         "desc": "Near layer: darkest; giant kelp stalks and coral heads that frame the playfield."},
        {"name": "rays", "category": "background", "file": "assets/bg/rays.png", "parallax": 0.0,
         "desc": "Sunlight shafts, additive, sway slowly, fade out with depth."}])

    stack = Canvas(W, H)
    stack.px[:, :, :3] = (20, 62, 100)
    stack.px[:, :, 3] = 255
    stack.paste(far, 0, -20)
    stack.paste(mid, 0, 10)
    stack.paste(near, 0, 40)
    return {"bg_far": far, "bg_mid": mid, "bg_near": near, "rays": rays, "bg_stack": stack}
