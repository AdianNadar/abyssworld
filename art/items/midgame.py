"""Goliath -> S.E.A.P. mid-game items (imported by items.py: run `py draw.py art/items/items.py`).

  tide_potion     Tide Regen Potion: buff `tide_flow` 5 min, tide refills 20% faster (Game.tide_rate).
                  Blender: 1 Shining Pearl + 1 Glass Bottle + 5 Kelp Fiber -> 2.
  royal_scarf     Royal Fur Scarf (accessory, stat `cold_immune`): the cold never builds up
                  (Game cold exposure). Loom: 8 Royal Sea Fur.
  shell_buckler   Shell Buckler (accessory): the Iron Shield's stats + stat `block` 5 (% chance a hit
                  is blocked outright, world.hurt_player). Anvil: Iron Shield + 10 Verdant Shell.
  storm_charm     Storm Charm (accessory, stat `storm_zap`): a creature that hits you is struck by a
                  lightning bolt (boltrain.gd, storm_zap damage). Anvil: Ocean's Bolt + 5 Titanium Bars.
  frostbite_ring  Frostbite Ring (accessory, stat `frostbite` s): your hits chill creatures - they move
                  and act at half speed for that long (world.chill). Arctic chests.
  fish_food       Fish Food (throwable, kind `chum` -> thrown.gd -> world.chum_cloud / chum.gd): a red
                  cloud that draws creatures (hostiles target it, passive fish drift over). Blender:
                  1 Fish Juice + 2 Biog -> 5.
  sunken_bell     Sunken Bell (furniture 2 x 3, `bell`, swing frames `frames`): click to ring
                  (world.tap_bell): passive fish + schools within BELL_R drift to it for BELL_TIME s.
                  Anvil: 10 Gold Bars + 4 Wood.
  kelp_net / reinforced_net
                  Nets (item type "net", `range` px, `max_size` px, `fly` cast sheet, `bag` look): art in
                  aquarium_art.py; interact._use_net -> net_throw.gd -> tanks.gd. Loom / Anvil.
  fishbowl / tank_small / tank_medium / tank_large
                  Tanks (furniture `tank` = [w, h, hatch], fishbowl `bowl`): tanks.gd stamps protected
                  glass with a hatch. Kiln: 20 / 50 / 100 / 200 Glass Blocks.
  depth_gauge     Depth Gauge (accessory, stat `depth_gauge`): HUD readout of your depth and the zone
                  you are in. 2% from every Dark Caverns creature.
  Chest accessories (icons in misc_art.py; loot in world.fill_loot):
  healing_necklace  +0.5 regeneration (replaced the Pearl Charm). Underground chests.
  tidal_necklace    stat `tide_bonus` 10 (Game.tide_top) + `tide_regen` 5 (% faster refill). Underground chests.
  magnet            stat `pickup_range` 50 (% further pickup reach, pickup.gd). Surface chests.
  swimometer        stat `swimometer`: HUD readout of your speed (hud swim_ui). Surface chests.
  snapper_glove     stat `attack_speed` 10 (%, Game.attack_speed). Tang / red snapper 3%.
  metal_detector    stat `metal_detector`: ores, julium and chests on screen glow through the dark
                    (metal_detector.gd). Deep anglers 5%.
"""
import math

from pixelkit import Canvas, ramp, shade

import flags as _flags   # art/items/flags.py: flags and boss banners
import aquarium_art as _aqua   # art/items/aquarium_art.py: nets, tank glass / scenes / hatches
import turtle_guns as _guns    # art/items/turtle_guns.py: Kelp Gun, Turtle Launcher, Julium Gun
import sword_fx as _sfx        # art/items/sword_fx.py: slash / thrust effects, Ray Sweeper blade + rays

