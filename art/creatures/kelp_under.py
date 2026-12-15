"""Kelp Forest underground wildlife -> game/assets/creatures/<name>.png + kelp_under.json.

Sheets face right; frames side by side. Behaviour in game:
  shoal     kelp bass     (predator.gd)  groups of 2-3 cruising the bubble caves; hit one, they all bite
  school    greenling     (fish_school.gd) little mottled fish hiding among the plants
  crawler   sea cucumber  (creature.gd)  inches along the cave floors; drops a cucumber
  ambusher  moss monster  (predator.gd)  a bass-sized, weed-covered fish hiding in the vegetation;
                                         slow, but lunges at you when you come by
"""
import math
import random

from pixelkit import Canvas, ramp
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag

from art.creatures.fauna import bend, finish, sheet, EYE
from art.creatures.arctic import body_fill
from art.creatures.reef_under import small_fish

EXPORT = {}
REVIEW = ["kelp_under_lineup"]
K = dict(biome="kelp")


# ---------------------------------------------------------------- kelp bass
BASS_SWIM = 4


def kelp_bass(f):
    """Kelp bass: a sturdy olive-brown bass with pale square blotches along its back, a
    spiny dorsal and a big mouth. 0-3 swim, 4 bite."""
    top = ramp("kb_top", "#5a5a2c", dark=2, light=2)
    side = ramp("kb_side", "#8a7a44", dark=2, light=2)
    bel = ramp("kb_belly", "#d4c890", dark=1, light=1)
    blot = (214, 206, 160)
    cv = Canvas(26, 12)
    cy = 6
    bite = f == BASS_SWIM
    ph = (f if not bite else 0) / BASS_SWIM * math.tau
    x0, x1 = 5, 24

    def rad(t):
        return 1.4 + 3.3 * math.sin(min(1.0, t * 1.15) * math.pi * 0.62) if t < 0.85 else 4.0 - (t - 0.85) * 14
    body_fill(cv, x0, x1, cy, rad, top[2], side[2], bel[1], hump=0.1)
    for i in range(6):                                          # spiny dorsal
        cv.set(9 + i * 2, cy - 5, top[1]); cv.set(9 + i * 2, cy - 6 + i % 2, top[1])
    for bx in (9, 13, 17):                                      # pale blotches
        cv.set(bx, cy - 2, blot); cv.set(bx + 1, cy - 2, blot); cv.set(bx, cy - 1, blot)
    t = math.cos(ph)
    cv.poly([(x0 + 1, cy - 1), (0, cy - 4 + t), (1.5, cy), (0, cy + 4 + t), (x0 + 1, cy + 1)], side[1])
    cv.poly([(16, cy + 2), (13, cy + 5 + math.sin(ph)), (17, cy + 4)], side[1])
    bend(cv, ph, 0.9, 17, k=0.3)
    cv = finish(cv)
    if bite:
        cv.line(22, cy + 1, 25, cy + 2, (60, 20, 26)); cv.set(24, cy + 1, (60, 20, 26))
    else:
        cv.line(22, cy + 1, 24, cy + 1, (60, 40, 30))
    cv.set(21, cy - 2, EYE)
    return cv


# ---------------------------------------------------------------- greenling
def greenling(f):
    """Kelp greenling: a small mottled fish, green-brown with rusty spots."""
    cv = small_fish(f, ramp("greenling", "#6a8a3a", dark=2, light=2), (120, 90, 40), band=(150, 80, 40))
    rnd = random.Random(7 + f)
    for _ in range(3):
        x, y = rnd.randint(3, 6), rnd.randint(2, 4)
        if cv.get(x, y)[3]:
            cv.set(x, y, (170, 90, 40))
    return cv


