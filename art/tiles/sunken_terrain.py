"""Sunken Gardens terrain. Exports to the Godot project:
  terrain_atlas.png : column = 4-bit neighbour mask, row = material*3 + variant
  walls_atlas.png   : column = variant, row = material
Material order MUST match `enum Mat` in game/scripts/world.gd.
"""
import random

from pixelkit import ramp, R
from pixelkit.catalog import write_manifest
from pixelkit.tiles import block, autotiles, wall, atlas_grid, preview_map, pebbles

VARIANTS = 3
EXPORT = {"terrain_atlas": "game/assets/tiles/terrain_atlas.png",
          "walls_atlas": "game/assets/tiles/walls_atlas.png"}
REVIEW = ["terrain_preview"]

# deep-sea palette: everything in the terrain leans blue and dark so the reef life pops
seasand = ramp("seasand", "#e4cf9c", dark=3, light=2, hue_shift=0.02)     # reef: pale cream sand
coral = ramp("coralstone", "#6c5a92", dark=3, light=2, hue_shift=0.015)
reef = ramp("reefrock", "#36546e", dark=3, light=2, hue_shift=0.015)
cave = ramp("caverock", "#232a48", dark=3, light=2, hue_shift=0.015)
algae = ramp("algae", "#2a9c90", dark=2, light=2)
sandlip = ramp("sandlip", "#f6e8c2", dark=2, light=2)
goldsand = ramp("goldsand", "#e6a434", dark=3, light=2, hue_shift=0.02)   # kelp forest: golden sand
goldlip = ramp("goldlip", "#f8cc5c", dark=2, light=2)
mossrock = ramp("mossrock", "#323c36", dark=3, light=2, hue_shift=0.01)   # kelp forest: dark rock
moss = ramp("moss", "#5c9e2c", dark=2, light=2)
sediment = ramp("sediment", "#9c5430", dark=3, light=2, hue_shift=0.015)   # rocky reef: orange-brown sediment rock
rustlip = ramp("rustlip", "#d08a52", dark=2, light=2)
pebbled = ramp("pebbled", "#7c5a40", dark=3, light=2, hue_shift=0.02)      # rocky reef: pebble bed
pebble_cols = [ramp("peb_orange", "#e0803c", dark=2, light=2), ramp("peb_red", "#b04a34", dark=2, light=2),
               ramp("peb_tan", "#d4b080", dark=2, light=2), ramp("peb_grey", "#8a8a8e", dark=2, light=2)]
beigelip = ramp("beigelip", "#ecd8a8", dark=2, light=2)
hardsand = ramp("hardsand", "#b8864e", dark=3, light=2, hue_shift=0.02)
copper_ore = ramp("copper_ore", "#e08a4a", dark=2, light=2)
ice = ramp("ice", "#b4d2ea", dark=3, light=2, hue_shift=0.01)              # arctic: pale glassy ice
frostlip = ramp("frostlip", "#e6f4fc", dark=2, light=2)
blueice = ramp("blueice", "#5486c0", dark=3, light=2, hue_shift=0.01)      # arctic: dense glacial ice
silt = ramp("silt", "#8c9eae", dark=3, light=2, hue_shift=0.015)           # arctic: pale blue-grey silt
siltlip = ramp("siltlip", "#c2d0dc", dark=2, light=2)
frostrock = ramp("frostrock", "#4a5668", dark=3, light=2, hue_shift=0.015)  # arctic: ice-crusted stone

DESCS = {
    "sand": "Seabed sand: pale blue-grey silt with ripples. Light lip on exposed tops. Most common surface.",
    "coral": "Coralstone: dusky violet porous reef stone with teal algae on top. Reef hills and the arch.",
    "reef": "Reef rock: dark blue pebbly rock under the seabed; the main underground mass.",
    "cave": "Cave rock: near-black blue stone below ~38 tiles depth.",
    "copper": "Copper ore: reef rock with orange ore nuggets and glints. Starter resource near caves.",
    "hardsand": "Hardened sand: compacted, layered sand under the loose seabed sand (4-14 tiles deep).",
    "goldsand": "Golden sand: the warm yellow seabed of the Kelp Forest.",
    "sediment": "Sediment rock: layered orange-brown Rocky Reef stone; boulders, outcrops and the great pillars.",
    "pebbles": "Pebble bed: Rocky Reef seabed packed with orange, red, tan and grey pebbles.",
    "mossrock": "Mossy rock: dark Kelp Forest boulders with green algae growing over the exposed tops.",
    "ice": "Sea ice: pale, glassy blue-white ice with fracture lines and glints. The frozen ceiling and the huge icebergs of Arctic Waters; stays luminous deep inside.",
    "blueice": "Glacial ice: dense deep-blue ice with trapped air bubbles; bands and cores inside the big icebergs.",
    "silt": "Arctic silt: flat pale blue-grey seabed of Arctic Waters with faint ripples.",
    "frostrock": "Frost rock: dark grey-blue stone crusted with frost; Arctic seabed boulders and bedrock.",
}

# (name, ramp, style, specks, lip)
MATERIALS = [
    ("sand", seasand, "ripple", 2, sandlip),
    ("coral", coral, "porous", 2, algae),
    ("reef", reef, "pebble", 2, algae),
    ("cave", cave, "pebble", 2, None),
    ("copper", reef, "pebble", 1, algae),
    ("hardsand", hardsand, "strata", 2, sandlip),
    ("goldsand", goldsand, "ripple", 2, goldlip),
    ("mossrock", mossrock, "pebble", 2, moss),
    ("sediment", sediment, "pebble", 2, rustlip),
    ("pebbles", pebbled, "pebble", 1, beigelip),
    ("ice", ice, "ripple", 1, frostlip),
    ("blueice", blueice, "pebble", 1, frostlip),
    ("silt", silt, "ripple", 2, siltlip),
    ("frostrock", frostrock, "pebble", 2, frostlip),
]


