"""Dolphins & belugas (the dolphin redo). Sheets face right, frames side by side.
Stats + AI in assets/creatures/dolphins.json.

  bottlenose_dolphin  sturdy grey-blue, short thick beak, tall hooked dorsal      reef + kelp pods
  spinner_dolphin     slim, long thin beak, three-tone (dark cape / grey / pale)   reef + kelp pods
  beluga              white, no dorsal (a low ridge), round melon, bendy neck     Arctic, solo
  *_calf              smaller, big-headed young (beluga calves are grey)

Every species has two looks (def `skins`, picked per animal): bottlenose a = blue-grey,
b = brown-grey with pale rake scars; spinner a = classic, b = darker cape and a pink belly;
beluga a = snow white, b = creamy with old grey scars. Calves get two looks too.

All of them share `cetacean(f, S)`: a body from control points (tail stock -> beak tip),
banded colouring from a per-species pattern, then fins and flukes. Dolphins beat their
flukes up and down, so the stroke is a vertical wave (fauna.bend) behind a steady head;
the flukes foreshorten through the stroke and the flippers steer.
No drops: none were specified.
"""
import math

from pixelkit import Canvas, ramp
from pixelkit.catalog import write_manifest
from art.creatures.rarity import tag
from art.creatures.fauna import sheet, bend, finish

HD_GRAIN = 0.03
EXPORT = {}
REVIEW = ["dolphins_lineup", "dolphins_frames"]
FRAMES = 8
EYE_D = (22, 24, 34)
EYE_HI = (228, 236, 240)


def ln(cv, x0, y0, x1, y1, c):
    cv.line(int(round(x0)), int(round(y0)), int(round(x1)), int(round(y1)), c)


def R(name, hexc, d=2, l=2):
    return ramp(name, hexc, dark=d, light=l)


def _smooth(pts, t):
    """Cosine-interpolate (t, up, dn) control points."""
    if t <= pts[0][0]:
        return pts[0][1], pts[0][2]
    for a, b in zip(pts, pts[1:]):
        if t <= b[0]:
            u = (t - a[0]) / max(1e-6, b[0] - a[0])
            u = (1 - math.cos(u * math.pi)) / 2
            return a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u
    return pts[-1][1], pts[-1][2]


