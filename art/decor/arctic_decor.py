"""Arctic Waters decor -> game/assets/decor/arctic/*.png + arctic_decor.json.

The Arctic is meant to feel empty, so this pack is small and mostly ice:
  icicle        hangs from the underside of ice (anchored at the TOP edge); faint cold glint
  ice_spike     clusters of ice crystals growing up from the seabed; a few glow faintly
  arctic_floor  sparse seabed details: frosted stones, a pale brittle star, a lone sea pen,
                shell fragments. Very little vegetation on purpose.
  ice_debris    fallen ice littering the silt: shard piles, strata-banded ice chunks
                half-buried in silt, frozen gravel with ice chips, broken sheet-ice plates.
Placed by world.gd _decorate_arctic (hanging pieces via _place_hanging).
"""
import math
import random

from pixelkit import Canvas, ramp, shade
from pixelkit.catalog import write_manifest

EXPORT = {}
REVIEW = ["arctic_decor_lineup"]

ice = ramp("dec_ice", "#b4d6ee", dark=3, light=2)
deep = ramp("dec_deepice", "#5a8ec8", dark=2, light=2)
frost = ramp("dec_frost", "#5c6a7c", dark=2, light=2)
pale = ramp("dec_pale", "#d8c8c0", dark=2, light=1)
pen = ramp("dec_pen", "#e8b8a8", dark=2, light=1)
GLOW = (150, 240, 255)


def finish(cv, darken=3):
    shade.light(cv, (-1, -1), hi=1, lo=1)
    return shade.outline(cv, darken=darken).trim()


