"""Depth layers shared by every biome (all drawn white / grey and tinted in game from the water colour).

  life_whale / life_whale_shark / life_shark / life_manta / life_turtle / life_jelly :
        silhouette sheets (4 frames side by side, facing right) for the big shapes that glide
        through the far background (bg_life.gd) and the jellies drifting in the mid distance.
  bg_haze  : the farthest layer: faint sea mounts and spires lost in the water haze.
  fg_reef / fg_kelp / fg_rock / fg_ice : soft, blurred foreground fronds / rocks / ice that pass
        in front of the play field along the seabed (scroll faster than the world).
"""
import math
import random

import numpy as np

from pixelkit import Canvas
from pixelkit.catalog import write_manifest

WHITE = (236, 244, 255)
FRAMES = 4
SIL = {"whale": (112, 40), "whale_shark": (92, 32), "shark": (56, 22), "manta": (48, 26),
       "turtle": (32, 20), "jelly": (14, 22),
       "fish": (14, 10), "tang": (12, 11), "tuna": (26, 10), "barracuda": (30, 7), "dolphin": (40, 16),
       "squid": (22, 9), "seal": (34, 13), "eagle_ray": (36, 20), "grouper": (26, 14)}
EXPORT = {f"life_{k}": f"game/assets/bg/life_{k}.png" for k in SIL}
EXPORT.update({k: f"game/assets/bg/{k}.png" for k in ("bg_haze", "fg_reef", "fg_kelp", "fg_rock", "fg_ice")})
REVIEW = ["life_review"]


def poly(cv, pts, col, ox=0):
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    for y in range(int(min(ys)), int(math.ceil(max(ys))) + 1):
        for x in range(int(min(xs)), int(math.ceil(max(xs))) + 1):
            inside, j = False, len(pts) - 1
            px, py = x + 0.5, y + 0.5
            for i in range(len(pts)):
                xi, yi = pts[i]
                xj, yj = pts[j]
                if (yi > py) != (yj > py) and px < (xj - xi) * (py - yi) / (yj - yi + 1e-9) + xi:
                    inside = not inside
                j = i
            if inside:
                cv.set(x + ox, y, col)


def body(cv, x0, x1, cy, hmax, prof, col, ox=0, bend=None):
    """Fills a fish-shaped body column by column: half height = hmax * prof(t), t 0 tail .. 1 nose."""
    for x in range(int(x0), int(x1) + 1):
        t = (x - x0) / max(1, x1 - x0)
        h = hmax * prof(t)
        dy = bend(t) if bend else 0.0
        for y in range(int(round(cy + dy - h)), int(round(cy + dy + h * 0.85)) + 1):
            cv.set(x + ox, y, col)


def whale(f, ox, cv):
    w, h = SIL["whale"]
    sw = math.sin(f / FRAMES * 2 * math.pi)
    bend = lambda t: sw * 3.0 * max(0.0, 0.45 - t) / 0.45
    body(cv, 14, w - 3, 18, 9.5, lambda t: (min(1, t * 2.2) ** 0.7) * (1 - max(0, t - 0.9) * 4), WHITE, ox, bend)
    fy = 18 + sw * 5.5                                     # flukes at the tail end
    poly(cv, [(15, 18 + sw * 2), (2, fy - 7), (6, fy), (2, fy + 6)], WHITE, ox)
    poly(cv, [(70, 22), (82, 22), (64, 36 - sw), (60, 35 - sw)], WHITE, ox)      # long pectoral fin
    poly(cv, [(40, 10), (46, 6), (48, 11)], WHITE, ox)                          # small dorsal
    return cv


