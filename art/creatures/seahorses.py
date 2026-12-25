"""Seahorses (the seahorse redo): nearly 2 blocks tall, each species its own shape.

  pacific_seahorse       classic orange, slender, tall spiky coronet          reef surface + underground
  bigbelly_seahorse      yellow, larger, a big round pot belly, long snout     reef + kelp, surface + underground
  knysna_seahorse        purple, short and hunched: stubby snout, high crown,
                         deep chest, a tight little tail curl                  reef surface + underground
  bartholomews_seahorse  purple-grey, covered in pink bumps (rarer)            reef underground + Dark Caverns

Drawn from a spine (neck -> tail tip, Catmull-Rom) with a thickness profile: shaded trunk
(lit belly / front, dark back), ring ridges across the trunk, bony knobs on the back edge,
then the head (angled, tube snout, coronet), a dorsal fin that ripples and a pectoral fin
that buzzes behind the head. 4 frames: fin ripple + a slight tail curl. Faces right.
Stats + AI in assets/creatures/seahorses.json (creature.gd ai hover). No drops.
"""
import math

from pixelkit import Canvas, ramp
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag
from art.creatures.fauna import sheet, finish

HD_GRAIN = 0.03
EXPORT = {}
REVIEW = ["seahorses_lineup"]
FRAMES = 4
EYE_D = (20, 18, 26)
EYE_HI = (240, 240, 232)


def _cr(p0, p1, p2, p3, t):
    t2, t3 = t * t, t * t * t
    return tuple(0.5 * ((2 * p1[i]) + (-p0[i] + p2[i]) * t + (2 * p0[i] - 5 * p1[i] + 4 * p2[i] - p3[i]) * t2
                        + (-p0[i] + 3 * p1[i] - 3 * p2[i] + p3[i]) * t3) for i in (0, 1))


def spine(pts, n=80):
    """Sample a Catmull-Rom curve through pts; returns [(x, y, s)] with s 0..1 along it."""
    P = [pts[0]] + list(pts) + [pts[-1]]
    out = []
    segs = len(pts) - 1
    for i in range(n + 1):
        u = i / n * segs
        k = min(segs - 1, int(u))
        x, y = _cr(P[k], P[k + 1], P[k + 2], P[k + 3], u - k)
        out.append((x, y, i / n))
    return out


def curl_pts(cx, cy, r, turns, start, n=9):
    """Tail spiral from the tail end `start`: round the left of (cx, cy), down, forward, up, tightening."""
    th0 = math.atan2(start[1] - cy, start[0] - cx)
    out = []
    for i in range(1, n + 1):
        u = i / n
        th = th0 - u * turns * math.tau
        rr = r * (1 - 0.55 * u)
        out.append((cx + rr * math.cos(th), cy + rr * math.sin(th)))
    return out


def curl(cx, cy, r, turns=1.0, n=7):
    """Tail spiral: starts on the left of (cx, cy), runs down, forward and up, tightening."""
    out = []
    for i in range(1, n + 1):
        u = i / n
        th = math.pi - u * turns * math.tau
        rr = r * (1 - 0.45 * u)
        out.append((cx + rr * math.cos(th), cy + rr * math.sin(th)))
    return out


def _prof(prof, s):
    for (a, ra), (b, rb) in zip(prof, prof[1:]):
        if s <= b:
            u = (s - a) / max(1e-6, b - a)
            u = (1 - math.cos(u * math.pi)) / 2
            return ra + (rb - ra) * u
    return prof[-1][1]


