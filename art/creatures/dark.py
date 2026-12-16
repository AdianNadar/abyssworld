"""Dark Caverns creatures -> game/assets/creatures/<name>.png + dark.json.
Sheets face right; frames side by side. Everything down here is hostile (alfonsino only once
provoked) and most of it glows: in the dark only the glow shows.

  gulper_eel        (predator.gd eel)       a black whip of an eel with a huge pelican mouth and a
                    glowing pink tail-tip lure; slides in, gulps (bites), backs off, comes again.
  lanternshark      (predator.gd hunter)    a small black shark, its belly and flanks dotted with blue
                    glowing photophores; hunts in twos and threes.
  loosejaw          (predator.gd ambusher)  a small black barracuda-like dragonfish with a long open
                    lower jaw and a glowing red cheek light; hangs still, then darts in and snaps.
  strawberry_squid  (predator.gd squid)     a small red squid speckled with glowing spots, one huge eye
                    and one small. Keeps its distance; if you come within 3 tiles it shoots a cloud
                    of ink (ink_cloud.gd: hurts while you're in it and leaves you Inked - your glow
                    snuffed out for 3 s) and jets away. Touching it hurts too.
  deep_angler       (predator.gd ambusher)  a big-headed black anglerfish with needle teeth and a
                    bright lure on a rod: it lights up the dark around it (light_k).
  alfonsino         (predator.gd shoal)     small red big-eyed fish in schools of 3-5; harmless until
                    you hit one, then the school bites.
Frilled sharks (night.py) and ghost lice (wrecks_under.py) also live down here (spawns.txt [dark]).
No drops beyond the usual: every fish 1 fish guts, everything that glows biog (game_state.gd).
"""
import math

from pixelkit import Canvas, ramp
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag

from art.creatures.fauna import bend, finish, sheet, eye, EYE
from art.creatures.arctic import body_fill

EXPORT = {}
REVIEW = ["dark_lineup"]
D = dict(biome="dark")
PINK = (255, 120, 190)
BLUE = (110, 200, 255)
RED = (255, 70, 60)
WHITE = (240, 240, 232)


# ---------------------------------------------------------------- gulper eel
GULP_SWIM = 6


def gulper_eel(f):
    """Gulper (pelican) eel: a long thin black body tapering to a whip of a tail ending in a
    glowing pink lure, and a head that is nearly all mouth - a huge loose jaw pouch.
    0-5 swim (a wave runs down the body), 6 gulp (the pouch gapes wide)."""
    b = ramp("gulper", "#2a2630", dark=2, light=2)
    pouch = ramp("gulper_pouch", "#4a3a48", dark=2, light=1)
    cv = Canvas(46, 17)
    cy = 8.0
    gulp = f == GULP_SWIM
    ph = (f % GULP_SWIM) / GULP_SWIM * math.tau
    x0, x1 = 2, 32
    mid = []
    for x in range(x0, x1 + 1):
        t = (x - x0) / (x1 - x0)                                     # 0 tail .. 1 head
        amp = 3.2 * (1.0 - t) ** 1.1 if not gulp else 1.0 * (1.0 - t)
        y = cy + math.sin(ph + t * 8.0) * amp
        r = 0.2 + 1.6 * min(1.0, t * 1.6)
        mid.append((x, y, r))
    for x, y, r in mid:
        for yy in range(round(y - r), round(y + r) + 1):
            cv.set(x, yy, b[3] if yy < y - r * 0.3 else b[2])
    hy = mid[-1][1]
    gape = 5.0 if gulp else 2.2
    cv.poly([(31, hy - 2), (41, hy - 3), (45, hy - 1.5), (44, hy), (31, hy + 1)], b[2])          # upper jaw
    cv.poly([(31, hy + 1), (44, hy + 0.5 + gape * 0.4), (43, hy + gape), (36, hy + gape + 1.5),
             (31, hy + 3)], pouch[2])                                                              # the pouch
    cv.line(32, round(hy + 2), 42, round(hy + gape), pouch[1])
    cv = finish(cv)
    cv.line(33, round(hy + 0.5), 44, round(hy + 0.5 + (2 if gulp else 0)), (20, 10, 16))     # mouth line
    if gulp:
        cv.poly([(35, hy + 1), (43, hy + 1.5), (40, hy + 4), (35, hy + 3)], (24, 8, 18))
    cv.set(41, round(hy - 2), (200, 200, 220))                                                  # tiny eye
    tx, ty, _ = mid[0]
    cv.set(tx - 1, round(ty), PINK, 1.0)                                                       # glowing tail lure
    cv.set(tx, round(ty), PINK, 1.0)
    cv.set(tx - 1, round(ty) - 1, (255, 200, 230), 0.8)
    return cv


