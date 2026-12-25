"""Nets and tanks art (imported by midgame.py; run `py draw.py art/items/items.py`).

  kelp_net / reinforced_net   icons: a cast net hanging from its hand line - diamond mesh,
                              lead weights round the hem, the line coiled at the top.
  net_cast[_steel]            the cast (net_throw.gd): CAST_FRAMES frames, side view. 0 = the
                              bundled net leaving the hand, 1-4 the skirt flaring open into a wide
                              weighted bell (fully open on 4), 5-7 the hem drawn shut under a
                              catch into a bag. Frame size CAST_W x CAST_H, apex (rope) at
                              CAST_APEX.
  net_bag_<kind>_<n>          the closed net drawn over a carried catch, n = BAG_SIZES (px the
                              catch is across); the neck (rope) at the top centre.
  tank_<id>_glass             each tank's shell as ONE piece of glass (w*8 x h*8): thick panes
                              with bevelled corners (the fishbowl fully rounded), edge lines and
                              streaks, a dark metal base; the hatch gap is left open.
  tank_<id>_scene             what's inside (the inner (w-2)*8 x (h-2)*8), SCENE_FRAMES frames of
                              swaying plants: water, a varied sand bed, rocks and a layout of
                              its own per tank.
  tank_hatch_<n>              the dark metal hatch lid, n blocks wide (n*8 x 8), brass handle.
"""
import math
import random

from pixelkit import Canvas, ramp, shade

CAST_FRAMES = 8
CAST_W, CAST_H = 40, 32
CAST_APEX = (20, 4)
BAG_SIZES = (12, 20, 28, 40)
SCENE_FRAMES = 4
T = 8
MESH = 4                                   # diamond mesh spacing (px)

KELP = dict(mesh=(176, 188, 112), knot=(120, 128, 70), hem=(110, 84, 56), lead=(70, 74, 84), rope=(132, 100, 64))
STEEL = dict(mesh=(184, 198, 214), knot=(120, 132, 150), hem=(70, 78, 92), lead=(46, 50, 60), rope=(96, 104, 120))


# ------------------------------------------------------------------ nets
def _bell(cv, apex, hw_top, hw_bot, top, bot, hem_curve, col, lean=0.0):
    """A net skirt: from a narrow top (half-width hw_top at y=top) flaring to hw_bot at y=bot.
    Diamond mesh inside, a weighted hem along the bottom curve. Returns the hem points."""
    ax = apex[0]
    hem = []
    for y in range(int(top), int(bot) + 1):
        k = (y - top) / max(1.0, bot - top)
        hw = hw_top + (hw_bot - hw_top) * math.sqrt(k)
        cx = ax + lean * k
        for x in range(int(cx - hw), int(cx + hw) + 1):
            dx = (x - cx) / max(0.5, hw)
            yb = bot - hem_curve * (1.0 - dx * dx)          # the hem sags at the sides, lifts in the middle
            if y > yb:
                continue
            if y >= yb - 1:
                cv.set(x, y, col["hem"])
                hem.append((x, y))
            elif (x + y) % MESH == 0 or (x - y) % MESH == 0:
                cv.set(x, y, col["knot"] if (x + y) % MESH == 0 and (x - y) % MESH == 0 else col["mesh"])
    return hem


def _leads(cv, hem, col, every=3):
    seen = set()
    for (x, y) in sorted(hem):
        if x in seen:
            continue
        seen.add(x)
        if x % every == 0:
            cv.set(x, y + 1, col["lead"])


