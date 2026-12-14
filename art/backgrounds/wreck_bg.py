"""Parallax background for The Wrecks (each layer tiles horizontally, 480 wide, 300 tall).

The background matters most here: enormous sunken ships loom at three distances so the
graveyard looks far bigger than the playable area.
  wreck_far  : barely visible, hazy hulls and mast stumps sunk into the murk, faint rigging.
  wreck_mid  : big broken galleons (one heeled over, one snapped in two) with tattered sails,
               hanging rigging, plank lines picked out by a cold rim light, a few windows
               glowing faintly ghost-green.
  wreck_near : near-black fragments framing the view: a vast bow rearing up, a leaning mast,
               rib timbers and debris on the seabed.
  wreck_ghostship : a pale translucent ghost ship that now and then glides through the far
               water (drawn additive by world.gd).
"""
import math
import random

from pixelkit import Canvas
from pixelkit.catalog import write_manifest

from art.backgrounds.reef_bg import W, H, mounds, specks

EXPORT = {"wreck_far": "game/assets/bg/wreck_far.png", "wreck_mid": "game/assets/bg/wreck_mid.png",
          "wreck_near": "game/assets/bg/wreck_near.png", "wreck_ghostship": "game/assets/bg/wreck_ghostship.png"}
REVIEW = ["wreck_stack", "wreck_ghostship"]


def mix(c, d, k):
    return tuple(int(round(a + (b - a) * k)) for a, b in zip(c, d))


def _rot(pts, piv, a):
    ca, sa = math.cos(a), math.sin(a)
    return [(piv[0] + (x - piv[0]) * ca - (y - piv[1]) * sa, piv[1] + (x - piv[0]) * sa + (y - piv[1]) * ca) for x, y in pts]


