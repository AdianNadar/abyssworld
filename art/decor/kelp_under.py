"""Underground vegetation pack -> game/assets/decor/kelp_under/*.png + kelp_under.json.

kind (where world.gd places it):
  kelp_tall   tall kelp stalks packed into the Kelp Forest underground bubbles (break to kelp fiber)
  kelp_glow   kelp with glowing bulbs along the stalk (still breaks to plain kelp fiber)
  leafy       broad leafy plants: sea lettuce, frilly fronds, ribbon weed (Kelp caves + the reef)
  leafy_glow  leafy plants with glowing veins (Kelp caves)
  algae_clump clumps of algae (Kelp caves + the reef); decor only - algae comes from plant mush crust
"""
import math
import random

from pixelkit import Canvas, R, ramp
from pixelkit import decor as D
from pixelkit.rig import capsule

EXPORT = {}
REVIEW = ["kelp_under_lineup"]

STALKS = {"green": ramp("ku_green", "#4e9a30", dark=2, light=2), "olive": ramp("ku_olive", "#8c8e2c", dark=2, light=2),
          "dark": ramp("ku_dark", "#2c6a2a", dark=2, light=2), "lime": ramp("ku_lime", "#7cc444", dark=2, light=2)}
LEAVES = {"green": ramp("ku_leaf_g", "#78bc40", dark=2, light=2), "olive": ramp("ku_leaf_o", "#b4b23e", dark=2, light=2),
          "dark": ramp("ku_leaf_d", "#4c8c36", dark=2, light=2), "lime": ramp("ku_leaf_l", "#a8de5c", dark=2, light=2)}
GLOWS = {"cyan": R.crystal, "green": R.toxic, "gold": ramp("ku_gold", "#ffd23f", dark=2, light=3)}


def tall_kelp(stalk, leaf, seed, h, glow=None):
    """A tall kelp stalk: a wavy stipe with long alternating blades and gas bladders.
    glow = ramp: the bladders glow."""
    rnd = random.Random(seed)
    cv = Canvas(17, h + 2)
    ph = rnd.uniform(0, 6)
    pts = []
    for y in range(h, -1, -1):
        pts.append((8 + math.sin(y * 0.11 + ph) * 2.2, y + 1))
    for p, q in zip(pts, pts[1:]):
        capsule(cv, p, q, 0.6, stalk[2])
    side = 1 if rnd.random() < 0.5 else -1
    for i in range(4, len(pts) - 2, 5):
        x, y = pts[i]
        L = rnd.randint(4, 6)
        mid = (x + side * L * 0.6, y - 3)
        capsule(cv, (x, y), mid, 0.9, leaf[2] if side > 0 else leaf[1])
        capsule(cv, mid, (x + side * L, y - 6), 0.6, leaf[3] if side > 0 else leaf[2])
        if rnd.random() < 0.6:
            bx, by = round(x + side), round(y)
            if glow:
                cv.set(bx, by, glow[len(glow) - 2], emit=0.9)
                cv.set(bx + side, by, glow[len(glow) - 3], emit=0.7)
                cv.set(bx, by - 1, glow[len(glow) - 1], emit=1.0)
                cv.set(bx + side, by - 1, glow[len(glow) - 2], emit=0.8)
            else:
                cv.set(bx, by, leaf[4])
        side = -side
    tx, ty = pts[-1]
    capsule(cv, (tx, ty), (tx + 2, ty - 1), 0.8, leaf[3])
    cv = D._finish(cv, darken=2)
    return cv


