"""Beginner Reef underground wildlife -> game/assets/creatures/<name>.png + reef_under.json.

Sheets face right; frames side by side. Behaviour in game:
  cruiser   whitetip reef shark (predator.gd)  slender cave patroller; passive, but hunts you when
                                               hit, and now and then snaps when you swim too close
  shoal     tang                (predator.gd)  blue tangs in groups of 3-4; hit one, they all bite
  moray     moray eel           (moray.gd)     lives in a wall burrow; only the head is a sprite (the
                                               body is drawn in game); lunges out a set distance
  (seahorses moved to art/creatures/seahorses.py)
  crawler   reef snail          (creature.gd)  creeps along the floor, withdraws into its shell
  school    cardinalfish, chromis, fairy basslet (fish_school.gd)  small cave-reef schools
Lanternjaws (creatures.json) also live down here.
"""
import math
import random

from pixelkit import Canvas, ramp, shade
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag

from art.creatures.fauna import bend, eye, finish, sheet, EYE
from art.creatures.arctic import body_fill
from art.creatures import sharks

EXPORT = {}
REVIEW = ["reef_under_lineup"]
U = dict(biome="reef")


# ---------------------------------------------------------------- whitetip reef shark
WT_SWIM, WT_BITE = 6, 2


SHARK_LOOKS = {   # top, side, belly, fin tips
    "whitetip": ("#5c6670", "#7e8a94", "#d4d8d4", (244, 246, 244)),
    "lead_grey": ("#3e4648", "#5a6466", "#c8ccc4", (30, 32, 36)),      # lead grey: dark, black-edged fins
}


def whitetip(f, look="whitetip"):
    """Whitetip reef shark (~1.7x your length): slender grey body, blunt rounded snout, and
    bright white tips on the first dorsal and the upper tail lobe. 0-5 swim, 6-7 bite.
    look "lead_grey": the same body in dark lead grey with sooty black fin tips."""
    tc, sc, bc, tip = SHARK_LOOKS[look]
    top = ramp(f"{look}_top", tc, dark=2, light=2)
    side = ramp(f"{look}_side", sc, dark=2, light=2)
    bel = ramp(f"{look}_belly", bc, dark=1, light=1)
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
            cv.set(x, cy + 2, (244, 246, 244))
            cv.set(x + 1, cy + 1 + gape, (244, 246, 244))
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
SEAHORSE_COLS = {"yellow": ("#f0c040", "#fff0a0"), "orange": ("#e8782c", "#ffd0a0"), "purple": ("#9a4ad0", "#f0b0ff")}


def seahorse(f, col):
    """Seahorse (30% bigger than before, 12x20): upright S-curve, a crowned head on a bent neck,
    long tube snout, ridged rings down the belly, a tail curled into a spiral, pale speckles.
    Frame 1 = dorsal fin flutter."""
    bc, sc = SEAHORSE_COLS[col]
    b = ramp("seahorse_" + col, bc, dark=2, light=2)
    sp = ramp("seahorse_s_" + col, sc, dark=1, light=1)
    cv = Canvas(12, 20)
    cv.ellipse(5.5, 3.5, 2.6, 2.4, b[2])                                 # head
    cv.poly([(7, 2.6), (11, 4.2), (11, 5.4), (7, 5)], b[2])              # tube snout
    cv.poly([(4, 1.4), (4.6, -0.2), (5.6, 1), (6.4, -0.2), (6.8, 1.4)], b[3])   # crown (coronet)
    cv.ellipse(4.6, 6.6, 1.8, 1.8, b[2])                                 # neck
    cv.ellipse(5.4, 10, 3.2, 3.6, b[2])                                  # belly (pouch forward)
    cv.ellipse(6.4, 10.6, 1.8, 2.6, b[3])
    cv.line(5, 13, 4, 16, b[2]); cv.line(6, 13, 5, 16, b[2])            # tail
    for (x, y) in ((4, 17), (3, 17), (2, 16), (2, 15), (3, 14), (4, 15)):
        cv.set(x, y, b[1])                                                # spiral curl
    for y in range(7, 14, 2):                                             # belly rings
        cv.line(3, y, 8, y, b[1])
    fl = (0, 1)[f]
    cv.poly([(2.4, 8), (0, 9 + fl), (0.4, 11.6 - fl), (2.6, 11)], sp[0])  # fluttering dorsal fin
    cv = finish(cv)
    for (x, y) in ((5, 9), (7, 11), (4, 12), (6, 2)):
        if cv.get(x, y)[3]:
            cv.set(x, y, sp[1])
    cv.set(7, 3, EYE); cv.set(6, 3, (240, 240, 230))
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


