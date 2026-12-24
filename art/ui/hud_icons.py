"""Status-effect icons and HUD buttons.

  buff_juiced     : 20x20 buff icon (gold rim): a red fish-juice droplet with a rising chevron.
  debuff_seasick  : 20x20 debuff icon (red rim): a queasy green spiral.
  debuff_dark_lure: 20x20 debuff icon (red rim): the violet evil pearl with a slit eye.
  debuff_evil_bind: 20x20 debuff icon (red rim): a pickaxe bound by crossed dark-violet chains.
  debuff_frenzy   : 20x20 debuff icon (red rim): three fish circling with angry red eyes.
  debuff_burst    : 20x20 debuff icon (red rim): a crystal-pink burst star with a launch arrow.
  fishapedia_icon : 24x24 HUD button: a teal-bound book with a fish on its cover.
All drawn 1:1 in UI pixels (the HUD is 640x360). Buffs use a gold rim, debuffs a red one;
the HUD prints the time left under each icon.
"""
from pixelkit import Canvas, ramp
from pixelkit.catalog import write_manifest

EXPORT = {"buff_juiced": "game/assets/ui/buff_juiced.png",
          "debuff_seasick": "game/assets/ui/debuff_seasick.png",
          "debuff_dark_lure": "game/assets/ui/debuff_dark_lure.png",
          "fishapedia_icon": "game/assets/ui/fishapedia_icon.png",
          "buff_snacked": "game/assets/ui/buff_snacked.png",
          "debuff_scalding": "game/assets/ui/debuff_scalding.png",
          "debuff_burned": "game/assets/ui/debuff_burned.png",
          "debuff_vaporising": "game/assets/ui/debuff_vaporising.png",
          "buff_finned": "game/assets/ui/buff_finned.png",
          "debuff_stung": "game/assets/ui/debuff_stung.png",
          "buff_guarded": "game/assets/ui/buff_guarded.png",
          "debuff_angel_sting": "game/assets/ui/debuff_angel_sting.png",
          "debuff_venom": "game/assets/ui/debuff_venom.png",
          "buff_glowing": "game/assets/ui/buff_glowing.png",
          "debuff_sucked": "game/assets/ui/debuff_sucked.png",
          "buff_anti_icing": "game/assets/ui/buff_anti_icing.png",
          "debuff_evil_bind": "game/assets/ui/debuff_evil_bind.png",
          "debuff_inked": "game/assets/ui/debuff_inked.png",
          "debuff_frenzy": "game/assets/ui/debuff_frenzy.png",
          "debuff_burst": "game/assets/ui/debuff_burst.png",
          "buff_dashy": "game/assets/ui/buff_dashy.png",
          "buff_tide_flow": "game/assets/ui/buff_tide_flow.png",
          "buff_regenerating": "game/assets/ui/buff_regenerating.png",
          "buff_toxic": "game/assets/ui/buff_toxic.png"}
REVIEW = list(EXPORT)
W, H = 320, 180


def _frame(good: bool) -> Canvas:
    """Bevelled tile: gold rim for buffs, red rim for debuffs, dark-blue inside."""
    rim = ramp("buff_rim" if good else "debuff_rim", "#d8a838" if good else "#b03438", dark=2, light=2)
    ins = ramp("buff_in", "#1c3456", dark=2, light=1)
    cv = Canvas(20, 20)
    cv.rect(0, 0, 19, 19, rim[0])
    cv.rect(1, 1, 18, 18, rim[2])
    for y in range(2, 18):
        for x in range(2, 18):
            cv.set(x, y, ins[1] if (x + y) % 7 else ins[2])
    cv.line(1, 1, 18, 1, rim[4]); cv.line(1, 1, 1, 18, rim[3])
    cv.line(2, 18, 18, 18, rim[1]); cv.line(18, 2, 18, 18, rim[1])
    return cv


def _stamp(cv: Canvas, rows, pal: dict, ox: int, oy: int) -> None:
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in pal:
                cv.set(x + ox, y + oy, pal[ch])