def _ice_detail(t, rmp, v, bubbles):
    """Glassy ice: diagonal sheen streaks, a thin fracture line, trapped air bubbles."""
    rr = random.Random(300 + v * 13 + bubbles)
    n = len(rmp)
    for _ in range(2):                                   # diagonal sheen
        x0, y0 = rr.randrange(8), rr.randrange(8)
        for k in range(rr.randint(2, 4)):
            t.set((x0 + k) % 8, (y0 - k) % 8, rmp[n - 1] if k % 2 == 0 else rmp[n - 2])
    x, y = rr.randrange(1, 7), rr.randrange(8)           # fracture
    for k in range(rr.randint(3, 5)):
        t.set(x % 8, y % 8, rmp[1])
        x += rr.choice((1, 1, 0))
        y += 1
    for _ in range(bubbles):
        bx, by = rr.randrange(8), rr.randrange(8)
        t.set(bx, by, rmp[n - 1])



def textures(i, name, rmp, style, n):
    out = []
    for v in range(VARIANTS):
        t = block(rmp, 10 * i + v, style, n + v)
        if name == "pebbles":
            for k, pr in enumerate(pebble_cols):
                pebbles(t, pr, random.Random(500 + v * 7 + k), 3)
        if name == "sediment":                       # dark cracks
            rr = random.Random(77 + v)
            for _ in range(2):
                x, y = rr.randrange(1, 7), rr.randrange(1, 6)
                for k in range(rr.randint(2, 3)):
                    t.set(x, y + k, sediment[0])
                    x = max(0, min(7, x + rr.choice((-1, 0, 1))))
        if name == "ice":
            _ice_detail(t, rmp, v, 0)
        if name == "blueice":
            _ice_detail(t, rmp, v, 3)
        if name == "frostrock":                      # frost crystals in the cracks
            rr = random.Random(90 + v)
            for _ in range(2):
                t.set(rr.randrange(8), rr.randrange(8), frostlip[2])
        if name == "copper":
            pebbles(t, copper_ore, random.Random(99 + v), 2, glint=True)
        out.append(t)
    return out


def build():
    rows, walls, mats = [], [], {}
    for i, (name, rmp, style, n, lip) in enumerate(MATERIALS):
        texs = textures(i, name, rmp, style, n)
        sets = [autotiles(t, rmp, lip, seed=i * 10 + v) for v, t in enumerate(texs)]
        rows += sets
        walls.append([wall(t, tint=(6, 12, 30), k=0.36) for t in texs])
        mats["SCRAOHGMXPIBLF"[i]] = sets
    write_manifest("assets/tiles/tiles.json", [
        {"name": name, "category": "tile", "desc": DESCS[name], "file": "assets/tiles/terrain_atlas.png",
         "atlas_rows": [i * VARIANTS, i * VARIANTS + VARIANTS - 1], "variants": VARIANTS, "edge_masks": 16,
         "has_wall": True}
        for i, (name, *_ ) in enumerate(MATERIALS)])
    # item icons (8x8; the UI draws them 2x): isolated block + framed wall swatch
    item_ids = ["sand", "coralstone", "reefrock", "caverock", "copper_ore", "hardsand", "golden_sand", "mossy_rock", "sediment_rock", "pebbles",
                "ice", "blue_ice", "silt", "frost_rock"]
    wall_ids = ["sand_wall", "coral_wall", "reef_wall", "cave_wall", None, "hardsand_wall", None, None, None, None,
                "ice_wall", None, None, None]
    out_icons = {}
    for i, (name, rmp, *_ ) in enumerate(MATERIALS):
        out_icons[item_ids[i]] = rows[i * VARIANTS][0]
        if wall_ids[i]:
            w = walls[i][0].copy()
            for k in range(8):
                for (x, y) in ((k, 0), (k, 7), (0, k), (7, k)):
                    w.set(x, y, tuple(int(v * 0.6) for v in w.get(x, y)[:3]))
            out_icons[wall_ids[i]] = w
    for k, v in out_icons.items():
        EXPORT["icon_" + k] = f"game/assets/items/{k}.png"
    test = [
        "..........................",
        "....RR...........CCC......",
        "...RRRR...SS....CCCCC.....",
        "SSSSSSSSSSSSS..CC...CC..SS",
        "SSSSSRRRRRSSSSSCC...CCSSSS",
        "SSRRRRRAAARRRRHHHHHHHHSSSS",
        "SRRRRR....RRRRRRRRRRRRRRRR",
        "RRRRR......RRRAARR....RRRR",
        "RRRCC.......RRRRR......OOO",
        "GGGGGGMMMMGGGGGGGGMMMGGGGG",
        "CCCCCCC..CCCCCCCCCC..CCCCC",
        "....XX.....X.......XXX....",
        "...XXXX...XXX.SS..XXXXX...",
        "PPPXXXXPPPPPPSSSSPPXXXPPPP",
        "XXXXXXXXXXXXXXXXXXXXXXXXXX",
        "IIIIIIIIIIIIIIIIIIIIIIIIII",
        "IIBBBIIIII...IIIIBBBIIIIII",
        "..IBII..I.....III.IBI..I..",
        "...I..........I.....I.....",
        "..........................",
        "......F..........FF.......",
        "LLLLLFFFLLLLLLLLLFFFFLLLLL",
        "LLLLLLLLLLLLLLLLLLLLLLLLLL",
    ]
    out = {"terrain_atlas": atlas_grid(rows), "walls_atlas": atlas_grid(walls),
           "terrain_preview": preview_map(test, mats)}
    out.update({"icon_" + k: v for k, v in out_icons.items()})
    return out