# ---------------------------------------------------------------- moray eel heads
MORAYS = {
    # green moray: one deep olive-green all over (its yellow mucus over blue skin), a faint mottle
    "moray": dict(base="#3e5a22", mark="#3a5020", pale="#6e8a3a", jaw="#5a7630", pattern="mottle",
                  body_col="#4e6a2a", spot_col="#34481c", belly_col="#5e7a30"),
    # honeycomb moray: pale yellow spots packed in a dark brown net
    "honeycomb_moray": dict(base="#3a2a1a", mark="#2a1c10", pale="#e8d27a", jaw="#4a3420", pattern="net",
                            body_col="#e0c870", spot_col="#3a2a1a", belly_col="#e8d27a"),
}
MORAY_W, MORAY_H = 24, 16


def moray_head(f, sp="moray"):
    """Moray eel head, facing right (the body is drawn in game and the head is cropped where it
    sinks into its burrow): a heavy, tall head with bulging jaw muscles behind the eye, a blunt
    rounded snout with little tube nostrils, a small pale-ringed eye set high and forward, a
    round gill spot, and a long hooked jaw that always hangs a little open - morays breathe by
    gaping. Frame 1 = jaws wide, needle teeth top and bottom."""
    S = MORAYS[sp]
    b = ramp(sp + "_h", S["base"], dark=2, light=2)
    pale = ramp(sp + "_p", S["pale"], dark=1, light=1)
    jaw = ramp(sp + "_j", S["jaw"], dark=1, light=1)
    cv = Canvas(MORAY_W, MORAY_H)
    cy = 7
    gape = 4.5 if f == 1 else 1.2
    # skull: neck (joins the 8 px body) -> bulging nape -> sloping forehead -> blunt snout
    cv.poly([(0, cy - 4), (5, cy - 5), (9, cy - 6.2), (14, cy - 5.4), (19, cy - 3.6), (22, cy - 1.8),
             (23, cy), (22.5, cy + 1), (10, cy + 1.5), (0, cy + 4)], b[2])
    cv.line(6, cy - 4, 12, cy - 4, b[3])                               # light along the jaw-muscle bulge
    cv.line(13, cy - 3, 16, cy - 3, b[3])
    # lower jaw, hanging open (hooked tip)
    jt = cy + 1 + gape
    cv.poly([(9, cy + 1.5), (22, jt - 0.5), (22.5, jt + 0.8), (20, jt + 1.6), (9, cy + 4.5), (0, cy + 4.5)], jaw[1])
    cv.poly([(10, cy + 1.6), (22.5, cy + 1), (22, jt - 0.5), (11, cy + 2.4)], (70, 20, 26))   # mouth inside
    for x in range(0, 23):                                             # shade: darker crown, light on the cheek
        for y in range(0, cy - 3):
            p = cv.get(x, y)
            if p[3] and p[:3] == tuple(b[2]):
                cv.set(x, y, b[1])
    if S["pattern"] == "net":                                          # honeycomb: 2x2 pale spots, 1 px dark net
        rng = random.Random(4)
        for gy in range(-2, 4):
            for gx in range(-1, 8):
                x0 = 1 + gx * 3 + (1 if gy % 2 else 0)
                y0 = cy - 5 + gy * 3
                drop = rng.randrange(4)
                for k, (dx, dy) in enumerate(((0, 0), (1, 0), (0, 1), (1, 1))):
                    x, y = x0 + dx, y0 + dy
                    q = cv.get(x, y)
                    if k != drop and q[3] and q[:3] != (70, 20, 26) and x < 21:
                        cv.set(x, y, pale[1] if y < cy + 1 else pale[0])
    else:                                                              # green: a faint darker mottle
        for (x, y) in ((2, cy - 2), (5, cy + 1), (7, cy - 4), (12, cy - 3), (15, cy - 1), (3, cy + 3), (18, cy - 2)):
            cv.set(x, y, b[0])
    cv = finish(cv, light=False)
    teeth = (238, 234, 216)
    for x in range(13, 23, 2):                                         # needle teeth
        cv.set(x, cy + 1 if x > 18 else cy + 2, teeth)
        if f == 1:
            cv.set(x - 1, round(cy + 1 + gape * (x - 9) / 13) - 1, teeth)
    cv.set(23, cy - 2, b[3]); cv.set(23, cy - 3, b[1])                 # tube nostril on the snout
    cv.set(6, cy + 2, b[0])                                            # gill opening
    ring = (226, 210, 150)
    for (dx, dy) in ((-1, 0), (1, 0), (0, -1), (0, 1)):                # eye: pale ring round a dark pupil
        cv.set(17 + dx, cy - 3 + dy, ring)
    cv.set(17, cy - 3, (12, 10, 14))
    return cv


