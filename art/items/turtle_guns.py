"""Guns (weapon style `gun`: interact._use_gun -> gun_shot.gd; imported by midgame.py -> items.py).

  kelp_gun         Reef Colossus drop (1 in 2). A shell-drum gun with a rolled-kelp barrel: holds to
                   fire a stream of small kelp darts (a mini Colossus barb). 1 Kelp Fiber a shot.
  turtle_launcher  Anvil: Sand Launcher + Kelp Gun + 25 Verdant Shells + 10 Dynamite. A great
                   verdant-plated cannon: every shot is a fanned volley of three homing shell
                   missiles in random colours (emerald / crimson / gold) that curve onto their
                   targets and explode (direct hit + blast).
  julium_gun       Anvil: 14 Julium Bars + 6 Julium Crystals. A crystal rifle firing piercing
                   julium shards.

Projectile sheets (SHOT_N angle frames, frame i = heading i / SHOT_N turns, 0 = right):
  kelp_dart, turtle_missile_<col>, julium_shard. Blast sheets: turtle_blast_<col> (BLAST_N frames).
Shapes are drawn by sampling each pixel back into the shape's own frame (_rot), so every angle
is clean pixel art (no runtime rotation).
"""
import math

from pixelkit import Canvas, ramp, shade

SHOT_N = 16
BLAST_N, BLAST_S = 7, 44

shell = ramp("tg_shell", "#3f9a48", dark=3, light=3)          # verdant plate green
shell_d = ramp("tg_shell_d", "#2a5a34", dark=2, light=2)
kelp = ramp("tg_kelp", "#6a8a2a", dark=2, light=2)
barb = ramp("tg_barb", "#7a1e2a", dark=2, light=2)
crab = ramp("tg_crab", "#c0503a", dark=2, light=2)
gold = ramp("tg_gold", "#e8b838", dark=2, light=2)
sand = ramp("tg_sand", "#d8c08a", dark=2, light=1)
tnt = ramp("tg_tnt", "#c83030", dark=2, light=2)
wood = ramp("tg_wood", "#7a5634", dark=2, light=2)
jul = ramp("tg_julium", "#d89cc4", dark=2, light=2)
jmet = ramp("tg_jmetal", "#5a4866", dark=2, light=2)
reso = ramp("tg_reso", "#f2d4ea", dark=2, light=2)

MISSILE = {                                                     # colour: (plate base, glow)
    "green": ("#36c060", (170, 255, 150)),
    "red": ("#e04050", (255, 170, 150)),
    "gold": ("#f0b830", (255, 240, 160)),
}


def _rot(S, ang, shape):
    """Canvas S x S: shape(lx, ly) -> (colour, emit) or None, in the shape's frame (+x forward,
    centred), sampled at every pixel centre rotated back by ang."""
    cv = Canvas(S, S)
    ca, sa = math.cos(ang), math.sin(ang)
    c = S / 2
    for y in range(S):
        for x in range(S):
            dx, dy = x + 0.5 - c, y + 0.5 - c
            lx, ly = dx * ca + dy * sa, -dx * sa + dy * ca
            r = shape(lx, ly)
            if r:
                cv.set(x, y, r[0], r[1])
    return cv


# ------------------------------------------------------------------ projectiles
def _dart(lx, ly):
    """A small barbed kelp blade, 12 px: green blade, lighter rib, red hooked tip, two thorns."""
    L = 5.5
    if -L <= lx <= L:
        hw = 1.7 * math.sin(math.pi * (lx + L) / (2 * L + 0.5)) + 0.35
        if abs(ly) <= hw:
            if abs(ly) < 0.5:
                return (kelp[4], 0.3)
            return (kelp[3] if ly < 0 else kelp[2], 0.0)
    if L < lx <= L + 2.5 and abs(ly) <= (L + 2.6 - lx) * 0.8:  # the red tip
        return (barb[3] if ly < 0 else barb[2], 0.4)
    for tx in (-2.0, 1.5):                                         # thorns
        if tx <= lx <= tx + 1.2 and 1.6 < abs(ly) <= 2.8 - (lx - tx):
            return (barb[2], 0.0)
    return None


