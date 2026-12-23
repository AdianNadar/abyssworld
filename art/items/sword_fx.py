"""Melee swing effects + the Ray Sweeper's big blade and rays (imported by midgame.py -> items.py).

  slash_s / slash_m / slash_l   a sword's swing: a crescent sweeping down through the swing, bright
                   leading edge, fading tail, sparks. SLASH_ROWS rows of lean (-0.6 .. 0.6 rad,
                   up .. down) x SLASH_FRAMES frames, facing right (flip for left). White/grey so
                   interact tints it with the sword's colour (additive). Radii SLASH_R.
  thrust_fx        a spear's jab: a speed streak trailing the tip and a star glint on it. SHOT_N
                   angles x THRUST_FRAMES frames (frame = angle * THRUST_FRAMES + f), the tip at
                   the centre. Tinted like the slashes.
  dash_fx          the diver's dash: speed lines streaming behind,
                   SHOT_N angles x DASH_FRAMES frames, DASH_S square, the diver at the centre.
                   White; player.gd's dash_fx.gd tints it pale aqua (additive).
  ray_sweeper_held the Ray Sweeper drawn big for the hand (26 x 26 on the diagonal): a long steel
                   blade with crackling cyan edges and a lightning core over manta-wing quillons.
  ray_bolt         the Ray Sweeper's ray: a glowing manta of light, SHOT_N angles x RAY_FLAPS wing
                   frames (frame = angle * RAY_FLAPS + flap).
  kelp_whip_link   the Kelp Lash's braided strand: WHIP_ANG angles x 2 rows (the braid's twist
                   alternates link to link), WHIP_LINK_S square, drawn along the whip by whip.gd.
  kelp_whip_tip    the lash's leafy cracker frond, WHIP_ANG angles, WHIP_TIP_S square, centred on
                   the frond's base (it points along +angle).
  rang_whirl       the Crabarang's spin: a whooshing ring of two crescents, RANG_FRAMES frames
                   turning a quarter circle (white, tinted + additive by crabarang.gd).
"""
import math

from pixelkit import Canvas, ramp, shade

SLASH_ROWS, SLASH_FRAMES = 5, 6
SLASH_R = {"s": 15, "m": 24, "l": 38}
SHOT_N = 16
THRUST_FRAMES = 4
THRUST_L = 30
RAY_FLAPS = 3
WHIP_ANG = 32
WHIP_LINK_S = 8
WHIP_TIP_S = 16
RANG_S = 24
RANG_FRAMES = 4

volt = ramp("sfx_volt", "#5ce0ff", dark=2, light=3)
steel = ramp("sfx_steel", "#8aa4c0", dark=2, light=2)
ray = ramp("sfx_ray", "#2a3a6a", dark=2, light=2)
kelpw = ramp("sfx_kelp", "#3e8a38", dark=2, light=2)
leafw = ramp("sfx_leaf", "#6cc048", dark=2, light=2)


def _sample(S, ang, shape):
    cv = Canvas(S, S)
    ca, sa = math.cos(ang), math.sin(ang)
    c = S / 2
    for y in range(S):
        for x in range(S):
            dx, dy = x + 0.5 - c, y + 0.5 - c
            lx, ly = dx * ca + dy * sa, -dx * sa + dy * ca
            r = shape(lx, ly)
            if r:
                cv.set(x, y, r)
    return cv


def _grey(v, a=255):
    v = max(0, min(255, int(v)))
    return (v, v, v, a)


def _slash(R, f):
    """Frame f of the crescent, radius R, facing +x (top = -1.15 rad .. bottom = +1.15)."""
    p = (f + 1) / SLASH_FRAMES
    a0, a1 = -1.2, 1.2
    lead = a0 + (a1 - a0) * min(1.0, p * 1.3)
    tail = max(a0, lead - 1.7)
    fade = 1.0 if f < SLASH_FRAMES - 2 else (0.65 if f == SLASH_FRAMES - 2 else 0.35)

    def shape(lx, ly):
        r = math.hypot(lx, ly)
        a = math.atan2(ly, lx)
        if a < tail or a > lead + 0.08 or lx < 0:
            # sparks thrown off the leading edge
            if abs(a - lead - 0.12) < 0.05 and abs(r - R - 2) < 1.0 and f < SLASH_FRAMES - 1:
                return _grey(255 * fade)
            return None
        u = (a - tail) / max(0.01, lead - tail)                   # 0 tail .. 1 leading edge
        th = 0.6 + (R * 0.16) * u ** 0.8
        if abs(r - R) > th:
            return None
        inner = (r - R) / th                                       # -1 inside .. 1 outer edge
        v = 120 + 120 * u
        if inner > 0.35:
            v += 40                                                # bright cutting edge
        if u > 0.88:
            v = 255
        return _grey(v * fade)
    return shape