def cetacean(f, S, look="a", k=1.0):
    """One frame. k scales the whole animal (calves)."""
    W, H = int(round(S["W"] * k)) + 2, int(round(S["H"] * k)) + 2
    cv = Canvas(W, H)
    cols = S["looks"][look]
    cy = S["cy"] * k + 1
    x0, x1 = S["x0"] * k + 1, S["x1"] * k + 1
    L = x1 - x0
    ph = f / FRAMES * math.tau
    pts = [(t, u * k, d * k) for t, u, d in S["body"]]
    X = lambda t: x0 + t * L

    # --- flukes: a swept crescent that opens and closes through the up / down stroke
    # (the blades pitch, so they look widest at the ends of the stroke)
    fl = cols["fin"]
    spread = 0.5 + 0.5 * abs(math.cos(ph))
    tilt = -math.sin(ph) * 1.6 * k
    fx = x0 + 1.5
    fw = S["fluke"] * k
    up, dn = _smooth(pts, 0.0)
    hi, lo = (cy - fw * 0.8 * spread + tilt, cy + fw * 0.8 * spread + tilt)
    cv.poly([(fx + 1, cy - up), (fx - fw * 0.45, hi + fw * 0.2), (fx - fw * 1.05, hi - 0.3),
             (fx - fw * 0.7, (hi + cy) / 2 + 0.8), (fx - fw * 0.5, cy + tilt * 0.4),
             (fx - fw * 0.7, (lo + cy) / 2 - 0.8), (fx - fw * 1.05, lo + 0.3), (fx - fw * 0.45, lo - fw * 0.2),
             (fx + 1, cy + dn)], fl[2])
    ln(cv, fx - fw * 0.45, hi + fw * 0.2, fx - fw * 1.0, hi, fl[3])          # lit upper edge
    ln(cv, fx - fw * 0.4, cy + tilt * 0.4, fx + 1, cy, fl[1])               # notch shadow

    # --- far flipper (behind the body, darker): a short paddle
    fa = 1.6 * math.sin(ph + 1.0) * k
    px_, py_ = X(S["flip_t"]), cy + _smooth(pts, S["flip_t"])[1] * 0.5
    fln = S["flip"] * k
    cv.poly([(px_ + 1.5 * k, py_ - 1), (px_ - fln * 0.35 + 2.5 * k, py_ + fln * 0.65 + fa - k),
             (px_ - fln * 0.45 + 1.5 * k, py_ + fln * 0.55 + fa - k), (px_ - 1.5 * k, py_)], fl[1])

    # --- dorsal fin (behind the body outline, joins it)
    if S.get("dorsal"):
        da, db, dtx, dh = S["dorsal"]
        lag = -0.6 * math.sin(ph - 0.8) * k
        ya = cy - _smooth(pts, da)[0] + 0.8
        yb = cy - _smooth(pts, db)[0] + 0.8
        tip = (X(dtx) + lag, cy - _smooth(pts, (da + db) / 2)[0] - dh * k)
        hook = S.get("hook", 0.5)
        mid = (X(db) - (X(db) - tip[0]) * 0.35, (yb + tip[1]) / 2 - hook * k)  # convex leading edge
        back = (tip[0] + (X(da) - tip[0]) * 0.25 + hook * k, (ya + tip[1]) / 2 + 0.5 * k)  # concave trailing edge
        cv.poly([(X(da), ya), back, tip, mid, (X(db), yb)], cols["cape"][1])
        ln(cv, tip[0], tip[1] + 1, mid[0], mid[1], cols["cape"][2])         # lit leading edge

    # --- body, column by column
    pat = S["pattern"]
    for xi in range(int(x0), int(x1) + 1):
        t = (xi - x0) / L
        up, dn = _smooth(pts, t)
        if up + dn < 0.6:
            continue
        ytop, ybot = cy - up, cy + dn
        for yi in range(int(math.floor(ytop)), int(math.ceil(ybot)) + 1):
            if yi + 0.5 < ytop or yi - 0.5 > ybot:
                continue
            q = (yi - ytop) / max(0.8, ybot - ytop)
            cv.set(xi, yi, pat(cols, t, q, xi, yi, k, look))

    # --- species marks (scars, stripes, eye patch ...)
    for fn in S.get("marks", ()):
        fn(cv, cols, look, k, X, cy, pts)

    # --- near flipper (in front of the body): broad paddle, rounded tip, swept back
    tip = (px_ - fln * 0.55 + 1.5 * k, py_ + fln + fa)
    cv.poly([(px_ + 2.5 * k, py_ - 0.5), (px_ + 1.5 * k, py_ + fln * 0.45), (tip[0] + 1.2 * k, tip[1]),
             (tip[0] - 0.4, tip[1] - 0.6), (px_ - fln * 0.35, py_ + fln * 0.35 + fa * 0.5), (px_ - 1.2 * k, py_ + 0.8)],
            fl[2])
    ln(cv, px_ + 2 * k, py_ + 0.5, tip[0] + 0.8 * k, tip[1] - 0.6, fl[3])

    bend(cv, ph, S["amp"] * k, X(S["pivot"]), k=S["wave"] / k, power=1.7)
    cv = finish(cv)

    # --- face (after the outline so it stays crisp)
    mt0, mt1 = S["mouth"]
    yb0 = cy + S["mouth_y"] * k
    mx0, mx1 = X(mt0), X(mt1)
    lip = cols.get("lip", cols["belly"][0])
    n = max(2, int(mx1 - mx0))
    for i in range(n + 1):
        u = i / n
        x = mx0 + (mx1 - mx0) * u
        y = yb0 - S["smile"] * k * math.sin(u * math.pi * 0.9) * (1 - u) * 1.6
        cv.set(int(round(x)), int(round(y)), lip)
    ex, ey = X(S["eye_t"]), cy + S["eye_y"] * k
    if S.get("eye_patch"):
        cv.set(int(round(ex)) - 1, int(round(ey)), cols["cape"][0])
    cv.set(int(round(ex)), int(round(ey)), EYE_D)
    if k >= 0.9 or S.get("big_eye"):
        cv.set(int(round(ex)), int(round(ey)) - 1 if S.get("tall_eye") else int(round(ey)), EYE_D)
        cv.set(int(round(ex)) + 1, int(round(ey)), EYE_D)
        cv.set(int(round(ex)) + 1, int(round(ey)) - (1 if S.get("tall_eye") else 0), EYE_HI)
    bt = S["blow_t"]
    cv.set(int(round(X(bt))), int(round(cy - _smooth(pts, bt)[0] + 0.6)), cols["cape"][0])
    return cv


