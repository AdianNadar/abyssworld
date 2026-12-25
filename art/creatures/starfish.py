"""Starfish: the Rocky Reef's sea stars (replace the old seastar_* / seastar_glow).
Top-down radial sheets, 4 frames (each arm curls in turn). Stats in assets/creatures/starfish.json.

Types (3 colours each = Fishapedia group, + one rare glowing variant each):
  granulosa_star    plump, short rounded arms, a fine granular dotted skin
  reticulated_star  a thick cushion star: broad arms, a raised net of knobs in a contrast colour
  mosaic_star       slimmer arms, a mosaic of coloured plates outlined on a pale skin
  blue_star         rare, anywhere: long slender navy-blue arms (+ a glowing variant)
ai cling (creature.gd): clings to rock, lets go and drifts as it pleases, lets go when you're close.
Every one drops the Starfish Arm (rarity.SHARED_DROPS); the glowing ones also drop 5-10 biog.
"""
import math
import random

from pixelkit import Canvas, ramp
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag
from art.creatures.fauna import sheet, finish

HD_GRAIN = 0.035
EXPORT = {}
REVIEW = ["starfish_lineup", "starfish_frames"]
FRAMES = 4

TYPES = {
    # r, arm width at the base (x r), tip width, disc (x r), colours {name: (body, pattern)}, glow (body, pattern)
    "granulosa_star": dict(r=8.0, w=0.40, tip=1.4, disc=0.42,
                           cols={"salmon": ("#e88878", "#fff0dc"), "orange": ("#ec7a2a", "#ffe0a0"),
                                 "tan": ("#c4a070", "#7a5a3a")},
                           glow=("#ff5ac8", "#ffe0f8"), light="#ff7ad8"),
    "reticulated_star": dict(r=10.0, w=0.46, tip=1.8, disc=0.5,
                             cols={"red": ("#c83a2a", "#f4c040"), "orange": ("#e8862a", "#7a2a1a"),
                                   "brown": ("#8a5a34", "#e8c890")},
                             glow=("#f0b020", "#fff6c0"), light="#ffd060"),
    "mosaic_star": dict(r=8.5, w=0.32, tip=1.0, disc=0.36,
                        cols={"red": ("#f4e0c0", "#d0302a"), "orange": ("#f8e070", "#e8701a"),
                              "purple": ("#f0c8d8", "#8a3aa8")},
                        glow=("#30d8c0", "#d8fff8"), light="#6af0e0"),
    "blue_star": dict(r=11.0, w=0.20, tip=1.2, disc=0.24,
                      cols={"navy": ("#22348a", "#3a5ac0")},
                      glow=("#2a6aff", "#b0d8ff"), light="#5a9aff"),
    # Dark Caverns: only a glowing form - a big, broad-armed star lit bright cyan
    "abyssal_star": dict(r=10.5, w=0.42, tip=1.6, disc=0.46, cols={},
                         glow=("#18e0ff", "#e0ffff"), light="#40f0ff"),
}


def _arm_pts(cx, cy, a, curl, L, r, w, tip):
    pts = []
    for side in (1, -1):
        rng_ = range(9) if side == 1 else range(8, -1, -1)
        for i in rng_:
            t = i / 8
            ww = r * w * (1 - t) ** 0.8 + tip * 0.5
            aa = a + curl * t * t
            px, py = cx + math.cos(aa) * L * t, cy + math.sin(aa) * L * t
            pts.append((px + side * math.cos(aa + math.pi / 2) * ww, py + side * math.sin(aa + math.pi / 2) * ww))
    return pts


