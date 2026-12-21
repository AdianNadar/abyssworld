"""Sunken Gardens terrain. Exports to the Godot project:
  terrain_atlas.png : column = 4-bit neighbour mask, row = material*3 + variant
  walls_atlas.png   : column = variant, row = material (first band: natural generated walls,
                      second band: crafted walls, row = material + len(MATERIALS))
Material order MUST match `enum Mat` in game/scripts/world.gd.
"""
import random

from pixelkit import ramp, R, Canvas
from pixelkit.tiles import S
from pixelkit.catalog import write_manifest
from pixelkit.tiles import block, autotiles, wall, atlas_grid, preview_map, pebbles

VARIANTS = 3
EXPORT = {"terrain_atlas": "game/assets/tiles/terrain_atlas.png",
          "terrain_shapes": "game/assets/tiles/terrain_shapes.png",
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
ice = ramp("ice", "#b4d2ea", dark=3, light=2, hue_shift=0.01)              # arctic: pale glassy ice
frostlip = ramp("frostlip", "#e6f4fc", dark=2, light=2)
blueice = ramp("blueice", "#5486c0", dark=3, light=2, hue_shift=0.01)      # arctic: dense glacial ice
silt = ramp("silt", "#8c9eae", dark=3, light=2, hue_shift=0.015)           # arctic: pale blue-grey silt
siltlip = ramp("siltlip", "#c2d0dc", dark=2, light=2)
frostrock = ramp("frostrock", "#4a5668", dark=3, light=2, hue_shift=0.015)  # arctic: ice-crusted stone
wrecksand = ramp("wrecksand", "#a49a86", dark=3, light=2, hue_shift=0.01)  # wrecks: muted grey-beige sand
wrecklip = ramp("wrecklip", "#c2baa6", dark=2, light=2)
graverock = ramp("graverock", "#4c5058", dark=3, light=2, hue_shift=0.01)  # wrecks: dark grey stone
dustlip = ramp("dustlip", "#8c887c", dark=2, light=2)                      # grey silt settled on old wood
hullwood = ramp("hullwood", "#4c3e34", dark=3, light=2, hue_shift=0.01)    # wrecks: dark waterlogged hull planks
deckwood = ramp("deckwood", "#6c5e50", dark=3, light=2, hue_shift=0.01)    # wrecks: bleached deck boards
beamwood = ramp("beamwood", "#3c332e", dark=3, light=2, hue_shift=0.01)    # wrecks: heavy dark timber (masts, ribs)
barnacle = ramp("barnacle", "#b8b4a4", dark=1, light=1)
sulphur = ramp("sulphurstone", "#2a2630", dark=3, light=2, hue_shift=0.01)  # vent: black sulphurous stone
sulphlip = ramp("sulphlip", "#c8b440", dark=2, light=2)                     # yellow sulphur crust
sulphspeck = ramp("sulphspeck", "#d8c848", dark=1, light=2)
magma = ramp("magma", "#c84a18", dark=2, light=3, hue_shift=-0.02)          # vent: glowing magma
magmalip = ramp("magmalip", "#ffb040", dark=2, light=2)
glass = ramp("glass", "#9cc8dc", dark=2, light=3, hue_shift=0.01)           # furnace: glass blocks
glasslip = ramp("glasslip", "#e0f4fc", dark=1, light=1)
iron_ore = ramp("iron_ore", "#b4604c", dark=3, light=3, hue_shift=-0.02)    # deep rust-red iron chunks (never gold-like)
ironrock = ramp("ironrock", "#3a4250", dark=3, light=2, hue_shift=0.01)    # plain grey host stone
gold_ore = ramp("gold_ore", "#f4cc2c", dark=3, light=3, hue_shift=0.04)     # bright gold nuggets
goldrock = ramp("goldrock", "#3c3a48", dark=3, light=2, hue_shift=0.01)     # gold ore's host stone
tiplate = ramp("tiplate", "#6c7c94", dark=3, light=3, hue_shift=0.02)       # titanium plate bricks
marble = ramp("marble", "#d6d2c8", dark=4, light=1, hue_shift=0.01)        # rocky arena: ancient whitish marble
plantmush = ramp("plantmush", "#4e8a34", dark=3, light=2, hue_shift=0.02)  # kelp underground: packed green plant mush
mushlip = ramp("mushlip", "#8cc04a", dark=2, light=2)
deepfrost = ramp("deepfrost", "#2c3546", dark=3, light=2, hue_shift=0.015)  # arctic underground: darker frost-rock wall
marblevein = ramp("marblevein", "#8e909c", dark=1, light=1)
boneblk = ramp("boneblock", "#cfc4a6", dark=3, light=1, hue_shift=0.01)       # wreck bone cave: bone blocks
goldplate = ramp("goldplate", "#d8a838", dark=3, light=2, hue_shift=0.03)    # wreck treasure shrine: gold-plated stone
# crafted building blocks (art/items/furniture.py sets): bricks keep their rock's colour, look built
frostbrick = ramp("frostbrick", "#6c84a0", dark=3, light=2, hue_shift=0.015)
mossbrick = ramp("mossbrick", "#465446", dark=3, light=2, hue_shift=0.01)
coralbrick = ramp("coralbrick", "#9a68b8", dark=3, light=2, hue_shift=0.015)
gravebrick = ramp("gravebrick", "#585c66", dark=3, light=2, hue_shift=0.01)
sandstone = ramp("sandstone", "#c89e6c", dark=3, light=2, hue_shift=0.02)
sandstonelip = ramp("sandstonelip", "#e8cc98", dark=2, light=2)
darkstone = ramp("darkstone", "#2a2634", dark=3, light=2, hue_shift=0.02)   # dark caverns: the only stone down there
darklip = ramp("darklip", "#4a4462", dark=2, light=2)
darkglint = ramp("darkglint", "#8a7cc0", dark=1, light=2)
nestrock = ramp("nestrock", "#3a2a34", dark=3, light=2, hue_shift=0.02)   # dark goliath nests: unbreakable
nestlip = ramp("nestlip", "#6e5458", dark=2, light=1)
nestbone = ramp("nestbone", "#b8ac90", dark=2, light=1)

DESCS = {
    "nestrock": "Evil Nest Block: dark, fleshy maroon stone shot through with fish bones and pale pits; the walls, floor and bowl of the Dark Goliath's grouper nests. Nothing can break it (for now), and nothing can be built in a nest.",
    "darkstone": "Darkstone: near-black violet-grey stone with glassy glints; the Dark Caverns at the bottom of the world are made of nothing else. Needs a tier 4 tool (Crab Axe).",
    "frostbrick": "Frost Rock Bricks: crafted blue-grey bricks in 4-high courses with frosted top edges and pale frost mortar.",
    "mossbrick": "Mossy Rock Bricks: uneven courses of dark green-grey brick with moss growing in the joints and over the faces.",
    "coralbrick": "Coral Bricks: small rounded violet coral bricks, one pore in each, in deep purple mortar.",
    "gravebrick": "Grave Rock Bricks: big dark slabs, cracked, with chipped corners - old graveyard masonry.",
    "sandstone": "Sandstone: smooth warm sandstone in carved bands, made from any sand and reef rock.",
    "bone": "Bone: great bleached bones grown into the rock of the wrecks' bone caves; its walls are grave rock patched with bones.",
    "goldplate": "Gold-plated stone: riveted gold plates over old stone; the walls and floor of the wrecks' treasure shrines.",
    "sand": "Seabed sand: pale blue-grey silt with ripples. Light lip on exposed tops. Most common surface.",
    "coral": "Coralstone: dusky violet porous reef stone with teal algae on top. Reef hills and the arch.",
    "reef": "Reef rock: dark blue pebbly rock under the seabed; the main underground mass.",
    "cave": "Cave rock: near-black blue stone below ~38 tiles depth.",
    "hardsand": "Hardened sand: compacted, layered sand under the loose seabed sand (4-14 tiles deep).",
    "goldsand": "Golden sand: the warm yellow seabed of the Kelp Forest.",
    "sediment": "Sediment rock: layered orange-brown Rocky Reef stone; boulders, outcrops and the great pillars.",
    "pebbles": "Pebble bed: Rocky Reef seabed packed with orange, red, tan and grey pebbles.",
    "mossrock": "Mossy rock: dark Kelp Forest boulders with green algae growing over the exposed tops.",
    "ice": "Sea ice: pale, glassy blue-white ice with fracture lines and glints. The frozen ceiling and the huge icebergs of Arctic Waters; stays luminous deep inside.",
    "blueice": "Glacial ice: dense deep-blue ice with trapped air bubbles; bands and cores inside the big icebergs.",
    "silt": "Arctic silt: flat pale blue-grey seabed of Arctic Waters with faint ripples.",
    "frostrock": "Frost rock: dark grey-blue stone crusted with frost; Arctic seabed boulders and bedrock.",
    "wrecksand": "Wreck sand: muted grey-beige seabed sand of The Wrecks, old and undisturbed, with faint ripples.",
    "graverock": "Grave rock: dark grey stone of The Wrecks; seabed rocks, half-buried stones and bedrock.",
    "hull": "Hull planks: dark, waterlogged ship planking with staggered butt joints, rusted nails and pale barnacles; grey silt settles on exposed tops. The shells of the great wrecks.",
    "deck": "Deck boards: bleached grey-brown boards with rot spots; decks, platforms and broken floors inside the wrecks.",
    "sulphur": "Sulphurstone: black sulphurous stone with yellow sulphur specks around superhot vents. Too hard for any tool yet.",
    "magma": "Magma: glowing orange-red molten rock with bright cracks at a vent's opening. Burns anything that touches it.",
    "marble": "Ancient marble: whitish dressed stone with grey veins; the rocky arena's walls, floor and pillars. Can't be mined.",
    "iron": "Iron ore: reef rock studded with rusty iron nuggets; veins deep underground in every biome.",
    "tiplate": "Titanium Plate Bricks: riveted blue-grey titanium panels with bevelled edges (the S.E.A.P. lab dome; 1 Titanium Bar + 20 Sediment Rock).",
    "gold": "Gold ore: dark stone with bright gold nuggets; small veins of 4-5 deep underground in every biome but the Arctic, half as common as iron.",
    "glass": "Glass: pale clear-blue glass block with diagonal sheen, smelted from sand at the furnace.",
    "plantmush": "Plant mush: soft, packed green plant matter in deposits through the Kelp Forest underground.",
    "deepfrost": "Deep frost rock: the darker frost-rock of the Arctic underground; used for its cave walls.",
    "beam": "Ship timber: heavy dark beams with vertical grain; masts, ribs, keels and support posts.",
}

# (name, ramp, style, specks, lip)
MATERIALS = [
    ("sand", seasand, "ripple", 2, sandlip),
    ("coral", coral, "porous", 2, algae),
    ("reef", reef, "pebble", 2, algae),
    ("cave", cave, "pebble", 2, None),
    ("hardsand", hardsand, "strata", 2, sandlip),
    ("goldsand", goldsand, "ripple", 2, goldlip),
    ("mossrock", mossrock, "pebble", 2, moss),
    ("sediment", sediment, "pebble", 2, rustlip),
    ("pebbles", pebbled, "pebble", 1, beigelip),
    ("ice", ice, "ripple", 1, frostlip),
    ("blueice", blueice, "pebble", 1, frostlip),
    ("silt", silt, "ripple", 2, siltlip),
    ("frostrock", frostrock, "pebble", 2, frostlip),
    ("wrecksand", wrecksand, "ripple", 2, wrecklip),
    ("graverock", graverock, "pebble", 2, dustlip),
    ("hull", hullwood, "planks", 0, dustlip),
    ("deck", deckwood, "boards", 0, dustlip),
    ("beam", beamwood, "beam", 0, dustlip),
    ("sulphur", sulphur, "pebble", 0, sulphlip),
    ("magma", magma, "porous", 1, magmalip),
    ("glass", glass, "ripple", 0, glasslip),
    ("iron", ironrock, "pebble", 1, None),
    ("marble", marble, "ripple", 0, None),
    ("plantmush", plantmush, "porous", 2, mushlip),
    ("deepfrost", deepfrost, "pebble", 2, frostlip),
    ("goldplate", goldplate, "ripple", 0, None),
    ("bone", boneblk, "porous", 1, None),
    ("frostbrick", frostbrick, "brick", 0, frostlip),
    ("mossbrick", mossbrick, "brick", 0, moss),
    ("coralbrick", coralbrick, "brick", 0, None),
    ("gravebrick", gravebrick, "brick", 0, None),
    ("sandstone", sandstone, "brick", 0, sandstonelip),
    ("darkstone", darkstone, "pebble", 1, darklip),
    ("nestrock", nestrock, "porous", 1, nestlip),
    ("gold", goldrock, "pebble", 1, None),
    ("tiplate", tiplate, "brick", 0, None),
]
NAT_ROWS = 40    # the walls atlas: natural rows 0..NAT_ROWS-1 (spare rows padded), crafted rows from NAT_ROWS (== world.NAT)
WOOD = ("planks", "boards", "beam")


def wood(rmp, v, style):
    """Plank textures. planks: 4px hull strakes with staggered butt joints, nails, barnacles.
    boards: wider bleached deck boards with rot spots. beam: vertical-grain heavy timber."""
    rr = random.Random(700 + v * 17 + len(style))
    b = len(rmp) // 2
    t = block(rmp, 0, "ripple", 0)
    t.rect(0, 0, 7, 7, rmp[b])
    if style == "beam":
        for x in range(8):
            tone = rmp[b] if x % 4 else rmp[b - 1]
            for y in range(8):
                t.set(x, y, tone)
        for _ in range(4):                                   # vertical grain streaks
            x, y = rr.randrange(8), rr.randrange(8)
            for k in range(rr.randint(2, 4)):
                t.set(x, (y + k) % 8, rmp[b + 1] if rr.random() < 0.6 else rmp[b - 1])
        if v == 1:                                           # a knot
            t.set(5, 3, rmp[b - 2]); t.set(5, 4, rmp[b - 1]); t.set(4, 3, rmp[b + 1])
        return t
    board = 4
    for y in range(8):
        k = y // board
        tone = [rmp[b], rmp[b - 1], rmp[b + 1]][(k + v) % 3] if style == "boards" else [rmp[b], rmp[b - 1]][(k + v) % 2]
        for x in range(8):
            t.set(x, y, tone)
        if y % board == board - 1:
            for x in range(8):
                t.set(x, y, rmp[b - 2])                      # seam between strakes
    for k in range(8 // board):                               # butt joint + nails per strake
        jx = (rr.randrange(8) + k * 3) % 8
        for y in range(k * board, k * board + board - 1):
            t.set(jx, y, rmp[b - 2])
        t.set((jx + 1) % 8, k * board + 1, (150, 96, 70))    # rusted nail
        for _ in range(2):                                    # grain
            gx, gy = rr.randrange(8), k * board + rr.randrange(board - 1)
            for i in range(rr.randint(2, 3)):
                t.set((gx + i) % 8, gy, rmp[b + 1] if style == "boards" else rmp[b - 1])
    if style == "boards":                                     # rot spots
        for _ in range(2):
            x, y = rr.randrange(8), rr.randrange(8)
            t.set(x, y, rmp[b - 2]); t.set((x + 1) % 8, y, rmp[b - 1])
    else:                                                     # barnacles
        for _ in range(1 + v % 2):
            x, y = rr.randrange(8), rr.randrange(7)
            t.set(x, y, barnacle[2]); t.set(x, y + 1, barnacle[0])
    return t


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



def ore_chunks(t, ore, rr, v):
    """A few ore chunks, different in every variant: one fat nugget, a pair, or a scatter of
    specks. Dark rim, warm body, pale glint; most of the block stays host stone."""
    layouts = [[(3, 2)], [(2, 2), (2, 1)], [(2, 1), (1, 1), (1, 2)]]
    taken = []
    for (w, h) in layouts[v % 3]:
        for _ in range(20):
            x0, y0 = rr.randrange(1, 8 - w), rr.randrange(1, 8 - h)
            if all(abs(x0 - a) > 2 or abs(y0 - b) > 2 for a, b in taken):
                break
        taken.append((x0, y0))
        cells = [(x0 + i, y0 + j) for j in range(h) for i in range(w)]
        for (x, y) in cells:
            for dx, dy in ((1, 0), (0, 1), (-1, 0), (0, -1)):
                q = (x + dx, y + dy)
                if q not in cells and 0 <= q[0] < 8 and 0 <= q[1] < 8:
                    t.set(q[0], q[1], ore[0])
        for (x, y) in cells:
            t.set(x, y, ore[3] if (x - x0) + (y - y0) < 1 else ore[2])
        if w * h > 1:
            t.set(x0, y0, ore[-1])
            t.set(x0 + w - 1, y0 + h - 1, ore[1])


def marble_block(t, v):
    """Polished ancient marble, no joints: a smooth pale face with a faint diagonal sheen.
    v0 carries a soft grey vein, v1 a short hairline crack, v2 a small chipped corner -
    so a wall reads as one polished, partly cracked surface rather than bricks."""
    rr = random.Random(930 + v)
    for y in range(8):
        for x in range(8):
            k = (x + y + v * 3) % 9                     # sparse, broken diagonal sheen
            t.set(x, y, marble[5] if k == 2 and (x * 5 + y * 3 + v) % 4 else marble[4])
    t.set(rr.randrange(8), rr.randrange(8), marble[3])  # a touch of clouding
    if v == 0:                                          # a soft vein drifting across
        x = rr.randrange(8)
        for y in range(8):
            if y % 4 != 3:
                t.set(x % 8, y, marblevein[2])
            x += rr.choice((0, 1))
    elif v == 1:                                        # a short hairline crack
        x, y = rr.randrange(2, 6), rr.randrange(0, 3)
        for k in range(5):
            t.set(x, y, marble[2] if k == 2 else marble[3])
            x = max(0, min(7, x + rr.choice((-1, 0, 1))))
            y += 1
    else:                                               # a small chip off one corner
        t.set(7, 0, marble[2]); t.set(6, 0, marble[3]); t.set(7, 1, marble[3])


def gold_plate(t, v):
    """Riveted gold plates: a bright face with a seam, rivets at the corners and a glint."""
    for y in range(8):
        for x in range(8):
            t.set(x, y, goldplate[3] if (x + y) % 7 else goldplate[4])
    for x in range(8):
        t.set(x, 7, goldplate[1])                      # plate seam
    for y in range(8):
        t.set(7, y, goldplate[1])
    for (x, y) in ((1, 1), (5, 1), (1, 5), (5, 5)):
        t.set(x, y, goldplate[5])
    if v == 1:
        t.set(3, 2, goldplate[5]); t.set(3, 3, (255, 250, 220)); t.set(2, 3, goldplate[5])
    if v == 2:
        t.set(4, 4, goldplate[2]); t.set(5, 4, goldplate[2])


def bone_block(t, v):
    """Bone: bleached, porous bone with a darker marrow pit or two and a lighter ridge."""
    rr = random.Random(300 + v)
    for _ in range(2):
        x, y = rr.randrange(1, 7), rr.randrange(1, 7)
        t.set(x, y, boneblk[0]); t.set(x + 1, y, boneblk[1])
    for x in range(8):
        if rr.random() < 0.5:
            t.set(x, 1 + v, boneblk[-1])


def bone_patches(w, seed):
    """Patches of bones on a grave-rock wall: rough, patchy little femurs and knuckles."""
    rr = random.Random(seed)
    bc = (150, 142, 120)
    hi = (178, 170, 146)
    for _ in range(rr.randint(1, 2)):
        x, y = rr.randrange(0, 6), rr.randrange(0, 8)
        horiz = rr.random() < 0.5
        L = rr.randint(3, 5)
        for k in range(L):
            px, py = (x + k, y) if horiz else (x, (y + k) % 8)
            if 0 <= px < 8:
                w.set(px, py, bc)
        ex, ey = (x + L - 1, y) if horiz else (x, (y + L - 1) % 8)
        for (dx, dy) in ((0, -1), (0, 1)) if horiz else ((-1, 0), (1, 0)):
            if 0 <= ex + dx < 8 and 0 <= ey + dy < 8:
                w.set(ex + dx, ey + dy, hi)
    if rr.random() < 0.6:                              # a knuckle bone
        x, y = rr.randrange(1, 7), rr.randrange(1, 7)
        w.set(x, y, hi); w.set(x + 1, y, bc); w.set(x, y + 1, bc)
    return w


def natural_wall(t, seed):
    """Natural (generated) background wall: darker and rough - broken stone with deep cracks -
    so it never looks like a crafted wall. Natural walls drop nothing when broken."""
    w = wall(t, tint=(4, 8, 20), k=0.26)
    rr = random.Random(seed)
    n = t.w                                            # 8, or 16 for native HD tiles
    dark = tuple(int(c * 0.55) for c in w.get(0, 0)[:3])
    for _ in range(2 if n == 8 else 3):                # deep jagged cracks
        x, y = rr.randrange(n), 0
        while y < n:
            w.set(x, y, dark)
            x = max(0, min(n - 1, x + rr.choice((-1, 0, 1))))
            y += 1
    for _ in range(3 if n == 8 else 10):               # pitted spots
        x, y = rr.randrange(n), rr.randrange(n)
        w.set(x, y, tuple(int(c * 0.7) for c in w.get(x, y)[:3]))
    return w


def brick(name, rmp, v):
    """Crafted bricks, each its own bond: frost = 4-high courses with frosted top edges, mossy =
    uneven 3-high courses with moss in the joints, coral = small rounded bricks with a pore,
    grave = big cracked slabs with chipped corners, sandstone = smooth carved bands."""
    rr = random.Random(700 + 13 * v + len(name))
    t = Canvas(S, S)
    n = S // 8
    D, B, L = rmp[1], rmp[3], rmp[4]
    for y in range(S):
        for x in range(S):
            t.set(x, y, B if rr.random() > 0.12 else rmp[2])
    if name == "tiplate":                                # riveted titanium plates, like the gold plate: a
        for y in range(S):                               # brushed blue-steel face, one diagonal sheen line,
            for x in range(S):                           # a bevel, corner rivets, a glint
                lx, ly = x // n, y // n
                d = lx + ly
                c = rmp[3]
                if ly in (2, 5) and (lx + v) % 4 == 0:
                    c = rmp[2]                           # brushed streaks
                if d == 6:
                    c = rmp[5]                           # the sheen
                elif d in (5, 7):
                    c = rmp[4]
                if lx == 0 or ly == 0:
                    c = rmp[4]
                if lx == 7 or ly == 7:
                    c = rmp[1]
                t.set(x, y, c)
        for (bx, by) in ((1, 1), (6, 1), (1, 6), (6, 6)):  # rivets
            for k in range(n):
                for j in range(n):
                    t.set(bx * n + k, by * n + j, rmp[5])
        if v == 1:
            t.set(3 * n, 3 * n, (236, 246, 255))
        if v == 2:
            for k in range(2 * n):
                t.set(2 * n + k, 4 * n, rmp[2])
        return t
    if name == "sandstone":
        for y in range(S):
            band = (y // (2 * n)) % 2
            for x in range(S):
                c = rmp[3] if band else rmp[4]
                if rr.random() < 0.08:
                    c = rmp[2] if band else rmp[3]
                t.set(x, y, c)
        for x in range(S):                               # carved grooves
            t.set(x, 3 * n, rmp[1])
            t.set(x, 7 * n, rmp[2])
            if (x + v) % 6 == 0:
                t.set(x, 5 * n, rmp[5])
        return t
    courses = {"frostbrick": [(0, 4), (4, 4)], "mossbrick": [(0, 3), (3, 3), (6, 2)],
               "coralbrick": [(0, 4), (4, 4)], "gravebrick": [(0, 4), (4, 4)]}[name]
    blen = {"frostbrick": 4, "mossbrick": 5, "coralbrick": 8, "gravebrick": 8}[name]
    mortar = {"frostbrick": rmp[1], "mossbrick": moss[0], "coralbrick": rmp[0], "gravebrick": rmp[0]}[name]
    for ci, (y0, h) in enumerate(courses):
        off = (ci * blen // 2 + (v % 2) * (blen // 4 if name == "mossbrick" else 0)) % blen
        for y in range(y0 * n, (y0 + h) * n):
            for x in range(S):
                lx = (x // n - off) % blen
                ly = y // n - y0
                if ly == h - 1 or lx == blen - 1:            # joints
                    c = mortar
                    if name == "mossbrick" and rr.random() < 0.2:
                        c = moss[2] if rr.random() < 0.6 else moss[3]
                elif name == "frostbrick" and ly == 0:
                    c = frostlip[1] if lx % 3 == 0 else L      # frost on some top edges
                elif ly == h - 2 or (lx == blen - 2 and name != "coralbrick"):
                    c = D if name != "coralbrick" else rmp[2]
                elif ly == 0 or lx == 0:
                    c = L
                else:
                    continue
                if name == "coralbrick" and ly in (0, h - 2) and lx in (0, blen - 2):
                    c = mortar                                # rounded corners
                if name == "gravebrick" and ly in (0, h - 2) and lx in (0, blen - 2) and rr.random() < 0.5:
                    c = mortar                                # chipped corners
                t.set(x, y, c)
        if name == "coralbrick":                             # a pore in each brick
            for bx in range(-1, S // n // blen + 1):
                px = ((bx * blen + off + 1 + rr.randrange(2)) % (S // n)) * n
                t.set(px, (y0 + 1 + rr.randrange(2)) * n, rmp[1])
    if name == "gravebrick":                                 # cracks
        for _ in range(2):
            x, y = rr.randrange(1, 7), rr.randrange(1, 3) + 4 * rr.randrange(2)
            for k in range(rr.randint(2, 3)):
                t.set(x * n, y * n, rmp[0])
                x = max(0, min(6, x + rr.choice((-1, 1))))
                y = min(7, y + rr.choice((0, 1)))
    if name == "mossbrick":                                  # moss creeping over the faces
        for _ in range(2):
            x, y = rr.randrange(8), rr.choice([c[0] for c in courses])
            t.set(x * n, y * n, moss[3])
            t.set(((x + 1) % 8) * n, y * n, moss[2])
    return t


def _see_through(t, body, edge):
    """Glass: the flat body turns faint (alpha `body`); the frame, sheen and outline stay readable
    (alpha `edge`, the brightest sheen a little more), so it reads as glass on light or dark."""
    import numpy as np
    px = t.px
    a = px[:, :, 3] > 0
    lum = px[:, :, :3].astype(np.int32).sum(-1)
    flat = int(np.median(lum[a])) if a.any() else 0
    out = np.where(np.abs(lum - flat) <= 30, body, edge)
    out = np.where(lum > flat + 90, min(255, edge + 40), out)
    px[:, :, 3] = np.where(a, out, 0).astype(np.uint8)


def textures(i, name, rmp, style, n):
    out = []
    for v in range(VARIANTS):
        if style in WOOD:
            out.append(wood(rmp, v, style))
            continue
        if style == "brick":
            out.append(brick(name, rmp, v))
            continue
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
        if name == "goldplate":
            gold_plate(t, v)
        if name == "bone":
            bone_block(t, v)
        if name == "ice":
            _ice_detail(t, rmp, v, 0)
        if name == "blueice":
            _ice_detail(t, rmp, v, 3)
        if name == "frostrock":                      # frost crystals in the cracks
            rr = random.Random(90 + v)
            for _ in range(2):
                t.set(rr.randrange(8), rr.randrange(8), frostlip[2])
        if name == "sulphur":                        # yellow sulphur specks
            rr = random.Random(130 + v)
            t.set(rr.randrange(8), rr.randrange(8), sulphspeck[1])
        if name == "magma":                          # bright glowing cracks
            rr = random.Random(150 + v)
            x, y = rr.randrange(8), 0
            for k in range(8):
                t.set(x % 8, y, magma[-1] if k % 3 else magma[-2])
                x += rr.choice((-1, 0, 1))
                y += 1
            for _ in range(2):
                t.set(rr.randrange(8), rr.randrange(8), magma[-1])
        if name == "glass":
            for y in range(8):
                for x in range(8):
                    t.set(x, y, glass[3])
            for k in range(8):                       # sheen and frame
                t.set(k, 0, glass[4]); t.set(0, k, glass[4]); t.set(k, 7, glass[1]); t.set(7, k, glass[1])
            for k in range(3):
                t.set(2 + k, 4 - k, glass[-1]); t.set(4 + k, 5 - k, glass[-2])
        if name == "iron":
            ore_chunks(t, iron_ore, random.Random(170 + v), v)
        if name == "gold":
            ore_chunks(t, gold_ore, random.Random(230 + v), v)
        if name == "marble":
            marble_block(t, v)
        if name == "nestrock":                       # fish bones grown into the rock, pale pits
            rr = random.Random(210 + v)
            x, y = rr.randrange(0, 4), rr.randrange(2, 6)
            L = rr.randint(3, 4)
            for k in range(L):
                t.set(x + k, y, nestbone[2])
            t.set(x + L - 1, y - 1, nestbone[3]); t.set(x + L - 1, y + 1, nestbone[1])
            for _ in range(2):
                t.set(rr.randrange(8), rr.randrange(8), nestrock[0])
        if name == "darkstone":                      # glassy glints and a dark fracture
            rr = random.Random(190 + v)
            for _ in range(2):
                x, y = rr.randrange(1, 7), rr.randrange(1, 7)
                t.set(x, y, darkglint[2])
                t.set(x + 1, y, darkglint[1])
            x, y = rr.randrange(8), 0
            for k in range(rr.randint(3, 5)):
                t.set(x, y + k, darkstone[0])
                x = max(0, min(7, x + rr.choice((-1, 0, 1))))
        out.append(t)
    return out


def shapes(tiles):
    """Hammered shapes of one material variant (world.gd SHAPE_*): 1 half block (bottom half),
    2 slope solid bottom-right, 3 bottom-left, 4 top-right, 5 top-left. Columns of the
    top-exposed (or bottom-exposed) edge tile are slid along the cut so the rim follows it."""
    top, bot = tiles[14].phys(), tiles[11].phys()       # per physical pixel (HD: 16 x 16)
    P = top.w
    out = []
    for k in range(1, 6):
        t = Canvas(S, S)
        p = t.phys()
        for x in range(P):
            for y in range(P):
                if k == 1 and y >= P // 2:
                    p.set(x, y, top.get(x, y - P // 2))
                elif k == 2 and y >= P - 1 - x:
                    p.set(x, y, top.get(x, y - (P - 1 - x)))
                elif k == 3 and y >= x:
                    p.set(x, y, top.get(x, y - x))
                elif k == 4 and y <= x:
                    p.set(x, y, bot.get(x, y + (P - 1 - x)))
                elif k == 5 and y <= P - 1 - x:
                    p.set(x, y, bot.get(x, y + x))
        out.append(t)
    return out


# ------------------------------------------------------------------ HD (py draw.py --hd)
HD_NATIVE = {"sand", "coral", "reef", "cave"}      # drawn natively at 16 px; the rest are 2x copies


def _native(fn):
    """Run fn on classic 1x canvases with 16 px tiles (pixelkit.tiles.S), then wrap the results
    as HD canvases (logical 8 x 8, physical 16 x 16)."""
    import pixelkit.canvas as pc
    import pixelkit.tiles as pt
    k = pc.K
    pc.set_k(1)
    pt.S = 8 * k
    try:
        res = fn()
    finally:
        pt.S = 8
        pc.set_k(k)

    def wrap(c):
        h = Canvas(c.w // k, c.h // k)
        h.px, h.emit = c.px, c.emit
        return h
    return [wrap(c) for c in res]


def build():
    rows, walls, nat, mats = [], [], [], {}
    for i, (name, rmp, style, n, lip) in enumerate(MATERIALS):
        si = i + (1 if i >= 4 else 0)        # seeds as before copper (slot 4) was removed: looks unchanged
        import pixelkit.canvas as pc
        if pc.K > 1 and name in HD_NATIVE:          # native 16 px texture, bevels and lips
            nat16 = _native(lambda: textures(si, name, rmp, style, n * 5))
            texs = nat16
            sets = [_native(lambda t=t, v=v: autotiles(t.phys(), rmp, lip, seed=si * 10 + v))
                    for v, t in enumerate(nat16)]
            rows += sets
            walls.append([wall(t, tint=(6, 12, 30), k=0.36) for t in texs])
            nat.append(_native(lambda: [natural_wall(t.phys(), si * 31 + v) for v, t in enumerate(nat16)]))
            mats["SCRAHGMXPIBLFWKUDYZQVNEJTO1234567890"[i]] = sets
            continue
        texs = textures(si, name, rmp, style, n)
        sets = [autotiles(t, rmp, lip, seed=si * 10 + v) for v, t in enumerate(texs)]
        if name == "glass":                   # clear glass: what is behind it shows through
            for row in sets:
                for t in row:
                    _see_through(t, 40, 140)
        rows += sets
        walls.append([wall(t, tint=(6, 12, 30), k=0.36) for t in texs])
        if name == "glass":
            for t in walls[-1]:
                _see_through(t, 40, 110)
        if name == "nestrock":                # nest walls: the nest rock thick with bones
            nat.append([bone_patches(bone_patches(natural_wall(t, si * 31 + v), 950 + v), 960 + v) for v, t in enumerate(texs)])
        elif name == "bone":                  # bone walls: the wrecks' grave-rock wall patched with bones
            grave = textures(14 + 1, "graverock", graverock, "pebble", 2)
            nat.append([bone_patches(natural_wall(t, 14 * 31 + v), 900 + v) for v, t in enumerate(grave)])
        else:
            nat.append([natural_wall(t, si * 31 + v) for v, t in enumerate(texs)])
        mats["SCRAHGMXPIBLFWKUDYZQVNEJTO1234567890"[i]] = sets
    while len(nat) < NAT_ROWS:                # spare natural rows: new materials never shift crafted walls
        nat.append(nat[3])
    write_manifest("assets/tiles/tiles.json", [
        {"name": name, "category": "tile", "desc": DESCS[name], "file": "assets/tiles/terrain_atlas.png",
         "atlas_rows": [i * VARIANTS, i * VARIANTS + VARIANTS - 1], "variants": VARIANTS, "edge_masks": 16,
         "has_wall": True}
        for i, (name, *_ ) in enumerate(MATERIALS)])
    # item icons (8x8; the UI draws them 2x): isolated block + framed wall swatch
    item_ids = ["sand", "coralstone", "reefrock", "caverock", "hardsand", "golden_sand", "mossy_rock", "sediment_rock", "pebbles",
                "ice", "blue_ice", "silt", "frost_rock", "wreck_sand", "grave_rock", None, None, None, None, None, "glass_block", "iron_ore", None,
                "plant_mush", None, "gold_plated", None, "frost_brick", "mossy_brick", "coral_brick", "grave_brick", "sandstone", "darkstone", None, "gold_ore", "titanium_brick"]
    wall_ids = ["sand_wall", "coral_wall", "reef_wall", "cave_wall", "hardsand_wall", None, None, None, None,
                "ice_wall", None, None, None, None, None, "hull_wall", None, None, None, None, "glass_wall", None, None, None, None, "gold_plated_wall", None,
                "frost_brick_wall", "mossy_brick_wall", "coral_brick_wall", "grave_brick_wall", None, "darkstone_wall", None, None,
                "titanium_brick_wall"]
    out_icons = {}
    for i, (name, rmp, *_ ) in enumerate(MATERIALS):
        if item_ids[i]:
            out_icons[item_ids[i]] = rows[i * VARIANTS][0]
        if wall_ids[i]:
            w = walls[i][0].copy()
            for k in range(8):
                for (x, y) in ((k, 0), (k, 7), (0, k), (7, k)):
                    w.set(x, y, tuple(int(v * 0.6) for v in w.get(x, y)[:3]))
            out_icons[wall_ids[i]] = w
    # Coral Block icon: the block with no top fringe (interior texture), recoloured to the coral
    # item's pink so the two read as one material (the placed tile keeps its look)
    cr = ramp("coral_icon", "#b4609a", dark=3, light=2)
    ci = rows[1 * VARIANTS][15].copy()
    pores = {(2, 2), (5, 1), (4, 4), (1, 5), (6, 5), (3, 6)}
    for y in range(8):
        for x in range(8):
            c = cr[3]
            if x in (0, 7) or y in (0, 7):
                c = cr[1] if (x == 7 or y == 7) else cr[4]        # lit top-left rim, shaded bottom-right
            elif (x, y) in pores:
                c = cr[1]                                           # porous holes
            elif (x - 1, y) in pores or (x, y - 1) in pores:
                c = cr[2]
            elif (x + y) % 5 == 0:
                c = cr[4]
            ci.set(x, y, c)
    out_icons["coralstone"] = ci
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
        "RRRCC.......RRRRR......NNN",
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
        "..........................",
        "....Y.........DDDDDDD.....",
        "....Y.......UUU.....U.....",
        "..DDDDDDD..UU..Y....UU....",
        "....Y.....UU...Y.....U....",
        "WWWWYWWWWUUWWWWYWWWWWUWKKW",
        "WWWWWWKKWWWWWWWWWWWKKKKKWW",
        "KKKKKKKKKKKKKKKKKKKKKKKKKK",
    ]
    out = {"terrain_atlas": atlas_grid(rows), "terrain_shapes": atlas_grid([shapes(r) for r in rows]), "walls_atlas": atlas_grid(nat + walls),   # rows 0..NAT_ROWS-1 natural, then crafted
           "terrain_preview": preview_map(test, mats)}
    out.update({"icon_" + k: v for k, v in out_icons.items()})
    return out