def whale_shark(f, ox, cv):
    w, h = SIL["whale_shark"]
    sw = math.sin(f / FRAMES * 2 * math.pi)
    bend = lambda t: sw * 2.0 * max(0.0, 0.4 - t) / 0.4
    body(cv, 12, w - 2, 16, 7.5, lambda t: (min(1, t * 1.8) ** 0.6) * (1 - max(0, t - 0.93) * 6), WHITE, ox, bend)
    poly(cv, [(13, 16 + sw), (2, 3 + sw * 3), (5, 16), (3, 27 + sw * 2)], WHITE, ox)   # tall crescent tail
    poly(cv, [(42, 10), (50, 2), (54, 10)], WHITE, ox)                                # dorsal
    poly(cv, [(64, 20), (72, 21), (60, 29)], WHITE, ox)                               # pectoral
    return cv


def shark(f, ox, cv):
    w, h = SIL["shark"]
    sw = math.sin(f / FRAMES * 2 * math.pi)
    bend = lambda t: sw * 1.5 * max(0.0, 0.4 - t) / 0.4
    body(cv, 9, w - 2, 12, 4.2, lambda t: (min(1, t * 2.0) ** 0.6) * (1 - max(0, t - 0.86) * 4.5), WHITE, ox, bend)
    poly(cv, [(10, 12 + sw), (1, 2 + sw * 2), (4, 12), (2, 19 + sw)], WHITE, ox)
    poly(cv, [(26, 9), (32, 1), (35, 9)], WHITE, ox)
    poly(cv, [(36, 14), (42, 14), (33, 20)], WHITE, ox)
    return cv


def manta(f, ox, cv):
    w, h = SIL["manta"]
    fl = math.sin(f / FRAMES * 2 * math.pi)            # wing beat: the near wing tip swings up and down
    cx, cy = w // 2 + 4, 14
    cv.ellipse(cx + ox, cy, 13, 3, WHITE)
    poly(cv, [(cx - 8, cy), (cx + 8, cy), (cx - 3, cy - 11 * fl - 1), (cx - 6, cy - 10 * fl)], WHITE, ox)
    poly(cv, [(cx - 6, cy + 1), (cx + 6, cy + 1), (cx - 2, cy + 4 + 3 * fl)], WHITE, ox)
    cv.line(cx - 12 + ox, cy + 1, 1 + ox, cy + 3, WHITE)                             # whip tail
    poly(cv, [(cx + 11, cy - 2), (cx + 16, cy - 3), (cx + 14, cy + 1)], WHITE, ox)  # cephalic fins
    return cv


def turtle(f, ox, cv):
    w, h = SIL["turtle"]
    fl = math.sin(f / FRAMES * 2 * math.pi)
    cv.ellipse(14 + ox, 9, 9, 5, WHITE)
    cv.ellipse(25 + ox, 10, 3, 2, WHITE)                                            # head
    poly(cv, [(17, 11), (22, 12), (12 - 6 * fl, 18 + 2 * fl)], WHITE, ox)            # front flipper rows
    poly(cv, [(7, 11), (9, 12), (2, 15 - fl)], WHITE, ox)
    return cv


def jelly(f, ox, cv):
    w, h = SIL["jelly"]
    p = math.sin(f / FRAMES * 2 * math.pi)
    rx, ry = 5 + p * 1.0, 4 - p * 0.7
    cv.ellipse(7 + ox, 6, rx, ry, WHITE)
    cv.rect(int(7 - rx) + ox, 6, int(7 + rx) + ox, 7, WHITE)
    for i, x in enumerate((4, 6, 8, 10)):
        for y in range(8, h - 1 - (i % 2) * 3):
            sx = x + int(round(math.sin(y * 0.6 + f * 1.4 + i) * 0.8))
            cv.set(sx + ox, y, (200, 214, 236))
    return cv


def fish(f, ox, cv):
    sw = math.sin(f / FRAMES * 2 * math.pi)
    body(cv, 3, 13, 5, 3.4, lambda t: (min(1, t * 2.4) ** 0.6) * (1 - max(0, t - 0.8) * 3.5), WHITE, ox)
    poly(cv, [(4, 5), (0, 1 + sw), (0, 9 + sw)], WHITE, ox)
    return cv