def icicle(seed, w, h):
    """A cluster of 1-3 tapering icicles hanging from a frosted lip, tips glinting."""
    rnd = random.Random(seed)
    cv = Canvas(w + 4, h + 3)
    cv.rect(1, 0, w + 2, 1, ice[3])                                   # frozen lip it hangs from
    n = 1 if w < 5 else rnd.randint(2, 3)
    for i in range(n):
        x = 2 + (i + 0.5) / n * (w - 1) + rnd.uniform(-0.6, 0.6)
        L = h * (1.0 if i == n // 2 else rnd.uniform(0.45, 0.8))
        bw = rnd.uniform(1.4, 2.2) if n > 1 else w / 2 - 0.2
        tip = (x + rnd.uniform(-0.6, 0.6), L)
        bw += 0.6
        cv.poly([(x - bw, 0.5), tip, (x + bw, 0.5)], ice[3])
        cv.poly([(x + 0.3, 0.5), tip, (x + bw, 0.5)], ice[2])          # shadowed side
        cv.line(round(x), 1, round(tip[0]), round(tip[1]), ice[3])     # spine reaches the very tip
        cv.line(round(x - bw * 0.45), 1, round(x - bw * 0.25), round(L * 0.55), ice[4])   # sheen
        for k in range(3, int(L * 0.7), 4):                            # growth rings
            cv.set(round(x + 0.5), k, deep[3])
        cv.set(round(tip[0]), round(tip[1]), GLOW, 0.7)                # cold glint at the tip
    return shade.outline(cv, darken=3).trim()


def ice_spike(seed, n, hmax, glow):
    """Seabed ice crystals: angular prisms leaning out from a frosted base."""
    rnd = random.Random(seed)
    w = 5 + n * 3
    cv = Canvas(w + 4, hmax + 3)
    base = hmax + 1
    for i in range(n):
        x = 2 + (i + 0.5) / n * w + rnd.uniform(-1, 1)
        h = rnd.uniform(hmax * 0.4, hmax)
        lean = rnd.uniform(-2.5, 2.5)
        bw = rnd.uniform(1.3, 2.4)
        tip = (x + lean, base - h)
        r = deep if rnd.random() < 0.35 else ice
        cv.poly([(x - bw, base), (x - bw * 0.7 + lean * 0.8, base - h * 0.8), tip, (x + bw, base)], r[2])
        cv.poly([(x + lean * 0.4, base), tip, (x + bw, base)], r[1])
        cv.line(round(x - bw * 0.5), base - 1, round(tip[0] - 0.5), round(tip[1] + 1), r[3])
        if glow:
            cv.set(round(tip[0]), round(tip[1]), GLOW, 0.9)
            cv.set(round(tip[0] - lean * 0.15), round(tip[1] + 1), r[4], 0.5)
    for x in range(1, w + 3):                                         # frosted foot
        if rnd.random() < 0.8:
            cv.set(x, base, ice[3] if x % 3 else frost[2])
    return shade.outline(cv, darken=3).trim()


def stones(seed):
    rnd = random.Random(seed)
    cv = Canvas(14, 7)
    for i in range(rnd.randint(2, 3)):
        r = rnd.uniform(1.6, 2.8)
        x = 2 + i * 4 + rnd.uniform(0, 1.5)
        cv.ellipse(x + r * 0.5, 6.5 - r * 0.7, r, r * 0.7, frost[rnd.randint(1, 2)])
    shade.light(cv, (-1, -1), hi=1, lo=1)
    for x in range(14):                                               # frost caps
        for y in range(7):
            if cv.get(x, y)[3]:
                cv.set(x, y, ice[4] if rnd.random() < 0.75 else ice[3])
                break
    return shade.outline(cv, darken=3).trim()


def brittle_star(seed):
    rnd = random.Random(seed)
    cv = Canvas(15, 5)
    cv.ellipse(7, 3, 1.6, 1.1, pale[2])
    for k in range(5):
        a = -math.pi + k * math.pi / 4 + rnd.uniform(-0.2, 0.2)
        L = rnd.uniform(4.5, 6.5)
        pts = [(7 + math.cos(a + t * 0.5) * L * t, 3 + abs(math.sin(a)) * 0.6 * L * t * 0.3 + t * 1.2) for t in (0.3, 0.6, 1.0)]
        prev = (7, 3)
        for p in pts:
            cv.line(round(prev[0]), round(prev[1]), round(p[0]), round(p[1]), pale[1 + (k % 2)])
            prev = p
    return shade.outline(cv, darken=2).trim()


def sea_pen(seed):
    """A lone pale sea pen: a feathery quill on a stalk, the only 'plant' down here."""
    rnd = random.Random(seed)
    h = rnd.randint(9, 13)
    cv = Canvas(7, h + 2)
    cv.line(3, h, 3, 2, pen[1])
    for y in range(2, h - 3):
        k = 1 + (y % 2)
        cv.set(3 - k, y + 1, pen[2]); cv.set(3 + k, y + 1, pen[2])
        cv.set(3 - 1, y, pen[3]); cv.set(3 + 1, y, pen[3])
    cv.set(3, 1, pen[3], 0.35)
    return shade.outline(cv, darken=2).trim()


def shells(seed):
    rnd = random.Random(seed)
    cv = Canvas(9, 4)
    for i in range(3):
        x, y = rnd.randint(1, 7), rnd.randint(2, 3)
        cv.set(x, y, pale[2]); cv.set(x + 1, y, pale[3]); cv.set(x, y - 1, pale[3])
    return shade.outline(cv, darken=2).trim()


SILT = (150, 166, 182)


def shard_pile(seed):
    """Angular ice shards lying and leaning in a heap, frost specks round the foot."""
    rnd = random.Random(seed)
    cv = Canvas(18, 10)
    for i in range(rnd.randint(4, 6)):
        x = rnd.uniform(3, 14)
        L = rnd.uniform(4.0, 8.0)
        a = rnd.uniform(-2.5, -0.65)                                   # pointing up-ish, leaning
        bw = rnd.uniform(1.6, 2.6)
        tip = (x + math.cos(a) * L, 9 + math.sin(a) * L)
        r = deep if rnd.random() < 0.3 else ice
        cv.poly([(x - bw, 9), tip, (x + bw, 9)], r[2])
        cv.poly([(x, 9), tip, (x + bw, 9)], r[1])                       # shadowed facet
        cv.line(round(x - bw * 0.4), 8, round(tip[0]), round(tip[1]), r[4])   # bright facet edge
    for x in range(1, 17):
        if rnd.random() < 0.5:
            cv.set(x, 9, ice[3] if rnd.random() < 0.6 else SILT)
    return finish(cv)


def ice_chunk(seed):
    """A fallen block of glacier ice, faceted, with white-to-blue strata, sunk into silt."""
    rnd = random.Random(seed)
    w, h = rnd.randint(11, 16), rnd.randint(7, 10)
    cv = Canvas(w + 4, h + 3)
    pts = [(2, h + 1), (1 + rnd.uniform(0, 2), h * 0.45), (w * 0.35, rnd.uniform(0.5, 2)),
           (w * 0.7, rnd.uniform(0, 1.5)), (w + 2, h * rnd.uniform(0.3, 0.55)), (w + 2, h + 1)]
    cv.poly(pts, ice[2])
    bands = [ice[4], ice[3], ice[2], deep[3], deep[2], deep[1]]
    tilt = rnd.uniform(-0.15, 0.15)
    for y in range(h + 2):
        for x in range(w + 4):
            if cv.get(x, y)[3]:
                b = int((y + (x - w / 2) * tilt) / (h + 1) * len(bands) + (0.5 if (x // 3) % 2 else 0))
                cv.set(x, y, bands[max(0, min(len(bands) - 1, b))])
    cv.set(round(w * 0.5), round(h * 0.5), GLOW, 0.35)                 # a little trapped light
    for x in range(w + 4):                                            # silt drift against its foot
        if rnd.random() < 0.8:
            cv.set(x, h + 1, SILT)
            if rnd.random() < 0.4:
                cv.set(x, h, SILT)
    return finish(cv)


def frozen_gravel(seed):
    """Pebbles and ice chips scattered on the silt, frost-dusted."""
    rnd = random.Random(seed)
    cv = Canvas(18, 7)
    for _ in range(rnd.randint(5, 7)):
        x, r = rnd.uniform(2, 16), rnd.uniform(1.3, 2.3)
        if rnd.random() < 0.5:
            cv.ellipse(x, 6 - r * 0.6, r, r * 0.7, frost[rnd.randint(1, 3)])
        else:
            cv.poly([(x - r, 6), (x + rnd.uniform(-0.5, 0.5), 6 - r * 1.8), (x + r, 6)], ice[rnd.randint(2, 3)])
    for x in range(18):
        for y in range(7):
            if cv.get(x, y)[3] and rnd.random() < 0.5:
                cv.set(x, y, ice[4])
                break
    return finish(cv)


def ice_plate(seed):
    """A broken plate of sheet ice lying tilted on the silt, cracked across."""
    rnd = random.Random(seed)
    cv = Canvas(18, 7)
    lift = rnd.uniform(1.5, 3.5)
    cv.poly([(1, 5), (16, 5 - lift), (16.5, 6 - lift), (1.5, 6.2)], ice[3])
    cv.line(1, 5, 16, round(5 - lift), ice[4])                         # lit top edge
    cx = rnd.randint(6, 11)
    cv.line(cx, round(5 - lift * cx / 16), cx + 1, 6, deep[2])           # crack
    for x in range(rnd.randint(1, 3)):                                 # a few broken-off bits
        bx = rnd.randint(2, 15)
        cv.set(bx, 6, ice[2])
    return finish(cv)


def build():
    items = {}

    def add(name, cv, kind, desc, sway=0.0):
        items[name] = dict(cv=cv, kind=kind, desc=desc, sway=sway)

    for i, (w, h) in enumerate(((3, 8), (3, 12), (5, 10), (6, 16), (7, 22), (4, 6), (8, 18))):
        add(f"icicle_{i}", icicle(40 + i, w, h), "icicle",
            "Icicles hanging from the underside of the ice, tips catching a cold glint.")
    for i, (n, hm, g) in enumerate(((1, 7, False), (2, 10, False), (3, 13, True), (2, 8, True), (4, 16, False), (3, 9, False))):
        add(f"ice_spike_{i}", ice_spike(70 + i, n, hm, g), "ice_spike",
            "Ice crystals growing from the Arctic seabed" + (", glowing faintly at the tips." if g else "."))
    for i in range(3):
        add(f"frost_stones_{i}", stones(90 + i), "arctic_floor", "Frost-capped stones on the Arctic silt.")
    add("brittle_star", brittle_star(5), "arctic_floor", "Pale brittle star sprawled on the silt.")
    add("sea_pen_0", sea_pen(3), "arctic_floor", "A lone pale sea pen, nearly the only living 'plant' on the Arctic seabed.", 0.6)
    add("sea_pen_1", sea_pen(8), "arctic_floor", "A lone pale sea pen, nearly the only living 'plant' on the Arctic seabed.", 0.6)
    add("shells_0", shells(11), "arctic_floor", "Bleached shell fragments half-buried in silt.")
    for i in range(4):
        add(f"shard_pile_{i}", shard_pile(120 + i), "ice_debris", "A heap of angular ice shards fallen from the bergs above.")
    for i in range(4):
        add(f"ice_chunk_{i}", ice_chunk(130 + i), "ice_debris", "A fallen block of glacier ice, white-to-blue strata, sunk into the silt.")
    for i in range(3):
        add(f"frozen_gravel_{i}", frozen_gravel(140 + i), "ice_debris", "Frost-dusted pebbles and ice chips scattered on the silt.")
    for i in range(3):
        add(f"ice_plate_{i}", ice_plate(150 + i), "ice_debris", "A broken plate of sheet ice lying tilted on the seabed, cracked across.")

    manifest, out = [], {}
    for name, it in items.items():
        cv = it["cv"]
        EXPORT[name] = f"game/assets/decor/arctic/{name}.png"
        out[name] = cv
        manifest.append({"name": name, "category": "decor", "kind": it["kind"], "desc": it["desc"],
                         "file": f"assets/decor/arctic/{name}.png", "w": int(cv.w), "h": int(cv.h),
                         "sway": it["sway"], "front": False, "glow": bool((cv.emit > 0).any())})
    write_manifest("assets/decor/arctic/arctic_decor.json", manifest)
    W = sum(c.w + 3 for c in out.values()) + 4
    H = max(c.h for c in out.values()) + 4
    lin = Canvas(W, H)
    x = 2
    for name, c in out.items():
        lin.paste(c, x, 2 if items[name]["kind"] == "icicle" else H - 2 - c.h)
        x += c.w + 3
    out["arctic_decor_lineup"] = lin
    return out
