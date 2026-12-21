"""The Narwhal King (boss, after the Dark Goliath) and its crowned calf -> narwhal_king.json.

  royal_narwhal_calf  a small white narwhal calf wearing a little gold crown. Once the Dark
                      Goliath is beaten, 1 in 4 narwhal pods has one swimming with it
                      (world._try_spawn). Killing it summons the Narwhal King (world.creature_killed).
  narwhal_king        a huge white narwhal (a little bigger than the Dark Goliath), a gold crown
                      and a long ice-blue spiral tusk. narwhal_king.gd: joust charges, zig-zag
                      rushes, homing icicles thrown from the tusk. Easier than the Voltwing.
Both are drawn from one parametric narwhal (k = size) facing right, flukes beating up and down.
"""
import math
import random

from pixelkit import Canvas, ramp
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag
from art.creatures.fauna import bend, finish, sheet
from art.creatures.arctic import body_fill

EXPORT = {}
REVIEW = ["narwhal_king_lineup"]
SWIM = 8

WHITE = ramp("royal_white", "#e4ecf2", dark=3, light=1)     # 0..4
BELLY = ramp("royal_belly", "#f6f8fa", dark=1, light=1)
TUSK = ramp("royal_tusk", "#bfe6f4", dark=2, light=2)       # 0..4, icy
GOLD = ramp("royal_gold", "#f0c040", dark=2, light=2)       # 0..4
GEM = (90, 200, 255)
SLATE = ramp("royal_slate", "#56667a", dark=2, light=1)     # the King's mottled back + scars


def narwhal(f, k, crown_k=1.0):
    W, H = int(112 * k) + 8, int(30 * k) + int(10 * k * crown_k) + 4
    cv = Canvas(W, H)
    cy = int(H - 15 * k) - 1
    ph = f / SWIM * math.tau
    x0, x1 = int(10 * k), int(76 * k)

    def rad(t):
        if t < 0.55:
            return k * (1.8 + 6.4 * (t / 0.55) ** 0.9)
        return k * 8.2 * math.sqrt(max(0.0, 1 - ((t - 0.55) / 0.45) ** 3.0))
    body_fill(cv, x0, x1, cy, rad, WHITE[2], WHITE[3], BELLY[1], hump=0.08)
    flk = 4.5 * k * math.cos(ph)
    cv.poly([(x0 + 2, cy), (x0 - 6 * k, cy - 5 * k - flk * 0.4), (x0 - 9 * k, cy - 3 * k - flk * 0.3), (x0 - 5 * k, cy),
             (x0 - 9 * k, cy + 3 * k - flk * 0.3), (x0 - 6 * k, cy + 5 * k - flk * 0.4)], WHITE[2])
    fp = 1.6 * k * math.sin(ph + 1)
    cv.poly([(64 * k, cy + 4 * k), (58 * k, cy + 9 * k + fp), (62 * k, cy + 9 * k + fp), (67 * k, cy + 5 * k)], WHITE[1])
    rnd = random.Random(9)
    for _ in range(int(40 * k * k) if k <= 1.5 else 0):      # faint pale-grey dapples on the back
        x, y = rnd.uniform(14 * k, 72 * k), rnd.uniform(cy - 8 * k, cy + 1)
        if cv.get(round(x), round(y))[3]:
            cv.set(round(x), round(y), WHITE[1] if rnd.random() < 0.5 else WHITE[4])
    if k > 1.5:                                              # the King: a dark mottled back, scarred flanks
        rk = random.Random(31)
        for _ in range(int(15 * k)):
            x = rk.uniform(16 * k, 70 * k)
            top = cy - rad((x - x0) / (x1 - x0)) + 1
            y = rk.uniform(top, cy + 2 * k)
            deep = (y - top) / max(1.0, cy + 2 * k - top)      # denser and darker high on the back
            if rk.random() < deep * 1.1:
                continue
            r = rk.choice((2, 2, 3))
            col = SLATE[1] if deep < 0.35 else SLATE[2]
            for dy in range(-r + 1, r):
                for dx in range(-r, r + 1):
                    if dx * dx * 0.6 + dy * dy * 1.3 <= r * r * 0.8 and cv.get(round(x) + dx, round(y) + dy)[3]:
                        cv.set(round(x) + dx, round(y) + dy, col)
        for x in range(int(18 * k), int(70 * k)):                 # a darker spine line
            top = round(cy - rad((x - x0) / (x1 - x0)) + 1)
            if cv.get(x, top)[3]:
                cv.set(x, top, SLATE[1])
        for (sx, sy) in ((38, -3), (42, -1), (46, 1)):           # three rake scars across the flank
            for i in range(round(6 * k)):
                X, Y = round(sx * k + i), round(cy + sy * k - i * 0.6)
                if cv.get(X, Y)[3]:
                    cv.set(X, Y, SLATE[0] if i % 3 else WHITE[4])
    bend(cv, ph, 3.2 * k, 62 * k, k=0.11 / k, power=1.6)
    cv = finish(cv)
    # spiral ice tusk, thick at the base and tapering to a bright point
    tx0, ty0, tx1, ty1 = int(74 * k), cy - k, W - 1, cy - 4 * k
    n = tx1 - tx0
    th0 = max(1.0, k * 1.7)
    for i in range(n + 1):
        x = tx0 + i
        u = i / n
        y = ty0 + (ty1 - ty0) * u
        th = max(1, round(th0 * (1.0 - u) + 0.6))
        twist = (i + 0) // max(1, int(2 * k))
        for t in range(th):
            band = (twist + t) % 2 == 0
            cv.set(x, round(y - th / 2.0 + t + 0.5), TUSK[3] if band else TUSK[1], emit=0.25)
        if u > 0.85:
            cv.set(x, round(y), TUSK[4], emit=0.7)
    ex, ey = round(70 * k), round(cy - 2 * k)
    if k > 1.5:                                          # the King: a glaring ice eye under a heavy brow
        for dx in range(-1, 3):
            cv.set(ex + dx, ey, (120, 220, 255), emit=0.9)
        cv.set(ex + 1, ey, (240, 252, 255), emit=1.0)
        for dx in range(-2, 4):                          # the brow slants down toward the snout: angry
            cv.set(ex + dx, ey - 2 + (1 if dx >= 2 else 0), SLATE[0])
            cv.set(ex + dx, ey - 1 + (1 if dx >= 3 else 0), SLATE[1])
        cv.set(ex - 1, ey + 1, SLATE[1])
    else:
        cv.set(ex, ey, (20, 26, 40))
        if k > 1:
            cv.set(ex + 1, ey, (20, 26, 40))
            cv.set(ex, ey - 1, (230, 240, 255))
    # gold crown sitting on the head: a solid band with three points and a gem
    if crown_k > 0:
        cx = round(64 * k)
        cw = max(5, round(10 * k))
        x0c = cx - cw // 2
        top = H
        for x in range(x0c, x0c + cw):
            for y in range(H):
                if cv.get(x, y)[3]:
                    top = min(top, y)
                    break
        top += 1                                        # sunk a pixel into the head
        band = max(2, round(2.2 * k))
        tall = max(3, round(4.5 * k * crown_k))
        for x in range(x0c, x0c + cw):
            for y in range(top - band, top + 1):
                cv.set(x, y, GOLD[2] if y > top - band else GOLD[3])
        for j in range(3):                              # three points
            px = x0c + round((cw - 1) * j / 2)
            hgt = tall if j == 1 else tall - max(1, round(k))
            w = max(1, round(k * 0.8))
            for y in range(top - band - hgt, top - band + 1):
                f2 = (y - (top - band - hgt)) / max(1, hgt)
                half = round(w * f2)
                for dx in range(-half, half + 1):
                    if x0c <= px + dx < x0c + cw:
                        cv.set(px + dx, y, GOLD[3] if dx <= 0 else GOLD[1], emit=0.2)
            cv.set(px, top - band - hgt, GOLD[4], emit=0.6)
        cv.set(cx, top - 1, GEM, emit=0.9)
        if k > 1:
            cv.set(cx + 1, top - 1, GEM, emit=0.9)
        for x in range(x0c, x0c + cw):
            cv.set(x, top + 1, GOLD[0])
    return cv


