"""Voltwing (boss #4, after the Dark Goliath) -> game/assets/creatures/voltwing.png,
voltwing_side.png + voltwing.json.

A colossal electric manta ray, drawn at full size (no scaling in game) with real detail:
  voltwing.png       flat from above (the beam attack: spin, aim, beam), head right; frames 0-5
                     a slow wing beat. Blue-black diamond wings with ridged rays, mottled skin,
                     white shoulder chevrons, branching glowing yellow / cyan veins, a ridged
                     spine with glowing nodes, rolled cephalic fins with glowing eyes, a long
                     whip tail ending in a glowing barb.
  voltwing_side.png  side-on from a little above (everything else), head right; frames 0-7 the
                     wing beat: far wing behind, near wing in front (its tip lagging), white belly
                     with gill slits, the same veins, mottling and glowing eyes.
Everything else (the voltage beam, ball lightning, bolts, the glide) is drawn by voltwing.gd.
Summoned with the Ray Whistle (7% from surface manta rays, which only appear once the Dark
Goliath has been beaten). Drops: none yet (the user names them).
"""
import math
import random

from pixelkit import Canvas, ramp, shade, hd
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag

EXPORT = {}
REVIEW = ["voltwing", "voltwing_side"]
FRAMES = 6
SIDE_FRAMES = 8
W, H = 224, 192                 # top view frame
SW, SH = 272, 150               # side view frame

HIDE = ramp("volt_hide", "#1c2a48", dark=2, light=3)     # 0..5
BELLY = ramp("volt_belly", "#d8e4f0", dark=2, light=1)   # 0..3
VOLT = ramp("volt_glow", "#f4f05a", dark=2, light=2)     # 0..4
CYAN = ramp("volt_cyan", "#62f0ff", dark=1, light=2)     # 0..3


def _bolt(cv, pts, col, emit=0.9):
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        cv.line(round(x0), round(y0), round(x1), round(y1), col, emit=emit)


def _vein(cv, rnd, x0, y0, x1, y1, f, branches=2, depth=0):
    """A jagged glowing vein from (x0, y0) toward (x1, y1), forking into smaller ones."""
    n = 7
    pts = [(x0, y0)]
    for s in range(1, n + 1):
        u = s / n
        j = (rnd.uniform(-1, 1) + math.sin(f * 1.9 + s * 2.3 + depth)) * (2.2 - depth * 0.7)
        nx, ny = -(y1 - y0), (x1 - x0)
        ln = math.hypot(nx, ny) or 1
        pts.append((x0 + (x1 - x0) * u + nx / ln * j, y0 + (y1 - y0) * u + ny / ln * j))
    col = (VOLT[2] if (f + depth) % 2 == 0 else CYAN[2]) if depth == 0 else (CYAN[1] if depth == 1 else VOLT[1])
    _bolt(cv, pts, col, 0.95 - 0.2 * depth)
    if depth == 0:                                         # a bright core down the main vein
        _bolt(cv, pts[:4], VOLT[4] if f % 2 else CYAN[3], 1.0)
    if depth < 2:
        for b in range(branches):
            k = 2 + b * 2
            if k >= len(pts):
                break
            bx, by = pts[k]
            ang = math.atan2(y1 - y0, x1 - x0) + rnd.choice((-1, 1)) * rnd.uniform(0.5, 0.9)
            ln = math.hypot(x1 - x0, y1 - y0) * (0.3 - 0.08 * depth)
            _vein(cv, rnd, bx, by, bx + math.cos(ang) * ln, by + math.sin(ang) * ln, f, 1, depth + 1)


def _mottle(cv, rnd, box, n, inside, col):
    """Small darker / lighter blotches over the hide (only on pixels inside(x, y))."""
    x0, y0, x1, y1 = box
    for _ in range(n):
        x, y = rnd.uniform(x0, x1), rnd.uniform(y0, y1)
        if inside(x, y):
            cv.ellipse(x, y, rnd.uniform(0.6, 1.4), rnd.uniform(0.5, 1.0), col)


