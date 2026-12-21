"""The Dead Swarm (boss #2, summoned at night above The Wrecks) -> game/assets/creatures/dead_swarm/.

A swarm boss: a pulsing ghost-pearl core that every ghost in the swarm circles. dead_swarm.gd
simulates and draws all of it; this script draws the pieces (all face right):
  core              the pearl core, 16 x 16: frame 0 whole, frame 1 cracked (the last hit)
  damned_fish       6 swim frames: a ghostfish gone feral - spiked back and belly, hooked jaw,
                    red glowing eyes
  wrecked_mini      4 swim frames, 9 x 6: tiny ghost fry (between plankton and a small fish),
                    one cyan glowing eye
  vengeful_snapper  4 swim + 1 bite frame, bass-sized: a deep-bodied ghost snapper with a huge
                    fanged jaw and violet glowing eyes
  amalgam           4 frames: a knot of ghost fish fused into one streaming projectile (attack 1)
  shark             6 swim + 1 bite frame: the half-health form, twice the size of a bull shark,
                    its spectral hide a mosaic of the fused fish (eyes glowing all over it)
dead_swarm.png is the Fishapedia picture (the core with its swarm round it).
"""
import math
import random

from pixelkit import Canvas, ramp, shade
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag
from art.creatures.fauna import bend, finish, sheet

EXPORT = {}
REVIEW = ["dead_swarm_parts", "dead_swarm"]
DIR = "game/assets/creatures/dead_swarm/"

GHOST = ramp("dswarm_ghost", "#b9c6d0", dark=2, light=2)
GFIN = ramp("dswarm_fin", "#8ea6b4", dark=2, light=1)
DAMNED = ramp("dswarm_damned", "#a7a6b4", dark=2, light=2)
SNAP = ramp("dswarm_snap", "#b4a6c8", dark=2, light=2)
PEARL = ramp("dswarm_pearl", "#b8a8f0", dark=2, light=2)
RED_EYE = (255, 70, 60)
CYAN_EYE = (150, 255, 230)
VIO_EYE = (226, 150, 255)
TOOTH = (236, 232, 240)

SWIM = 6
MINI = 4
SNAP_SWIM = 4
AMALGAM = 4
SHARK_SWIM = 6


# ---------------------------------------------------------------- core
def core(cracked=False):
    cv = Canvas(16, 16)
    cv.ellipse(7.5, 7.5, 6.6, 6.6, PEARL[1])
    cv.ellipse(7.5, 7.5, 5.4, 5.4, PEARL[2], emit=0.45)
    cv.ellipse(7.0, 7.0, 3.6, 3.6, PEARL[3], emit=0.7)
    cv.ellipse(6.5, 6.5, 1.8, 1.8, PEARL[4], emit=1.0)
    for a in range(3):                                         # the swirl of souls inside
        t0 = a * math.tau / 3
        for i in range(6):
            r = 1.5 + i * 0.75
            x, y = 7.5 + math.cos(t0 + i * 0.5) * r, 7.5 + math.sin(t0 + i * 0.5) * r
            cv.set(round(x), round(y), PEARL[4] if i < 3 else PEARL[3], 0.9)
    cv.set(5, 4, (255, 255, 255), 1.0)
    cv.set(4, 5, (255, 255, 255), 0.8)
    cv = shade.outline(cv, darken=3)
    if cracked:
        for (x0, y0, x1, y1) in ((8, 1, 7, 6), (7, 6, 10, 9), (10, 9, 9, 14), (7, 6, 3, 8)):
            cv.line(x0, y0, x1, y1, (40, 24, 60), 0.0)
        cv.set(8, 7, (255, 240, 255), 1.0)
    return cv


