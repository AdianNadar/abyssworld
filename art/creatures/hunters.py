"""New aggressive fish (not placed in spawns.txt yet: the user will say where).

  midshipman        Kelp Garden trio   buried in the sand with only its eyes up (frame 0); lunges out,
                                       mouth wide, rows of glowing belly dots (frame 1). creature.gd
                                       ai ambush + def `buried_rest`
  mangrove_snapper  Kelp Garden trio   big orange-grey snapper with a dark eye stripe and fangs; roams in
                                       loose groups and chases you down (creature.gd ai "")
  fangtooth         night (all biomes) the future midnight snapper replacement: a classic brown deep-sea
                                       fangtooth, huge head and fangs, medium sized, chases relentlessly
(The third Kelp Garden fish is the existing giant sea bass, which now bites when you're right up
against it: def snap_range / snap_damage in fauna.py.)
Sheets face right. Stats in assets/creatures/hunters.json. No drops of their own (every fish gets
fish guts and anything with a glow sheet biog, in game_state.gd).
"""
import math

from pixelkit import Canvas, ramp, hd
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag
from art.creatures.fauna import sheet, bend, finish, SWIM

HD_GRAIN = 0.035
EXPORT = {}
REVIEW = ["hunters_lineup"]
EYE_D = (16, 14, 20)
TOOTH = (238, 232, 214)


def ln(cv, x0, y0, x1, y1, c):
    cv.line(int(round(x0)), int(round(y0)), int(round(x1)), int(round(y1)), c)


def R(name, hexc, d=2, l=2):
    return ramp(name, hexc, dark=d, light=l)


def body(cv, x0, x1, cy, up, dn, back, flank, belly, line=0.58, wav=0.04):
    """Column-filled fish body: dark dorsal edge, back, flank, a wavy countershade line, belly."""
    for x in range(int(x0), int(x1) + 1):
        t = (x - x0) / max(1, x1 - x0)
        u, d = up(t), dn(t)
        if u + d < 0.5:
            continue
        for y in range(int(math.floor(cy - u)), int(math.ceil(cy + d)) + 1):
            if y + 0.5 < cy - u or y - 0.5 > cy + d:
                continue
            q = (y - (cy - u)) / max(0.8, u + d)
            ln = line + wav * math.sin(x * 0.6)
            if q < 0.1:
                c = back[3]
            elif q < 0.38:
                c = back[2]
            elif q < ln:
                c = flank[2]
            elif q < ln + 0.08:
                c = flank[3]
            elif q > 0.9:
                c = belly[1]
            else:
                c = belly[2]
            cv.set(x, y, c)