tide = ramp("tide_potion", "#38d8c8", dark=2, light=2)
fur = ramp("scarf_fur", "#e8eef4", dark=3, light=1)
scarf = ramp("scarf_red", "#b02a3a", dark=2, light=2)
gold = ramp("mg_gold", "#f0c040", dark=2, light=2)
shell = ramp("mg_shell", "#6f8a3a", dark=2, light=2)
iron = ramp("mg_iron", "#8a96a6", dark=2, light=2)
volt = ramp("mg_volt", "#5ce0ff", dark=2, light=3)
frost = ramp("mg_frost", "#9fd8ff", dark=2, light=2)
brass = ramp("mg_brass", "#c89a40", dark=2, light=2)

SCARF = """
..aaaaaaa...
.abbbbbbba..
abcbcbcbcba.
abbbbbbbbbba
.aRRRRRRRa..
..arrrrRa...
.....aRra...
.....aRra...
.....arRa...
.....aRra...
.....afff...
......fff...
"""
BUCKLER = """
...aaaaaa...
..abbbbbba..
.abSSSSSSba.
abSsSSSsSSba
abSSSWSSSSba
abSsSSSSsSba
abSSSSSsSSba
.abSSsSSSba.
..abSSSSba..
...abSSba...
....abba....
.....aa.....
"""
STORM = """
....aaaa....
...abbbba...
..ab.W..ba..
.ab..WW..ba.
ab..WW....ba
ab.WWWWW..ba
ab....WW..ba
ab...WW...ba
.ab..W...ba.
..ab.W..ba..
...abbbba...
....aaaa....
"""
RING = """
....fWf.....
...fWWWf....
....fWf.....
...aaaaa....
..ab...ba...
.ab.....ba..
.ab.....ba..
.ab.....ba..
..ab...ba...
...aaaaa....
"""
BELL_ANGLES = [-0.32, -0.16, 0.0, 0.16, 0.32]
BELL_ICON = """
aaaaaaaaaa
a...gg...a
a..gGGg..a
a..gGGg..a
a.gGGGGg.a
a.gGWGGg.a
agGGGGGGga
a.gggggg.a
a...gg...a
a........a
"""


def bell_sheet():
    """The Sunken Bell placed (2 x 3 tiles): a weathered wooden frame with a gold bell hanging from
    its beam, pre-drawn at each swing angle (BELL_ANGLES); frame 2 is at rest."""
    FW, FH = 18, 26
    wood = ramp("bell_wood", "#6e5038", dark=2, light=2)
    sheet = Canvas(FW * len(BELL_ANGLES), FH)
    for f, ang in enumerate(BELL_ANGLES):
        cv = Canvas(FW, FH)
        for y in range(3, FH - 1):                       # posts
            cv.set(1, y, wood[3])
            cv.set(2, y, wood[1])
            cv.set(FW - 3, y, wood[3])
            cv.set(FW - 2, y, wood[1])
        for x in range(0, FW):                           # the beam
            cv.set(x, 2, wood[4] if x % 4 else wood[2])
            cv.set(x, 3, wood[2])
        for x in range(1, FW - 1):                       # the base
            cv.set(x, FH - 2, wood[2])
        cx, cy = FW / 2.0, 4.0                          # the pivot under the beam
        ca, sa = math.cos(ang), math.sin(ang)
        for y in range(4, FH - 2):                       # inverse-mapped: every pixel asks where it is on the bell
            for x in range(0, FW):
                dx, dy = x + 0.5 - cx, y + 0.5 - cy
                px, py = dx * ca + dy * sa, -dx * sa + dy * ca
                if py < 0 or py > 13:
                    continue
                hw = 0.9 if py < 2 else (1.4 + 0.3 * py if py < 11 else 5.2)
                if abs(px) > hw:
                    continue
                lip = py >= 11
                if lip:
                    c = gold[1]
                elif py > 5 and py < 6.5:
                    c = gold[1]                          # a raised band
                elif px < -hw * 0.35:
                    c = gold[4]
                elif px > hw * 0.4:
                    c = gold[2]
                else:
                    c = gold[3]
                cv.set(x, y, c)
        kx, ky = cx - 13.5 * sa, cy + 13.5 * ca           # the clapper
        cv.set(int(kx), int(ky), gold[0])
        cv = shade.outline(cv, darken=3)
        sheet.paste(cv, f * FW, 0)
    return sheet