# ---------------------------------------------------------------- lanternshark
LS_SWIM = 6


def lanternshark(f):
    """Lanternshark: a small slim black shark, a pointed snout, two spined dorsals, and rows of
    blue glowing photophores along its belly and a stripe on each flank. 0-5 swim, 6 bite."""
    b = ramp("lanternshark", "#262a36", dark=2, light=2)
    bel = ramp("lanternshark_belly", "#343c4c", dark=1, light=1)
    cv = Canvas(28, 11)
    cy = 5
    bite = f == LS_SWIM
    ph = (f if not bite else 0) / LS_SWIM * math.tau
    body_fill(cv, 5, 23, cy, lambda t: 0.8 + 2.4 * math.sin(min(1.0, t * 1.1) * math.pi * 0.65) ** 0.9,
              b[1], b[2], bel[1])
    cv.poly([(21, cy - 1.5), (27, cy + 0.5), (21, cy + 2.2)], b[2])                       # pointed snout
    t = math.cos(ph)
    cv.poly([(6, cy), (1, cy - 4 + t), (3, cy + 0.5), (1.5, cy + 2.5 + t * 0.5)], b[1])     # tail (upper lobe long)
    cv.poly([(15, cy - 2), (16, cy - 5), (18, cy - 2)], b[1])                               # 1st dorsal
    cv.poly([(9, cy - 1.5), (10, cy - 4), (11.5, cy - 1.5)], b[1])                          # 2nd dorsal
    cv.poly([(17, cy + 2), (14, cy + 4.5 + t * 0.4), (16, cy + 2)], b[1])                  # pectoral
    bend(cv, ph if not bite else 0, 0.9, 19, k=0.25)
    cv = finish(cv)
    if bite:
        cv.line(22, cy + 2, 26, cy + 3, (30, 10, 16))
        cv.set(25, cy + 2, WHITE)
    else:
        cv.line(22, cy + 2, 25, cy + 2, (30, 10, 16))
    cv.set(22, cy - 1, (120, 220, 255), 0.9)                                                  # eye shine
    for x in range(8, 22, 2):                                                                 # belly photophores
        cv.set(x, cy + 2, BLUE, 1.0)
    for x in range(11, 19, 3):                                                                # flank stripe
        cv.set(x, cy, (80, 160, 240), 0.7)
    return cv


# ---------------------------------------------------------------- loosejaw
LJ_SWIM = 6


def loosejaw(f):
    """Stoplight loosejaw: a slim black dragonfish (a small barracuda shape) with a huge open
    lower jaw and no floor to its mouth, fangs at the tips, a glowing red light under the eye
    and a fainter green one behind it. 0-5 swim, 6 dash (rigid, jaw shut), 7 bite (jaw dropped)."""
    b = ramp("loosejaw", "#1e1a24", dark=2, light=2)
    cv = Canvas(34, 13)
    cy = 6
    dash = f == LJ_SWIM
    bite = f == LJ_SWIM + 1
    ph = (f if f < LJ_SWIM else 0) / LJ_SWIM * math.tau
    body_fill(cv, 5, 26, cy, lambda t: 0.7 + 2.0 * math.sin(min(1.0, t * 1.05) * math.pi * 0.6) ** 0.8,
              b[1], b[2], b[2])
    cv.poly([(25, cy - 2), (31, cy - 1), (30, cy + 0.5), (25, cy + 1)], b[2])              # head / upper jaw
    drop = 4 if bite else (0 if dash else 2)
    cv.line(25, cy + 1, 32, cy + 1 + drop, b[3])                                            # the loose lower jaw
    cv.line(25, cy + 2, 31, cy + 2 + drop, b[1])
    tl = 3.5 + (0 if dash else 1.2 * abs(math.cos(ph)))
    cv.poly([(6, cy), (6 - tl, cy - 3), (6 - tl * 0.4, cy), (6 - tl, cy + 3)], b[1])       # tail
    cv.poly([(9, cy - 1.5), (11, cy - 4), (12, cy - 1.5)], b[1])                            # dorsal (far back)
    cv.poly([(9, cy + 1.5), (11, cy + 4), (12, cy + 1.5)], b[1])                            # anal fin
    if not dash:
        bend(cv, ph, 1.2, 20, k=0.22)
    cv = finish(cv)
    cv.set(31, cy - 1, WHITE)                                                                # fang tips
    cv.set(32, cy + 1 + drop, WHITE)
    cv.set(28, cy - 1, (200, 200, 210))                                                     # eye
    cv.set(27, cy + 1, RED, 1.0)                                                             # the red cheek light
    cv.set(26, cy + 1, (255, 140, 110), 0.8)
    cv.set(23, cy, (110, 255, 150), 0.6)                                                     # faint green one
    return cv