def seahorse(f, S):
    W, H = S["W"], S["H"]
    cv = Canvas(W, H)
    b, bel, fin = S["body"], S["belly"], S["fin"]
    ph = f / FRAMES * math.tau
    curl = 0.5 * math.sin(ph)
    pts = [(x, y) for x, y in S["spine"]]
    sp = spine(pts)

    # --- dorsal fin (behind the back, on the left side of the trunk)
    fa, fb = S["dorsal"]
    ia, ib = int(fa * len(sp)), int(fb * len(sp))
    base = sp[ia:ib]
    n = len(base)
    for j, (x, y, s) in enumerate(base):
        r = _prof(S["prof"], s)
        u = j / max(1, n - 1)
        h = S["dorsal_h"] * math.sin(u * math.pi) ** 0.7 * (0.75 + 0.25 * math.sin(ph * 2 + u * 7))
        for d in range(int(h * 2) + 1):
            xx = x - r - d * 0.5 + 0.4
            yy = y + d * 0.12
            ray = (j + f) % 3 == 0
            cv.set(int(round(xx)), int(round(yy)), fin[3] if ray else fin[1])

    # --- trunk: discs along the spine. Belly / front: alternating pale ring bands (the bony
    # rings); back: base colour with a dark back edge and a bony knob at every ring
    step = S.get("ring", 1.7)
    arc, last = [0.0], sp[0]
    for x, y, s_ in sp[1:]:
        arc.append(arc[-1] + math.hypot(x - last[0], y - last[1]))
        last = (x, y, s_)
    for (x, y, s), L in zip(sp, arc):
        r = _prof(S["prof"], s)
        ring = int(L / step) % 2
        for yy in range(int(y - r) - 1, int(y + r) + 2):
            for xx in range(int(x - r) - 1, int(x + r) + 2):
                dx, dy = xx - x, yy - y
                if dx * dx + dy * dy > r * r + 0.3:
                    continue
                side = dx / max(0.8, r)
                if s < S["belly_to"] and side > 0.2:
                    c = bel[3] if ring else bel[2]
                elif side < -0.5:
                    c = b[1]
                elif side < 0.2:
                    c = b[2] if ring else b[3]
                else:
                    c = b[3] if ring else b[2]
                cv.set(xx, yy, c)
    if S.get("knobs", True):
        for (x, y, s), L, L2 in zip(sp, arc, arc[1:]):
            if s < 0.92 and int(L / step) != int(L2 / step):
                r = _prof(S["prof"], s)
                cv.set(int(round(x - r - 0.7)), int(round(y)), b[2])

    # --- head: angled oval on top of the neck, tube snout forward, coronet on top
    hx, hy = S["head"]
    hr = S["head_r"]
    cv.ellipse(hx, hy, hr[0], hr[1], b[2])
    cv.ellipse(hx + 0.6, hy + 0.6, hr[0] * 0.6, hr[1] * 0.55, b[3])        # lit cheek
    sx0, sy0, sx1, sy1, sw = S["snout"]
    cv.poly([(sx0, sy0 - sw), (sx1, sy1 - sw * 0.7), (sx1 + 0.6, sy1), (sx1, sy1 + sw * 0.8), (sx0, sy0 + sw)], b[3])
    cv.line(int(round(sx0)), int(round(sy0 + sw * 0.6)), int(round(sx1)), int(round(sy1 + sw * 0.5)), b[2])
    for (x, y) in S["crown"]:
        cv.set(int(round(x)), int(round(y)), b[3])
    # gill / opercle ridge
    cv.set(int(round(hx - 0.5)), int(round(hy + hr[1] * 0.6)), b[1])

    # --- pectoral fin behind the head: buzzes
    px, py = S["pect"]
    flap = (0, 1, 0, -1)[f]
    cv.poly([(px, py - 0.5), (px - 2.2, py - 1.2 + flap * 0.5), (px - 2.4, py + 1.2 + flap * 0.5), (px, py + 1)], fin[2])

    for fn in S.get("marks", ()):
        fn(cv, S, sp)
    cv = finish(cv, light=False)
    # --- tail spiral, after the outline so its loop stays open: a 1-px line (2 px where it leaves
    # the body) with a dark outer edge; it tightens and relaxes a little with the frames
    cx, cy, r, *tw = S["curl"]
    turns = (tw[0] if tw else 1.0) + 0.06 * curl
    tail = spine([pts[-2], pts[-1]] + curl_pts(cx, cy, r, turns, pts[-1]), 120)
    seen = set()
    for i, (x, y, u) in enumerate(tail):
        if u < 0.08:
            continue
        X, Y = int(round(x)), int(round(y))
        if (X, Y) in seen:
            continue
        seen.add((X, Y))
        cv.set(X, Y, b[2] if u < 0.6 else b[1])
        if u < 0.35:
            cv.set(X - 1, Y, b[1])
    ex, ey = S["eye"]
    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        cv.set(ex + dx, ey + dy, bel[3])
    cv.set(ex, ey, EYE_D)
    cv.set(ex + 1, ey - 1, EYE_HI)
    for fn in S.get("after", ()):
        fn(cv, S, sp)
    return cv


