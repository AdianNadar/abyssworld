"""Flags and banners (vanity furniture; imported by midgame.py -> items.py).

Every one is a frame sheet (item `sprite` + `wave` frames): world.gd steps the frames so the
cloth ripples in the current (`_tick_wavers`, each placed one at its own phase).

  flag_<col>      Pole flags, 3 x 4 tiles: red / blue / green / yellow / purple / black.
                  Loom: 6 Kelp Rope + 2 Wood.
  white_flag      A plain kelp-fibre flag on a kelp-stalk pole. Loom: 10 Kelp Fiber.
  royal_flag      Royal blue with the Narwhal King's crown in gold. Loom: Narwhal King's Crown +
                  6 Kelp Rope + 2 Wood.
  banner_<boss>   Hanging banners (2 x 3, hang from a ceiling / chain / rope) with each boss's
                  emblem: crab, swarm, goliath, voltwing, narwhal, colossus, seap.
                  Loom: 6 Kelp Rope + that boss's material.
  flag_<boss>     Pole flags (3 x 4) in each boss's colours with its mark (the banner emblems):
                  Loom: 6 Kelp Rope + 2 Wood + that boss's material (as its banner).
  banner_<col>    Plain hanging banners in every flag colour (a lighter stitched diamond, gold rod):
                  red / blue / green / yellow / purple / black. Loom: 6 Kelp Rope + 1 Wood.
  white_banner    Kelp-fibre banner on a kelp-stalk rod. Loom: 10 Kelp Fiber.
  royal_banner    Royal blue, gold trim, the crown in gold. Loom: Narwhal King's Crown + 6 Kelp Rope.
"""
import math

from pixelkit import Canvas, ramp, shade

FRAMES = 6
WOOD = ramp("flag_pole", "#7a5634", dark=2, light=2)
GOLD = ramp("flag_gold", "#e8b838", dark=2, light=2)
KELP = ramp("flag_kelp", "#6f8a3a", dark=2, light=2)

COLOURS = {                      # id: (name, base colour)
    "red": ("Red", "#c0303a"), "blue": ("Blue", "#2f5fc8"), "green": ("Green", "#3a9a48"),
    "yellow": ("Yellow", "#e0b830"), "purple": ("Purple", "#8040b0"), "black": ("Black", "#34343e"),
}

# 8 x 8 boss emblems: '#' = emblem colour, 'o' = a darker detail
EMBLEMS = {
    "crab": ["#..##..#", "##.##.##", ".######.", "########", ".######.", "#.#..#.#", "#......#", "........"],
    "swarm": ["..####..", ".######.", "##o##o##", "########", ".##..##.", ".#.##.#.", "..#..#..", "........"],
    "goliath": ["........", "#......#", "##.##.##", "#o####o#", "########", "#.#..#.#", "........", "........"],
    "voltwing": ["....##..", "...##...", "..####..", ".#####..", "...##...", "..##....", ".##.....", "#......."],
    "narwhal": ["#.#.#...", "#####...", ".####...", "..###...", "...###..", "....###.", ".....###", "......##"],
    "colossus": ["..####..", ".#o##o#.", "########", "#o####o#", "########", ".#.##.#.", "#......#", "........"],
    "seap": ["..####..", ".#....#.", "#..oo..#", "#.oooo.#", "#.oooo.#", "#..oo..#", ".#....#.", "..####.."],
}
BANNERS = {                      # boss: (name, cloth colour, emblem colour, material, n)
    "crab": ("King Crabnaut Banner", "#8a2a2a", "#f0a050", "supercrab_plate", 2),
    "swarm": ("Dead Swarm Banner", "#2a3a4a", "#9ff0e0", "vengeful_ghost_pearl", 1),
    "goliath": ("Dark Goliath Banner", "#2a2236", "#c070ff", "sea_leather", 3),
    "voltwing": ("Voltwing Banner", "#1e2e58", "#6ce8ff", "oceans_bolt", 1),
    "narwhal": ("Narwhal King Banner", "#e6eef6", "#d8a030", "royal_sea_fur", 3),
    "colossus": ("Reef Colossus Banner", "#3a5a2a", "#d8c070", "verdant_shell", 3),
    "seap": ("S.E.A.P. Banner", "#3a4658", "#ff5050", "titanium_bar", 3),
}
BOSS_NAMES = {"crab": "King Crabnaut", "swarm": "the Dead Swarm", "goliath": "the Dark Goliath",
              "voltwing": "the Voltwing", "narwhal": "the Narwhal King", "colossus": "the Reef Colossus",
              "seap": "S.E.A.P."}