def build():
    out = {}
    calf = sheet([narwhal(i, 0.62, 1.4) for i in range(SWIM)])
    king = sheet([narwhal(i, 1.75, 1.0) for i in range(SWIM)])
    out["royal_narwhal_calf"] = calf
    out["narwhal_king"] = king
    EXPORT["royal_narwhal_calf"] = "game/assets/creatures/royal_narwhal_calf.png"
    EXPORT["narwhal_king"] = "game/assets/creatures/narwhal_king.png"
    entries = [
        dict(name="royal_narwhal_calf", category="creature", file="assets/creatures/royal_narwhal_calf.png", frames=SWIM,
             behaviour="pod", biome="arctic", ai="pod", disposition="passive", hp=120, speed=19, charge=80, accel=30,
             turn=1.4, damage=10, attack_range=8, attack_cooldown=1.8, anger_time=16.0, alert_range=220,
             swim_frames=SWIM, fps=3.5, body=[19, 4], body_off=-11, mouth=32, tilt=0.5, climb=0.5, flip_cd=1.2,
             behind=0.5, turn_keep=0.6, royal=True, drops=[],
             found="With 1 in 4 narwhal pods in the Arctic, once the Dark Goliath is beaten",
             desc="Royal narwhal calf: a snow-white narwhal calf wearing a little gold crown, swimming with its pod. "
                  "Harm it and its father, the Narwhal King, comes for you."),
        dict(name="narwhal_king", category="creature", file="assets/creatures/narwhal_king.png", frames=SWIM,
             behaviour="narwhal_king", ai="narwhal_king", disposition="hostile", boss=True, boss_n=5,
             title="The Narwhal King", biome="arctic", hp=6000, speed=70, charge_speed=330, charge_speed2=400,
             zig_speed=190, contact_damage=40, tusk_damage=65, icicle_damage=38, icicles=4, icicles2=6,
             icicle_speed=150, icicle_home=1.5, phase2=0.4, fps=5, body=[70, 14], tusk_len=60,
             found="Kill a crowned Royal Narwhal Calf (Arctic narwhal pods, after the Dark Goliath)",
             drops=[["giant_tusk", 1.0, 1, 1], ["royal_sea_fur", 1.0, 12, 16]], only_drops=True,
             desc="The Narwhal King: a huge white narwhal with a gold crown and a spiral tusk of solid ice, come to "
                  "avenge its calf. It fights like a jouster: it lowers its tusk, then charges straight through "
                  "where you are; it weaves left and right as it rushes in; and it flicks icicles off its tusk that "
                  "home in on you for a moment before flying straight. Its tusk hits much harder than its body. "
                  "Below 40% health it charges faster and throws more icicles."),
    ]
    write_manifest("assets/creatures/narwhal_king.json", tag(entries))
    lin = Canvas(king.w // SWIM + calf.w // SWIM + 12, king.h + 4)
    for src, x in ((king, 2), (calf, king.w // SWIM + 8)):
        fw = src.w // SWIM
        fr = Canvas(fw, src.h)
        fr.px = src.px[:, :fw].copy()
        fr.emit = src.emit[:, :fw].copy()
        lin.paste(fr, x, lin.h - 2 - src.h)
    out["narwhal_king_lineup"] = lin
    return out
