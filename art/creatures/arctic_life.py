"""Arctic additions: three squid (adult + baby each) and the toothfish. Not placed in spawns.txt yet.

  flying_squid    sleek red-brown torpedo, big diamond fins at the tip, long clubbed tentacles;
                  quick, bites if you come close
  armhook_squid   pale, see-through peach-pink, small round fins, long arms lined with dark hooks;
                  slow and passive
  bobtail_squid   the smallest: a round little bob of a body with ear-like fins on its sides, huge
                  eyes, short arms, sandy-orange speckles; nips if you come close
  *_baby          the same squid smaller, with bigger eyes for its size
  toothfish       bass-sized, heavy grey-brown predator with a wide jaw of sharp teeth; dangerous

Squid are drawn mantle-first (facing right = the way they jet) with an 8-frame jet cycle:
  0-1  the mantle squeezes (longer, thinner), the arms snap together into a point: the push
  2-3  glide, streamlined
  4-7  the mantle refills (rounder), the arms flare out and drift, ready for the next push
the fins ripple all the way through and the colour cells (chromatophores) flicker frame to frame.
Stats in assets/creatures/arctic_life.json. No drops of their own.
"""
import math
import random

from pixelkit import Canvas, ramp, hd, shade
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag
from art.creatures.fauna import sheet, finish, bend, SWIM

HD_GRAIN = 0.03
EXPORT = {}
REVIEW = ["arctic_life_lineup", "arctic_life_frames"]
FRAMES = 8
EYE_D = (12, 10, 18)
TOOTH = (238, 234, 222)


def ln(cv, x0, y0, x1, y1, c):
    cv.line(int(round(x0)), int(round(y0)), int(round(x1)), int(round(y1)), c)


def R(name, hexc, d=2, l=2):
    return ramp(name, hexc, dark=d, light=l)


def pulse(f):
    """Jet cycle -> (squeeze 0..1, spread 0..1). 0-1 push, 2-3 glide, 4-7 refill + flare."""
    sq = (1.0, 0.8, 0.45, 0.2, 0.0, 0.0, 0.1, 0.4)[f]
    sp = (0.0, 0.0, 0.1, 0.3, 0.7, 1.0, 0.9, 0.5)[f]
    return sq, sp


