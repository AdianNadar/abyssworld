"""Beginner Reef underground wildlife -> game/assets/creatures/<name>.png + reef_under.json.

Sheets face right; frames side by side. Behaviour in game:
  cruiser   whitetip reef shark (predator.gd)  slender cave patroller; passive, but hunts you when
                                               hit, and now and then snaps when you swim too close
  shoal     tang                (predator.gd)  blue tangs in groups of 3-4; hit one, they all bite
  moray     moray eel           (moray.gd)     lives in a wall burrow; only the head is a sprite (the
                                               body is drawn in game); lunges out a set distance
  hover     seahorse            (creature.gd)  bobs upright near coral, barely moving
  crawler   reef snail          (creature.gd)  creeps along the floor, withdraws into its shell
  school    cardinalfish, chromis, fairy basslet (fish_school.gd)  small cave-reef schools
Lanternjaws (creatures.json) also live down here.
"""
import math

from pixelkit import Canvas, ramp, shade
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag

from art.creatures.fauna import bend, eye, finish, sheet, EYE
from art.creatures.arctic import body_fill

EXPORT = {}
REVIEW = ["reef_under_lineup"]
U = dict(biome="reef")


# ---------------------------------------------------------------- whitetip reef shark
WT_SWIM, WT_BITE = 6, 2


def whitetip(f):
    """Whitetip reef shark (~1.7x your length): slender grey body, blunt rounded snout, and
    bright white tips on the first dorsal and the upper tail lobe. 0-5 swim, 6-7 bite."""
    top = ramp("wt_top", "#5c6670", dark=2, light=2)
    side = ramp("wt_side", "#7e8a94", dark=2, light=2)
    bel = ramp("wt_belly", "#d4d8d4", dark=1, light=1)
    tip = (244, 246, 244)
    cv = Canvas(60, 26)
    cy = 14
    bite = f >= WT_SWIM
    ph = (f if not bite else 1) / WT_SWIM * math.tau
    x0, x1 = 10, 56

    def rad(t):
        if t < 0.55:
            return 1.4 + 4.6 * (t / 0.55) ** 0.8
        return 6.0 * math.sqrt(max(0.0, 1 - ((t - 0.55) / 0.45) ** 2.2))
    body_fill(cv, x0, x1, cy, rad, top[2], side[2], bel[2], hump=0.08)
    sw = math.cos(ph)
    tl = 7 + 3 * abs(sw)
    cv.poly([(x0 + 2, cy - 1), (x0 - tl * 0.6, cy - 8 - abs(sw)), (x0 - tl * 0.2, cy - 2), (x0 - 1, cy + 1),
             (x0 - tl * 0.4, cy + 6), (x0 + 2, cy + 2)], side[1])
    cv.set(int(x0 - tl * 0.6) + 1, int(cy - 8 - abs(sw)) + 1, tip)                       # white tail tip
    cv.set(int(x0 - tl * 0.6) + 2, int(cy - 8 - abs(sw)) + 1, tip)
    cv.poly([(30, cy - 5), (35, cy - 12), (39, cy - 5)], top[1])                          # first dorsal
    for (x, y) in ((34, cy - 11), (35, cy - 11), (35, cy - 10), (34, cy - 10), (36, cy - 10)):
        cv.set(x, y, tip)
    cv.poly([(18, cy - 3), (20, cy - 6), (22, cy - 3)], top[1])
    pf = 1.5 * math.sin(ph + 1.0)
    cv.poly([(42, cy + 3), (35, cy + 9 + pf), (39, cy + 9 + pf), (46, cy + 4)], side[1])
    for i in range(4):
        cv.line(47 + i * 2, cy - 2, 46 + i * 2, cy + 1, top[0])
    bend(cv, ph, 2.4, 46, k=0.09, power=1.3)
    if bite:
        gape = 3 if f == WT_SWIM else 5
        cv.poly([(48, cy + 2), (59, cy + 1), (58, cy + 2 + gape), (50, cy + 3 + gape * 0.6)], (70, 22, 30))
        for x in range(50, 58, 2):
            cv.set(x, cy + 2, tip)
            cv.set(x + 1, cy + 1 + gape, tip)
    cv = finish(cv)
    cv.set(52, cy - 2, (20, 20, 26))
    return cv