# ---------------------------------------------------------------- sea cucumber
def cucumber(f, design):
    """Neon sea cucumber: a fat, glowing neon-green body with a little crown of feeding
    tentacles. design "stripe": dark bands across the body with bright neon rims;
    "dots": deep green speckled with bright neon dots. 0-1 creep (bunch and stretch)."""
    b = ramp("cuke_neon", "#3cf060", dark=3, light=2)
    neon = (170, 255, 120)
    deep = (20, 90, 40)
    cv = Canvas(18, 8)
    L = 6.4 if f == 0 else 7.2
    h = 2.8 if f == 0 else 2.4
    cv.ellipse(8.5, 5, L, h, b[2], emit=0.35)
    cv.rect(2, 6, 15, 7, b[1])                                  # the flat sole
    if design == "stripe":
        for x in range(4, 15, 3):
            for y in range(2, 7):
                if cv.get(x, y)[3]:
                    cv.set(x, y, deep)
                    if cv.get(x + 1, y)[3]:
                        cv.set(x + 1, y, neon, emit=0.9)
    else:
        rnd = random.Random(5)
        for x in range(3, 15):
            for y in range(2, 7):
                if cv.get(x, y)[3] and y < 6:
                    cv.set(x, y, deep)
        for _ in range(12):
            x, y = rnd.randint(3, 14), rnd.randint(2, 5)
            if cv.get(x, y)[3]:
                cv.set(x, y, neon, emit=1.0)
    for i, dx in enumerate((0, 1, 2)):                          # feeding tentacles
        cv.set(15 + dx, 3 + (i + f) % 2, neon, emit=0.8)
    return finish(cv)


# ---------------------------------------------------------------- moss monster
MOSS_SWIM = 4


def moss_monster(f):
    """Moss monster: a bass-sized, lumpy fish so overgrown with moss and weed it looks like a
    piece of the cave. Fronds trail from its back and chin; a wide mouth, pale glaring eye.
    0-3 swim, 4 lunge (fronds swept back), 5 bite."""
    top = ramp("mm_top", "#2e4a22", dark=2, light=2)
    side = ramp("mm_side", "#4a6a2c", dark=2, light=2)
    bel = ramp("mm_belly", "#6a7a3a", dark=1, light=1)
    weed = ramp("mm_weed", "#7aa834", dark=2, light=2)
    cv = Canvas(30, 16)
    cy = 9
    lunge = f >= MOSS_SWIM
    ph = (f if not lunge else 1) / MOSS_SWIM * math.tau
    x0, x1 = 5, 27

    def rad(t):
        return 1.6 + 4.4 * math.sin(min(1.0, t * 1.1) * math.pi * 0.6) if t < 0.85 else 5.4 - (t - 0.85) * 18
    body_fill(cv, x0, x1, cy, rad, top[2], side[2], bel[1], hump=0.14)
    rnd = random.Random(21)
    for _ in range(40):                                         # moss lumps
        x, y = rnd.randint(6, 25), rnd.randint(cy - 5, cy + 3)
        if cv.get(x, y)[3]:
            cv.set(x, y, top[1] if rnd.random() < 0.5 else weed[1])
    sweep = 2.5 if lunge else 0.0
    for i, bx in enumerate((8, 12, 16, 20)):                   # weed fronds off the back
        sw = math.sin(ph + i) * 1.2
        for s in range(3 + i % 2):
            cv.set(round(bx - s * 0.6 - sweep * s / 3 + sw * s / 3), cy - 6 - s, weed[2 if s % 2 else 3])
    for s in range(3):                                          # chin barbel
        cv.set(24 - s, cy + 4 + s, weed[2])
    t = math.cos(ph)
    cv.poly([(x0 + 1, cy - 1), (0, cy - 5 + t), (2, cy), (0, cy + 5 + t), (x0 + 1, cy + 2)], side[1])
    bend(cv, ph, 1.1, 20, k=0.25)
    cv = finish(cv)
    if f == MOSS_SWIM + 1:
        cv.poly([(23, cy + 1), (29, cy - 1), (29, cy + 4), (23, cy + 3)], (70, 20, 26))
        for x in (24, 26, 28):
            cv.set(x, cy, (230, 226, 200)); cv.set(x, cy + 3, (230, 226, 200))
    else:
        cv.line(23, cy + 2, 28, cy + 1, (30, 20, 20))
    cv.set(24, cy - 2, (230, 220, 140)); cv.set(25, cy - 2, EYE)
    return cv


