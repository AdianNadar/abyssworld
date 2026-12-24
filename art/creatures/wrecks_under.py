"""The Wrecks underground -> game/assets/creatures/<name>.png + wrecks_under.json.

Sheets face right; frames side by side. Behaviour in game:
  eel       ghost eel  (predator.gd)  a long see-through eel winding through the buried wrecks;
                                      when it sees you it slides in and bites, and its bite
                                      stings (the Stung debuff), then it backs off and comes again
  grouper   grouper    (predator.gd)  a slow, heavy, camouflaged fish (and its young); ignores you
                                      unless you come close, then lumbers after you and bites
  (none)    ghost louse (creature.gd) big pale isopods that drift slowly about where they infest;
                                      come close and they crawl at you and nip
  bonefish  bonefish   (predator.gd)  a fish skeleton drifting in the dark; when it sees you it
                                      shudders, then shoots at you in a locked straight line,
                                      unable to turn, and bursts into bones on whatever it hits,
                                      hurting everything close by
The drowned (ghost pirates) and ghostfish (wrecks.json) also live down here.
"""
import math

from pixelkit import Canvas, ramp
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag

from art.creatures.fauna import bend, finish, sheet
from art.creatures.arctic import body_fill

EXPORT = {}
REVIEW = ["wrecks_under_lineup"]
B = dict(biome="wrecks")
GHOST_EYE = (170, 255, 225)


# ---------------------------------------------------------------- ghost eel
EEL_SWIM = 6


def ghost_eel(f):
    """Ghost eel: a long, pale, half-transparent eel, its ribbon fin running the length of its
    back and belly, a row of glowing spots down its side and burning ghost-light eyes.
    0-5: a slow wave travels down the whole body; 6: bite (jaw open)."""
    b = ramp("ghost_eel", "#b8d6d4", dark=2, light=2)
    fin = ramp("ghost_eel_fin", "#6fd8c8", dark=2, light=2)
    cv = Canvas(46, 13)
    cy = 6.5
    ph = (f % EEL_SWIM) / EEL_SWIM * math.tau
    x0, x1 = 1, 39
    mid = []
    for x in range(x0, x1 + 1):
        t = (x - x0) / (x1 - x0)                                     # 0 tail .. 1 head
        amp = 3.0 * (1.0 - t) ** 1.2 if f < EEL_SWIM else 0.8 * (1.0 - t)
        y = cy + math.sin(ph + t * 7.5) * amp
        r = 0.3 + 1.3 * min(1.0, t * 2.0)
        mid.append((x, y, r))
    for x, y, r in mid:
        for yy in range(round(y - r), round(y + r) + 1):
            cv.set(x, yy, b[3] if yy < y - r * 0.3 else (b[2] if yy < y + r * 0.5 else b[1]))
    hy = mid[-1][1]
    cv.ellipse(41, hy, 3.2, 2.2, b[2])                               # head, a little wider than the neck
    cv.poly([(42, hy - 2), (45, hy - 0.5), (45, hy + 1), (42, hy + 2)], b[2])
    if f == EEL_SWIM:                                                # the jaw drops open
        cv.poly([(40, hy + 1), (45, hy + 1), (44, hy + 4), (40, hy + 2.5)], (40, 70, 72))
    cv = finish(cv)
    for x, y, r in mid[3:-4]:                                        # ragged ribbon fins (after the outline)
        if x % 4 != 0:
            cv.set(x, round(y - r - 1), fin[2] if x % 3 else fin[4])
        if x % 5 != 0 and x < x1 - 8:
            cv.set(x, round(y + r + 1), fin[1])
    for x, y, r in mid[4:-3:4]:                                      # glowing lateral spots
        cv.set(x, round(y), (150, 255, 220), 0.9)
    cv.line(39, round(hy - 1), 39, round(hy + 1), b[0])              # gill slit
    cv.set(42, round(hy - 1), GHOST_EYE, 1.0)
    cv.set(43, round(hy - 1), (255, 255, 255), 1.0)
    cv.line(41, round(hy + 1), 44, round(hy + 1), b[0])
    if f == EEL_SWIM:
        for x in (41, 43):
            cv.set(x, round(hy + 1), (236, 250, 246))
    return cv