DROP = [
    "....#....",
    "....#....",
    "...#r#...",
    "...#r#...",
    "..#rrr#..",
    "..#rrr#..",
    ".#rrhrr#.",
    ".#rhrrr#.",
    "#rrhrrrd#",
    "#rrrrrrd#",
    "#rrrrrdd#",
    ".#rrrdd#.",
    "..##d##..",
    "....#....",
]

CHEV = ["..y..", ".yyy.", "yy.yy"]


def buff_juiced():
    cv = _frame(True)
    j = ramp("juice_icon", "#d8303c", dark=2, light=2)
    _stamp(cv, DROP, {"#": j[0], "r": j[2], "h": j[4], "d": j[1]}, 3, 3)
    _stamp(cv, CHEV, {"y": (255, 226, 120)}, 12, 3)
    _stamp(cv, CHEV, {"y": (220, 170, 70)}, 12, 7)
    return cv


SPIRAL = [
    "...ggggg...",
    "..g.....g..",
    ".g..ggg..g.",
    "g..g...g..g",
    "g.g..g..g.g",
    "g.g.g.g.g.g",
    "g.g..gg.g.g",
    "g..g....g..",
    ".g..gggg...",
    "..g......g.",
    "...gggggg..",
]


def debuff_seasick():
    cv = _frame(False)
    g = ramp("sick_icon", "#7ccc4c", dark=2, light=2)
    _stamp(cv, SPIRAL, {"g": g[3]}, 4, 3)
    for x, y in [(9, 8), (10, 9), (8, 10)]:
        cv.set(x, y, g[4])
    # little bubbles of nausea
    cv.set(15, 15, g[2]); cv.set(16, 14, g[1]); cv.set(4, 16, g[2])
    return cv


PEARL = [
    "....####....",
    "..##pppp##..",
    ".#pphhpppp#.",
    ".#phhpppppd#",
    "#pppppppppd#",
    "#ppyyyyyypd#",
    "#pyyekeyypd#",
    "#ppyyyyyypd#",
    ".#pppppppdd#",
    ".#ppppppdd#.",
    "..##dddd##..",
    "....####....",
]


def debuff_dark_lure():
    cv = _frame(False)
    p = ramp("lure_icon", "#8a3cc8", dark=2, light=2)
    _stamp(cv, PEARL, {"#": p[0], "p": p[2], "h": p[4], "d": p[1],
                       "y": (240, 200, 90), "e": (120, 20, 30), "k": (20, 6, 16)}, 4, 4)
    # wisps drifting off it
    for x, y in [(3, 3), (16, 4), (15, 15), (3, 15), (16, 10)]:
        cv.set(x, y, p[3])
    return cv


FISH = [
    "....#####.....##",
    "..##ffffl#...#f#",
    ".#fffffffl#.#ff#",
    "#feffffffff#fff#",
    "#ffffffffffffff#",
    ".#ffffffffd#.#f#",
    "..##fffdd##...##",
    "....#####.......",
]


def fishapedia_icon():
    """Thick book seen from the front: teal leather cover, gold corners, page block on the right."""
    cov = ramp("book_cov", "#1f8a8c", dark=2, light=2)
    pg = ramp("book_pg", "#e8dcc0", dark=1, light=1)
    au = (240, 196, 84)
    cv = Canvas(24, 24)
    # page block (visible on the right / bottom edge)
    cv.rect(3, 2, 22, 22, cov[0])
    for y in range(3, 22):
        cv.set(21, y, pg[1] if y % 2 else pg[0])
    for x in range(4, 21):
        cv.set(x, 21, pg[1] if x % 2 else pg[0])
    # cover
    for y in range(2, 21):
        for x in range(2, 21):
            cv.set(x, y, cov[2])
    cv.rect(1, 1, 20, 20, cov[0], fill=False)
    cv.line(2, 2, 19, 2, cov[4]); cv.line(2, 2, 2, 19, cov[3])
    cv.line(4, 2, 4, 19, cov[1])                          # spine crease
    cv.line(3, 2, 3, 19, cov[3])
    # gold corners + title band
    for (x, y) in [(18, 2), (19, 2), (19, 3), (18, 19), (19, 19), (19, 18)]:
        cv.set(x, y, au)
    cv.line(7, 15, 17, 15, au); cv.line(8, 17, 16, 17, (200, 150, 60))
    # fish emblem
    f = ramp("book_fish", "#f0b048", dark=1, light=2)
    _stamp(cv, FISH, {"#": f[0], "f": f[2], "l": f[3], "d": f[1], "e": (24, 18, 30)}, 4, 5)
    return cv