SPECIES = {
    "kelp_bass": (kelp_bass, BASS_SWIM + 1, dict(K, ai="shoal", disposition="passive", hp=30, speed=16, burst=70,
                  accel=150, turn=4.0, damage=9, attack_range=8, attack_cooldown=1.2, anger_time=10.0, alert_range=110,
                  swim_frames=BASS_SWIM, bite_frame=BASS_SWIM, fps=5.0, body=[8, 4], body_off=0, mouth=11, climb=0.9,
                  tilt=0.8, flip_cd=0.2, behind=0.15, turn_keep=0.8, pack=[2, 3], drops=[],
                  desc="Kelp bass: sturdy olive-brown bass with pale blotches, cruising the Kelp Forest's underground "
                       "caves in groups of 2-3. Leave them be - hit one and the group turns on you.")),
    "greenling": (greenling, 2, dict(K, ai="school", disposition="friendly", hp=4,
                  school={"count": [3, 6], "speed": 9, "jitter": 1.2, "span": [40, 26]}, drops=[],
                  desc="Greenling: little mottled green-brown fish hiding among the plants of the kelp caves.")),
    "sea_cucumber_stripe": ((lambda f: cucumber(f, "stripe")), 2, dict(K, ai="crawler", temper="patrol", disposition="friendly", hp=18, speed=2.5,
                     ground=True, drops=[["cucumber", 1.0, 1, 1]], only_drops=True, group="sea_cucumber",
                     desc="Sea cucumber (striped): a fat neon-green cucumber with dark bands and glowing rims, inching "
                          "along the kelp-cave floors. Drops a cucumber.")),
    "sea_cucumber_dots": ((lambda f: cucumber(f, "dots")), 2, dict(K, ai="crawler", temper="patrol", disposition="friendly", hp=18, speed=2.5,
                     ground=True, drops=[["cucumber", 1.0, 1, 1]], only_drops=True, group="sea_cucumber",
                     desc="Sea cucumber (dotted): a deep green cucumber speckled with glowing neon dots, inching along "
                          "the kelp-cave floors. Drops a cucumber.")),
    "moss_monster": (moss_monster, MOSS_SWIM + 2, dict(K, ai="ambusher", disposition="hostile", hp=120, speed=6,
                     burst=120, accel=200, turn=2.4, damage=24, sight=165, pack=[1, 3], attack_range=10, attack_cooldown=1.6,
                     swim_frames=MOSS_SWIM, dash_frame=MOSS_SWIM, bite_frame=MOSS_SWIM + 1, fps=3.0, body=[10, 5],
                     body_off=0, mouth=14, climb=0.8, tilt=0.6, flip_cd=0.5, behind=0.3, turn_keep=0.5, drops=[["algae", 1.0, 2, 3]],
                     desc="Moss monster: a bass-sized fish so overgrown with moss and weed that it vanishes into the "
                          "vegetation. Slow, but aggressive: it spots you from far off, lunges out of the weed and bites, and comes again quickly. "
                          "At night they leave the caves and lurk in the kelp forest above.")),
}


def build():
    out, entries = {}, []
    for name, (fn, n, extra) in SPECIES.items():
        frames = [fn(i) for i in range(n)]
        cv = sheet(frames)
        out[name] = cv
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=n,
                            behaviour=extra["ai"], **extra))
    write_manifest("assets/creatures/kelp_under.json", tag(entries))
    keys = list(SPECIES)
    W = sum(out[k].w // SPECIES[k][1] + 4 for k in keys) + 4
    LH = max(out[k].h for k in keys) + 2
    lin = Canvas(W, LH)
    x = 2
    for k in keys:
        c = out[k]
        fw = c.w // SPECIES[k][1]
        fr = Canvas(fw, c.h)
        fr.px = c.px[:, :fw].copy()
        fr.emit = c.emit[:, :fw].copy()
        lin.paste(fr, x, LH - 1 - c.h)
        x += fw + 4
    out["kelp_under_lineup"] = lin
    return out
