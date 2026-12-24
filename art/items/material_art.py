"""Material icons, every one redrawn (imported by items.py; overrides the older icons).

Each icon is a hand-drawn part mask (up to 14 x 14) shaded per part like tool_art.py (lit top-left
edges, shaded bottom-right, highlight corner). A part maps to (ramp, shift[, glow]): shift moves it
along its ramp (+1 lighter: the top face of an ingot, -1 darker: its side). Fixed glyphs paint one
exact colour (shine, pupils, sparks) after shading. Bars share one ingot shape.
"""
from pixelkit import Canvas, ramp

# ---- ramps ----------------------------------------------------------------------------------------
BARK = ramp("mat2_bark", "#5e3e2a", dark=3, light=2)
GRAIN = ramp("mat2_grain", "#b08a5a", dark=3, light=2)
MOSS = ramp("mat2_moss", "#4e7a3a", dark=2, light=2)
IRON = ramp("mat2_iron", "#8c98a4", dark=3, light=2)
GOLD = ramp("mat2_gold", "#f2b632", dark=3, light=2)
TI = ramp("mat2_ti", "#5a86b8", dark=3, light=2)
JUL = ramp("mat2_jul", "#e06ac0", dark=3, light=2)
JULW = ramp("mat2_julw", "#f4d8ec", dark=3, light=1)
ALGAE = ramp("mat2_algae", "#4c9a3a", dark=3, light=2)
CUKE = ramp("mat2_cuke", "#8a5a3c", dark=3, light=2)
CUKEB = ramp("mat2_cuke_bump", "#d8a070", dark=2, light=1)
GLOOP = ramp("mat2_gloop", "#e8a0b0", dark=3, light=2)
SOUL = ramp("mat2_soul", "#9ae8e0", dark=3, light=2)
SULF = ramp("mat2_sulphur", "#e0c838", dark=3, light=2)
POUCH = ramp("mat2_pouch", "#8a7058", dark=3, light=2)
POWDER = ramp("mat2_powder", "#3a3a42", dark=2, light=2)
STRING = ramp("mat2_string", "#c9a86a", dark=2, light=2)
SPINE = ramp("mat2_spine", "#7a3a8a", dark=3, light=2)
ISO = ramp("mat2_iso", "#a49cb4", dark=3, light=2)
FIN = ramp("mat2_fin", "#7c8894", dark=3, light=2)
FINB = ramp("mat2_fin_belly", "#d0d8e0", dark=2, light=1)
FLESH = ramp("mat2_flesh", "#c8505a", dark=2, light=2)
MUSSEL = ramp("mat2_mussel", "#34406a", dark=2, light=3)
NACRE = ramp("mat2_nacre", "#c8d8f0", dark=2, light=1)
KELP = ramp("mat2_kelp", "#5c9a3a", dark=3, light=2)
BAND = ramp("mat2_band", "#c9a86a", dark=2, light=2)
CORAL = ramp("mat2_coral", "#c2629e", dark=3, light=2)
POLYP = ramp("mat2_polyp", "#f6c8de", dark=1, light=1)
BIOG = ramp("mat2_biog", "#5ff0c8", dark=3, light=2)
GUTS = ramp("mat2_guts", "#c0485a", dark=3, light=2)
GUTS2 = ramp("mat2_guts2", "#e88a8a", dark=2, light=2)
CRAB = ramp("mat2_crab", "#8a4e2c", dark=3, light=2)
CRABRED = ramp("mat2_crabred", "#c4483a", dark=3, light=2)
MEAT = ramp("mat2_meat", "#f0d4c8", dark=3, light=1)
SCALE = ramp("mat2_scale", "#3ab0c8", dark=3, light=2)
SCALEP = ramp("mat2_scale_purple", "#8a6ad8", dark=3, light=2)
GPEARL = ramp("mat2_gpearl", "#b8a8f0", dark=3, light=2)
GHOSTC = ramp("mat2_ghostcore", "#9af0ff", dark=2, light=2)
HOLLOW = ramp("mat2_hollow", "#2a2448", dark=1, light=2)
RAY = ramp("mat2_ray", "#2e4a72", dark=3, light=2)
RAYB = ramp("mat2_ray_belly", "#c8d8e8", dark=2, light=1)
FURY = ramp("mat2_fury", "#e04a7a", dark=3, light=2)
SEED = ramp("mat2_seed", "#7a5a34", dark=3, light=2)
BONE = ramp("mat2_bone", "#e6dcc4", dark=3, light=1)
ICEF = ramp("mat2_antifreeze", "#8ee0ff", dark=3, light=2)
GLASS = ramp("mat2_glass", "#b8e0ec", dark=3, light=1)
CORK = ramp("mat2_cork", "#a07a4a", dark=2, light=2)
SPONGE = ramp("mat2_sponge", "#e8c838", dark=3, light=2)
PEARL = ramp("mat2_pearl", "#f0ecf8", dark=3, light=1)
INK = ramp("mat2_ink", "#5a2030", dark=2, light=2)
INKB = ramp("mat2_inkblack", "#201828", dark=1, light=2)
ROE = ramp("mat2_roe", "#f08a30", dark=3, light=2)
VITALW = ramp("mat2_vital_pearl", "#c8243c", dark=3, light=2)
HEARTR = ramp("mat2_vital_heart", "#f4eef2", dark=2, light=1)
ROE_ORANGE = ramp("mat2_starfish", "#ff6a32", dark=3, light=2)
SEAL = ramp("mat2_sealeather", "#2e5e66", dark=3, light=2)
STITCH = ramp("mat2_stitch", "#d8c890", dark=1, light=1)
EYEW = ramp("mat2_eye_white", "#e8e4d8", dark=3, light=1)
IRIS = ramp("mat2_iris", "#d8b040", dark=3, light=2)
BOLT = ramp("mat2_bolt", "#5ce8ff", dark=3, light=2)
FUR = ramp("mat2_fur", "#e4e8f0", dark=3, light=1)
FRUIT = ramp("mat2_fruit", "#d83a3a", dark=3, light=2)
LEAF = ramp("mat2_leaf", "#4e9a3a", dark=3, light=2)
TURTLE = ramp("mat2_turtle", "#4e9a4a", dark=3, light=2)
OCHRE = ramp("mat2_ochre", "#b08a3a", dark=3, light=2)

