"""Triggerfish (+ the dwarf lionfish): they replace the spikefin and the midnight snapper.

Day (Reef surface + Reef caves):
  pinktail_triggerfish    dark body, white dorsal / anal fins, bright pink tail
  sargassum_triggerfish   pale blue-grey, dark lines on the cheek, red-edged tail
  dwarf_lionfish          small, light orange with lots of white bands, banded fan pectorals,
                          spiky (contact damage); drops no poison quills
Night (every surface, in place of the midnight snapper):
  black_triggerfish       all black-navy, pale blue lines along the fin bases
  rough_triggerfish       dark grey-brown, white spots over the back
  orangelined_triggerfish dark green-black with thin wavy orange lines, an orange tail

Triggerfish shape: a deep diamond body, a long sloping face with the eye set high and far back, a
small beaked mouth, the first dorsal spine (the "trigger") raised, and long soft dorsal and anal
fins that ripple in waves - triggerfish swim with those, the tail mostly steers (balistiform).
4 frames. Faces right. Stats in assets/creatures/triggerfish.json. No drops of their own.
"""
import math

from pixelkit import Canvas, ramp, hd
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag
from art.creatures.fauna import sheet, finish

HD_GRAIN = 0.035
EXPORT = {}
REVIEW = ["triggerfish_lineup"]
FRAMES = 4
EYE_D = (14, 12, 18)
TOOTH = (240, 236, 222)


def ln(cv, x0, y0, x1, y1, c):
    cv.line(int(round(x0)), int(round(y0)), int(round(x1)), int(round(y1)), c)


def R(name, hexc, d=2, l=2):
    return ramp(name, hexc, dark=d, light=l)


# body outline (fractions of the length, tail stock -> snout): upper and lower half-heights
def _up(t):
    if t < 0.55:
        return 1.6 + 6.6 * math.sin(t / 0.55 * math.pi / 2) ** 1.2
    return 8.2 - 7.0 * ((t - 0.55) / 0.45) ** 1.15            # long straight-ish sloping face


def _dn(t):
    if t < 0.5:
        return 1.5 + 6.0 * math.sin(t / 0.5 * math.pi / 2) ** 1.2
    return 7.5 - 5.6 * ((t - 0.5) / 0.5) ** 1.4