# ------------------------------------------------------------------ midshipman
def midshipman(f):
    """Plainfin midshipman: long, scaleless and flat-headed, eyes high on the head, a wide upturned
    mouth, a long low dorsal and anal fin, rows of glowing pearl dots along the belly.
    Frame 0: buried - a sand mound over the body, the eyes and the top of the head peeking out.
    Frame 1: out and lunging - mouth gaping, fins up, the dots blazing."""
    b = R("mid_back", "#6a5a48", 3, 2)
    fl = R("mid_flank", "#8e7a5c", 2, 2)
    be = R("mid_belly", "#e0c890", 2, 2)
    fin = R("mid_fin", "#7a6650", 2, 2)
    sand = R("mid_sand", "#c8b088", 2, 2)
    cv = Canvas(30, 12)
    cy = 7
    out = f == 1
    up = lambda t: 0.8 + 2.2 * math.sin(min(1.0, t * 1.15) * math.pi * 0.55) + (0.6 if t > 0.78 else 0)
    dn = lambda t: 0.7 + 2.0 * math.sin(min(1.0, t * 1.1) * math.pi * 0.55)
    x0, x1 = 3, 25
    if not out:
        # buried: a low sand mound with the fish's outline faintly showing, the flat head and
        # goggle eyes poking out of the right end, a few fin tips along the top
        for x in range(0, 30):
            u = (x - 14.0) / 14.5
            top = 12 - 4.0 * max(0.0, 1 - u * u) - 0.35 * math.sin(x * 1.7)
            for y in range(int(round(top)), 12):
                cv.set(x, y, sand[3] if y == int(round(top)) else (sand[2] if (x * 3 + y) % 7 else sand[1]))
            if 6 <= x <= 20 and x % 3 == 0:
                cv.set(x, int(round(top)) - 1, fin[2])                              # fin tips
        cv.ellipse(25, cy + 1.6, 3.2, 2.2, b[2])                                     # head top
        cv.ellipse(25.4, cy + 2.4, 2.4, 1.2, fl[2])
        ln(cv, 23, cy + 3, 28, cy + 2, b[0])                                         # mouth line
        for x in range(21, 30):
            for y in range(cy + 3, 12):
                cv.set(x, y, sand[2] if (x + y) % 5 else sand[3])
        cv = finish(cv)
        cv.set(24, cy, (236, 220, 150)); cv.set(25, cy, EYE_D)
        cv.set(26, cy, (236, 220, 150)); cv.set(27, cy, EYE_D)
        return cv
    x0, x1 = 3, 25
    # long low fins along the back and belly (raised when it lunges)
    fh = 1.6 if out else 0.6
    for x in range(7, 22):
        t = (x - x0) / (x1 - x0)
        cv.set(x, int(round(cy - up(t) - fh * (0.6 + 0.4 * math.sin(x * 0.9 + f)))), fin[2])
        cv.set(x, int(round(cy - up(t) - 0.4)), fin[1])
        if x > 10:
            cv.set(x, int(round(cy + dn(t) + fh * 0.8)), fin[2])
    cv.poly([(x0 + 1, cy), (0, cy - 3.5), (0.5, cy), (0, cy + 3.5)], fin[2])          # rounded tail
    body(cv, x0, x1, cy, up, dn, b, fl, be, line=0.55)
    # flat wide head + mouth
    cv.poly([(23, cy - 3.2), (28, cy - 1.8), (28.6, cy + 0.2), (23, cy + 2.6)], b[2])
    if out:                                                                             # gaping mouth
        cv.poly([(25, cy), (29.2, cy - 1.6), (29.2, cy + 1.6), (25, cy + 1)], (88, 34, 40))
        for x in (26, 28):
            cv.set(x, cy - 1, TOOTH)
        ln(cv, 25, cy + 1.6, 29, cy + 2, b[1])
    else:
        ln(cv, 24, cy + 0.4, 28, cy - 0.6, b[0])
    # dark saddle blotches on the back
    for x in (9, 13, 17, 21):
        cv.set(x, cy - 2, b[1]); cv.set(x + 1, cy - 2, b[1])
    # pectoral fan behind the head
    cv.poly([(21, cy), (18, cy - 1 + f), (17.5, cy + 2.5 + f), (21, cy + 2)], fin[3])
    bend(cv, 0.6 * f, 1.0 if out else 0.0, 16, k=0.35)
    if False:
        for x in range(0, 30):
            u = (x - 13.5) / 15.0
            top = 12 - 4.2 * max(0.0, 1 - u * u) - 0.4 * math.sin(x * 1.7)
            if 22 <= x <= 27:
                continue                                                                    # the head pokes out
            for y in range(int(round(top)), 12):
                cv.set(x, y, sand[3] if y == int(round(top)) else (sand[2] if (x * 3 + y) % 7 else sand[1]))
        for x in range(22, 28):                                                             # sand round the head
            for y in range(cy + 2, 12):
                cv.set(x, y, sand[2] if (x + y) % 5 else sand[3])
    cv = finish(cv)
    # glowing photophore rows along the belly (only when it's out)
    if out:
        for x in range(8, 23, 2):
            t = (x - x0) / (x1 - x0)
            yb = int(round(cy + dn(t) - 0.8))
            cv.set(x, yb, (210, 240, 255), 1.0)
            if x % 4 == 0:
                cv.set(x + 1, yb - 1, (150, 210, 255), 0.8)
    # high goggle eyes (always above the sand)
    cv.set(24, cy - 3, (236, 220, 150)); cv.set(25, cy - 3, EYE_D)
    cv.set(25, cy - 4, b[3])
    return cv


