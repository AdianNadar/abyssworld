"""The Narwhal King (boss, after the Dark Goliath) and its crowned calf -> narwhal_king.json.

  royal_narwhal_calf  a small white narwhal calf wearing a little gold crown. 1 in 8 narwhal pods
                      has one swimming with it (1 in 4 once the Dark Goliath is beaten)
                      (world._try_spawn). Killing it summons the Narwhal King (world.creature_killed).
  narwhal_king        a huge white narwhal (a little bigger than the Dark Goliath), a gold crown
                      and a long dark-gold plated spiral tusk. narwhal_king.gd: joust charges, zig-zag
                      rushes, three ice crystals raised round you that shoot across at you. Easier than the Voltwing.
Both are drawn from one parametric narwhal (k = size) facing right, flukes beating up and down.
"""
import math
import random

from pixelkit import Canvas, ramp, shade
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag
from art.creatures.fauna import bend, finish, sheet
from art.creatures.arctic import body_fill

EXPORT = {}
REVIEW = ["narwhal_king_lineup"]
SWIM = 8
KING_SWIM = 16                 # the King gets twice the frames: a smoother, fuller beat
TURN_ROWS = 3                  # bend rows each way: row TURN_ROWS + c, c = -3..3 (tail swung up .. down)
TURN_MAX = 16.0                # px the tail end swings at the strongest bend
TURN_PAD = 17                  # px of room above and below each frame for the swung tail
TUSK_EXTRA = 14                # extra px of the King's longer tusk (narwhal_king.gd TUSK_SHIFT = half of it)

WHITE = ramp("royal_white", "#e4ecf2", dark=3, light=1)     # 0..4
BELLY = ramp("royal_belly", "#f6f8fa", dark=1, light=1)
TUSK = ramp("royal_tusk", "#bfe6f4", dark=2, light=2)       # 0..4, icy
GOLD = ramp("royal_gold", "#f0c040", dark=2, light=2)       # 0..4
DGOLD = ramp("royal_tusk_gold", "#b07c1a", dark=3, light=2)  # 0..5, the King's darker gold-plated tusk
GEM = (90, 200, 255)
SLATE = ramp("royal_slate", "#56667a", dark=2, light=1)     # the King's mottled back + scars


def narwhal(f, k, crown_k=1.0, n=SWIM):
    king = k > 1.5
    W, H = int(112 * k) + 8 + (TUSK_EXTRA if king else 0), int(30 * k) + int(10 * k * crown_k) + 4
    cv = Canvas(W, H)
    cy = int(H - 15 * k) - 1
    ph = f / n * math.tau
    x0, x1 = int(10 * k), int(76 * k)

    def rad(t):
        if t < 0.55:
            return k * (1.8 + 6.4 * (t / 0.55) ** 0.9)
        return k * 8.2 * math.sqrt(max(0.0, 1 - ((t - 0.55) / 0.45) ** 3.0))
    if king:
        _king_body(cv, k, x0, x1, cy, rad, ph)
    else:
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
        for _ in range(int(30 * k)):
            x = rk.uniform(16 * k, 70 * k)
            top = cy - rad((x - x0) / (x1 - x0)) + 1
            y = rk.uniform(top, cy + 2 * k)
            deep = (y - top) / max(1.0, cy + 2 * k - top)      # denser and darker high on the back
            if rk.random() < deep * 0.95:
                continue
            r = rk.choice((1.4, 2.0, 2.6, 3.0))
            col = SLATE[1] if deep < 0.3 else SLATE[2]
            for dy in range(-3, 4):
                for dx in range(-3, 4):
                    if (dx * 0.8) ** 2 + (dy * 1.15) ** 2 <= r * r and cv.get(round(x) + dx, round(y) + dy)[3]:
                        cv.set(round(x) + dx, round(y) + dy, col)
        for x in range(int(18 * k), int(70 * k)):                 # a darker spine line
            top = round(cy - rad((x - x0) / (x1 - x0)) + 1)
            if cv.get(x, top)[3]:
                cv.set(x, top, SLATE[1])
        for (sx, sy) in ((34, -1), (39, 0), (44, 1)):            # three rake scars across the flank
            for i in range(round(6 * k)):
                X, Y = round(sx * k + i), round(cy + sy * k - i * 0.55)
                if cv.get(X, Y)[3]:
                    cv.set(X, Y, SLATE[0] if 1 < i < round(6 * k) - 2 else SLATE[1])
    bend(cv, ph, (3.8 if king else 3.2) * k, 62 * k, k=0.11 / k, power=1.6)
    cv = finish(cv)
    if king:
        _gold_tusk(cv, k, cy, W)
    else:
        _ice_tusk(cv, k, cy, W)
    _face(cv, k, cy, H, crown_k)
    return cv


