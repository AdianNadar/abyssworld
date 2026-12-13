"""Player merfolk. 32x32 frames. Exports idle + swim sheets to the Godot project."""
from pixelkit import ramp, R
from pixelkit.catalog import write_manifest
from pixelkit.merfolk import Mermaid, MerLook, idle_cycle, swim_cycle

EXPORT = {"mer_idle": "game/assets/characters/mer_idle.png",
          "mer_swim": "game/assets/characters/mer_swim.png"}

# 7x7 head, facing right. H hair, S skin, w/p eye, f ear-fin
HEAD = """
..JJH..
.JHHHHh
JHHTTTH
HHfSwpS
HfFSSSS
.HhsSSs
...ss..
"""


def look():
    return MerLook(skin=R.skin,
                   hair=ramp("mer_hair", "#e0508a", dark=2, light=2),
                   tail=ramp("mer_tail", "#1fb5a8", dark=2, light=2),
                   fin=ramp("mer_fin", "#5fe8d8", dark=2, light=2),
                   top=ramp("mer_top", "#9b5de5", dark=2, light=2),
                   belt=ramp("mer_belt", "#f3e6c8", dark=2, light=1))


def build():
    write_manifest("assets/characters/characters.json", [
        {"name": "mer_idle", "category": "character", "file": "assets/characters/mer_idle.png", "frames": 8, "frame_size": [32, 32],
         "desc": "Player merfolk, idle: upright treading water. Tail wave, fluke flap, sculling arms, drifting hair. 7 fps."},
        {"name": "mer_swim", "category": "character", "file": "assets/characters/mer_swim.png", "frames": 8, "frame_size": [32, 32],
         "desc": "Player merfolk, swimming: horizontal, strong tail kick, breaststroke arms, streaming hair. Tilted toward swim direction in-engine; fps scales with speed."}])
    m = Mermaid(look(), HEAD)
    return {"mer_idle": [m.frame(p) for p in idle_cycle(8)],
            "mer_swim": [m.frame(p) for p in swim_cycle(8)]}