TANK_ICON = """
aaaa..aaaa
a........a
awwwwwwwwa
awwwwFwwwa
awwFwwwwwa
awwwwwwwwa
assssssssa
aaaaaaaaaa
"""
BOWL_ICON = """
...a..a...
..a....a..
.awwwwwwa.
awwwFwwwwa
awwwwwwwwa
awFwwwwwwa
.assssssa.
..aaaaaa..
"""


FISH_FOOD = """
....aa....
...abba...
..abbbba..
.abRbbRba.
.abbRbbba.
.abbbbRba.
..abRbba..
...abba...
....aa....
"""
GAUGE = """
...aaaaaa...
..abbbbbba..
.abccccccba.
abcc.W.cccba
abcc.W.cccba
abcc..WWccba
abcccccc.cba
abc.cccc.cba
.abccccccba.
..abbbbbba..
...aaaaaa...
"""


def art(icon, shapes):
    J = shapes["juice"]
    jar = {"c": shapes["wood"][1], "k": shapes["pearl"][2], "g": shapes["glass"][2]}
    return dict(_flags.art(icon), **_aqua.art(), **_guns.art(), **_sfx.art(), **{
        "sunken_bell": icon(BELL_ICON, {"a": (110, 80, 56), "g": gold[1], "G": gold[3], "W": gold[4]}),
        "sunken_bell_frames": bell_sheet(),
        "fishbowl": icon(BOWL_ICON, {"a": (170, 220, 240), "w": (60, 130, 190), "F": (255, 150, 60), "s": (210, 190, 130)}),
        "tank_small": icon(TANK_ICON, {"a": (170, 220, 240), "w": (60, 130, 190), "F": (255, 150, 60), "s": (210, 190, 130)}),
        "tank_medium": icon(TANK_ICON, {"a": (150, 205, 235), "w": (50, 115, 180), "F": (120, 230, 140), "s": (210, 190, 130)}),
        "tank_large": icon(TANK_ICON, {"a": (130, 190, 230), "w": (40, 100, 170), "F": (230, 90, 200), "s": (210, 190, 130)}),
        "fish_food": icon(FISH_FOOD, {"a": (70, 40, 30), "b": (150, 80, 60), "R": (200, 40, 50)}),
        "tide_potion": icon(J, dict(jar, R=tide[2], r=tide[1], W=tide[4]), glow={"W": 0.6, "R": 0.2}),
        "royal_scarf": icon(SCARF, {"a": fur[0], "b": fur[3], "c": fur[2], "R": scarf[2], "r": scarf[1], "f": gold[3]}),
        "shell_buckler": icon(BUCKLER, {"a": iron[0], "b": iron[2], "S": shell[2], "s": shell[1], "W": shell[4]}),
        "storm_charm": icon(STORM, {"a": brass[0], "b": brass[3], "W": volt[4]}, glow={"W": 1.0}),
        "frostbite_ring": icon(RING, {"a": frost[1], "b": frost[3], "f": frost[2], "W": (240, 252, 255)},
                               glow={"W": 0.8, "f": 0.3}),
        "depth_gauge": icon(GAUGE, {"a": brass[0], "b": brass[3], "c": (18, 40, 58), "W": (230, 245, 255)},
                            glow={"W": 0.4}),
    })