def _king_body(cv, k, x0, x1, cy, rad, ph):
    """The King's body, drawn with care: lit from above (a bright rim along the back, white flanks,
    a shadowed underside, dithered between bands), a rounded melon, crescent tail flukes with a
    notch (the far lobe darker) beating with the swim phase, a shaped flipper and a mouth line."""
    hump = 0.08
    bands = ((0.09, WHITE[4]), (0.62, WHITE[3]), (0.78, BELLY[1]), (0.88, WHITE[3]), (0.95, WHITE[2]), (2.0, WHITE[1]))
    for x in range(x0, x1 + 1):
        t = (x - x0) / max(1, x1 - x0)
        r = rad(t)
        if r <= 0.2:
            continue
        up = r * (1 + hump * math.sin(t * math.pi))
        if t > 0.86:                                     # the melon: a rounder forehead
            up *= 1.0 + 0.08 * math.sin((t - 0.86) / 0.14 * math.pi)
        top, bot = cy - up, cy + r
        for y in range(int(round(top)), int(round(bot)) + 1):
            v = (y - top) / max(1.0, bot - top)
            for i, (edge, col) in enumerate(bands):
                if v < edge:
                    # checker-dither the last 0.04 of each band into the next one
                    if i >= 3 and i + 1 < len(bands) and v > edge - 0.04 and (x + y) % 2 == 0:
                        col = bands[i + 1][1]
                    cv.set(x, y, col)
                    break
    # tail flukes: two crescent lobes off a slim stock, beating up and down
    flk = 5.5 * k * math.cos(ph)
    sx, sy = x0 + 3, cy
    for lobe, col, rim in ((1, WHITE[2], WHITE[3]), (-1, WHITE[3], WHITE[4])):   # far lobe first, darker
        tip = (x0 - 13 * k, cy - lobe * 7.5 * k - flk * 0.6)
        back = (x0 - 8 * k, cy - lobe * 2.0 * k - flk * 0.3)           # the notch side
        lead = (x0 - 3 * k, cy - lobe * 4.5 * k - flk * 0.35)          # the leading edge bulges out
        cv.poly([(sx, sy - lobe * 1.5), lead, tip, back, (x0 - 3 * k, cy - flk * 0.2)], col)
        cv.line(round(sx), round(sy - lobe * 1.5), round(lead[0]), round(lead[1]), rim)
        cv.line(round(lead[0]), round(lead[1]), round(tip[0]), round(tip[1]), rim)
    # flipper: a rounded paddle, lit leading edge, dark trailing edge
    fp = 1.8 * k * math.sin(ph + 1)
    root = (63 * k, cy + 4 * k)
    pts = [root, (66 * k, cy + 5.5 * k), (63 * k, cy + 9 * k + fp), (59 * k, cy + 10.5 * k + fp),
           (57.5 * k, cy + 9.5 * k + fp), (59 * k, cy + 6 * k)]
    cv.poly(pts, WHITE[2])
    cv.line(round(pts[1][0]), round(pts[1][1]), round(pts[2][0]), round(pts[2][1]), WHITE[4])
    cv.line(round(pts[3][0]), round(pts[3][1]), round(pts[5][0]), round(pts[5][1]), WHITE[1])
    # mouth: a short downturned line under the snout
    for i in range(round(5 * k)):
        x = round(76 * k - i)
        cv.set(x, round(cy + 2.2 * k + i * 0.18), WHITE[0])


def _gold_tusk(cv, k, cy, W):
    """The King's tusk: long, thick and plated in dark gold, a deep spiral groove running round it,
    a lit ridge along the top, an outline so it reads bold, a gold collar at the lip, a bright tip."""
    tx0, ty0, tx1, ty1 = int(72 * k), cy - k, W - 2, cy - 5 * k
    n = tx1 - tx0
    th0 = k * 3.0
    for i in range(n + 1):
        x = tx0 + i
        u = i / n
        y = ty0 + (ty1 - ty0) * u
        th = max(1, round(th0 * (1.0 - u) ** 0.8 + 0.7))
        y0 = round(y - th / 2.0 + 0.5)
        cv.set(x, y0 - 1, DGOLD[0])                     # outline above and below
        cv.set(x, y0 + th, DGOLD[0])
        for t in range(th):
            v = (t + 0.5) / th                          # 0 top .. 1 bottom
            groove = (i * 0.55 - t * 1.1) % 4.0 < 1.0   # a diagonal spiral groove
            col = DGOLD[3] if v < 0.35 else DGOLD[2] if v < 0.7 else DGOLD[1]
            if groove:
                col = DGOLD[0] if v > 0.4 else DGOLD[1]
            elif t == 0 and th > 2:
                col = DGOLD[4]                          # lit ridge
            cv.set(x, y0 + t, col, emit=0.15)
        if not (i * 0.55) % 4.0 < 1.0 and i % 4 == 1 and th > 2:
            cv.set(x, y0 + 1, DGOLD[5], emit=0.5)       # glints on the plating
        if u > 0.9:
            cv.set(x, round(y), DGOLD[5], emit=0.8)
    cv.set(tx1 + 1, round(ty1), (255, 244, 200), emit=1.0)
    for dx in range(3):                                 # gold collar ring where the tusk leaves the lip
        x = tx0 + dx
        for yy in range(round(ty0 - th0 / 2) - 2, round(ty0 + th0 / 2) + 2):
            cv.set(x, yy, GOLD[3] if dx == 1 else GOLD[1], emit=0.2)
    cv.set(tx0 + 1, round(ty0), GEM, emit=0.9)