def star(f, kind, col, glow=False):
    T = TYPES[kind]
    r, w, tip, disc = T["r"], T["w"], T["tip"], T["disc"]
    bc, pc = T["glow"] if glow else T["cols"][col]
    b = ramp(f"{kind}_{col}", bc, dark=3, light=2)
    p = ramp(f"{kind}_{col}_p", pc, dark=1, light=1)
    n = int(r * 2 + 5) | 1
    cv = Canvas(n, n)
    cx = cy = n / 2 - 0.5
    ph = f / FRAMES * math.tau
    arms = []
    for k in range(5):
        a = -math.pi / 2 + k * math.tau / 5
        curl = (0.12 if kind == "reticulated_star" else 0.22) * math.sin(ph + k * 1.3)
        L = r * (0.92 + 0.08 * math.sin(ph + k * 1.3 + 1))
        arms.append((a, curl, L))
        cv.poly(_arm_pts(cx, cy, a, curl, L, r, w, tip), b[3])
    cv.ellipse(cx, cy, r * disc, r * disc, b[3])
    if kind == "reticulated_star":                          # puffed cushion: the webbing between arms
        cv.poly([(cx + math.cos(a) * L * 0.55, cy + math.sin(a) * L * 0.55) for a, _, L in arms], b[3])
    rnd = random.Random(hash((kind, col)) & 0xffff)
    em = []                                                  # pattern pixels (glow hardest)

    def at(t, a, curl, L, off=0.0):
        aa = a + curl * t * t
        x = cx + math.cos(aa) * L * t + math.cos(aa + math.pi / 2) * off
        y = cy + math.sin(aa) * L * t + math.sin(aa + math.pi / 2) * off
        return round(x), round(y)

    def put(x, y, c):
        if cv.get(x, y)[3]:
            cv.set(x, y, c)
            em.append((x, y))

    if kind == "granulosa_star":                             # granules all over, a few bigger beads
        for _ in range(int(r * r * 0.9)):
            x, y = rnd.uniform(0, n), rnd.uniform(0, n)
            if cv.get(round(x), round(y))[3]:
                cv.set(round(x), round(y), b[4] if rnd.random() < 0.6 else b[2])
        for a, curl, L in arms:
            for t in (0.35, 0.6, 0.82):
                put(*at(t, a, curl, L), p[1])
            put(*at(0.97, a, curl, L), b[1])                 # darker tip
    elif kind == "reticulated_star":                         # knobs along each arm + a net across the disc
        for a, curl, L in arms:
            for i in range(2, 9):
                put(*at(i / 9, a, curl, L), p[1] if i % 2 else p[2])
            for t in (0.3, 0.55):
                for off in (-r * w * 0.6, r * w * 0.6):
                    put(*at(t, a, curl, L, off * (1 - t)), p[1])
        for k in range(5):                                   # the net: a pentagon of knobs round the disc
            a1 = -math.pi / 2 + k * math.tau / 5 + math.pi / 5
            for s in range(3):
                aa = a1 + (s - 1) * 0.35
                put(round(cx + math.cos(aa) * r * 0.32), round(cy + math.sin(aa) * r * 0.32), p[1])
        put(round(cx), round(cy), p[2])
    elif kind == "mosaic_star":                              # coloured plates down each arm, pale seams
        for a, curl, L in arms:
            for i in range(1, 8):
                t = i / 8
                c = p[1] if i % 2 else p[0]
                for off in (-0.6, 0.6):
                    put(*at(t, a, curl, L, off * (1 - t)), c)
            put(*at(0.95, a, curl, L), p[1])
        for k in range(5):
            aa = -math.pi / 2 + k * math.tau / 5 + math.pi / 5
            put(round(cx + math.cos(aa) * r * 0.2), round(cy + math.sin(aa) * r * 0.2), p[1])
        put(round(cx), round(cy), p[1])
    else:                                                    # blue: smooth, a faint lighter line down each arm
        for a, curl, L in arms:
            for i in range(2, 9, 2):
                put(*at(i / 9, a, curl, L), p[1])
            put(*at(0.96, a, curl, L), b[4])
    cv = finish(cv)
    if glow:
        for y in range(cv.h):
            for x in range(cv.w):
                c = cv.get(x, y)
                if c[3] and sum(c[:3]) > 260:
                    cv.set(x, y, c, 0.55)
        for (x, y) in em:
            cv.set(x, y, cv.get(x, y), 1.0)
    return cv


def thornsnake(f):
    """Thornsnake starfish: a small hard disc with five long, snaking, whip-thin magenta arms that
    wave in S-curves, every arm bristling with pale thorns. 4 frames."""
    m = ramp("thornsnake", "#e02ab4", dark=3, light=2)
    th = (255, 214, 240)
    r = 12.0
    n = int(r * 2 + 5) | 1
    cv = Canvas(n, n)
    cx = cy = n / 2 - 0.5
    ph = f / FRAMES * math.tau
    thorns = []
    for k in range(5):
        a0 = -math.pi / 2 + k * math.tau / 5
        prev = (cx, cy)
        for i in range(1, 15):
            t = i / 14
            a = a0 + 0.55 * math.sin(ph + k * 1.7 + t * 4.0) * t       # snaking S-curve
            L = r * t
            x, y = cx + math.cos(a) * L, cy + math.sin(a) * L
            w = 1.6 * (1 - t) + 0.5
            cv.line(round(prev[0]), round(prev[1]), round(x), round(y), m[3])
            if w > 1.0:
                cv.ellipse(x, y, w, w, m[3])
            if i % 3 == 0:
                nx, ny = -math.sin(a), math.cos(a)
                side = 1 if i % 2 else -1
                thorns.append((round(x + nx * side * (w + 1)), round(y + ny * side * (w + 1))))
            prev = (x, y)
    cv.ellipse(cx, cy, 3.2, 3.2, m[3])
    for k in range(5):                                       # disc plates
        a = -math.pi / 2 + k * math.tau / 5 + math.pi / 5
        cv.set(round(cx + math.cos(a) * 2), round(cy + math.sin(a) * 2), m[5])
    cv.set(round(cx), round(cy), m[1])
    cv = finish(cv)
    for (x, y) in thorns:
        cv.set(x, y, th)
    return cv