# ------------------------------------------------------------------ patterns
def _band(cols, q, cape_to, belly_from, x, y):
    w = 0.03 * math.sin(x * 0.5) + 0.02 * math.sin(x * 0.17 + 1.3)
    if q < 0.07:
        return cols["cape"][3]
    if q < cape_to + w:
        return cols["cape"][2]
    if q < belly_from + w:
        return cols["flank"][2]
    if q < belly_from + w + 0.06:
        return cols["flank"][3]
    if q > 0.93:
        return cols["belly"][1]
    return cols["belly"][2]


def bottlenose_pat(cols, t, q, x, y, k, look):
    # dark cape thickest under the dorsal, flank fades to a pale belly that sweeps up to the chin
    cape = 0.28 + 0.12 * math.exp(-((t - 0.55) / 0.15) ** 2) - 0.12 * max(0.0, t - 0.8) * 4
    belly = 0.70 - 0.18 * max(0.0, t - 0.72) * 3.5
    if t > 0.9:                                                   # beak: grey on top, pale under
        return cols["cape"][3] if q < 0.1 else cols["flank"][2] if q < 0.55 else cols["belly"][2]
    c = _band(cols, q, cape, belly, x, y)
    if look.startswith("calf") and 0.42 < t < 0.68 and 0.3 < q < 0.62 and int(round(x)) % 4 == 0:
        return cols["flank"][3]                                   # faint fetal fold bands
    return c


def spinner_pat(cols, t, q, x, y, k, look):
    # tripartite: dark cape that dips under the dorsal, grey flank band, pale belly
    cape = 0.32 + 0.16 * math.exp(-((t - 0.5) / 0.13) ** 2) - 0.1 * max(0.0, t - 0.78) * 4
    belly = 0.64 + 0.04 * math.sin(t * 9)
    if t > 0.84:                                                  # long beak: dark tip line on top
        return cols["cape"][1] if q < 0.35 else cols["belly"][2] if q > 0.6 else cols["flank"][2]
    return _band(cols, q, cape, belly, x, y)


def beluga_pat(cols, t, q, x, y, k, look):
    # nearly one colour: soft light on the back, a little shadow underneath
    if q < 0.08:
        return cols["cape"][3]
    if q < 0.35:
        return cols["cape"][2]
    if q < 0.78:
        return cols["flank"][2]
    if q > 0.93:
        return cols["belly"][0]
    return cols["belly"][1]


# ------------------------------------------------------------------ marks
def rake_scars(cv, cols, look, k, X, cy, pts):
    """Bottlenose b: pale parallel rake marks (tooth scrapes from rough play)."""
    if look != "b":
        return
    pale = cols["belly"][3]
    for t0, dy0, n in ((0.42, -2.5, 3), (0.62, -1.0, 2), (0.3, 0.5, 2)):
        for i in range(n):
            x = X(t0) + i * 1.6
            ln(cv, x, cy + dy0 - 1.2, x + 2.2, cy + dy0 + 1.0, pale)


