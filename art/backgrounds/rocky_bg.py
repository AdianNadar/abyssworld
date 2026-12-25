"""Parallax background for the Rocky Reef: 4 lit layers (480 wide, tile horizontally), drawn from the
same shapes the Rocky surface generator builds, so the backdrop reads as more of the same seabed:

  rocky_far  : hazy blue-grey: rolling mounds, cave masses with tiny dark mouths, terraces, a few pillars.
  rocky_far2 : dusty mauve-terracotta: cave masses with stacked openings, terrace cliffs with shelves,
               slab shelters on two legs, boulder piles, broken pillars.
  rocky_mid  : the game's orange-brown sediment rock: a big cave mass (stacked tunnel mouths), terrace,
               chunky broken / capped pillars, angular outcrops, boulder piles; pebble speckle, pale sand
               on flat tops, urchins, starfish, crabs, anemones and groupers on the ledges.
  rocky_near : darkest: boulders, an outcrop and a slab shelter's edge framing the view, critter silhouettes.
Drawn flat in one colour, lit by bg_kit.light, then cave mouths, speckle and sand caps go on top.
"""
import math
import random

from pixelkit import Canvas
from pixelkit.catalog import write_manifest

from art.backgrounds import bg_kit as K
from art.backgrounds.reef_bg import stack

W, H = K.W, K.H
EXPORT = {"rocky_far": "game/assets/bg/rocky_far.png", "rocky_far2": "game/assets/bg/rocky_far2.png",
          "rocky_mid": "game/assets/bg/rocky_mid.png", "rocky_near": "game/assets/bg/rocky_near.png"}
REVIEW = ["rocky_stack"]

# per layer: gradient top, bottom, rim light, shade, sand cap, cave mouth
LOOK = {
    "far": ((92, 106, 114), (66, 78, 88), (128, 142, 146), (56, 66, 76), (118, 130, 134), (40, 50, 62)),
    "far2": ((128, 94, 80), (88, 64, 60), (168, 126, 104), (70, 50, 48), (150, 132, 116), (40, 28, 30)),
    "mid": ((166, 94, 56), (112, 60, 38), (214, 150, 98), (80, 42, 28), (206, 190, 156), (34, 18, 14)),
    "near": ((66, 40, 28), (30, 18, 12), (112, 72, 48), (22, 12, 8), (92, 78, 62), (12, 6, 4)),
}


def mix(c, d, k):
    return K.mix(c, d, k)


# ------------------------------------------------------------------ shapes (single colour)
def cave_mass(cv, x, ground, w, h, col, seed, mouths):
    """A long rock mass like the surface cave complexes: steep ends, broad lumpy top; appends its
    cave mouths [(x, y, rx, ry)] (stacked levels opening on both flanks plus windows in the face)."""
    rnd = random.Random(seed)
    ph = rnd.uniform(0, 6)
    x0 = x - w / 2
    for xx in range(int(x0), int(x0 + w) + 1):
        t = (xx - x0) / w
        top = ground - h * max(0.0, math.sin(t * math.pi)) ** 0.45 - math.sin(t * 9 + ph) * 1.6 - math.sin(t * 23 + ph * 2) * 0.7
        cv.rect(xx, int(top), xx, int(ground), col)
    for i in range(rnd.randint(3, 5)):                               # lumps on top
        bx = x0 + rnd.uniform(0.15, 0.85) * w
        t = (bx - x0) / w
        cv.ellipse(int(bx), int(ground - h * max(0.0, math.sin(t * math.pi)) ** 0.45 + 1), rnd.uniform(w * 0.06, w * 0.14),
                   rnd.uniform(2, 4), col)
    levels = 3 if h > 36 else 2
    for i in range(levels):
        ly = ground - 4 - (h - 10) * i / max(1, levels - 1)
        r = max(2.0, h * 0.07)
        for side in (0, 1):                                          # a mouth on each flank at that level
            # where the level comes out of the flank: hump(t) * h = ground - ly + r
            need = (ground - ly) / h
            t = math.asin(min(1.0, need) ** (1 / 0.45)) / math.pi if need < 1 else 0.5
            mx = x0 + (t if side == 0 else 1 - t) * w
            mouths.append((mx + (r * 0.8 if side == 0 else -r * 0.8), ly, r * 2.2, r * 0.9))
    for k in range(rnd.randint(0, 2)):                                # windows into the tunnels
        t = rnd.uniform(0.3, 0.7)
        i = rnd.randrange(levels)
        ly = ground - 4 - (h - 10) * i / max(1, levels - 1)
        mouths.append((x0 + t * w, ly, rnd.uniform(3.5, 6.5), rnd.uniform(1.5, 2.4)))