SNACK = [
    "..........cc",
    ".........c.c",
    "...####.cc..",
    ".##ffff#c...",
    "#fhffffff#..",
    "#ffffffff#..",
    "#ffffffdf#..",
    ".#fffddf#...",
    "..######....",
    ".c..........",
    "c...........",
]
FLAME = [
    ".....o.....",
    "....oo.....",
    "....ooo..o.",
    "...ooyo.oo.",
    "..ooyyoooo.",
    "..oyyyyyoo.",
    ".ooyywyyyo.",
    ".oyywwwyyo.",
    ".oyywwwyyo.",
    "..oyywyyo..",
    "...ooooo...",
]
DROPLET = [
    "...#...",
    "..#w#..",
    ".#www#.",
    "#wwwww#",
    "#wwwhw#",
    ".#www#.",
    "..###..",
]


def buff_snacked():
    cv = _frame(True)
    f = ramp("snack_icon", "#c8843c", dark=2, light=2)
    _stamp(cv, SNACK, {"#": f[0], "f": f[2], "h": f[4], "d": f[1], "c": (138, 90, 58)}, 4, 4)
    _stamp(cv, CHEV, {"y": (255, 226, 120)}, 12, 13)
    return cv


def debuff_scalding():
    """Scalding water: an orange-hot droplet with steam wisps."""
    cv = _frame(False)
    o = ramp("scald_icon", "#f07828", dark=2, light=2)
    _stamp(cv, DROPLET, {"#": o[0], "w": o[2], "h": o[4]}, 6, 9)
    for x, y in [(6, 3), (7, 4), (6, 5), (7, 6), (11, 3), (12, 4), (11, 5), (12, 6)]:
        cv.set(x, y, (220, 230, 240))
    return cv


def debuff_burned():
    cv = _frame(False)
    _stamp(cv, FLAME, {"o": (220, 80, 30), "y": (255, 170, 50), "w": (255, 240, 170)}, 4, 4)
    return cv


def debuff_vaporising():
    """Vaporising: a white-hot core boiling away into steam."""
    cv = _frame(False)
    _stamp(cv, FLAME, {"o": (255, 120, 40), "y": (255, 220, 120), "w": (255, 255, 255)}, 4, 6)
    for x, y in [(3, 3), (5, 2), (9, 3), (12, 2), (15, 3), (16, 5), (4, 5)]:
        cv.set(x, y, (230, 236, 244))
    return cv


FIN = [
    ".....#....",
    "....#f#...",
    "....#ff#..",
    "...#fffh#.",
    "..#fffffh#",
    ".#ffffffff",
    "##########",
]


def buff_finned():
    """Finned: a grey shark fin cutting through blue water, with a rising chevron."""
    cv = _frame(True)
    f = ramp("fin_icon", "#8a96a2", dark=2, light=2)
    w = ramp("fin_water", "#2c8ce0", dark=1, light=2)
    _stamp(cv, FIN, {"#": f[0], "f": f[2], "h": f[4]}, 2, 5)
    for x in range(2, 14):
        cv.set(x, 12, w[2] if x % 3 else w[3])
        cv.set(x, 13, w[1])
    _stamp(cv, CHEV, {"y": (255, 226, 120)}, 13, 3)
    return cv