def spinner_stripe(cv, cols, look, k, X, cy, pts):
    """Spinner: a dark stripe from the eye to the flipper, a dark lip line on the beak."""
    d = cols["cape"][1]
    ln(cv, X(0.80), cy + 0.2 * k, X(0.62), cy + 2.8 * k, d)


def beluga_scars(cv, cols, look, k, X, cy, pts):
    """Beluga b: old grey scratches on the back. All belugas: the dorsal ridge and neck crease."""
    ridge = cols["cape"][1]
    for t in (0.44, 0.47, 0.5, 0.53, 0.56, 0.59):              # low dorsal ridge: a soft darker line
        x = X(t)
        cv.set(int(round(x)), int(round(cy - _smooth(pts, t)[0] + 0.6)), cols["cape"][1] if t in (0.5, 0.53) else cols["flank"][2])
    crease = cols["flank"][1]
    for t, dy in ((0.775, -0.2), (0.77, 0.4), (0.765, 1.0)):              # soft neck fold
        cv.set(int(round(X(t))), int(round(cy + dy * 3 * k)), crease)
    if look == "b":
        s = cols["flank"][1]
        for t0, dy in ((0.36, -3.0), (0.52, -4.2), (0.66, -2.0)):
            ln(cv, X(t0), cy + dy * k, X(t0) + 3 * k, cy + dy * k + 1.2 * k, s)


# ------------------------------------------------------------------ species
BOTTLENOSE = dict(
    W=58, H=28, cy=13, x0=9, x1=55, fluke=8, flip=7, flip_t=0.7, amp=3.2, wave=0.12, pivot=0.66,
    body=[(0.0, 2.0, 1.6), (0.2, 2.8, 2.4), (0.45, 5.4, 4.8), (0.64, 6.2, 5.2), (0.78, 5.6, 4.4),
          (0.86, 4.6, 3.0), (0.89, 2.4, 2.0), (0.93, 1.8, 1.6), (1.0, 1.0, 0.8)],
    dorsal=(0.44, 0.62, 0.44, 8, ), hook=1.0,
    mouth=(0.84, 0.995), mouth_y=0.9, smile=0.8, eye_t=0.82, eye_y=-0.2, blow_t=0.78,
    pattern=bottlenose_pat, marks=[rake_scars],
    looks={
        "a": dict(cape=R("bn_cape", "#5b7390"), flank=R("bn_flank", "#8aa0b8"), belly=R("bn_belly", "#dde5ec"),
                  fin=R("bn_fin", "#566c88")),
        "b": dict(cape=R("bn_cape_b", "#5e6066"), flank=R("bn_flank_b", "#8e8d8e"), belly=R("bn_belly_b", "#e4ddd6"),
                  fin=R("bn_fin_b", "#57585e")),
        "calf_a": dict(cape=R("bnc_cape", "#7a90a8"), flank=R("bnc_flank", "#a7b8c8"), belly=R("bnc_belly", "#e8eef2"),
                       fin=R("bnc_fin", "#728aa2")),
        "calf_b": dict(cape=R("bnc_cape_b", "#7c7e86"), flank=R("bnc_flank_b", "#a9a8aa"), belly=R("bnc_belly_b", "#eee8e2"),
                       fin=R("bnc_fin_b", "#74767e")),
    })

