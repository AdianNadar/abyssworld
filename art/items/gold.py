"""Gold (imported by items.py, which owns the item manifest: run `py draw.py art/items/items.py`).

  gold_ore          Block (Mat.GOLD, tier 3: the Iron Pickaxe or better): small veins of 4-5 deep
                    underground in every biome but the Arctic, half as common as iron (world._place_gold).
  gold_bar          4 Gold Ore at the Furnace.
  gold armour       Helmet 7 / Chestplate 10 / Tail Guard 6 (= 23; iron 16, Crabplate 27), set "gold":
                    Shiny (melee weapons and tools give off light while you swing or mine).
  gold tools        Pickaxe (tier 3 like iron, more power), Shovel, Hammer (faster swings).
  gold_spear        Thrown, one use, 10 a craft: harder-hitting than the Iron Spear.
  gold_trident      (items.py: the old heirloom, now crafted) the Mini Trident made bigger and better.
  gold_plated       Gold Plated Block (Mat.GOLDPLATE, the wreck treasure shrines' block): 1 Gold Bar +
                    20 of any rock -> 20 at the Furnace; 1 -> 8 walls. Shrine blocks drop it too.
  gold furniture    the Gold set in furniture.py (made of Gold Plated Blocks, chests take gold bars).
  gold_throne       2 x 3: a gold throne with a red seat. Click / tap it within 3 blocks to sit
                    (world.sit); any move stands you up. Kelp Cushion + 15 Gold Bars, Workshop.
  burst_statue      2 x 3: a resonant crystal on a gold-banded plinth (on a floor only). Tap the
                    crystal within 5 blocks: 0.5 s of resonance, then you are flung away from it
                    (left / right / up, never down) for flat 30 damage (armour ignored) and Burst!
                    (1 s, no swimming, attacking or items). Resonant Crystal + 15 Sulphur + 8 Gold
                    Bars + 20 Wood, Anvil."""
from pixelkit import Canvas, ramp, gems
import furniture as _furn

gold = ramp("gold_metal", "#e8b830", dark=3, light=2, hue_shift=0.03)
seat = ramp("throne_seat", "#b82838", dark=2, light=2, hue_shift=0.01)
reso = ramp("burst_crystal", "#f088d8", dark=2, light=3, hue_shift=-0.02)
stone = ramp("burst_stone", "#5a5c6c", dark=2, light=2, hue_shift=0.01)
wood = ramp("gold_wood", "#8a5a3a", dark=2, light=2, hue_shift=0.02)

ANY_ROCK = """
..aaab..
.aabbbc.
abbbcbbc
abcbbbcc
.bbbccc.
..cccc..
"""


def throne():
    """Gold Throne (2 x 3 cells): a tall gold back with a crest and a red gem, gold arms, a deep red
    cushion one block up, on gold claw feet."""
    st = _furn.BY["gold"]
    p = _furn.Paint(st, 16, 24, 7)
    p.slab(2, 2, 13, 13, vertical=True)                    # the back
    for y in range(4, 12):                                   # red velvet panel in the back
        for x in range(4, 12):
            p.px(x, y, seat[3] if (x + y) % 4 else seat[2])
    for x in range(4, 12):
        p.px(x, 4, seat[4])
    p.crown(2, 13, 1, tall=2)
    p.px(7, 0, st["a"][3]); p.px(8, 0, st["a"][2])           # crest gem
    p.slab(0, 10, 2, 16)                                     # arms
    p.slab(13, 10, 15, 16)
    p.slab(0, 16, 15, 18)                                    # the seat frame
    for x in range(3, 13):                                   # the cushion on it
        p.px(x, 14, seat[4] if x in (3, 12) else seat[3])
        p.px(x, 15, seat[2])
    p.base(1, 14, 19, 23, wide=True)
    return p.done()