# ---------------------------------------------------------------- strawberry squid
SQ_SWIM = 4


def strawberry_squid(f):
    """Strawberry squid (cockeyed squid): a small strawberry-red squid, mantle pointing forward
    (it jets mantle-first), speckled with glowing white-blue spots; one huge bulging eye and
    one small one; arms trailing behind. 0-3 swim (the arms flutter), 4 jet (arms pressed
    together, mantle squeezed)."""
    r = ramp("strawberry", "#c42a3a", dark=2, light=2)
    cv = Canvas(26, 13)
    cy = 6
    jet = f == SQ_SWIM
    ph = (f if not jet else 0) / SQ_SWIM * math.tau
    squeeze = 0.8 if jet else 1.0
    cv.ellipse(17, cy, 6.5, 3.6 * squeeze, r[2])                                           # mantle
    cv.poly([(22, cy - 2.5 * squeeze), (25, cy), (22, cy + 2.5 * squeeze)], r[2])          # pointed tip
    cv.poly([(22, cy - 2), (24, cy - 4), (25, cy - 1)], r[1])                              # fins
    cv.poly([(22, cy + 2), (24, cy + 4), (25, cy + 1)], r[1])
    cv.ellipse(10, cy, 2.6, 2.4, r[2])                                                     # head
    for i in range(5):                                                                     # trailing arms
        ay = cy + (i - 2) * (0.6 if jet else 1.3)
        for x in range(1, 9):
            wob = 0.0 if jet else math.sin(ph + x * 0.7 + i) * 0.7 * (9 - x) / 8
            cv.set(x, round(ay + wob + (i - 2) * (8 - x) * (0.02 if jet else 0.12)), r[1] if i % 2 else r[2])
    cv = finish(cv)
    for (x, y) in ((14, cy - 2), (17, cy - 1), (20, cy - 2), (15, cy + 1), (19, cy + 2), (22, cy), (12, cy + 2),
                   (18, cy + 1), (16, cy - 3)):
        cv.set(x, y, (210, 235, 255), 0.85)                                                # glowing speckles
    eye(cv, 10, cy - 1, big=True)                                                          # the huge eye
    cv.set(11, cy + 2, (230, 230, 220))                                                    # ... and the small one
    cv.set(11, cy + 1, EYE)
    return cv


# ---------------------------------------------------------------- deep angler
ANG_SWIM = 4


def deep_angler(f):
    """Deep angler: a big-headed black anglerfish, wide jaw of needle teeth, a tiny body and
    tail, and an illicium rod curving from its brow to a bright glowing lure. 0-3 hover (fins
    and lure bob), 4 dash (rod back), 5 bite (jaw wide)."""
    b = ramp("angler", "#24202a", dark=2, light=2)
    cv = Canvas(32, 24)
    cy = 15
    dash = f == ANG_SWIM
    bite = f == ANG_SWIM + 1
    ph = (f if f < ANG_SWIM else 0) / ANG_SWIM * math.tau
    cv.ellipse(15, cy, 9, 7, b[2])                                                          # huge head / body
    cv.ellipse(13, cy - 2, 7, 4, b[3])
    cv.poly([(7, cy - 2), (1, cy - 5 + math.sin(ph)), (2, cy + 1), (1, cy + 5 + math.sin(ph)), (7, cy + 3)], b[1])  # tail
    cv.poly([(12, cy + 5), (9, cy + 8 + math.sin(ph + 1)), (14, cy + 6)], b[1])            # pectoral
    gape = 5 if bite else (1 if dash else 3)
    cv.poly([(16, cy + 1), (25, cy - 1), (26, cy + 1 + gape), (18, cy + 3 + gape)], (26, 8, 18))   # open maw
    cv.line(17, cy + 1, 25, cy - 1, b[3])                                                   # upper lip
    cv.line(18, cy + 3 + gape, 26, cy + 1 + gape, b[2])                                     # lower jaw
    cv = finish(cv)
    for x in range(18, 26, 2):                                                               # needle teeth
        cv.set(x, cy, WHITE)
        cv.set(x + 1, cy + 2 + gape, WHITE)
    cv.set(19, cy - 4, (200, 210, 220))                                                      # small eye
    cv.set(20, cy - 4, EYE)
    bob = math.sin(ph) * 1.0
    pts = []                                                                                 # the rod, from the brow
    for i in range(10):
        t = i / 9
        x = 16 + (12 if not dash else 6) * t
        y = cy - 7 - 8 * math.sin(t * math.pi * 0.85) + (bob * t)
        pts.append((x, y))
    for (x, y) in pts:
        cv.set(round(x), round(y), (70, 64, 80))
    lx, ly = round(pts[-1][0]), round(pts[-1][1]) + 1                                         # the lure
    for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):
        cv.set(lx + dx, ly + dy, (230, 255, 250), 1.0)
    for dx, dy in ((-1, 0), (2, 0), (0, -1), (1, -1), (0, 2), (1, 2)):
        cv.set(lx + dx, ly + dy, (120, 240, 230), 0.8)
    return cv


