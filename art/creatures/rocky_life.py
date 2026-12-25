"""Rocky Reef: the blue-ringed octopus (rare, very dangerous). Surface + underground.

A small octopus, about 2 blocks tall, sandy yellow-tan with brown blotches and blue rings. It walks
the rock on curling arms and is harmless unless you come close: then its rings flash electric blue
(the warning), it creeps after you, rears up and strikes with a venomous bite.

Frames (side view, facing right, standing on the floor):
  0-5  walking / idle: the arms curl and uncurl in a travelling wave, stepping it along, the mantle
       breathes, the rings are dull
  6-7  angry: the body flushes brighter, the rings flash vivid blue and glow (6 / 7 alternate)
  8    wind-up: rears up, mantle raised, arms bunched under it
  9    strike: thrown forward, arms spread out in front
creature.gd crawler temper "mantis" (`angry_frames`, `walk_frames`, `venom`).
Stats in assets/creatures/rocky_life.json. No drops of its own.
"""
import math

from pixelkit import Canvas, ramp, hd
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag
from art.creatures.fauna import sheet, finish

HD_GRAIN = 0.03
EXPORT = {}
REVIEW = ["rocky_life_frames"]
WALK = 6
FRAMES = WALK + 4
EYE_D = (14, 12, 16)


def R(name, hexc, d=2, l=2):
    return ramp(name, hexc, dark=d, light=l)


BODY = R("bro_body", "#d2a85a", 2, 2)
HOT = R("bro_hot", "#f0cc58", 2, 2)          # flushed when angry
BLOT = R("bro_blot", "#8a6430", 2, 1)
RING_DIM = (96, 120, 150)
RING_HOT = (70, 200, 255)
RING_CORE = (40, 26, 20)


def _arm(cv, base, ang, length, curl, col, dark, rings, ring_col, emit, floor):
    """One arm: a tapering curve from the base, bending more toward the tip so it curls; where it
    meets the floor it runs along it (arms lie on the rock)."""
    x, y = base
    pts = []
    steps = max(10, int(length * 3))
    a = ang
    for s_ in range(steps + 1):
        t = s_ / steps
        a = ang + curl * t ** 2.0
        nx, ny = x + math.cos(a) * length / steps, y + math.sin(a) * length / steps
        if ny > floor:                                   # along the floor, then the tip curls up
            ny = floor
            nx = x + (1 if math.cos(a) >= 0 else -1) * length / steps
        x, y = nx, ny
        pts.append((x, y, t))
    for x, y, t in pts:
        X, Y = int(round(x)), int(round(y))
        cv.set(X, Y, col)
        if t < 0.35:                                     # thick near the body
            cv.set(X, Y - 1, col)
        elif t < 0.6:
            cv.set(X, Y - 1, dark) if not cv.get(X, Y - 1)[3] else None
    if rings:
        for x, y, t in pts[3::5]:
            if t < 0.8:
                cv.set(int(round(x)), int(round(y)), ring_col, emit)
    return pts