# ---------------------------------------------------------------- bonefish
BONE_DRIFT, BONE_TELL, BONE_ZOOM = 2, 2, 3


def bonefish(f):
    """Bonefish: a fish skeleton - a big skull with ember eye sockets and a toothy jaw, a spine
    with curved ribs, and a fan of tail bones. 0-1 drift (tail bones sway, jaw works);
    2 = the tell (jaw gaping, eyes flared); 3 = zooming (tail straight, ribs swept back)."""
    bone = ramp("bonefish", "#d8d0b8", dark=3, light=1)
    cv = Canvas(22, 13)
    cy = 6
    zoom = f == BONE_ZOOM
    tell = f == BONE_TELL
    sway = 0 if zoom else (1 if f == 1 else -1 if f == 0 else 0)
    for k, a in enumerate((-0.6, 0.0, 0.6)):                         # tail fan
        cv.line(4, cy, 0, round(cy + a * 6 + sway), bone[2 if k != 1 else 3])
    cv.line(4, cy, 14, cy, bone[2])                                  # spine
    for x in range(5, 14, 2):
        cv.set(x, cy, bone[3])
    for i, x in enumerate(range(7, 14, 2)):                          # ribs
        lean = -1 if zoom else 0
        h = 3 + (1 if i in (1, 2) else 0)
        cv.line(x, cy - 1, x + lean, cy - h, bone[2])
        cv.line(x, cy + 1, x + lean, cy + h, bone[1])
    cv.line(6, cy - 1, 5 + (-1 if zoom else 0), cy - 3, bone[2])     # dorsal spine
    cv.ellipse(17, cy - 0.5, 3.6, 3.2, bone[3])                     # skull
    cv.poly([(19, cy - 2), (21, cy), (19, cy + 1)], bone[3])         # snout
    gape = 3 if tell else (1 if f == 1 else 0)
    cv.poly([(15, cy + 2), (21, cy + 1 + gape), (20, cy + 2 + gape), (15, cy + 3)], bone[2])   # lower jaw
    if gape:
        cv.line(16, cy + 2, 20, cy + 1 + gape, (20, 14, 18))
    cv = finish(cv, light=False)
    for x in (17, 19, 20):                                           # teeth
        cv.set(x, cy + 1, (244, 240, 226))
    ember = (255, 120, 60) if not tell else (255, 210, 120)
    cv.set(17, cy - 2, (30, 16, 16))
    cv.set(18, cy - 2, ember, 1.0 if tell else 0.8)
    cv.set(18, cy - 1, (30, 16, 16))
    if tell:
        cv.set(17, cy - 2, (255, 140, 70), 0.7)
    return cv


# ---------------------------------------------------------------- grouper
GROUP_SWIM = 4


