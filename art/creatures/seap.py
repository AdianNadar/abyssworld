"""S.E.A.P. (boss #7, summoned at the titanium lab's beacon with an Ocean's Bolt) and its mini probes
-> seap.json + assets/creatures/seap/.

  seap        a huge mechanical titanium probe seen side-on (faces right): a riveted plated hull, a
              great sensor eye in a dark socket at its nose, twin jet nozzles at the stern, a hazard-
              striped dorsal ridge and a blinking antenna. Its spider legs and claws are drawn by
              seap.gd from the three belly sockets (they fold up and spread out). Sheet: 4 eye frames
              (the iris scans), row 0 normal (cyan eye), row 1 corrupted (red eye, cracked plates,
              sparking wires) below 1/3 health.
  seap_probe  a little titanium drone pod with one eye and a thruster, 2 frames x 2 rows (normal /
              corrupted). The S.E.A.P. sends a pair out for every 1/20 of its health lost.
"""
import math

from pixelkit import Canvas, ramp, shade
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag

EXPORT = {}
REVIEW = ["seap_lineup"]

TI = ramp("seap_ti", "#8494a6", dark=3, light=2, hue_shift=0.01)      # 0..5
DARK = ramp("seap_dark", "#2a3240", dark=2, light=2)
HAZ = ramp("seap_haz", "#f0c030", dark=1, light=1)
CYAN = ramp("seap_cyan", "#40d8ff", dark=2, light=2)
RED = ramp("seap_red", "#ff3040", dark=2, light=2)
RUST = ramp("seap_rust", "#7a4a3a", dark=1, light=1)

BW, BH = 112, 72
EYE = (88, 34)
SOCKETS = [(34, 52), (54, 55), (74, 52)]           # belly leg sockets (px in the frame)
FRAMES = 4