def squid(f, S, k=1.0):
    sq, sp = pulse(f)
    ph = f / FRAMES * math.tau
    W, H = int(round(S["W"] * k)) + 2, int(round(S["H"] * k)) + 2
    cv = Canvas(W, H)
    cy = H / 2 - 0.5
    m, fin, arm = S["mantle"], S["fin"], S["arm"]
    # mantle: collar at xc, tip at xt; it stretches and narrows as it squeezes
    stretch = 1 + 0.12 * sq
    xc = S["collar"] * k + 1
    ml = S["mlen"] * k * stretch
    xt = xc + ml
    rad = S["mrad"] * k * (1 - 0.28 * sq)
    shape = S.get("mshape", "torpedo")

    def mr(t):                                   # mantle half-height at t (0 collar -> 1 tip)
        if shape == "bob":
            return rad * math.sqrt(max(0.0, 1 - (2 * t - 1) ** 2)) * (0.85 + 0.15 * (1 - t))
        return rad * max(0.0, 1 - t) ** 0.6 * (0.9 + 0.1 * math.sin(min(1.0, t * 4) * math.pi / 2))

    # --- arms + tentacles (behind the head): trailing left of the head
    xh = xc - S["head"] * k
    la = S["alen"] * k * (1 - 0.15 * sp)
    n_arms = S.get("arms", 5)
    for i in range(n_arms):
        off = (i - (n_arms - 1) / 2) / max(1, (n_arms - 1) / 2)       # -1 .. 1
        ang = off * (0.06 + 0.7 * sp)                                  # flare
        phase = i * 0.9
        thick = S.get("athick", 1.4) * k
        steps = max(6, int(la * 2))
        for s in range(steps + 1):
            t = s / steps
            x = xh - t * la * math.cos(ang)
            yw = math.sin(ph * 1.5 - t * 5 + phase) * (0.4 + 1.6 * sp) * t * k
            y = cy + off * S.get("abase", 1.4) * k + t * la * math.sin(ang) + yw
            c = arm[2] if i % 2 else arm[3]
            cv.set(int(round(x)), int(round(y)), c)
            if t < 0.35 and thick > 1.0:
                cv.set(int(round(x)), int(round(y + (1 if off >= 0 else -1))), arm[1])
            if S.get("hooks") and i % 2 == 0 and s % 4 == 2 and t > 0.3 and sp > 0.25:
                cv.set(int(round(x)), int(round(y)), S["hooks"])
    if S.get("tentacles"):                       # the two long feeding tentacles with clubs
        tl = la * S["tentacles"]
        for sgn in (-1, 1):
            steps = int(tl * 2)
            pts = []
            for s in range(steps + 1):
                t = s / steps
                x = xh - t * tl
                y = cy + sgn * (0.6 + 2.2 * sp * t) * k + math.sin(ph * 1.5 - t * 4 + sgn) * (0.5 + 1.8 * sp) * t * k
                pts.append((x, y))
                cv.set(int(round(x)), int(round(y)), arm[1])
            cx_, cy_ = pts[-1]
            cv.ellipse(cx_ + 0.5, cy_, 1.2 * k, 0.8 * k, arm[2])        # club

    # --- head
    hr = S["hrad"] * k
    cv.ellipse(xh + (xc - xh) * 0.45, cy, (xc - xh) * 0.55 + 0.5, hr, m[2])
    cv.ellipse(xh + (xc - xh) * 0.45, cy + hr * 0.4, (xc - xh) * 0.4, hr * 0.5, S["belly"][2])

    # --- mantle body, countershaded, with a translucent sheen
    for x in range(int(xc) - 1, int(xt) + 2):
        t = (x - xc) / max(1.0, ml)
        if t < -0.05 or t > 1.0:
            continue
        r = mr(max(0.0, t))
        if r < 0.35:
            continue
        for y in range(int(math.floor(cy - r)), int(math.ceil(cy + r)) + 1):
            if abs(y - cy) > r + 0.3:
                continue
            q = (y - (cy - r)) / max(0.8, 2 * r)
            if q < 0.12:
                c = m[1]
            elif q < 0.5:
                c = m[2]
            elif q < 0.62:
                c = m[3]
            else:
                c = S["belly"][2] if q < 0.9 else S["belly"][1]
            cv.set(x, y, c)
    # --- fins (over the mantle edge): ripple
    fk = S["fins"]
    wave = math.sin(ph * 2)
    if fk == "diamond":                          # flying squid: big rhomboid fins over the last third
        for sgn in (-1, 1):
            a = xt - ml * 0.42
            span = rad * 1.1 * (0.8 + 0.3 * wave * sgn)
            cv.poly([(a, cy + sgn * mr(0.58) * 0.7), (a + ml * 0.2, cy + sgn * (mr(0.78) + span)),
                     (xt + 0.6, cy + sgn * 0.4), (xt - ml * 0.1, cy)], fin[2])
            ln(cv, a + ml * 0.04, cy + sgn * (mr(0.62) + 0.4), a + ml * 0.2, cy + sgn * (mr(0.78) + span - 0.4), fin[3])
    elif fk == "round":                          # armhook: small rounded fins at the tip
        for sgn in (-1, 1):
            span = rad * 1.0 * (0.8 + 0.3 * wave * sgn)
            cv.poly([(xt - ml * 0.34, cy + sgn * mr(0.66) * 0.8), (xt - ml * 0.24, cy + sgn * (mr(0.76) + span)),
                     (xt - ml * 0.08, cy + sgn * (mr(0.9) + span * 0.8)), (xt + 0.5, cy + sgn * 0.3)], fin[2])
            ln(cv, xt - ml * 0.24, cy + sgn * (mr(0.76) + span - 0.4), xt - ml * 0.08, cy + sgn * (mr(0.9) + span * 0.8 - 0.4), fin[3])
    else:                                        # bobtail: rounded ear fins on the sides
        for sgn in (-1, 1):
            span = rad * 0.7 * (0.8 + 0.3 * wave * sgn)
            cv.ellipse(xc + ml * 0.55, cy + sgn * (mr(0.55) * 0.75 + span * 0.5), ml * 0.2, span * 0.62, fin[3])
            cv.set(int(round(xc + ml * 0.5)), int(round(cy + sgn * (mr(0.5) * 0.8 + span * 0.8))), fin[3])


    # --- chromatophores: colour cells that flicker (a different set lights each frame)
    rnd = random.Random(S["seed"] * 31 + f * 7)
    for _ in range(int(S.get("chroma", 10) * k * k)):
        t = rnd.uniform(0.05, 0.9)
        x = xc + t * ml
        r = mr(t)
        y = cy + rnd.uniform(-r * 0.85, r * 0.6)
        if cv.get(int(round(x)), int(round(y)))[3]:
            cv.set(int(round(x)), int(round(y)), S["chroma_col"][rnd.randrange(len(S["chroma_col"]))])
    hd.soft_light(cv)
    cv = finish(cv, light=False)

    # --- eye: big, pale-ringed, with a catchlight (bigger on babies)
    er = S["eye"] * k * (1.35 if k < 0.8 else 1.0)
    ex, ey = int(round(xh + (xc - xh) * 0.55)), int(round(cy - 0.4))
    if er >= 1.6:
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                cv.set(ex + dx, ey + dy, S["eye_ring"])
        cv.set(ex, ey, EYE_D); cv.set(ex + 1, ey, EYE_D); cv.set(ex, ey + 1, EYE_D); cv.set(ex + 1, ey + 1, EYE_D)
        cv.set(ex, ey, (236, 240, 244))
    else:
        cv.set(ex - 1, ey, S["eye_ring"]); cv.set(ex, ey, EYE_D); cv.set(ex, ey - 1, (236, 240, 244))
    return cv