def items():
    return [
        dict(id="gulper_gun", name="Gulper Gun", type="weapon", style="gun", damage=34, cooldown=0.5, knockback=40,
             tide_cost=4, speed=230, range=380, bounce=1, spread=0.03, shots=["gulper_shot"], shot_size=26, hit_r=5,
             trail=["#4a6ae0"],
             desc="A julium-trimmed gun with a gulper's gaping jaw for a muzzle. Hold to fire navy ghost-gulpers "
                  "(34 damage, 4 tide each) that glance off a wall once before they burst. Found in gold chests in "
                  "the Dark Caverns."),
        dict(id="slingshot", name="Slingshot", type="weapon", style="gun", damage=3, cooldown=0.75, knockback=20,
             ammo="ball", speed=280, range=200, spread=0.04, shots=["sand_ball_shot"], shot_size=14, hit_r=4,
             desc="A forked stick and a kelp band. Hold to keep firing ball ammo (Sand Balls, Snowballs, Crystal "
                  "Shots) toward the cursor: 3 damage plus the ammo's. Slow, but it fires by itself."),
        dict(id="sand_ball", name="Sand Ball", type="material", is_ammo=True, ammo_type="ball", ammo_damage=3,
             blob="items/sand_ball.png", blob_col="d9bc80", shot="sand_ball_shot", shot_trail="e8d4a0",
             desc="A packed ball of wet sand: ball ammo for the Sand Launcher and Julium Gun, +3 damage. "
                  "Fits the ammo slots."),
        dict(id="snowball", name="Snowball", type="material", is_ammo=True, ammo_type="ball", ammo_damage=4,
             blob="items/snowball.png", blob_col="e8f4ff", shot="snowball_shot", shot_trail="f0f8ff",
             desc="A hard-packed ball of sea ice: ball ammo for the Sand Launcher and Julium Gun, +4 damage. "
                  "Fits the ammo slots."),
        dict(id="crystal_shot", name="Crystal Shot", type="material", is_ammo=True, ammo_type="ball", ammo_damage=8,
             glow=True, blob="items/crystal_shot.png", blob_col="f2b0e4", shot="crystal_shot_shot", shot_trail="f2d4ea",
             desc="A sand ball studded with julium crystal: ball ammo for the Sand Launcher and Julium Gun, +8 "
                  "damage. Fits the ammo slots."),
        dict(id="throwing_dynamite", name="Throwing Dynamite", type="throwable", kind="dynamite", blast_tiles=4.5,
             damage=100, desc="A bundle of dynamite sticks with a short fuse, lit as you throw it. It only goes a "
                              "little way and lands on whatever block it hits, then explodes after 3s wherever it "
                              "is: 100 damage, blowing up every block it can reach (they drop as items)."),
        dict(id="packed_dynamite", name="Packed Dynamite", type="charge", place=True, blast_tiles=13.5, damage=300,
             desc="Four crates of TNT bound in titanium. Place it, then right-click it: it pulses for 3s and "
                  "explodes three times as big as Dynamite, for 300 damage, blowing up every block it can reach."),
        dict(id="biog_ball", name="Biog Ball", type="throwable", kind="biog_ball", light=1.8, glow_col="7dffd8",
             desc="A ball of glowing biog bound in kelp rope. Throw it toward the cursor: it bounces and rolls to a stop, "
                  "lighting the water round it for 1 min."),
        dict(id="sticky_biog_ball", name="Sticky Biog Ball", type="throwable", kind="biog_ball", sticky=True, light=1.8,
             glow_col="ff7ad8", desc="A biog ball smeared with blobfish gloop: it glows pink and sticks to the first block "
                                    "it hits, lighting it for 1 min (it drops if that block is broken)."),
        dict(id="tide_potion", name="Tide Regen Potion", type="consumable", heal=0, buff="tide_flow", buff_time=300,
             glow=True,
             desc="A swirling sea-green draught with a shining pearl dissolved in it. For 5 minutes your tide "
                  "refills 20% faster."),
        dict(id="fish_food", name="Fish Food", type="throwable", kind="chum", damage=0, fuse=1.2,
             desc="A ball of fish juice and glowing biog. Throw it toward the cursor: it bursts into a red cloud "
                  "of chum that hangs for 12 s. Hungry creatures nearby go for it instead of you, and passive fish "
                  "drift over to feed - good for luring things into a net."),
        dict(id="sunken_bell", name="Sunken Bell", type="furniture", w=2, h=3, bell=True,
             sprite="assets/items/sunken_bell_frames.png", frames=len(BELL_ANGLES),
             desc="A gold ship's bell in a weathered frame. Click it to ring it: passive fish and schools within "
                  "40 blocks swim over to it for 15 seconds."),
        dict(id="kelp_net", name="Kelp Net", type="net", range=80, max_size=20, fly="net_cast", bag="kelp",
             desc="A hand net of knotted kelp. Click to cast it (10 blocks): it catches the first creature it "
                  "touches, passive or hostile, up to small-fish size. While something is in your net you can't "
                  "attack, mine or use anything else; click again to let it go (inside a tank to keep it)."),
        dict(id="reinforced_net", name="Reinforced Net", type="net", range=130, max_size=36, fly="net_cast_steel", bag="steel",
             desc="A kelp net rewoven around titanium wire and chain. Casts further (16 blocks) and holds "
                  "creatures twice the size. Click again to let your catch go."),
        dict(id="fishbowl", name="Large Fishbowl", type="furniture", w=5, h=5, tank=[5, 5, 1], bowl=True,
             desc="Size: 5 wide x 5 tall (blocks). A round glass bowl with a sand mound, a little castle and "
                  "weed inside. While placing, a ghost shows where it will sit. Get on top and press Enter (or "
                  "click the hatch) to open it, swim in with a netted creature and let it go. Hammer it to pick "
                  "it up when it's empty."),
        dict(id="tank_small", name="Small Tank", type="furniture", w=6, h=4, tank=[6, 4, 2],
             desc="Size: 6 wide x 4 tall (blocks), 2-wide hatch. A gravel-bed tank with moss balls and grass. "
                  "While placing, a ghost shows where it will sit. Enter on top (or click the hatch) opens it; "
                  "hammer it to pick it up when it's empty."),
        dict(id="tank_medium", name="Medium Tank", type="furniture", w=10, h=6, tank=[10, 6, 3],
             desc="Size: 10 wide x 6 tall (blocks), 3-wide hatch. A rock arch to swim through, kelp and a clam. "
                  "While placing, a ghost shows where it will sit. Enter on top (or click the hatch) opens it; "
                  "hammer it to pick it up when it's empty."),
        dict(id="tank_large", name="Large Tank", type="furniture", w=16, h=8, tank=[16, 8, 4],
             desc="Size: 16 wide x 8 tall (blocks), 4-wide hatch. A little coral reef inside - room for something "
                  "with teeth. While placing, a ghost shows where it will sit. Enter on top (or click the hatch) "
                  "opens it; hammer it to pick it up when it's empty."),
        dict(id="royal_scarf", name="Royal Fur Scarf", type="accessory", slot="acc", cold_immune=1,
             desc="A long scarf of Royal Sea Fur, gold-tipped. Wrapped up in it, the Arctic's cold never gets "
                  "to you."),
        dict(id="shell_buckler", name="Shell Buckler", type="accessory", slot="acc", defense=3, knockback_resist=50,
             block=5,
             desc="An Iron Shield faced with the Reef Colossus's shell. +3 defense, enemies knock you back half "
                  "as far, and a 5% chance to block a hit completely."),
        dict(id="storm_charm", name="Storm Charm", type="accessory", slot="acc", storm_zap=30, glow=True,
             desc="An Ocean's Bolt caged in titanium, still crackling. Anything that hits you is struck by "
                  "lightning for 30 damage."),
        dict(id="frostbite_ring", name="Frostbite Ring", type="accessory", slot="acc", frostbite=2, glow=True,
             desc="A ring of never-melting ice. Your hits chill creatures: they move and attack at half speed "
                  "for 2 seconds."),
        dict(id="depth_gauge", name="Depth Gauge", type="accessory", slot="acc", depth_gauge=1,
             desc="A brass diver's gauge. Shows how deep you are and which waters you're in."),
        dict(id="healing_necklace", name="Healing Necklace", type="accessory", slot="acc", regen=0.5, glow=True,
             desc="A ruby heart on a gold-beaded cord, warm to the touch. +0.5 life regeneration."),
        dict(id="tidal_necklace", name="Tidal Necklace", type="accessory", slot="acc", tide_bonus=10, tide_regen=5,
             glow=True,
             desc="A tide gem set in a silver wave. +10 Tidal Charge and your tide refills 5% faster."),
        dict(id="magnet", name="Magnet", type="accessory", slot="acc", pickup_range=50,
             desc="A heavy horseshoe magnet. Loose items are drawn to you from 50% further away."),
        dict(id="swimometer", name="Swimometer", type="accessory", slot="acc", swimometer=1,
             desc="A brass dial with a fin for a needle. Shows how fast you're swimming."),
        dict(id="snapper_glove", name="Snapper Glove", type="accessory", slot="acc", attack_speed=10,
             desc="A glove of red snapper scale, studded with its teeth. +10% attack speed."),
        dict(id="metal_detector", name="Metal Detector", type="accessory", slot="acc", metal_detector=1, glow=True,
             desc="A search coil on a brass rod, pinging softly. Ores, julium and chests on screen glow so you "
                  "can see them even in the dark."),
    ] + _flags.items() + _guns.items()