def hull(f, bad):
    """One body frame. f = eye frame (0..3), bad = corrupted."""
    cv = Canvas(BW, BH)
    cx, cy, rx, ry = 54, 34, 44, 21
    for y in range(BH):
        for x in range(BW):
            e = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
            if e <= 1.0:
                band = (y - (cy - ry)) / (2 * ry)
                c = TI[4] if band < 0.28 else TI[3] if band < 0.6 else TI[2] if band < 0.85 else TI[1]
                cv.set(x, y, c)
    op = cv.opaque                                               # plate seams + rivets
    for sx in range(22, 92, 12):
        for y in range(BH):
            if op[y, sx] and op[y, max(0, sx - 3)] and op[y, min(BW - 1, sx + 3)]:
                cv.set(sx, y, TI[1])
        for y in range(cy - ry + 4, cy + ry - 3, 6):
            if op[y, sx + 2]:
                cv.set(sx + 2, y, TI[5])
    for x in range(14, 96):                                        # horizontal seam along the side
        if op[cy + 6, x]:
            cv.set(x, cy + 6, TI[1])
    # dorsal ridge with hazard stripes
    for x in range(30, 74):
        for y in range(cy - ry - 4, cy - ry + 3):
            if y >= cy - ry - 3 + (1 if x in (30, 73) else 0):
                cv.set(x, y, HAZ[2] if ((x + y) // 3) % 2 else DARK[1])
    for x in range(30, 74):
        cv.set(x, cy - ry - 4, TI[3])
    # antenna with a blinking tip
    for y in range(cy - ry - 13, cy - ry - 4):
        cv.set(64, y, TI[2])
        cv.set(65, y, TI[1])
    tip = (RED if bad else CYAN)
    lit = f % 2 == 0
    cv.rect(63, cy - ry - 16, 66, cy - ry - 13, tip[3] if lit else tip[1], emit=0.9 if lit else None)
    # stern jet nozzles
    for ny in (cy - 8, cy + 6):
        cv.poly([(0, ny - 6), (14, ny - 4), (14, ny + 4), (0, ny + 6)], TI[2])
        cv.poly([(0, ny - 4), (5, ny - 3), (5, ny + 3), (0, ny + 4)], DARK[0])
        for y in range(ny - 2, ny + 3):
            cv.set(1, y, CYAN[3] if not bad else RED[2], emit=0.7)
            cv.set(2, y, CYAN[2] if not bad else RED[1], emit=0.5)
    # vent grille on the flank
    for k in range(4):
        cv.rect(40 + k * 5, cy - 2, 42 + k * 5, cy + 3, DARK[1])
        cv.rect(40 + k * 5, cy - 2, 42 + k * 5, cy - 2, DARK[3])
    # belly sockets
    for (sx, sy) in SOCKETS:
        cv.ellipse(sx, sy, 4, 3, DARK[1])
        cv.ellipse(sx, sy, 2, 1, DARK[0])
    # the great eye: a dark socket ring, a coloured iris that scans, a slit pupil
    ex, ey = EYE
    cv.ellipse(ex, ey, 14, 14, TI[1])
    cv.ellipse(ex, ey, 12, 12, DARK[0])
    col = RED if bad else CYAN
    look = [0, 2, 0, -2][f]
    cv.ellipse(ex + 1 + look // 2, ey, 9, 9, col[1], emit=0.6)
    cv.ellipse(ex + 1 + look // 2, ey, 7, 7, col[2], emit=0.8)
    cv.ellipse(ex + 2 + look // 2, ey, 4, 5, col[3], emit=1.0)
    for y in range(ey - 5, ey + 6):
        cv.set(ex + 3 + look, y, DARK[0])
    cv.rect(ex - 4, ey - 8, ex - 2, ey - 6, (255, 255, 255), emit=1.0)   # glint
    if bad:                                                        # cracks, rust, sparking wires
        for (x0, y0, pts) in ((30, 22, [(3, 2), (5, 5), (4, 9)]), (66, 44, [(-3, 2), (-2, 6)]),
                              (48, 18, [(2, 3), (1, 6), (4, 8)])):
            px, py = x0, y0
            for dx, dy in pts:
                cv.line(px, py, x0 + dx, y0 + dy, DARK[0])
                px, py = x0 + dx, y0 + dy
        for (x, y, r) in ((24, 40, 4), (60, 24, 3), (78, 48, 3)):
            for yy in range(y - r, y + r + 1):
                for xx in range(x - r, x + r + 1):
                    if (xx - x) ** 2 + (yy - y) ** 2 <= r * r and op[yy, xx] and (xx * 7 + yy * 3) % 3:
                        cv.set(xx, yy, RUST[1])
        sp = [(36, 27), (70, 42), (52, 47)][f % 3]
        cv.line(sp[0], sp[1], sp[0] + 4, sp[1] - 3, (255, 120, 160), emit=1.0)
        cv.set(sp[0] + 5, sp[1] - 4, (255, 255, 255), emit=1.0)
    shade.light(cv, (-1, -1), hi=1, lo=1)
    out = shade.outline(cv, darken=3)
    return _fit(out, BW, BH)


def _fit(cv, w, h):
    if cv.w == w and cv.h == h:
        return cv
    out = Canvas(w, h)
    out.paste(cv, -(cv.w - w) // 2, -(cv.h - h) // 2)
    return out


PW, PH = 16, 14


def probe(f, bad):
    cv = Canvas(PW, PH)
    for y in range(PH):
        for x in range(PW):
            if ((x - 8) / 6.5) ** 2 + ((y - 7) / 5) ** 2 <= 1.0:
                cv.set(x, y, TI[4] if y < 5 else TI[3] if y < 9 else TI[2])
    cv.rect(1, 5, 3, 9, TI[1])                                    # thruster
    cv.rect(1, 6, 1, 8, (CYAN if not bad else RED)[3], emit=0.9 if f == 0 else 0.5)
    col = RED if bad else CYAN
    cv.ellipse(10, 7, 3, 3, DARK[0])
    cv.ellipse(10 + (f % 2), 7, 2, 2, col[2], emit=0.9)
    cv.set(11 + (f % 2), 7, col[4], emit=1.0)
    cv.rect(6, 1, 7, 1, TI[2])                                     # stub antenna
    shade.light(cv, (-1, -1), hi=1, lo=1)
    return _fit(shade.outline(cv, darken=3), PW, PH)


def grid(frames_rows, w, h):
    out = Canvas(w * len(frames_rows[0]), h * len(frames_rows))
    for r, row in enumerate(frames_rows):
        for i, fr in enumerate(row):
            out.paste(fr, i * w, r * h)
    return out


def build():
    out = {}
    body = grid([[hull(f, False) for f in range(FRAMES)], [hull(f, True) for f in range(FRAMES)]], BW, BH)
    mini = grid([[probe(f, False) for f in range(2)], [probe(f, True) for f in range(2)]], PW, PH)
    out["seap"] = body
    out["seap_probe"] = mini
    EXPORT["seap"] = "game/assets/creatures/seap/seap.png"
    EXPORT["seap_probe"] = "game/assets/creatures/seap/seap_probe.png"
    entries = [
        dict(name="seap", category="creature", file="assets/creatures/seap/seap.png", frames=FRAMES, rows=2,
             behaviour="seap", ai="seap", disposition="hostile", boss=True, boss_n=7, title="S.E.A.P.",
             biome="reef", hp=16000, speed=65, jet_speed=360, jet_speed2=430, contact_damage=55, claw_damage=50, claw_damage2=60,
             laser_damage=40, laser_damage2=52, laser_tick=0.2, laser_range=420, sweep=1.4, sweep2=2.2,
             probes=2, probe_cap=8, phase2=1.0 / 3.0, sockets=[list(s) for s in SOCKETS], eye=list(EYE),
             leg_reach=46, fps=4,
             found="Power the broken beacon in the titanium lab (Reef surface) with an Ocean's Bolt",
             drops=[["titanium_bar", 1.0, 50, 50], ["thermal_gear", 1.0, 1, 1], ["seap_trophy", 1.0, 1, 1]],
             chance_drops=[["sea_jetpack", 0.25, 1], ["seap_laser", 0.2, 1]], only_drops=True,
             desc="S.E.A.P.: a vast titanium probe that answered the lab's beacon, all riveted plate and one great "
                  "sensor eye. It walks the water on spider legs that fold away when it jets, zooming at you on "
                  "its stern jets; it snaps its claws at you up close, and it sweeps a laser from its eye that cuts "
                  "through rock. For every 1/20 of its health you strip off, it sends out a pair of mini probes. "
                  "At 1/3 health it is corrupted: its eye turns red, its laser burns hotter and swings wildly, and "
                  "it moves erratically."),
        dict(name="seap_probe", category="creature", file="assets/creatures/seap/seap_probe.png", frames=2, rows=2,
             behaviour="seap_probe", ai="seap_probe", disposition="hostile", biome="reef", hp=110, speed=95,
             contact_damage=22, zap_damage=18, zap_every=2.4, zap_speed=170, drops=[],
             found="Sent out by S.E.A.P.",
             desc="S.E.A.P. mini probe: a little titanium drone pod with one eye and a thruster. It darts round "
                  "you, rams you and fires small zaps."),
    ]
    write_manifest("assets/creatures/seap.json", tag(entries))
    lin = Canvas(BW * 2 + PW * 2 + 24, BH + 8)
    fr = Canvas(BW, BH)
    fr.px = body.px[:BH, :BW].copy()
    fr.emit = body.emit[:BH, :BW].copy()
    lin.paste(fr, 2, 4)
    fr2 = Canvas(BW, BH)
    fr2.px = body.px[BH:, :BW].copy()
    fr2.emit = body.emit[BH:, :BW].copy()
    lin.paste(fr2, BW + 8, 4)
    m1 = Canvas(PW, PH)
    m1.px = mini.px[:PH, :PW].copy()
    m1.emit = mini.emit[:PH, :PW].copy()
    lin.paste(m1, BW * 2 + 14, BH - PH)
    out["seap_lineup"] = lin
    return out