def _missile(col, glow):
    base = ramp("tg_m_" + col.strip("#"), col, dark=2, light=3)

    def f(lx, ly):
        # the nose: a red kelp-barb spike
        if 4.5 <= lx <= 9.5 and abs(ly) <= (9.6 - lx) * 0.42:
            return (barb[4] if ly < 0 else barb[2], 0.5)
        # flippers (little fins swept back)
        if -2 <= lx <= 1.5 and 3.0 <= abs(ly) <= 3.0 + (1.5 - lx) * 0.75:
            return (base[1], 0.0)
        # the shell: a domed oval with hex plates
        e = (lx / 5.2) ** 2 + (ly / 3.6) ** 2
        if e <= 1.0:
            if e > 0.72:
                return (base[1], 0.1)                               # rim
            u, v = lx * 0.9, ly * 1.2                               # plate seams
            seam = (abs((u + 0.5 * (v // 2.2 % 2) * 2.2) % 2.6 - 1.3) < 0.28) or abs(v % 2.2 - 1.1) < 0.22
            if seam:
                return (base[2], 0.15)
            return (base[4] if ly < -0.8 else base[3], 0.3)
        # the thruster glow at the rear
        if -8.0 <= lx < -4.4 and abs(ly) <= 1.6 + (lx + 8.0) * 0.25:
            return (glow if lx > -6.0 else base[4], 1.0)
        return None
    return f


def _shard(lx, ly):
    """A julium crystal bolt: an elongated faceted diamond with a bright ridge and tip."""
    L = 6.5
    if -L <= lx <= L:
        t = (lx + L) / (2 * L)
        hw = 2.3 * (t / 0.65 if t < 0.65 else (1 - t) / 0.35)
        if abs(ly) <= hw + 0.2:
            if abs(ly) < 0.45:
                return (reso[4], 1.0)
            if lx > L - 2:
                return (reso[4], 0.9)
            return (jul[3] if ly < 0 else jul[1], 0.55 if ly < 0 else 0.3)
    if -L - 2.5 <= lx < -L and abs(ly) < 0.5 and int(lx * 2) % 2 == 0:   # sparkle trail
        return (jul[4], 0.8)
    return None


def shot_sheet(shape, S):
    sheet = Canvas(S * SHOT_N, S)
    for i in range(SHOT_N):
        cv = _rot(S, i / SHOT_N * math.tau, shape)
        sheet.paste(shade.outline(cv, darken=3), i * S, 0)
    return sheet


def blast_sheet(col, glow):
    """A shell-missile blast: a white-hot flash, a ring in the missile's colour racing out and
    fading, shell-plate shards and leaf bits flying."""
    base = ramp("tg_b_" + col.strip("#"), col, dark=2, light=3)
    S = BLAST_S
    sheet = Canvas(S * BLAST_N, S)
    for f in range(BLAST_N):
        cv = Canvas(S, S)
        k = f / (BLAST_N - 1)
        c = S / 2
        r = 3 + k * 17
        th = 3.2 - k * 2.0
        for y in range(S):
            for x in range(S):
                d = math.hypot(x + 0.5 - c, y + 0.5 - c)
                if f <= 1 and d < 7 - f * 1.5:
                    cv.set(x, y, (255, 250, 230) if d < 4 else glow, 1.0)
                elif abs(d - r) < th:
                    cv.set(x, y, base[4] if d < r else base[3], 1.0 - 0.6 * k)
                elif f <= 3 and d < r - th and ((x * 73856093) ^ (y * 19349663) ^ (f * 83492791)) % 13 == 0:
                    cv.set(x, y, glow, 0.7)
        for i in range(8):                                          # shards and leaf bits
            a = i / 8 * math.tau + 0.3
            rr = r * 1.15 + 2
            sx, sy = c + math.cos(a) * rr, c + math.sin(a) * rr + k * 3
            if 0 <= sx < S and 0 <= sy < S and f >= 1:
                cv.set(int(sx), int(sy), base[2] if i % 2 else kelp[3], 0.3)
                cv.set(int(sx + math.cos(a)), int(sy + math.sin(a)), base[1] if i % 2 else kelp[2])
        sheet.paste(cv, f * S, 0)
    return sheet


# ------------------------------------------------------------------ icons (barrel right)
def _hex_plates(cv, x0, y0, x1, y1, r, seam):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if cv.get(x, y)[3] == 0:
                continue
            if (x + (y // 3) * 2) % 5 == 0 or y % 3 == 0:
                cv.set(x, y, seam)


def kelp_gun():
    """Kelp Gun, 22 x 13: a verdant shell drum on a rolled-kelp barrel with a barbed red muzzle,
    a coral-red grip and a coiled kelp stock."""
    cv = Canvas(22, 13)
    cv.rect(1, 5, 6, 8, kelp[1])                                  # coiled kelp stock
    for x in range(1, 7, 2):
        cv.set(x, 5, kelp[3])
        cv.set(x + 1, 7, kelp[2])
    cv.rect(6, 4, 20, 7, kelp[2])                                 # rolled kelp barrel
    cv.rect(6, 4, 20, 5, kelp[3])
    for x in range(8, 20, 3):
        cv.line(x, 4, x, 7, kelp[1])
    cv.poly([(19, 3), (22, 1), (21, 5)], barb[3])                 # barbed muzzle
    cv.poly([(19, 8), (22, 10), (21, 6)], barb[2])
    cv.ellipse(10, 5, 4, 3.6, shell[2])                           # the shell drum
    cv.ellipse(9.5, 4.2, 3, 2.2, shell[3])
    _hex_plates(cv, 6, 2, 14, 8, 0, shell[1])
    cv.set(9, 3, shell[4], 0.4)
    cv.rect(8, 8, 10, 12, crab[2])                                 # grip
    cv.rect(8, 8, 8, 12, crab[3])
    cv.set(12, 9, gold[3])                                         # trigger
    return shade.outline(cv, darken=3)


def turtle_launcher():
    """Turtle Launcher, 34 x 19: a long verdant-plated cannon. A domed turtle shell rides on top
    as the missile drum, three glowing missile tips (emerald, crimson, gold) peeking from its
    front; three matching rings glow round the barrel; a barbed turtle-beak muzzle; a crab-red
    sand hopper at the back; dynamite strapped underneath; gold bands; a kelp-wrapped grip."""
    cv = Canvas(34, 19)
    cv.rect(2, 8, 30, 13, shell_d[2])                             # the barrel
    cv.rect(2, 8, 30, 9, shell[3])
    cv.rect(2, 12, 30, 13, shell_d[1])
    _hex_plates(cv, 3, 9, 29, 12, 0, shell_d[1])
    for x, col in ((20, "green"), (23, "red"), (26, "gold")):      # glowing rings
        rc = ramp("tg_r_" + col, MISSILE[col][0], dark=1, light=3)
        cv.line(x, 7, x, 14, rc[3], 0.9)
        cv.set(x, 7, rc[4], 1.0)
    for x in (6, 16):                                              # gold bands
        cv.line(x, 7, x, 14, gold[2])
        cv.set(x, 8, gold[4])
    cv.poly([(30, 7), (34, 9), (34, 12), (30, 14)], shell[2])      # the turtle-beak muzzle
    cv.poly([(31, 6), (33, 5), (32, 8)], barb[3])
    cv.poly([(31, 15), (33, 16), (32, 13)], barb[2])
    cv.rect(31, 10, 33, 11, (20, 30, 24))                          # bore
    cv.ellipse(13, 6, 7.5, 5, shell[2])                            # the domed shell drum on top
    cv.ellipse(12, 4.5, 5.5, 3.2, shell[3])
    _hex_plates(cv, 6, 1, 20, 9, 0, shell[1])
    cv.set(10, 3, shell[4], 0.4)
    cv.set(11, 2, shell[4], 0.4)
    for i, col in enumerate(("green", "red", "gold")):             # missile tips peeking out
        g = MISSILE[col][1]
        cv.set(20, 4 + i * 2, g, 1.0)
        cv.set(21, 4 + i * 2, barb[3], 0.4)
    cv.rect(0, 5, 4, 9, crab[2])                                   # sand hopper
    cv.rect(0, 5, 4, 6, sand[2])
    cv.set(1, 4, sand[3])
    cv.set(3, 4, sand[3])
    cv.line(0, 9, 4, 9, gold[2])
    for x in (9, 12):                                              # dynamite strapped under
        cv.rect(x, 14, x + 2, 15, tnt[2])
        cv.set(x, 14, tnt[3])
        cv.set(x + 1, 16, (240, 230, 200))
    cv.line(8, 15, 15, 15, wood[1])
    cv.rect(17, 14, 19, 18, kelp[2])                               # kelp-wrapped grip
    for y in (15, 17):
        cv.line(17, y, 19, y, kelp[3])
    cv.set(21, 15, gold[3])                                        # trigger
    return shade.outline(cv, darken=3)


def julium_gun():
    """Julium Gun, 24 x 12: a dusky julium-metal frame, a long faceted crystal barrel glowing
    pink-white, a crystal cluster sight and a gem in the stock."""
    cv = Canvas(24, 12)
    cv.rect(1, 4, 9, 7, jmet[2])                                   # stock + body
    cv.rect(1, 4, 9, 4, jmet[3])
    cv.poly([(0, 4), (3, 4), (2, 8), (0, 8)], jmet[1])
    cv.set(4, 6, jul[4], 1.0)                                      # stock gem
    for x in range(9, 23):                                         # the crystal barrel
        t = (x - 9) / 13
        cv.set(x, 4, reso[4] if x % 3 else jul[3], 0.8)
        cv.set(x, 5, jul[3], 0.6)
        cv.set(x, 6, jul[1], 0.35)
    cv.set(23, 5, reso[4], 1.0)
    for x in (11, 16, 21):                                         # julium bands round the barrel
        cv.line(x, 3, x, 7, jmet[3])
    for (x, h) in ((6, 3), (8, 4), (10, 2)):                       # crystal sight cluster
        for i in range(h):
            cv.set(x, 3 - i, jul[3] if i < h - 1 else reso[4], 0.8)
    cv.rect(6, 8, 8, 11, jmet[1])                                  # grip
    cv.rect(6, 8, 6, 11, jmet[3])
    cv.set(10, 8, jul[2])                                          # trigger
    return shade.outline(cv, darken=3)


# ------------------------------------------------------------------ manifest
COLS = list(MISSILE)


def art():
    out = {
        "kelp_gun": kelp_gun(),
        "turtle_launcher": turtle_launcher(),
        "julium_gun": julium_gun(),
        "kelp_dart": shot_sheet(_dart, 16),
        "julium_shard": shot_sheet(_shard, 18),
    }
    for c in COLS:
        col, glow = MISSILE[c]
        out[f"turtle_missile_{c}"] = shot_sheet(_missile(col, glow), 22)
        out[f"turtle_blast_{c}"] = blast_sheet(col, glow)
    return out


def items():
    return [
        dict(id="kelp_gun", name="Kelp Gun", type="weapon", style="gun", damage=11, cooldown=0.1, knockback=15,
             ammo="kelp_fiber", speed=380, range=230, spread=0.07, shots=["kelp_dart"], shot_size=16, hit_r=3,
             desc="A gun grown from the Reef Colossus's own kelp. Hold to fire a rapid stream of small barbed kelp "
                  "darts (11 damage each, 10 a second). Uses 1 Kelp Fiber a shot."),
        dict(id="turtle_launcher", name="Turtle Launcher", type="weapon", style="gun", damage=49, cooldown=0.76,
             knockback=120, speed=200, max_speed=380, range=520, volley=3, fan=0.55,
             homing=6.0, seek=180, blast=26, blast_damage=34, shots=[f"turtle_missile_{c}" for c in COLS],
             blasts=[f"turtle_blast_{c}" for c in COLS], shot_size=22, hit_r=5, trail=[MISSILE[c][0] for c in COLS],
             desc="A great verdant-plated cannon. Every shot launches a fanned volley of three homing shell "
                  "missiles - emerald, crimson or gold - that curve onto their targets and explode (49 damage "
                  "on a hit + 34 to everything in the blast). Needs no ammo."),
        dict(id="julium_gun", name="Julium Gun", type="weapon", style="gun", damage=17, cooldown=0.22, knockback=40, ammo="ball",
             speed=520, range=320, pierce=1, spread=0.02, shots=["julium_shard"], shot_size=18, hit_r=3,
             trail=["#f2d4ea"],
             desc="A crystal rifle of julium metal. Hold to fire ball ammo (Sand Balls, Snowballs, Crystal Shots) that "
                  "pierces through one creature into the next: 17 damage plus the ammo's."),
    ]


def recipes():
    return [
        dict(output="turtle_launcher", count=1, inputs=[["sand_launcher", 1], ["kelp_gun", 1], ["verdant_shell", 25],
                                                        ["dynamite", 10]], station="anvil"),
        dict(output="julium_gun", count=1, inputs=[["julium_bar", 14], ["julium_crystal", 6]], station="anvil"),
    ]


SOURCES = {
    "kelp_gun": "Dropped by the Reef Colossus (boss): 1 in 2.",
}