WHITE = (255, 255, 255, 255)
SHINE = (255, 255, 255, 220)
BLACK = (16, 14, 24, 255)


def draw(rows, parts, fixed=None):
    """rows: mask strings; parts: char -> (ramp, shift[, glow]); fixed: char -> (colour[, glow])."""
    fixed = fixed or {}
    h, w = len(rows), max(len(r) for r in rows)
    grid = {(x, y): ch for y, r in enumerate(rows) for x, ch in enumerate(r) if ch != "."}
    cv = Canvas(w, h)

    def part_of(ch):                                 # fixed glyphs belong to the part they sit on
        return ch
    for (x, y), ch in grid.items():
        if ch in fixed:
            continue
        rmp, shift = parts[ch][0], parts[ch][1]
        glow = parts[ch][2] if len(parts[ch]) > 2 else None
        r = [rmp[round(i * (len(rmp) - 1) / 5)] for i in range(6)]
        same = lambda dx, dy: grid.get((x + dx, y + dy)) in (ch,) or grid.get((x + dx, y + dy)) in fixed
        up, left, down, right = same(0, -1), same(-1, 0), same(0, 1), same(1, 0)
        lit, dark = (not up) + (not left), (not down) + (not right)
        if lit and not dark:
            i = 5 if lit == 2 else 4
        elif dark and not lit:
            i = 1 if dark == 2 else 2
        elif lit and dark:
            i = 4 if lit > dark else (2 if dark > lit else 3)
        else:
            i = 3
        cv.set(x, y, r[max(0, min(5, i + shift))], emit=glow)
    for (x, y), ch in grid.items():
        if ch in fixed:
            f = fixed[ch]
            cv.set(x, y, f[0], emit=f[1] if len(f) > 1 else None)
    return cv