# ---------------------------------------------------------------- damned fish
def damned(f):
    """A ghostfish gone feral: spines along back and belly, a hooked jaw, red eyes."""
    cv = Canvas(28, 18)
    cy = 9
    ph = f / SWIM * math.tau
    w = math.sin(ph)
    for k in range(3):                                         # torn veil tail
        a = -0.6 + k * 0.6
        pts = [(7, cy + a * 1.5)]
        for i in range(1, 6):
            pts.append((7 - i * 1.2, cy + a * (2 + i * 0.9) + math.sin(ph - i * 0.7) * i * 0.4))
        for p0, p1 in zip(pts, pts[1:]):
            cv.line(round(p0[0]), round(p0[1]), round(p1[0]), round(p1[1]), GFIN[1 + (k % 2)])
    cv.ellipse(13, cy, 7, 3.8, DAMNED[2])
    cv.poly([(17, cy - 3.5), (24, cy - 1), (25, cy + 1), (22, cy + 1.5), (24, cy + 3), (17, cy + 3.5)], DAMNED[2])
    for i in range(5):                                         # spikes: back
        x = 8 + i * 2.4
        cv.line(round(x), cy - 3, round(x - 1.5 + w * 0.5), cy - 7 - (i % 2), DAMNED[3])
    for i in range(3):                                         # spikes: belly
        x = 10 + i * 3
        cv.line(round(x), cy + 3, round(x - 2 + w * 0.5), cy + 6, DAMNED[3])
    cv = finish(cv)
    cv.line(7, cy, 17, cy, DAMNED[0])                          # spine showing through
    for x in range(9, 17, 2):
        cv.set(x, cy - 1, DAMNED[1]); cv.set(x, cy + 1, DAMNED[1])
    cv.set(22, cy + 2, TOOTH); cv.set(23, cy + 2, TOOTH)       # hooked jaw, fangs bared
    cv.line(20, cy + 1, 24, cy + 1, DAMNED[0])
    cv.set(20, cy - 1, RED_EYE, 1.0); cv.set(21, cy - 1, (255, 190, 170), 1.0)
    cv.set(19, cy - 1, RED_EYE, 0.7); cv.set(20, cy - 2, RED_EYE, 0.5)   # angry brow glow
    return cv


# ---------------------------------------------------------------- wrecked mini
def mini(f):
    cv = Canvas(10, 7)
    cy = 3
    ph = f / MINI * math.tau
    cv.ellipse(5, cy, 2.6, 1.7, GHOST[2])
    cv.set(8, cy, GHOST[2])
    t = round(math.sin(ph) * 1.2)
    cv.line(2, cy, 0, cy - 1 + t, GFIN[2])
    cv.line(2, cy, 0, cy + 1 + t, GFIN[2])
    cv = shade.outline(cv, darken=3)
    cv.set(6, cy - 1, CYAN_EYE, 1.0)
    cv.set(3, cy, GHOST[0])
    return cv