# ------------------------------------------------------------------ mangrove snapper
def mangrove_snapper(f):
    """Big mangrove snapper: orange-grey, a pointed snout with two fangs showing, a dark stripe
    through the eye, darker scale rows, reddish-orange fins, a slightly forked tail."""
    b = R("mang_back", "#6e6460", 3, 2)
    fl = R("mang_flank", "#b07a5a", 2, 2)
    be = R("mang_belly", "#e4b48a", 2, 2)
    fin = R("mang_fin", "#c8603a", 2, 2)
    cv = Canvas(36, 18)
    cy = 9
    ph = f / SWIM * math.tau
    tail = math.cos(ph)
    x0, x1 = 6, 31
    up = lambda t: 1.4 + 5.0 * math.sin(min(1.0, t * 1.05) * math.pi * 0.78) ** 0.9
    dn = lambda t: 1.2 + 4.2 * math.sin(min(1.0, t * 1.05) * math.pi * 0.8) ** 0.9
    # tail: forked, narrowing as it turns
    tl = 4.0 + 2.4 * abs(tail)
    th = 4.2 + 0.8 * abs(tail)
    cv.poly([(x0 + 1, cy - 1), (x0 - tl, cy - th), (x0 - tl * 0.45, cy), (x0 - tl, cy + th), (x0 + 1, cy + 1)], fin[2])
    ln(cv, x0 - int(tl * 0.45), cy, x0, cy, fin[1])
    # spiny dorsal + soft dorsal, anal, pelvic
    cv.poly([(12, cy - 5), (14, cy - 8.5), (17, cy - 9), (20, cy - 8.4), (23, cy - 6.2), (24, cy - 5)], fin[1])
    for x in (14, 16, 18, 20):
        cv.set(x, cy - 8, fin[3])
    cv.poly([(11, cy + 4), (13, cy + 7.6), (17, cy + 5)], fin[2])
    cv.poly([(21, cy + 5), (22, cy + 8.4), (25, cy + 5)], fin[2])
    body(cv, x0, x1, cy, up, dn, b, fl, be, line=0.52)
    # scale rows: faint darker diagonal dashes on the flank
    for x in range(10, 27, 3):
        for y in (cy - 2, cy + 1):
            if cv.get(x, y)[3]:
                cv.set(x, y, fl[1])
    # head: pointed snout, big mouth, fangs
    cv.poly([(28, cy - 4.6), (34.6, cy + 0.2), (34, cy + 1.6), (28, cy + 3.6)], b[2])
    cv.poly([(29, cy + 1), (34, cy + 1.2), (33, cy + 3), (29, cy + 3.4)], be[2])
    ln(cv, 29, cy + 1, 34, cy + 1, b[0])                                      # mouth line
    cv.set(32, cy + 2, TOOTH); cv.set(33, cy + 2, TOOTH)                       # the two canines
    ln(cv, 26, cy - 3, 26, cy + 3, b[1])                                      # gill cover
    ln(cv, 27, cy - 3, 34, cy - 0.6, (60, 46, 50))                            # dark eye stripe
    pf = 1.5 * math.sin(ph + 1)
    cv.poly([(25, cy + 1), (21, cy + 2 + pf), (21.5, cy + 3.6 + pf), (25.5, cy + 3)], fin[3])   # pectoral
    bend(cv, ph, 1.5, 24, k=0.25)
    hd.soft_light(cv)
    cv = finish(cv, light=False)
    cv.set(30, cy - 2, (226, 120, 60)); cv.set(31, cy - 2, EYE_D)             # orange-ringed eye
    cv.set(31, cy - 3, (250, 230, 200))
    return cv


