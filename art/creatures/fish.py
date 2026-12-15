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
ENEMIES = ["spikefin", "puffer", "lanternjaw"]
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


def puffer(frame):
    body, belly, sp = ramp("puff_b", "#d8b04a", dark=3, light=2), ramp("puff_w", "#f4ecd0", dark=1, light=1), ramp("puff_s", "#7a5a2a", dark=1, light=1)
    cv = Canvas(18, 18)
    c = 9
    if frame == 2:                                                               # inflated
        cv.ellipse(c, c, 6.5, 6.5, body[2])
        cv.ellipse(c, c + 3.5, 4.5, 2.2, belly[1])
        for a in range(0, 360, 30):
            import math
            dx, dy = math.cos(math.radians(a)), math.sin(math.radians(a))
            cv.set(round(c + dx * 7.6), round(c + dy * 7.6), sp[1])
        for x, y in ((c - 2, c + 1), (c + 2, c + 3), (c - 1, c - 3), (c + 3, c - 1)):
            cv.set(x, y, sp[1])
        hd.soft_light(cv)
        hd.speckle(cv, body, 40, seed=3)
        cv.set(c + 3, c - 2, (20, 20, 30))
        hd.glint(cv, c + 3, c - 2)
        cv.set(c + 6, c, body[0])
    else:
        t = 1 if frame else -1
        cv.ellipse(c, c, 4.5, 3.6, body[2])
        cv.ellipse(c + 0.5, c + 2.2, 3, 1.2, belly[1])
        cv.poly([(4.8, c), (2, c - 2 + t * 0.5), (2, c + 2 + t * 0.5)], body[1])
        cv.set(c, c - 4, body[1])
        for x, y in ((c - 2, c - 1), (c + 1, c - 2)):
            cv.set(x, y, sp[1])
        hd.soft_light(cv)
        hd.speckle(cv, body, 16, seed=frame)
        cv.set(c + 2, c - 1, (20, 20, 30))
        hd.glint(cv, c + 2, c - 1)
    return shade.outline(cv, darken=3)


def lanternjaw(frame):
    body, jaw = ramp("ljaw_b", "#2a3a66", dark=3, light=2), ramp("ljaw_j", "#3e2a5a", dark=2, light=1)
    lure = ramp("ljaw_l", "#6fffe0", dark=2, light=2)
    cv = Canvas(22, 16)
    cy = 9
    cv.ellipse(10, cy, 7, 3.6, body[2])
    cv.poly([(11, cy + 1), (19, cy + 1), (18, cy + 4), (12, cy + 4)], jaw[2])     # big underbite
    for x in range(12, 19, 2):
        cv.set(x, cy + 1, (235, 235, 220))                                       # teeth
        cv.set(x + 1, cy + 3, (235, 235, 220))
    t = 1 if frame else -1
    cv.poly([(3.5, cy), (0.3, cy - 3 + t), (0.3, cy + 3 + t)], body[1])
    cv.line(13, cy - 4, 15, cy - 7, body[1])                                     # lure stalk
    cv.line(15, cy - 7, 18, cy - 7 + (1 if frame else 0), body[1])
    hd.soft_light(cv)
    hd.scales(cv, body)
    ly = cy - 7 + (1 if frame else 0)
    cv.rect(18, ly - 1, 19, ly, lure[3], emit=1.0)                               # glowing bulb
    cv.set(19, ly - 1, lure[-1], 1.0)
    cv.set(15, cy - 2, lure[4], 0.8)                                             # glowing eye
    for x in (6, 9, 12):
        cv.set(x, cy + 1, lure[2], 0.5)                                          # photophores
    return shade.outline(cv, darken=3)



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
        dict(name="puffer", category="creature", file="assets/creatures/puffer.png", frames=3, inflate_frame=2,
             disposition="passive", hp=20, damage=12, speed=15, aggro_range=70, attack_range=11,
             attack_cooldown=1.4, drops=[],
             behaviour="passive; drifts by the reef, inflates and rams if attacked",
             desc="Lazy reef drifter. Leave it alone, or it puffs up into a spiky ball and fights back."),
        dict(name="lanternjaw", category="creature", file="assets/creatures/lanternjaw.png", frames=2,
             disposition="hostile", hp=40, damage=16, speed=40, aggro_range=96, attack_range=12,
             attack_cooldown=1.3, drops=[["biog", 1.0, 5, 5]], only_drops=True, glow=True,
             behaviour="hostile; caves below the reef, glowing lure",
             desc="Deep cave angler. Its lure glows in the dark; its jaw is mostly teeth."),
    ]))
    out = {}
    for name, (b, f, s, L, H) in SPECIES.items():
        br = ramp(name + "_b", b, dark=2, light=2)
        fr = ramp(name + "_f", f, dark=2, light=2)
        sr = ramp(name + "_s", s, dark=2, light=2) if s else None
        out[name] = [fish(br, fr, sr, L, H, i) for i in range(2)]
    out["spikefin"] = strip([spikefin(i) for i in range(2)])
    out["puffer"] = strip([puffer(i) for i in range(3)])
    out["lanternjaw"] = strip([lanternjaw(i) for i in range(2)])
    lin = Canvas(150, 22)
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