def tang(f, ox, cv):
    sw = math.sin(f / FRAMES * 2 * math.pi)
    cv.ellipse(7 + ox, 5, 4, 4, WHITE)
    poly(cv, [(4, 5), (0, 2 + sw), (1, 5), (0, 9 + sw)], WHITE, ox)
    poly(cv, [(4, 2), (8, 0), (10, 3)], WHITE, ox)
    poly(cv, [(4, 8), (8, 10), (10, 7)], WHITE, ox)
    return cv


def tuna(f, ox, cv):
    sw = math.sin(f / FRAMES * 2 * math.pi)
    bend = lambda t: sw * 1.0 * max(0.0, 0.35 - t) / 0.35
    body(cv, 5, 25, 5, 3.2, lambda t: (min(1, t * 2.6) ** 0.5) * (1 - max(0, t - 0.82) * 3.5), WHITE, ox, bend)
    poly(cv, [(6, 5 + sw), (0, 0 + sw), (2, 5), (0, 10 + sw)], WHITE, ox)
    poly(cv, [(13, 3), (16, 0), (17, 3)], WHITE, ox)
    return cv


def barracuda(f, ox, cv):
    sw = math.sin(f / FRAMES * 2 * math.pi)
    body(cv, 4, 29, 3, 1.9, lambda t: (min(1, t * 3) ** 0.5) * (1 - max(0, t - 0.85) * 3), WHITE, ox,
         lambda t: sw * 0.8 * max(0.0, 0.3 - t) / 0.3)
    poly(cv, [(5, 3 + sw), (0, 0 + sw), (1, 3), (0, 6 + sw)], WHITE, ox)
    return cv


def dolphin(f, ox, cv):
    sw = math.sin(f / FRAMES * 2 * math.pi)
    bend = lambda t: sw * 2.0 * max(0.0, 0.45 - t) / 0.45
    body(cv, 7, 36, 8, 4.6, lambda t: (min(1, t * 2.0) ** 0.6) * (1 - max(0, t - 0.82) * 3.0), WHITE, ox, bend)
    cv.rect(36 + ox, 8, 39 + ox, 9, WHITE)                                         # beak
    poly(cv, [(8, 8 + sw * 2), (1, 3 + sw * 3), (3, 8 + sw * 2), (1, 13 + sw * 3)], WHITE, ox)
    poly(cv, [(18, 5), (24, 0), (25, 5)], WHITE, ox)
    poly(cv, [(27, 11), (31, 11), (25, 15)], WHITE, ox)
    return cv


def squid(f, ox, cv):
    p = math.sin(f / FRAMES * 2 * math.pi)
    body(cv, 8, 21, 4, 2.8, lambda t: min(1, (1 - t) * 3 + 0.3) * min(1, t * 4 + 0.4), WHITE, ox)
    poly(cv, [(18, 4), (21, 0), (21, 8)], WHITE, ox)                                # fins at the mantle tip
    for i in range(4):                                                              # trailing arms
        y = 2 + i * 1.6
        for x in range(0, 9):
            cv.set(x + ox, int(round(y + math.sin(x * 0.7 + f * 1.5 + i) * 0.7 * (1 - x / 9) + p * 0.4)), WHITE)
    return cv


def seal(f, ox, cv):
    sw = math.sin(f / FRAMES * 2 * math.pi)
    body(cv, 5, 30, 6, 4.8, lambda t: (min(1, t * 2.2) ** 0.7) * (1 - max(0, t - 0.86) * 2.5), WHITE, ox,
         lambda t: sw * 1.5 * max(0.0, 0.35 - t) / 0.35)
    cv.ellipse(30 + ox, 6, 3, 3, WHITE)
    poly(cv, [(6, 6 + sw), (0, 3 + sw * 2), (0, 10 + sw * 2)], WHITE, ox)
    poly(cv, [(20, 9), (24, 9), (17, 12 + sw)], WHITE, ox)
    return cv