MORAY_BODY = {k: MORAYS["moray"][k] for k in ("body_col", "spot_col", "belly_col")}
MORAY_DEF = dict(U, ai="moray", disposition="hostile", hp=45, damage=14, reach=46, trigger=52,
                 strike_speed=300.0, retract_speed=45.0, attack_cooldown=1.6, body_w=8, head_w=MORAY_W, drops=[])


SPECIES = {
    "whitetip": ((lambda f: sharks.shark(f, sharks.WHITETIP)), sharks.SWIM + sharks.BITE, dict(U, ai="cruiser", disposition="passive", hp=110, speed=20, burst=82,
                 accel=70, turn=2.4, attack_turn=3.0, damage=16, close=34, snap_chance=0.25, attack_range=10,
                 attack_cooldown=1.0, give_up=300, chase_time=12.0, rest=6.0, swim_frames=sharks.SWIM, bite_frame=sharks.SWIM, jaws={"open": sharks.SWIM, "wide": sharks.SWIM + 1, "snap": sharks.SWIM + 2, "open_at": 36},
                 fps=8.0, body=[22, 5], body_off=-1, mouth=29, climb=0.8, tilt=0.6, flip_cd=0.6, behind=0.25,
                 turn_keep=0.6, drops=[["sharkfin", 0.5, 1, 1]],
                 desc="Whitetip reef shark: a slender grey shark with bright white tips on its dorsal fin and tail, "
                      "patrolling the big reef caverns. Leaves you alone - unless you hit it, or now and then when "
                      "you swim right up to it - then it hunts you for a while before calming down. At night it "
                      "comes up to cruise the Reef surface too.")),
    "lead_grey_shark": ((lambda f: sharks.shark(f, sharks.LEAD_GREY)), sharks.SWIM + sharks.BITE, dict(U, ai="cruiser",
                 disposition="passive", hp=110, speed=20, burst=82,
                 accel=70, turn=2.4, attack_turn=3.0, damage=16, close=34, snap_chance=0.25, attack_range=10,
                 attack_cooldown=1.0, give_up=300, chase_time=12.0, rest=6.0, swim_frames=sharks.SWIM, bite_frame=sharks.SWIM, jaws={"open": sharks.SWIM, "wide": sharks.SWIM + 1, "snap": sharks.SWIM + 2, "open_at": 36},
                 fps=8.0, body=[22, 5], body_off=-1, mouth=29, climb=0.8, tilt=0.6, flip_cd=0.6, behind=0.25,
                 turn_keep=0.6, drops=[["sharkfin", 0.5, 1, 1]],
                 desc="Lead grey shark: a dark slate reef shark with a pointed snout, every fin tipped black and a pale flash along its flank, a cousin of the "
                      "whitetip that behaves just like it: patrols the reef caverns, leaves you alone unless you hit "
                      "it or crowd it, then hunts you for a while. At night it comes up to the Reef surface too.")),
    "tang": (tang, TANG_SWIM + 1, dict(U, ai="shoal", disposition="passive", hp=14, speed=18, burst=80, accel=170,
             turn=5.0, damage=6, attack_range=7, attack_cooldown=1.1, anger_time=10.0, alert_range=120,
             swim_frames=TANG_SWIM, bite_frame=TANG_SWIM, fps=6.0, body=[5, 4], body_off=0, mouth=8, climb=1.0,
             tilt=1.0, flip_cd=0.12, behind=0.12, turn_keep=0.85, pack=[3, 4], drops=[["snapper_glove", 0.03, 1, 1]],
             desc="Blue tang: royal-blue reef fish with a black palette mark and a yellow tail, in groups of 3-4. "
                  "Harmless until you hit one - then the whole group turns on you.")),
    "moray": (moray_head, 2, dict(MORAY_DEF, pattern="mottle", **MORAY_BODY,
              desc="Green moray: a thick olive-green eel hidden in a burrow in the cave walls - all you see is the "
                   "tip of its blunt snout and one small eye, its mouth slowly working. Swim close in front of it "
                   "and it explodes out and bites, then slides back in.")),
    "honeycomb_moray": ((lambda f: moray_head(f, "honeycomb_moray")), 2, dict(MORAY_DEF, pattern="net",
              **{k: MORAYS["honeycomb_moray"][k] for k in ("body_col", "spot_col", "belly_col")},
              desc="Honeycomb moray: a moray of pale yellow spots in a dark brown net, just as well hidden in the "
                   "cave walls - only the snout pokes out. Get close in front of its hole and it strikes.")),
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