INGOT = [
    "..............",
    "..............",
    "..............",
    "....tttttttt..",
    "...ttttttttts.",
    "..tttttttttss.",
    ".ffffffffffss.",
    ".ffffffffffs..",
    ".fffffffffs...",
    "..............",
]


def ingot(rmp, extra=None, glow=None):
    rows = [r for r in INGOT]
    fixed = {"*": (SHINE,)}
    if extra:
        rows = [("".join(extra[y][x] if extra[y][x] != " " else rows[y][x] for x in range(len(rows[y]))))
                for y in range(len(rows))]
        fixed.update({"o": (rmp[5],), "c": ((92, 232, 255, 255), 0.7)})
    return draw(rows, {"t": (rmp, 1, glow), "f": (rmp, 0, glow), "s": (rmp, -2, glow)}, fixed)


def materials():
    m = {}
    m["wood"] = draw([
        "..............",
        "........eee...",
        ".......eEEEe..",
        "......beEoEe..",
        ".....bbeEEEe..",
        "....bbbbeee...",
        "...bbmbbbb....",
        "..bbbbbmb.....",
        ".bbmbbbb......",
        ".bbbbbb.......",
        "..bbbb........",
    ], {"b": (BARK, 0), "m": (MOSS, 0), "e": (GRAIN, -1), "E": (GRAIN, 0), "o": (GRAIN, -2)})
    m["iron_bar"] = ingot(IRON, [
        "              ",
        "              ",
        "              ",
        "     *        ",
        "    **        ",
        "              ",
        "              ",
        "              ",
        "              ",
        "              ",
    ])
    m["gold_bar"] = ingot(GOLD, [
        "              ",
        "              ",
        "              ",
        "     **       ",
        "    **   *    ",
        "              ",
        "              ",
        "              ",
        "              ",
        "              ",
    ])
    m["titanium_bar"] = ingot(TI, [
        "              ",
        "              ",
        "              ",
        "     *        ",
        "              ",
        "              ",
        "  o       o   ",
        "   cccccc     ",
        "  o      o    ",
        "              ",
    ])
    m["julium_bar"] = ingot(JUL, [
        "              ",
        "              ",
        "              ",
        "     *   *    ",
        "    *   *     ",
        "              ",
        "    o   o     ",
        "   o   o      ",
        "              ",
        "              ",
    ], glow=0.4)
    m["algae"] = draw([
        "..............",
        ".....a..a.....",
        "....aa.aaa....",
        "...aAaaaAaa...",
        "..aaAAaaAAaa..",
        "..aAAaaaaAAa..",
        ".aaAaaAAaaAaa.",
        ".aAaaAAAAaaAa.",
        "..aaAAaaAAaa..",
        "...aaa..aaa...",
        "....a....a....",
        ".........*....",
    ], {"a": (ALGAE, -1), "A": (ALGAE, 1)}, {"*": ((140, 220, 160, 200),)})
    m["cucumber"] = draw([
        "..............",
        "..............",
        "...ccbcc......",
        "..cccccbcc....",
        ".cbcccccccbc..",
        ".ccccbcccccccc",
        "..cccccccbccc.",
        "...ccbcccccc..",
        ".....cccbc....",
        "..f.f.f.f.f...",
    ], {"c": (CUKE, 0), "b": (CUKEB, 0), "f": (CUKEB, -1)})
    m["gloop"] = draw([
        "..............",
        "..............",
        ".....gggg.....",
        "...gggggggg...",
        "..gg**gggggg..",
        "..g*ggggggggg.",
        ".gggggggggggg.",
        ".ggggggggggggg",
        "..gggggggggg..",
        "....gg..ggg...",
        ".........g....",
    ], {"g": (GLOOP, 0)}, {"*": (SHINE,)})
    m["fish_soul"] = draw([
        "..............",
        "..............",
        "....ssss......",
        "..ssssssss..w.",
        ".ssEssssssswww",
        ".sssssssssssww",
        "..ssssssss..w.",
        "....ssss....w.",
        "......w..w....",
        "........w.....",
    ], {"s": (SOUL, 0, 0.8), "w": (SOUL, 1, 0.5)}, {"E": (BLACK,)})
    m["sulphur"] = draw([
        "..............",
        "......y.......",
        ".....yY.......",
        "...y.yY..y....",
        "..yY.yYy.yY...",
        "..yYyyYyyyY...",
        ".yyYyyYyyYYy..",
        ".yyyyyyyyyyy..",
        "..yyyyyyyyy...",
    ], {"y": (SULF, -1), "Y": (SULF, 1)})
    m["gunpowder"] = draw([
        "..............",
        ".....s..s.....",
        "......ss......",
        ".....pppp.....",
        "....pppppp....",
        "...pppppppp...",
        "...pppppppp...",
        "...pppppppp...",
        "....pppppp.dd.",
        ".....pppp.dddd",
    ], {"p": (POUCH, 0), "s": (STRING, 0), "d": (POWDER, 0)})
    m["urchin_spike"] = draw([
        "............ss",
        "...........sS.",
        "..........sS..",
        ".........bS...",
        "........sS....",
        ".......sb.....",
        "......sS......",
        ".....bS.......",
        "....sS........",
        "...sb.........",
        "..sS..........",
        ".ss...........",
    ], {"s": (SPINE, -1), "S": (SPINE, 1), "b": (SPINE, 2)})
    m["isopod_husk"] = draw([
        "..............",
        "...iiiiiiii...",
        "..iIIIIIIIIi..",
        ".iiiiiiiiiiii.",
        ".iIIIIIIIIIIi.",
        ".iiiiiiiiiiii.",
        ".iIIIIIIIIIIi.",
        "..iiiiiiiiii..",
        "..iIIIIIIIIi..",
        "...iiiiiiii...",
    ], {"i": (ISO, -1), "I": (ISO, 1)})
    m["sharkfin"] = draw([
        "..............",
        "...f..........",
        "...ff.........",
        "...fff........",
        "...ffff.......",
        "....ffff......",
        "....fffff.....",
        "....ffffff....",
        "....fffffff...",
        "...ffffffffff.",
        "..bbbbbbbbbbbb",
        "..rrrrrrrrrrr.",
    ], {"f": (FIN, 0), "b": (FINB, 0), "r": (FLESH, 0)})
    m["mussel"] = draw([
        "..............",
        ".........mm...",
        ".......mmmmm..",
        ".....mmmMmmm..",
        "....mmmMmmmm..",
        "...mmmMmmmmn..",
        "..mmmMmmmmn...",
        "..mmMmmmmn....",
        ".mmMmmmnn.....",
        ".mmmmnn.......",
        "..nnn.........",
    ], {"m": (MUSSEL, -1), "M": (MUSSEL, 0), "n": (NACRE, -1)})
    m["kelp_fiber"] = draw([
        "..k.k.k.k.....",
        "..kKkKkKk.....",
        "...kKkKk......",
        "...kKkKk......",
        "...bbbbb......",
        "...kKkKk......",
        "...kKkKk......",
        "...kKkKkk.....",
        "..kKk.kKk.....",
        "..k.k..k.k....",
    ], {"k": (KELP, -1), "K": (KELP, 1), "b": (BAND, 0)})
    m["coral"] = draw([
        "..p.....p.....",
        "..c..p..c..p..",
        "..c..c..c..c..",
        "...c.c.c..c...",
        "...cc.ccc.c...",
        "....ccccccc...",
        "......ccc.....",
        "......ccc.....",
        ".....ccccc....",
        "....ccccccc...",
    ], {"c": (CORAL, 0), "p": (POLYP, 0)})
    m["biog"] = draw([
        "......b.......",
        "......b.......",
        ".....bbb......",
        ".....bbb......",
        "....bbbbb.....",
        "...bb*bbbb....",
        "...b*bbbbb....",
        "...bbbbbbb..b.",
        "...bbbbbbb.bbb",
        "....bbbbb...b.",
        "......b.......",
    ], {"b": (BIOG, 0, 0.9)}, {"*": (WHITE, 1.0)})
    m["fish_guts"] = draw([
        "..............",
        "....gggg......",
        "...gGGGGg.....",
        "..gGg..gGg....",
        "..gG.hh.Gg....",
        "..gG.hhGGg....",
        "...gGg.gg.hh..",
        "....ggg..hhhh.",
        "..hh....hhhh..",
        ".hhhhhhhhh....",
    ], {"g": (GUTS, -1), "G": (GUTS, 1), "h": (GUTS2, 0)})
    m.update(materials2())
    return m