def trigger(f, S):
    W, H = 30, 24
    cv = Canvas(W, H)
    cy = 12
    x0, x1 = 6, 27
    L = x1 - x0
    ph = f / FRAMES * math.tau
    X = lambda t: x0 + t * L
    b, bl, fin, tl = S["body"], S["belly"], S["fin"], S["tail"]

    # --- tail: a lyre / crescent with long lobes, a small flick
    flick = 0.8 * math.sin(ph)
    lob = S.get("lobes", 1.0)
    cv.poly([(x0 + 1, cy - 1.6), (x0 - 3.5, cy - 4.5 - lob + flick), (x0 - 5.5, cy - 6 - lob * 1.5 + flick),
             (x0 - 3.2, cy + flick * 0.5), (x0 - 5.5, cy + 6 + lob * 1.5 + flick), (x0 - 3.5, cy + 4.5 + lob + flick),
             (x0 + 1, cy + 1.6)], tl[2])
    if S.get("tail_edge"):
        for p0, p1 in (((x0 - 3.5, cy - 4.5 - lob + flick), (x0 - 5.5, cy - 6 - lob * 1.5 + flick)),
                       ((x0 - 3.5, cy + 4.5 + lob + flick), (x0 - 5.5, cy + 6 + lob * 1.5 + flick))):
            ln(cv, *p0, *p1, S["tail_edge"])
        ln(cv, x0 - 5, cy - 5 - lob + flick, x0 - 3, cy + flick * 0.5, S["tail_edge"])
        ln(cv, x0 - 5, cy + 5 + lob + flick, x0 - 3, cy + flick * 0.5, S["tail_edge"])

    # --- soft dorsal + anal fins: long, mirrored, rippling in a travelling wave
    for (ta, tb, sgn, prof) in ((0.12, 0.5, -1, _up), (0.12, 0.47, 1, _dn)):
        for x in range(int(X(ta)), int(X(tb)) + 1):
            t = (x - x0) / L
            u = min(1.0, max(0.0, (t - ta) / (tb - ta)))
            h = S["fin_h"] * max(0.0, math.sin(u * math.pi)) ** 0.6 * (0.8 + 0.35 * math.sin(ph * 1 - u * 7))
            base = cy + sgn * (prof(t) - 0.6)
            for d in range(int(round(h)) + 1):
                c = fin[3] if d == int(round(h)) else fin[2]
                if S.get("fin_edge") and d == int(round(h)):
                    c = S["fin_edge"]
                cv.set(x, int(round(base + sgn * d)), c)
    # the trigger: first dorsal spine, raised
    st = 0.62
    sx, sy = X(st), cy - _up(st)
    ln(cv, sx, sy + 1, sx - 2.2, sy - S.get("spine", 4.5), fin[1])
    ln(cv, sx + 1, sy + 1, sx - 0.6, sy - S.get("spine", 4.5) * 0.55, fin[1])

    # --- body
    for x in range(x0, x1 + 1):
        t = (x - x0) / L
        u, d = _up(t), _dn(t)
        for y in range(int(math.floor(cy - u)), int(math.ceil(cy + d)) + 1):
            if y + 0.5 < cy - u or y - 0.5 > cy + d:
                continue
            q = (y - (cy - u)) / max(0.8, u + d)
            cv.set(x, y, S["pattern"](S, t, q, x, y))
    # rough scale plates: a faint diamond grid
    if S.get("grid", True):
        for x in range(x0 + 3, x1 - 3):
            for y in range(cy - 7, cy + 8):
                if (x + y) % 4 == 0 and (x - y) % 4 == 0 and cv.get(x, y)[3]:
                    cv.set(x, y, S["grid_col"])

    # --- face: pectoral, gill slit, mouth
    pf = 0.8 * math.sin(ph + 1.3)
    px = X(0.66)
    cv.poly([(px, cy + 0.5), (px - 2.6, cy - 0.6 + pf), (px - 2.8, cy + 1.8 + pf), (px, cy + 2)], S.get("pect", fin[3]))
    ln(cv, X(0.7), cy - 1, X(0.7), cy + 2, b[1])                       # gill slit
    mx = X(1.0)
    cv.poly([(mx - 2, cy - 0.6), (mx + 1, cy + 0.2), (mx + 1, cy + 1.6), (mx - 2, cy + 1.8)], b[2])   # snout tip
    cv.set(int(mx), int(cy + 1), S.get("lip", b[0]))
    for fn in S.get("marks", ()):
        fn(cv, S, X, cy)
    hd.soft_light(cv)
    cv = finish(cv, light=False)
    cv.set(int(round(mx)), int(cy), TOOTH)                             # beak teeth
    ex, ey = int(round(X(0.73))), int(round(cy - 4.6))
    ring = S.get("eye_ring", (200, 180, 120))
    for dx, dy in ((-1, 0), (2, 0), (0, -1), (1, -1), (0, 1), (1, 1)):
        cv.set(ex + dx, ey + dy, ring)
    cv.set(ex, ey, EYE_D); cv.set(ex + 1, ey, EYE_D); cv.set(ex + 1, ey - 1, (240, 236, 220))
    for fn in S.get("after", ()):
        fn(cv, S, X, cy)
    return cv


# ------------------------------------------------------------------ patterns
def plain(S, t, q, x, y):
    b, bl = S["body"], S["belly"]
    if q < 0.08:
        return b[3]
    if q < 0.58 + 0.04 * math.sin(x * 0.7):
        return b[2]
    return bl[2] if q < 0.92 else bl[1]


def cheek_lines(cv, S, X, cy):
    """Sargassum: three dark grooves along the cheek."""
    for k in range(3):
        y = cy - 1 + k * 1.6
        ln(cv, X(0.78), y, X(0.95), y + 0.8, S["mark"])


def fin_base_lines(cv, S, X, cy):
    """Black triggerfish: bright pale-blue lines along the bases of the soft fins."""
    for x in range(int(X(0.12)), int(X(0.5)) + 1):
        t = (x - X(0) ) / (X(1) - X(0))
        cv.set(x, int(round(cy - _up(t) + 0.4)), S["mark"])
        if t < 0.47:
            cv.set(x, int(round(cy + _dn(t) - 0.4)), S["mark"])


def white_spots(cv, S, X, cy):
    """Rough triggerfish: white spots over the back and upper flank."""
    for x, y in ((10, -4), (13, -6), (16, -5), (19, -3), (12, -2), (15, -1), (18, -6), (21, -4), (9, -1), (17, 1)):
        if cv.get(x, cy + y)[3]:
            cv.set(x, cy + y, S["mark"])