def recipes():
    return [
        dict(output="slingshot", count=1, inputs=[["wood", 5]], station="coral_shelf"),
        dict(output="sand_ball", count=3, inputs=[["sand", 1]], station="furnace"),
        dict(output="snowball", count=3, inputs=[["ice", 1]], station="furnace"),
        dict(output="snowball", count=3, inputs=[["blue_ice", 1]], station="furnace"),
        dict(output="crystal_shot", count=10, inputs=[["sand_ball", 10], ["julium_crystal", 1]], station="furnace"),
        dict(output="throwing_dynamite", count=1, inputs=[["dynamite", 1], ["kelp_rope", 1]], station="coral_shelf"),
        dict(output="packed_dynamite", count=1, inputs=[["dynamite", 4], ["titanium_bar", 1]], station="anvil"),
        dict(output="biog_ball", count=3, inputs=[["biog", 5], ["kelp_rope", 5]], station="loom"),
        dict(output="sticky_biog_ball", count=20, inputs=[["biog_ball", 20], ["gloop", 1]], station="loom"),
        dict(output="tide_potion", count=1, inputs=[["green_juice", 1], ["shining_pearl", 3], ["starfish_arm", 1]],
             station="blender"),
        dict(output="fish_food", count=5, inputs=[["fish_juice", 1], ["biog", 2]], station="blender"),
        dict(output="sunken_bell", count=1, inputs=[["gold_bar", 10], ["wood", 4]], station="anvil"),
        dict(output="kelp_net", count=1, inputs=[["kelp_fiber", 15], ["kelp_rope", 5]], station="loom"),
        dict(output="reinforced_net", count=1, inputs=[["kelp_net", 1], ["titanium_bar", 6], ["chain", 10]],
             station="anvil"),
        dict(output="fishbowl", count=1, inputs=[["glass_block", 20]], station="kiln"),
        dict(output="tank_small", count=1, inputs=[["glass_block", 50]], station="kiln"),
        dict(output="tank_medium", count=1, inputs=[["glass_block", 100]], station="kiln"),
        dict(output="tank_large", count=1, inputs=[["glass_block", 200]], station="kiln"),
        dict(output="royal_scarf", count=1, inputs=[["royal_sea_fur", 8]], station="loom"),
        dict(output="shell_buckler", count=1, inputs=[["iron_plate", 1], ["verdant_shell", 10]], station="anvil"),
        dict(output="storm_charm", count=1, inputs=[["oceans_bolt", 1], ["titanium_bar", 5]], station="anvil"),
    ] + _flags.recipes() + _guns.recipes()


SOURCES = dict(_guns.SOURCES, **{
    "frostbite_ring": "Arctic Waters underground chests (biome item, shared with the Icecaster) and Arctic gold chests.",
    "depth_gauge": "Underground chests, and dropped by every Dark Caverns creature (2%).",
    "healing_necklace": "Found in underground chests.",
    "tidal_necklace": "Found in underground chests.",
    "magnet": "Found in surface chests.",
    "gulper_gun": "Dark Caverns gold chests.",
    "swifterfin_band": "Crafted from 2 Swiftfin Bands, or found in gold chests.",
    "swimometer": "Found in surface chests.",
    "snapper_glove": "Dropped by tangs and red snappers (3%).",
    "metal_detector": "Dropped by deep anglers in the Dark Caverns (5%).",
})