def ship(cv, x, ground, L, D, col, seed, tilt=0.0, sink=0.3, flip=1, detail=None, cut=None):
    """Side-view galleon silhouette: hull with raked stern and curved bow, stern castle,
    bowsprit, broken masts with yards and tattered sails, sagging rigging. `detail` =
    (rim colour, plank colour, window glow colour) for the nearer layers. `cut` = keep only
    the stern (or bow) part of a ship snapped in two."""
    rnd = random.Random(seed)
    base = ground + D * sink                                     # keel, sunk into the seabed
    st, bw = x - L / 2, x + L / 2
    hull = [(st, base - D * 0.45), (st + L * 0.06, base), (st + L * 0.72, base)]
    for k in range(1, 7):
        t = k / 6
        hull.append((st + L * (0.72 + 0.28 * t), base - D * 0.95 * t ** 1.7))
    hull += [(bw + 2, base - D - 1), (bw - L * 0.12, base - D), (st + L * 0.24, base - D),
             (st + L * 0.24, base - D - D * 0.45), (st - 2, base - D - D * 0.5)]
    if cut == "stern":
        hull = [(min(px, x + 3), py) for px, py in hull]
    elif cut == "bow":
        hull = [(max(px, x - 3), py) for px, py in hull]
    piv = (x, base)
    if flip < 0:
        hull = [(2 * x - px, py) for px, py in hull]
    hull = _rot(hull, piv, tilt)
    lines = []                                                   # masts, yards, bowsprit, rigging
    masts = [(0.3, 1.0), (0.52, 1.25), (0.76, 0.9)]
    for i, (mu, hk) in enumerate(masts):
        mx = st + L * mu
        if (cut == "stern" and mx > x) or (cut == "bow" and mx < x):
            continue
        full = D * 2.3 * hk
        h = full * (rnd.uniform(0.35, 0.8) if rnd.random() < 0.6 else 1.0)
        lines.append(((mx, base - D), (mx + rnd.uniform(-2, 2), base - D - h), 2 if i == 1 else 1))
        for yk in (0.55, 0.85):
            if full * yk < h - 3:
                yy = base - D - full * yk
                hw = L * 0.13 * hk
                sl = rnd.choice((0, 0, rnd.uniform(-0.4, 0.4)))
                lines.append(((mx - hw, yy - sl * hw), (mx + hw, yy + sl * hw), 1))
                if rnd.random() < 0.7:                           # a tattered sail
                    lines.append(("sail", mx, yy, hw * rnd.uniform(0.7, 1.0), full * 0.25 * rnd.uniform(0.7, 1.1), rnd.random()))
        if rnd.random() < 0.8:                                   # slack rigging down to the rail
            lines.append(("rig", (mx, base - D - h * 0.9), (mx - L * 0.16, base - D)))
            lines.append(("rig", (mx, base - D - h * 0.9), (mx + L * 0.14, base - D)))
    if cut != "stern":
        lines.append(((bw, base - D - 1), (bw + L * 0.18, base - D - L * 0.08), 1))
    for ln in lines:
        if ln[0] == "sail":
            _, mx, yy, hw, hh, r = ln
            pts = [(mx - hw, yy), (mx + hw, yy), (mx + hw * 0.8, yy + hh * (0.6 + 0.4 * r)), (mx, yy + hh * 0.7),
                   (mx - hw * 0.9, yy + hh * (1.0 - 0.3 * r))]
            if flip < 0:
                pts = [(2 * x - px, py) for px, py in pts]
            pts = _rot(pts, piv, tilt)
            sc = mix(col, (150, 165, 160), 0.18) if detail else col
            cv.poly(pts, sc)
            for _ in range(3):                                   # rents in the cloth
                hx, hy = rnd.uniform(-hw * 0.6, hw * 0.6), rnd.uniform(hh * 0.2, hh * 0.7)
                q = _rot([((2 * x - (mx + hx)) if flip < 0 else mx + hx, yy + hy)], piv, tilt)[0]
                cv.ellipse(q[0], q[1], rnd.uniform(1, 3), rnd.uniform(1.5, 4), (0, 0, 0, 0))
            continue
        if ln[0] == "rig":
            _, a, b = ln
            pa, pb = [((2 * x - p[0]) if flip < 0 else p[0], p[1]) for p in (a, b)]
            pa, pb = _rot([pa, pb], piv, tilt)
            n = int(math.dist(pa, pb))
            for i in range(n):                                   # a sagging line
                t = i / max(1, n)
                sag = math.sin(t * math.pi) * n * 0.08
                cv.set(round(pa[0] + (pb[0] - pa[0]) * t), round(pa[1] + (pb[1] - pa[1]) * t + sag), col)
            continue
        a, b, w = ln
        pa, pb = [((2 * x - p[0]) if flip < 0 else p[0], p[1]) for p in (a, b)]
        pa, pb = _rot([pa, pb], piv, tilt)
        for o in range(w):
            cv.line(round(pa[0]) + o, round(pa[1]), round(pb[0]) + o, round(pb[1]), col)
    cv.poly(hull, col)
    if not detail:
        return
    rimc, plank, glow = detail
    xs = [p[0] for p in hull]
    ys = [p[1] for p in hull]
    for yy in range(int(min(ys)), int(max(ys)) + 1):             # plank lines, top rim light
        for xx in range(int(min(xs)), int(max(xs)) + 1):
            if not (0 <= yy < cv.h) or cv.get(xx % cv.w, yy)[:3] != col:
                continue
            above = cv.get(xx % cv.w, yy - 1)
            if above[3] == 0 or above[:3] != col and above[:3] not in (plank, rimc):
                cv.set(xx % cv.w, yy, rimc)
            elif (yy + int(xx * math.sin(tilt) * 0.0)) % 4 == 0 and rnd.random() < 0.85:
                cv.set(xx % cv.w, yy, plank)
    for i in range(rnd.randint(2, 4)):                           # gaps torn in the hull
        hx, hy = rnd.uniform(st + L * 0.3, st + L * 0.7), base - D * rnd.uniform(0.35, 0.75)
        if flip < 0:
            hx = 2 * x - hx
        q = _rot([(hx, hy)], piv, tilt)[0]
        cv.ellipse(q[0], q[1], rnd.uniform(2, 5), rnd.uniform(2, 4), mix(col, (0, 0, 0), 0.5))
    if glow:
        for i in range(rnd.randint(1, 3)):                       # a faint ghost-light in a window
            wx = st + L * rnd.uniform(0.05, 0.2)
            if flip < 0:
                wx = 2 * x - wx
            q = _rot([(wx, base - D - D * 0.25)], piv, tilt)[0]
            cv.rect(round(q[0]), round(q[1]), round(q[0]) + 1, round(q[1]) + 1, glow)