def grouper(f, k=1.0):
    """Grouper: a heavy, deep-bodied fish with a huge underslung mouth, rounded fins and tail,
    mottled in browns and olive so it melts into the wreck timber. k scales it (1 = adult, a bit
    bigger than the player; 0.5 = young). 0-3 slow swim; 4-5 = bite (the great mouth gapes, then shuts)."""
    top = ramp("grp_top", "#4e3c28", dark=2, light=1)
    side = ramp("grp_side", "#7a6040", dark=2, light=2)
    bel = ramp("grp_belly", "#a89270", dark=1, light=1)
    blot = [(58, 44, 28), (96, 84, 52), (110, 92, 60)]
    W, Hh = round(46 * k), round(26 * k)
    cv = Canvas(W, Hh)
    cy = Hh * 0.5
    x0, x1 = round(7 * k), round(40 * k)
    rad = lambda t: (2.5 + 7.5 * math.sin(math.pi * min(1.0, 0.18 + t * 0.95)) ** 0.7) * k
    tw = 3.0 if f < GROUP_SWIM else 0.0
    cv.poly([(x0 + 3, cy - 3 * k), (1 * k, cy - 7 * k), (1 * k, cy + 7 * k), (x0 + 3, cy + 3 * k)], side[1])            # rounded tail
    cv.ellipse(1.5 * k, cy, 2.0 * k, 6.5 * k, side[1])
    cv.poly([(14 * k, cy - 7 * k), (20 * k, cy - 11 * k), (30 * k, cy - 10 * k), (34 * k, cy - 7 * k)], top[1])   # dorsal
    cv.poly([(15 * k, cy + 6 * k), (20 * k, cy + 10 * k), (26 * k, cy + 9 * k), (27 * k, cy + 6 * k)], side[1])   # anal fin
    body_fill(cv, x0, x1, cy, rad, top[2], side[2], bel[1], hump=0.12)
    cv.ellipse(39 * k, cy + 0.5 * k, 5.5 * k, 6.5 * k, side[2])                                 # big head
    gape = 3.5 * k if f == GROUP_SWIM else (2.0 * k if f > GROUP_SWIM else 0.8 * k)
    cv.poly([(37 * k, cy + 1 * k), (46 * k, cy - 0.5 * k), (46 * k, cy + 1 * k + gape),
             (38 * k, cy + 4 * k + gape)], bel[1])                                            # underslung jaw
    if f >= GROUP_SWIM:
        cv.poly([(39 * k, cy + 1.5 * k), (45 * k, cy + 0.5 * k), (45 * k, cy + gape), (39 * k, cy + 3 * k)], (48, 18, 18))
    cv.ellipse(28 * k, cy + 2 * k, 3.5 * k, 2.0 * k, side[1])                                 # pectoral fin
    import random
    rnd = random.Random(7)
    for i in range(int(60 * k * k)):                                                           # camouflage blotches
        x = rnd.uniform(x0, x1 + 3 * k)
        y = cy + rnd.uniform(-9, 8) * k
        if cv.get(round(x), round(y))[3]:
            c = blot[rnd.randrange(3)]
            cv.set(round(x), round(y), c)
            if k > 0.7 and rnd.random() < 0.5 and cv.get(round(x) + 1, round(y))[3]:
                cv.set(round(x) + 1, round(y), c)
    if f < GROUP_SWIM:
        bend(cv, f / GROUP_SWIM * math.tau, tw * k, pivot=round(30 * k), k=0.2)
    cv = finish(cv)
    ex, ey = round(41 * k), round(cy - 3 * k)
    cv.set(ex, ey, (220, 180, 60)); cv.set(ex + 1, ey, (20, 16, 10))
    if k > 0.7:
        cv.set(ex, ey + 1, (160, 120, 40))
    return cv


# ---------------------------------------------------------------- ghost louse
LOUSE_FRAMES = 3


