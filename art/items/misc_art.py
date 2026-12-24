"""Accessory / gadget / pet icons redrawn (imported by items.py; overrides the older icons).
Uses material_art.draw (part masks, bevel-shaded per part) and material_art.orb.

  iron_plate       a round riveted iron shield
  healing_necklace a ruby heart on a gold-beaded cord   tidal_necklace a teal tide gem in a silver wave setting
  magnet           a red horseshoe magnet, steel tips    swimometer     a brass speed dial with a fin needle
  snapper_glove    a red-scaled glove with snapper teeth metal_detector a search coil on a brass rod
  ghost_charmer    a ghost fish curled in a glass orb   ghostly_curse  a cracked fish skull in ghost wisps
  sulphur_screen   an ink sack bound round sulphur, fuse fleeting_charm a fast fish's tail on a cord
  neptune_wings    spread teal fin-wings trimmed in gold pocket_watch  brass watch, white face, chain
  home_pearl       a pearl with a glowing warp swirl     crabulet      a crab-claw pendant on a gold clasp
  sweet_leaves     red-tipped kelp leaves tied in string tiny_glow     a little purple sea fae
  piston_fist      a titanium gauntlet on a crystal piston seap_laser   a titanium emitter, red lens
  pressure_jet     a titanium nozzle spraying water      sea_jetpack   twin thrusters on straps
  fish_food        a ball of chum flecked with glowing biog, in a kelp wrap
  shark_fin_charm  (new) a shark fin pendant on a cord with a tooth bead
"""
from pixelkit import ramp
from material_art import GLOOP

from material_art import draw, orb, WHITE, SHINE, BLACK, PEARL, GPEARL, GHOSTC, HOLLOW, BONE, SOUL, INK, INKB, \
    SULF, STRING, FIN, FINB, SCALE, GOLD, IRON, TI, JUL, CRAB, CRABRED, KELP, LEAF, FRUIT, BIOG, GLASS, FLESH, \
    BOLT

CORD = ramp("misc2_cord", "#c9a86a", dark=3, light=2)
BRASS = ramp("misc2_brass", "#c8962c", dark=3, light=2)
FACE = ramp("misc2_face", "#f4f0e0", dark=2, light=1)
WING = ramp("misc2_wing", "#2ab8b0", dark=3, light=2)
FAE = ramp("misc2_fae", "#b070f0", dark=3, light=2)
FAEW = ramp("misc2_fae_wing", "#e0d4ff", dark=2, light=1)
CURSE = ramp("misc2_curse", "#8a6ad8", dark=3, light=2)
WARP = ramp("misc2_warp", "#5ad0ff", dark=3, light=2)
TIDARK = ramp("misc2_ti_dark", "#2e3440", dark=3, light=2)
REDLENS = ramp("misc2_red_lens", "#ff4040", dark=3, light=2)
BBALL = ramp("misc2_biog_ball", "#5ff0c8", dark=3, light=2)
PBALL = ramp("misc2_sticky_ball", "#ff6ad0", dark=3, light=2)
ROPE = ramp("misc2_ball_rope", "#b8c070", dark=3, light=1)
TNT = ramp("misc2_tnt", "#d0302c", dark=3, light=2)
CRATE = ramp("misc2_tnt_crate", "#7a4a2a", dark=3, light=2)
WATER = ramp("misc2_water", "#8ad8ff", dark=2, light=2)
FLAME = ramp("misc2_flame", "#5ce8ff", dark=2, light=2)
STRAP = ramp("misc2_strap", "#5a4030", dark=3, light=2)
CHUM = ramp("misc2_chum", "#a8404a", dark=3, light=2)
REDLEAF = ramp("misc2_red_leaf", "#c84a3a", dark=3, light=2)
TOOTH = ramp("misc2_tooth", "#f0ecdc", dark=2, light=1)
FASTFIN = ramp("misc2_fast_fin", "#7ab8e0", dark=3, light=2)
RUBY = ramp("misc2_ruby", "#e83a5a", dark=3, light=2)
TIDEGEM = ramp("misc2_tide_gem", "#3ad8d0", dark=3, light=2)
SILVER = ramp("misc2_silver", "#b8c4d0", dark=3, light=2)
MAGRED = ramp("misc2_magnet", "#d8302c", dark=3, light=2)
SNAP = ramp("misc2_snapper", "#e0503a", dark=3, light=2)
COIL = ramp("misc2_coil", "#3a4a5a", dark=3, light=2)