def orange_lines(cv, S, X, cy):
    """Orangelined triggerfish: thin wavy orange lines running diagonally over the body and face."""
    for k in range(4):
        for x in range(int(X(0.1)), int(X(0.96))):
            y = cy - 6 + k * 3.6 + 0.3 * (x - X(0.5)) + 0.8 * math.sin(x * 0.45 + k)
            yy = int(round(y))
            if cv.get(x, yy)[3] and cv.get(x, yy) != (0, 0, 0, 0):
                cv.set(x, yy, S["mark"])


# ------------------------------------------------------------------ species
PINKTAIL = dict(body=R("pt_body", "#2e2a30", 2, 2), belly=R("pt_belly", "#3a343c"), fin=R("pt_fin", "#e8e8e4"),
                tail=R("pt_tail", "#f088b8"), fin_edge=(40, 36, 42), fin_h=4.2, pattern=plain, grid_col=(54, 48, 56),
                lip=(150, 120, 120), pect=(78, 70, 80), eye_ring=(176, 164, 150))
SARGASSUM = dict(body=R("sg_body", "#8a98a8"), belly=R("sg_belly", "#c4ccd4"), fin=R("sg_fin", "#7a8898"),
                 tail=R("sg_tail", "#8a98a8"), tail_edge=(214, 60, 52), fin_edge=(46, 54, 70), fin_h=4.0,
                 pattern=plain, grid_col=(112, 124, 138), mark=(40, 50, 74), marks=[cheek_lines], eye_ring=(220, 200, 120))
BLACK = dict(body=R("bk_body", "#1a1e2c", 2, 2), belly=R("bk_belly", "#222838"), fin=R("bk_fin", "#1e2434"),
             tail=R("bk_tail", "#1a1e2c"), fin_h=4.4, lobes=1.8, pattern=plain, grid_col=(36, 42, 58),
             mark=(150, 200, 240), marks=[fin_base_lines], eye_ring=(120, 160, 210))
ROUGH = dict(body=R("rg_body", "#4a4440", 2, 2), belly=R("rg_belly", "#6a625a"), fin=R("rg_fin", "#3e3834"),
             tail=R("rg_tail", "#4a4440"), fin_h=4.0, pattern=plain, grid_col=(70, 64, 58),
             mark=(236, 234, 226), after=[white_spots], eye_ring=(150, 140, 120))
ORANGELINED = dict(body=R("ol_body", "#1e3028", 2, 2), belly=R("ol_belly", "#2a3c32"), fin=R("ol_fin", "#e07a24"),
                   tail=R("ol_tail", "#f08a20"), fin_h=3.8, pattern=plain, grid=False, grid_col=(0, 0, 0),
                   mark=(236, 132, 40), marks=[orange_lines], eye_ring=(236, 132, 40))


