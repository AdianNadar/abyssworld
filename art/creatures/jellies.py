"""Jellyfish batch. Only the bells are sprites here; tentacles and oral arms are simulated in game
by jellyfish.gd from each def (tentacles, tentacle_len, root_w, colours, light_col).

Night lights of the surface (Reef / Kelp / Rocky; the crystal jelly rarely by day too):
  crystal_jelly      a clear glassy saucer with fine radial canals and a ring of glowing green
                     light organs round the rim; many fine short tentacles
  comb_jelly         not a true jelly: a glassy lemon-shaped body with eight comb rows that ripple
                     with running rainbow light; two long fine tentacles (also in the Reef caves)
  flower_hat_jelly   a small clear dome with lavender bands and short tentacles stuck all over it,
                     their tips glowing lime and pink (also in the Reef caves)
Kelp Garden at night:
  box_jellyfish      a squarish glassy green box, glowing faintly, long tentacles from its corners
The Wrecks:
  crown_jellyfish    Periphylla: a tall deep red-purple helmet, a deep groove round it making a
                     crown, thick stiff tentacles held out like a skirt - a strange thing
Arctic (lion's mane sizes, usually together):
  lions_mane         the existing big one (arctic.py), now with a brood (def `brood`)
  lions_mane_medium  smaller bell, shorter tentacles; also alone
  lions_mane_small   little ones, 3-6 round a big one, or a few together
6 frames: the bell contracts (narrower, taller) and relaxes. No drops of their own (anything that
glows drops biog, in game_state.gd).
"""
import math

from pixelkit import Canvas, ramp, shade
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag

EXPORT = {}
REVIEW = ["jellies_lineup"]
FRAMES = 6


def _c(f):
    ph = f / FRAMES * math.tau
    return 0.5 - 0.5 * math.cos(ph)                     # 0 relaxed .. 1 contracted


def _dome(cv, cx, by, rx, ry, colf):
    """Fill a half-ellipse dome (bottom edge at by) with colf(dx, dy) -> (colour, emit)."""
    for y in range(int(by - ry) - 1, int(by) + 1):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - by) / ry
            if dx * dx + dy * dy <= 1.0 and dy <= 0.05:
                c, e = colf(dx, dy)
                if c is not None:
                    cv.set(x, y, c, e)


# ------------------------------------------------------------------ crystal jelly
def crystal(f):
    c = _c(f)
    cv = Canvas(22, 11)
    cx, by = 10.5, 8.5
    rx, ry = 9.6 - 2.0 * c, 4.6 + 1.6 * c

    def col(dx, dy):
        r = dx * dx + dy * dy
        if r > 0.78:
            return (196, 232, 240, 210), 0.35            # glassy edge
        return (170, 214, 230, 110), 0.12                # clear middle
    _dome(cv, cx, by, rx, ry, col)
    for i in range(9):                                   # radial canals
        a = math.pi + (i + 0.5) * math.pi / 9
        for t in (0.3, 0.5, 0.7, 0.88):
            x, y = round(cx + math.cos(a) * rx * t), round(by + math.sin(a) * ry * t)
            if cv.get(x, y)[3]:
                cv.set(x, y, (210, 240, 246, 200), 0.3)
    for x in range(round(cx - rx) + 1, round(cx + rx)):  # the ring of green light organs on the rim
        cv.set(x, round(by), (120, 255, 190, 255) if x % 2 == 0 else (200, 255, 230, 230), 1.0 if x % 2 == 0 else 0.6)
    cv.ellipse(cx, by - 1.2, 2.2, 1.0, (230, 250, 255, 170), emit=0.35)   # stomach
    return cv


# ------------------------------------------------------------------ comb jelly
RAINBOW = [(255, 80, 120), (255, 170, 60), (250, 240, 90), (90, 255, 140), (70, 200, 255), (170, 110, 255)]


