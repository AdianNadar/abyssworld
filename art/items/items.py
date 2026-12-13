"""Items: icons (12x12, drawn 2x in the UI), HUD art, mining cracks, spawn beacon,
and the item database game/assets/items/items.json that the game loads.

Block and wall icons are exported by art/tiles/sunken_terrain.py (same textures as the world).
Item types: block | wall | tool | weapon | light | armor | accessory | material | furniture
Also writes the crafting recipes, game/assets/items/recipes.json.
"""
import random

import numpy as np

from pixelkit import Canvas, R, ramp, shade
from pixelkit.catalog import write_manifest

EXPORT = {}
REVIEW = ["items_lineup"]

wood = ramp("tool_wood", "#8a5a3a", dark=2, light=2)
pearl = ramp("pearl", "#e8e2f0", dark=3, light=1)
shellp = ramp("shell_pink", "#f08aa0", dark=2, light=2)
teal = ramp("tool_teal", "#22c3b0", dark=2, light=2)
stone = ramp("ancient", "#5e7a8a", dark=3, light=2)
heart_r = ramp("heart", "#f03a56", dark=3, light=3)
heart_empty_r = ramp("heart_empty", "#3a3658", dark=2, light=2)


HEART_MASK = """
..xxx...xxx..
.xxxxx.xxxxx.
xxxxxxxxxxxxx
xxxxxxxxxxxxx
xxxxxxxxxxxxx
xxxxxxxxxxxxx
.xxxxxxxxxxx.
..xxxxxxxxx..
...xxxxxxx...
....xxxxx....
.....xxx.....
......x......
"""