FLYING = dict(W=42, H=18, collar=17, mlen=20, mrad=3.6, head=4, hrad=2.6, alen=14, arms=5, abase=1.3, tentacles=1.3,
              fins="diamond", eye=2.0, seed=1, chroma=16,
              mantle=R("fly_m", "#a8483c", 2, 3), belly=R("fly_b", "#d89070"), fin=R("fly_f", "#b8584a", 2, 2),
              arm=R("fly_a", "#b25a4c"), chroma_col=[(110, 30, 34), (150, 50, 40), (200, 110, 70)], eye_ring=(200, 170, 140))
ARMHOOK = dict(W=38, H=18, collar=17, mlen=16, mrad=3.6, head=4, hrad=2.8, alen=14, arms=6, abase=1.6, athick=1.2,
               fins="round", eye=2.0, seed=2, chroma=9, hooks=(70, 40, 46),
               mantle=R("ah_m", "#e8b0a0", 2, 2), belly=R("ah_b", "#f4d8cc"), fin=R("ah_f", "#f0c4b4", 2, 2),
               arm=R("ah_a", "#e4a898"), chroma_col=[(200, 110, 100), (220, 140, 110)], eye_ring=(150, 180, 200))
BOBTAIL = dict(W=20, H=15, collar=8, mlen=9, mrad=4.2, head=2.8, hrad=2.8, alen=5.5, arms=5, abase=1.0, athick=1.0,
               fins="ear", mshape="bob", eye=1.8, seed=3, chroma=10,
               mantle=R("bt_m", "#d89058", 2, 2), belly=R("bt_b", "#f0c898"), fin=R("bt_f", "#e8a868", 2, 2),
               arm=R("bt_a", "#d89058"), chroma_col=[(140, 70, 40), (110, 50, 70), (180, 100, 50)], eye_ring=(120, 200, 190))


