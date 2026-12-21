"""Player merfolk. 32x32 frames. Exports idle + swim sheets to the Godot project."""
import json
import os

from pixelkit import ramp, R, hd
from pixelkit.catalog import write_manifest, GAME
from pixelkit.merfolk import Mermaid, MerLook, idle_cycle, swim_cycle, ride_cycle, cast_cycle, drink_cycle, sit_cycle

EXPORT = {"mer_idle": "game/assets/characters/mer_idle.png",
          "mer_swim": "game/assets/characters/mer_swim.png",
          "mer_ride": "game/assets/characters/mer_ride.png",
          "mer_cast": "game/assets/characters/mer_cast.png",
          "mer_drink": "game/assets/characters/mer_drink.png",
          "mer_sit": "game/assets/characters/mer_sit.png"}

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


# Character creation: the player picks a ramp per slot. The game palette-swaps the sheets
# (shaders/palette_swap.gdshader): every colour of a slot's default ramp is replaced by the
# same index of the chosen ramp. Option 0 of each slot is the default look above.
OPTIONS = {
    "hair": [("Coral Pink", "#e0508a"), ("Ink Black", "#3a3448"), ("Sand Blonde", "#e8c060"), ("Kelp Brown", "#8a5a34"),
             ("Ember Red", "#d8482c"), ("Lagoon Blue", "#3a8ae0"), ("Pearl White", "#d8d8e8"), ("Sea Green", "#3cb878")],
    "skin": [("Warm", "#e2a27c"), ("Fair", "#f0c8a8"), ("Tan", "#c07e52"), ("Deep", "#8a5a3c"), ("Dark", "#5e3c2a"),
             ("Sea Blue", "#7ab0d0"), ("Pale Green", "#a0d0a0")],
    "tail": [("Teal", "#1fb5a8"), ("Violet", "#8a4ad8"), ("Ruby", "#d03a52"), ("Gold", "#d8a030"), ("Deep Blue", "#2a5ad0"),
             ("Emerald", "#2a9a4a"), ("Silver", "#9aa6b8"), ("Coral", "#f07858")],
    "top": [("Amethyst", "#9b5de5"), ("Shell Pink", "#f08aa0"), ("Sea Foam", "#5ad8c0"), ("Sunset", "#f09040"),
            ("Midnight", "#3a4a8a"), ("Kelp", "#5a9a3a"), ("Pearl", "#e8e2f0")],
}
# the fin follows the tail: a lighter, more cyan-shifted tone of the same hue family
FIN_OF = {"#1fb5a8": "#5fe8d8"}


def _fin_for(tail_hex):
    if tail_hex in FIN_OF:
        return FIN_OF[tail_hex]
    r, g, b = (int(tail_hex[i:i + 2], 16) for i in (1, 3, 5))
    return "#%02x%02x%02x" % tuple(min(255, int(c + (255 - c) * 0.38)) for c in (r, g, b))


def write_looks():
    """game/data/looks.json: default ramps per slot + the alternatives (not a manifest: no art)."""
    lk = look()
    def rgb(rp):
        return [list(c[:3]) for c in rp]
    slots = {"hair": rgb(lk.hair), "skin": rgb(lk.skin), "tail": rgb(lk.tail), "fin": rgb(lk.fin), "top": rgb(lk.top)}
    seen = {}
    for k, cs in slots.items():
        for c in cs:
            assert tuple(c) not in seen, f"look colour {c} shared by {seen.get(tuple(c))} and {k}"
            seen[tuple(c)] = k
    opts = {}
    for slot, lst in OPTIONS.items():
        opts[slot] = []
        for i, (name, hx) in enumerate(lst):
            kw = dict(dark=2, light=2) if slot != "skin" else {}
            o = {"name": name, "ramp": slots[slot] if i == 0 else rgb(ramp(f"look_{slot}_{i}", hx, **kw))}
            if slot == "tail":
                o["fin"] = slots["fin"] if i == 0 else rgb(ramp(f"look_fin_{i}", _fin_for(hx), dark=2, light=2))
            opts[slot].append(o)
    p = os.path.join(GAME, "data", "looks.json")
    with open(p, "w") as f:
        json.dump({"slots": slots, "options": opts}, f, indent=1)
    print("  looks ->", os.path.relpath(p))


def build():
    write_looks()
    poses = {"mer_idle": idle_cycle(8), "mer_swim": swim_cycle(8), "mer_ride": ride_cycle(6), "mer_cast": cast_cycle(),
             "mer_drink": drink_cycle(4), "mer_sit": sit_cycle(4)}
    m = Mermaid(look(), HEAD)
    # per frame, the top-left of the 7x7 head (worn hats are drawn from it: player.gd _tick_hat)
    heads = {k: [list(m._head_origin(p)) for p in ps] for k, ps in poses.items()}
    entries = [
        {"name": "mer_idle", "category": "character", "file": "assets/characters/mer_idle.png", "frames": 8, "frame_size": [32, 32],
         "desc": "Player merfolk, idle: upright treading water. Tail wave, fluke flap, sculling arms, drifting hair. 7 fps."},
        {"name": "mer_swim", "category": "character", "file": "assets/characters/mer_swim.png", "frames": 8, "frame_size": [32, 32],
         "desc": "Player merfolk, swimming: horizontal, strong tail kick, breaststroke arms, streaming hair. Tilted toward swim direction in-engine; fps scales with speed."},
        {"name": "mer_ride", "category": "character", "file": "assets/characters/mer_ride.png", "frames": 6, "frame_size": [32, 32],
         "desc": "Player merfolk riding the dolphin mount: leaning forward, tail laid back along its back, hands on the dorsal fin, hair streaming."},
        {"name": "mer_cast", "category": "character", "file": "assets/characters/mer_cast.png", "frames": 3, "frame_size": [32, 32],
         "desc": "Player merfolk throwing Octo's Arm: wind-up, throw, hold (arm out, braced). The tentacle is drawn in game from the front hand."},
        {"name": "mer_drink", "category": "character", "file": "assets/characters/mer_drink.png", "frames": 4, "frame_size": [32, 32],
         "desc": "Player merfolk drinking fish juice: lifts the bottle, tips it, lowers it."},
        {"name": "mer_sit", "category": "character", "file": "assets/characters/mer_sit.png", "frames": 4, "frame_size": [32, 32],
         "desc": "Player merfolk sitting on the Gold Throne: leaning back, tail laid forward over the seat, hands in the lap; a slow breath."}]
    for e in entries:
        e["heads"] = heads[e["name"]]
    write_manifest("assets/characters/characters.json", entries)
    lk = look()

    def detail(cv):
        """HD only (no-op at 1x): tail scales, fin rays, hair strands - colours stay on each
        slot's ramp so the palette swap still recolours everything."""
        hd.ramp_shift(cv, lk.tail, lambda X, Y: Y % 2 == 0 and (X + Y // 2 % 2 * 2) % 4 == 0, -1)
        hd.ramp_shift(cv, lk.tail, lambda X, Y: Y % 2 == 1 and (X + Y // 2 % 2 * 2) % 4 == 1, 1)
        hd.ramp_shift(cv, lk.fin, lambda X, Y: (X + Y) % 3 == 0, -1, interior=False)
        hd.ramp_shift(cv, lk.hair, lambda X, Y: (X - Y) % 4 == 0, -1)
        hd.ramp_shift(cv, lk.hair, lambda X, Y: (X - Y) % 4 == 2, 1)
        return cv
    return {k: [detail(m.frame(p)) for p in ps] for k, ps in poses.items()}
