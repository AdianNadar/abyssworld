"""Player merfolk. 32x32 frames. Exports idle + swim sheets to the Godot project."""
from pixelkit import ramp, R
from pixelkit.catalog import write_manifest
from pixelkit.merfolk import Mermaid, MerLook, idle_cycle, swim_cycle, ride_cycle, cast_cycle, drink_cycle

EXPORT = {"mer_idle": "game/assets/characters/mer_idle.png",
          "mer_swim": "game/assets/characters/mer_swim.png",
          "mer_ride": "game/assets/characters/mer_ride.png",
          "mer_cast": "game/assets/characters/mer_cast.png",
          "mer_drink": "game/assets/characters/mer_drink.png"}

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
         "desc": "Player merfolk, swimming: horizontal, strong tail kick, breaststroke arms, streaming hair. Tilted toward swim direction in-engine; fps scales with speed."},
        {"name": "mer_ride", "category": "character", "file": "assets/characters/mer_ride.png", "frames": 6, "frame_size": [32, 32],
         "desc": "Player merfolk riding the dolphin mount: leaning forward, tail laid back along its back, hands on the dorsal fin, hair streaming."},
        {"name": "mer_cast", "category": "character", "file": "assets/characters/mer_cast.png", "frames": 3, "frame_size": [32, 32],
         "desc": "Player merfolk throwing Octo's Arm: wind-up, throw, hold (arm out, braced). The tentacle is drawn in game from the front hand."},
        {"name": "mer_drink", "category": "character", "file": "assets/characters/mer_drink.png", "frames": 4, "frame_size": [32, 32],
         "desc": "Player merfolk drinking fish juice: lifts the bottle, tips it, lowers it."}])
    m = Mermaid(look(), HEAD)
    return {"mer_idle": [m.frame(p) for p in idle_cycle(8)],
            "mer_swim": [m.frame(p) for p in swim_cycle(8)],
            "mer_ride": [m.frame(p) for p in ride_cycle(6)],
            "mer_cast": [m.frame(p) for p in cast_cycle()],
            "mer_drink": [m.frame(p) for p in drink_cycle(4)]}