def orb(r, rim, inner=None, ring=1.4, size=12, marks=None):
    """A round mask of radius r: `rim` chars on the outer ring (ring px thick), `inner` inside (or rim
    all through); marks = {(x, y): ch} painted over (relative to the top-left)."""
    c = size / 2.0
    rows = []
    for y in range(size):
        row = ""
        for x in range(size):
            d = ((x + 0.5 - c) ** 2 + (y + 0.5 - c) ** 2) ** 0.5
            row += "." if d > r else (rim[0] if d > r - 0.9 else (rim[1] if (inner is None or d > r - ring) else inner))
        rows.append(row)
    for (x, y), ch in (marks or {}).items():
        rows[y] = rows[y][:x] + ch + rows[y][x + 1:]
    return rows


def materials2():
    m = {}
    m["supercrab_plate"] = draw([
        "..r...r...r...",
        ".rr..rr..rr...",
        ".ccccccccccc..",
        "cccCcccCcccCc.",
        "ccCccccCcccCcc",
        "cccccCcccCcccc",
        "ccCcccccCccccc",
        ".cccccCccccCc.",
        "..cccccccccc..",
    ], {"c": (CRAB, 0), "C": (CRAB, -2), "r": (CRABRED, 0)})
    m["crab_meat"] = draw([
        "..............",
        "...rrr........",
        "..rRRrr.......",
        "..rRmmmm......",
        "...mmmmmmm....",
        "...mMmmMmmm...",
        "....mmmmMmmm..",
        ".....mmMmmmm..",
        "......mmmmm...",
        ".......mm.....",
    ], {"r": (CRABRED, 0), "R": (CRABRED, 2), "m": (MEAT, 0), "M": (MEAT, -2)})
    m["mermaid_scale"] = draw([
        "..............",
        "....pppppp....",
        "...pPPPPPPp...",
        "..pPssssssPp..",
        "..pssSSSSssp..",
        "..pss*SSSSsp..",
        "..pssSSSSssp..",
        "...psssssps...",
        "....pssssp....",
        ".....pssp.....",
        "......pp......",
    ], {"p": (SCALEP, 0), "P": (SCALEP, 2), "s": (SCALE, 0), "S": (SCALE, 2)}, {"*": (WHITE,)})
    # ghost pearl pieces: lilac nacre with a glowing cyan core showing through the cracks
    m["ghost_pearl_fragment"] = draw([
        "..............",
        "........g.....",
        ".......ggg....",
        "......gGGgg...",
        ".....gGccGg...",
        "....gGcCcGgg..",
        "...gGGccGGg...",
        "...ggGGGGg....",
        "....gggGg.....",
        "......gg..w...",
        "..w......w.w..",
        "...w..........",
    ], {"g": (GPEARL, -1, 0.3), "G": (GPEARL, 1, 0.4), "c": (GHOSTC, 0, 1.0), "C": (GHOSTC, 2, 1.0),
        "w": (GHOSTC, 1, 0.8)})
    # the empty pearl: a translucent lilac shell, dark hollow inside with a faint ghost wisp curling in it
    m["empty_ghost_pearl"] = draw(orb(5.6, "gG", "h", ring=2.0, marks={
        (3, 3): "*", (4, 3): "*", (6, 4): "w", (7, 5): "w", (6, 6): "w", (5, 7): "w", (6, 8): "w"}),
        {"g": (GPEARL, -1, 0.3), "G": (GPEARL, 1, 0.4), "h": (HOLLOW, 0), "w": (GHOSTC, 0, 0.7)},
        {"*": (WHITE, 1.0)})
    # the vengeful pearl: the same shell, now full of a red swirl of fury and spitting sparks
    m["vengeful_ghost_pearl"] = draw(orb(5.6, "gG", "f", ring=1.8, size=13, marks={
        (3, 3): "*", (4, 3): "*", (6, 5): "F", (7, 5): "F", (7, 6): "F", (6, 7): "F", (5, 6): "F", (8, 7): "F",
        (0, 1): "r", (12, 2): "r", (1, 11): "r", (12, 10): "r"}),
        {"g": (GPEARL, -2, 0.3), "G": (GPEARL, 0, 0.4), "f": (FURY, -1, 0.8), "F": (FURY, 2, 1.0),
         "r": (FURY, 1, 0.9)}, {"*": (WHITE, 1.0)})
    m["ray_whistle"] = draw([
        "..............",
        "..rr......rr..",
        "..rRr....rRr..",
        "...rRrrrrRr...",
        "....rRRRRr....",
        "....rhRhRr....",
        ".....rRRr.....",
        ".....bbbb.....",
        "......bb......",
        "......bb..s...",
        ".....s......s.",
    ], {"r": (RAY, -1), "R": (RAY, 1), "b": (RAYB, 0), "h": (RAY, -3)}, {"s": ((140, 230, 255, 255), 1.0)})
    m["kelp_seed"] = draw([
        "......ll......",
        ".....lL.ll....",
        "......lLl.....",
        "......ss......",
        ".....ssss.....",
        "....ssSsss....",
        "....sSssss....",
        "....ssssss....",
        ".....ssss.....",
        "......ss......",
    ], {"s": (SEED, 0), "S": (SEED, 2), "l": (LEAF, 0), "L": (LEAF, 2)})
    m["glow_kelp_seed"] = draw([
        "......ll......",
        ".....lL.ll....",
        "......lLl.....",
        "......ss......",
        ".....ssss..+..",
        "....ssSsss....",
        "....sSssss....",
        "....ssssss....",
        ".+...ssss.....",
        "......ss......",
    ], {"s": (BIOG, -1, 0.8), "S": (BIOG, 2, 1.0), "l": (LEAF, 1, 0.4), "L": (LEAF, 3, 0.5)},
        {"+": ((200, 255, 230, 255), 1.0)})
    m["poison_quill"] = draw([
        ".........ww",
        "........wq.",
        ".......qw..",
        "......wq...",
        ".....rw....",
        "....wr.....",
        "...rw......",
        "..wr.......",
        ".rw........",
        "rr.........",
    ], {"w": (BONE, 1), "q": (BONE, -1), "r": (CRABRED, 0)}, {})
    m["starfish_arm"] = draw([
        "..........aa..",
        ".........aAAa.",
        "........aAdAa.",
        ".......aAdAa..",
        "......aAdAa...",
        ".....aAdAa....",
        "....aAdAa.....",
        "...aAdAa......",
        "..aAAAa.......",
        "..aaaa........",
    ], {"a": (ROE_ORANGE, -1), "A": (ROE_ORANGE, 1)}, {"d": ((255, 236, 190, 255),)})
    m["bone"] = draw([
        "..............",
        "..b..b..b..b..",
        "..b..b..b..b..",
        ".bbbbbbbbbbbbb",
        "bBBBBBBBBBBBBb",
        ".bbbbbbbbbbbbb",
        "..b..b..b..b..",
        "..b..b..b..b..",
        "...b..b..b..b.",
    ], {"b": (BONE, -1), "B": (BONE, 1)})
    m["bonemeal"] = draw([
        "..............",
        "..............",
        "......w.......",
        ".....www......",
        "....wwWww.....",
        "...wwWwwww.b..",
        "..wwwwwWwww...",
        ".wwWwwwwwwwww.",
        "..b...........",
    ], {"w": (BONE, 0), "W": (BONE, 2), "b": (BONE, -2)})
    m["antifreeze"] = draw([
        ".....cc.......",
        ".....cc.......",
        "....gggg......",
        ".....gg.......",
        "....gaag......",
        "...gaAaag.....",
        "...gaAaag.....",
        "...gaaaag.....",
        "...gaaaag..f..",
        "....gggg..fff.",
        "...........f..",
    ], {"c": (CORK, 0), "g": (GLASS, 0), "a": (ICEF, 0, 0.3), "A": (ICEF, 2, 0.5)},
        {"f": ((230, 250, 255, 255), 0.6)})
    m["sponge"] = draw([
        "..............",
        "....ssssss....",
        "...ssshsssss..",
        "..sssssshsss..",
        "..shssssssss..",
        "..sssshsssss..",
        "..ssssssshss..",
        "..shsssssss...",
        "...ssssshss...",
        "....ssssss....",
    ], {"s": (SPONGE, 0), "h": (SPONGE, -3)})
    m["vital_pearl"] = draw(orb(5.4, "wW", size=12, marks={(4, 4): 'H', (5, 4): 'h', (7, 4): 'h', (8, 4): 'h', (4, 5): 'h', (5, 5): 'h', (6, 5): 'h', (7, 5): 'h', (8, 5): 'h', (5, 6): 'h', (6, 6): 'h', (7, 6): 'h', (6, 7): 'h', (4, 2): '*', (3, 2): '*', (2, 3): '*', (9, 7): 'L', (8, 8): 'L', (7, 9): 'L', (9, 8): 'B', (8, 9): 'B'}),
        {"w": (VITALW, 0), "W": (VITALW, 2), "h": (HEARTR, 1, 0.5), "H": (HEARTR, 3, 0.7)}, {"*": ((255, 196, 206, 255), 0.4), "L": ((236, 96, 120, 255),), "B": ((246, 140, 160, 255),)})
    m["shining_pearl"] = draw(orb(5.0, "pp", size=12, marks={
        (4, 4): "*", (5, 4): "*", (4, 5): "*", (7, 7): "P", (8, 6): "P", (7, 8): "P",
        (10, 1): "+", (10, 0): "+", (11, 1): "+", (9, 1): "+", (1, 10): "+"}),
        {"p": (PEARL, 1, 0.7), "P": (PEARL, -1, 0.5)}, {"*": (WHITE, 1.0), "+": ((255, 248, 220, 255), 1.0)})
    m["julium_crystal"] = draw([
        "......j.......",
        ".....jJ.......",
        ".....jJ...j...",
        "..j..jJj..jJ..",
        "..jJ.jJJ.jjJ..",
        "..jJjjJJjjJ...",
        "...jjjJJjjJ...",
        "...dddddddd...",
        "....dddddd....",
    ], {"j": (JULW, -1, 0.5), "J": (JUL, 1, 0.7), "d": (BARK, -2)})
    m["ink_sack"] = draw([
        "......tt......",
        ".....tiit.....",
        "....iiiiii....",
        "...iiIiiiii...",
        "..iiIiiiiiii..",
        "..iiiiiiiiii..",
        "..iiiiiiiiii..",
        "...iiiiiiii...",
        "....iiiiii.k..",
        ".......k..kk..",
        ".........kk...",
    ], {"i": (INK, 0), "I": (INK, 2), "t": (INK, -1), "k": (INKB, 0)})
    m["tasty_egg"] = draw([
        "..............",
        "....ee..ee....",
        "...eEee eEe...".replace(" ", "e"),
        "...eeeeeeee...",
        "..eeEeeEeeEe..",
        "..eeeeeeeeee..",
        "...eEeeEeeEe..",
        "...eeeeeeee...",
        "....eEeeEe....",
        ".....eeee.....",
    ], {"e": (ROE, 0), "E": (ROE, 3)})
    m["glass_bottle"] = draw([
        ".....cc.......",
        ".....cc.......",
        ".....gg.......",
        ".....gg.......",
        "....gGgg......",
        "...gGgggg.....",
        "...gGgggg.....",
        "...gGgggg.....",
        "...ggggggg....",
        "....ggggg.....",
    ], {"c": (CORK, 0), "g": (GLASS, -1), "G": (GLASS, 2)})
    m["sea_leather"] = draw([
        "..............",
        "...lllllllll..",
        "..lLlLlLlLlll.",
        "..lllllllllll.",
        "..lLlLlLlLlll.",
        "..lllllllllll.",
        "..lLlLlLlLll..",
        "...llllllll...",
        "..t.t.t.t.t...",
    ], {"l": (SEAL, 0), "L": (SEAL, 2)}, {"t": (STITCH[1],)})
    m["goliath_eye"] = draw([
        "..............",
        "....wwwwww....",
        "...wwwwwwww...",
        "..wwwiiiiwww..",
        "..wwiipPiiww..",
        ".rwwiPPPPiwwr.",
        "..wwiiPPiiww..",
        "..wwwiiiiwww..",
        "...wwwrwwww...",
        "....wwwwww....",
    ], {"w": (EYEW, 0, 0.2), "i": (IRIS, 0, 0.5), "P": (INKB, 0), "p": (INKB, 3), "r": (FLESH, 0)})
    m["oceans_bolt"] = draw([
        "........bbb...",
        ".......bbB....",
        "......bbB.....",
        ".....bbB......",
        "....bbbbbbb...",
        ".......bbB....",
        "......bbB.....",
        ".....bbB......",
        "....bbB.......",
        "...bB.........",
        "..b...........",
    ], {"b": (BOLT, 0, 1.0), "B": (BOLT, 3, 1.0)})
    # a rolled white pelt tied with a gold cord, soft tufts along its edges
    m["royal_sea_fur"] = draw([
        "..f..f...f....",
        ".fffffffffff..",
        "ffFfffFffFfff.",
        ".fffffffffffff",
        "..ggggggggggg.",
        ".ffffFffffFfff",
        "fffFfffffFfff.",
        ".fffffffffff..",
        "..f..ff..f....",
    ], {"f": (FUR, 0), "F": (FUR, -2), "g": (GOLD, 0)})
    m["primal_kelp_fruit"] = draw([
        "......ll......",
        "....lLllLl....",
        ".....lffl.....",
        "....ffffff....",
        "...fFffffff...",
        "..fF*fffffff..",
        "..fFffffffff..",
        "..ffffffffff..",
        "...ffffffff...",
        "....ffffff....",
        "......ff......",
    ], {"f": (FRUIT, 0, 0.3), "F": (FRUIT, 2, 0.4), "l": (LEAF, 0), "L": (LEAF, 2)}, {"*": (WHITE,)})
    m["verdant_shell"] = draw([
        "..............",
        "....oooooo....",
        "...otttttto...",
        "..ottTtttTto..",
        ".otttttttttto.",
        ".ottTtttTttto.",
        ".otttttttttto.",
        "..ottTtttTto..",
        "...otttttto...",
        "....oooooo....",
    ], {"t": (TURTLE, 0), "T": (TURTLE, -2), "o": (OCHRE, 0)})
    return m


def art(outline):
    return {k: outline(cv, darken=3) for k, cv in materials().items()}