def burst_statue(lit=True):
    """Burst Statue (2 x 3 cells): a big pink resonant crystal held in gold claws on a dark stone
    plinth banded with gold."""
    cv = Canvas(18, 26)
    for y in range(15, 25):                                  # plinth
        for x in range(2, 16):
            c = stone[3] if (x + y) % 6 else stone[2]
            if x == 2 or y == 15:
                c = stone[4]
            if x == 15 or y == 24:
                c = stone[1]
            cv.set(x, y, c)
    for x in range(1, 17):                                   # gold bands
        cv.set(x, 16, gold[3]); cv.set(x, 23, gold[2])
        cv.set(x, 17, gold[1])
    for x in range(6, 12):
        cv.set(x, 19, gold[4] if x in (8, 9) else gold[2])   # a gold rune plate
        cv.set(x, 20, gold[2])
    for (x, y) in [(4, 14), (5, 13), (12, 13), (13, 14), (4, 15), (13, 15)]:   # claws
        cv.set(x, y, gold[3])
    em = 0.9 if lit else None
    gems.shard(cv, 9, 15, 13, 3.4, reso, lean=0.0, emit=em)
    gems.shard(cv, 6, 15, 7, 1.8, reso, lean=-0.35, emit=em)
    gems.shard(cv, 12, 15, 8, 1.9, reso, lean=0.3, emit=em)
    return cv


def art(icon, shapes, outline, spear):
    g = {"a": gold[1], "b": gold[2], "c": gold[3]}
    gw = dict(g, w=wood[2], g=wood[1])
    out = {
        "gold_bar": icon(shapes["bar"], {"a": gold[0], "b": gold[2], "c": gold[1], "W": gold[4]}),
        "gold_pickaxe": icon(shapes["pick"], gw),
        "gold_shovel": icon(shapes["shovel"], gw),
        "gold_hammer": icon(shapes["hammer"], gw),
        "gold_helmet": icon(shapes["helm"], {"a": gold[1], "b": gold[2], "c": gold[4]}),
        "gold_chestplate": icon(shapes["mail"], {"a": gold[1], "b": gold[2], "c": gold[4]}),
        "gold_tail": icon(shapes["greaves"], {"a": gold[1], "b": gold[2], "c": gold[4]}),
        "gold_spear": spear(gold, wood),
        "any_rock": icon(ANY_ROCK, {"a": stone[4], "b": stone[3], "c": stone[1]}),
        "gold_throne": throne(),
        "burst_statue": outline(burst_statue(True), darken=3),
    }
    return out