def _cast_frame(f, col):
    cv = Canvas(CAST_W, CAST_H)
    ax, ay = CAST_APEX
    if f == 0:                                                      # bundled: a weighted wad
        cv.ellipse(ax, ay + 6, 4, 3.5, col["mesh"])
        for x in range(ax - 3, ax + 4, 2):
            cv.set(x, ay + 9, col["lead"])
        cv.line(ax - 2, ay + 4, ax + 2, ay + 8, col["knot"])
        cv.line(ax + 2, ay + 4, ax - 2, ay + 8, col["knot"])
        cv.set(ax, ay, col["rope"])
        cv.line(ax, ay, ax, ay + 3, col["rope"])
    elif f <= 4:                                                    # flaring open
        k = f / 4.0
        hw_bot = 5 + 14 * k
        bot = ay + 10 + 8 * k
        hem = _bell(cv, (ax, ay), 1.0, hw_bot, ay + 1, bot, 1.5 + 3.5 * k, col)
        _leads(cv, hem, col)
        cv.set(ax, ay, col["rope"])
    else:                                                           # drawn shut under a catch
        k = (f - 4) / 3.0
        hw_bot = 19 - 12 * k
        bot = ay + 18 + 4 * k
        hem = _bell(cv, (ax, ay), 1.0, hw_bot, ay + 1, bot, 5 * (1 - k) - 2 * k, col)
        _leads(cv, hem, col, every=2)
        cv.set(ax, ay, col["rope"])
    return cv


def cast_sheet(col):
    sheet = Canvas(CAST_W * CAST_FRAMES, CAST_H)
    for f in range(CAST_FRAMES):
        sheet.paste(_cast_frame(f, col), f * CAST_W, 0)
    return sheet


def bag(n, col):
    """The closed net round a catch n px across: a teardrop of mesh, cinched neck at the top."""
    W, H = n + 6, n + 8
    cv = Canvas(W, H)
    cx = W / 2 - 0.5
    cy = 4 + n / 2
    for y in range(H):
        for x in range(W):
            dx, dy = x - cx, y - cy
            ry = n / 2 + 1.5
            rx = (n / 2 + 1.5) * (0.35 + 0.65 * min(1.0, max(0.0, (y - 1) / (cy - 1)))) if y < cy else n / 2 + 1.5
            if (dx / rx) ** 2 + (dy / ry) ** 2 > 1.0:
                continue
            edge = (dx / (rx - 1)) ** 2 + (dy / (ry - 1)) ** 2 > 1.0 if rx > 1 and ry > 1 else True
            if edge:
                cv.set(x, y, col["knot"])
            elif (x + y) % MESH == 0 or (x - y) % MESH == 0:
                cv.set(x, y, col["mesh"])
    nx = int(cx)
    cv.rect(nx - 1, 1, nx + 2, 3, col["hem"])                          # the cinch
    for x in range(int(cx - n / 2), int(cx + n / 2) + 1, 3):            # leads gathered at the bottom
        if cv.get(x, H - 3)[3] or cv.get(x, H - 2)[3]:
            cv.set(x, H - 2 if cv.get(x, H - 2)[3] else H - 3, col["lead"])
    cv.set(nx, 0, col["rope"])
    cv.set(nx + 1, 0, col["rope"])
    return cv


def net_icon(col):
    """16 x 16: the net hanging from its hand line, which coils off top right."""
    cv = Canvas(16, 16)
    hem = _bell(cv, (7, 2), 1.0, 6.5, 3, 14, 1.5, col)
    _leads(cv, hem, col, every=2)
    cv.line(7, 1, 7, 3, col["rope"])
    cv.ellipse(11, 2.5, 3, 2, col["rope"], fill=False)                  # the coiled hand line
    cv.line(8, 1, 10, 1, col["rope"])
    return cv


# ------------------------------------------------------------------ tanks
GLASS_FILL = (180, 230, 252, 38)
GLASS_EDGE = (150, 214, 240, 210)
GLASS_IN = (215, 245, 255, 150)
GLASS_HI = (255, 255, 255, 120)
METAL = ramp("tank_metal", "#3a4250", dark=2, light=2)
BRASS = ramp("tank_brass", "#c89a40", dark=1, light=2)


def _chamfer_in(x, y, W, H, c):
    """True if (x, y) is inside the box with its corners cut by c px."""
    for (cx, cy) in ((0, 0), (W - 1, 0), (0, H - 1), (W - 1, H - 1)):
        if abs(x - cx) + abs(y - cy) < c:
            return False
    return True