def octopus(f):
    W, H = 26, 19
    cv = Canvas(W, H)
    floor = H - 2
    walk = f < WALK
    angry = f in (WALK, WALK + 1)
    wind = f == WALK + 2
    strike = f == WALK + 3
    ph = (f / WALK if walk else 0.25) * math.tau
    body = HOT if (angry or wind or strike) else BODY
    flash = f == WALK + 1 or wind or strike
    ring_col = RING_HOT if (angry or wind or strike) else RING_DIM
    emit = (1.0 if flash else 0.75) if ring_col == RING_HOT else None

    # mantle placement: sits on its arms; rears up for the wind-up, thrown forward on the strike
    breathe = 0.3 * math.sin(ph * 2) if walk else 0.0
    mx, my = 12.0, 7.0
    if wind:
        mx, my = 11.0, 4.8
    if strike:
        mx, my = 15.0, 8.4
    if walk:
        mx += 0.5 * math.sin(ph)                   # sways as it steps
    hx, hy = mx + 1.4, my + 3.6                    # head (eyes) under the front of the mantle
    base_y = hy + 1.2

    # --- arms: splayed out sideways over the rock, tips curling up; walking lifts alternate arms
    if strike:
        angs = [-0.25, 0.1, 0.5, 0.9, 1.5, 2.4]   # flung forward
        lens = [11, 10.5, 10, 9, 8, 7]
        curls = [1.4, 1.6, 1.4, 1.2, 0.8, -1.2]
    elif wind:
        angs = [0.9, 1.2, 1.45, 1.7, 1.95, 2.25]  # bunched under it, lifting it up
        lens = [9, 9.5, 10, 10, 9.5, 9]
        curls = [-1.4, -1.0, -0.4, 0.4, 1.0, 1.4]
    else:
        angs, lens, curls = [], [], []
        for i in range(6):
            side = 1 if i >= 3 else -1
            lift = max(0.0, math.sin(ph - i * 1.05 + (0 if i % 2 else math.pi)))   # alternate pairs step
            angs.append([0.35, 0.8, 1.25, 1.9, 2.35, 2.8][5 - i] - side * 0.25 * lift)
            lens.append(9.5 - abs(i - 2.5) * 0.3 - 1.6 * lift)
            curls.append(-side * (1.6 + 1.2 * lift))
    order = [1, 4, 0, 5, 2, 3]
    for n, i in enumerate(order):
        back = n < 2
        col = body[1] if back else body[2]
        dark = body[0] if back else body[1]
        bx = hx + (i - 2.5) * 0.7
        _arm(cv, (bx, base_y), angs[i], lens[i], curls[i], col, dark, not back, ring_col, emit, floor)

    # --- mantle: a bulb leaning back, the head with its eyes under the front of it
    rx, ry = 4.0 + breathe * 0.3, 3.8 + breathe
    cv.ellipse(mx - 0.4, my, rx, ry, body[2])
    cv.ellipse(hx, hy, 2.8, 2.0, body[2])
    cv.ellipse(mx - 1.4, my - 1.4, rx * 0.5, ry * 0.42, body[3])     # light on top
    for dx, dy in ((-2, -2), (1, -3), (2, 1), (-3, 1)):              # brown blotches
        x, y = int(round(mx + dx)), int(round(my + dy))
        if cv.get(x, y)[3]:
            cv.set(x, y, BLOT[1])
    hd.soft_light(cv)
    cv = finish(cv, light=False)

    # --- rings on the mantle (after the outline: crisp). Dull blue-grey, or flashing electric blue.
    for dx, dy in ((-2.6, -0.8), (0.6, -2.2), (2.0, 0.8), (-0.8, 1.8)):
        x, y = int(round(mx + dx)), int(round(my + dy))
        if not cv.get(x, y)[3]:
            continue
        cv.set(x, y, RING_CORE)
        for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            if cv.get(x + ox, y + oy)[3]:
                cv.set(x + ox, y + oy, ring_col, emit)
    # --- eye: a slit pupil in a gold eye, on the side of the head
    ex, ey = int(round(hx + 1.0)), int(round(hy - 0.6))
    cv.set(ex, ey, (230, 200, 110)); cv.set(ex + 1, ey, (230, 200, 110))
    cv.set(ex, ey, EYE_D)
    cv.set(ex + 1, ey - 1, body[1])                                   # brow bump
    return cv


SPECIES = {
    "blue_ringed_octopus": (octopus, FRAMES, dict(biome="rocky", ai="crawler", temper="mantis", side_view=True,
                            disposition="hostile", hp=60, speed=9, notice=44, strike_range=20, strike_damage=75,
                            venom=6.0, wind_up=0.3, attack_cooldown=2.0, walk_frames=WALK, angry_frames=[WALK, WALK + 1],
                            wind_frame=WALK + 2, strike_frame=WALK + 3, body=[8, 7], glow_light="#46c8ff",
                            drops=[],
                            desc="Blue-ringed octopus: a small sandy-yellow octopus with blue rings, walking the Rocky "
                                 "Reef on curling arms, above and below. Leave it be and it leaves you be - but come "
                                 "close and its rings flash electric blue, it creeps after you and strikes with a "
                                 "venomous bite (75 + venom). Rare, and one of the deadliest things on the reef.")),
}


def build():
    out, entries = {}, []
    for name, (fn, n, extra) in SPECIES.items():
        cv = sheet([fn(i) for i in range(n)])
        out[name] = cv
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=n,
                            behaviour="crawler", **extra))
    write_manifest("assets/creatures/rocky_life.json", tag(entries))
    out["rocky_life_frames"] = out["blue_ringed_octopus"]
    return out
