"""Rare visitors to the surface biomes -> game/assets/creatures/<name>.png + rare_visitors.json.

  sea_turtle   (creature.gd ai cruise + shell)  Beginner Reef and Kelp Forest. A green sea
               turtle the size of a sunfish, rowing slowly with its big front flippers. Passive;
               hit it and it pulls into its shell and sinks until you're 10 blocks away, then
               comes back out. Lots of health, drops nothing. Frames 0-5 swim, 6 in its shell.
  nurse_shark  (predator.gd ai cruiser + bottom)  Rocky Reef. A big tawny bottom shark with
               barbels and a long tail; idles along the seabed and only bites if you hit it.
               Frames 0-5 swim, 6-7 bite.
"""
import math

from pixelkit import Canvas, ramp, hd
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag
from art.creatures.fauna import bend, finish, sheet
from art.creatures.arctic import body_fill

HD_GRAIN = 0.035          # py draw.py --hd: material grain
EXPORT = {}
REVIEW = ["rare_visitors"]

TURTLE_SWIM = 6
NURSE_SWIM, NURSE_BITE = 6, 2


# ---------------------------------------------------------------- sea turtle
def sea_turtle(f):
    """Side view facing right: a domed olive shell of hexagonal scutes, a pale plastron edge,
    a scaly head with a hooked beak, long front flippers rowing (down-stroke, up-stroke) and
    small rear paddles. Frame 6: head and flippers drawn in, only the shell."""
    shell = ramp("turtle_shell", "#6e6a32", dark=2, light=2)
    scute = ramp("turtle_scute", "#8e7a3a", dark=2, light=2)
    skin = ramp("turtle_skin", "#6c8a5a", dark=2, light=2)
    plas = ramp("turtle_plastron", "#d8c890", dark=1, light=1)
    cv = Canvas(66, 38)
    cx, cy = 30, 19
    tucked = f == TURTLE_SWIM
    ph = (0 if tucked else f) / TURTLE_SWIM * math.tau
    stroke = math.sin(ph)
    if not tucked:                                          # far flippers (behind the shell, darker)
        fa = -0.5 + stroke * 0.9
        tip = (cx + 6 + math.cos(fa) * 4, cy + 2 + math.sin(fa + 1.2) * 15)
        cv.poly([(cx + 8, cy + 3), (cx + 13, cy + 5), tip], skin[1])
        cv.poly([(cx - 16, cy + 4), (cx - 22, cy + 8 + stroke * 2), (cx - 13, cy + 7)], skin[1])
    cv.ellipse(cx, cy, 22, 12, shell[2])                     # the carapace dome
    cv.poly([(cx - 22, cy), (cx + 22, cy), (cx + 19, cy + 6), (cx - 19, cy + 6)], plas[1])   # plastron edge
    cv.ellipse(cx, cy + 1, 22, 4, shell[1])
    for row, (yy, n, w) in enumerate(((cy - 7, 3, 8), (cy - 2, 4, 9))):   # scutes: pale centres, dark seams
        for i in range(n):
            x = cx - (n - 1) * w / 2 + i * w
            cv.ellipse(x, yy, w / 2 - 0.5, 2.6 if row == 0 else 2.9, scute[2])
            cv.ellipse(x - 0.5, yy - 0.5, w / 2 - 2.2, 1.2, scute[3])
    for i in range(9):                                       # marginal scutes along the rim
        x = cx - 19 + i * 4.8
        cv.set(round(x), cy + 3, shell[0])
    if not tucked:
        head_dy = math.sin(ph * 0.5) * 0.8
        cv.ellipse(cx + 25, cy + 1 + head_dy, 5.5, 4.2, skin[2])     # head
        cv.ellipse(cx + 20, cy + 2, 3.5, 3.4, skin[2])               # neck
        cv.poly([(cx + 29, cy + head_dy), (cx + 31.5, cy + 1.5 + head_dy), (cx + 29, cy + 3 + head_dy)], skin[1])   # beak
        for (dx, dy) in ((22, -1), (24, -2), (26, -1), (23, 2), (25, 1)):   # head scales
            cv.set(cx + dx, round(cy + dy + head_dy), skin[3])
        fa = -0.5 + stroke * 0.9                              # near front flipper: long, rowing
        root = (cx + 10, cy + 4)
        tip = (cx + 6 + math.cos(fa) * 6, cy + 4 + math.sin(fa + 1.2) * 17)
        cv.poly([root, (cx + 16, cy + 6), (tip[0] + 3, tip[1]), tip], skin[2])
        cv.line(round(root[0]), round(root[1]) + 1, round(tip[0]) + 1, round(tip[1]) - 1, skin[3])
        cv.poly([(cx - 15, cy + 5), (cx - 24, cy + 9 - stroke * 2), (cx - 19, cy + 11), (cx - 12, cy + 7)], skin[2])   # rear paddle
    else:
        cv.ellipse(cx + 20, cy + 2, 2.5, 2.2, skin[1])        # just the tip of the head showing
        cv.set(cx + 10, cy + 6, skin[1]); cv.set(cx - 14, cy + 6, skin[1])
    hd.ramp_shift(cv, scute, lambda X, Y: (X * 7 + Y * 13) % 11 == 0, 1)        # HD: lightly mottled scutes
    hd.ramp_shift(cv, skin, lambda X, Y: Y % 3 == 0 and (X + Y // 3 % 2 * 2) % 4 == 0, -1)   # skin scales
    hd.ramp_shift(cv, skin, lambda X, Y: Y % 3 == 1 and (X + Y // 3 % 2 * 2) % 4 == 1, 1)
    cv = finish(cv)
    if not tucked:
        cv.set(cx + 26, round(cy + math.sin(ph * 0.5) * 0.8), (20, 18, 16))   # eye
        hd.glint(cv, cx + 26, round(cy + math.sin(ph * 0.5) * 0.8))
    return cv


# ---------------------------------------------------------------- nurse shark
def nurse_shark(f):
    """Nurse shark: a thick tawny body, broad flat head with little barbels under the snout,
    small eyes, two rounded dorsals set far back, broad pectorals and a long tail with almost
    no lower lobe. 0-5 swim (a lazy body wave), 6-7 bite."""
    top = ramp("ns_top", "#7a5e3c", dark=2, light=2)
    side = ramp("ns_side", "#9a7a52", dark=2, light=2)
    bel = ramp("ns_belly", "#d0b890", dark=1, light=1)
    cv = Canvas(76, 26)
    cy = 15
    bite = f >= NURSE_SWIM
    ph = (f if not bite else 1) / NURSE_SWIM * math.tau
    x0, x1 = 22, 72

    def rad(t):
        if t < 0.6:
            return 1.6 + 4.8 * (t / 0.6) ** 0.8
        return 6.4 * math.sqrt(max(0.0, 1 - ((t - 0.6) / 0.4) ** 3.0))     # blunt, broad head
    body_fill(cv, x0, x1, cy, rad, top[2], side[2], bel[2], hump=0.04)
    sw = math.cos(ph)
    cv.poly([(x0 + 2, cy - 1), (2, cy - 4 - sw * 2), (4, cy - 1 - sw * 2), (x0 + 1, cy + 2)], side[1])   # long upper tail
    cv.poly([(34, cy - 5), (37, cy - 10), (41, cy - 9), (42, cy - 5)], top[1])      # first dorsal (set back)
    cv.poly([(25, cy - 3), (27, cy - 7), (30, cy - 6), (31, cy - 3)], top[1])      # second dorsal
    pf = 1.2 * math.sin(ph + 1.0)
    cv.poly([(58, cy + 3), (50, cy + 10 + pf), (55, cy + 10 + pf), (62, cy + 4)], side[1])   # broad pectoral
    cv.poly([(38, cy + 4), (34, cy + 8), (40, cy + 5)], side[1])
    for i in range(12):                                      # faint darker freckles
        cv.set(28 + i * 3 + (i % 2), cy - 2 + (i % 3), side[1])
    bend(cv, ph, 2.0, 60, k=0.07, power=1.3)
    if bite:
        gape = 2 if f == NURSE_SWIM else 4
        cv.poly([(66, cy + 3), (73, cy + 2), (72, cy + 3 + gape), (67, cy + 4 + gape * 0.5)], (80, 30, 34))
        for x in range(67, 72, 2):
            cv.set(x, cy + 3, (236, 230, 220))
    cv = finish(cv)
    cv.set(69, cy - 1, (24, 20, 18))                         # small eye
    cv.line(72, cy + 3, 72, cy + 5, top[0])                  # barbels
    cv.line(70, cy + 4, 70, cy + 6, top[0])
    return cv


SPECIES = {
    "sea_turtle": (sea_turtle, TURTLE_SWIM + 1, dict(
        biome="reef", ai="cruise", behaviour="cruise", disposition="friendly", hp=300, speed=11, shell=True,
        shell_frame=TURTLE_SWIM, shell_until=80, swim_frames=TURTLE_SWIM, fps=3, body=[20, 11], drops=[],
        only_drops=True,
        desc="Sea turtle: a big green turtle, the size of a sunfish, rowing slowly and peacefully through the Beginner "
             "Reef and the Kelp Forest. Hit it and it pulls into its shell and sinks to the bottom, and stays shut "
             "until you're 10 blocks away; then it comes back out and swims on. Very tough. Drops nothing.")),
    "nurse_shark": (nurse_shark, NURSE_SWIM + NURSE_BITE, dict(
        biome="rocky", ai="cruiser", behaviour="cruiser", disposition="passive", hp=160, speed=10, burst=70, accel=60,
        turn=2.0, attack_turn=2.6, damage=22, close=0, snap_chance=0.0, attack_range=10, attack_cooldown=1.2,
        give_up=260, chase_time=10.0, rest=8.0, bottom=True, swim_frames=NURSE_SWIM, bite_frame=NURSE_SWIM, fps=4.0,
        body=[24, 6], body_off=-1, mouth=30, climb=0.6, tilt=0.4, flip_cd=0.7, behind=0.3, turn_keep=0.6,
        drops=[["sharkfin", 0.5, 1, 1]],
        desc="Nurse shark: a big, lazy tawny shark with little barbels under its snout, idling along the Rocky Reef "
             "seabed. It never starts a fight - but hit it and it hunts you down and bites hard (22) before it "
             "settles back on the bottom.")),
}


def build():
    out, entries = {}, []
    for name, (fn, n, extra) in SPECIES.items():
        cv = sheet([fn(i) for i in range(n)])
        out[name] = cv
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=n, **extra))
    write_manifest("assets/creatures/rare_visitors.json", tag(entries))
    W = max(c.w for c in out.values()) + 4
    rv = Canvas(W, sum(c.h + 3 for c in out.values()) + 2)
    y = 2
    for c in out.values():
        rv.paste(c, 2, y)
        y += c.h + 3
    out["rare_visitors"] = rv
    return out