def terrace(cv, x, ground, h, dirn, col, seed):
    """Flat-topped cliff with 2-3 shelves stepping down one side, longer lower down."""
    rnd = random.Random(seed)
    cw = rnd.uniform(10, 18)
    top = ground - h
    cv.rect(int(x - cw / 2), int(top), int(x + cw / 2), int(ground), col)
    sy = top + rnd.uniform(3, 6)
    sx = x + dirn * cw / 2
    for k in range(rnd.randint(2, 3)):
        ln = rnd.uniform(8, 14) + k * rnd.uniform(5, 8)
        th = 4
        a, b = sorted((sx, sx + dirn * ln))
        cv.rect(int(a), int(sy), int(b), int(sy + th), col)
        cv.rect(int(a if dirn > 0 else b - 2), int(sy + th), int(a + 2 if dirn > 0 else b), int(sy + th + 1), col)
        sy += rnd.uniform(8, 12)
        if sy > ground - 6:
            break


def slab(cv, x, ground, span, gap, col):
    """Flat rock roof on two legs, dark space under it."""
    top = ground - gap - 5
    cv.rect(int(x), int(top), int(x + span), int(top + 4), col)
    for lx in (x, x + span - 5):
        cv.rect(int(lx), int(top + 4), int(lx + 5), int(ground), col)


def outcrop(cv, x, ground, r, col, seed):
    rnd = random.Random(seed)
    k = rnd.randint(4, 6)
    pts = []
    for j in range(k):
        a = math.tau * j / k + rnd.uniform(-0.3, 0.3)
        pts.append((x + math.cos(a) * r * rnd.uniform(0.7, 1.3), ground - r * 0.25 + math.sin(a) * r * rnd.uniform(0.5, 0.9)))
    K.poly_fill(cv, pts, col)


def pile(cv, x, ground, size, col, seed):
    """Boulders, partly buried, sometimes stacked two or three high."""
    rnd = random.Random(seed)
    for i in range(rnd.randint(2, 4)):
        r = size * rnd.uniform(0.5, 1.0)
        bx = x + rnd.uniform(-size, size)
        cv.ellipse(int(bx), int(ground - r * 0.3), int(r), int(r * 0.75), col)
        if rnd.random() < 0.45:
            r2 = r * rnd.uniform(0.45, 0.7)
            cv.ellipse(int(bx + rnd.uniform(-2, 2)), int(ground - r * 1.1 - r2 * 0.4), int(r2), int(r2 * 0.8), col)


def chunk_pillar(cv, x, ground, w, h, col, seed):
    """The game's pillars: chunky, erosion bands, broken top or a capstone."""
    rnd = random.Random(seed)
    broken = rnd.random() < 0.5
    K.pillar(cv, x, ground, w, h, col, seed, 1.2, broken, not broken and rnd.random() < 0.5)


# ------------------------------------------------------------------ after lighting
def mouths_draw(cv, mouths, dark, lip):
    """Cave mouths: dark ovals, deeper in the middle, a lit lower lip."""
    deep = mix(dark, (0, 0, 0), 0.4)
    for (mx, my, rx, ry) in mouths:
        for o in (-W, 0, W):
            cx = mx + o
            for yy in range(int(my - ry) - 1, int(my + ry) + 2):
                for xx in range(int(cx - rx) - 1, int(cx + rx) + 2):
                    if not (0 <= xx < W and 0 <= yy < H):
                        continue
                    d = ((xx - cx) / rx) ** 2 + ((yy - my) / ry) ** 2
                    if d <= 1.0 and cv.get(xx, yy)[3]:
                        cv.set(xx, yy, deep if d < 0.45 else dark)
                    elif d <= 1.35 and yy > my and cv.get(xx, yy)[3]:
                        p = cv.get(xx, yy)
                        cv.set(xx, yy, mix(p[:3], lip, 0.35))


def speckle(cv, seed, n, k_dark=0.72, k_light=1.18):
    """Pebble speckle like the sediment tiles: little darker spots and a few light chips."""
    rnd = random.Random(seed)
    for _ in range(n):
        x, y = rnd.randrange(W), rnd.randrange(H)
        p = cv.get(x, y)
        if not p[3]:
            continue
        k = k_dark if rnd.random() < 0.75 else k_light
        for (dx, dy) in ((0, 0), (1, 0)) if rnd.random() < 0.4 else ((0, 0),):
            q = cv.get((x + dx) % W, y + dy) if y + dy < H else (0, 0, 0, 0)
            if q[3]:
                cv.set((x + dx) % W, y + dy, tuple(min(255, int(c * k)) for c in q[:3]))