def ghost_louse(f, k=1.0):
    """Ghost louse, side view: a giant isopod walking the ground. A tall arched back of distinct
    overlapping shell segments (each with a pale rim and a dark seam), a blunt head with a
    big dark eye and two long antennae sweeping forward, a fan of tail plates behind, and
    seven pairs of jointed legs under it. k = 1 is player-sized, 0.55 the usual half-size
    louse. Frames 0-1: walking (alternate legs step); 2: floating (legs tucked, dangling)."""
    sh = ramp("louse", "#b0a8c4", dark=3, light=2)
    leg = ramp("louse_leg", "#8c84a4", dark=2, light=1)
    W, Hh = max(14, round(34 * k)), max(9, round(17 * k))
    cv = Canvas(W, Hh)
    base = Hh - 1                                            # the ground line
    x0, x1 = 4 * k, 27 * k                                   # tail end .. head end of the shell
    top = base - 4 * k - 10 * k                              # top of the arch
    bot = base - 4 * k                                       # underside of the shell
    n = 7
    for i in range(n):                                       # legs: hip, knee (raised), foot on the ground
        hx = x0 + 3 * k + i * (x1 - x0 - 4 * k) / (n - 1)
        if f == 2:
            fx, fy = hx - 1.5 * k, bot + 3 * k               # floating: tucked, dangling
            kx, ky = hx - 1 * k, bot + 1.6 * k
        else:
            step = 1.6 * k * (1 if (i + f) % 2 else -1)       # alternate legs step forward / back
            lift = 0 if (i + f) % 2 else 1.0 * k
            fx, fy = hx + step, base - lift
            kx, ky = hx + step * 0.5 + 0.6 * k, bot + 1.2 * k - lift * 0.5
        cv.line(round(hx), round(bot), round(kx), round(ky), leg[1])
        cv.line(round(kx), round(ky), round(fx), round(fy), leg[2])
    xc = (x0 + x1) / 2
    rx, ry = (x1 - x0) / 2, (bot - top)
    for x in range(int(x0), int(x1) + 1):                    # the arched shell: a half-ellipse
        t = (x - xc) / rx
        if abs(t) > 1:
            continue
        h = ry * math.sqrt(1 - t * t)
        for y in range(round(bot - h), round(bot) + 1):
            cv.set(x, y, sh[2] if y > bot - h * 0.55 else sh[3])
    cv.poly([(x0 + 1, bot - 3 * k), (x0 - 3.5 * k, bot - 4.5 * k), (x0 - 3 * k, bot + 0.5 * k), (x0 + 1, bot)], sh[1])  # tail fan
    cv.ellipse(x1 + 1.2 * k, bot - 2.4 * k, 3.4 * k, 3.0 * k, sh[2])                                      # head
    segs = max(5, round(8 * k))
    for i in range(1, segs):                                 # distinct segments: dark seam + pale rim
        px = x0 + i * (x1 - x0) / segs
        t = (px - xc) / rx
        h = ry * math.sqrt(max(0.0, 1 - t * t))
        for y in range(round(bot - h), round(bot) + 1):
            if cv.get(round(px), y)[3]:
                cv.set(round(px), y, sh[0])
                if cv.get(round(px) + 1, y)[3]:
                    cv.set(round(px) + 1, y, sh[4] if y < bot - h * 0.5 else sh[3])
    cv = finish(cv)
    hx, hy = x1 + 1.2 * k, bot - 2.4 * k
    cv.line(round(hx + 2 * k), round(hy - 1.5 * k), min(W - 1, round(hx + 7 * k)), round(hy - 6 * k), sh[3])   # antennae
    cv.line(round(hx + 2.5 * k), round(hy - 0.5 * k), min(W - 1, round(hx + 7.5 * k)), round(hy - 2.5 * k), sh[2])
    cv.set(round(hx + 1), round(hy - 1), (40, 34, 56))                                                    # dark eye
    cv.set(round(hx + 1), round(hy - 2), (200, 255, 236))
    return cv