def debuff_stung():
    """Stung: a pale ghostly barb sunk in, with a sickly cyan welt pulsing round it."""
    cv = _frame(False)
    g = ramp("sting_icon", "#7ee8d0", dark=2, light=2)
    for (x, y) in [(5, 14), (6, 13), (7, 12), (8, 11), (9, 10), (10, 9), (11, 8), (12, 7), (13, 6), (14, 5)]:
        cv.set(x, y, g[3])
        cv.set(x + 1, y + 1, g[1])
    cv.set(14, 4, (240, 255, 250)); cv.set(15, 4, g[4]); cv.set(15, 5, g[2])          # barb tip
    for (x, y) in [(4, 12), (3, 14), (5, 16), (7, 16), (8, 14), (3, 11), (9, 16)]:     # the welt
        cv.set(x, y, g[2] if (x + y) % 2 else g[0])
    return cv


def debuff_angel_sting():
    """Stung Cold: a little sea angel (wing lobes, orange gut) over pale-blue frost streaks."""
    cv = _frame(False)
    ice = ramp("angel_icon", "#a8dcff", dark=2, light=2)
    for (x, y) in [(3, 15), (4, 14), (5, 15), (14, 15), (15, 14), (16, 15), (6, 16), (13, 16)]:   # frost
        cv.set(x, y, ice[1])
    for y in range(6, 14):                                                   # clear body
        cv.set(9, y, ice[3]); cv.set(10, y, ice[2])
    cv.set(9, 5, ice[4]); cv.set(10, 5, ice[3])
    for (x, y) in [(8, 7), (7, 6), (6, 5), (5, 4), (11, 7), (12, 6), (13, 5), (14, 4), (6, 4), (13, 4), (7, 5), (12, 5)]:
        cv.set(x, y, ice[3])                                                 # wing lobes
    cv.set(9, 9, (255, 150, 60)); cv.set(10, 9, (240, 120, 50)); cv.set(9, 10, (230, 110, 50))   # orange gut
    return cv


SHELL = [
    "...aaaaaa...",
    "..abcbcbca..",
    ".abcbcbcbca.",
    ".acacacacaa.",
    "abcbcbcbcbca",
    "abbbbbbbbbba",
    ".a.a.a.a.a..",
]


def buff_guarded():
    """Guarded: a curled isopod shell plate with a pale shield glint."""
    cv = _frame(True)
    r = ramp("guard_icon", "#a49cb4", dark=2, light=2)
    _stamp(cv, SHELL, {"a": r[0], "b": r[2], "c": r[4]}, 4, 7)
    for (x, y) in [(10, 3), (9, 4), (11, 4), (10, 5)]:
        cv.set(x, y, (230, 240, 255))
    return cv


def debuff_venom():
    """Venom: a stonefish's dorsal spine dripping sickly green venom."""
    cv = _frame(False)
    sp = ramp("venom_spine", "#9a8c74", dark=2, light=2)
    vg = ramp("venom_drop", "#8ee05a", dark=2, light=2)
    for i, (x, y) in enumerate([(4, 15), (5, 14), (6, 12), (7, 11), (8, 9), (9, 8), (10, 6), (11, 5), (12, 3)]):
        cv.set(x, y, sp[3] if i % 2 else sp[2])
        cv.set(x + 1, y + 1, sp[1])
    cv.set(12, 2, (250, 245, 230))
    for (x, y, k) in [(13, 6, 3), (13, 7, 2), (14, 9, 3), (14, 10, 2), (14, 11, 1), (12, 13, 3), (12, 14, 2)]:
        cv.set(x, y, vg[k])
    return cv