# ------------------------------------------------------------------ toothfish
def toothfish(f):
    """Toothfish: a heavy, bass-sized grey-brown predator, mottled darker, with a big head, a wide jaw
    of sharp teeth, a large pale eye, two dorsal fins and a broad tail. 6 frames, jaw working."""
    b = R("tf_back", "#5e5a54", 3, 2)
    fl = R("tf_flank", "#7e786e", 2, 2)
    be = R("tf_belly", "#bab2a2", 2, 2)
    fin = R("tf_fin", "#4e4a44", 2, 2)
    cv = Canvas(42, 20)
    cy = 10
    ph = f / SWIM * math.tau
    tail = math.cos(ph)
    gape = 0.6 + 0.6 * (0.5 + 0.5 * math.sin(ph * 2))
    x0, x1 = 7, 36

    def up(t):
        return 1.5 + 5.2 * math.sin(min(1.0, t * 1.08) * math.pi * 0.72) ** 0.85

    def dn(t):
        return 1.3 + 4.6 * math.sin(min(1.0, t * 1.08) * math.pi * 0.74) ** 0.85

    tl = 4.0 + 2.6 * abs(tail)
    cv.poly([(x0 + 1, cy - 1.4), (x0 - tl, cy - 5), (x0 - tl * 0.7, cy), (x0 - tl, cy + 5), (x0 + 1, cy + 1.4)], fin[2])
    cv.poly([(16, cy - 5), (19, cy - 8.5), (23, cy - 6)], fin[1])                     # first dorsal
    cv.poly([(24, cy - 5.6), (26, cy - 8), (33, cy - 6.6), (34, cy - 5)], fin[2])     # second dorsal (long)
    cv.poly([(13, cy + 4), (15, cy + 7), (24, cy + 6), (25, cy + 4.6)], fin[2])       # long anal
    for x in range(x0, x1 + 1):
        t = (x - x0) / (x1 - x0)
        u, d = up(t), dn(t)
        for y in range(int(math.floor(cy - u)), int(math.ceil(cy + d)) + 1):
            if y + 0.5 < cy - u or y - 0.5 > cy + d:
                continue
            q = (y - (cy - u)) / max(0.8, u + d)
            c = b[3] if q < 0.08 else b[2] if q < 0.4 else fl[2] if q < 0.62 else be[2] if q < 0.9 else be[1]
            cv.set(x, y, c)
    rnd = random.Random(9)
    for _ in range(26):                                                               # dark mottling
        x, y = rnd.randint(10, 32), rnd.randint(cy - 5, cy + 2)
        if cv.get(x, y)[3]:
            cv.set(x, y, b[1])
    # head: big, with a wide mouth
    cv.poly([(33, cy - 4.8), (40.4, cy - 1.2), (40.4, cy + 0.2), (33, cy + 1)], b[2])
    cv.poly([(33, cy + 1.6), (40, cy + 1.2 + gape), (39.4, cy + 3 + gape), (33, cy + 4.4)], fl[2])
    cv.poly([(34, cy + 1), (40.2, cy + 0.2), (40, cy + 1.2 + gape), (34, cy + 1.8)], (60, 24, 28))
    ln(cv, 31, cy - 3.6, 31, cy + 3.6, b[1])                                          # gill cover
    pf = 1.6 * math.sin(ph + 1)
    cv.poly([(30, cy + 1), (25, cy + 2 + pf), (25.6, cy + 4.4 + pf), (30.6, cy + 3)], fin[3])   # pectoral
    bend(cv, ph, 1.5, 26, k=0.24)
    hd.soft_light(cv)
    cv = finish(cv, light=False)
    for x in (35, 37, 39):                                                            # sharp teeth
        cv.set(x, cy + 1, TOOTH)
    for x in (36, 38):
        cv.set(x, int(round(cy + 1 + gape)), TOOTH)
    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        cv.set(36 + dx, cy - 2 + dy, (210, 204, 180))
    cv.set(36, cy - 2, EYE_D); cv.set(37, cy - 3, (240, 240, 232))
    return cv


def bobtail(f):
    """Bobtail squid: the swim cycle, plus frame FRAMES = buried in the sand, only its big eyes and the
    top of its speckled mantle showing."""
    if f < FRAMES:
        return squid(f, BOBTAIL)
    ref = squid(0, BOBTAIL)
    cv = Canvas(ref.w, ref.h)
    sand = ramp("bob_sand", "#b4a68a", dark=2, light=1)
    mx = ref.w / 2
    base = ref.h - 1
    cv.ellipse(mx, base, 6.5, 2.6, sand[2])                              # the sand mound
    cv.ellipse(mx, base - 2.2, 3.6, 1.8, (204, 128, 70))                 # the speckled mantle dome
    cv = shade.outline(cv, darken=2)
    ey = int(base - 4)
    for ex in (int(mx) - 3, int(mx) + 2):                                # two big eyes on top, peeking
        cv.set(ex, ey, (246, 240, 226)); cv.set(ex + 1, ey, (246, 240, 226))
        cv.set(ex, ey + 1, (246, 240, 226)); cv.set(ex + 1, ey + 1, (20, 18, 24))
        cv.set(ex, ey - 1, (90, 50, 30)); cv.set(ex + 1, ey - 1, (90, 50, 30))
    cv.set(int(mx) - 1, int(base - 2), (120, 70, 40)); cv.set(int(mx) + 1, int(base - 3), (120, 70, 40))
    cv.set(int(mx) - 5, int(base), sand[3]); cv.set(int(mx) + 4, int(base - 1), sand[3])
    return cv