# ---------------------------------------------------------------- tang
TANG_SWIM = 4


def tang(f):
    """Blue tang: an oval royal-blue body with a black 'palette' swoosh and a yellow tail.
    0-3 swim, 4 bite."""
    b = ramp("tang", "#2a62d8", dark=2, light=2)
    blk = (20, 24, 48)
    yel = ramp("tang_y", "#f4d23a", dark=1, light=1)
    cv = Canvas(19, 11)
    cy = 5
    bite = f == TANG_SWIM
    ph = (f if not bite else 0) / TANG_SWIM * math.tau
    cv.ellipse(10, cy, 6.5, 3.6, b[2])
    cv.poly([(15, cy - 2), (18, cy), (15, cy + 2)], b[2])                              # pointed snout
    cv.poly([(5, cy - 3), (10, cy - 5), (14, cy - 3)], b[1])                           # long dorsal
    cv.poly([(6, cy + 3), (10, cy + 5), (13, cy + 3)], b[1])                           # anal fin
    t = math.cos(ph)
    cv.poly([(4, cy), (0, cy - 4 + t * 0.6), (1.5, cy), (0, cy + 4 + t * 0.6)], yel[1])  # yellow tail
    for x in range(5, 15):                                                             # the black palette swoosh
        y = cy - 1 + int(round(-1.5 * math.sin((x - 5) / 10 * math.pi)))
        cv.set(x, y, blk)
        if 7 <= x <= 12:
            cv.set(x, y + 1, blk)
    bend(cv, ph, 0.6, 12, k=0.4)
    cv = finish(cv)
    if bite:
        cv.set(18, cy + 1, (40, 16, 30))
    cv.set(15, cy - 1, EYE)
    return cv


# ---------------------------------------------------------------- small school fish
def small_fish(f, body, fin, band=None, front=None, big_eye=False):
    """A 9px school fish: body ramp, fin colour, optional dark band, optional front colour."""
    cv = Canvas(10, 6)
    cy = 3
    cv.ellipse(5, cy, 3.6, 2.0, body[2])
    if front:
        cv.ellipse(6.5, cy, 2.2, 2.0, front[2])
    cv.poly([(4, cy - 1.5), (6, cy - 3), (7, cy - 1.5)], fin)
    t = (-1, 1)[f]
    cv.poly([(1.6, cy), (0, cy - 2 + t * 0.5), (0.8, cy), (0, cy + 2 + t * 0.5)], fin)
    if band:
        for y in range(1, 6):
            if cv.get(5, y)[3]:
                cv.set(5, y, band)
    cv = finish(cv)
    if big_eye:
        cv.set(7, cy - 1, (236, 240, 236)); cv.set(8, cy - 1, EYE); cv.set(8, cy, EYE)
    else:
        cv.set(8, cy - 1, EYE)
    return cv


def cardinalfish(f):
    """Cardinalfish: copper-orange night fish with a dark bar and huge eyes."""
    return small_fish(f, ramp("cardinal", "#e07a3a", dark=2, light=2), (180, 80, 40), band=(70, 30, 26), big_eye=True)


def chromis(f):
    """Blue-green chromis: tiny, iridescent turquoise, forked tail."""
    return small_fish(f, ramp("chromis", "#38c8c0", dark=2, light=2), (40, 150, 170))


def basslet(f):
    """Fairy basslet: violet front half fading into a bright yellow back."""
    return small_fish(f, ramp("basslet_y", "#f2d23c", dark=2, light=2), (220, 180, 40),
                      front=ramp("basslet_p", "#9a46d8", dark=2, light=2))