def glass(w, h, hatch, bowl):
    W, H = w * T, h * T
    cv = Canvas(W, H)
    cut = T if bowl else 3                                             # outer bevel (the bowl: across its slope corners)
    icut = 3 if bowl else 1                                             # inner corners
    h0 = (w - hatch) // 2 * T
    h1 = h0 + hatch * T
    for y in range(H):
        for x in range(W):
            if not _chamfer_in(x, y, W, H, cut):
                continue
            inner = T <= x < W - T and T <= y < H - T and _chamfer_in(x - T, y - T, W - 2 * T, H - 2 * T, icut)
            if inner:
                continue
            if y < T and h0 <= x < h1:
                continue                                                # the hatch gap
            outer_edge = not _chamfer_in(x, y, W, H, cut + 1) or x == 0 or y == 0 or x == W - 1 or y == H - 1
            inner_edge = (T - 1 <= x <= W - T and T - 1 <= y <= H - T and
                          not (T <= x < W - T and T <= y < H - T and _chamfer_in(x - T, y - T, W - 2 * T, H - 2 * T, icut + 1)))
            if outer_edge:
                cv.set(x, y, GLASS_EDGE)
            elif inner_edge:
                cv.set(x, y, GLASS_IN)
            else:
                cv.set(x, y, GLASS_FILL)
    for (a, b) in ((h0, 0), (h1 - 1, 0)):                                # metal lips either side of the hatch
        for y in range(T):
            cv.set(a, y, METAL[1])
    if not bowl:                                                        # a dark metal base strip
        for y in range(H - 3, H):
            for x in range(W):
                if _chamfer_in(x, y, W, H, cut):
                    cv.set(x, y, METAL[2] if y == H - 3 else METAL[1] if y == H - 2 else METAL[0])
        for x in range(4, W - 4, 10):
            cv.set(x, H - 2, METAL[4])
    else:
        for y in range(H - 2, H):
            for x in range(W):
                if _chamfer_in(x, y, W, H, cut):
                    cv.set(x, y, METAL[1] if y == H - 2 else METAL[0])
    for i, (sx, sy) in enumerate(((2, T + 2), (W - T + 2, T + 4), (T + 3, 2))):   # streaks catching the light
        for k in range(5 if i < 2 else 3):
            if i < 2:
                cv.set(sx + k // 3, sy + k, GLASS_HI)
            else:
                cv.set(sx + k * 2, sy + k // 2, GLASS_HI)
    return cv


def hatch_lid(n):
    W = n * T
    cv = Canvas(W, T)
    cv.rect(0, 1, W, T - 1, METAL[2])
    cv.rect(0, 1, W, 2, METAL[3])
    cv.rect(0, T - 2, W, T - 1, METAL[0])
    for x in (1, W - 2):
        cv.set(x, 3, METAL[4])
        cv.set(x, T - 3, METAL[4])
    for x in range(4, W - 3, 4):                                        # grip ribs
        cv.set(x, 4, METAL[1])
    hx = W // 2
    cv.rect(hx - 2, 0, hx + 2, 1, BRASS[2])                             # brass handle
    cv.set(hx - 2, 1, BRASS[1])
    cv.set(hx + 1, 1, BRASS[1])
    return shade.outline(cv, darken=2)


# ---- tank scenes
SAND = [(214, 194, 140), (196, 174, 120), (228, 212, 160), (180, 158, 108)]
ROCK = ramp("tank_rock", "#6a7484", dark=2, light=2)
GREEN = ramp("tank_weed", "#3e9a4a", dark=2, light=2)
KELPG = ramp("tank_kelp", "#6a8a2a", dark=2, light=2)
PINK = ramp("tank_coral_p", "#e0607a", dark=2, light=2)
ORANGE = ramp("tank_coral_o", "#f09040", dark=2, light=2)
PURPLE = ramp("tank_coral_v", "#9a5ad0", dark=2, light=2)
MOSS = ramp("tank_moss", "#4a8a3a", dark=2, light=2)


def _water(cv):
    W, H = cv.w, cv.h
    for y in range(H):
        a = int(28 + 34 * y / max(1, H - 1))
        for x in range(W):
            cv.set(x, y, (60, 140, 200, a))


def _sand(cv, rng, base, amp, mounds):
    W, H = cv.w, cv.h
    top = []
    for x in range(W):
        y = base
        for (mx, mh, mw) in mounds:
            y -= mh * max(0.0, 1 - ((x - mx) / mw) ** 2)
        y += amp * math.sin(x * 0.45 + rng.random())
        top.append(int(round(H - y)))
    for x in range(W):
        for y in range(max(0, top[x]), H):
            c = SAND[0] if y == top[x] else SAND[(x * 7 + y * 3 + rng.randrange(3)) % 4 if rng.random() < 0.3 else 1]
            if y == top[x]:
                c = SAND[2]
            cv.set(x, y, c)
    return top


def _pebbles(cv, rng, top, n, cols=None):
    cols = cols or [ROCK[2], ROCK[3], (170, 140, 110), (120, 130, 150)]
    for _ in range(n):
        x = rng.randrange(1, cv.w - 1)
        c = cols[rng.randrange(len(cols))]
        cv.set(x, top[x], c)
        if rng.random() < 0.5:
            cv.set(x + 1, top[x], c)


def _rock(cv, x, y, rx, ry):
    cv.ellipse(x, y, rx, ry, ROCK[2])
    cv.ellipse(x - rx * 0.3, y - ry * 0.35, rx * 0.55, ry * 0.45, ROCK[3])
    for k in range(int(rx * 2)):
        cv.set(int(x - rx + k + 1), int(y + ry - 0.5), ROCK[1])


def _strand(cv, x, base, h, ramp_, phase, amp, leafy=False):
    for k in range(h):
        sway = amp * math.sin(phase + k * 0.35) * (k / max(1, h))
        px = int(round(x + sway))
        cv.set(px, base - k, ramp_[2 if k % 3 else 1])
        if leafy and k % 3 == 1 and k < h - 1:
            side = 1 if (k // 3) % 2 else -1
            cv.set(px + side, base - k, ramp_[3])
            cv.set(px + side * 2, base - k - 1, ramp_[3])
    tip = int(round(x + amp * math.sin(phase + h * 0.35)))
    cv.set(tip, base - h, ramp_[4])


def _tuft(cv, x, base, n, ramp_, phase):
    for i in range(n):
        hgt = 3 + (i * 5) % 3
        _strand(cv, x + i - n // 2, base, hgt, ramp_, phase + i, 0.8)


def _branch_coral(cv, x, base, h, ramp_, rng):
    def br(x0, y0, ang, ln, d):
        if ln < 1.5 or d > 3:
            return
        x1, y1 = x0 + math.cos(ang) * ln, y0 - math.sin(ang) * ln
        cv.line(int(x0), int(y0), int(x1), int(y1), ramp_[2 if d else 1])
        cv.set(int(x1), int(y1), ramp_[4])
        br(x1, y1, ang + 0.5, ln * 0.65, d + 1)
        br(x1, y1, ang - 0.45, ln * 0.6, d + 1)
    br(x, base, math.pi / 2 + rng.uniform(-0.2, 0.2), h * 0.45, 0)


def _brain(cv, x, base, r, ramp_):
    cv.ellipse(x, base - r * 0.6, r, r * 0.7, ramp_[2])
    for k in range(-int(r) + 1, int(r), 2):
        cv.line(x + k, int(base - r * 1.1), x + k + 1, int(base - 1), ramp_[1])
    cv.ellipse(x - r * 0.3, base - r * 0.9, r * 0.4, r * 0.25, ramp_[3])


def _shell(cv, x, y):
    cv.set(x, y, (240, 220, 200))
    cv.set(x + 1, y, (230, 190, 170))
    cv.set(x, y - 1, (250, 236, 220))


def _star(cv, x, y):
    c = (240, 120, 60)
    for (dx, dy) in ((0, 0), (-1, 0), (1, 0), (0, -1), (-1, 1), (1, 1)):
        cv.set(x + dx, y + dy, c)


def _arch(cv, x, base, w, h):
    """A small stone arch to swim through."""
    for k in range(w + 1):
        t = k / w
        yy = base - h * math.sin(math.pi * t)
        for r in range(3):
            cv.set(int(x + k), int(yy) + r, ROCK[2] if r else ROCK[3])
    for leg in (x, x + w):
        for y in range(int(base - h * 0.3), base):
            cv.set(int(leg), y, ROCK[2])
            cv.set(int(leg) + (1 if leg == x else -1), y, ROCK[1])


def _castle(cv, x, base):
    """A little sandcastle-coloured tower ornament."""
    col = [(150, 120, 90), (190, 160, 120), (220, 196, 150)]
    cv.rect(x, base - 9, x + 6, base, col[1])
    cv.rect(x + 1, base - 9, x + 2, base, col[2])
    for k in range(0, 7, 2):
        cv.set(x + k, base - 10, col[1])
    cv.rect(x + 2, base - 4, x + 4, base, (40, 30, 30))
    cv.set(x + 3, base - 7, (40, 30, 30))


def scene(kind, w, h, seed):
    """The inside of a tank kind: water, sand, rocks and a layout of its own; plants sway."""
    W, H = (w - 2) * T, (h - 2) * T
    sheet = Canvas(W * SCENE_FRAMES, H)
    for f in range(SCENE_FRAMES):
        rng = random.Random(seed)                                       # same layout each frame
        ph = f / SCENE_FRAMES * math.tau
        cv = Canvas(W, H)
        _water(cv)
        if kind == "fishbowl":                                          # a sand mound, a little castle, a weed
            top = _sand(cv, rng, 4, 0.4, [(W * 0.5, 2, W * 0.45)])
            _castle(cv, 3, top[5] + 1)
            _strand(cv, W - 6, top[W - 6], 11, GREEN, ph, 1.2, leafy=True)
            _strand(cv, W - 3, top[W - 3], 7, GREEN, ph + 1.5, 1.0)
            _pebbles(cv, rng, top, 5)
            _shell(cv, 12, top[12])
        elif kind == "tank_small":                                      # gravel bed, moss balls, grass
            top = _sand(cv, rng, 3, 0.3, [])
            _pebbles(cv, rng, top, 18, [(200, 120, 90), (120, 150, 200), (220, 210, 190), ROCK[2], (150, 190, 120)])
            for (mx, r) in ((7, 2.5), (22, 2)):
                cv.ellipse(mx, top[mx] - r + 0.5, r, r, MOSS[2])
                cv.set(mx - 1, int(top[mx] - r), MOSS[3])
            _tuft(cv, 14, top[14] - 1, 4, GREEN, ph)
            _tuft(cv, W - 4, top[W - 4] - 1, 3, GREEN, ph + 2)
            _rock(cv, 28, top[28] - 1, 3, 1.6)
        elif kind == "tank_medium":                                     # a rock arch, kelp, a clam
            top = _sand(cv, rng, 5, 0.6, [(10, 3, 10)])
            _arch(cv, 4, top[4] + 1, 16, 12)
            _rock(cv, 24, top[24] - 1, 4, 2.5)
            for i, kx in enumerate((34, 40, 52)):
                _strand(cv, kx, top[kx], 18 + (i * 7) % 9, KELPG, ph + i * 1.3, 2.0, leafy=True)
            _tuft(cv, 46, top[46] - 1, 5, GREEN, ph + 0.7)
            cv.ellipse(W - 6, top[W - 6] - 1, 3, 1.5, (200, 190, 210))  # clam
            cv.set(W - 6, top[W - 6] - 2, (240, 236, 245))
            _pebbles(cv, rng, top, 14)
            _shell(cv, 28, top[28])
        elif kind == "tank_giant":                                      # the showcase tank: a whole reef floor
            top = _sand(cv, rng, 7, 1.0, [(30, 5, 22), (W * 0.5, 4, 26), (W - 34, 6, 24)])
            for (rx, ry, rw, rh) in ((24, 4, 12, 7), (36, 1, 6, 4), (W * 0.55, 3, 10, 6), (W - 30, 5, 14, 8)):
                _rock(cv, int(rx), top[int(rx)] - ry, rw, rh)
            _arch(cv, int(W * 0.3), top[int(W * 0.3)] + 1, 22, 18)
            cols = [PINK, ORANGE, PURPLE]
            for i, bx in enumerate(range(8, W - 8, 19)):
                if i % 3 == 0:
                    _branch_coral(cv, bx, top[bx], 14 + (i * 5) % 12, cols[i % 3], rng)
                elif i % 3 == 1:
                    _brain(cv, bx, top[bx], 4 + i % 3, cols[(i + 1) % 3])
                else:
                    _strand(cv, bx, top[bx], 30 + (i * 13) % 40, KELPG, ph + i * 0.9, 3.0, leafy=True)
            for i, tx in enumerate(range(14, W - 6, 23)):
                _tuft(cv, tx, top[tx] - 1, 5, GREEN, ph + i)
            _pebbles(cv, rng, top, 60)
            for sx in (50, 120, 190):
                _shell(cv, sx, top[sx])
            _star(cv, 160, top[160] - 1)
        else:                                                           # tank_large: a coral reef
            top = _sand(cv, rng, 5, 0.7, [(20, 4, 16), (W - 22, 3, 14)])
            _rock(cv, 18, top[18] - 3, 9, 5)
            _rock(cv, 26, top[26] - 1, 5, 3)
            _star(cv, 15, top[18] - 8)
            _branch_coral(cv, 10, top[10], 18, PINK, rng)
            _branch_coral(cv, 34, top[34], 14, ORANGE, rng)
            _brain(cv, 46, top[46], 5, PURPLE)
            for i, kx in enumerate((58, 63, 70, 92, 97)):
                _strand(cv, kx, top[kx], 22 + (i * 11) % 14, KELPG, ph + i * 1.1, 2.4, leafy=True)
            _branch_coral(cv, 80, top[80], 16, PURPLE, rng)
            _brain(cv, W - 8, top[W - 8], 4, ORANGE)
            _tuft(cv, 52, top[52] - 1, 6, GREEN, ph)
            _tuft(cv, 86, top[86] - 1, 4, GREEN, ph + 1.4)
            _pebbles(cv, rng, top, 26)
            _shell(cv, 40, top[40])
            _shell(cv, 75, top[75])
        sheet.paste(cv, f * W, 0)
    return sheet


TANKS = {"fishbowl": (5, 5, 1, True), "tank_small": (6, 4, 2, False), "tank_medium": (10, 6, 3, False),
         "tank_large": (16, 8, 4, False),
         "tank_giant": (32, 18, 6, False)}   # showcase only (creature gallery, gallery.gd): no item makes it


def art():
    out = {
        "kelp_net": shade.outline(net_icon(KELP), darken=3),
        "reinforced_net": shade.outline(net_icon(STEEL), darken=3),
        "net_cast": cast_sheet(KELP),
        "net_cast_steel": cast_sheet(STEEL),
    }
    for kind, col in (("kelp", KELP), ("steel", STEEL)):
        for n in BAG_SIZES:
            out[f"net_bag_{kind}_{n}"] = bag(n, col)
    for i, (k, (w, h, hn, bowl)) in enumerate(TANKS.items()):
        out[f"{k}_glass"] = glass(w, h, hn, bowl)
        out[f"{k}_scene"] = scene(k, w, h, 101 + i * 17)
    for n in sorted({v[2] for v in TANKS.values()}):
        out[f"tank_hatch_{n}"] = hatch_lid(n)
    return out
