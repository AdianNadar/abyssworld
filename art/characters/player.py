"""Player: one rig, swappable looks. Head/torso drawn once; limbs are procedural."""
from pixelkit import R, ramp
from pixelkit.rig import Rig, Look, walk_cycle, idle

# role letters (see pixelkit/rig.py ROLES):
#   h H J hair (dark/base/light)   s S T skin   w eye white  p pupil
#   a b c d shirt (darkest..light) k K belt     q Q R pants
HEAD = """
...JJJHH..
..JHHHHHHH.
.JHHHHHHHHh
.HHHHHHJJHh
HHHHHTTTTTH
HHHhTSSSwpS
HHhhSSSSwpS
HHhsSSSSSSS
.hhsSSSSSs.
..hssSSSs..
....sss....
"""

TORSO = """
.dccccb.
dcccccbb
dcccccbb
dcccccba
cdcccbba
ccccbbba
ccccbbba
kKKkkkkk
QQQQQqqq
.QQQQqq.
"""


def look_explorer():
    return Look(hair=ramp("hair", "#6b3f27"), skin=R.skin,
                eye_white=(235, 235, 245), eye=(40, 60, 120),
                shirt=ramp("shirt_teal", "#2e8c86", dark=2, light=2),
                belt=ramp("belt", "#4a3326", dark=1, light=1),
                pants=ramp("pants_navy", "#3a4677"),
                shoes=ramp("shoes", "#3b2a22", dark=1, light=1))


def look_miner():
    """NPC = same rig + parts, different ramps. Zero extra animation work."""
    return Look(hair=ramp("hair_grey", "#8d8a96"), skin=ramp("skin_dark", "#8a5a3c"),
                eye_white=(235, 235, 245), eye=(30, 30, 40),
                shirt=ramp("shirt_orange", "#c8622c", dark=2, light=2),
                belt=ramp("belt", "#4a3326", dark=1, light=1),
                pants=ramp("pants_brown", "#5a4636"),
                shoes=ramp("shoes", "#3b2a22", dark=1, light=1))


EXPORT = {"player_walk": "game/assets/characters/player_walk.png",
          "player_idle": "game/assets/characters/player_idle.png"}


def build():
    out = {}
    for name, look in (("player", look_explorer()), ("npc_miner", look_miner())):
        rig = Rig(look, HEAD, TORSO, head_at=(7, 4), torso_at=(8, 15))
        out[f"{name}_idle"] = rig.frame(idle())
        out[f"{name}_walk"] = [rig.frame(p) for p in walk_cycle(8)]
    return out
