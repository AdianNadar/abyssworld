"""Kelp Forest life (Living Ocean, Kelp caves + surface). Sheets face right; frames side by side.
Stats + AI in assets/creatures/kelp_life.json.

  garibaldi        guard    blazing orange damselfish: guards its crevice, darts at and shoves anything that comes close (no damage)
  swell_shark      cruiser  small spotted cave catshark resting on the cave floor; puffs itself up (last frame) when crowded
  horn_shark       cruiser  stubby brown horn shark with black spots, nosing along the cave floors after crabs
  giant_kelpfish   hide     long leaf-shaped olive kelpfish that hides among the plants
  pink_maomao      school   bright pink school fish with blue-violet speckles, surface + caves
  butterfly_perch  school   orange-pink perch with a black side blotch, surface + caves
No drops: none were specified.
"""
import math
import random

from pixelkit import Canvas, ramp, shade
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag
from art.creatures.fauna import sheet, bend, eye, finish, SWIM, EYE
from art.creatures import sharks

HD_GRAIN = 0.035
EXPORT = {}
REVIEW = ["kelp_life_lineup", "kelp_life_frames"]


def _tail(cv, x, cy, f, col, h=2.0, l=2.6, fork=False):
    t = (-1, 1)[f % 2]
    if fork:
        cv.poly([(x, cy), (x - l, cy - h + t * 0.5), (x - l * 0.45, cy + t * 0.3), (x - l, cy + h + t * 0.5)], col)
    else:
        cv.poly([(x, cy), (x - l, cy - h + t * 0.5), (x - l, cy + h + t * 0.5)], col)


# ------------------------------------------------------------------ school fish (2 frames)
def pink_maomao(f):
    """Pink maomao: a deep, high-backed school fish in hot pink, scattered with blue-violet
    speckles, a pale lilac belly and a deeply forked tail."""
    p = ramp("maomao", "#f0508c", dark=2, light=3)
    cv = Canvas(13, 8)
    cy = 4
    cv.ellipse(7, cy, 4.8, 2.9, p[2])
    cv.ellipse(7.4, cy + 1.6, 3.6, 1.0, p[4])
    cv.poly([(4.5, cy - 2.2), (7, cy - 4), (9.4, cy - 2.2)], p[1])
    cv.poly([(5, cy + 2.4), (7, cy + 3.8), (8.4, cy + 2.4)], p[1])
    _tail(cv, 2.6, cy, f, p[1], h=2.8, l=2.6, fork=True)
    cv = finish(cv)
    for (x, y) in ((5, cy - 1), (7, cy - 2), (8, cy), (6, cy + 1), (10, cy - 1), (9, cy - 2)):
        if cv.get(x, y)[3]:
            cv.set(x, y, (150, 120, 240))
    cv.set(11, cy - 1, EYE)
    return cv


def butterfly_perch(f):
    """Butterfly perch: a slim, glowing orange-pink perch with a big black blotch mid-side, blue
    lines round the eye and a yellow-edged forked tail."""
    o = ramp("bperch", "#f47a4a", dark=2, light=3)
    cv = Canvas(13, 7)
    cy = 3
    cv.ellipse(7, cy + 0.2, 4.8, 2.4, o[2])
    cv.ellipse(7.4, cy + 1.4, 3.6, 0.9, o[4])
    cv.poly([(4.5, cy - 1.8), (7.5, cy - 3.4), (9.6, cy - 1.8)], o[3])
    _tail(cv, 2.6, cy, f, (246, 196, 70), h=2.4, l=2.6, fork=True)
    cv = finish(cv)
    for (x, y) in ((6, cy), (7, cy), (6, cy - 1), (7, cy - 1)):         # the side blotch
        cv.set(x, y, (30, 22, 30))
    cv.set(10, cy, (90, 170, 250)); cv.set(10, cy - 2, (90, 170, 250))
    cv.set(11, cy - 1, EYE)
    return cv


# ------------------------------------------------------------------ solo fish (SWIM frames)
def garibaldi(f):
    """Garibaldi: a deep, rounded damselfish in blazing solid orange, glossy along the back,
    with a rounded tail and fins."""
    o = ramp("garibaldi", "#ff7414", dark=3, light=3)
    cv = Canvas(18, 13)
    cy = 7
    ph = f / SWIM * math.tau
    cv.ellipse(9.5, cy, 5.8, 4.2, o[3])
    cv.poly([(5, cy - 3), (9, cy - 6.4), (13, cy - 4)], o[2])               # dorsal
    cv.poly([(6, cy + 3), (9, cy + 5.4), (11, cy + 3)], o[2])               # anal
    tl = 2.6 + abs(math.cos(ph)) * 0.8
    cv.ellipse(3.6 - tl * 0.3, cy, tl, 3.2, o[2])                            # rounded tail
    bend(cv, ph, 0.7, 12, k=0.32)
    cv = finish(cv)
    for x in range(7, 14):                                                   # glossy back
        for y in range(cy - 4, cy - 1):
            p = cv.get(x, y)
            if p[3] and p[0] > 230:
                cv.set(x, y, o[5])
                break
    pa = math.sin(ph + 1.0)
    cv.set(11, cy + 1 + round(pa), o[1])                                     # pectoral flick
    eye(cv, 13, cy - 1, big=True)
    return cv