def comb(f):
    c = _c(f)
    cv = Canvas(14, 16)
    cx, cy = 6.5, 7.5
    rx, ry = 4.6 - 0.5 * c, 6.4 + 0.5 * c
    for y in range(16):
        for x in range(14):
            dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            r = dx * dx + dy * dy
            if r <= 1.0:
                cv.set(x, y, (200, 225, 240, 210) if r > 0.72 else (180, 210, 232, 105), 0.3 if r > 0.72 else 0.1)
    # eight comb rows (four show from the side): running rainbow light, shifting each frame
    for k, xo in enumerate((-3.0, -1.0, 1.0, 3.0)):
        for i, t in enumerate(range(-5, 6)):
            y = cy + t * 0.95 * (ry / 6.4)
            w = math.sqrt(max(0.0, 1 - ((y - cy) / ry) ** 2))
            x = cx + xo * w
            col = RAINBOW[(i + f * 2 + k) % len(RAINBOW)]
            if cv.get(round(x), round(y))[3]:
                cv.set(round(x), round(y), col + (255,), 1.0 if (i + f) % 2 == 0 else 0.7)
    cv.set(round(cx), round(cy - ry) + 1, (230, 250, 255, 230), 0.6)              # the statocyst
    return cv


# ------------------------------------------------------------------ flower hat jelly
def flower_hat(f):
    c = _c(f)
    cv = Canvas(18, 14)
    cx, by = 8.5, 11
    rx, ry = 7.2 - 1.4 * c, 6.0 + 1.4 * c

    def col(dx, dy):
        r = dx * dx + dy * dy
        if r > 0.8:
            return (220, 200, 240, 220), 0.3
        band = int((dy + 1) * 5) % 2
        return ((200, 170, 230, 150) if band else (240, 220, 160, 130)), 0.15     # lavender / yellow bands
    _dome(cv, cx, by, rx, ry, col)
    # short tentacles stuck all over the bell, glowing tips (lime and pink)
    for i in range(9):
        a = math.pi + (i + 0.5) * math.pi / 9
        x0, y0 = cx + math.cos(a) * rx * 0.85, by + math.sin(a) * ry * 0.85
        wob = math.sin(f / FRAMES * math.tau + i) * 0.6
        x1, y1 = x0 + math.cos(a) * 2.2 + wob, y0 + math.sin(a) * 2.2
        cv.set(round(x0), round(y0), (190, 120, 200, 230), 0.4)
        tip = (180, 255, 90, 255) if i % 2 == 0 else (255, 110, 190, 255)
        cv.set(round(x1), round(y1), tip, 1.0)
    for x in range(round(cx - rx) + 1, round(cx + rx)):
        cv.set(x, round(by), (240, 220, 255, 230), 0.5)
    return cv


# ------------------------------------------------------------------ box jellyfish
def box(f):
    c = _c(f)
    cv = Canvas(16, 16)
    cx, by = 7.5, 13
    hw, h = 5.6 - 0.8 * c, 9.5 + 1.2 * c
    for y in range(int(by - h), int(by) + 1):
        t = max(0.0, (y - (by - h)) / h)                     # 0 top .. 1 rim
        w = hw * (0.75 + 0.25 * min(1.0, t * 3))             # rounded top corners, straight sides
        if t < 0.12:
            w *= 0.85 + t
        for x in range(int(cx - w), int(cx + w) + 1):
            edge = abs(x + 0.5 - cx) > w - 1.2 or t < 0.1
            cv.set(x, y, (150, 240, 190, 220) if edge else (120, 220, 170, 110), 0.45 if edge else 0.2)
    for sx in (-1, 1):                                       # the corner ridges (pedalia) at the rim
        cv.set(round(cx + sx * (hw - 0.5)), round(by), (190, 255, 210, 255), 0.9)
        cv.set(round(cx + sx * (hw - 0.5)), round(by) - 1, (170, 255, 200, 255), 0.7)
    cv.ellipse(cx, by - h * 0.45, 1.6, 2.4, (200, 255, 220, 170), emit=0.5)   # glowing core
    for sx in (-2, 2):                                       # the eye clusters (rhopalia)
        cv.set(round(cx + sx), round(by - 1.5), (40, 70, 50, 255))
    return cv