# ------------------------------------------------------------------ dwarf lionfish
def dwarf_lionfish(f):
    """Dwarf lionfish: small, light orange with many white bands, broad banded fan pectorals (not the
    big lionfish's feathery plumes), tall spines along the back, little 'brow' tentacles. 4 frames."""
    o = R("dl_orange", "#f09a5a")
    w = R("dl_white", "#f6ece2", 1, 1)
    fr = R("dl_fin", "#f4b07a")
    cv = Canvas(28, 22)
    cx, cy = 14, 11
    ph = f / FRAMES * math.tau
    fan = 0.8 + 0.2 * math.sin(ph)
    # broad fan pectorals: banded webbing spreading back and down from behind the head
    for i in range(7):
        a = math.radians(118 + i * 13 * fan)
        Lr = 7.5 + (1 if i % 2 else 0)
        for k in range(2, int(Lr) + 1):
            x, y = cx + 1 + math.cos(a) * k, cy + 2 + math.sin(a) * k * 0.8
            band = (k // 2) % 2
            cv.set(int(round(x)), int(round(y)), fr[2] if band else w[0])
    # tall spines along the back: white rays banded orange, swaying with a lag
    for i in range(7):
        bx = cx - 5 + i * 1.8
        sway = 1.0 * math.sin(ph - i * 0.7)
        Ls = 7.0 - abs(i - 2) * 0.7
        for k in range(int(Ls) + 1):
            u = k / max(1, Ls)
            x = bx + (sway - 1.4) * u
            y = cy - 3 - k
            cv.set(int(round(x)), int(round(y)), w[1] if (k // 2) % 2 == 0 else o[1])
    # body: light orange with thin white bands
    cv.ellipse(cx, cy, 7, 3.4, o[2])
    cv.ellipse(cx + 0.5, cy + 1.6, 5.5, 1.4, o[3])
    for k, x in enumerate(range(cx - 5, cx + 7, 3)):
        for y in range(cy - 4, cy + 5):
            if cv.get(x, y)[3]:
                cv.set(x, y, w[1])
    cv.poly([(cx + 6, cy - 2), (cx + 10.5, cy + 0.4), (cx + 6, cy + 2.8)], o[2])                 # head
    ln(cv, cx + 8, cy - 1.5, cx + 7, cy + 2, w[1])                                              # white face bar
    cv.set(cx + 9, cy - 2, w[1]); cv.set(cx + 10, cy - 3, w[1])                                  # brow tentacles
    tt = 1.4 * math.cos(ph)
    cv.poly([(cx - 7, cy), (cx - 12, cy - 3.4 + tt * 0.4), (cx - 11, cy + tt * 0.3), (cx - 12, cy + 3.4 + tt * 0.4)], fr[1])
    for x in range(cx - 11, cx - 7):                                                              # tail spots
        if (x % 2) == 0:
            for y in range(cy - 3, cy + 4, 2):
                if cv.get(x, y)[3]:
                    cv.set(x, y, w[1])
    for i in range(3):                                                                            # anal spines
        ln(cv, cx - 2 + i * 1.6, cy + 3, cx - 3.6 + i * 1.6, cy + 6, w[1])
    hd.soft_light(cv)
    cv = finish(cv, light=False)
    cv.set(cx + 8, cy - 1, EYE_D); cv.set(cx + 8, cy - 2, (250, 240, 220))
    return cv


T = dict(ai="", disposition="hostile", swim_frames=FRAMES, fps=6, tilt=0.3, drops=[])
DAY = dict(T, biome="reef", when="day", hp=26, damage=10, speed=46, aggro_range=80, attack_range=10, attack_cooldown=1.1,
           body=[9, 7])
NIGHT = dict(T, biome="night", when="night", hp=30, damage=12, speed=56, aggro_range=120, attack_range=10,
             attack_cooldown=0.7, relentless=True, body=[9, 7])
SPECIES = {
    "pinktail_triggerfish": ((lambda f: trigger(f, PINKTAIL)), dict(DAY,
        desc="Pinktail triggerfish: a dark triggerfish with white fins and a bright pink tail. Hot-tempered: it "
             "charges anything that comes near, on the reef and in its caves, by day.")),
    "sargassum_triggerfish": ((lambda f: trigger(f, SARGASSUM)), dict(DAY,
        desc="Sargassum triggerfish: pale blue-grey with dark lines on its cheek and a red-edged tail. It chases "
             "and bites, on the reef and in its caves, by day.")),
    "dwarf_lionfish": (dwarf_lionfish, dict(DAY, hp=20, damage=8, speed=38, contact_damage=8, body=[6, 4],
        desc="Dwarf lionfish: a small, light-orange lionfish banded with white, with broad fan fins and a "
             "crest of spines. It chases you, and its spines hurt to touch.")),
    "black_triggerfish": ((lambda f: trigger(f, BLACK)), dict(NIGHT,
        desc="Black triggerfish: all black-navy, with glowing-pale blue lines along its fins. Out at night on "
             "every surface; very aggressive, it chases you down and keeps on biting.")),
    "rough_triggerfish": ((lambda f: trigger(f, ROUGH)), dict(NIGHT,
        desc="Rough triggerfish: dark grey-brown with white spots over its back. Out at night on every surface; "
             "it chases you down and keeps on biting.")),
    "orangelined_triggerfish": ((lambda f: trigger(f, ORANGELINED)), dict(NIGHT,
        desc="Orangelined triggerfish: dark green-black covered in thin wavy orange lines, with an orange tail. "
             "Out at night on every surface; it chases you down and keeps on biting.")),
}


def build():
    out, entries = {}, []
    for name, (fn, extra) in SPECIES.items():
        cv = sheet([fn(i) for i in range(FRAMES)])
        out[name] = cv
        EXPORT[name] = f"game/assets/creatures/{name}.png"
        entries.append(dict(name=name, category="creature", file=f"assets/creatures/{name}.png", frames=FRAMES,
                            behaviour="chase", **extra))
    write_manifest("assets/creatures/triggerfish.json", tag(entries))
    items = list(out.values())
    lin = Canvas(sum(c.w // FRAMES + 3 for c in items) + 4, max(c.h for c in items) + 4)
    x = 2
    for c in items:
        w = c.w // FRAMES
        f0 = Canvas(w, c.h)
        f0.px = c.px[:, :w * c.k].copy()
        lin.paste(f0, x, lin.h - 2 - c.h)
        x += w + 3
    out["triggerfish_lineup"] = lin
    return out