SPECIES = {
    "ghost_eel": (ghost_eel, EEL_SWIM + 1, dict(B, ai="eel", disposition="hostile", hp=60, speed=22, burst=70,
                  accel=110, turn=3.2, attack_turn=4.0, damage=16, sting="stung", sting_time=6.0, notice=110,
                  attack_range=8, attack_cooldown=1.6, swim_frames=EEL_SWIM, bite_frame=EEL_SWIM, fps=5.0,
                  body=[14, 2], body_off=4, mouth=22, climb=1.4, tilt=1.4, flip_cd=0.3, behind=0.2, turn_keep=0.8,
                  alpha=0.75, only_drops=True, drops=[],
                  desc="Ghost eel: a long, pale, see-through eel with a ribbon fin and glowing spots, winding "
                       "through the buried wrecks. When it sees you it slides in to bite; the bite stings "
                       "(3 damage per second for 6 s). Then it backs off and comes again.")),
    "grouper": ((lambda f: grouper(f, 1.0)), GROUP_SWIM + 2, dict(B, ai="grouper", disposition="passive", hp=220,
                speed=9, burst=44, accel=40, turn=1.6, attack_turn=2.0, damage=30, close=40, attack_range=12,
                attack_cooldown=1.6, give_up=200, chase_time=7.0, rest=5.0, swim_frames=GROUP_SWIM,
                bite_frame=GROUP_SWIM, fps=3.0, body=[17, 8], body_off=0, mouth=22, climb=0.5, tilt=0.5,
                flip_cd=1.0, behind=0.5, turn_keep=0.5, group="grouper", drops=[],
                desc="Grouper: a slow, heavy fish a little bigger than you, mottled brown and olive so it all but "
                     "vanishes against the wreck timber. It ignores you - until you come close. Then it lumbers "
                     "after you and bites with its huge mouth.")),
    "grouper_young": ((lambda f: grouper(f, 0.5)), GROUP_SWIM + 2, dict(B, ai="grouper", disposition="passive", hp=40,
                      speed=11, burst=52, accel=60, turn=2.4, attack_turn=3.0, damage=12, close=30, attack_range=7,
                      attack_cooldown=1.3, give_up=160, chase_time=6.0, rest=5.0, swim_frames=GROUP_SWIM,
                      bite_frame=GROUP_SWIM, fps=4.0, body=[9, 4], body_off=0, mouth=11, climb=0.6, tilt=0.6,
                      flip_cd=0.5, behind=0.3, turn_keep=0.6, group="grouper", young=True, drops=[],
                      desc="Young grouper: a small, blotchy brown grouper. Just as grumpy as the adults when you "
                           "come close, just less of a bite.")),
    "ghost_louse": ((lambda f: ghost_louse(f, 0.55)), LOUSE_FRAMES, dict(B, ai="crawler", temper="louse",
                    disposition="hostile", hp=30, speed=9, contact_damage=12, ground=True, side_view=True,
                    float_frame=2, float_chance=0.05, swim_frames=2, fps=4.0, alpha=0.9, group="ghost_louse",
                    only_drops=True, drops=[["isopod_husk", 1.0, 1, 1]],
                    desc="Ghost louse: a big pale isopod, about half your size, walking the floors of the buried "
                         "wrecks where they infest; now and then one kicks off and floats a little way. Come close "
                         "and it scuttles at you and nips. Drops an Isopod Husk.")),
    "ghost_louse_large": ((lambda f: ghost_louse(f, 1.0)), LOUSE_FRAMES, dict(B, ai="crawler", temper="louse",
                          disposition="hostile", hp=90, speed=6, contact_damage=22, ground=True, side_view=True,
                          float_frame=2, float_chance=0.03, swim_frames=2, fps=3.0, alpha=0.9, group="ghost_louse",
                          only_drops=True, drops=[["isopod_husk", 1.0, 2, 3]],
                          desc="Large ghost louse: a rarer isopod as big as you, walking the wreck-cave floors. Slow, "
                               "but it nips hard. Drops 2-3 Isopod Husks.")),
    "bonefish": (bonefish, BONE_DRIFT + 2, dict(B, ai="bonefish", disposition="hostile", hp=16, speed=6, zoom=230,
                 notice=130, tell=0.45, damage=30, blast=26, swim_frames=BONE_DRIFT, tell_frame=BONE_TELL,
                 zoom_frame=BONE_ZOOM, fps=3.0, body=[7, 3], body_off=2, mouth=10, climb=1.5, tilt=1.5, flip_cd=0.2,
                 behind=0.2, turn_keep=0.8, only_drops=True, drops=[["bone", 0.12, 1, 1]],
                 desc="Bonefish: a drifting fish skeleton with ember eyes. When it sees you it shudders, then "
                      "shoots at you in a straight line - it can't turn once it goes - and bursts into bones on "
                      "whatever it hits, hurting everything close by.")),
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
    for e in entries:                       # 1 in 20 of everything in The Wrecks drops a ghost pearl fragment
        if e.get("category") == "creature":
            e["drops"] = list(e.get("drops", [])) + [["ghost_pearl_fragment", 0.05, 1, 1]]
    write_manifest("assets/creatures/wrecks_under.json", tag(entries))
    lin = Canvas(4 + sum(out[k].w + 6 for k in SPECIES), max(out[k].h for k in SPECIES) + 4)
    x = 2
    for k in SPECIES:
        lin.paste(out[k], x, 2)
        x += out[k].w + 6
    out["wrecks_under_lineup"] = lin
    return out