# ------------------------------------------------------------------ crown jellyfish (Periphylla)
def crown(f):
    c = _c(f)
    cv = Canvas(18, 22)
    cx, by = 8.5, 17
    rx, h = 6.4 - 1.0 * c, 14 + 1.5 * c
    gt = 0.58                                                # the coronal groove, as a share of the height
    for y in range(int(by - h), int(by) + 1):
        t = max(0.0, (y - (by - h)) / h)                     # 0 apex .. 1 rim
        w = rx * (math.sin(min(1.0, t * 1.15 + 0.08) * math.pi / 2) ** 0.85)   # tall rounded cone
        if t > gt:
            w *= 0.93 + 0.07 * math.sin((t - gt) * 9)        # the crown bulges below the groove
        for x in range(int(cx - w), int(cx + w) + 1):
            dxn = abs(x + 0.5 - cx) / max(0.8, w)
            stom = dxn < 0.5 * (t / gt) and t < gt           # the deep purple stomach cone inside the dome
            if t > gt:
                col = (128, 22, 48, 245) if dxn < 0.6 else (96, 14, 38, 245)
                e = 0.1
            elif stom:
                col, e = (92, 28, 92, 235), 0.2
            else:
                col = (168, 54, 78, 175) if dxn < 0.8 else (196, 92, 112, 210)
                e = 0.15
            cv.set(x, y, col, e)
    gy = round(by - h * (1 - gt))
    for x in range(round(cx - rx), round(cx + rx) + 1):      # the deep groove round it
        if cv.get(x, gy)[3]:
            cv.set(x, gy, (46, 8, 24, 255))
    for i in range(5):                                       # the crown's lobes, divided by grooves
        x = cx - rx + 1.6 + i * (2 * rx - 3.2) / 4
        for yy in range(gy + 1, round(by)):
            if cv.get(round(x), yy)[3]:
                cv.set(round(x), yy, (70, 10, 30, 255))
    for i in range(6):                                       # scalloped margin
        x = cx - rx + 0.6 + i * (2 * rx - 1.2) / 5
        cv.set(round(x), round(by) + 1, (110, 18, 44, 255))
    cv.set(round(cx - rx * 0.3), round(by - h * 0.8), (230, 160, 180, 220), 0.4)   # wet sheen
    for x in range(round(cx - rx) + 1, round(cx + rx)):      # faint blue flashes along the rim
        if (x + f) % 3 == 0:
            cv.set(x, round(by), (120, 160, 255, 255), 0.9)
    return cv


# ------------------------------------------------------------------ lion's mane (sizes)
def lions_mane(f, k):
    """The Arctic lion's mane bell (as arctic.jelly_bell), drawn at scale k."""
    dome = ramp("lm_dome", "#e8823e", dark=2, light=2)
    fold = ramp("lm_fold", "#a8302c", dark=1, light=1)
    rim = ramp("lm_rim", "#f6c8a0", dark=1, light=1)
    cv = Canvas(round(34 * k) + 2, round(22 * k) + 2)
    c = _c(f)
    cx, by = 16.5 * k + 1, 15 * k + 1
    rx, ry = (14.5 - 3.5 * c) * k, (8.5 + 3.0 * c) * k
    for y in range(int(by - ry) - 1, int(by) + 1):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - by) / ry
            if dx * dx + dy * dy <= 1.0:
                cv.set(x, y, dome[2] if dy < -0.55 else dome[1])
    lobes = 8 if k > 0.6 else 5
    for i in range(lobes):
        lx = cx - rx + (i + 0.5) * (2 * rx / lobes)
        cv.ellipse(lx, by + 1 * k, rx / lobes + 0.3, max(0.8, 1.6 * k), rim[1])
    for i in range(7 if k > 0.6 else 4):
        a = math.pi + (i + 0.5) * math.pi / (7 if k > 0.6 else 4)
        for t in (0.4, 0.7, 0.9):
            cv.set(round(cx + math.cos(a) * rx * t), round(by + math.sin(a) * ry * t), fold[1])
    cv.ellipse(cx, by - ry * 0.45, rx * 0.35, ry * 0.3, dome[3], emit=0.35)
    return shade.outline(cv, darken=2)