def sand_caps(cv, col, seed):
    """Pale sand settled on flat tops (2 px), patchy."""
    a = cv.px[:, :, 3] > 0
    rnd = random.Random(seed)
    for x in range(W):
        for y in range(1, H - 2):
            if a[y, x] and not a[y - 1, x]:
                l, r = a[y, (x - 1) % W] and not a[y - 1, (x - 1) % W], a[y, (x + 1) % W] and not a[y - 1, (x + 1) % W]
                if l and r and rnd.random() < 0.85:
                    cv.set(x, y, col)
                    if rnd.random() < 0.6:
                        p = cv.get(x, y + 1)
                        cv.set(x, y + 1, mix(p[:3], col, 0.5))


def finish(cv, base, look, mouths, seed, n_speck):
    top, bot, rim, shade, sand, dark = look
    K.light(cv, base, top, bot, rim, shade)
    speckle(cv, seed, n_speck)
    sand_caps(cv, sand, seed + 1)
    mouths_draw(cv, mouths, dark, rim)


# ------------------------------------------------------------------ layers
def layer_far():
    c = (60, 60, 61)
    cv = Canvas(W, H)
    hs = K.ridge(61, 64, [(1, 10), (2, 7), (5, 3)])
    K.hills(cv, hs, c)
    rnd = random.Random(62)
    mouths = []
    for i, x in enumerate((70, 300)):
        K.wrapx(cave_mass, cv, x, K.ground_y(hs, x) + 4, rnd.uniform(90, 130), rnd.uniform(30, 44), c, 60 + i, mouths)
    for i in range(3):
        x = rnd.uniform(0, W)
        K.wrapx(terrace, cv, x, K.ground_y(hs, x) + 4, rnd.uniform(26, 40), rnd.choice((-1, 1)), c, 610 + i)
    for i in range(6):
        x = rnd.uniform(0, W)
        K.wrapx(chunk_pillar, cv, x, K.ground_y(hs, x) + 4, rnd.uniform(8, 14), rnd.randint(40, 90), c, 620 + i)
    for i in range(5):
        x = rnd.uniform(0, W)
        K.wrapx(pile, cv, x, K.ground_y(hs, x) + 3, rnd.uniform(5, 9), c, 630 + i)
    finish(cv, c, LOOK["far"], mouths, 64, 900)
    K.specks(cv, 50, (150, 176, 180), 65, H - 90)
    return cv


def layer_far2():
    c = (60, 60, 62)
    cv = Canvas(W, H)
    hs = K.ridge(71, 54, [(2, 8), (3, 5), (7, 2)])
    K.hills(cv, hs, c)
    rnd = random.Random(72)
    mouths = []
    for i, x in enumerate((180, 420)):
        K.wrapx(cave_mass, cv, x, K.ground_y(hs, x) + 4, rnd.uniform(100, 140), rnd.uniform(38, 52), c, 70 + i, mouths)
    for i in range(2):
        x = rnd.uniform(0, W)
        K.wrapx(terrace, cv, x, K.ground_y(hs, x) + 4, rnd.uniform(34, 50), rnd.choice((-1, 1)), c, 710 + i)
    x = rnd.uniform(0, W)
    K.wrapx(slab, cv, x, K.ground_y(hs, x) + 3, rnd.uniform(34, 48), rnd.uniform(10, 14), c)
    for i in range(4):
        x = rnd.uniform(0, W)
        K.wrapx(chunk_pillar, cv, x, K.ground_y(hs, x) + 4, rnd.uniform(10, 18), rnd.randint(50, 110), c, 720 + i)
    for i in range(6):
        x = rnd.uniform(0, W)
        K.wrapx(pile, cv, x, K.ground_y(hs, x) + 3, rnd.uniform(6, 11), c, 730 + i)
    finish(cv, c, LOOK["far2"], mouths, 74, 1600)
    return cv