def items():
    shiny = " Gold set (all three): Shiny - your melee weapons and tools give off light while you swing or mine."
    return [
        dict(id="gold_ore", name="Gold Ore", type="block", tile=34,
             desc="Dark stone with bright gold nuggets. Smelt 4 into a gold bar at the Furnace."),
        dict(id="gold_bar", name="Gold Bar", type="material", desc="A bar of smelted gold."),
        dict(id="gold_pickaxe", name="Gold Pickaxe", type="tool", power=114, use_time=0.3, soft_bonus=1.0, tier=3, reach=7, damage=8,
             desc="A gold-headed pick: mines everything the Iron Pickaxe can, faster. Right-click: dig walls."),
        dict(id="gold_shovel", name="Gold Shovel", type="tool", power=62, use_time=0.25, soft_bonus=3.5, tier=2, reach=6, damage=7,
             desc="A gold-bladed shovel. Rips through sand, silt and gravel faster than iron. Right-click: dig walls."),
        dict(id="gold_hammer", name="Gold Hammer", type="tool", hammer=True, reach=7, cooldown=0.16, damage=9, power=16,
             soft_bonus=1.0, tier=1,
             desc="Click a block to reshape it: full -> half block -> the four slopes -> full again. Swings faster "
                  "than the Iron Hammer."),
        dict(id="gold_spear", name="Gold Spear", type="throwable", kind="spear", damage=30, speed=340,
             desc="One use. Thrown toward the cursor: flies fast in a shallow arc and hits harder than an iron spear."),
        dict(id="gold_helmet", name="Gold Helmet", type="armor", slot="head", defense=7, set="gold",
             desc="+7 defense." + shiny),
        dict(id="gold_chestplate", name="Gold Chestplate", type="armor", slot="body", defense=10, set="gold",
             desc="+10 defense." + shiny),
        dict(id="gold_tail", name="Gold Tail Guard", type="armor", slot="legs", defense=6, set="gold",
             desc="+6 defense." + shiny),
        dict(id="gold_plated", name="Gold Plated Block", type="block", tile=25,
             desc="Riveted gold plates over stone: a building block (the wreck treasure shrines are made of it). "
                  "Also makes Gold Plated Walls."),
        dict(id="gold_plated_wall", name="Gold Plated Wall", type="wall", wall=25, desc="Background wall of gold plates."),
        dict(id="any_rock", name="Any Rock", type="group",
             group=["reefrock", "caverock", "coralstone", "mossy_rock", "sediment_rock", "frost_rock", "grave_rock",
                    "pebbles", "darkstone"],
             desc="Recipe ingredient: any rock works - Reef Rock, Cave Rock, Coral Block, Mossy Rock, Sediment Rock, "
                  "Frost Rock, Grave Rock, Pebbles or Darkstone."),
        dict(id="gold_throne", name="Gold Throne", type="furniture", w=2, h=3, seat=True,
             desc="A gold throne with a deep red seat (2 wide, 3 tall). Click it (tap on touch) within 3 blocks to "
                  "sit on it; swim or dash to get up. Just for fun."),
        dict(id="burst_statue", name="Burst Statue", type="furniture", w=2, h=3, burst=True, light=0.7,
             light_col="f088d8", light_at=[8, 8],
             desc="A resonant crystal on a gold-banded plinth (2 wide, 3 tall; stands on a floor). Click it (tap on "
                  "touch) within 5 blocks: it rings for half a second, then bursts you away from it - right if you "
                  "are to its right, left if to its left, straight up if you are above it (never down). It costs "
                  "30 life (armour doesn't help) and leaves you Burst! for 1 s: no swimming, attacking or items."),
    ]


def recipes():
    A, F = "anvil", "furnace"
    return [
        dict(output="gold_bar", count=1, inputs=[["gold_ore", 4]], station=F),
        dict(output="gold_pickaxe", count=1, inputs=[["gold_bar", 8]], station=A),
        dict(output="gold_shovel", count=1, inputs=[["gold_bar", 6]], station=A),
        dict(output="gold_hammer", count=1, inputs=[["gold_bar", 6]], station=A),
        dict(output="gold_trident", count=1, inputs=[["gold_bar", 6]], station=A),
        dict(output="gold_spear", count=10, inputs=[["gold_bar", 1], ["wood", 5]], station=A),
        dict(output="gold_helmet", count=1, inputs=[["gold_bar", 10]], station=A),
        dict(output="gold_chestplate", count=1, inputs=[["gold_bar", 25]], station=A),
        dict(output="gold_tail", count=1, inputs=[["gold_bar", 15]], station=A),
        dict(output="gold_plated", count=20, inputs=[["gold_bar", 1], ["any_rock", 20]], station=F),
        dict(output="gold_plated_wall", count=8, inputs=[["gold_plated", 1]], station="coral_shelf"),
        dict(output="gold_throne", count=1, inputs=[["kelp_cushion", 1], ["gold_bar", 15]], station="workshop"),
        dict(output="burst_statue", count=1, inputs=[["resonant_crystal", 1], ["sulphur", 15], ["gold_bar", 8], ["wood", 20]],
             station=A),
    ]


SOURCES = {
    "gold_ore": "Mine small gold veins deep underground in every biome but the Arctic (needs the Iron Pickaxe or better).",
    "gold_bar": "Smelt 4 Gold Ore at the Furnace; also 1-2 in chests in The Wrecks underground.",
}
