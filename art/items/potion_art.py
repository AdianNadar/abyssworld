"""Bottled drinks, redrawn so each reads at a glance (imported by items.py; overrides older icons).

The stopper tells the kind:  plain cork = healing drink or ingredient,  gold cap = buff potion,
red wax seal = debuff.  The bottle shape tells which one:

  fish_juice        round flask (healing)              super_fish_juice  big round flask, gold neck band
  green_juice       plain straight jar (ingredient)     glow_juice        bulb bottle, glowing, sparkles
  fin_potion        cone flask with a fin mark          dash_potion       tall slim vial with speed streaks
  tide_potion       wave-waisted bottle, pearl inside   regen_potion      heart-shaped bottle      poison_potion     onion flask, red quill bands in it
  anti_icing_juice  square bottle rimmed with frost     frenzying_potion  spiky bottle, red wax seal
Also the cooked urchin (food, not bottled).
"""
from pixelkit import ramp

from material_art import draw, WHITE, GLASS, CORK, GOLD, BOLT

FISHJ = ramp("pot2_fishjuice", "#d8283c", dark=3, light=2)
GREENJ = ramp("pot2_greenjuice", "#5cb02c", dark=3, light=2)
SUPERJ = ramp("pot2_super", "#f04a6a", dark=3, light=2)
GLOWJ = ramp("pot2_glow", "#5ce8e0", dark=3, light=2)
FINJ = ramp("pot2_fin", "#2c8ce0", dark=3, light=2)
DASHJ = ramp("pot2_dash", "#8ad8ff", dark=3, light=2)
TIDEJ = ramp("pot2_tide", "#38d8c8", dark=3, light=2)
REGENJ = ramp("pot2_regen", "#e8506e", dark=3, light=2)
POISONJ = ramp("pot2_poison", "#7ad83a", dark=3, light=2)
ICEJ = ramp("pot2_ice", "#8ee0ff", dark=3, light=2)
FRENZYJ = ramp("pot2_frenzy", "#c82a2a", dark=3, light=2)
WAX = ramp("pot2_wax", "#a8202c", dark=2, light=2)
ROE = ramp("pot2_roe", "#e8b830", dark=3, light=2)
SHELL = ramp("pot2_urchin_shell", "#5a2a6a", dark=2, light=2)

FROST = (232, 248, 255, 255)
DARK = (20, 28, 48, 255)
PEARLW = (250, 246, 255, 255)


def _bottle(rows, liquid, stopper, glow=None, fixed=None):
    """g glass, l liquid, L liquid highlight, c stopper, b band; '*' shine."""
    parts = {"g": (GLASS, -1), "l": (liquid, 0, glow), "L": (liquid, 2, glow), "c": stopper, "b": (GOLD, 1)}
    fx = {"*": (WHITE,)}
    fx.update(fixed or {})
    return draw(rows, parts, fx)


CORKED = (CORK, 0)
CAPPED = (GOLD, 0)
SEALED = (WAX, 0)