def _ice_tusk(cv, k, cy, W):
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


def _face(cv, k, cy, H, crown_k):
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


def curve(cv, c, pivot):
    """A turn pose: every column behind `pivot` (the head) shifts by c/TURN_ROWS * TURN_MAX px,
    growing toward the tail, so the body arcs like a swimming tail; the head and tusk stay put.
    The canvas gets TURN_PAD px of room above and below."""
    out = Canvas(cv.w, cv.h + 2 * TURN_PAD)
    out.paste(cv, 0, TURN_PAD)
    if c == 0:
        return out
    px, em = out.px.copy(), out.emit.copy()
    out.px[:] = 0
    out.emit[:] = 0
    h = out.h
    for x in range(out.w):
        t = min(1.0, max(0.0, (pivot - x) / pivot))
        dy = int(round(c / TURN_ROWS * TURN_MAX * t ** 1.7))
        for a, b in ((out.px, px), (out.emit, em)):
            if dy > 0:
                a[dy:, x] = b[:h - dy, x]
            elif dy < 0:
                a[:h + dy, x] = b[-dy:, x]
            else:
                a[:, x] = b[:, x]
    return out


def grid(rows):
    """Stack equal-sized row sheets into one sheet."""
    cv = Canvas(rows[0].w, sum(r.h for r in rows))
    y = 0
    for r in rows:
        cv.px[y:y + r.h] = r.px
        cv.emit[y:y + r.h] = r.emit
        y += r.h
    return cv


CRYSTAL_S = 44                 # the King's ice crystals: frame size, 32 angles (narwhal_king.gd)
CRYSTAL_ANGLES = 32
ICE = ramp("king_ice", "#8fd8f4", dark=3, light=3)          # 0..6