# ------------------------------------------------------------------ fangtooth
def fangtooth(f):
    """Common fangtooth: a short, deep, rough brown body; an enormous head with a gaping jaw full of
    long curved fangs (the biggest teeth for its size of any fish); tiny eyes; small fins.
    Medium sized. Frames 0-5 swim (the jaw works open and shut as it swims)."""
    b = R("fang_back", "#5a3a26", 3, 2)
    fl = R("fang_flank", "#7a5034", 2, 2)
    be = R("fang_belly", "#8e6444", 2, 2)
    fin = R("fang_fin", "#4a2e1e", 2, 2)
    cv = Canvas(30, 20)
    cy = 9
    ph = f / SWIM * math.tau
    tail = math.cos(ph)
    gape = 1.2 + 1.0 * (0.5 + 0.5 * math.sin(ph * 2))
    x0, x1 = 6, 19
    up = lambda t: 1.4 + 5.0 * t ** 0.8
    dn = lambda t: 1.2 + 4.6 * t ** 0.75
    tl = 3.6 + 2.0 * abs(tail)
    cv.poly([(x0 + 1, cy - 1.2), (x0 - tl, cy - 4), (x0 - tl * 0.6, cy), (x0 - tl, cy + 4), (x0 + 1, cy + 1.2)], fin[2])
    cv.poly([(11, cy - 3.6), (14, cy - 6.6), (17, cy - 5.4)], fin[1])          # small dorsal
    cv.poly([(11, cy + 3), (13, cy + 5.6), (15, cy + 3.6)], fin[1])            # small anal
    body(cv, x0, x1, cy, up, dn, b, fl, be, line=0.6)
    # the huge head: a big rounded block with the jaw hanging open
    cv.ellipse(21.5, cy - 0.4, 6.2, 7.2, b[2])
    cv.ellipse(22.4, cy + 0.6, 4.6, 5.2, fl[2])
    jy = cy + 1.0                                                              # mouth line
    cv.poly([(19.5, jy - 1.6), (29, jy - 3.6), (29.4, jy - 2.4), (20, jy - 0.4)], b[2])        # upper jaw
    cv.poly([(20, jy + 1.4), (28.8, jy + 1.6 + gape), (28.2, jy + 3.2 + gape), (20.4, jy + 4.4)], b[2])   # lower jaw
    cv.poly([(20.4, jy - 0.4), (29, jy - 2.4), (28.6, jy + 1.8 + gape), (20.6, jy + 1.4)], (40, 10, 14))  # mouth
    bend(cv, ph, 1.6, 17, k=0.32)
    cv = finish(cv)
    # fangs: long curved teeth from both jaws (after the outline so they stay crisp)
    for x, n in ((23, 3), (27, 4)):                                            # upper fangs hang down
        top = int(round(jy - 0.8 - (x - 20) * 0.22))
        for k in range(n):
            cv.set(x, top + k, TOOTH)
    for x, n in ((25, 3), (28, 3)):                                            # lower fangs stab up
        bot = int(round(jy + 1.6 + gape * (x - 20) / 9.0))
        for k in range(n):
            cv.set(x, bot - k, TOOTH)
    # rough skin: pale pits on the head, tiny eye high up
    for x, y in ((20, cy - 4), (22, cy - 5), (24, cy - 3), (21, cy - 2), (16, cy - 2), (14, cy + 1)):
        if cv.get(x, y)[3]:
            cv.set(x, y, fl[3])
    cv.set(24, cy - 4, EYE_D); cv.set(25, cy - 5, (200, 190, 170))
    return cv


SPECIES = {
    "midshipman": (midshipman, 2, dict(biome="kelp", ai="ambush", disposition="hostile", hp=40, speed=30,
                   contact_damage=10, lunge=40, lunge_damage=20, lunge_speed=165, lunge_cd=2.2, ground=True,
                   buried_rest=True, body=[12, 3], glow_light="#a8dcff", drops=[],
                   desc="Midshipman: lies buried in the sand with only its goggle eyes showing. Swim over it "
                        "and it bursts out, mouth wide, rows of glowing pearl dots blazing along its belly, and "
                        "bites (20), then settles back into the sand.")),
    "mangrove_snapper": (mangrove_snapper, SWIM, dict(biome="kelp", ai="", disposition="hostile", hp=60, damage=16,
                         speed=58, aggro_range=110, attack_range=12, attack_cooldown=0.8, pack=[2, 3],
                         swim_frames=SWIM, fps=6, body=[13, 5], tilt=0.35, drops=[],
                         desc="Mangrove snapper: big orange-grey snappers with a dark stripe through the eye and "
                              "two fangs that show even with the mouth shut. They roam in loose groups and chase "
                              "you down, biting.")),
    "fangtooth": (fangtooth, SWIM, dict(biome="night", when="night", ai="", disposition="hostile", hp=45, damage=18,
                  speed=52, aggro_range=120, attack_range=10, attack_cooldown=0.8, relentless=True,
                  swim_frames=SWIM, fps=6, body=[10, 6], tilt=0.3, drops=[],
                  desc="Fangtooth: a rough brown deep-sea fish, all head and teeth - the biggest fangs for its "
                       "size of any fish. It comes up at night, chases you down and keeps on biting.")),
}


def build():
    out, entries = {}, []
    for name, (fn, n, extra) in SPECIES.items():
        cv = sheet([fn(i) for i in range(n)])
        out[name] = cv
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=n,
                            behaviour=extra["ai"] or "chase", **extra))
    write_manifest("assets/creatures/hunters.json", tag(entries))
    items = list(out.values())
    lin = Canvas(sum(c.w + 3 for c in items) + 4, max(c.h for c in items) + 4)
    x = 2
    for c in items:
        lin.paste(c, x, lin.h - 2 - c.h)
        x += c.w + 3
    out["hunters_lineup"] = lin
    return out