def leafy(rmp, seed, kind, glow=None):
    """Broad leafy plants. kind: lettuce (wide wavy sheets), frond (frilly fern-like),
    ribbon (long flat ribbons). glow = ramp for glowing veins."""
    rnd = random.Random(seed)
    cv = Canvas(24, 22)
    base = 21
    n = {"lettuce": 4, "frond": 3, "ribbon": 5}[kind]
    for i in range(n):
        ang = -math.pi / 2 + (i - (n - 1) / 2) * (0.45 if kind != "ribbon" else 0.3) + rnd.uniform(-0.12, 0.12)
        L = {"lettuce": rnd.uniform(8, 11), "frond": rnd.uniform(11, 15), "ribbon": rnd.uniform(12, 18)}[kind]
        x0, y0 = 12, base
        steps = int(L)
        for s in range(steps):
            t = s / steps
            a = ang + math.sin(t * 3 + i) * 0.25
            x = x0 + math.cos(a) * s
            y = y0 + math.sin(a) * s
            if kind == "lettuce":
                w = 0.8 + 2.4 * math.sin(t * math.pi)
            elif kind == "frond":
                w = 0.6 + 1.2 * (1 - t)
            else:
                w = 0.8
            col = rmp[2] if (i + s // 3) % 2 else rmp[3]
            capsule(cv, (x, y), (x + math.cos(a), y + math.sin(a)), w, col)
            if kind == "frond" and s % 2 == 0 and s > 1:          # little leaflets along the frond
                for sd in (-1, 1):
                    nx, ny = -math.sin(a) * sd, math.cos(a) * sd
                    cv.set(round(x + nx * 2.2), round(y + ny * 2.2), rmp[3])
            if glow is not None and s % 3 == 1 and s > 1:
                cv.set(round(x), round(y), glow[len(glow) - 2], emit=0.85)
        if kind == "lettuce":                                    # wavy pale rim on the sheet
            tx, ty = x0 + math.cos(ang) * steps, y0 + math.sin(ang) * steps
            cv.set(round(tx), round(ty), rmp[4])
    return D._finish(cv, darken=2)


def algae_clump(rmp, seed, w):
    """A soft mound of algae: many short blobby threads over a dense base."""
    rnd = random.Random(seed)
    cv = Canvas(w + 4, 12)
    base = 11
    for x in range(2, w + 2):
        hgt = 2 + int(3 * math.sin((x - 2) / w * math.pi)) + rnd.randint(0, 2)
        for y in range(base - hgt, base + 1):
            cv.set(x, y, rmp[1] if y > base - 2 else rmp[2 + (x + y) % 2])
        if rnd.random() < 0.5:                                    # a stray thread
            tx = x + rnd.choice((-1, 0, 1))
            for k in range(rnd.randint(1, 3)):
                cv.set(tx, base - hgt - 1 - k, rmp[3])
        if rnd.random() < 0.25:
            cv.set(x, base - hgt, rmp[4])
    return D._finish(cv, darken=2)


def build():
    items = {}

    def add(name, cv, kind, desc, sway=0.0, front=False):
        items[name] = dict(cv=cv, kind=kind, desc=desc, sway=sway, front=front)

    for i, (cn, h) in enumerate((("green", 44), ("olive", 56), ("dark", 66), ("lime", 38), ("green", 72), ("dark", 50))):
        add(f"kelp_tall_{i}", tall_kelp(STALKS[cn], LEAVES[cn], 100 + i, h), "kelp_tall",
            f"Tall kelp stalk ({cn}, {h}px) packed into the Kelp Forest's underground caves. Breaks to kelp fiber.", 1.6)
    for i, (cn, gn, h) in enumerate((("dark", "cyan", 48), ("green", "green", 40), ("olive", "gold", 58), ("dark", "green", 34))):
        add(f"kelp_glow_{i}", tall_kelp(STALKS[cn], LEAVES[cn], 200 + i, h, glow=GLOWS[gn]), "kelp_glow",
            f"Glowing kelp: a kelp stalk with {gn} glowing bulbs. Breaks to plain kelp fiber.", 1.6)
    lettuce = ramp("lettuce", "#5cc04a", dark=2, light=2)
    lettuce2 = ramp("lettuce_teal", "#3aa880", dark=2, light=2)
    frond = ramp("frond", "#6a9a2c", dark=2, light=2)
    frond2 = ramp("frond_red", "#a4482e", dark=2, light=2)
    ribbon = ramp("ribbon", "#88a83a", dark=2, light=2)
    for i, (r, k, nm) in enumerate(((lettuce, "lettuce", "sea lettuce"), (lettuce2, "lettuce", "teal sea lettuce"),
                                    (frond, "frond", "green frond"), (frond2, "frond", "red frond"),
                                    (ribbon, "ribbon", "ribbon weed"), (lettuce, "ribbon", "bright ribbon weed"))):
        add(f"leafy_{i}", leafy(r, 300 + i, k), "leafy", f"Leafy plant: {nm}. Grows in the kelp caves and on the reef.",
            1.2, front=i % 3 == 0)
    for i, (r, k, gn) in enumerate(((lettuce2, "lettuce", "cyan"), (frond, "frond", "green"), (ribbon, "ribbon", "gold"))):
        add(f"leafy_glow_{i}", leafy(r, 400 + i, k, glow=GLOWS[gn]), "leafy_glow",
            f"Glowing leafy plant with {gn} glowing veins (Kelp Forest underground).", 1.2)
    alg = [ramp("algae_c1", "#4c9a3a", dark=2, light=2), ramp("algae_c2", "#7aa834", dark=2, light=2),
           ramp("algae_c3", "#2e7a4a", dark=2, light=2)]
    for i, w in enumerate((8, 12, 6, 10)):
        add(f"algae_clump_{i}", algae_clump(alg[i % 3], 500 + i, w), "algae_clump",
            "Algae clump: a soft green mound of algae (decor; algae itself comes from the crust on plant mush).", 0.6)

    manifest = []
    out = {}
    for name, it in items.items():
        cv = it["cv"]
        EXPORT[name] = f"game/assets/decor/kelp_under/{name}.png"
        out[name] = cv
        manifest.append({"name": name, "category": "decor", "kind": it["kind"], "desc": it["desc"],
                         "file": f"assets/decor/kelp_under/{name}.png", "w": int(cv.w), "h": int(cv.h),
                         "sway": it["sway"], "front": it["front"], "glow": bool((cv.emit > 0).any())})
    from pixelkit.catalog import write_manifest
    write_manifest("assets/decor/kelp_under/kelp_under.json", manifest)

    W = sum(c.w + 3 for c in out.values()) + 3
    LH = max(c.h for c in out.values()) + 2
    lin = Canvas(W, LH)
    x = 2
    for c in out.values():
        lin.paste(c, x, LH - 1 - c.h)
        x += c.w + 3
    out["kelp_under_lineup"] = lin
    return out