def seabed(cv, col, base, seed, debris=None):
    mounds(cv, col, base, [(1, 5), (3, 3), (8, 1.5)], seed)
    if debris:
        rnd = random.Random(seed)
        for i in range(14):                                      # planks and stumps poking up
            x = rnd.uniform(0, W)
            y = H - base + rnd.uniform(-2, 4)
            a = rnd.uniform(-1.2, 1.2)
            L = rnd.uniform(4, 14)
            cv.line(round(x), round(y), round(x + math.sin(a) * L), round(y - math.cos(a) * L), debris)


def build():
    rnd = random.Random(55)
    # far: barely visible hulks in the murk
    fc = (40, 52, 60)
    far = Canvas(W, H)
    for i in range(5):
        x = (i * W / 5 + rnd.uniform(-15, 15)) % W
        L = rnd.uniform(70, 120)
        ship(far, x, H - 50, L, L * 0.2, fc, 300 + i, tilt=rnd.uniform(-0.15, 0.15), sink=rnd.uniform(0.2, 0.5),
             flip=rnd.choice((1, -1)))
    seabed(far, fc, 52, 3)
    specks(far, 40, (90, 110, 116), 4, H - 60)

    # mid: the big broken galleons
    mc = (27, 34, 40)
    mid = Canvas(W, H)
    specs = [(80, 150, -0.05, None), (250, 170, 0.28, None), (395, 120, -0.08, "stern"), (450, 110, 0.1, "bow")]
    for i, (x, L, tilt, cut) in enumerate(specs):
        ship(mid, x, H - 36, L, L * 0.19, mc, 400 + i, tilt=tilt, sink=0.35, flip=1 if i % 2 == 0 else -1,
             detail=((58, 70, 78), (22, 28, 33), (80, 150, 120)), cut=cut)
    seabed(mid, mc, 38, 6, debris=mc)

    # near: dark fragments framing the view
    nc = (11, 14, 18)
    near = Canvas(W, H)
    bow = [(20, H), (40, H - 120), (58, H - 150), (66, H - 148), (70, H - 120), (82, H)]
    near.poly(bow, nc)                                           # a vast bow rearing out of the sand
    near.line(60, H - 150, 108, H - 200, nc)                     # its bowsprit
    near.line(61, H - 150, 109, H - 200, nc)
    for i in range(7):                                           # rib timbers of a stripped hull
        x = 250 + i * 14
        h = 60 + 25 * math.sin(i / 6 * math.pi)
        for o in range(3):
            near.line(x + o, H - 18, x + o + 8, round(H - 18 - h), nc)
    near.line(250, H - 22, 345, H - 24, nc)
    for o in range(3):                                           # a leaning mast with a broken yard
        near.line(400 + o, H - 10, 455 + o, H - 230, nc)
    near.line(415, H - 168, 470, H - 150, nc)
    seabed(near, nc, 22, 9, debris=nc)

    gs = Canvas(170, 110)                                        # the ghost ship (drawn additive)
    ship(gs, 85, 100, 120, 24, (70, 120, 110), 9, sink=0.0, detail=((150, 220, 200), (50, 90, 84), (200, 255, 230)))
    write_manifest("assets/bg/wreck_bg.json", [
        {"name": "wreck_far", "category": "background", "file": "assets/bg/wreck_far.png", "parallax": 0.1,
         "desc": "The Wrecks far layer: hazy hulks, mast stumps and rigging barely visible in the grey-blue murk."},
        {"name": "wreck_mid", "category": "background", "file": "assets/bg/wreck_mid.png", "parallax": 0.25,
         "desc": "The Wrecks mid layer: enormous broken galleons (one heeled over, one snapped in two) with tattered sails, slack rigging, rim-lit planking, torn gaps and faint ghost-green windows."},
        {"name": "wreck_near", "category": "background", "file": "assets/bg/wreck_near.png", "parallax": 0.45,
         "desc": "The Wrecks near layer: near-black fragments framing the view - a vast bow rearing from the sand, rib timbers, a leaning mast, debris."},
        {"name": "wreck_ghostship", "category": "background", "file": "assets/bg/wreck_ghostship.png",
         "desc": "Ghost ship: now and then a pale, translucent galleon glides slowly through the far water."}])
    stack = Canvas(W, H)
    stack.px[:, :, :3] = (44, 60, 70)
    stack.px[:, :, 3] = 255
    stack.paste(far, 0, -20)
    stack.paste(gs, 180, 60)
    stack.paste(mid, 0, 10)
    stack.paste(near, 0, 40)
    return {"wreck_far": far, "wreck_mid": mid, "wreck_near": near, "wreck_ghostship": gs, "wreck_stack": stack}