def icons():
    m = {}
    m["healing_necklace"] = draw([
        "...cGcGcGc....",
        "..c.......c...",
        ".G.........G..",
        ".c.........c..",
        "..G.......G...",
        "...c.....c....",
        "....cGGGc.....",
        "...rr.rr......",
        "..rR*rrrr.....",
        "..rrrrrrr.....",
        "...rrrrr......",
        "....rrr.......",
        ".....r........",
    ], {"c": (CORD, 0), "G": (GOLD, 1), "r": (RUBY, 0, 0.35), "R": (RUBY, 2, 0.5)}, {"*": (WHITE, 0.6)})
    m["tidal_necklace"] = draw([
        "...cscscsc....",
        "..c.......c...",
        ".s.........s..",
        ".c.........c..",
        "..s.......s...",
        "...c.....c....",
        "....cSSSc.....",
        "...SttttS.....",
        "..St*tttTS....",
        "..SttttTTS....",
        "..SSttTTSS....",
        "...SS..SS.....",
    ], {"c": (CORD, 0), "s": (SILVER, 1), "S": (SILVER, 0), "t": (TIDEGEM, 0, 0.6), "T": (TIDEGEM, -2, 0.5)},
        {"*": (WHITE, 0.9)})
    m["magnet"] = draw([
        "...mmmmmmm....",
        "..mmMMMMMmm...",
        ".mmM.....mmm..",
        ".mm.......mm..",
        ".mm.......mm..",
        ".mm.......mm..",
        ".mm.......mm..",
        ".ss.......ss..",
        ".ss.......ss..",
        ".SS.......SS..",
    ], {"m": (MAGRED, 0), "M": (MAGRED, 2), "s": (SILVER, 1), "S": (SILVER, -1)})
    m["swimometer"] = draw([
        ".....bb.......",
        "...bbbbbb.....",
        "..bffffffb....",
        ".bfk.f.kffb...",
        ".bf.....Nfb...",
        "bfk....N.kfb..",
        "bf....N...fb..",
        "bf...o....fb..",
        "bbbbbbbbbbbb..",
        ".bBBBBBBBBb...",
    ], {"b": (BRASS, 0), "B": (BRASS, -2), "f": (FACE, 0)},
        {"k": ((40, 50, 70, 255),), "N": ((230, 60, 50, 255),), "o": ((40, 50, 70, 255),)})
    m["snapper_glove"] = draw([
        "....tt.tt.....",
        "...gggggg.....",
        "..gGgGgGgg....",
        "..gggggggg.tt.",
        "..gGgGgGggggg.",
        "..ggggggggggg.",
        "..gGgGgGgggg..",
        "..ggggggggg...",
        "...gggggggg...",
        "...wwwwwwww...",
        "...WWWWWWWW...",
    ], {"g": (SNAP, 0), "G": (SNAP, 2), "w": (CORD, 0), "W": (CORD, -2)}, {"t": (TOOTH[1],)})
    m["metal_detector"] = draw([
        "..........hh..",
        ".........hH...",
        "........rr....",
        ".......rr.....",
        "......rr......",
        ".....rr.......",
        "....rr........",
        "...rr.........",
        ".cccccc.......",
        "cCyyyyCc......",
        "cCyyyyCc......",
        ".cccccc.......",
    ], {"h": (STRAP, 0), "H": (STRAP, 2), "r": (BRASS, 0), "c": (COIL, 0), "C": (COIL, 2)},
        {"y": ((110, 255, 170, 255), 0.7)})
    m["iron_plate"] = draw(orb(6.4, "ri", "f", ring=2.2, size=14, marks={
        (6, 6): "b", (7, 6): "b", (6, 7): "b", (7, 7): "b", (6, 1): "o", (11, 6): "o", (6, 12): "o",
        (1, 7): "o", (3, 3): "o", (10, 3): "o", (3, 10): "o", (10, 10): "o"}),
        {"r": (IRON, -1), "i": (IRON, 1), "f": (IRON, 0), "b": (IRON, 2)}, {"o": (IRON[5],)})
    m["ghost_charmer"] = draw(orb(5.6, "gg", "h", ring=1.2, size=13, marks={
        (6, 0): "c", (4, 4): "s", (5, 4): "s", (6, 4): "s", (7, 5): "s", (6, 6): "s", (5, 6): "s",
        (4, 6): "s", (3, 5): "s", (8, 4): "t", (9, 4): "t", (8, 6): "t", (9, 6): "t", (8, 5): "s",
        (5, 5): "e", (3, 3): "*"}),
        {"g": (GLASS, -1, 0.2), "h": (HOLLOW, 1), "s": (SOUL, 0, 0.9), "t": (SOUL, 1, 0.7), "c": (BRASS, 0)},
        {"e": (BLACK,), "*": (WHITE,)})
    m["ghostly_curse"] = draw([
        "..w........w..",
        ".w..ssssss..w.",
        "...sssSssss...",
        "..ssBBssBBss..",
        "..ssBBssBBss..",
        "..ssssSsssss..",
        "...ssssksss...",
        "....tststs....",
        "....tststs....",
        "..w........w..",
        ".w..........w.",
    ], {"s": (BONE, 0), "S": (BONE, -2), "t": (BONE, -1), "w": (CURSE, 0, 0.9)},
        {"B": ((40, 24, 70, 255), 0.6), "k": ((60, 40, 90, 255),)})
    m["sulphur_screen"] = draw([
        ".........ff...",
        "........f.....",
        ".......ss.....",
        "......iiii....",
        "....iiiIiiii..",
        "...iiyyiIiiii.",
        "...iiyYyiiiii.",
        "...iiiyiiiyyi.",
        "...iiiiiiyYyi.",
        "....iiiiiiyi..",
        ".....iiiiii...",
    ], {"i": (INK, -1), "I": (INK, 1), "y": (SULF, 0), "Y": (SULF, 2), "s": (STRING, 0)},
        {"f": ((255, 170, 60, 255), 1.0)})
    m["fleeting_charm"] = draw([
        "..cccc........",
        ".c....c.......",
        ".c....c.......",
        "..cGGc........",
        "...ff.........",
        "...fFf........",
        "...ffFf.......",
        "....fffF......",
        "...ffffFf..ss.",
        "..ffffffFf....",
        ".fff...ffFf.ss",
        "ff.......fff..",
    ], {"c": (CORD, 0), "G": (GOLD, 0), "f": (FASTFIN, 0), "F": (FASTFIN, 2)},
        {"s": ((200, 240, 255, 255), 0.6)})
    m["neptune_wings"] = draw([
        "..............",
        "gg..........gg",
        "gwg........gwg",
        "gwwg......gwwg",
        "gwWwg....gwWwg",
        ".gwWwg..gwWwg.",
        ".gwwWwggwWwwg.",
        "..gwwwGGwwwg..",
        "...gwwGGwwg...",
        "....ggggggg...",
    ], {"w": (WING, 0), "W": (WING, 2), "g": (GOLD, 0), "G": (GOLD, 2)})
    m["pocket_watch"] = draw(orb(5.4, "bb", "f", ring=1.4, size=12, marks={
        (6, 3): "h", (6, 4): "h", (6, 5): "h", (7, 6): "m", (8, 6): "m", (6, 6): "h"}),
        {"b": (BRASS, 0), "f": (FACE, 0)}, {"h": ((40, 30, 30, 255),), "m": ((40, 30, 30, 255),)})
    # put a crown + chain ring on the watch
    m["pocket_watch"] = _top(m["pocket_watch"], BRASS)
    m["home_pearl"] = draw(orb(5.4, "pq", size=12, marks={(6, 2): 's', (5, 3): 's', (6, 3): 'S', (7, 3): 's', (3, 4): 's', (4, 4): 's', (5, 4): 's', (6, 4): 'S', (7, 4): 's', (8, 4): 's', (9, 4): 's', (4, 5): 's', (5, 5): 's', (6, 5): 's', (7, 5): 's', (8, 5): 's', (5, 6): 's', (6, 6): 's', (7, 6): 's', (4, 7): 's', (5, 7): 's', (7, 7): 's', (8, 7): 's', (4, 8): 's', (8, 8): 's', (3, 3): '*'}),
        {"p": (PEARL, 0, 0.2), "q": (PEARL, 2, 0.2), "s": (WARP, 0, 0.8), "S": (WARP, 3, 1.0)}, {"*": (WHITE,)})
    m["crabulet"] = draw([
        "...cccccc.....",
        "..c......c....",
        ".c........c...",
        "..c......c....",
        "...cc..cc.....",
        "....cGGc......",
        "...rrrrr......",
        "..rRRrrrr..r..",
        "..rRrrrrrrrr..",
        "...rrrrrrrr...",
        "....rrr.rrr...",
        "...........rr.",
    ], {"c": (CORD, 0), "G": (GOLD, 1), "r": (CRAB, 0), "R": (CRABRED, 1)})
    m["sweet_leaves"] = draw([
        "..r.....r.....",
        ".rl....rl..r..",
        ".rll..rll.rl..",
        "..lLl.lLlrll..",
        "...lLllLllL...",
        "....lLlLlL....",
        ".....ssss.....",
        "......ll......",
        "......ll......",
        ".....l..l.....",
    ], {"l": (LEAF, 0), "L": (LEAF, 2), "r": (REDLEAF, 0), "s": (STRING, 0)})
    BALL = [
        "...bbbb...",
        "..bBBBbb..",
        ".bBB*Bbbb.",
        ".rrrrrrrr.",
        ".bBbbbbbb.",
        ".rrrrrrrr.",
        ".bbbbbbdb.",
        "..bbbbdd..",
        "...bddd...",
    ]
    m["biog_ball"] = draw(BALL, {"b": (BBALL, 0, 0.8), "B": (BBALL, 2, 1.0), "d": (BBALL, -1, 0.6),
                                 "r": (ROPE, 0)}, {"*": (WHITE, 1.0)})
    STICKY = [r.replace("..b", ".gb", 1) if i in (1, 7) else r for i, r in enumerate(BALL)] + ["....g....."]
    m["sticky_biog_ball"] = draw(STICKY, {"b": (PBALL, 0, 0.8), "B": (PBALL, 2, 1.0), "d": (PBALL, -1, 0.6),
                                          "r": (ROPE, 0), "g": (GLOOP, 1, 0.3)}, {"*": (WHITE, 1.0)})
    m["throwing_dynamite"] = draw([
        "......f.....",
        ".....f+.....",
        "....f.......",
        "...ttttt....",
        "..tTTtTTt...",
        "..tTttTtt...",
        "..rrrrrrr...",
        "..tTttTtt...",
        "..tTttTtt...",
        "..rrrrrrr...",
        "..tTttTtt...",
        "..ttttttt...",
    ], {"t": (TNT, 0), "T": (TNT, 2), "r": (ROPE, 0), "f": (ROPE, -2)}, {"+": ((255, 220, 120, 255), 1.0)})
    m["packed_dynamite"] = draw([
        ".........f+.....",
        "........f.......",
        ".cccccccccccccc.",
        ".ssssssssssssss.",
        ".cTTTTTTTTTTTTc.",
        ".cwwwTwTTwTwwwc.",
        ".cTwTTwwTwTTwTc.",
        ".cTwTTwTwwTTwTc.",
        ".cTwTTwTTwTTwTc.",
        ".cTTTTTTTTTTTTc.",
        ".ssssssssssssss.",
        ".cccccccccccccc.",
    ], {"c": (CRATE, 0), "T": (TNT, 0), "s": (TI, 1)}, {"w": ((240, 236, 226, 255),), "f": ((90, 70, 40, 255),),
                                                         "+": ((255, 220, 120, 255), 1.0)})
    m["slingshot"] = draw([
        "..........www",
        ".........wW.b",
        "........wW..b",
        ".......wW...b",
        "wwwwwwwW....b",
        "WWWWWWWw....b",
        "wwwwwwwW....b",
        ".......wW...b",
        "........wW..b",
        ".........wW.b",
        "..........www",
    ], {"w": (CRATE, 0), "W": (CRATE, 2), "b": (ROPE, 1)}, {})
    m["tiny_glow"] = draw([
        "..ww......ww..",
        ".wWWw....wWWw.",
        ".wWWWw..wWWWw.",
        "..wWWwffwWWw..",
        "...wwfFFfww...",
        "....fFFFFf....",
        "....fFFFFf....",
        ".....ffff.....",
        "......ff..+...",
        "...+..........",
    ], {"w": (FAEW, 0, 0.5), "W": (FAEW, 1, 0.6), "f": (FAE, 0, 0.9), "F": (FAE, 2, 1.0)},
        {"+": ((240, 220, 255, 255), 1.0)})
    m["piston_fist"] = draw([
        "..............",
        ".........kkkk.",
        "........kKKKKk",
        "...pp...kKkKkk",
        "ddjjjrrrrkKKKk",
        "ddjjjrrrrkkKkk",
        "...pp...kKKKkk",
        "........kkkkk.",
        "..............",
    ], {"k": (TI, 0), "K": (TI, 2), "r": (IRON, 1), "d": (TIDARK, 0), "p": (TIDARK, 1),
        "j": (JUL, 0, 0.7)})
    m["seap_laser"] = draw([
        "..............",
        "...ttttttt....",
        "..tTTTTTTTtll.",
        "ddtTtttttTtLLr",
        "ddttttttttllLr",
        "..tttttttt....",
        "...gg..........",
        "...gg.........",
    ], {"t": (TI, 0), "T": (TI, 2), "d": (TIDARK, 0), "g": (TIDARK, 1), "l": (IRON, 0), "L": (IRON, 2)},
        {"r": ((255, 80, 80, 255), 1.0)})
    m["pressure_jet"] = draw([
        "..............",
        "...tttt.....w.",
        "..tTTTTtnn.ww.",
        "ddtTtttnNNwww.",
        "ddttttttnnWww.",
        "..tttttt...ww.",
        "...gg.......w.",
        "...gg.........",
    ], {"t": (TI, 0), "T": (TI, 2), "n": (IRON, -1), "N": (IRON, 1), "d": (TIDARK, 0), "g": (TIDARK, 1),
        "w": (WATER, 0, 0.3), "W": (WATER, 2, 0.4)})
    m["sea_jetpack"] = draw([
        "..ss....ss....",
        "..s.tttt.s....",
        ".tttTtttTtt...",
        ".tTtTtttTtTt..",
        ".tTtTttsTtTt..",
        ".tTtTttsTtTt..",
        ".tttttttTttt..",
        "..nn....nn....",
        "..ff....ff....",
        "..fF....fF....",
        "...f.....f....",
    ], {"t": (TI, 0), "T": (TI, 2), "s": (STRAP, 0), "n": (IRON, -1), "f": (FLAME, 0, 1.0), "F": (FLAME, 2, 1.0)})
    m["fish_food"] = draw([
        "......kk......",
        ".....kKk......",
        "....cccck.....",
        "...ccbcccc....",
        "..ccccccbcc...",
        "..cbcccccccc..",
        "..ccccbccccc..",
        "..cccccccbcc..",
        "...cbccccccc..",
        "....cccbccc...",
        ".....cccc.....",
    ], {"c": (CHUM, 0), "k": (KELP, 0), "K": (KELP, 2)}, {"b": ((95, 240, 200, 255), 1.0)})
    m["shark_fin_charm"] = draw([
        "...cccccc.....",
        "..c......c....",
        ".c........c...",
        "..c......c....",
        "...c....c.....",
        "....cGGc......",
        "....tff.......",
        "....fff.......",
        "....ffff......",
        "....fffFf.....",
        "....ffffFf....",
        "...bbbbbbbb...",
    ], {"c": (CORD, 0), "G": (GOLD, 1), "f": (FIN, 0), "F": (FIN, 2), "b": (FINB, 0), "t": (TOOTH, 0)})
    return m


def _top(cv, rmp):
    """Add a winding crown and a chain ring above a round watch (canvas grows 3 rows)."""
    from pixelkit import Canvas
    out = Canvas(cv.w, cv.h + 3)
    out.paste(cv, 0, 3)
    for x, y, c in ((5, 0, rmp[3]), (6, 0, rmp[4]), (4, 1, rmp[2]), (7, 1, rmp[2]), (5, 2, rmp[4]), (6, 2, rmp[3])):
        out.set(x, y, c)
    return out


def art(outline):
    return {k: outline(cv, darken=3) for k, cv in icons().items()}
