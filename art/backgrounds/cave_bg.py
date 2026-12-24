"""Cave backdrops (one per biome + the Dark Caverns), 240x160, tiling both ways.

Drawn in two tones of white (red channel = tone: far formations grey, near ones white) and tinted in
game (cave_bg.gd + shaders/cave_bg.gdshader): they show through the natural cave walls in the open
middle of caverns, scrolling slower than the world, so big caves read as deep spaces.
  cave_reef   : rounded coral pillars and arches
  cave_kelp   : bubble domes, round holes, hanging roots
  cave_rocky  : jagged stalactites / stalagmites
  cave_arctic : long icicles and ice columns
  cave_wrecks : stalactites, a broken mast and ribs half buried
  cave_dark   : tall crystal spires
"""
import math
import random

from pixelkit import Canvas
from pixelkit.catalog import write_manifest

W, H = 240, 160
FAR, NEAR = (130, 130, 130), (255, 255, 255)
KINDS = ["reef", "kelp", "rocky", "arctic", "wrecks", "dark"]
EXPORT = {f"cave_{k}": f"game/assets/bg/cave_{k}.png" for k in KINDS}
REVIEW = ["cave_review"]


def put(cv, x, y, c):
    cv.set(x % W, y % H, c)


def spike(cv, x, base, length, w, c, down, lean=0.0, jag=0.0, rnd=None):
    for i in range(length):
        t = i / length
        half = w * (1 - t) ** 0.9
        cx = x + lean * i + (rnd.uniform(-jag, jag) if rnd and jag else 0)
        y = base + i if down else base - i
        for xx in range(int(cx - half), int(cx + half) + 1):
            put(cv, xx, y, c)


def column(cv, x, w, c, wob, rnd):
    for y in range(H):
        half = w + wob * math.sin(y * 0.09 + x) + (2 if abs(y - H // 2) > H * 0.4 else 0)
        for xx in range(int(x - half), int(x + half) + 1):
            put(cv, xx, y, c)


def blob(cv, x, y, rx, ry, c):
    for yy in range(-ry, ry + 1):
        for xx in range(-rx, rx + 1):
            if (xx / rx) ** 2 + (yy / ry) ** 2 <= 1:
                put(cv, x + xx, y + yy, c)


def ring(cv, x, y, r, t, c, upper=False):
    for yy in range(-r - t, (0 if upper else r + t) + 1):
        for xx in range(-r - t, r + t + 1):
            d = math.hypot(xx, yy)
            if r - t <= d <= r:
                put(cv, x + xx, y + yy, c)


def cave(kind):
    cv = Canvas(W, H)
    rnd = random.Random(KINDS.index(kind) * 7 + 3)
    for tone, n in ((FAR, 1.0), (NEAR, 0.6)):
        if kind == "reef":
            for i in range(int(3 * n) + 1):
                column(cv, rnd.randrange(W), rnd.randint(4, 9), tone, 2.5, rnd)
            for i in range(int(3 * n)):                          # arches standing on the floor
                ring(cv, rnd.randrange(W), H - 1, rnd.randint(16, 30), 5, tone, True)
            for i in range(int(8 * n)):
                blob(cv, rnd.randrange(W), rnd.choice([3, H - 3]), rnd.randint(8, 16), rnd.randint(6, 12), tone)
        elif kind == "kelp":
            for i in range(int(7 * n)):                          # bubble domes along the roof and floor
                blob(cv, rnd.randrange(W), rnd.choice([0, H - 1]), rnd.randint(10, 22), rnd.randint(8, 18), tone)
            for i in range(int(10 * n)):                       # hanging roots
                x = rnd.randrange(W)
                for y in range(rnd.randint(14, 40)):
                    put(cv, x + int(math.sin(y * 0.3 + x) * 2), y, tone)
        elif kind == "rocky":
            for i in range(int(12 * n)):
                spike(cv, rnd.randrange(W), 0, rnd.randint(18, 60), rnd.randint(3, 8), tone, True, rnd.uniform(-0.1, 0.1), 0.8, rnd)
                spike(cv, rnd.randrange(W), H - 1, rnd.randint(14, 44), rnd.randint(3, 9), tone, False, rnd.uniform(-0.1, 0.1), 0.8, rnd)
        elif kind == "arctic":
            for i in range(int(16 * n)):
                spike(cv, rnd.randrange(W), 0, rnd.randint(24, 80), rnd.randint(2, 5), tone, True)
            for i in range(int(2 * n) + 1):
                column(cv, rnd.randrange(W), rnd.randint(3, 6), tone, 1.0, rnd)
        elif kind == "wrecks":
            for i in range(int(9 * n)):
                spike(cv, rnd.randrange(W), 0, rnd.randint(16, 50), rnd.randint(3, 7), tone, True, 0, 0.6, rnd)
            if tone == FAR:
                x = rnd.randrange(W)                           # a broken mast, leaning
                for y in range(H // 3, H):
                    for k in range(3):
                        put(cv, int(x + (H - y) * 0.35) + k, y, tone)
                cx = rnd.randrange(W)                          # ribs of a buried hull
                for j in range(6):
                    for a in range(0, 90, 3):
                        r = 34 - j
                        put(cv, int(cx + j * 9 + math.cos(math.radians(a + 90)) * 6), int(H - 1 - math.sin(math.radians(a)) * r), tone)
        elif kind == "dark":
            for i in range(int(7 * n)):                        # crystal spires
                x, h, w = rnd.randrange(W), rnd.randint(30, 90), rnd.randint(4, 9)
                spike(cv, x, H - 1, h, w, tone, False, rnd.uniform(-0.15, 0.15))
                spike(cv, rnd.randrange(W), 0, rnd.randint(16, 40), rnd.randint(3, 6), tone, True)
    return cv


def build():
    out = {f"cave_{k}": cave(k) for k in KINDS}
    write_manifest("assets/bg/cave_bg.json", [
        {"name": f"cave_{k}", "category": "background", "file": f"assets/bg/cave_{k}.png", "parallax": 0.6,
         "desc": f"Cave backdrop ({k}): far and near rock formations, tiling both ways, tinted in game; shows through "
                 "the natural cave walls in the open middle of caverns so big caves read as deep spaces."} for k in KINDS])
    rev = Canvas(W * 3, H * 2)
    rev.px[:, :, :3] = (20, 18, 40)
    rev.px[:, :, 3] = 255
    for i, k in enumerate(KINDS):
        rev.paste(out[f"cave_{k}"], (i % 3) * W, (i // 3) * H)
    return {**out, "cave_review": rev}