def _opaque(cv, x, y):
    if x < 0 or y < 0 or x >= cv.w or y >= cv.h:
        return False
    return cv.get(int(x), int(y))[3] > 0


# ------------------------------------------------------------------ top view
def frame(f):
    rnd = random.Random(11)                                 # same mottling every frame
    cv = Canvas(W, H)
    cx, cy = 118, H // 2
    ph = f / FRAMES * math.tau
    beat = math.sin(ph)
    span = 82 - 8 * beat                                    # the wings fold in a little on the beat
    sweep = 12 + 10 * beat                                  # and the tips trail back
    tail = [(cx - 50 - i * 3.0, cy + math.sin(ph + i * 0.3) * (i * 0.16)) for i in range(22)]
    for i, ((x0, y0), (x1, y1)) in enumerate(zip(tail, tail[1:])):            # whip tail, tapering
        w = max(1, 3 - i // 8)
        for k in range(w):
            cv.line(round(x0), round(y0) + k - w // 2, round(x1), round(y1) + k - w // 2, HIDE[1] if k else HIDE[2])
    tx, ty = tail[-1]
    cv.poly([(tx + 4, ty - 3), (tx - 8, ty), (tx + 4, ty + 3)], VOLT[2], emit=0.9)
    cv.set(round(tx) - 5, round(ty), VOLT[4], emit=1.0)
    wing = {}
    for side in (-1, 1):
        tip = (cx - 12 - sweep, cy + side * span)
        mid = (cx + 14, cy + side * span * 0.55)
        back = (cx - 52, cy + side * 12)
        nose = (cx + 48, cy + side * 6)
        wing[side] = (tip, mid, back, nose)
        cv.poly([nose, mid, tip, back], HIDE[2])            # the wing
        cv.poly([(cx + 40, cy + side * 8), ((mid[0] + tip[0]) / 2 + 4, (mid[1] + tip[1]) / 2), back], HIDE[3])
        for r in range(9):                                  # ridged fin rays fanning out
            u = (r + 1) / 10
            ex = mid[0] + (tip[0] - mid[0]) * u - 6 * (1 - u)
            ey = mid[1] + (tip[1] - mid[1]) * u
            cv.line(cx + 6 - r * 5, cy + side * 10, round(ex), round(ey), HIDE[1] if r % 2 else HIDE[3])
        cv.line(round(nose[0]), round(nose[1]), round(mid[0]), round(mid[1]), HIDE[5])     # lit leading edge
        cv.line(round(nose[0]), round(nose[1]) + side, round(mid[0]), round(mid[1]) + side, HIDE[4])
        cv.line(round(mid[0]), round(mid[1]), round(tip[0]), round(tip[1]), HIDE[4])
        cv.line(round(tip[0]), round(tip[1]), round(back[0]), round(back[1]), HIDE[0])    # trailing edge in shadow
    on = lambda x, y: _opaque(cv, x, y)
    _mottle(cv, rnd, (cx - 50, cy - 80, cx + 30, cy + 80), 70, on, HIDE[1])
    _mottle(cv, rnd, (cx - 40, cy - 70, cx + 20, cy + 70), 40, on, HIDE[4])
    for side in (-1, 1):                                    # white shoulder chevrons
        cv.poly([(cx + 18, cy + side * 12), (cx + 2, cy + side * 30), (cx - 6, cy + side * 28), (cx + 10, cy + side * 12)],
                BELLY[2])
        cv.line(cx + 17, cy + side * 12, cx + 1, cy + side * 29, BELLY[3])
    for side in (-1, 1):                                    # the veins, out along each wing
        tip, mid, back, nose = wing[side]
        for k in range(4):
            x0, y0 = cx + 8 - k * 12, cy + side * 12
            ex = x0 + (tip[0] - x0) * (0.55 + 0.12 * k)
            ey = y0 + (tip[1] - y0) * (0.55 + 0.12 * k)
            _vein(cv, random.Random(f * 31 + k * 7 + side), x0, y0, ex, ey, f + k)
    cv.ellipse(cx - 2, cy, 54, 16, HIDE[2])                 # the body ridge
    cv.ellipse(cx, cy - 4, 44, 8, HIDE[3])
    cv.ellipse(cx + 2, cy - 6, 34, 3, HIDE[4])
    for i in range(9):                                      # spine ridge with glowing nodes
        x = cx - 36 + i * 9
        cv.line(x - 2, cy, x + 2, cy, HIDE[1])
        cv.ellipse(x, cy, 1.4, 1.4, CYAN[3] if i % 2 else VOLT[3], emit=0.95)
    # the head: the body flattens into a broad, blunt front edge between the cephalic fins,
    # with the wide mouth a slit right across it (a faint glow inside: the beam comes out here)
    cv.poly([(cx + 38, cy - 17), (cx + 60, cy - 14), (cx + 64, cy - 11), (cx + 64, cy + 11), (cx + 60, cy + 14),
             (cx + 38, cy + 17)], HIDE[2])
    cv.poly([(cx + 40, cy - 12), (cx + 58, cy - 10), (cx + 58, cy - 4), (cx + 40, cy - 6)], HIDE[3])   # lit brow
    cv.line(cx + 42, cy - 13, cx + 59, cy - 11, HIDE[4])
    cv.rect(cx + 62, cy - 9, cx + 64, cy + 9, (16, 14, 26))                          # the mouth slit
    cv.line(cx + 63, cy - 7, cx + 63, cy + 7, CYAN[1], emit=0.6)                     # glow inside it
    cv.set(cx + 63, cy, CYAN[3], emit=0.9)
    for side in (-1, 1):
        cv.line(cx + 61, cy + side * 10, cx + 64, cy + side * 10, HIDE[1])           # corners of the mouth
        # cephalic fins: from the head's corners, curling forward and a little inward
        cv.poly([(cx + 58, cy + side * 14), (cx + 76, cy + side * 16), (cx + 86, cy + side * 12),
                 (cx + 84, cy + side * 9), (cx + 72, cy + side * 10), (cx + 62, cy + side * 9)], HIDE[3])
        cv.line(cx + 62, cy + side * 12, cx + 84, cy + side * 12, HIDE[5])
        cv.line(cx + 66, cy + side * 10, cx + 82, cy + side * 10, HIDE[1])          # the fin's inner curl
        cv.set(cx + 86, cy + side * 12, VOLT[3], emit=0.9)
        cv.ellipse(cx + 52, cy + side * 15, 2.4, 1.8, (14, 16, 26))                  # eyes on the head's sides
        cv.set(cx + 53, cy + side * 15, CYAN[3], emit=1.0)
    hd.soft_light(cv)
    return shade.outline(cv, darken=3)


# ------------------------------------------------------------------ side view
def side(f):
    """Side-on, a little above: the far wing behind the body, the near wing in front beating up
    and down with its tip lagging, white belly and gill slits, veins over the near wing."""
    rnd = random.Random(23)
    cv = Canvas(SW, SH)
    cx, cy = 132, SH // 2
    ph = f / SIDE_FRAMES * math.tau
    beat = math.sin(ph)
    lag = math.sin(ph - 0.9)
    span = 60
    tail = [(cx - 52 - i * 3.6, cy + 4 + math.sin(ph + 1.5 + i * 0.3) * (i * 0.18)) for i in range(16)]
    for i, ((x0, y0), (x1, y1)) in enumerate(zip(tail, tail[1:])):
        w = max(1, 3 - i // 6)
        for k in range(w):
            cv.line(round(x0), round(y0) + k, round(x1), round(y1) + k, HIDE[1] if k else HIDE[2])
    tx, ty = tail[-1]
    cv.poly([(tx + 4, ty - 2), (tx - 7, ty + 1), (tx + 4, ty + 4)], VOLT[2], emit=0.9)
    far_tip = (cx - 12 + beat * 12, cy - 12 - span * (0.55 + 0.45 * lag))
    far_mid = (cx + 8 + beat * 6, cy - 12 - span * (0.35 + 0.35 * beat))
    cv.poly([(cx + 44, cy - 8), far_mid, far_tip, (cx - 52, cy)], HIDE[1])                # far wing
    cv.line(cx + 44, cy - 8, round(far_mid[0]), round(far_mid[1]), HIDE[3])
    cv.line(round(far_mid[0]), round(far_mid[1]), round(far_tip[0]), round(far_tip[1]), HIDE[2])
    cv.ellipse(cx, cy, 60, 18, HIDE[2])                     # the body
    cv.ellipse(cx + 4, cy - 6, 50, 8, HIDE[3])
    cv.ellipse(cx + 8, cy + 6, 48, 9, BELLY[1])             # white underside
    cv.ellipse(cx + 12, cy + 8, 36, 5, BELLY[2])
    for sx in (-12, 12):                                    # white shoulder patches
        cv.ellipse(cx + sx, cy - 10, 10, 3.5, BELLY[0])
        cv.ellipse(cx + sx + 1, cy - 11, 7, 2, BELLY[2])
    for i in range(9):                                      # spine ridge, glowing nodes
        cv.ellipse(cx - 36 + i * 9, cy - 15, 1.4, 1.2, CYAN[3] if i % 2 else VOLT[3], emit=0.95)
    near_tip = (cx - 12 - beat * 12, cy + 16 + span * (0.55 - 0.45 * lag))
    near_mid = (cx + 8 - beat * 6, cy + 16 + span * (0.35 - 0.35 * beat))
    cv.poly([(cx + 46, cy + 4), near_mid, near_tip, (cx - 52, cy + 8)], HIDE[3])          # near wing
    for r in range(7):                                      # its fin rays
        u = (r + 1) / 8
        ex = near_mid[0] + (near_tip[0] - near_mid[0]) * u
        ey = near_mid[1] + (near_tip[1] - near_mid[1]) * u
        cv.line(cx + 20 - r * 9, cy + 10, round(ex), round(ey), HIDE[2] if r % 2 else HIDE[4])
    cv.line(cx + 40, cy + 8, round(near_mid[0]), round(near_mid[1]), HIDE[5])            # lit leading edge
    cv.line(round(near_mid[0]), round(near_mid[1]), round(near_tip[0]), round(near_tip[1]), HIDE[4])
    cv.poly([(cx + 4, cy + 12), near_mid, (cx - 20, cy + 12)], BELLY[0])                 # pale underside showing
    on = lambda x, y: _opaque(cv, x, y)
    _mottle(cv, rnd, (cx - 50, cy - 60, cx + 40, cy + 70), 50, on, HIDE[1])
    for k in range(3):                                      # veins over the near wing
        x0, y0 = cx + 16 - k * 18, cy + 12
        ex = x0 + (near_tip[0] - x0) * (0.55 + 0.12 * k)
        ey = y0 + (near_tip[1] - y0) * (0.55 + 0.12 * k)
        _vein(cv, random.Random(f * 17 + k), x0, y0, ex, ey, f + k)
    for k in range(2):                                      # and a glimmer over the far wing
        x0, y0 = cx + 10 - k * 20, cy - 12
        _vein(cv, random.Random(f * 13 + k + 5), x0, y0, x0 + (far_tip[0] - x0) * 0.6, y0 + (far_tip[1] - y0) * 0.6,
              f + k, branches=1)
    cv.ellipse(cx + 56, cy - 2, 14, 12, HIDE[2])            # broad head
    cv.ellipse(cx + 58, cy - 6, 10, 6, HIDE[3])
    cv.ellipse(cx + 60, cy + 4, 10, 5, BELLY[1])
    for dy, col in ((-10, HIDE[2]), (8, HIDE[3])):          # cephalic fins, rolled forward
        cv.poly([(cx + 62, cy + dy - 4), (cx + 84, cy + dy - 2), (cx + 86, cy + dy + 2), (cx + 64, cy + dy + 4)], col)
        cv.line(cx + 64, cy + dy - 3, cx + 84, cy + dy - 1, HIDE[5])
        cv.set(cx + 85, cy + dy, VOLT[3], emit=0.9)
    cv.line(cx + 68, cy + 2, cx + 74, cy + 2, HIDE[0])      # the wide mouth
    for i in range(5):                                      # gill slits on the underside
        cv.line(cx + 40 - i * 4, cy + 8, cx + 40 - i * 4, cy + 12, BELLY[0])
    cv.ellipse(cx + 62, cy - 6, 2.6, 2.2, (14, 16, 26))     # eye, glowing
    cv.set(cx + 63, cy - 7, CYAN[3], emit=1.0)
    hd.soft_light(cv)
    return shade.outline(cv, darken=3)


def build():
    tops = [frame(i) for i in range(FRAMES)]
    sheet = Canvas(W * FRAMES, H)
    for i, fr in enumerate(tops):
        sheet.paste(fr, i * W, 0)
    EXPORT["voltwing"] = "game/assets/creatures/voltwing.png"
    sides = [side(i) for i in range(SIDE_FRAMES)]
    side_sheet = Canvas(SW * SIDE_FRAMES, SH)
    for i, fr in enumerate(sides):
        side_sheet.paste(fr, i * SW, 0)
    EXPORT["voltwing_side"] = "game/assets/creatures/voltwing_side.png"
    entry = dict(name="voltwing", category="creature", file="assets/creatures/voltwing.png", frames=FRAMES,
                 behaviour="voltwing", side="assets/creatures/voltwing_side.png", side_frames=SIDE_FRAMES, scale=1.0,
                 ai="voltwing", disposition="hostile", boss=True, boss_n=4, title="Voltwing",
                 biome="reef", hp=8000, speed=60, glide_speed=230, glide_speed2=300, contact_damage=45,
                 beam_damage=55, beam_width=16, beam_len=360, beam_spin=90, beam_spin2=150,
                 ball_damage=60, ball_time=5.0, ball_speed=70,
                 bolt_damage=70, bolt_blast=35, bolt_every=5.0, bolt_every2=4.0, bolt_lag=0.5, bolt_range=360,
                 far_from=160, far_k=2.5, rush_stop=90, rush_time=2.0,
                 phase2=1 / 3, body=[88, 80], fps=4, found="Summoned with the Ray Whistle (surface, any biome)",
                 drops=[["oceans_bolt", 1.0, 1, 1]], drop_one=["ray_wings", "ray_sweeper", "ray_mount"], chance_drops=[["boltrain", 0.5, 1]], only_drops=True,
                 desc="Voltwing: a colossal electric manta ray, wings crackling with living voltage. Before its beam it "
                      "dashes straight at you, lies flat and turns to face you, then sweeps a voltage beam a full circle round itself - swim round ahead of it. "
                      "It calls ball lightning that hunts you for 5 seconds, glides straight through you back and forth, "
                      "and every few seconds a lightning bolt strikes where you just were (keep moving). Nothing it does "
                      "is stopped by rock. Below a third of its health it swims faster, spins its beam faster and calls "
                      "bolts more often, but no more ball lightning. Swimming away is no escape: the further off you are, the "
                      "faster it comes.")
    write_manifest("assets/creatures/voltwing.json", tag([entry]))
    return {"voltwing": sheet, "voltwing_side": side_sheet}