SPINNER = dict(
    W=56, H=24, cy=11, x0=9, x1=54, fluke=7, flip=5.5, flip_t=0.66, amp=3.0, wave=0.13, pivot=0.62,
    body=[(0.0, 1.6, 1.3), (0.2, 2.2, 1.9), (0.45, 4.2, 3.8), (0.62, 4.6, 4.0), (0.76, 4.0, 3.2),
          (0.84, 2.6, 1.8), (0.88, 1.4, 1.2), (1.0, 0.7, 0.5)],
    dorsal=(0.44, 0.6, 0.53, 7), hook=0.0,            # tall, upright triangular fin
    mouth=(0.86, 0.99), mouth_y=0.5, smile=0.2, eye_t=0.8, eye_y=-0.1, blow_t=0.76, eye_patch=True,
    pattern=spinner_pat, marks=[spinner_stripe],
    looks={
        "a": dict(cape=R("sp_cape", "#3d4656"), flank=R("sp_flank", "#8b95a2"), belly=R("sp_belly", "#eceef0"),
                  fin=R("sp_fin", "#3a4252")),
        "b": dict(cape=R("sp_cape_b", "#2e3442"), flank=R("sp_flank_b", "#79808e"), belly=R("sp_belly_b", "#f2d8dc"),
                  fin=R("sp_fin_b", "#2c3240")),
        "calf_a": dict(cape=R("spc_cape", "#5c6676"), flank=R("spc_flank", "#a0a9b4"), belly=R("spc_belly", "#f0f2f4"),
                       fin=R("spc_fin", "#58626f")),
        "calf_b": dict(cape=R("spc_cape_b", "#4e5564"), flank=R("spc_flank_b", "#959ba6"), belly=R("spc_belly_b", "#f4e2e5"),
                       fin=R("spc_fin_b", "#4b5260")),
    })

BELUGA = dict(
    W=70, H=32, cy=15, x0=10, x1=66, fluke=9, flip=6.5, flip_t=0.72, amp=3.6, wave=0.11, pivot=0.68,
    body=[(0.0, 2.2, 1.8), (0.18, 2.8, 2.4), (0.42, 5.6, 5.4), (0.6, 7.0, 6.6), (0.72, 6.8, 6.4),
          (0.78, 6.2, 6.0), (0.86, 7.6, 5.4), (0.93, 6.8, 4.4), (0.975, 4.6, 3.0), (1.0, 2.0, 1.8)],
    dorsal=None,
    mouth=(0.9, 0.995), mouth_y=2.2, smile=1.0, eye_t=0.86, eye_y=0.3, blow_t=0.8, big_eye=True,
    pattern=beluga_pat, marks=[beluga_scars],
    looks={
        "a": dict(cape=R("bl_cape", "#e6eef2"), flank=R("bl_flank", "#d8e2e8"), belly=R("bl_belly", "#b8c6d0"),
                  fin=R("bl_fin", "#c8d4dc"), lip=(150, 164, 176)),
        "b": dict(cape=R("bl_cape_b", "#ece6d6"), flank=R("bl_flank_b", "#ddd6c4"), belly=R("bl_belly_b", "#bfb8a6"),
                  fin=R("bl_fin_b", "#cfc8b6"), lip=(156, 148, 132)),
        "calf_a": dict(cape=R("blc_cape", "#7d8b98"), flank=R("blc_flank", "#8e9ca8"), belly=R("blc_belly", "#a6b2bc"),
                       fin=R("blc_fin", "#73818e"), lip=(60, 68, 80)),
        "calf_b": dict(cape=R("blc_cape_b", "#9aa5ae"), flank=R("blc_flank_b", "#aab4bc"), belly=R("blc_belly_b", "#c0c8ce"),
                       fin=R("blc_fin_b", "#8e99a2"), lip=(72, 80, 90)),
    })

CALF_K = 0.6


def calf_spec(S):
    """Calves: a bigger head and rounder melon for their size, shorter beak."""
    C = dict(S)
    C["body"] = [(t, u * (1 + 0.18 * max(0.0, t - 0.6) / 0.4), d * (1 + 0.1 * max(0.0, t - 0.6) / 0.4))
                 for t, u, d in S["body"]]
    return C


def frames(S, look, k=1.0):
    return [cetacean(i, S, look, k) for i in range(FRAMES)]