def slash_sheet(R):
    S = 2 * (R + 7)
    sheet = Canvas(S * SLASH_FRAMES, S * SLASH_ROWS)
    for row in range(SLASH_ROWS):
        lean = -0.6 + 0.3 * row
        for f in range(SLASH_FRAMES):
            sheet.paste(_sample(S, lean, _slash(R, f)), f * S, row * S)
    return sheet


def _thrust(f):
    k = f / (THRUST_FRAMES - 1)
    fade = 1.0 - 0.6 * k

    def shape(lx, ly):
        r = math.hypot(lx, ly)
        # glint: a 4-point star on the tip
        st = 8.0 - 4.0 * k
        if (abs(ly) < 0.7 and abs(lx) < st) or (abs(lx) < 0.7 and abs(ly) < st * 0.7):
            return _grey(255 * fade)
        if r < 2.4 - k:
            return _grey(255 * fade)
        # a shock arc bursting off the tip
        if f >= 1 and lx > 0 and abs(r - (3 + 3 * f)) < 0.75 and abs(ly) < lx * 1.6:
            return _grey(200 * fade)
        # the speed streak behind the tip: a cone, brightest along its core
        L = THRUST_L * (1.0 - 0.35 * k)
        if -L <= lx < 0:
            t = 1 + lx / L                                          # 0 far end .. 1 at the tip
            w = 0.6 + 2.2 * t
            if abs(ly) <= w:
                core = 1.0 - abs(ly) / max(0.6, w)
                return _grey((60 + 120 * t + 75 * core) * fade)
        if -L * 0.8 <= lx < -4 and 3.4 < abs(ly) < 4.2:
            t = 1 + lx / (L * 0.8)
            return _grey((40 + 110 * t) * fade)                     # side streaks
        return None
    return shape


def thrust_sheet():
    S = 2 * THRUST_L + 10
    sheet = Canvas(S * SHOT_N * THRUST_FRAMES, S)
    for i in range(SHOT_N):
        ang = i / SHOT_N * math.tau
        for f in range(THRUST_FRAMES):
            sheet.paste(_sample(S, ang, _thrust(f)), (i * THRUST_FRAMES + f) * S, 0)
    return sheet


DASH_FRAMES = 4
DASH_S = 56
# speed lines behind the diver: (side offset, start behind centre, length, brightness)
DASH_LINES = [(-9.0, 12, 9, 0.45), (-5.0, 7, 17, 0.8), (-1.0, 14, 13, 0.7),
              (2.0, 6, 22, 1.0), (6.0, 11, 12, 0.7), (9.5, 8, 7, 0.4)]


def _dash(f):
    """Frame f of the dash rush, pointing +x, the diver at the centre (kept clear)."""
    k = f / (DASH_FRAMES - 1)
    fade = 1.0 - 0.55 * k

    def shape(lx, ly):
        # the speed lines: slide back and shorten frame by frame, brightest at the front end
        for off, start, L, b in DASH_LINES:
            s0 = start + 3.0 * f
            ln = L * (1.0 - 0.3 * k)
            if -(s0 + ln) <= lx <= -s0 and abs(ly - off) < 0.6:
                t = (lx + s0 + ln) / ln                             # 0 tail .. 1 front end
                return _grey((50 + 205 * t) * b * fade)
        return None
    return shape


def dash_sheet():
    S = DASH_S
    sheet = Canvas(S * SHOT_N * DASH_FRAMES, S)
    for i in range(SHOT_N):
        ang = i / SHOT_N * math.tau
        for f in range(DASH_FRAMES):
            sheet.paste(_sample(S, ang, _dash(f)), (i * DASH_FRAMES + f) * S, 0)
    return sheet


def _ray(flap):
    span = (7.0, 9.5, 11.0)[flap]

    def shape(lx, ly):
        a = abs(ly)
        if -16 <= lx < -5 and a < 0.7:                              # the whip tail
            return (200, 245, 255) if lx > -9 else volt[3]
        if -6 <= lx <= 7:
            t = (lx + 6) / 13                                       # wings swept back
            hs = span * max(0.0, math.sin(math.pi * min(1.0, t * 1.15))) * (1.0 - 0.35 * t)
            if a <= hs + 0.4:
                if a < 1.0:
                    return (250, 255, 255)                          # white-hot core
                if a > hs - 0.8:
                    return volt[2]                                  # the glowing wing edge
                return volt[4] if a < hs * 0.5 else volt[3]
        if 7 < lx <= 9 and a < 1.4 and a < 9.5 - lx:                # the head lobes
            return volt[4]
        return None
    return shape


def ray_sheet():
    S = 34
    sheet = Canvas(S * SHOT_N * RAY_FLAPS, S)
    for i in range(SHOT_N):
        ang = i / SHOT_N * math.tau
        for fl in range(RAY_FLAPS):
            cv = _sample(S, ang, _ray(fl))
            sheet.paste(cv, (i * RAY_FLAPS + fl) * S, 0)
    return sheet