# ---------------------------------------------------------------- alfonsino
ALF_SWIM = 4


def alfonsino(f):
    """Splendid alfonsino: a small deep-red fish, silvery-pink belly, an enormous golden-ringed
    eye and a deeply forked tail. 0-3 swim, 4 bite."""
    r = ramp("alfonsino", "#d0302a", dark=2, light=2)
    bel = ramp("alfonsino_belly", "#f09080", dark=1, light=1)
    cv = Canvas(17, 10)
    cy = 5
    bite = f == ALF_SWIM
    ph = (f if not bite else 0) / ALF_SWIM * math.tau
    body_fill(cv, 4, 13, cy, lambda t: 1.0 + 2.6 * math.sin(min(1.0, t * 1.05) * math.pi * 0.7), r[1], r[2], bel[1])
    cv.poly([(12, cy - 2), (16, cy), (12, cy + 2.5)], r[2])
    t = math.cos(ph)
    cv.poly([(4, cy), (0, cy - 4 + t * 0.6), (2, cy), (0, cy + 4 + t * 0.6)], r[1])        # forked tail
    cv.poly([(7, cy - 2.5), (9, cy - 5), (11, cy - 2.5)], r[1])                             # dorsal
    bend(cv, ph, 0.6, 11, k=0.4)
    cv = finish(cv)
    eye(cv, 12, cy - 1, big=True)
    cv.set(11, cy - 2, (255, 210, 90))                                                       # golden eye ring
    cv.set(13, cy, (255, 210, 90))
    if bite:
        cv.set(16, cy + 1, (40, 10, 16))
    return cv