def giant_kelpfish(f):
    """Giant kelpfish: long, flat and leaf-like, olive-brown with pale streaks, a pointed snout,
    a dorsal fin running the whole back and a ragged tail - it looks like a drifting kelp blade."""
    g = ramp("kelpfish", "#7c8a3a", dark=3, light=2)
    cv = Canvas(28, 11)
    cy = 6
    ph = f / SWIM * math.tau
    for i in range(20):                                                      # tapering body
        x = 4 + i
        r = 2.4 * math.sin(min(1.0, (i + 2) / 16) * math.pi * 0.9) + 0.4
        cv.line(x, round(cy - r), x, round(cy + r * 0.8), g[3])
    cv.poly([(23, cy - 1), (27, cy), (23, cy + 1)], g[3])                    # pointed snout
    cv.poly([(6, cy - 2), (8, cy - 4.2), (20, cy - 4.0), (22, cy - 2)], g[2])   # long low dorsal fin
    cv.poly([(8, cy + 1.6), (10, cy + 3.2), (18, cy + 3.0), (19, cy + 1.6)], g[2])  # anal fin
    cv.poly([(4, cy), (0, cy - 3), (1, cy), (0, cy + 3)], g[2])              # ragged tail
    bend(cv, ph, 0.8, 18, k=0.26)
    cv = finish(cv)
    rnd = random.Random(3)
    for _ in range(18):                                                      # pale leaf streaks
        x, y = rnd.randrange(5, 24), rnd.randrange(cy - 2, cy + 2)
        if cv.get(x, y)[3] and cv.get(x + 1, y)[3]:
            cv.set(x, y, g[5]); cv.set(x + 1, y, g[4])
    eye(cv, 23, cy - 1)
    return cv