def buff_glowing():
    """Glowing: a bright bulb of biog light with rays."""
    cv = _frame(True)
    g = ramp("glow_icon", "#9ef0ff", dark=2, light=2)
    for y in range(6, 14):
        for x in range(6, 14):
            d = ((x - 9.5) ** 2 + (y - 9.5) ** 2) ** 0.5
            if d < 3.9:
                cv.set(x, y, g[4] if d < 1.6 else (g[3] if d < 2.8 else g[2]))
    for (x0, y0, x1, y1) in [(9, 2, 9, 4), (10, 2, 10, 4), (9, 15, 9, 17), (10, 15, 10, 17), (2, 9, 4, 9), (2, 10, 4, 10),
                             (15, 9, 17, 9), (15, 10, 17, 10), (4, 4, 5, 5), (15, 4, 14, 5), (4, 15, 5, 14), (15, 15, 14, 14)]:
        cv.line(x0, y0, x1, y1, g[3])
    return cv


def debuff_sucked():
    """Sucked: a little brown cookie cutter shark clamped onto a round bite mark."""
    cv = _frame(False)
    b = ramp("cutter_icon", "#8a6248", dark=2, light=2)
    for y in range(12, 17):                                                  # the bite mark
        for x in range(10, 16):
            d = ((x - 12.5) ** 2 + (y - 14) ** 2) ** 0.5
            if 1.6 < d < 2.8:
                cv.set(x, y, (200, 60, 60) if (x + y) % 2 else (150, 40, 45))
    for x in range(3, 13):                                                   # cigar body
        t = (x - 3) / 9
        hh = 1 if x < 5 else 2
        for y in range(8 - hh, 9 + hh):
            cv.set(x, y + int(t * 3), b[3] if y < 8 else b[1])
    cv.set(2, 5, b[2]); cv.set(2, 9, b[2]); cv.set(3, 6, b[2]); cv.set(3, 8, b[2])   # tail
    cv.set(7, 5, b[3]); cv.set(8, 4, b[2])                                   # dorsal
    cv.set(11, 9, (220, 255, 210)); cv.set(12, 11, b[0]); cv.set(13, 12, b[0])        # glowing eye, jaw
    return cv


def buff_anti_icing():
    """Anti-Icing: an ice-blue juice drop beside a crossed-out snowflake."""
    cv = _frame(True)
    j = ramp("antiice_icon", "#6fd6ff", dark=2, light=2)
    _stamp(cv, DROP, {"#": j[0], "r": j[2], "h": j[4], "d": j[1]}, 3, 3)
    w = (230, 245, 255)
    for i in range(-2, 3):                                                   # snowflake
        cv.set(14 + i, 13, w); cv.set(14, 13 + i, w)
    for i in (-2, 2):
        cv.set(14 + i, 13 + i, w); cv.set(14 + i, 13 - i, w)
    for i in range(-3, 4):                                                   # red cross-out
        cv.set(14 + i, 13 + i, (230, 70, 60))
    return cv


def debuff_evil_bind():
    """Evil Bind: a pickaxe locked in place by two crossed dark-violet chains."""
    cv = _frame(False)
    wood = ramp("bind_wood", "#8a5a34", dark=2, light=1)
    iron = ramp("bind_iron", "#9aa8b8", dark=2, light=2)
    ch = ramp("bind_chain", "#6a2a8a", dark=2, light=2)
    for i in range(10):                                                      # handle, lower left to upper right
        cv.set(5 + i, 15 - i, wood[2]); cv.set(5 + i, 16 - i, wood[0])
    for x in range(7, 17):                                                   # the curved pick head
        y = 4 + int(((x - 12) / 5.0) ** 2 * 3)
        cv.set(x, y, iron[3]); cv.set(x, y + 1, iron[1])
    cv.set(6, 8, iron[0]); cv.set(17, 8, iron[0])
    links = [(3, 3), (5, 5), (7, 7), (9, 9), (11, 11), (13, 13), (15, 15),   # two chains crossing
             (15, 3), (13, 5), (11, 7), (7, 11), (5, 13), (3, 15)]
    for x, y in links:
        cv.set(x, y, ch[3]); cv.set(x + 1, y, ch[1]); cv.set(x, y + 1, ch[1]); cv.set(x + 1, y + 1, ch[0])
    cv.set(9, 8, (230, 60, 70)); cv.set(10, 9, (230, 60, 70))               # a red glint where they lock
    return cv