NAMES = {"granulosa_star": "Granulosa starfish", "reticulated_star": "Reticulated starfish",
         "mosaic_star": "Mosaic starfish", "blue_star": "Blue starfish", "abyssal_star": "Abyssal starfish"}
LOOKS = {"granulosa_star": "plump, with short rounded arms and a fine granular skin",
         "reticulated_star": "a thick cushion star with broad arms and a raised net of knobs",
         "mosaic_star": "slim-armed, its pale skin tiled with coloured plates",
         "blue_star": "a rare deep navy-blue starfish with long slender arms that can turn up anywhere",
         "abyssal_star": "a big broad-armed starfish glowing bright cyan that lives only in the Dark Caverns"}
HABIT = ("It clings to the rocks, lets go and drifts off now and then to find a new spot, and lets go "
         "the moment you come close. Harmless.")


def _def(kind, glow):
    r = TYPES[kind]["r"]
    d = dict(biome="rocky", ai="cling", disposition="friendly", hp=int(r * 1.2), speed=7, swim_frames=FRAMES, fps=1.6,
             body=[r * 0.5, r * 0.5], shy=52)
    if glow:
        d.update(drops=[["biog", 1.0, 5, 10]], only_drops=True, glow_light=TYPES[kind]["light"])
    return d


SPECIES = {}
for _k, _T in TYPES.items():
    for _c in _T["cols"]:
        _name = _k if _k == "blue_star" else f"{_k}_{_c}"
        _d = _def(_k, False)
        if _k != "blue_star":
            _d["group"] = _k
        _d["desc"] = (f"{NAMES[_k]} ({_c}): {LOOKS[_k]}. {HABIT}" if _k != "blue_star" else
                      f"{NAMES[_k]}: {LOOKS[_k]}. {HABIT}")
        SPECIES[_name] = ((lambda f, k=_k, c=_c: star(f, k, c)), FRAMES, _d)
    _g = _def(_k, True)
    _g["desc"] = (f"Glowing {NAMES[_k].lower()}: a rare softly lit {NAMES[_k].lower()}, "
                  f"{LOOKS[_k].split(' that ')[0]}. {HABIT[:-10]} Drops 5-10 biog.")
    SPECIES[f"{_k}_glow"] = ((lambda f, k=_k: star(f, k, None, True)), FRAMES, _g)
SPECIES["thornsnake_star"] = (thornsnake, FRAMES, dict(biome="reef", ai="cling", disposition="friendly", hp=14, speed=7,
    swim_frames=FRAMES, fps=2.2, body=[4, 4], shy=52, contact_damage=10,
    desc="Thornsnake starfish: a vivid magenta starfish with five long, whip-thin snaking arms bristling with pale "
         "thorns, found in the Reef and Kelp Forest caves. It clings to the rock and lets go when you come close. "
         "Its thorns sting if you touch it (10)."))
SPECIES["blue_star"][2]["biome"] = "any"
SPECIES["blue_star_glow"][2]["biome"] = "any"
SPECIES["abyssal_star_glow"][2]["biome"] = "dark"
SPECIES["abyssal_star_glow"][2]["desc"] = ("Abyssal starfish: a big, broad-armed starfish glowing bright cyan, lighting up "
                                           "the rocks of the Dark Caverns. " + HABIT[:-10] + " Drops 5-10 biog.")

ALL = list(SPECIES)          # every starfish (rarity.SHARED_DROPS: the Starfish Arm)


def build():
    out, entries = {}, []
    for name, (fn, n, extra) in SPECIES.items():
        out[name] = sheet([fn(i) for i in range(n)])
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=n,
                            behaviour="cling", **({"drops": []} | extra)))
    write_manifest("assets/creatures/starfish.json", tag(entries))
    items = [out[k] for k in SPECIES]
    W = sum(c.w + 3 for c in items) + 4
    LH = max(c.h for c in items) + 2
    lin = Canvas(W, LH)
    x = 2
    for c in items:
        lin.paste(c, x, LH - 1 - c.h)
        x += c.w + 3
    out["starfish_lineup"] = lin
    out["starfish_frames"] = sheet([out[k] for k in ("reticulated_star_red", "mosaic_star_red", "blue_star")])
    return out