def eagle_ray(f, ox, cv):
    fl = math.sin(f / FRAMES * 2 * math.pi)
    cx, cy = 22, 10
    poly(cv, [(cx + 8, cy), (cx - 6, cy - 1), (cx - 10, cy - 9 * fl - 1), (cx + 2, cy - 2)], WHITE, ox)
    poly(cv, [(cx + 8, cy + 1), (cx - 6, cy), (cx - 9, cy + 7 * fl + 2), (cx + 2, cy + 2)], WHITE, ox)
    cv.ellipse(cx + ox, cy, 9, 2, WHITE)
    cv.ellipse(cx + 10 + ox, cy, 3, 2, WHITE)
    cv.line(cx - 9 + ox, cy, 0 + ox, cy + 1, WHITE)
    return cv


def grouper(f, ox, cv):
    sw = math.sin(f / FRAMES * 2 * math.pi)
    body(cv, 5, 25, 7, 5.6, lambda t: (min(1, t * 2.0) ** 0.5) * (1 - max(0, t - 0.85) * 2.5), WHITE, ox,
         lambda t: sw * 0.8 * max(0.0, 0.35 - t) / 0.35)
    poly(cv, [(6, 7 + sw), (0, 2 + sw), (0, 12 + sw)], WHITE, ox)
    poly(cv, [(10, 3), (20, 1), (22, 4)], WHITE, ox)
    return cv


DRAW = {"fish": fish, "tang": tang, "tuna": tuna, "barracuda": barracuda, "dolphin": dolphin, "squid": squid,
        "seal": seal, "eagle_ray": eagle_ray, "grouper": grouper,
        "whale": whale, "whale_shark": whale_shark, "shark": shark, "manta": manta, "turtle": turtle, "jelly": jelly}


def sheet(kind):
    w, h = SIL[kind]
    cv = Canvas(w * FRAMES, h)
    for f in range(FRAMES):
        DRAW[kind](f, f * w, cv)
    return cv


def soften(cv, passes=1):
    """Pixel-soft edges: alpha box blur, quantised to 4 steps (keeps it pixel art, reads as out of focus)."""
    a = cv.px[:, :, 3].astype(np.float32) / 255.0
    for _ in range(passes):
        p = np.pad(a, 1, mode="edge")
        a = (p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:] + p[1:-1, 1:-1] * 2) / 6.0
    a = np.round(a * 4) / 4
    cv.px[:, :, :3] = WHITE
    cv.px[:, :, 3] = (a * 255).astype(np.uint8)
    return cv


def haze():
    W, H = 480, 120
    cv = Canvas(W, H)
    rnd = random.Random(31)
    ph = [rnd.uniform(0, 6.28) for _ in range(4)]
    for x in range(W):
        y = 70 + 16 * math.sin(2 * math.pi * x / W + ph[0]) + 9 * math.sin(2 * math.pi * 3 * x / W + ph[1]) \
            + 4 * math.sin(2 * math.pi * 7 * x / W + ph[2])
        for yy in range(int(y), H):
            cv.set(x, yy, WHITE)
    for _ in range(6):                                     # distant spires and sea mounts
        x, top, w = rnd.randrange(0, W), rnd.randint(24, 52), rnd.randint(16, 34)
        for yy in range(top, H):
            half = w / 2 * (0.08 + 0.92 * (yy - top) / (H - top)) ** 1.3
            for xx in range(int(x - half), int(x + half) + 1):
                cv.set(xx % W, yy, WHITE)
    return soften(cv, 2)