# ------------------------------------------------------------------ sharks (sharks.shark specs)
def _swell_marks(cv, c):
    cy = c["cy"]
    dark = (58, 44, 30)
    for x0, w in ((16, 3), (24, 4), (32, 4), (40, 3)):                      # brown saddles over the back, tapering down
        for y in range(cy - 7, cy - 1):
            ww = w - (y - (cy - 7)) // 2
            for x in range(x0 - ww // 2, x0 + (ww + 1) // 2):
                p = cv.get(x, y)
                if p[3] and sum(p[:3]) < 600:
                    cv.set(x, y, dark)
    rnd = random.Random(21)
    for _ in range(34):                                                      # pale freckles
        x, y = rnd.randrange(10, 50), rnd.randrange(cy - 6, cy + 3)
        p = cv.get(x, y)
        if p[3] and sum(p[:3]) < 560:
            cv.set(x, y, (226, 210, 170))


SWELL = dict(
    name="sw2", W=58, H=26, cy=12, x0=11, x1=53, rad=sharks._blunt(5.8, 2.4, at=0.62, q=1.8, e=0.62, base=1.2), hump=0.05,
    cols=("#8a6a42", "#a8865a", "#e4d0a6", "#7a5c38"),
    tail=dict(kind="long", up=(11, 4), lo=(7, 3)), dorsal=(22, 28, 24, 5), dorsal2=(14, 18, 15, 4),
    anal=(15, 20, 14, 3), pelvic=(24, 28, 22, 3), pect=(39, 8, 7), marks=_swell_marks, gills=(41, 4, 1.4, 4),
    jaw=((43, 14), (52, 14)), eye=(46, 10), pivot=36, amp=3.2, k=0.15, show_teeth=False)
# swell shark: stout catshark with a broad flat head, brown saddles and pale freckles
SWELL_PUFF = dict(SWELL, rad=sharks._blunt(9.0, 2.4, at=0.55, q=1.6, e=0.5, base=1.2), belly_k=1.25, amp=1.0)
# puffed: swallows water until it's nearly round


def _horn_marks(cv, c):
    rnd = random.Random(8)
    for _ in range(70):                                                      # black spots all over
        x, y = rnd.randrange(10, 62), rnd.randrange(c["cy"] - 9, c["cy"] + 4)
        p = cv.get(x, y)
        if p[3] and sum(p[:3]) < 540:
            cv.set(x, y, (34, 26, 22))


HORN = dict(sharks.PORT_JACKSON, name="hs2", cols=("#6e5a40", "#927a58", "#d8c8a6", "#5e4c36"), marks=_horn_marks)
# horn shark: Port Jackson build (brow ridge, spined dorsals, blunt snout) in brown with black spots


def swell_shark(f):
    if f >= sharks.SWIM + sharks.BITE:
        return sharks.shark(0, SWELL_PUFF)
    return sharks.shark(f, SWELL)


SWELL_FRAMES = sharks.SWIM + sharks.BITE + 1          # 10 swim, 3 bite, 1 puffed
JAWS = {"open": sharks.SWIM, "wide": sharks.SWIM + 1, "snap": sharks.SWIM + 2, "open_at": 26}


# ------------------------------------------------------------------ species table
K = dict(biome="kelp")
SCHOOL = dict(ai="school", disposition="friendly", hp=5)
SPECIES = {
    "garibaldi": (garibaldi, SWIM, dict(K, ai="guard", disposition="friendly", hp=24, speed=26, dart=120, guard_r=40,
                  swim_frames=SWIM, fps=6, body=[6, 4], tilt=0.3,
                  desc="Garibaldi: a blazing orange damselfish that claims a crevice in the Kelp caves and guards it. "
                       "Anything that comes too close - fish or diver - gets a furious dart and a shove, but it "
                       "does no damage.")),
    "swell_shark": (swell_shark, SWELL_FRAMES, dict(K, ai="cruiser", behaviour="cruiser", disposition="passive", hp=90,
                    speed=9, burst=60, accel=50, turn=2.0, attack_turn=2.6, damage=12, close=0, snap_chance=0.0,
                    attack_range=8, attack_cooldown=1.2, give_up=200, chase_time=6.0, rest=8.0, bottom=True,
                    puff=SWELL_FRAMES - 1, puff_r=34, swim_frames=sharks.SWIM, bite_frame=sharks.SWIM, fps=6.0,
                    jaws=JAWS, body=[18, 5], body_off=-1, mouth=22, climb=0.6, tilt=0.4, flip_cd=0.7, behind=0.3,
                    turn_keep=0.6,
                    desc="Swell shark: a small, stout catshark freckled pale over brown saddles, resting in the nooks "
                         "of the Kelp caves. Swim right up to it and it gulps water and puffs itself up round. "
                         "Harmless unless you hit it - then it bites back (12).")),
    "horn_shark": ((lambda f: sharks.shark(f, HORN)), sharks.SWIM + sharks.BITE, dict(K, ai="cruiser", behaviour="cruiser",
                   disposition="passive", hp=110, speed=10, burst=62, accel=55, turn=2.1, attack_turn=2.6, damage=16,
                   close=0, snap_chance=0.0, attack_range=9, attack_cooldown=1.1, give_up=220, chase_time=7.0,
                   rest=5.0, bottom=True, swim_frames=sharks.SWIM, bite_frame=sharks.SWIM, fps=6.5, jaws=JAWS,
                   body=[24, 6], body_off=-1, mouth=28, climb=0.6, tilt=0.5, flip_cd=0.6, behind=0.3, turn_keep=0.65,
                   desc="Horn shark: a stubby brown shark spattered with black spots, with a high brow and spines on "
                        "its fins, crawling the Kelp cave floors and crunching crabs. Leave it be - hit it and it "
                        "bites (16).")),
    "giant_kelpfish": (giant_kelpfish, SWIM, dict(K, ai="hide", disposition="friendly", hp=20, speed=14,
                       swim_frames=SWIM, fps=4, body=[10, 3],
                       desc="Giant kelpfish: a long, flat, olive fish shaped just like a kelp blade, hanging among the "
                            "plants of the Kelp Forest and its caves. It slips away into the fronds when you come "
                            "close. Harmless.")),
    "pink_maomao": (pink_maomao, 2, dict(K, **SCHOOL, school={"count": [5, 9], "speed": 20, "jitter": 1.0, "span": [90, 44]},
                    desc="Pink maomao: hot pink school fish speckled blue-violet, hanging in bright clouds round the "
                         "kelp and in the caves below.")),
    "butterfly_perch": (butterfly_perch, 2, dict(K, **SCHOOL, school={"count": [4, 8], "speed": 18, "jitter": 0.9, "span": [80, 40]},
                        desc="Butterfly perch: glowing orange-pink perch with a black blotch on each side, schooling "
                             "round the kelp and through the cave archways.")),
}


def build():
    out, entries = {}, []
    for name, (fn, n, extra) in SPECIES.items():
        cv = sheet([fn(i) for i in range(n)])
        out[name] = cv
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=n,
                            **({"behaviour": extra["ai"] or "wander", "drops": []} | extra)))
    write_manifest("assets/creatures/kelp_life.json", tag(entries))
    items = list(out.values())
    firsts = [SPECIES[n][0](0) for n in SPECIES] + [swell_shark(SWELL_FRAMES - 1)]
    lin = Canvas(sum(c.w + 4 for c in firsts) + 4, max(c.h for c in firsts) + 4)
    x = 2
    for c in firsts:
        lin.paste(c, x, lin.h - 2 - c.h)
        x += c.w + 4
    out["kelp_life_lineup"] = lin
    bf = Canvas(max(c.w for c in items) + 4, sum(c.h + 3 for c in items) + 2)
    y = 2
    for c in items:
        bf.paste(c, 2, y)
        y += c.h + 3
    out["kelp_life_frames"] = bf
    return out