# ------------------------------------------------------------------ marks
def speckles(cols, every=7, seed=3):
    def fn(cv, S, sp):
        for i, (x, y, s) in enumerate(sp):
            if s < 0.8 and (i * 13 + seed) % every == 0:
                r = _prof(S["prof"], s)
                xx = int(round(x + ((i * 7) % 5 - 2) * r * 0.3))
                if cv.get(xx, int(round(y)))[3]:
                    cv.set(xx, int(round(y)), cols[(i // every) % len(cols)])
    return fn


def pink_bumps(cv, S, sp):
    """Bartholomew's: raised pink tubercles all over (a lit pixel with a dark foot)."""
    pink = S["bump"]
    for i, (x, y, s) in enumerate(sp):
        if i % 7 or s > 0.92:
            continue
        r = _prof(S["prof"], s)
        for off in (((-0.5, 0),) if (i // 7) % 2 else ((0.4, 0),)):
            xx, yy = int(round(x + off[0] * r)), int(round(y + off[1] * 0.5))
            if cv.get(xx, yy)[3]:
                cv.set(xx, yy, pink[3])
                if cv.get(xx, yy + 1)[3]:
                    cv.set(xx, yy + 1, pink[1])
    hx, hy = S["head"]
    for dx, dy in ((-1, -1), (1, 0), (0, 1)):
        cv.set(int(round(hx + dx)), int(round(hy + dy)), pink[3])


def edge_bumps(cv, S, sp):
    """Bartholomew's: bumps stick out past the outline here and there."""
    pink = S["bump"]
    for i, (x, y, s) in enumerate(sp):
        if i % 14 or s > 0.8:
            continue
        r = _prof(S["prof"], s)
        side = -1 if (i // 9) % 2 else 1
        xx = int(round(x + side * (r + 1.2)))
        if not cv.get(xx, int(round(y)))[3]:
            cv.set(xx, int(round(y)), pink[2])


def belly_sheen(cv, S, sp):
    """Big-belly: a pale highlight on the round pouch and fine pale bands."""
    bel = S["belly"]
    for x, y, s in sp:
        if 0.3 < s < 0.6:
            r = _prof(S["prof"], s)
            xx = int(round(x + r * 0.45))
            if cv.get(xx, int(round(y - 0.5)))[3]:
                cv.set(xx, int(round(y - 0.5)), bel[4])


# ------------------------------------------------------------------ species
def R(name, hexc, d=2, l=2):
    return ramp(name, hexc, dark=d, light=l)


PACIFIC = dict(
    W=16, H=22, head=(8.2, 3.4), head_r=(2.2, 1.8), snout=(9.8, 3.8, 14.2, 4.8, 0.75),
    crown=[(6.6, 1.2), (7.2, 0.4), (7.9, 0.9), (8.5, 0.3), (6.4, 2.0)], eye=(9, 3), pect=(7.6, 6.8),
    spine=[(7.0, 4.8), (7.3, 6.6), (8.6, 9.0), (8.6, 11.6), (7.2, 13.8), (6.2, 15.8)], curl=(8.6, 18.4, 2.6),
    prof=[(0.0, 1.5), (0.12, 1.3), (0.3, 2.3), (0.45, 2.5), (0.62, 1.8), (0.8, 1.1), (1.0, 0.7)],
    belly_to=0.6, dorsal=(0.42, 0.68), dorsal_h=3.0,
    body=R("pac_body", "#e0702a"), belly=R("pac_belly", "#f6b064"), fin=R("pac_fin", "#f4c890"),
    marks=[speckles([(255, 224, 170)], 19)])

BIGBELLY = dict(
    W=18, H=24, head=(8.4, 3.6), head_r=(2.3, 1.9), snout=(10.0, 4.0, 15.8, 4.8, 0.75),
    crown=[(7.0, 1.4), (7.7, 0.8), (8.4, 1.2)], eye=(9, 3), pect=(7.8, 7.2),
    spine=[(7.2, 5.0), (7.6, 7.0), (9.6, 9.8), (10.2, 12.6), (8.6, 15.2), (7.2, 17.0)], curl=(9.6, 19.8, 2.6),
    prof=[(0.0, 1.6), (0.12, 1.4), (0.3, 2.8), (0.42, 3.6), (0.55, 3.2), (0.7, 1.8), (0.85, 1.1), (1.0, 0.7)],
    belly_to=0.65, dorsal=(0.45, 0.7), dorsal_h=3.2, knobs=False,
    body=R("bb_body", "#e2b42c"), belly=R("bb_belly", "#fbe48a"), fin=R("bb_fin", "#fff0b8"),
    marks=[belly_sheen, speckles([(150, 104, 30)], 13, 5)])

KNYSNA = dict(          # hunched: head tipped down, short thick snout, tall crown, deep chest, tight curl
    W=15, H=20, head=(7.8, 3.4), head_r=(2.2, 1.9), snout=(9.4, 4.0, 12.8, 6.0, 1.0),
    crown=[(6.2, 1.2), (6.6, 0.4), (7.2, 0.0), (7.8, 0.4), (7.0, 0.9)], eye=(9, 3), pect=(6.4, 7.2),
    spine=[(6.6, 5.2), (6.6, 6.8), (8.2, 9.0), (8.0, 11.2), (6.6, 12.8), (5.4, 14.0)], curl=(7.8, 16.4, 2.5, 1.05),
    prof=[(0.0, 1.4), (0.12, 1.2), (0.3, 3.0), (0.45, 2.8), (0.62, 1.8), (0.8, 1.1), (1.0, 0.7)],
    belly_to=0.6, dorsal=(0.42, 0.66), dorsal_h=2.6, ring=1.5,
    body=R("kn_body", "#8a3cb8"), belly=R("kn_belly", "#c88ae8"), fin=R("kn_fin", "#e2c0f4"),
    marks=[speckles([(232, 196, 250)], 15, 1)])

BARTHOLOMEW = dict(
    W=16, H=22, head=(8.0, 3.6), head_r=(2.3, 1.9), snout=(9.6, 4.0, 13.4, 5.0, 0.85),
    crown=[(6.6, 1.4), (7.3, 0.8), (8.0, 1.2)], eye=(9, 3), pect=(7.4, 7.0),
    spine=[(7.0, 5.0), (7.3, 6.8), (8.6, 9.2), (8.6, 11.8), (7.2, 14.0), (6.2, 16.0)], curl=(8.6, 18.6, 2.6),
    prof=[(0.0, 1.6), (0.12, 1.4), (0.3, 2.4), (0.45, 2.6), (0.62, 1.9), (0.8, 1.2), (1.0, 0.75)],
    belly_to=0.6, dorsal=(0.42, 0.68), dorsal_h=2.8, knobs=False,
    body=R("bart_body", "#8a7c96"), belly=R("bart_belly", "#b0a2b8"), fin=R("bart_fin", "#d4c4dc"),
    bump=R("bart_bump", "#f07ab0"),
    marks=[pink_bumps], after=[edge_bumps])

H = dict(ai="hover", disposition="friendly", speed=5, fps=6, swim_frames=FRAMES, drops=[], biome="reef")
SPECIES = {
    "pacific_seahorse": (PACIFIC, dict(H, hp=10, body=[5, 9],
                         desc="Pacific seahorse: the classic orange seahorse, slender and spiky-crowned, bobbing "
                              "upright by the coral on the reef and in its caves, tail curled and fins buzzing.")),
    "bigbelly_seahorse": (BIGBELLY, dict(H, hp=14, body=[6, 10],
                          desc="Big-bellied seahorse: a large yellow seahorse with a round pot belly and a long "
                               "snout, drifting slowly by the coral on the reef and in its caves, and among the kelp of the Kelp Forest, above and below.")),
    "knysna_seahorse": (KNYSNA, dict(H, hp=10, body=[5, 8],
                        desc="Knysna seahorse: a short, hunched purple seahorse with a stubby snout, a tall crown "
                             "and a tight little tail curl. Found by the coral on the reef and in its caves.")),
    "bartholomews_seahorse": (BARTHOLOMEW, dict(H, hp=10, body=[5, 9],
                              desc="Bartholomew's seahorse: purple-grey and covered in raised pink bumps. A rarer "
                                   "seahorse of the reef caves and the Dark Caverns.")),
}


def build():
    out, entries = {}, []
    for name, (S, extra) in SPECIES.items():
        cv = sheet([seahorse(i, S) for i in range(FRAMES)])
        out[name] = cv
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=FRAMES,
                            behaviour="hover", **extra))
    write_manifest("assets/creatures/seahorses.json", tag(entries))
    items = list(out.values())
    lin = Canvas(sum(c.w + 3 for c in items) + 4, max(c.h for c in items) + 4)
    x = 2
    for c in items:
        lin.paste(c, x, lin.h - 2 - c.h)
        x += c.w + 3
    out["seahorses_lineup"] = lin
    return out