def sweeper_held():
    """26 x 26 on the diagonal (butt bottom-left, tip top-right)."""
    n = 26
    L = n * 0.7071 - 0.6
    b0 = -L + 7.5                                                   # where the blade starts

    def shape(lx, ly):
        a = abs(ly)
        if lx < -L + 1.8 and a < 1.4:
            return volt[4] if a < 0.6 else volt[2]                  # pommel gem
        if -L + 1.8 <= lx < b0 - 2.2 and a <= 0.9:
            return ray[2] if int(lx * 1.3) % 2 else ray[1]          # wrapped grip
        if b0 - 2.2 <= lx < b0:                                     # manta-wing quillons, swept toward the tip
            sw = 5.2 - (b0 - lx) * 0.5
            if a <= sw and a >= 0.0:
                if a > sw - 0.9:
                    return volt[2]
                return ray[3] if ly < 0 else ray[2]
        if lx >= b0:
            t = (lx - b0) / (L - b0)
            hw = 1.9 * (1 - t ** 3) + 0.3
            if a <= hw:
                zig = 0.55 * math.sin(lx * 1.9)                     # the lightning core
                if abs(ly - zig) < 0.5:
                    return (250, 255, 255)
                if a > hw - 0.75:
                    return volt[3]                                  # crackling edges
                return steel[3] if ly < 0 else steel[1]
        return None
    cv = Canvas(n, n)
    c = n / 2
    k = math.sqrt(0.5)
    for y in range(n):
        for x in range(n):
            dx, dy = x + 0.5 - c, y + 0.5 - c
            hit = shape((dx - dy) * k, (dx + dy) * k)
            if hit:
                cv.set(x, y, hit, 0.6 if hit in (volt[2], volt[3], volt[4], (250, 255, 255)) else None)
    return shade.outline(cv, darken=3)


def _padded(cv, S):
    o = shade.outline(cv, darken=2)
    if o.w != S or o.h != S:
        c = Canvas(S, S)
        c.paste(o, -(o.w - S) // 2, -(o.h - S) // 2)
        o = c
    return o


def whip_links():
    S = WHIP_LINK_S
    out = Canvas(S * WHIP_ANG, S * 2)
    for i in range(WHIP_ANG):
        ang = i / WHIP_ANG * math.tau
        for row in range(2):
            def shape(lx, ly, row=row):
                if abs(lx) > 2.6 or abs(ly) > 1.2:
                    return None
                twist = (lx + (ly if row == 0 else -ly) * 1.6) % 2.6   # the braid's diagonal strands
                if twist < 0.9:
                    return kelpw[4] if ly < 0 else kelpw[3]
                return kelpw[2] if ly < 0.3 else kelpw[1]
            out.paste(_padded(_sample(S - 2, ang, shape), S), i * S, row * S)
    return out


def whip_tip():
    S = WHIP_TIP_S
    out = Canvas(S * WHIP_ANG, S)
    for i in range(WHIP_ANG):
        ang = i / WHIP_ANG * math.tau

        def shape(lx, ly):
            x = lx + 5.5                                             # the frond runs from the base (left) out
            if x < 0 or x > 12:
                return None
            hw = 2.6 * math.sin(min(1.0, x / 11.0) * math.pi) ** 0.8 # a long kelp blade
            if abs(ly + 0.4 * math.sin(x * 0.9)) > hw:
                return None
            if abs(ly) < 0.45 and x < 10:
                return leafw[1]                                      # the midrib
            if x > 9:
                return leafw[4]                                      # the bright cracker end
            return leafw[3] if ly < 0 else leafw[2]
        out.paste(_padded(_sample(S - 2, ang, shape), S), i * S, 0)
    return out


def rang_whirl():
    """Two crescents whooshing round the spinning Crabarang (motion blur ring)."""
    S = RANG_S
    out = Canvas(S * RANG_FRAMES, S)
    R = 8.5
    for f in range(RANG_FRAMES):
        rot = f / RANG_FRAMES * (math.pi / 2)
        cv = Canvas(S, S)
        c = S / 2
        for y in range(S):
            for x in range(S):
                dx, dy = x + 0.5 - c, y + 0.5 - c
                r = math.hypot(dx, dy)
                a = (math.atan2(dy, dx) - rot) % math.pi               # two arcs, half a turn apart
                u = a / math.pi                                          # 0 tail .. 1 leading edge
                if u < 0.35:
                    continue
                k = (u - 0.35) / 0.65
                th = 0.5 + 1.6 * k
                if abs(r - R) <= th:
                    v = 90 + 165 * k ** 1.5
                    cv.set(x, y, _grey(v))
        out.paste(cv, f * S, 0)
    return out


def art():
    out = {f"slash_{k}": slash_sheet(r) for k, r in SLASH_R.items()}
    out["thrust_fx"] = thrust_sheet()
    out["dash_fx"] = dash_sheet()
    out["ray_bolt"] = ray_sheet()
    out["ray_sweeper_held"] = sweeper_held()
    out["kelp_whip_link"] = whip_links()
    out["kelp_whip_tip"] = whip_tip()
    out["rang_whirl"] = rang_whirl()
    return out