# ---------------------------------------------------------------- seahorse
def seahorse(f, col):
    """Seahorse: upright, curled tail, long snout, little crown; frame 1 = dorsal fin flutter."""
    b = ramp("seahorse_" + col, {"yellow": "#f0c040", "orange": "#e8782c"}[col], dark=2, light=2)
    cv = Canvas(9, 15)
    cv.ellipse(4, 3, 2.2, 2.0, b[2])                                    # head
    cv.line(6, 3, 8, 4, b[2])                                           # snout
    cv.set(3, 1, b[3])                                                  # crown
    cv.ellipse(4, 7, 2.4, 3.0, b[2])                                    # belly
    cv.line(4, 10, 4, 12, b[2])                                         # tail curling under
    cv.line(4, 12, 3, 13, b[2])
    cv.set(2, 13, b[2]); cv.set(2, 12, b[2]); cv.set(3, 11, b[1])
    for y in range(5, 10, 2):                                           # ridges
        cv.set(5, y, b[1])
    cv.line(2, 5 + f, 1, 7 + f, b[3])                                   # fluttering dorsal fin
    cv = finish(cv)
    cv.set(5, 3, EYE)
    return cv


# ---------------------------------------------------------------- reef snail
def snail(f):
    """Reef snail: banded spiral shell on a pale creeping foot with eye stalks.
    0-1 creep (the foot stretches), 2 = withdrawn into the shell."""
    sh = ramp("snail_shell", "#c86a4a", dark=3, light=2)
    band = ramp("snail_band", "#f0d8a0", dark=1, light=1)
    foot = ramp("snail_foot", "#d8c8a8", dark=2, light=1)
    cv = Canvas(12, 9)
    if f != 2:
        stretch = f
        cv.rect(1, 7, 10 + stretch, 8, foot[2])
        cv.line(9 + stretch, 6, 10 + stretch, 3, foot[2])              # eye stalks
        cv.line(10 + stretch, 6, 11 + stretch, 4, foot[2])
    cv.ellipse(5, 4.5, 4.2, 3.6, sh[2])
    for i, (x, y) in enumerate(((5, 4), (4, 3), (6, 2), (7, 4), (6, 6), (3, 6))):   # spiral bands
        cv.set(x, y, band[1] if i % 2 else sh[0])
    cv.set(3, 2, sh[3])
    cv = finish(cv)
    if f != 2:
        cv.set(10 + f, 3, EYE)
    return cv


# ---------------------------------------------------------------- moray eel head
def moray_head(f):
    """Moray eel head (the body is drawn in game): green-brown, mottled, a heavy jaw;
    frame 1 = mouth open wide, needle teeth."""
    b = ramp("moray", "#5e7a34", dark=2, light=2)
    spot = (46, 60, 26)
    bel = ramp("moray_b", "#9aac5a", dark=1, light=1)
    cv = Canvas(16, 10)
    cv.poly([(0, 1), (7, 0), (12, 1.5), (15, 3), (15, 4.5), (10, 5), (0, 7)], b[2])   # wedge head, tapering snout
    cv.poly([(0, 5), (9, 5), (0, 7)], bel[1])
    if f == 1:                                                     # the jaw drops open
        cv.poly([(6, 5), (15, 5), (14, 9), (6, 7)], (80, 26, 30))
        cv.line(6, 7, 14, 9, b[1])
        for x in (8, 10, 12, 14):
            cv.set(x, 5, (236, 232, 214))
            cv.set(x - 1, 8, (236, 232, 214))
    for (x, y) in ((2, 2), (4, 4), (6, 1), (2, 5), (8, 3), (10, 2)):
        cv.set(x, y, spot)
    cv = finish(cv)
    cv.set(11, 2, (230, 200, 60))
    cv.set(12, 2, EYE)
    return cv


MORAY_BODY = dict(body_col="#5e7a34", spot_col="#2e3c1a", belly_col="#9aac5a")