J = dict(ai="jelly", disposition="passive", fps=1.4, sting_cd=0.9, drops=[])
SPECIES = {
    "crystal_jelly": (crystal, dict(J, biome="reef", hp=18, speed=4, bell=[8, 3], root_y=3, root_w=8.0, contact_damage=5,
                      tentacles=16, tentacle_len=12, oral_arms=3, tentacle_col="#cfeaf2", tentacle_tip="#a8ffd8",
                      arm_col="#d8f0f6", arm_hi="#ffffff", light_col="#7cffc0", pack=[1, 2], clump=True,
                      desc="Crystal jelly: a clear glassy saucer with a ring of glowing green lights round its rim, "
                           "drifting over the Reef, the Kelp Garden and the Rocky Reef at night (rarely by day). "
                           "Stings if you touch it (5).")),
    "comb_jelly": (comb, dict(J, biome="reef", hp=12, speed=5, bell=[5, 6], root_y=6, root_w=2.0, contact_damage=3,
                   tentacles=2, tentacle_len=30, oral_arms=0, tentacle_col="#e0f0ff", tentacle_tip="#ffffff",
                   arm_col="#e0f0ff", arm_hi="#ffffff", light_col="#9ad8ff", pack=[2, 3], clump=True,
                   desc="Comb jelly: a glassy lemon-shaped jelly whose eight comb rows ripple with running rainbow "
                        "light. Out on the surface at night, and now and then in the Reef caves. Barely stings (3).")),
    "flower_hat_jelly": (flower_hat, dict(J, biome="reef", hp=16, speed=4, bell=[6, 4], root_y=4, root_w=6.0, contact_damage=8,
                         tentacles=10, tentacle_len=10, oral_arms=2, tentacle_col="#c890d8", tentacle_tip="#b4ff5a",
                         arm_col="#e8c8f0", arm_hi="#fff0ff", light_col="#d8a0ff", pack=[1, 2], clump=True,
                         desc="Flower hat jelly: a small clear dome banded lavender and gold, covered in short "
                              "tentacles with glowing lime and pink tips. Out on the surface at night, and now and "
                              "then in the Reef caves. Its sting is sharp (8).")),
    "box_jellyfish": (box, dict(J, biome="kelp", hp=24, speed=7, bell=[6, 6], root_y=5, root_w=5.0, contact_damage=14,
                      tentacles=4, tentacle_len=44, oral_arms=0, tentacle_col="#9cf0c0", tentacle_tip="#d8ffe8",
                      arm_col="#9cf0c0", arm_hi="#d8ffe8", light_col="#6cffb0",
                      desc="Box jellyfish: a squarish, glassy green box that glows faintly, trailing long tentacles "
                           "from its corners. It swims with purpose through the Kelp Garden at night. A nasty "
                           "sting (14).")),
    "crown_jellyfish": (crown, dict(J, biome="wrecks", hp=30, speed=4, bell=[6, 8], root_y=6, root_w=5.5, contact_damage=10,
                        tentacles=12, tentacle_len=14, oral_arms=0, tentacle_col="#8a1a3c", tentacle_tip="#c04a6a",
                        arm_col="#8a1a3c", arm_hi="#c04a6a", light_col="#7a90ff",
                        desc="Crown jellyfish: a tall, deep red-purple helmet with a groove round it like a crown, "
                             "holding thick stiff tentacles out like a skirt, blue lights flickering round its rim. "
                             "A strange thing of the Wrecks. Stings (10).")),
    "lions_mane_medium": ((lambda f: lions_mane(f, 0.65)), dict(J, biome="arctic", hp=22, speed=5, fps=1.2,
                          bell=[7, 4], root_w=7.0, contact_damage=6, tentacles=11, tentacle_len=38, oral_arms=4,
                          sting_cd=0.7, tentacle_col="#ffa066", tentacle_tip="#ffe2c4", arm_col="#c8483a",
                          arm_hi="#f08a5a", clump=True,
                          desc="Lion's mane (medium): a smaller orange lion's mane, often drifting with a big one and "
                               "its little ones, sometimes alone. Stings (6).")),
    "lions_mane_small": ((lambda f: lions_mane(f, 0.4)), dict(J, biome="arctic", hp=10, speed=5, fps=1.4,
                         bell=[5, 3], root_w=4.5, contact_damage=3, tentacles=8, tentacle_len=22, oral_arms=3,
                         sting_cd=0.7, tentacle_col="#ffa066", tentacle_tip="#ffe2c4", arm_col="#c8483a",
                         arm_hi="#f08a5a", pack=[2, 4], clump=True,
                         desc="Lion's mane (small): little lion's manes, usually a handful round a big one, or a few "
                              "together. Stings a little (3).")),
}


def build():
    out, entries = {}, []
    for name, (fn, extra) in SPECIES.items():
        frames = [fn(i) for i in range(FRAMES)]
        w, h = max(c.w for c in frames), max(c.h for c in frames)
        cv = Canvas(w * FRAMES, h)
        for i, c in enumerate(frames):
            cv.paste(c, i * w + (w - c.w) // 2, h - c.h)
        out[name] = cv
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=FRAMES,
                            behaviour="jelly", **extra))
    write_manifest("assets/creatures/jellies.json", tag(entries))
    items = list(out.values())
    lin = Canvas(max(c.w for c in items) + 4, sum(c.h + 3 for c in items) + 2)
    y = 2
    for c in items:
        lin.paste(c, 2, y)
        y += c.h + 3
    out["jellies_lineup"] = lin
    return out
