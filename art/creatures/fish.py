"""Sea creatures: 2-frame swim sheets facing right, plus combat stats in creatures.json.

disposition: friendly (never attacks, flees when hit) | passive (turns aggressive when
attacked) | hostile (attacks inside aggro_range). drops: [item, chance, min, max].
"""
from pixelkit import Canvas, ramp, shade, hd
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag

SPECIES = {
    # name: (body base, fin base, stripe base or None, length, height)
    "fish_yellow": ("#ffd23f", "#3a78d6", None, 7, 4),
    "fish_orange": ("#ff8a2a", "#ff8a2a", "#f4f4f4", 7, 4),
    "fish_blue": ("#3a6fe0", "#ffd23f", None, 8, 4),
    "fish_pink": ("#ff6f91", "#ffb0c4", None, 5, 3),
}
ENEMIES = ["spikefin", "puffer_longnose", "puffer_spotted", "puffer_porcupine", "lanternjaw"]
REMAINS = ["fishbone", "fishbone_big", "bone_bit", "gore_bit"]
HD_GRAIN = 0.035          # py draw.py --hd: material grain
EXPORT = {k: f"game/assets/creatures/{k}.png" for k in list(SPECIES) + ENEMIES} | {
    k: f"game/assets/fx/{k}.png" for k in REMAINS}

BONE = """
.......a.
a.a.a.aaa
aaaaaaaaa
a.a.a.aaa
.......a.
"""
BONE_BIG = """
..........aa.
.a..a..a..aaa
a.a.a.a.a.aaa
aaaaaaaaaaaaa
a.a.a.a.a.aaa
.a..a..a..aaa
..........aa.
"""
REVIEW = ["enemies"]