SPECIES = {
    "whitetip": (whitetip, WT_SWIM + WT_BITE, dict(U, ai="cruiser", disposition="passive", hp=110, speed=20, burst=82,
                 accel=70, turn=2.4, attack_turn=3.0, damage=16, close=34, snap_chance=0.25, attack_range=10,
                 attack_cooldown=1.0, give_up=300, chase_time=12.0, rest=6.0, swim_frames=WT_SWIM, bite_frame=WT_SWIM,
                 fps=5.0, body=[20, 5], body_off=-1, mouth=24, climb=0.8, tilt=0.6, flip_cd=0.6, behind=0.25,
                 turn_keep=0.6, drops=[["sharkfin", 0.5, 1, 1]],
                 desc="Whitetip reef shark: a slender grey shark with bright white tips on its dorsal fin and tail, "
                      "patrolling the big reef caverns. Leaves you alone - unless you hit it, or now and then when "
                      "you swim right up to it - then it hunts you for a while before calming down. At night it "
                      "comes up to cruise the Reef surface too.")),
    "tang": (tang, TANG_SWIM + 1, dict(U, ai="shoal", disposition="passive", hp=14, speed=18, burst=80, accel=170,
             turn=5.0, damage=6, attack_range=7, attack_cooldown=1.1, anger_time=10.0, alert_range=120,
             swim_frames=TANG_SWIM, bite_frame=TANG_SWIM, fps=6.0, body=[5, 4], body_off=0, mouth=8, climb=1.0,
             tilt=1.0, flip_cd=0.12, behind=0.12, turn_keep=0.85, pack=[3, 4], drops=[["snapper_glove", 0.03, 1, 1]],
             desc="Blue tang: royal-blue reef fish with a black palette mark and a yellow tail, in groups of 3-4. "
                  "Harmless until you hit one - then the whole group turns on you.")),
    "moray": (moray_head, 2, dict(U, ai="moray", disposition="hostile", hp=45, damage=14, reach=44, trigger=56,
              strike_speed=260.0, retract_speed=45.0, attack_cooldown=1.6, body_w=5, drops=[], **MORAY_BODY,
              desc="Moray eel: lives in a burrow in the cave walls with only its head showing, jaws working. Swim "
                   "close in front of it and it springs out a set distance and bites, then slides back in.")),
    "seahorse_yellow": ((lambda f: seahorse(f, "yellow")), 2, dict(U, ai="hover", disposition="friendly", hp=6, speed=5,
                        body=[3, 6], group="seahorse", drops=[],
                        desc="Seahorse (yellow): bobs upright near the coral, fins fluttering, hardly moving.")),
    "seahorse_orange": ((lambda f: seahorse(f, "orange")), 2, dict(U, ai="hover", disposition="friendly", hp=6, speed=5,
                        body=[3, 6], group="seahorse", drops=[],
                        desc="Seahorse (orange): bobs upright near the coral, fins fluttering, hardly moving.")),
    "reef_snail": (snail, 3, dict(U, ai="crawler", temper="hermit", disposition="friendly", hp=6, speed=4,
                   shell_frame=2, drops=[],
                   desc="Reef snail: creeps along the cave floor under a banded spiral shell and pulls back inside "
                        "when you come near.")),
    "cardinalfish": (cardinalfish, 2, dict(U, ai="school", disposition="friendly", hp=4,
                     school={"count": [5, 9], "speed": 14, "jitter": 0.6, "span": [70, 40]}, drops=[],
                     desc="Cardinalfish: little copper-orange fish with a dark bar and huge eyes, hanging in loose "
                          "groups in the reef caves.")),
    "chromis": (chromis, 2, dict(U, ai="school", disposition="friendly", hp=4,
                school={"count": [6, 10], "speed": 22, "jitter": 1.0, "span": [110, 50]}, drops=[],
                desc="Blue-green chromis: tiny turquoise fish flickering through the caverns in busy schools.")),
    "fairy_basslet": (basslet, 2, dict(U, ai="school", disposition="friendly", hp=4,
                      school={"count": [3, 5], "speed": 16, "jitter": 1.4, "span": [60, 34]}, drops=[],
                      desc="Fairy basslet: violet at the front, yellow at the back, darting about in small groups.")),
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
    write_manifest("assets/creatures/reef_under.json", tag(entries))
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
    out["reef_under_lineup"] = lin
    return out