def _hex(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def _shift(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)


def _cloth_flag(col, w=18, h=12, emblem=None, emblem_col=None, trim=None):
    """The flat cloth: a colour with a lighter top hem and darker bottom hem, an optional emblem."""
    base = _hex(col)
    px = {}
    for y in range(h):
        for x in range(w):
            c = base
            if y == 0:
                c = _shift(base, 1.18)
            elif y == h - 1:
                c = _shift(base, 0.78)
            if trim and (y <= 1 or y >= h - 2):
                c = trim
            px[(x, y)] = c
    if emblem:
        ec = _hex(emblem_col)
        ox, oy = (w - 8) // 2 + 1, (h - 8) // 2
        for j, row in enumerate(emblem):
            for i, ch in enumerate(row):
                if ch == "#":
                    px[(ox + i, oy + j)] = ec
                elif ch == "o":
                    px[(ox + i, oy + j)] = _shift(ec, 0.55)
    return px, w, h


def _wave_flag(px, w, h, f, amp=2.0):
    """One frame of the flag rippling: columns shift up / down more the further from the pole,
    each lit or shaded by the slope of the wave there."""
    out = {}
    ph = f / FRAMES * math.tau
    for (x, y), c in px.items():
        k = (x + 1) / w
        off = amp * k * math.sin(ph - x * 0.55)
        slope = math.cos(ph - x * 0.55) * k
        cc = _shift(c, 1.0 + 0.16 * slope)
        out[(x, y + round(off))] = cc
    return out


def flag_sheet(col, pole="wood", emblem=None, emblem_col=None, trim=None):
    """A pole flag: 26 x 34 per frame (3 x 4 tiles + the outline), FRAMES frames."""
    FW, FH = 26, 34
    sheet = Canvas(FW * FRAMES, FH)
    cloth, w, h = _cloth_flag(col, emblem=emblem, emblem_col=emblem_col, trim=trim)
    for f in range(FRAMES):
        cv = Canvas(FW, FH)
        pr = KELP if pole == "kelp" else WOOD
        for y in range(3, FH - 1):                        # the pole
            cv.set(1, y, pr[3])
            cv.set(2, y, pr[1])
            if pole == "kelp" and y % 6 == 0:
                cv.set(3, y, KELP[2])                       # a little kelp leaf
        cv.set(1, 2, GOLD[3])                               # the finial
        cv.set(2, 2, GOLD[2])
        cv.set(1, 1, GOLD[4], emit=0.2)
        for (x, y), c in _wave_flag(cloth, w, h, f).items():
            cv.set(3 + x, 4 + y, c)
        cv = shade.outline(cv, darken=3)
        sheet.paste(cv, f * FW, 0)
    return sheet


def _wave_banner(px, w, h, f):
    out = {}
    ph = f / FRAMES * math.tau
    for (x, y), c in px.items():
        k = (y + 1) / h
        off = 1.3 * k * math.sin(ph - y * 0.32)
        slope = math.cos(ph - y * 0.32) * k
        out[(x + round(off), y)] = _shift(c, 1.0 + 0.12 * slope)
    return out


DIAMOND = ["...##...", "..#..#..", ".#.##.#.", "#.#..#.#", "#.#..#.#", ".#.##.#.", "..#..#..", "...##..."]
CROWN = ["........", "#..#..#.", "#######.", "#o#o#o#.", "#######.", "........", "........", "........"]


def banner_sheet(boss=None, cloth_col=None, em_col=None, emblem=None, rod="gold", edge="#d8a830"):
    """A hanging banner: 18 x 26 per frame (2 x 3 tiles + the outline), a rod on top, a
    swallowtail bottom and an emblem (a boss's mark, or the given one)."""
    if boss:
        _name, cloth_col, em_col, _m, _n = BANNERS[boss]
        emblem = EMBLEMS[boss]
    FW, FH = 18, 26
    w, h = 12, 21
    base = _hex(cloth_col)
    px = {}
    for y in range(h):
        for x in range(w):
            if y >= h - 4 and abs(x - (w - 1) / 2) < (y - (h - 5)) * 1.3:
                continue                                    # the swallowtail notch
            c = base
            if x == 0 or x == w - 1:
                c = _hex(edge)                               # edging
            elif y == 1 or y == h - 6:
                c = _shift(base, 0.8)
            px[(x, y)] = c
    ec = _hex(em_col)
    for j, row in enumerate(emblem or []):
        for i, ch in enumerate(row):
            if ch == "#":
                px[(2 + i, 5 + j)] = ec
            elif ch == "o":
                px[(2 + i, 5 + j)] = _shift(ec, 0.5)
    sheet = Canvas(FW * FRAMES, FH)
    for f in range(FRAMES):
        cv = Canvas(FW, FH)
        rr = KELP if rod == "kelp" else GOLD
        for x in range(1, FW - 1):                          # the hanging rod
            cv.set(x, 1, rr[3])
            cv.set(x, 2, rr[1])
        cv.set(0, 1, rr[4])
        cv.set(FW - 1, 1, rr[4])
        for (x, y), c in _wave_banner(px, w, h, f).items():
            cv.set(3 + x, 3 + y, c)
        cv = shade.outline(cv, darken=3)
        sheet.paste(cv, f * FW, 0)
    return sheet


FLAG_ICON = """
a.........
aRRRRRR...
aRRRRRRR..
aRrRRRRR..
aRRRRRRr..
aRRRrrr...
a.........
a.........
a.........
aa........
"""
BANNER_ICON = """
gggggggg
.CCCCCC.
.CeeeeC.
.CeEEeC.
.CeeeeC.
.CCCCCC.
.CC..CC.
.C....C.
"""


def art(icon):
    out = {}
    for cid, (_n, col) in COLOURS.items():
        out[f"flag_{cid}_wave"] = flag_sheet(col)
        c = _hex(col)
        out[f"flag_{cid}"] = icon(FLAG_ICON, {"a": WOOD[2], "R": c, "r": _shift(c, 0.75)})
    out["white_flag_wave"] = flag_sheet("#eae6da", pole="kelp")
    out["white_flag"] = icon(FLAG_ICON, {"a": KELP[2], "R": (234, 230, 218), "r": (190, 186, 172)})
    out["royal_flag_wave"] = flag_sheet("#2c4cb0", emblem=["........", "........", "#..#..#.", "#######.", "#o#o#o#.",
                                                           "#######.", "........", "........"],
                                        emblem_col="#f0c040", trim=_hex("#f0c040"))
    out["royal_flag"] = icon(FLAG_ICON, {"a": GOLD[2], "R": _hex("#2c4cb0"), "r": GOLD[3]})
    for b, (_nm, cc, ec, _m, _n) in BANNERS.items():
        out[f"banner_{b}_wave"] = banner_sheet(b)
        out[f"banner_{b}"] = icon(BANNER_ICON, {"g": GOLD[3], "C": _hex(cc), "e": _shift(_hex(cc), 0.8), "E": _hex(ec)})
    for b, (_nm, cc, ec, _m, _n) in BANNERS.items():         # boss flags
        out[f"flag_{b}_wave"] = flag_sheet(cc, emblem=EMBLEMS[b], emblem_col=ec, trim=_shift(_hex(cc), 0.7))
        out[f"flag_{b}"] = icon(FLAG_ICON, {"a": WOOD[2], "R": _hex(cc), "r": _hex(ec)})
    for cid, (_n, col) in COLOURS.items():                  # plain colour banners
        c = _hex(col)
        lite = _shift(c, 1.45) if cid != "black" else (110, 110, 124)
        out[f"banner_{cid}_wave"] = banner_sheet(cloth_col=col, em_col="#%02x%02x%02x" % lite, emblem=DIAMOND)
        out[f"banner_{cid}"] = icon(BANNER_ICON, {"g": GOLD[3], "C": c, "e": _shift(c, 0.8), "E": lite})
    out["white_banner_wave"] = banner_sheet(cloth_col="#eae6da", em_col="#c8c2b0", emblem=DIAMOND, rod="kelp",
                                            edge="#b8b2a0")
    out["white_banner"] = icon(BANNER_ICON, {"g": KELP[2], "C": (234, 230, 218), "e": (200, 196, 182), "E": (180, 174, 160)})
    out["royal_banner_wave"] = banner_sheet(cloth_col="#2c4cb0", em_col="#f0c040", emblem=CROWN)
    out["royal_banner"] = icon(BANNER_ICON, {"g": GOLD[3], "C": _hex("#2c4cb0"), "e": _shift(_hex("#2c4cb0"), 0.8),
                                             "E": _hex("#f0c040")})
    return out


def items():
    its = []
    for cid, (nm, _c) in COLOURS.items():
        its.append(dict(id=f"flag_{cid}", name=f"{nm} Flag", type="furniture", w=3, h=4, wave=FRAMES,
                        sprite=f"assets/items/flag_{cid}_wave.png",
                        desc=f"A {nm.lower()} kelp-cloth flag on a wooden pole, rippling in the current. Place it "
                             f"(3 x 4) on the floor."))
    its.append(dict(id="white_flag", name="White Flag", type="furniture", w=3, h=4, wave=FRAMES,
                    sprite="assets/items/white_flag_wave.png",
                    desc="A plain flag of woven kelp on a kelp-stalk pole. Peace... or surrender. Place it "
                         "(3 x 4) on the floor."))
    its.append(dict(id="royal_flag", name="Royal Flag", type="furniture", w=3, h=4, wave=FRAMES,
                    sprite="assets/items/royal_flag_wave.png",
                    desc="Royal blue trimmed in gold, the Narwhal King's crown stitched on it. Place it "
                         "(3 x 4) on the floor."))
    for b, (nm, _cc, _ec, _m, _n) in BANNERS.items():
        its.append(dict(id=f"banner_{b}", name=nm, type="furniture", w=2, h=3, hang=True, wave=FRAMES,
                        sprite=f"assets/items/banner_{b}_wave.png",
                        desc=f"A gold-edged banner bearing the mark of {BOSS_NAMES[b]}. Hang it (2 x 3) from a "
                             f"ceiling, chain or rope."))
    for b, (nm, _cc, _ec, _m, _n) in BANNERS.items():
        its.append(dict(id=f"flag_{b}", name=nm.replace("Banner", "Flag"), type="furniture", w=3, h=4, wave=FRAMES,
                        sprite=f"assets/items/flag_{b}_wave.png",
                        desc=f"A flag on a wooden pole bearing the mark of {BOSS_NAMES[b]}, rippling in the current. "
                             f"Place it (3 x 4) on the floor."))
    for cid, (nm, _c) in COLOURS.items():
        its.append(dict(id=f"banner_{cid}", name=f"{nm} Banner", type="furniture", w=2, h=3, hang=True, wave=FRAMES,
                        sprite=f"assets/items/banner_{cid}_wave.png",
                        desc=f"A {nm.lower()} kelp-cloth banner with a stitched diamond, swaying in the current. "
                             f"Hang it (2 x 3) from a ceiling, chain or rope."))
    its.append(dict(id="white_banner", name="White Banner", type="furniture", w=2, h=3, hang=True, wave=FRAMES,
                    sprite="assets/items/white_banner_wave.png",
                    desc="A plain banner of woven kelp on a kelp-stalk rod. Hang it (2 x 3) from a ceiling, chain "
                         "or rope."))
    its.append(dict(id="royal_banner", name="Royal Banner", type="furniture", w=2, h=3, hang=True, wave=FRAMES,
                    sprite="assets/items/royal_banner_wave.png",
                    desc="Royal blue edged in gold, the Narwhal King's crown stitched on it. Hang it (2 x 3) from a "
                         "ceiling, chain or rope."))
    return its


def recipes():
    rs = [dict(output=f"flag_{cid}", count=1, inputs=[["kelp_rope", 6], ["wood", 2]], station="loom")
          for cid in COLOURS]
    rs.append(dict(output="white_flag", count=1, inputs=[["kelp_fiber", 10]], station="loom"))
    rs.append(dict(output="royal_flag", count=1, inputs=[["narwhal_crown", 1], ["kelp_rope", 6], ["wood", 2]],
                   station="loom"))
    for b, (_nm, _cc, _ec, mat, n) in BANNERS.items():
        rs.append(dict(output=f"banner_{b}", count=1, inputs=[["kelp_rope", 6], [mat, n]], station="loom"))
    for b, (_nm, _cc, _ec, mat, n) in BANNERS.items():
        rs.append(dict(output=f"flag_{b}", count=1, inputs=[["kelp_rope", 6], ["wood", 2], [mat, n]], station="loom"))
    for cid in COLOURS:
        rs.append(dict(output=f"banner_{cid}", count=1, inputs=[["kelp_rope", 6], ["wood", 1]], station="loom"))
    rs.append(dict(output="white_banner", count=1, inputs=[["kelp_fiber", 10]], station="loom"))
    rs.append(dict(output="royal_banner", count=1, inputs=[["narwhal_crown", 1], ["kelp_rope", 6]], station="loom"))
    return rs