def strip(frames):
    """Frames -> one horizontal sheet canvas (keeps the emissive channel for glowmasks)."""
    w = max(f.w for f in frames)
    h = max(f.h for f in frames)
    cv = Canvas(w * len(frames), h)
    for i, f in enumerate(frames):
        cv.paste(f, i * w + (w - f.w) // 2, (h - f.h) // 2)
    return cv


def spikefin(frame):
    body, fin, spine = ramp("spike_b", "#c8403a", dark=3, light=2), ramp("spike_f", "#ff9a3a", dark=2, light=1), ramp("spike_s", "#f0e6c8", dark=2, light=1)
    cv = Canvas(18, 11)
    cy = 6
    cv.ellipse(10, cy, 6.2, 2.8, body[2])
    cv.poly([(16, cy - 1), (17.6, cy + 0.5), (15.5, cy + 2)], body[1])           # jaw
    t = 1 if frame else -1
    cv.poly([(4.5, cy), (0.3, cy - 3 + t), (0.3, cy + 3 + t)], fin[2])
    for i, x in enumerate((7, 9, 11, 13)):                                       # dorsal spines
        cv.line(x, cy - 3, x - 1, cy - 5 - (i % 2), spine[2])
    cv.line(9, cy + 3, 8, cy + 4, fin[2])
    hd.soft_light(cv)
    hd.scales(cv, body)
    hd.rays(cv, fin)
    cv.set(14, cy - 1, (255, 235, 120))                                          # mean yellow eye
    hd.glint(cv, 14, cy - 1, (40, 20, 10))
    cv.set(15, cy - 2, body[0])                                                  # brow
    cv.set(16, cy + 1, spine[3])                                                 # teeth
    return shade.outline(cv, darken=3)


DARK_EYE = (20, 20, 30)
PALE_EYE = (240, 240, 232)


def _eye(cv, x, y, big=False):
    cv.set(x - 1, y, PALE_EYE); cv.set(x, y, DARK_EYE)
    if big:
        cv.set(x, y - 1, PALE_EYE); cv.set(x - 1, y - 1, PALE_EYE); cv.set(x, y + 1, DARK_EYE); cv.set(x + 1, y, PALE_EYE)


def puffer_longnose(frame):
    """Long-snouted (sharpnose) puffer: a small teardrop body drawn out into a long pointed snout,
    white with dark brown saddles over the back, blue lines on the face, an orange-edged tail.
    Frame 2: puffed up, still with its long snout poking out."""
    w = ramp("lnp_w", "#f2ece0", dark=2, light=1)
    br = ramp("lnp_b", "#6a3a22", dark=1, light=1)
    blu = (70, 170, 240)
    org = (240, 140, 40)
    cv = Canvas(24, 18)
    c = 9
    t = 1 if frame == 1 else -1
    if frame == 2:
        cv.ellipse(10, c, 6.6, 6.4, w[2])
        cv.poly([(15, c - 2), (21, c), (21.4, c + 1.4), (15, c + 2.4)], w[2])        # snout
        for x in (7, 11):
            cv.ellipse(x, c - 4, 1.8, 2.2, br[1])                                         # saddles stretched
        cv.poly([(3.6, c), (1, c - 2), (1, c + 2)], org)
        hd.soft_light(cv)
        cv = shade.outline(cv, darken=3)
        for (x, y) in ((16, c - 2), (17, c + 2), (14, c + 3)):
            cv.set(x, y, blu)
        _eye(cv, 14, c - 2, big=True)
        return cv
    cv.ellipse(9, c, 5.4, 3.6, w[2])
    cv.poly([(12, c - 2.8), (19, c - 0.2), (19.6, c + 1.2), (12, c + 3)], w[2])          # long snout
    cv.poly([(4.2, c), (0.6, c - 2.6 + t * 0.6), (1.4, c), (0.6, c + 2.6 + t * 0.6)], org)   # tail
    cv.poly([(7, c - 3.2), (8.6, c - 5 - t * 0.3), (10, c - 3.2)], br[1])               # dorsal
    for x in (6, 10):
        cv.ellipse(x, c - 2.4, 1.4, 1.4, br[1])                                           # brown saddles
    hd.soft_light(cv)
    cv = shade.outline(cv, darken=3)
    for (x, y) in ((16, c), (15, c + 2), (11, c + 2), (8, c + 1)):
        cv.set(x, y, blu)
    _eye(cv, 13, c - 1, big=True)
    return cv


def puffer_spotted(frame):
    """Spotted puffer (guineafowl): round and blunt-faced, charcoal all over with dense little white
    dots, a pale beak. Frame 2: a big dotted ball."""
    d = ramp("spp_d", "#3a3640", dark=2, light=2)
    cv = Canvas(22, 20)
    c = 10
    t = 1 if frame == 1 else -1
    if frame == 2:
        r = 8.0
        cv.ellipse(11, c, r, r, d[2])
        cv.set(19, c + 1, (230, 220, 200)); cv.set(19, c, (230, 220, 200))
    else:
        r = 5.0
        cv.ellipse(10.5, c, 5.6, 4.8, d[2])
        cv.poly([(5.4, c), (2, c - 2.6 + t * 0.6), (2.8, c), (2, c + 2.6 + t * 0.6)], d[1])
        cv.poly([(9, c - 4.4), (11, c - 6.2 - t * 0.4), (12.4, c - 4.4)], d[1])
        cv.set(16, c + 1, (230, 220, 200))
    hd.soft_light(cv)
    cv = shade.outline(cv, darken=2)
    rnd = __import__("random").Random(11 + frame)
    for y in range(cv.h):
        for x in range(cv.w):
            p = cv.get(x, y)
            if p[3] and y % 3 == 1 and (x + (y // 3) % 2 * 2) % 4 == 0 and sum(p[:3]) > 110 and rnd.random() < 0.9:
                cv.set(x, y, (246, 246, 240))                                             # white dots
    if frame == 2:
        _eye(cv, 16, c - 3, big=True)
    else:
        _eye(cv, 13, c - 2, big=True)
    return cv


def puffer_porcupine(frame):
    """Porcupinefish: a broad tan head with huge round eyes, dark blotches, short spines laid back
    along the body and a fringe of fins. Frame 2: blown up into a big ball bristling with long spines."""
    import math
    b = ramp("pcp_b", "#c8aa74", dark=3, light=2)
    bl = ramp("pcp_bl", "#4a3a2a", dark=1, light=1)
    cv = Canvas(26, 24)
    c = 12
    t = 1 if frame == 1 else -1
    if frame == 2:
        for a in range(0, 360, 20):
            dx, dy = math.cos(math.radians(a)), math.sin(math.radians(a))
            cv.line(round(13 + dx * 7), round(c + dy * 7), round(13 + dx * 11.4), round(c + dy * 11.4), b[1])
        cv.ellipse(13, c, 8, 8, b[3])
        for (x, y) in ((9, c - 4), (14, c - 6), (8, c + 2), (17, c - 1), (12, c + 4)):
            cv.ellipse(x, y, 1.6, 1.4, bl[1])
        hd.soft_light(cv)
        cv = shade.outline(cv, darken=3)
        _eye(cv, 18, c - 3, big=True)
        return cv
    cv.ellipse(12, c, 7, 4.8, b[3])
    cv.poly([(5.6, c), (2, c - 3 + t * 0.6), (2.6, c), (2, c + 3 + t * 0.6)], b[2])
    cv.poly([(9, c - 4.4), (11, c - 6.4 - t * 0.4), (13, c - 4.4)], b[2])
    cv.poly([(9, c + 4.4), (11, c + 6.2 + t * 0.4), (13, c + 4.4)], b[2])
    for i in range(6):                                                                    # laid-back spines
        x = 8 + i * 2
        cv.line(x, c - 4 + (i % 2), x - 2, c - 5 + (i % 2), b[1])
    for (x, y) in ((9, c - 2), (13, c - 3), (11, c + 1)):
        cv.ellipse(x, y, 1.2, 1.0, bl[1])
    hd.soft_light(cv)
    cv = shade.outline(cv, darken=3)
    cv.set(19, c + 1, b[0])
    _eye(cv, 16, c - 2, big=True)
    return cv


PUFFERS = {"longnose": puffer_longnose, "spotted": puffer_spotted, "porcupine": puffer_porcupine}


def lanternjaw(frame):
    """Lanternfish (id lanternjaw): a small slim fish, blue-black back over mirror-silver sides,
    an enormous eye, a snappy toothed mouth, and rows of glowing blue light organs down its belly
    and flank plus a bright lamp in front of the eye. Frame 1 = tail flick + mouth open, lights
    flare."""
    body = ramp("ljaw_b", "#22304e", dark=2, light=2)
    silv = ramp("ljaw_s", "#a8b8c8", dark=2, light=2)
    cv = Canvas(20, 11)
    cy = 5
    t = 1 if frame else -1
    cv.ellipse(9, cy, 7.4, 3.0, silv[2])                                         # silver flanks
    cv.ellipse(9, cy - 1.6, 7.0, 1.6, body[2])                                   # dark back
    cv.ellipse(15, cy, 3.2, 2.8, silv[2])                                        # big head
    cv.ellipse(15, cy - 1.8, 3.0, 1.2, body[2])
    cv.poly([(2.5, cy), (0, cy - 3 + t), (1, cy), (0, cy + 3 + t)], body[1])     # forked tail
    cv.poly([(7, cy - 3), (10, cy - 4.4), (11, cy - 2.6)], body[1])              # dorsal
    cv.set(5, cy - 3, body[1])                                                   # adipose fin
    gape = 1 if frame else 0
    cv.poly([(16, cy + 1), (19, cy + 0.6), (19, cy + 1.6 + gape), (16, cy + 2)], body[1])   # jaw
    hd.soft_light(cv)
    cv = shade.outline(cv, darken=3)
    cv.set(18, cy + 1, (235, 235, 220)); cv.set(17, cy + 2 + gape, (235, 235, 220))         # teeth
    cv.ellipse(15, cy - 0.4, 1.6, 1.5, (10, 12, 20))                             # the huge eye
    cv.set(14, cy - 1, (200, 230, 255)); cv.set(15, cy - 1, (60, 90, 140))
    glow = (110, 210, 255) if frame else (80, 180, 255)
    cv.set(17, cy - 1, (200, 245, 255), 1.0)                                     # the lamp before the eye
    for x in range(3, 15, 2):                                                    # belly row
        cv.set(x, cy + 2, glow, 1.0 if frame else 0.85)
    for x in range(5, 14, 3):                                                    # flank row
        cv.set(x, cy + 1, glow, 0.7)
    cv.set(2, cy - 1, glow, 0.8)                                                 # caudal gland
    return cv



def fish(body, fin, stripe, L, H, frame):
    cv = Canvas(L + 6, H + 4)
    cy = 1 + H / 2
    cx = 3 + L / 2
    cv.ellipse(cx, cy, L / 2 - 0.3, H / 2 - 0.3, body[2])
    if stripe:
        for y in range(cv.h):
            for x in (round(cx), round(cx) - 2):
                if cv.get(x, y)[3]:
                    cv.set(x, y, stripe[3])
    t = 1 if frame else -1                      # tail flick
    cv.poly([(3.2, cy), (0.2, cy - 2 + t * 0.5), (0.2, cy + 2 + t * 0.5)], fin[2])
    cv.set(round(cx), 0, fin[2])                # dorsal
    cv.set(round(cx) + 1, 0, fin[2])
    hd.soft_light(cv)
    hd.scales(cv, body)
    hd.rays(cv, fin)
    cv.set(round(cx + L / 2 - 1.5), round(cy - 0.5), (20, 20, 30))   # eye
    hd.glint(cv, round(cx + L / 2 - 1.5), round(cy - 0.5))
    return shade.outline(cv, darken=3)


def build():
    combat = dict(disposition="friendly", hp=5, drops=[])
    descs = {"fish_yellow": "Yellow reef fish with blue fins. Schools of 4-7.",
             "fish_orange": "Orange fish with white bands. Schools near the clearing.",
             "fish_blue": "Blue tang-style fish with yellow tail.",
             "fish_pink": "Tiny pink fry, the smallest school fish."}
    write_manifest("assets/creatures/creatures.json", tag([
        {"name": k, "category": "creature", "file": f"assets/creatures/{k}.png", "frames": 2,
         "behaviour": "school; follows a wandering leader, scatters from the player", "desc": d, **combat}
        for k, d in descs.items()] + [
        dict(name="fishbone", category="fx", file="assets/fx/fishbone.png",
             desc="Remains left when a small fish dies; sinks and fades."),
        dict(name="fishbone_big", category="fx", file="assets/fx/fishbone_big.png",
             desc="Remains of a big fish (enemies); sinks and fades."),
        dict(name="bone_bit", category="fx", file="assets/fx/bone_bit.png", desc="Bone fragment burst on death."),
        dict(name="gore_bit", category="fx", file="assets/fx/gore_bit.png", desc="A little gore burst on death."),
        dict(name="spikefin", category="creature", file="assets/creatures/spikefin.png", frames=2,
             disposition="hostile", hp=24, damage=10, speed=46, aggro_range=80, attack_range=10,
             attack_cooldown=1.2, drops=[],
             behaviour="hostile; open water above the reef, chases and lunges",
             desc="Red predator with spined back. Hunts in the open water above the seabed."),
        dict(name="puffer_longnose", category="creature", file="assets/creatures/puffer_longnose.png", frames=3, inflate_frame=2,
             disposition="passive", hp=20, damage=12, speed=15, aggro_range=70, attack_range=11,
             attack_cooldown=1.4, drops=[], group="puffer",
             behaviour="passive; drifts by the reef, inflates and rams if attacked",
             desc="Long-snouted puffer: a small white puffer with a long pointed snout, brown saddles and blue face lines. Leave it alone, or it puffs up and fights back."),
        dict(name="puffer_spotted", category="creature", file="assets/creatures/puffer_spotted.png", frames=3, inflate_frame=2,
             disposition="passive", hp=20, damage=12, speed=15, aggro_range=70, attack_range=11,
             attack_cooldown=1.4, drops=[], group="puffer",
             behaviour="passive; drifts by the reef, inflates and rams if attacked",
             desc="Spotted puffer: round and blunt-faced, charcoal covered in little white dots. Leave it alone, or it puffs up and fights back."),
        dict(name="puffer_porcupine", category="creature", file="assets/creatures/puffer_porcupine.png", frames=3, inflate_frame=2,
             disposition="passive", hp=20, damage=12, speed=15, aggro_range=70, attack_range=11,
             attack_cooldown=1.4, drops=[], group="puffer",
             behaviour="passive; drifts by the reef, inflates and rams if attacked",
             desc="Porcupinefish: a big-eyed tan puffer with dark blotches and spines laid along its body; puffed up it is a ball of long spines. Leave it alone, or it puffs up and fights back."),
        dict(name="lanternjaw", category="creature", file="assets/creatures/lanternjaw.png", frames=2,
             disposition="hostile", hp=24, damage=10, speed=46, aggro_range=80, attack_range=10,
             attack_cooldown=1.3, drops=[["biog", 1.0, 5, 5]], only_drops=True, glow=True,
             behaviour="hostile; caves below the reef, and the surface at night; glowing light organs",
             glow_light="#60c0ff",
             desc="Lanternfish: a small, snappy fish with a huge eye and rows of glowing blue lights down its belly. "
                  "It lives in the caves and rises to the surface at night, where it lights up the water as it darts at you."),
    ]))
    out = {}
    for name, (b, f, s, L, H) in SPECIES.items():
        br = ramp(name + "_b", b, dark=2, light=2)
        fr = ramp(name + "_f", f, dark=2, light=2)
        sr = ramp(name + "_s", s, dark=2, light=2) if s else None
        out[name] = [fish(br, fr, sr, L, H, i) for i in range(2)]
    out["spikefin"] = strip([spikefin(i) for i in range(2)])
    for k, fn in PUFFERS.items():
        out["puffer_" + k] = strip([fn(i) for i in range(3)])
    out["lanternjaw"] = strip([lanternjaw(i) for i in range(2)])
    lin = Canvas(240, 26)
    x = 1
    for k in ENEMIES:
        lin.paste(out[k], x, 1)
        x += out[k].w + 3
    out["enemies"] = lin
    bone = ramp("fx_bone", "#e8e0cc", dark=2, light=1)
    out["fishbone"] = shade.outline(Canvas.from_ascii(BONE, {"a": bone[2]}), darken=2)
    out["fishbone_big"] = shade.outline(Canvas.from_ascii(BONE_BIG, {"a": bone[2]}), darken=2)
    bb = Canvas(3, 2)
    bb.rect(0, 0, 2, 1, bone[2])
    bb.set(2, 1, bone[1])
    out["bone_bit"] = bb
    gb = Canvas(2, 2)
    gb.rect(0, 0, 1, 1, (150, 30, 50, 255))
    gb.set(1, 1, (90, 16, 34, 255))
    out["gore_bit"] = gb
    return out