def heart(rmp, shine):
    """13x12 heart, shaded from the top-left: dark rim, soft lobes, darker lower-right,
    white shine on the left lobe."""
    rows = HEART_MASK.strip("\n").split("\n")
    W, H = len(rows[0]), len(rows)
    cv = Canvas(W, H)
    inside = {(x, y): rows[y][x] == "x" for y in range(H) for x in range(W)}
    n = len(rmp) - 1
    for (x, y), ins in inside.items():
        if not ins:
            continue
        edge = any(not inside.get((x + dx, y + dy), False) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        # light from top-left: k in 0..1
        k = 1.0 - ((x / W) * 0.45 + (y / H) * 0.75)
        i = 1 + round(k * (n - 2))
        cv.set(x, y, rmp[max(1, i - 1)] if edge else rmp[min(n - 1, i)])
    if shine:
        for (x, y) in ((3, 2), (2, 3), (3, 3), (2, 4)):
            cv.set(x, y, rmp[n])
        cv.set(9, 3, rmp[n - 1])
    return shade.outline(cv, darken=3)
cord = ramp("cord", "#c9a86a", dark=2, light=1)
goldr = ramp("trident_gold", "#f2b632", dark=3, light=2)
bone = ramp("bone", "#e6dcc4", dark=3, light=1)
kelpr = ramp("fiber", "#5c9a3a", dark=2, light=2)
coralp = ramp("furn_coral", "#b4609a", dark=3, light=2)
scale_r = ramp("scale", "#4fb8d8", dark=2, light=2)
glandr = ramp("gland", "#5ff0c8", dark=2, light=2)


def trident(barbed=False):
    """Diagonal trident, butt bottom-left, prongs top-right."""
    cv = Canvas(12, 12)
    sh = bone if barbed else wood
    for x in range(1, 8):
        cv.set(x, 11 - x, sh[2] if x % 2 else sh[3])
    cv.set(0, 11, goldr[1])
    for (x, y) in [(5, 2), (6, 3), (7, 4), (8, 5), (9, 6)]:       # crossbar
        cv.set(x, y, goldr[2])
    for (x, y) in [(8, 3), (9, 2), (10, 1), (11, 0)]:               # centre prong
        cv.set(x, y, goldr[4] if y < 2 else goldr[3])
    for (x, y) in [(6, 1), (7, 0), (10, 5), (11, 4)]:               # side prongs
        cv.set(x, y, goldr[3])
    if barbed:
        for (x, y) in [(4, 1), (11, 6), (9, 0), (11, 2)]:
            cv.set(x, y, bone[3])
    return shade.outline(cv, darken=3)


FANG = """
.aaa..
abbba.
.abba.
.abb..
..ab..
..a...
"""
SCALE = """
..aaaa..
.abbbba.
abcWcbba
abccccba
.abccba.
..abba..
...aa...
"""
GLAND = """
..aa..
.aGGa.
aGYYGa
aGYYGa
.aGGa.
..aa..
"""
SPINE = """
a.......
.ab.....
..ab....
...ab...
....ab..
.....ab.
......bb
"""
FIBER = """
.a....a.
.ab..ab.
..ab.b..
..abb...
...bb...
..bbab..
.b...ab.
b.....a.
"""
WORKBENCH = """
.aaaaaaaaaaaaaa.
abbbbbbbbbbbbbba
.cccccccccccccc.
..d..........d..
..d.ss...ee..d..
..d.ss...ee..d..
..d..........d..
.dd..........dd.
"""
TABLE = """
aaaaaaaaaaaaaaaa
bbbbbbbbbbbbbbbb
.cccccccccccccc.
.......dd.......
.......dd.......
.......dd.......
.......dd.......
.......dd.......
......dddd......
.....dddddd.....
"""
CHAIR = """
.a......
.ab.....
.ab.....
.ab.....
.ab.....
.abbbbb.
.cccccc.
.d....d.
.d....d.
.d....d.
"""


def door(open_):
    w = 3 if open_ else 8
    cv = Canvas(w, 24)
    cv.rect(0, 0, w - 1, 23, coralp[1])
    if w > 3:
        cv.rect(1, 1, w - 2, 22, coralp[2])
        for y in (5, 12, 19):
            cv.line(1, y, w - 2, y, kelpr[2])
        cv.set(w - 2, 13, pearl[3], 0.5)
    else:
        cv.rect(1, 1, 1, 22, coralp[3])
    return shade.outline(cv, darken=3)


def icon(art, key, glow=None):
    cv = Canvas.from_ascii(art, key, glow=glow)
    return shade.outline(cv, darken=3)


SHOVEL = """
........aaa.
.......abbba
.......bcccb
.......bccb.
......wabba.
.....w..a...
....w.......
...w........
..w.........
.w..........
gg..........
gg..........
"""
EXCAVATOR = """
..aabbbbaa..
.ab......ba.
.a...w....a.
.....w......
.....w......
.....w......
.....w......
.....w......
....ggg.....
....ggg.....
"""
LANTERN = """
....hh....
...h..h...
..mmmmmm..
..mGGGGm..
..mGYYGm..
..mGYYGm..
..mGGGGm..
..mmmmmm..
...mmmm...
"""
HELM = """
...aaaaa...
..abbbbba..
.abcbcbcba.
.abbbbbbba.
.ab.....ba.
.a.......a.
"""
MAIL = """
.aa....aa.
abba..abba
abbbbbbbba
.bcbcbcbb.
.bbcbcbcb.
.bcbcbcbb.
.bbbbbbbb.
..bbbbbb..
"""
GREAVES = """
.aaaaaa.
.abbbba.
.ab..ba.
.ab..ba.
.ab..ba.
cab..bac
cc....cc
"""
CHARM = """
a......a
.a....a.
..a..a..
...pp...
..pPWp..
..pPPp..
...pp...
"""
ANKLET = """
..aaaa..
.a.bb.a.
a.b..b.a
a.b..b.a
.a.bb.a.
..aaaa..
"""
HEART = """
.rr...rr.
rRRr.rRRr
rRWRrRRRr
rRRRRRRRr
.rRRRRRr.
..rRRRr..
...rRr...
....r....
"""
BEACON = """
.......PP.......
......PWPP......
......PPPP......
.......PP.......
....ssssssss....
...sSSSSSSSSs...
....sSSSSSSs....
.....ssssss.....
.......kk.......
......kKkk......
......kGkk......
......kkkk......
......kGkk......
......kkKk......
....kkkkkkkk....
...kKkkkkkkkk...
"""


def cracks():
    rnd = random.Random(3)
    frames = []
    segs = []
    for f in range(4):
        for _ in range(2 + f):
            x, y = rnd.randrange(8), rnd.randrange(8)
            dx, dy = rnd.choice([(1, 0), (0, 1), (1, 1), (1, -1)])
            segs.append([(x + i * dx, y + i * dy) for i in range(rnd.randint(2, 4))])
        cv = Canvas(8, 8)
        for s in segs:
            for (x, y) in s:
                cv.set(x % 8, y % 8, (10, 12, 20, 200))
        frames.append(cv)
    return frames


def beam():
    """Beacon light column: brightest at the base, never fully fading, so it can be stretched
    to the top of the world."""
    H = 64
    cv = Canvas(14, H)
    a = np.zeros((H, 14), np.float32)
    for y in range(H):
        f = 0.35 + 0.65 * (y / (H - 1)) ** 1.5
        for x in range(14):
            d = abs(x - 6.5) / 7
            a[y, x] = f * max(0.0, 1 - d * d) * (1.0 if d < 0.35 else 0.55)
    cv.px[:, :, :3] = (150, 240, 255)
    cv.px[:, :, 3] = (np.ceil(a * 6) / 6 * 110).astype(np.uint8)
    return cv


def build():
    out = {}
    tool_icons = {
        "shell_shovel": icon(SHOVEL, {"a": pearl[1], "b": pearl[2], "c": pearl[3], "w": wood[2], "g": wood[1]}),
        "reef_excavator": icon(EXCAVATOR, {"a": teal[1], "b": teal[3], "w": wood[2], "g": wood[1]}),
        "glow_lantern": icon(LANTERN, {"h": stone[2], "m": shellp[1], "G": R.crystal[3], "Y": R.crystal[5]},
                             glow={"G": 0.7, "Y": 1.0}),
        "shell_helm": icon(HELM, {"a": shellp[1], "b": shellp[2], "c": shellp[3]}),
        "scale_mail": icon(MAIL, {"a": teal[1], "b": teal[2], "c": teal[3]}),
        "fin_greaves": icon(GREAVES, {"a": teal[1], "b": teal[2], "c": R.crystal[4]}),
        "pearl_charm": icon(CHARM, {"a": cord[2], "p": pearl[2], "P": pearl[3], "W": pearl[-1]}, glow={"W": 0.6}),
        "current_anklet": icon(ANKLET, {"a": R.gold[3], "b": R.crystal[4]}, glow={"b": 0.6}),
    }
    tool_icons |= {
        "gold_trident": trident(False),
        "barbed_trident": trident(True),
        "fang": icon(FANG, {"a": bone[1], "b": bone[3]}),
        "fish_scale": icon(SCALE, {"a": scale_r[1], "b": scale_r[2], "c": scale_r[3], "W": scale_r[4]}),
        "glow_gland": icon(GLAND, {"a": glandr[1], "G": glandr[3], "Y": glandr[4]}, glow={"G": 0.7, "Y": 1.0}),
        "puffer_spine": icon(SPINE, {"a": bone[3], "b": cord[2]}),
        "kelp_fiber": icon(FIBER, {"a": kelpr[1], "b": kelpr[3]}),
    }
    for k, cv in tool_icons.items():
        EXPORT[k] = f"game/assets/items/{k}.png"
        out[k] = cv
    fk = {"a": coralp[3], "b": coralp[2], "c": coralp[1], "d": stone[2], "s": pearl[3], "e": R.crystal[4]}
    furniture = {
        "tide_workbench": icon(WORKBENCH, fk),
        "shell_table": icon(TABLE, fk | {"a": pearl[3], "b": pearl[2], "c": pearl[1]}),
        "shell_chair": icon(CHAIR, fk | {"a": pearl[2], "b": pearl[3], "c": pearl[1]}),
        "coral_door": door(False),
        "coral_door_open": door(True),
    }
    for k, cv in furniture.items():
        EXPORT[k] = f"game/assets/items/{k}.png"
        out[k] = cv

    full = heart(heart_r, shine=True)
    empty = heart(heart_empty_r, shine=False)
    for k, cv in (("heart_full", full), ("heart_empty", empty)):
        EXPORT[k] = f"game/assets/ui/{k}.png"
        out[k] = cv
    half = empty                                   # (lineup slot)

    cr = cracks()
    out["crack"] = cr
    EXPORT["crack"] = "game/assets/fx/crack.png"

    bk = {"P": pearl[3], "W": (255, 255, 255), "s": shellp[1], "S": shellp[3],
          "k": stone[2], "K": stone[3], "G": R.crystal[5]}
    bcn = shade.outline(Canvas.from_ascii(BEACON, bk, glow={"P": 1.0, "W": 1.0, "G": 1.0}), darken=3)
    out["beacon"] = bcn
    EXPORT["beacon"] = "game/assets/decor/beacon.png"
    out["beam"] = beam()
    EXPORT["beam"] = "game/assets/fx/beam.png"

    items = [
        # blocks: "tile" = Mat index in world.gd; hardness in seconds at tool power 1
        dict(id="sand", name="Sand", type="block", tile=0, desc="Loose seabed sand."),
        dict(id="coralstone", name="Coralstone", type="block", tile=1, desc="Porous violet reef stone."),
        dict(id="reefrock", name="Reef Rock", type="block", tile=2, desc="Dense blue rock."),
        dict(id="caverock", name="Cave Rock", type="block", tile=3, desc="Hard dark stone from the depths."),
        dict(id="copper_ore", name="Copper Ore", type="block", tile=4, desc="Smelt into copper (later)."),
        dict(id="hardsand", name="Hardened Sand", type="block", tile=5, desc="Compacted sand from under the seabed."),
        dict(id="golden_sand", name="Golden Sand", type="block", tile=6, desc="Warm golden sand from the Kelp Forest."),
        dict(id="mossy_rock", name="Mossy Rock", type="block", tile=7, desc="Dark algae-covered rock from the Kelp Forest."),
        dict(id="sediment_rock", name="Sediment Rock", type="block", tile=8, desc="Layered orange-brown sedimentary stone from the Rocky Reef's boulders and pillars."),
        dict(id="pebbles", name="Pebbles", type="block", tile=9, desc="A packed bed of colourful Rocky Reef pebbles."),
        dict(id="ice", name="Sea Ice", type="block", tile=10, desc="Pale glassy ice cut from an Arctic iceberg."),
        dict(id="blue_ice", name="Glacial Ice", type="block", tile=11, desc="Dense deep-blue ice from an iceberg's core."),
        dict(id="silt", name="Arctic Silt", type="block", tile=12, desc="Pale blue-grey silt from the Arctic seabed."),
        dict(id="frost_rock", name="Frost Rock", type="block", tile=13, desc="Frost-crusted stone from the Arctic seabed."),
        dict(id="sand_wall", name="Sand Wall", type="wall", wall=0, desc="Background wall. Place behind builds."),
        dict(id="coral_wall", name="Coralstone Wall", type="wall", wall=1, desc="Background wall."),
        dict(id="reef_wall", name="Reef Rock Wall", type="wall", wall=2, desc="Background wall."),
        dict(id="cave_wall", name="Cave Rock Wall", type="wall", wall=3, desc="Background wall."),
        dict(id="hardsand_wall", name="Hardened Sand Wall", type="wall", wall=5, desc="Background wall."),
        dict(id="ice_wall", name="Ice Wall", type="wall", wall=10, desc="Background wall of frosted ice."),
        dict(id="shell_shovel", name="Shell Shovel", type="tool", power=1.0, soft_bonus=3.0, tier=1, reach=5, damage=4,
             desc="Starter excavator. Very fast in sand, slow on rock. Right-click: dig walls."),
        dict(id="reef_excavator", name="Reef Excavator", type="tool", power=2.2, soft_bonus=1.5, tier=2, reach=6, damage=6,
             desc="Coral-tipped excavator. Breaks rock and cave stone. Right-click: dig walls."),
        dict(id="glow_lantern", name="Glow Lantern", type="light", light=2.2, place=True,
             desc="Held: widens your light. Click: place it on a surface or wall. Dig to pick back up."),
        dict(id="shell_helm", name="Shell Helm", type="armor", slot="head", defense=2, desc="+2 defense."),
        dict(id="scale_mail", name="Scale Mail", type="armor", slot="body", defense=3, regen=0.5,
             desc="+3 defense, +0.5 regeneration."),
        dict(id="fin_greaves", name="Fin Greaves", type="armor", slot="legs", defense=1, speed=10,
             desc="+1 defense, +10% swim speed."),
        dict(id="pearl_charm", name="Pearl Charm", type="accessory", slot="acc", regen=1.0, desc="+1 regeneration."),
        dict(id="current_anklet", name="Current Anklet", type="accessory", slot="acc", speed=15,
             desc="+15% swim speed."),
        # weapons: range = thrust reach in px, cooldown in s, knockback in px/s
        dict(id="gold_trident", name="Gold Trident", type="weapon", damage=9, range=22, cooldown=0.38,
             knockback=90, desc="A small gilded trident. Click to thrust toward the cursor."),
        dict(id="barbed_trident", name="Barbed Trident", type="weapon", damage=15, range=26, cooldown=0.34,
             knockback=110, desc="Fangs and puffer spines lashed to the gold trident. Hits harder, reaches further."),
        # creature drops
        dict(id="fish_scale", name="Fish Scale", type="material", desc="Iridescent scale. Dropped by reef fish."),
        dict(id="fang", name="Spikefin Fang", type="material", desc="Needle-sharp tooth. Dropped by spikefins and lanternjaws."),
        dict(id="glow_gland", name="Glow Gland", type="material", desc="Still glowing. Dropped by lanternjaws; makes lanterns."),
        dict(id="puffer_spine", name="Puffer Spine", type="material", desc="Stiff venom spine. Dropped by puffers."),
        dict(id="kelp_fiber", name="Kelp", type="material", desc="Rains down from broken giant kelp (several hits) and drops from cut small kelp."),
        # furniture: w x h in cells, placed bottom-left on the cursor, needs floor
        dict(id="tide_workbench", name="Tide Workbench", type="furniture", w=2, h=1, station=True,
             desc="Crafting station. Stand near it to craft furniture, walls and gear."),
        dict(id="shell_table", name="Shell Table", type="furniture", w=2, h=2, desc="A pearly table for your first home."),
        dict(id="shell_chair", name="Shell Chair", type="furniture", w=1, h=2, desc="Somewhere to rest your fins."),
        dict(id="coral_door", name="Coral Door", type="furniture", w=1, h=3, door=True,
             sprite="assets/items/coral_door.png", sprite_open="assets/items/coral_door_open.png",
             desc="Blocks the way when closed. Right-click to open or close."),
    ]
    for it in items:
        it["icon"] = f"assets/items/{it['id']}.png"
        it["stack"] = {"block": 999, "wall": 999, "material": 999, "light": 99, "furniture": 99}.get(it["type"], 1)
    write_manifest("assets/items/items.json", [
        dict(it, name_id=it["id"], category="item", file=it["icon"],
             **{"desc": it["desc"]}) | {"name": it["id"], "display": it["name"]} for it in items])
    B = "tide_workbench"
    recipes = [
        dict(output="tide_workbench", count=1, inputs=[["coralstone", 10], ["kelp_fiber", 3]], station=""),
        dict(output="shell_table", count=1, inputs=[["coralstone", 8], ["fish_scale", 3]], station=B),
        dict(output="shell_chair", count=1, inputs=[["coralstone", 4], ["fish_scale", 1]], station=B),
        dict(output="coral_door", count=1, inputs=[["coralstone", 6], ["kelp_fiber", 2]], station=B),
        dict(output="glow_lantern", count=2, inputs=[["glow_gland", 1], ["coralstone", 2]], station=B),
        dict(output="barbed_trident", count=1, inputs=[["gold_trident", 1], ["fang", 4], ["puffer_spine", 3]], station=B),
        dict(output="sand_wall", count=4, inputs=[["sand", 1]], station=B),
        dict(output="hardsand_wall", count=4, inputs=[["hardsand", 1]], station=B),
        dict(output="coral_wall", count=4, inputs=[["coralstone", 1]], station=B),
        dict(output="reef_wall", count=4, inputs=[["reefrock", 1]], station=B),
        dict(output="cave_wall", count=4, inputs=[["caverock", 1]], station=B),
    ]
    names = {it["id"]: it["name"] for it in items}
    write_manifest("assets/items/recipes.json", [
        dict(r, name=f"craft_{r['output']}", category="recipe", file=f"assets/items/{r['output']}.png",
             desc=f"{r['count']}x {names[r['output']]} <- " + " + ".join(f"{n} {names[i]}" for i, n in r["inputs"])
             + (f" (at {names[r['station']]})" if r["station"] else " (by hand)"))
        for r in recipes])
    write_manifest("assets/ui/ui.json", [
        {"name": "hearts", "category": "ui", "file": "assets/ui/heart_full.png",
         "desc": "Life hearts (full/empty), 10 hearts = 100 life, top-right HUD. Each heart refills smoothly (fades/fills in) while regenerating."},
        {"name": "crack", "category": "fx", "file": "assets/fx/crack.png", "frames": 4,
         "desc": "Mining progress overlay, 4 stages."},
        {"name": "beacon", "category": "decor", "kind": "landmark", "file": "assets/decor/beacon.png",
         "desc": "Tide Beacon: spawn point. Glowing pearl on an ancient pedestal, light beam, rising sparkles.", "glow": True},
    ])

    line_items = list(tool_icons.values()) + list(furniture.values()) + [full, half, empty, bcn] + cr
    W = sum(c.w + 3 for c in line_items) + 4
    lin = Canvas(W, 30)
    x = 2
    for c in line_items:
        lin.paste(c, x, 29 - c.h)
        x += c.w + 3
    out["items_lineup"] = lin
    return out