D = dict(when="day", disposition="friendly", swim_frames=FRAMES, tilt=0.5, drops=[])
SPECIES = {
    # name: (spec, looks, scale, manifest fields)
    "bottlenose_dolphin": (BOTTLENOSE, ("a", "b"), 1.0, dict(D, biome="reef", ai="traverse", hp=70, speed=70, fps=7,
                           body=[17, 5],
                           desc="Bottlenose dolphin: big, sturdy and blue-grey with a short, thick beak and a tall "
                                "hooked fin. Pods sweep across the Beginner Reef and the Kelp Forest by day, often "
                                "with a calf. Some are browner and covered in pale rake scars from rough play.")),
    "bottlenose_dolphin_calf": (calf_spec(BOTTLENOSE), ("calf_a", "calf_b"), CALF_K, dict(D, biome="reef", ai="traverse",
                           hp=30, speed=70, fps=9, body=[10, 3], young=True,
                           desc="Bottlenose calf: small, pale and big-headed, keeping close beside its mother. "
                                "Faint stripes from its birth still show on its sides.")),
    "spinner_dolphin": (SPINNER, ("a", "b"), 1.0, dict(D, biome="reef", ai="traverse", hp=50, speed=80, fps=8,
                        body=[15, 4],
                        desc="Spinner dolphin: slim and quick, with a long thin beak, an upright fin and three "
                             "tones - a dark cape, a grey band and a pale belly. Pods race across the Beginner "
                             "Reef and the Kelp Forest by day.")),
    "spinner_dolphin_calf": (calf_spec(SPINNER), ("calf_a", "calf_b"), CALF_K, dict(D, biome="reef", ai="traverse",
                        hp=22, speed=80, fps=10, body=[9, 3], young=True,
                        desc="Spinner calf: a small, softer-toned spinner racing to keep up with its pod.")),
    "beluga": (BELUGA, ("a", "b"), 1.0, dict(D, biome="arctic", when="any", ai="cruise", hp=160, speed=22, fps=4.5,
               body=[22, 7], baby="beluga_calf", baby_chance=0.35,
               desc="Beluga: a big white whale of the Arctic with no dorsal fin, a round, squishy melon and a "
                    "neck it can turn. It wanders alone, now and then with a grey calf. Gentle.")),
    "beluga_calf": (calf_spec(BELUGA), ("calf_a", "calf_b"), CALF_K, dict(D, biome="arctic", when="any", ai="cruise",
                    hp=60, speed=24, fps=5.5, body=[13, 4], young=True,
                    desc="Beluga calf: born grey, it only turns white as it grows up. It stays by its mother.")),
}


def build():
    out, entries = {}, []
    for name, (S, looks, k, extra) in SPECIES.items():
        files = []
        for i, lk in enumerate(looks):
            cv = sheet(frames(S, lk, k))
            key = name if i == 0 else f"{name}_b"
            out[key] = cv
            EXPORT[key] = f"game/assets/creatures/{key}.png"
            files.append(f"assets/creatures/{key}.png")
        entries.append(dict(name=name, category="creature", file=files[0], frames=FRAMES, skins=files,
                            behaviour=extra["ai"], **extra))
    write_manifest("assets/creatures/dolphins.json", tag(entries))
    items = list(out.values())
    W = sum(c.w // FRAMES + 3 for c in items) + 4
    LH = max(c.h for c in items) + 2
    lin = Canvas(W, LH)
    x = 2
    for c in items:
        lin.paste(_first(c), x, LH - 1 - c.h)
        x += c.w // FRAMES + 3
    out["dolphins_lineup"] = lin
    fr = Canvas(max(c.w for c in items) + 4, sum(c.h + 3 for c in items) + 2)
    y = 2
    for c in items:
        fr.paste(c, 2, y)
        y += c.h + 3
    out["dolphins_frames"] = fr
    return out


def _first(c):
    w = c.w // FRAMES
    f = Canvas(w, c.h)
    f.px = c.px[:, :w * getattr(c, "k", 1)].copy()
    if getattr(c, "emit", None) is not None:
        f.emit = c.emit[:, :w * getattr(c, "k", 1)].copy()
    return f