def crystal_sheet():
    """The King's thrown ice crystal: a long faceted spike with two short side spikes at its base,
    a white core and frost flecks behind, drawn pointing at each of 32 angles."""
    S = CRYSTAL_S
    out = Canvas(S * CRYSTAL_ANGLES, S)
    for i in range(CRYSTAL_ANGLES):
        cv = Canvas(S, S)
        a = i / CRYSTAL_ANGLES * math.tau
        ca, sa = math.cos(a), math.sin(a)

        def m(x, y):
            return S / 2 + ca * x - sa * y, S / 2 + sa * x + ca * y

        def poly(pts, col, emit=0.0):
            cv.poly([m(x, y) for x, y in pts], col, emit=emit)
        poly([(-9, -3), (-15, -9), (-4, -5)], ICE[2], 0.2)            # side spikes, swept back
        poly([(-9, 3), (-15, 9), (-4, 5)], ICE[1], 0.2)
        poly([(-13, 0), (-6, -5.5), (18, 0), (-6, 5.5)], ICE[3], 0.3)  # the main spike
        poly([(-13, 0), (-6, -5.5), (18, 0)], ICE[5], 0.4)             # lit upper facet
        poly([(-6, -5.5), (0, -3), (18, 0)], ICE[6], 0.5)
        for t in range(-8, 14):                                        # white core
            X, Y = m(t, 0.5)
            cv.set(round(X), round(Y), (255, 255, 255), emit=1.0)
        for x, y in ((-18, -3), (-20, 2), (-17, 5)):                  # frost flecks
            X, Y = m(x, y)
            cv.set(round(X), round(Y), ICE[5], emit=0.6)
        shade.light(cv, (-1, -1), hi=1, lo=1)
        o = shade.outline(cv, darken=3)
        f = Canvas(S, S)
        f.paste(o, -(o.w - S) // 2, -(o.h - S) // 2)
        out.paste(f, i * S, 0)
    return out


def build():
    out = {}
    calf = sheet([narwhal(i, 0.62, 1.4) for i in range(SWIM)])
    kf = [narwhal(i, 1.75, 1.0, KING_SWIM) for i in range(KING_SWIM)]
    pivot = round(70 * 1.75)
    king_rows = [sheet([curve(f, c, pivot) for f in kf]) for c in range(-TURN_ROWS, TURN_ROWS + 1)]
    king = grid(king_rows)
    out["royal_narwhal_calf"] = calf
    out["narwhal_king"] = king
    out["narwhal_king_crystal"] = crystal_sheet()
    out["baby_narwhal_ally"] = sheet([narwhal(i, 0.42, 0.0) for i in range(SWIM)])   # Baby Narwhal ally (ally.gd)
    EXPORT["baby_narwhal_ally"] = "game/assets/creatures/baby_narwhal_ally.png"
    EXPORT["narwhal_king_crystal"] = "game/assets/creatures/narwhal_king_crystal.png"
    EXPORT["royal_narwhal_calf"] = "game/assets/creatures/royal_narwhal_calf.png"
    EXPORT["narwhal_king"] = "game/assets/creatures/narwhal_king.png"
    entries = [
        dict(name="royal_narwhal_calf", category="creature", file="assets/creatures/royal_narwhal_calf.png", frames=SWIM,
             behaviour="pod", biome="arctic", ai="pod", disposition="passive", hp=120, speed=19, charge=80, accel=30,
             turn=1.4, damage=10, attack_range=8, attack_cooldown=1.8, anger_time=16.0, alert_range=220,
             swim_frames=SWIM, fps=3.5, body=[19, 4], body_off=-11, mouth=32, tilt=0.5, climb=0.5, flip_cd=1.2,
             behind=0.5, turn_keep=0.6, royal=True, drops=[],
             found="With 1 in 8 narwhal pods in the Arctic (1 in 4 once the Dark Goliath is beaten)",
             desc="Royal narwhal calf: a snow-white narwhal calf wearing a little gold crown, swimming with its pod. "
                  "Harm it and its father, the Narwhal King, comes for you."),
        dict(name="narwhal_king", category="creature", file="assets/creatures/narwhal_king.png", frames=KING_SWIM, vframes=2 * TURN_ROWS + 1,
             behaviour="narwhal_king", ai="narwhal_king", disposition="hostile", boss=True, boss_n=5,
             title="The Narwhal King", biome="arctic", hp=6000, speed=70, charge_speed=330, charge_speed2=400,
             zig_speed=190, contact_damage=40, tusk_damage=65, icicle_damage=38, icicles=3,
             icicle_speed=280, crystal_dist=150, crystal_form=0.85, phase2=0.4, fps=10, body=[70, 14], tusk_len=60,
             found="Kill a crowned Royal Narwhal Calf (Arctic narwhal pods, after the Dark Goliath)",
             drops=[["giant_tusk", 1.0, 1, 1], ["royal_sea_fur", 1.0, 12, 16], ["antifreeze", 1.0, 5, 5],
                    ["narwhal_crown", 0.1, 1, 1], ["baby_narwhal", 0.25, 1, 1]], only_drops=True,
             desc="The Narwhal King: a huge white narwhal with a gold crown and a long spiral tusk plated in dark gold, come to "
                  "avenge its calf. It fights like a jouster: it lowers its tusk, then charges straight through "
                  "where you are; it weaves left and right as it rushes in; and it raises three great ice crystals out of the "
                  "water around you that, one after another, shoot across at you on a slant. Its tusk hits much harder than its body. "
                  "Below 40% health it charges faster and its crystals form and fly faster."),
    ]
    write_manifest("assets/creatures/narwhal_king.json", tag(entries))
    lin = Canvas(king.w // KING_SWIM * 3 + calf.w // SWIM + 20, king_rows[0].h + 4)
    for src, x, nf in ((king_rows[0], 2, KING_SWIM), (king_rows[TURN_ROWS], king.w // KING_SWIM + 6, KING_SWIM),
                       (king_rows[-1], 2 * (king.w // KING_SWIM) + 10, KING_SWIM),
                       (calf, 3 * (king.w // KING_SWIM) + 16, SWIM)):
        fw = src.w // nf
        fr = Canvas(fw, src.h)
        fr.px = src.px[:, :fw].copy()
        fr.emit = src.emit[:, :fw].copy()
        lin.paste(fr, x, lin.h - 2 - src.h)
    out["narwhal_king_lineup"] = lin
    return out