def frond(cv, x, base, h, w, rnd, lean):
    for y in range(h):
        t = y / h
        cx = x + lean * t * t * h * 0.4 + math.sin(t * 5 + x) * 2
        half = w * (1 - t * 0.7)
        cv.rect(int(cx - half), base - y, int(cx + half), base - y, WHITE)
        if y % 6 == 3 and t < 0.9:                         # leaves
            side = 1 if (y // 6) % 2 else -1
            for k in range(int(w * 2 + 3)):
                cv.set(int(cx + side * (half + k)), base - y + k // 2, WHITE)


def fg(kind):
    W, H = 480, 80
    cv = Canvas(W, H)
    rnd = random.Random({"fg_reef": 41, "fg_kelp": 42, "fg_rock": 43, "fg_ice": 44}[kind])
    if kind in ("fg_reef", "fg_kelp"):
        n = 9 if kind == "fg_kelp" else 5
        for i in range(n):
            x = int((i + rnd.uniform(0.1, 0.9)) * W / n)
            frond(cv, x, H - 1, rnd.randint(28, 74) if kind == "fg_kelp" else rnd.randint(22, 50),
                  rnd.uniform(1.5, 3.0), rnd, rnd.uniform(-1, 1))
    if kind == "fg_reef":                                  # coral heads and fans
        for i in range(4):
            x = int((i + rnd.uniform(0.2, 0.8)) * W / 4)
            cv.ellipse(x, H - 4, rnd.randint(10, 18), rnd.randint(8, 14), WHITE)
            for b in range(5):
                a = -math.pi / 2 + rnd.uniform(-0.9, 0.9)
                L = rnd.randint(10, 22)
                cv.line(x, H - 10, int(x + math.cos(a) * L), int(H - 10 + math.sin(a) * L), WHITE)
    if kind in ("fg_rock", "fg_ice"):
        for i in range(6):
            x = int((i + rnd.uniform(0.1, 0.9)) * W / 6)
            if kind == "fg_rock":
                cv.ellipse(x, H, rnd.randint(14, 30), rnd.randint(10, 22), WHITE)
                frond(cv, x + rnd.randint(-12, 12), H - 6, rnd.randint(14, 30), 1.2, rnd, rnd.uniform(-1, 1))
            else:
                for s in range(3):                             # ice shards
                    sx, sh = x + rnd.randint(-14, 14), rnd.randint(16, 46)
                    lean = rnd.uniform(-0.4, 0.4)
                    for y in range(sh):
                        half = 5 * (1 - y / sh)
                        cv.rect(int(sx + lean * y - half), H - 1 - y, int(sx + lean * y + half), H - 1 - y, WHITE)
    return soften(cv, 1)


def build():
    out = {f"life_{k}": sheet(k) for k in SIL}
    out["bg_haze"] = haze()
    for k in ("fg_reef", "fg_kelp", "fg_rock", "fg_ice"):
        out[k] = fg(k)
    entries = [{"name": f"life_{k}", "category": "background", "file": f"assets/bg/life_{k}.png", "frames": FRAMES,
                "desc": f"Background {k.replace('_', ' ')} silhouette ({FRAMES} frames), tinted from the water colour; "
                        "glides through the distance (bg_life.gd) for depth."} for k in SIL]
    entries.append({"name": "bg_haze", "category": "background", "file": "assets/bg/bg_haze.png", "parallax": 0.05,
                    "desc": "Farthest layer for every biome: faint sea mounts and spires lost in the haze, tinted from the water."})
    for k, d in (("fg_reef", "coral heads and kelp fronds"), ("fg_kelp", "kelp fronds"), ("fg_rock", "rocks and weed"),
                 ("fg_ice", "ice shards")):
        entries.append({"name": k, "category": "background", "file": f"assets/bg/{k}.png", "parallax": 1.25,
                        "desc": f"Soft foreground {d} passing in front of the seabed, darker than the water."})
    write_manifest("assets/bg/bg_life.json", entries)
    rev = Canvas(480, 560)
    rev.px[:, :, :3] = (16, 52, 86)
    rev.px[:, :, 3] = 255
    y = 2
    for k in SIL:
        rev.paste(out[f"life_{k}"], 2, y)
        y += SIL[k][1] + 2
    rev.paste(out["bg_haze"], 0, y + 4)
    rev.paste(out["fg_reef"], 0, y + 84)
    return {**out, "life_review": rev}