def debuff_inked():
    """Inked: a little glow (a pale light with rays) drowned under a splat of dark-red squid
    ink, drips running down."""
    cv = _frame(False)
    for (x, y) in ((6, 3), (6, 4), (3, 6), (4, 6), (8, 6), (9, 6), (6, 8), (6, 9), (4, 4), (8, 4)):
        cv.set(x, y, (255, 236, 150))                                     # the light's rays
    for y in range(5, 8):
        for x in range(5, 8):
            cv.set(x, y, (255, 250, 210))
    ink, hi = (52, 10, 24), (110, 24, 44)
    for y in range(4, 17):                                                # the ink splat over it
        for x in range(4, 17):
            d = ((x - 10.5) ** 2 + (y - 10) ** 2) ** 0.5
            wob = 0.9 * ((x * 7 + y * 3) % 5) / 4
            if d < 4.6 + wob:
                cv.set(x, y, hi if d < 2.0 and x < 11 and y < 10 else ink)
    for (x, y0, n) in ((8, 14, 3), (12, 14, 4), (15, 12, 3)):             # drips
        for k in range(n):
            if y0 + k < 18:
                cv.set(x, y0 + k, ink)
    for (x, y) in ((4, 13), (16, 6), (14, 4)):                            # flecks
        cv.set(x, y, ink)
    return cv


FRENZY_FISH = [
    "..ff...",
    ".ffff.f",
    "fefffff",
    ".ffff.f",
    "..ff...",
]


def debuff_frenzy():
    """Frenzy: three fish chasing round in a ring, eyes red, with swirl lines."""
    cv = _frame(False)
    f = ramp("frenzy_fish", "#e8a05c", dark=2, light=2)
    sw = ramp("frenzy_swirl", "#e05048", dark=2, light=1)
    import math
    for i in range(16):                                   # the swirl the school chases round
        a = i / 16 * math.tau
        cv.set(int(round(10 + math.cos(a) * 6)), int(round(10 + math.sin(a) * 6)), sw[1] if i % 2 else sw[2])
    for (x, y, flip) in [(3, 3, False), (10, 13, True), (12, 6, True)]:
        for yy, row in enumerate(FRENZY_FISH):
            for xx, ch in enumerate(row):
                px = x + (6 - xx if flip else xx)
                if ch == "f":
                    cv.set(px, y + yy, f[3] if yy < 2 else f[2])
                elif ch == "e":
                    cv.set(px, y + yy, (255, 60, 50))
    return cv


def debuff_burst():
    """Burst!: a pink-white resonance star with an arrow shooting out of it."""
    cv = _frame(False)
    c = ramp("burst_icon", "#f088d8", dark=2, light=2)
    for i in range(-5, 6):                                # the star: long cross + short diagonals
        cv.set(8 + i, 11, c[3] if abs(i) > 2 else c[4]); cv.set(8, 11 + i, c[3] if abs(i) > 2 else c[4])
    for i in range(-3, 4):
        cv.set(8 + i, 11 + i, c[2]); cv.set(8 + i, 11 - i, c[2])
    cv.set(8, 11, (255, 255, 255)); cv.set(7, 11, c[4]); cv.set(9, 11, c[4]); cv.set(8, 10, c[4]); cv.set(8, 12, c[4])
    w = (255, 245, 250)
    for i in range(6):                                    # the arrow, up and to the right
        cv.set(11 + i, 8 - i, w)
    for (x, y) in [(16, 3), (15, 3), (14, 3), (16, 4), (16, 5)]:
        cv.set(x, y, w)
    return cv