# ---------------------------------------------------------------- vengeful snapper
def snapper(f):
    """A deep-bodied ghost snapper, bass-sized, with a fanged gape (frame 4 = bite)."""
    cv = Canvas(36, 22)
    cy = 11
    bite = f == SNAP_SWIM
    ph = (0 if bite else f) / SNAP_SWIM * math.tau
    cv.poly([(2, cy - 4), (8, cy), (2, cy + 4), (0, cy + 5), (1, cy), (0, cy - 5)], GFIN[2])   # ragged tail
    cv.ellipse(16, cy, 10, 6.5, SNAP[2])
    cv.poly([(22, cy - 6), (31, cy - 2), (32, cy), (24, cy + 6)], SNAP[2])                  # sloped head
    cv.poly([(9, cy - 5), (14, cy - 10), (19, cy - 9), (23, cy - 6)], GFIN[1])             # spiny dorsal
    cv.poly([(12, cy + 5), (15, cy + 9), (18, cy + 5)], GFIN[1])
    cv = finish(cv)
    if bite:                                                   # jaws thrown wide
        cv.poly([(25, cy), (34, cy - 4), (35, cy + 5), (26, cy + 2)], (0, 0, 0, 0))
        cv.poly([(26, cy + 2), (35, cy + 5), (33, cy + 8), (25, cy + 5)], SNAP[1])
        for x in range(27, 35, 2):
            cv.set(x, cy - 1 - (x - 27) // 3, TOOTH); cv.set(x, cy + 3 + (x - 27) // 4, TOOTH)
    else:
        cv.line(24, cy + 2, 31, cy + 1, SNAP[0])
        for x in range(25, 31, 2):
            cv.set(x, cy + 3, TOOTH)
    for x in range(8, 22, 3):                                  # ribs showing through
        cv.line(x, cy - 3, x + 1, cy + 3, SNAP[1])
    cv.line(8, cy, 23, cy, SNAP[0])
    cv.set(25, cy - 3, VIO_EYE, 1.0); cv.set(26, cy - 3, (255, 230, 255), 1.0)
    cv.set(24, cy - 3, VIO_EYE, 0.6); cv.set(25, cy - 4, VIO_EYE, 0.6)
    if not bite:
        cv = bend(cv, ph, 1.2, 22)
    return cv


# ---------------------------------------------------------------- amalgam (attack 1 projectile)
def amalgam(f):
    """A knot of ghost fish fused into one streaming mass: faces and eyes at the front, the
    bodies pulled out into wisps behind."""
    rnd = random.Random(7)
    cv = Canvas(30, 18)
    cy = 9
    ph = f / AMALGAM * math.tau
    for k in range(7):                                         # streaming wisps behind
        y0 = cy - 5 + k * 1.6
        pts = [(18, y0)]
        for i in range(1, 7):
            pts.append((18 - i * 2.6, y0 + math.sin(ph + k + i * 0.8) * (0.4 + i * 0.25) + (y0 - cy) * i * 0.08))
        for p0, p1 in zip(pts, pts[1:]):
            cv.line(round(p0[0]), round(p0[1]), round(p1[0]), round(p1[1]), GFIN[1 + (k % 2)])
    cv.ellipse(20, cy, 7, 5.5, GHOST[2])
    for k in range(5):                                         # fused heads bulging out of it
        a = -1.2 + k * 0.6 + math.sin(ph + k) * 0.08
        x, y = 20 + math.cos(a) * 6, cy + math.sin(a) * 5
        cv.ellipse(x, y, 2.6, 2.0, GHOST[3])
    cv = finish(cv)
    for k in range(6):                                         # many eyes
        a = -1.1 + k * 0.45 + rnd.uniform(-0.1, 0.1)
        x, y = round(20 + math.cos(a) * 5.5), round(cy + math.sin(a) * 4.2)
        cv.set(x, y, [RED_EYE, CYAN_EYE, VIO_EYE][k % 3], 1.0)
    cv.set(22, cy, (255, 255, 255), 1.0)
    return cv


# ---------------------------------------------------------------- the shark form
def _shark_base():
    """Twice a bull shark: 180 x 66 spectral silhouette, mosaic of fused fish inside."""
    cv = Canvas(184, 70)
    cy = 36
    top = [(4, cy - 2), (30, cy - 9), (70, cy - 17), (110, cy - 18), (140, cy - 15), (162, cy - 10), (176, cy - 4), (180, cy + 1)]
    bot = [(178, cy + 6), (166, cy + 12), (140, cy + 16), (100, cy + 18), (60, cy + 13), (30, cy + 6), (4, cy + 2)]
    cv.poly(top + bot, GHOST[2])
    cv.poly([(80, cy - 16), (100, cy - 40), (106, cy - 38), (112, cy - 17)], GHOST[2])        # tall first dorsal
    cv.poly([(28, cy - 6), (36, cy - 14), (40, cy - 7)], GHOST[2])                         # second dorsal
    cv.poly([(118, cy + 14), (96, cy + 34), (92, cy + 32), (104, cy + 14)], GHOST[2])        # pectoral
    cv.poly([(56, cy + 12), (50, cy + 20), (62, cy + 13)], GHOST[2])
    cv.poly([(10, cy), (0, cy - 28), (4, cy - 28), (20, cy - 2)], GHOST[2])                  # tail: upper lobe
    cv.poly([(10, cy + 1), (2, cy + 20), (6, cy + 20), (20, cy + 2)], GHOST[2])              # lower lobe
    cv.ellipse(120, cy + 9, 44, 6, GHOST[3])                                                 # pale belly
    mask = cv.opaque.copy()
    # the mosaic: outlines of the fish it is made of
    rnd = random.Random(3)
    tries = 0
    placed = []
    while tries < 900 and len(placed) < 70:
        tries += 1
        x, y = rnd.randint(8, 172), rnd.randint(2, 66)
        kind = rnd.choice(["d", "d", "m", "m", "m", "s"])
        rx, ry = {"d": (5, 2.5), "m": (2.5, 1.5), "s": (7, 4)}[kind]
        ok = all(mask[min(69, max(0, int(y + dy))), min(183, max(0, int(x + dx)))]
                 for dx in (-rx - 1, 0, rx + 1) for dy in (-ry - 1, 0, ry + 1))
        if not ok or any(abs(x - px) < rx + pr + 1 and abs(y - py) < ry + pq + 1 for px, py, pr, pq in placed):
            continue
        placed.append((x, y, rx, ry))
        cv.ellipse(x, y, rx, ry, GHOST[1], fill=False)
        cv.set(round(x - rx - 1), round(y - 1), GHOST[1]); cv.set(round(x - rx - 1), round(y + 1), GHOST[1])   # tail notch
        eye = {"d": RED_EYE, "m": CYAN_EYE, "s": VIO_EYE}[kind]
        cv.set(round(x + rx * 0.55), round(y - ry * 0.3), eye, 0.9)
    cv = finish(cv)
    for x in range(30, 160, 6):                               # the spine glows faintly through
        cv.set(x, cy + 1, GHOST[0])
    for x in (146, 152, 158):                                  # gill slits
        cv.line(x, cy - 2, x - 2, cy + 8, GHOST[0])
    return cv, cy


def shark(f):
    base, cy = _shark_base()
    cv = base.copy()
    bite = f == SHARK_SWIM
    if bite:                                                   # jaws thrown open
        cv.poly([(158, cy + 3), (184, cy - 2), (184, cy + 20), (160, cy + 10)], (0, 0, 0, 0))
        cv.poly([(158, cy + 9), (180, cy + 18), (176, cy + 22), (154, cy + 14)], GHOST[1])
        for x in range(162, 181, 3):
            cv.line(x, cy + 2 - (x - 162) // 6, x + 1, cy + 5 - (x - 162) // 6, TOOTH)
            cv.line(x - 2, cy + 12 + (x - 162) // 5, x - 1, cy + 9 + (x - 162) // 5, TOOTH)
    else:
        cv.line(156, cy + 7, 176, cy + 4, GHOST[0])
        for x in range(160, 175, 3):
            cv.set(x, cy + 6, TOOTH)
    for dx, dy, e in ((168, cy - 5, 1.0), (169, cy - 5, 1.0), (167, cy - 5, 0.7), (168, cy - 6, 0.6)):
        cv.set(dx, dy, RED_EYE if (dx, dy) != (169, cy - 5) else (255, 200, 190), e)
    if not bite:
        cv = bend(cv, f / SHARK_SWIM * math.tau, 4.0, 120, k=0.05)
    return cv


# ---------------------------------------------------------------- Fishapedia picture
def portrait(parts):
    rnd = random.Random(11)
    cv = Canvas(96, 64)
    c = (48, 32)
    for i in range(22):
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(14, 30)
        k = rnd.choice(["mini", "mini", "damned", "damned", "snapper"]) if i > 2 else "snapper"
        spr = parts[k]
        fw = spr.w // {"mini": MINI, "damned": SWIM, "snapper": SNAP_SWIM + 1}[k]
        fr = Canvas(fw, spr.h)
        fr.px = spr.px[:, :fw].copy()
        fr.emit = spr.emit[:, :fw].copy()
        if math.cos(a + math.pi / 2) < 0:                     # circling: the left side swims left
            fr = fr.flip_x()
        x, y = c[0] + math.cos(a) * r * 1.4 - fw / 2, c[1] + math.sin(a) * r - spr.h / 2
        cv.paste(fr, round(x), round(y))
    cv.paste(parts["core"].copy(), c[0] - 8, c[1] - 8)
    t = cv.trim(1)
    pic = Canvas(int(t.w), int(t.h))                           # plain ints (trim gives numpy sizes)
    pic.px, pic.emit = t.px, t.emit
    return pic


def build():
    out = {}
    parts = {
        "core": sheet([core(), core(True)]),
        "damned": sheet([damned(i) for i in range(SWIM)]),
        "mini": sheet([mini(i) for i in range(MINI)]),
        "snapper": sheet([snapper(i) for i in range(SNAP_SWIM + 1)]),
        "amalgam": sheet([amalgam(i) for i in range(AMALGAM)]),
        "shark": sheet([shark(i) for i in range(SHARK_SWIM + 1)]),
    }
    files = {"core": "core", "damned": "damned_fish", "mini": "wrecked_mini", "snapper": "vengeful_snapper",
             "amalgam": "amalgam", "shark": "shark"}
    for k, cv in parts.items():
        out["dswarm_" + k] = cv
        EXPORT["dswarm_" + k] = DIR + files[k] + ".png"
    pic = portrait({"core": core(), "damned": parts["damned"], "mini": parts["mini"], "snapper": parts["snapper"]})
    out["dead_swarm"] = pic
    EXPORT["dead_swarm"] = "game/assets/creatures/dead_swarm.png"
    P = "assets/creatures/dead_swarm/"
    entries = [
        dict(name="dead_swarm", category="creature", file="assets/creatures/dead_swarm.png", frames=1,
             behaviour="dead_swarm", ai="dead_swarm", biome="wrecks", disposition="hostile", boss=True, boss_n=2,
             title="The Dead Swarm", hp=2850, contact_damage=8, volley_damage=30, blob_damage=26, blob_hp=200,
             shark_damage=46, shark_contact=16, units={"damned_fish": 14, "wrecked_mini": 24, "vengeful_snapper": 6},
             parts=P, drops=[["vengeful_ghost_pearl", 1.0, 1, 1], ["swarm_trophy", 1.0, 1, 1]], only_drops=True,
             desc="The Dead Swarm: a huge school of drowned ghosts circling a pulsing ghost-pearl core. Summoned by "
                  "holding an Empty Ghost Pearl up for 5 seconds at night above The Wrecks. Only the core can be "
                  "hurt, and it can be hit at any time; every ghost dies in one hit, but more keep pouring out of "
                  "the core. Between attacks the swarm schools round you and strikes in coordinated packs. Attack 1: "
                  "most of the swarm fades away and three waves of fused ghost masses fly at you from one side of "
                  "the screen while the core sits still. Attack 2: the whole swarm melts into one living blob that "
                  "follows you until you break it apart. At half health it fuses round the core into a ghost shark "
                  "twice the size of a bull shark that vanishes and strikes again from another side after every "
                  "hit, shrinking until only the core is left. Drops the Vengeful Ghost Pearl."),
        dict(name="damned_fish", category="creature", file=P + "damned_fish.png", frames=SWIM, ai="dead_swarm_unit",
             behaviour="dead_swarm_unit", biome="wrecks", disposition="hostile", hp=1, damage=22, speed=60, burst=170,
             alpha=0.8, drops=[], only_drops=True,
             desc="Damned fish: a ghostfish gone feral, with spiked back and belly, a hooked jaw and red glowing eyes. "
                  "Part of The Dead Swarm: hangs off to one side of you with its packmates, eyes flaring, then they "
                  "ram through you together from different sides. Dies in one hit; the core sends out more."),
        dict(name="wrecked_mini", category="creature", file=P + "wrecked_mini.png", frames=MINI, ai="dead_swarm_unit",
             behaviour="dead_swarm_unit", biome="wrecks", disposition="hostile", hp=1, damage=8, speed=80, burst=120,
             alpha=0.85, drops=[], only_drops=True,
             desc="Wrecked mini: a tiny ghost fry, bigger than plankton but smaller than any fish, with one cyan "
                  "glowing eye. Part of The Dead Swarm: whole clouds of them rush in and swirl round you, stinging on "
                  "contact. Dies in one hit; the core sends out more."),
        dict(name="vengeful_snapper", category="creature", file=P + "vengeful_snapper.png", frames=SNAP_SWIM + 1,
             ai="dead_swarm_unit", behaviour="dead_swarm_unit", biome="wrecks", disposition="hostile", hp=1,
             damage=34, speed=50, burst=190, bite_frame=SNAP_SWIM, alpha=0.8, drops=[], only_drops=True,
             desc="Vengeful snapper: a bass-sized ghost snapper, ribs showing, with violet glowing eyes and a huge "
                  "fanged gape. The hardest hitter in The Dead Swarm: it closes in, throws its jaws open and lunges. "
                  "Dies in one hit; the core sends out more."),
    ]
    write_manifest("assets/creatures/dead_swarm.json", tag(entries))
    W = 4 + max(cv.w for cv in parts.values())
    H = 4 + sum(cv.h + 3 for cv in parts.values())
    rv = Canvas(W, H)
    y = 2
    for cv in parts.values():
        rv.paste(cv, 2, y)
        y += cv.h + 3
    out["dead_swarm_parts"] = rv
    return out