def layer_mid():
    c = (60, 60, 63)
    cv = Canvas(W, H)
    hs = K.ridge(81, 40, [(2, 6), (5, 3), (9, 2)])
    K.hills(cv, hs, c)
    rnd = random.Random(82)
    mouths = []
    K.wrapx(cave_mass, cv, 250, K.ground_y(hs, 250) + 4, 170, 70, c, 80, mouths)
    K.wrapx(terrace, cv, 60, K.ground_y(hs, 60) + 4, 64, 1, c, 81)
    for i, x in enumerate((130, 400, 455)):
        K.wrapx(chunk_pillar, cv, x, K.ground_y(hs, x) + 3, rnd.uniform(16, 26), rnd.randint(80, 150), c, 800 + i)
    x = 360
    K.wrapx(slab, cv, x, K.ground_y(hs, x) + 3, 44, 16, c)
    for i in range(5):
        x = rnd.uniform(0, W)
        K.wrapx(outcrop, cv, x, K.ground_y(hs, x) + 3, rnd.uniform(8, 14), c, 840 + i)
    for i in range(8):
        x = rnd.uniform(0, W)
        K.wrapx(pile, cv, x, K.ground_y(hs, x) + 3, rnd.uniform(7, 13), c, 850 + i)
    finish(cv, c, LOOK["mid"], mouths, 84, 3200)
    tops = K.top_edge(cv)
    K.dots_on(cv, 40, (70, 110, 60), 85, tops)                  # weed tufts on ledges and tops
    K.dots_on(cv, 20, (200, 110, 50), 86, tops)                 # orange sponges
    K.on_tops(cv, 16, 880, tops, lambda x, y, r: K.urchin(cv, x, y, r.choice((2, 3)), (92, 30, 52), (62, 22, 40)))
    K.on_tops(cv, 8, 881, tops, lambda x, y, r: K.starfish(cv, x, y, 3, (210, 96, 60)))
    K.on_tops(cv, 6, 882, tops, lambda x, y, r: K.crab(cv, x, y, 2, (150, 70, 50), r), 30)
    K.on_tops(cv, 5, 883, tops, lambda x, y, r: K.grouper(cv, x, y, 4, (120, 62, 48), r), 40)
    K.on_tops(cv, 8, 884, tops, lambda x, y, r: K.anemone(cv, x, y, 4, (226, 140, 150), r), 25)
    return cv


def layer_near():
    c = (60, 60, 64)
    cv = Canvas(W, H)
    hs = K.ridge(91, 20, [(3, 5), (6, 3), (11, 2)])
    K.hills(cv, hs, c)
    rnd = random.Random(92)
    mouths = []
    for i in range(6):
        x = rnd.uniform(0, W)
        K.wrapx(pile, cv, x, K.ground_y(hs, x) + 4, rnd.uniform(14, 26), c, 900 + i)
    for i in range(2):
        x = rnd.uniform(0, W)
        K.wrapx(outcrop, cv, x, K.ground_y(hs, x) + 4, rnd.uniform(18, 26), c, 910 + i)
    K.wrapx(slab, cv, 330, K.ground_y(hs, 330) + 3, 70, 26, c)
    K.wrapx(chunk_pillar, cv, 30, K.ground_y(hs, 30) + 2, 30, 210, c, 920)
    finish(cv, c, LOOK["near"], mouths, 94, 1800)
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
         "desc": "Rocky Reef far layer: hazy blue-grey mounds, cave masses with tiny dark mouths, terraces and a few pillars."},
        {"name": "rocky_far2", "category": "background", "file": "assets/bg/rocky_far2.png", "parallax": 0.18,
         "desc": "Rocky Reef second layer: dusty terracotta cave masses with stacked openings, terrace cliffs, a slab shelter, boulder piles and broken pillars."},
        {"name": "rocky_mid", "category": "background", "file": "assets/bg/rocky_mid.png", "parallax": 0.3,
         "desc": "Rocky Reef mid layer: the orange-brown sediment rock of the seabed: a big cave mass with stacked tunnel mouths, a terrace, chunky pillars, outcrops and boulder piles with pebble speckle and sand on the tops; urchins, starfish, crabs and anemones on the ledges."},
        {"name": "rocky_near", "category": "background", "file": "assets/bg/rocky_near.png", "parallax": 0.48,
         "desc": "Rocky Reef near layer: darkest; boulder piles, outcrops, a slab shelter and a pillar framing the view, with critter silhouettes."}])
    return {"rocky_far": far, "rocky_far2": far2, "rocky_mid": mid, "rocky_near": near,
            "rocky_stack": stack((20, 102, 133), (8, 48, 82), [far, far2, mid, near])}