def buff_dashy():
    """Dashing (Dash Potion): a white-blue dart with three speed streaks behind it."""
    cv = _frame(True)
    c = ramp("dash_icon", "#5cc8ff", dark=2, light=2)
    for i, (y, ln) in enumerate(((5, 5), (8, 7), (11, 5))):
        for x in range(2, 2 + ln):
            cv.set(x, y, c[1] if x < 2 + ln // 2 else c[2])
    _stamp(cv, [".h..", ".hh.", "hhhh", ".hh.", ".h.."], {"h": c[4]}, 9, 6)
    _stamp(cv, CHEV, {"y": (255, 226, 120)}, 13, 3)
    return cv


def buff_tide_flow():
    """Tide Flow (Tide Regen Potion): a sea-green tide orb with a curling wave and an up chevron."""
    cv = _frame(True)
    c = ramp("tide_flow_icon", "#38d8c8", dark=2, light=2)
    for y in range(3, 15):
        for x in range(3, 15):
            d = ((x - 8.5) ** 2 + (y - 9.0) ** 2) ** 0.5
            if d < 5.6:
                cv.set(x, y, c[1] if y > 10 else (c[2] if d > 3.6 else c[3]))
    _stamp(cv, ["..hh..", ".h..h.", "h....h"], {"h": c[4]}, 6, 8)
    _stamp(cv, CHEV, {"y": (255, 226, 120)}, 13, 3)
    return cv


def buff_regenerating():
    """Regenerating (Regeneration Potion): a red heart with a green plus and an up chevron."""
    cv = _frame(True)
    h = ramp("regen_icon", "#e83a56", dark=2, light=2)
    g = ramp("regen_plus", "#5ce87a", dark=1, light=2)
    heart = [".hh.hh.", "hhhhhhh", "hhHhhhh", "hhhhhhh", ".hhhhh.", "..hhh..", "...h..."]
    _stamp(cv, heart, {"h": h[2], "H": h[4]}, 3, 6)
    _stamp(cv, [".p.", "ppp", ".p."], {"p": g[3]}, 10, 10)
    _stamp(cv, CHEV, {"y": (255, 226, 120)}, 13, 3)
    return cv


def buff_toxic():
    """Toxic (Poison Potion): a green venom drop on a banded quill, with an up chevron."""
    cv = _frame(True)
    g = ramp("toxic_icon", "#6ad83a", dark=2, light=2)
    q = ramp("toxic_quill", "#e8d8c8", dark=2, light=1)
    for i in range(9):                                   # the quill, diagonal, banded red / cream
        x, y = 4 + i, 14 - i
        cv.set(x, y, (200, 60, 50, 255) if i % 3 == 1 else q[2])
    _stamp(cv, DROP, {"#": g[0], "r": g[2], "h": g[4], "d": g[1]}, 3, 4)
    _stamp(cv, CHEV, {"y": (255, 226, 120)}, 13, 3)
    return cv


def build():
    write_manifest("assets/ui/hud_icons.json", [
        {"name": "buff_juiced", "category": "ui", "file": "assets/ui/buff_juiced.png",
         "desc": "Juiced buff (from Fish Juice): +15% swim speed, double regen and +5% damage for 30 s. Gold rim = buff."},
        {"name": "debuff_seasick", "category": "ui", "file": "assets/ui/debuff_seasick.png",
         "desc": "Sea Sick debuff: follows a Fish Juice for 60 s; you can't drink another until it wears off."},
        {"name": "debuff_dark_lure", "category": "ui", "file": "assets/ui/debuff_dark_lure.png",
         "desc": "Dark Lure debuff: shown while the Evil Pearl is held; creatures notice you from twice as far and even passive ones attack."},
        {"name": "fishapedia_icon", "category": "ui", "file": "assets/ui/fishapedia_icon.png",
         "desc": "Fishapedia button (top of the HUD, or B): opens the bestiary of every creature you have encountered."},
        {"name": "buff_snacked", "category": "ui", "file": "assets/ui/buff_snacked.png",
         "desc": "Snacked buff (from a Fish Snack, 5 min): +10% attack speed, damage and regen, +5% speed and everything else."},
        {"name": "debuff_scalding", "category": "ui", "file": "assets/ui/debuff_scalding.png",
         "desc": "Scalding debuff: in the superheated water around a vent; damage grows the closer you are."},
        {"name": "debuff_burned", "category": "ui", "file": "assets/ui/debuff_burned.png",
         "desc": "Burned debuff: touched vent magma; burns for 5 s."},
        {"name": "debuff_vaporising", "category": "ui", "file": "assets/ui/debuff_vaporising.png",
         "desc": "Vaporising debuff: inside a vent opening, 25 damage per second."},
        {"name": "buff_finned", "category": "ui", "file": "assets/ui/buff_finned.png",
         "desc": "Finned buff (from a Fin Potion, 5 min): +20% swim speed; creatures notice you from 10% further away."},
        {"name": "debuff_stung", "category": "ui", "file": "assets/ui/debuff_stung.png",
         "desc": "Stung debuff: a ghost eel's sting; 3 damage per second for 6 s."},
        {"name": "buff_guarded", "category": "ui", "file": "assets/ui/buff_guarded.png",
         "desc": "Guarded buff (full isopod armour set): for 2 s after you are hit you take 50% less damage."},
        {"name": "debuff_angel_sting", "category": "ui", "file": "assets/ui/debuff_angel_sting.png",
         "desc": "Stung Cold debuff: a sea angel's sting (10% chance per touch); 50% slower for 1 s."},
        {"name": "debuff_venom", "category": "ui", "file": "assets/ui/debuff_venom.png",
         "desc": "Venom debuff: a stonefish's lunging sting; 3 damage per second for 4 s."},
        {"name": "buff_glowing", "category": "ui", "file": "assets/ui/buff_glowing.png",
         "desc": "Glowing buff (from Glow Juice, 5 min): your light shines twice as far."},
        {"name": "debuff_sucked", "category": "ui", "file": "assets/ui/debuff_sucked.png",
         "desc": "Sucked debuff: a cookie cutter shark is stuck to you (10 s); you deal 20% less damage."},
        {"name": "buff_anti_icing", "category": "ui", "file": "assets/ui/buff_anti_icing.png",
         "desc": "Anti-Icing buff (from Anti-Icing Juice, 8 min): immune to the Arctic's cold."},
        {"name": "debuff_evil_bind", "category": "ui", "file": "assets/ui/debuff_evil_bind.png",
         "desc": "Evil Bind debuff: held while a boss fight is on; you can't place, mine or break any blocks."},
        {"name": "debuff_inked", "category": "ui", "file": "assets/ui/debuff_inked.png",
         "desc": "Inked debuff: caught in a strawberry squid's ink; all your glow is snuffed out for 3 s."},
        {"name": "debuff_frenzy", "category": "ui", "file": "assets/ui/debuff_frenzy.png",
         "desc": "Frenzy debuff (Frenzying Potion, 5 min): creatures spawn about 50% more (higher caps, looser crowding)."},
        {"name": "debuff_burst", "category": "ui", "file": "assets/ui/debuff_burst.png",
         "desc": "Burst! debuff (Burst Statue, 1 s): launched by resonance; you can't swim, attack or use items."},
        {"name": "buff_dashy", "category": "ui", "file": "assets/ui/buff_dashy.png",
         "desc": "Dashing buff (Dash Potion, 5 min): dashes recharge 20% sooner, go 25% further and 30% faster."},
        {"name": "buff_tide_flow", "category": "ui", "file": "assets/ui/buff_tide_flow.png",
         "desc": "Tide Flow buff (Tide Regen Potion, 5 min): your tide refills 20% faster."},
        {"name": "buff_regenerating", "category": "ui", "file": "assets/ui/buff_regenerating.png",
         "desc": "Regenerating buff (Regeneration Potion, 5 min): +0.7 life per second."},
        {"name": "buff_toxic", "category": "ui", "file": "assets/ui/buff_toxic.png",
         "desc": "Toxic buff (Poison Potion, 5 min): anything that touches you is poisoned, 5 damage a second for 10 s."}])
    return {k: globals()[k]() for k in EXPORT}