SQ = dict(biome="arctic", swim_frames=FRAMES, fps=7, tilt=0.6, drops=[])
SPECIES = {
    "flying_squid": ((lambda f: squid(f, FLYING)), FRAMES, dict(SQ, ai="", disposition="hostile", hp=40, damage=12,
                     speed=60, aggro_range=44, attack_range=10, attack_cooldown=0.9, fps=9, body=[10, 3], when="night",
                     brood=[["flying_squid", 2, 4]], brood_chance=0.8, baby="flying_squid_baby", baby_chance=0.4,
                     baby_n=[1, 2],
                     desc="Flying squid: a sleek red-brown squid with big diamond fins and long clubbed tentacles. "
                          "Quick and jumpy, it jets about in bursts and bites if you come close.")),
    "flying_squid_baby": ((lambda f: squid(f, FLYING, 0.6)), FRAMES, dict(SQ, ai="", disposition="hostile", hp=14,
                          damage=5, speed=60, aggro_range=36, attack_range=7, attack_cooldown=0.9, fps=10, body=[6, 2],
                          young=True, desc="Baby flying squid: a little red-brown squid, all eyes, darting in quick bursts. "
                                           "It nips if you come close.")),
    "armhook_squid": ((lambda f: squid(f, ARMHOOK)), FRAMES, dict(SQ, ai="", disposition="friendly", hp=36, speed=22,
                      fps=5, body=[9, 3], brood=[["armhook_squid", 1, 2]], brood_chance=0.6,
                      baby="armhook_squid_baby", baby_chance=0.35, baby_n=[1, 2],
                      desc="Armhook squid: a pale, see-through peach-pink squid with little round fins and long arms "
                           "lined with dark hooks. Slow and peaceful.")),
    "armhook_squid_baby": ((lambda f: squid(f, ARMHOOK, 0.6)), FRAMES, dict(SQ, ai="", disposition="friendly", hp=12,
                           speed=22, fps=6, body=[5, 2], young=True,
                           desc="Baby armhook squid: a tiny see-through pink squid drifting in slow pulses.")),
    "bobtail_squid": (bobtail, FRAMES + 1, dict(SQ, ai="ambush", disposition="hostile", hp=16, damage=6,
                      speed=30, aggro_range=32, attack_range=7, attack_cooldown=0.9, fps=8, body=[5, 3], when="night",
                      buried_rest=True, buried_frame=FRAMES, contact_damage=6, lunge=30, lunge_speed=110,
                      lunge_damage=6, lunge_cd=2.0, baby="bobtail_squid_baby", baby_chance=0.3, baby_n=[1, 2],
                      desc="Bobtail squid: the smallest squid, a round little bob with ear-like fins, huge eyes and "
                           "sandy-orange speckles. By night it lies buried in the Arctic seabed with only its eyes "
                           "showing, and pops out to nip anything that comes close.")),
    "bobtail_squid_baby": ((lambda f: squid(f, BOBTAIL, 0.62)), FRAMES, dict(SQ, ai="", disposition="hostile", hp=6,
                           damage=3, speed=30, aggro_range=24, attack_range=5, attack_cooldown=0.9, fps=9, body=[3, 2],
                           young=True, desc="Baby bobtail squid: a tiny orange bob, barely bigger than its eyes.")),
    "toothfish": (toothfish, SWIM, dict(biome="arctic", ai="", disposition="hostile", hp=120, damage=28, speed=50,
                  aggro_range=110, attack_range=14, attack_cooldown=1.0, swim_frames=SWIM, fps=6, body=[15, 5],
                  tilt=0.3, drops=[],
                  desc="Toothfish: a heavy, bass-sized grey-brown predator of the icy water, with a wide jaw of "
                       "sharp teeth. It hunts squid and fish in the deep water and the caves, and it hunts you down "
                       "and bites hard (28).")),
}


def build():
    out, entries = {}, []
    for name, (fn, n, extra) in SPECIES.items():
        cv = sheet([fn(i) for i in range(n)])
        out[name] = cv
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=n,
                            behaviour=extra["ai"] or "wander", **extra))
    write_manifest("assets/creatures/arctic_life.json", tag(entries))
    items = list(out.values())
    fr = Canvas(max(c.w for c in items) + 4, sum(c.h + 3 for c in items) + 2)
    y = 2
    for c in items:
        fr.paste(c, 2, y)
        y += c.h + 3
    out["arctic_life_frames"] = fr
    out["arctic_life_lineup"] = fr
    return out