def icons():
    m = {}
    m["fish_juice"] = _bottle([
        "....cc....",
        "....cc....",
        "....gg....",
        "....gg....",
        "...glLg...",
        "..glllLg..",
        ".gl*lllLg.",
        ".gllllllg.",
        ".gllllllg.",
        "..gllllg..",
        "...gggg...",
    ], FISHJ, CORKED)
    m["super_fish_juice"] = _bottle([
        "....cccc....",
        "....cccc....",
        ".....gg.....",
        "....bbbb....",
        "....gLLg..+.",
        "...gllLLg...",
        "..gl*llLLg..",
        ".gllllllllg.",
        ".gllllllllg.",
        ".gllllllllg.",
        "..gllllllg..",
        "...gggggg...",
    ], SUPERJ, CORKED, 0.3, {"+": ((255, 240, 200, 255), 1.0)})
    m["green_juice"] = _bottle([
        "...cccc...",
        "...cccc...",
        "...gggg...",
        "..gllllg..",
        "..gl*lLg..",
        "..gllllg..",
        "..gllllg..",
        "..gllllg..",
        "..gllllg..",
        "..gggggg..",
    ], GREENJ, CORKED)
    m["glow_juice"] = _bottle([
        "....cc......",
        "....cc...+..",
        "....gg......",
        "....gg......",
        "...glLg.....",
        "..glllLg..+.",
        ".gl*llLLg...",
        ".gllllLLg...",
        ".glllllLg...",
        "..gllllg....",
        "...gllg.+...",
        "....gg......",
    ], GLOWJ, CAPPED, 0.9, {"+": ((210, 255, 250, 255), 1.0)})
    m["fin_potion"] = _bottle([
        "....cc....",
        "....cc....",
        "....gg....",
        "....gg....",
        "...glLg...",
        "...glLg...",
        "..gl*lLg..",
        "..glflLg..",
        ".glfflllg.",
        ".gffflllg.",
        "gllllllllg",
        "gggggggggg",
    ], FINJ, CAPPED, None, {"f": (DARK,)})
    m["dash_potion"] = _bottle([
        "...cc.....",
        "...cc.....",
        "...gg.....",
        "...glg....",
        "...gLg.s..",
        "...g*g....",
        "...glg.ss.",
        "...gLg....",
        "...glg.s..",
        "...glg....",
        "...glg....",
        "...ggg....",
    ], DASHJ, CAPPED, 0.3, {"s": ((200, 240, 255, 255), 0.6)})
    m["tide_potion"] = _bottle([
        "....cc....",
        "....cc....",
        "....gg....",
        "...glLg...",
        "..gl*lLg..",
        "..gllllg..",
        "...gllg...",
        "...glLg...",
        "..gllpLg..",
        ".gllllllg.",
        ".gllllllg.",
        "..gggggg..",
    ], TIDEJ, CAPPED, 0.4, {"p": (PEARLW, 1.0)})
    m["regen_potion"] = _bottle([
        ".....cc.....",
        ".....cc.....",
        ".....gg.....",
        "..gg.gg.gg..",
        ".gLLgllgLLg.",
        "gl*llllllLLg",
        "gllllllllllg",
        "gllllllllllg",
        ".gllllllllg.",
        "..gllllllg..",
        "...gllllg...",
        "....gggg....",
        ".....gg.....",
    ], REGENJ, CAPPED, 0.2)
    m["anti_icing_juice"] = _bottle([
        "...cccc...",
        "...cccc...",
        "....gg....",
        ".fggggggf.",
        ".gllllLLg.",
        ".gl*lllLg.",
        ".gllllllg.",
        ".gllllllg.",
        ".gllllllg.",
        ".fggggggf.",
        "f........f",
    ], ICEJ, CAPPED, 0.3, {"f": (FROST, 0.5)})
    m["frenzying_potion"] = _bottle([
        "....cc....",
        "....cc....",
        "...cccc...",
        "....gg....",
        "x..glLg..x",
        ".xgllLLgx.",
        ".gl*llLLg.",
        "xgllllllgx",
        ".gllllllg.",
        ".xgllllgx.",
        "x..gggg..x",
    ], FRENZYJ, SEALED, 0.6, {"x": ((255, 90, 70, 255), 0.8)})
    m["poison_potion"] = _bottle([
        "....cc....",
        "....cc....",
        "....gg....",
        "...gllg...",
        "..glLlLg..",
        "..gl*lLg..",
        ".glllllqg.",
        ".gllllqlg.",
        "gllllwlllg",
        "glllqllllg",
        ".gllqllllg.",
        "..gggggg..",
    ], POISONJ, CAPPED, 0.4, {"q": ((230, 70, 60, 255),), "w": ((240, 230, 210, 255),)})
    m["cooked_urchin"] = draw([
        "..............",
        "....s..s..s...",
        ".....s.s.s....",
        "...ssssssss...",
        "..sRRRRRRRRs..",
        ".ssRrrRrrRRss.",
        "..sRrrrrrrRs..",
        "..sRRrrRrrRs..",
        "...ssssssss...",
    ], {"s": (SHELL, 0), "R": (ROE, 0), "r": (ROE, 2)})
    return m


def art(outline):
    return {k: outline(cv, darken=3) for k, cv in icons().items()}