# ---------------------------------------------------------------- species table
SPECIES = {
    "gulper_eel": (gulper_eel, GULP_SWIM + 1, dict(D, ai="eel", disposition="hostile", hp=80, speed=20, burst=72,
                   accel=110, turn=3.0, attack_turn=3.8, damage=26, notice=120, attack_range=10, attack_cooldown=1.8,
                   swim_frames=GULP_SWIM, bite_frame=GULP_SWIM, fps=5.0, body=[14, 3], body_off=4, mouth=20,
                   climb=1.4, tilt=1.4, flip_cd=0.3, behind=0.2, turn_keep=0.8, drops=[],
                   desc="Gulper eel: a long, thin black eel that is almost all mouth - a huge loose pouch of a jaw - "
                        "with a whip of a tail ending in a glowing pink lure. It winds through the Dark Caverns; when it "
                        "sees you it slides in and gulps, then backs off and comes again.")),
    "lanternshark": (lanternshark, LS_SWIM + 1, dict(D, ai="hunter", disposition="hostile", hp=70, speed=24, burst=88,
                     accel=90, turn=3.0, attack_turn=3.6, damage=18, notice=140, attack_range=9, attack_cooldown=1.1,
                     give_up=300, chase_time=14.0, rest=4.0, swim_frames=LS_SWIM, bite_frame=LS_SWIM, fps=5.0,
                     body=[11, 3], body_off=0, mouth=13, climb=0.8, tilt=0.8, flip_cd=0.4, behind=0.25,
                     turn_keep=0.62, pack=[2, 3], drops=[],
                     desc="Lanternshark: a small, slim black shark whose belly and flanks are dotted with glowing blue "
                          "lights. They hunt the Dark Caverns in twos and threes, picking you up from far off and "
                          "coming back again and again.")),
    "loosejaw": (loosejaw, LJ_SWIM + 2, dict(D, ai="ambusher", disposition="hostile", hp=35, speed=12, burst=190,
                 accel=360, turn=3.2, damage=16, sight=130, attack_range=9, attack_cooldown=2.2, swim_frames=LJ_SWIM,
                 dash_frame=LJ_SWIM, bite_frame=LJ_SWIM + 1, fps=5.0, body=[11, 2], body_off=0, mouth=16, climb=0.9,
                 tilt=0.9, flip_cd=0.3, behind=0.25, turn_keep=0.5, drops=[],
                 desc="Loosejaw: a small black dragonfish, like a little barracuda, with a huge open lower jaw and a "
                      "glowing red light under its eye. It hangs still in the dark, then darts in a straight line, "
                      "snaps once and shoots on past.")),
    "strawberry_squid": (strawberry_squid, SQ_SWIM + 1, dict(D, ai="squid", disposition="hostile", hp=30, speed=16,
                         burst=130, accel=220, turn=5.0, contact_damage=12, notice=110, ink_range=24, ink_cd=5.0,
                         flee_time=2.5, ink_life=2.0, ink_radius=14, ink_dps=8, inked_time=3.0,
                         swim_frames=SQ_SWIM, jet_frame=SQ_SWIM, fps=5.0, body=[8, 3], body_off=0, mouth=12,
                         climb=1.4, tilt=1.2, flip_cd=0.15, behind=0.1, turn_keep=0.85, drops=[],
                         desc="Strawberry squid: a small red squid speckled with glowing spots, one eye huge and one "
                              "small. It keeps its distance; come within 3 tiles and it squirts a cloud of ink and jets "
                              "away. The ink hurts while you are in it and leaves you Inked: your glow snuffed out for "
                              "3 s. Touching the squid hurts too.")),
    "deep_angler": (deep_angler, ANG_SWIM + 2, dict(D, ai="ambusher", disposition="hostile", hp=120, speed=6, burst=150,
                    accel=260, turn=2.5, damage=34, sight=110, attack_range=12, attack_cooldown=2.8,
                    swim_frames=ANG_SWIM, dash_frame=ANG_SWIM, bite_frame=ANG_SWIM + 1, fps=3.0, body=[9, 6],
                    body_off=0, mouth=14, climb=0.6, tilt=0.6, flip_cd=0.5, behind=0.3, turn_keep=0.6,
                    light_col="bff8f0", light_k=1.0, light_energy=1.5, drops=[],
                    desc="Deep angler: a big-headed black anglerfish, its wide jaw full of needle teeth. The bright "
                         "lure on its rod lights up the caverns all around it - follow the light and it lunges.")),
    "alfonsino": (alfonsino, ALF_SWIM + 1, dict(D, ai="shoal", disposition="passive", hp=16, speed=18, burst=82,
                  accel=170, turn=5.0, damage=8, attack_range=7, attack_cooldown=1.1, anger_time=10.0, alert_range=120,
                  swim_frames=ALF_SWIM, bite_frame=ALF_SWIM, fps=6.0, body=[5, 3], body_off=0, mouth=8, climb=1.0,
                  tilt=1.0, flip_cd=0.12, behind=0.12, turn_keep=0.85, pack=[3, 5], drops=[],
                  desc="Alfonsino: small deep-red fish with enormous golden-ringed eyes, in schools of 3-5. "
                       "Harmless until you hit one - then the whole school turns on you and bites.")),
}


def build():
    out, entries = {}, []
    for name, (fn, n, extra) in SPECIES.items():
        cv = sheet([fn(i) for i in range(n)])
        out[name] = cv
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=n,
                            behaviour=extra["ai"], **extra))
    write_manifest("assets/creatures/dark.json", tag(entries))
    lin = Canvas(4 + sum(out[k].w + 6 for k in SPECIES), max(out[k].h for k in SPECIES) + 4)
    x = 2
    for k in SPECIES:
        lin.paste(out[k], x, 2)
        x += out[k].w + 6
    out["dark_lineup"] = lin
    return out
