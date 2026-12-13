"""Build docs/ENCYCLOPEDIA.md: every tile, decor piece, creature, character, fx and
background layer in the game, with a picture, size and description.

Data comes from the manifests the art scripts write into game/assets/**/*.json, so
the encyclopedia is always in sync with what the game loads.

    py catalog.py
"""
import glob
import json
import os
from datetime import date

from PIL import Image

ROOT = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(ROOT, "game")
DOCS = os.path.join(ROOT, "docs")
IMG = os.path.join(DOCS, "encyclopedia")

ORDER = ["tile", "decor", "character", "creature", "item", "recipe", "ui", "fx", "background"]
TITLES = {"tile": "Tiles & blocks", "decor": "Decor", "character": "Characters",
          "creature": "Creatures", "item": "Items", "recipe": "Crafting recipes", "ui": "UI",
          "fx": "Effects", "background": "Background layers"}
BG = (14, 22, 40, 255)

# Hand-maintained: behaviour that lives in code, not in a single sprite.
SYSTEMS = [
    ("Camera", "game/scripts/world.gd", "Locked to the player's whole-pixel position (no smoothing) and clamped to the world; parallax offsets rounded. No sub-pixel jitter."),
    ("Screen layout", "game/scenes/game.tscn", "World renders in a 320x180 SubViewport (2x), HUD renders at 640x360 on top; window 1280x720."),
    ("Terrain materials", "game/scripts/world.gd", "Sandy seabed with coral-stone patches (more in the west), hardened sand 4-14 below, reef rock with sand pockets, cave rock below 38. Walls: sand, hardened sand, reef, cave by depth."),
    ("Doors", "game/scripts/world.gd", "Open by themselves when you swim up and close once you're clear; clicking one toggles it and keeps it open."),
    ("Rubble", "game/scripts/world.gd + art/decor/rubble.py", "Small piles generated on empty floor spots (30% surface, 40% caves), matching the ground: sand (sand/hardened sand), stone (reef rock/copper), coral, cave. One hit from any tool or weapon breaks them; they drop nothing and shatter into fragments cut from their own sprite."),
    ("Biomes (test worlds)", "game/scripts/world.gd BIOMES", "Each biome generates as its own world for testing: F1 Beginner Reef, F2 Kelp Forest, F3 Rocky Reef, F4 Arctic Waters (or --biome=reef|kelp|rocky|arctic). Per-biome terrain generator, light tint, ocean gradient, ray colour, parallax set, creature spawns and fish schools. A title card shows on load."),
    ("Beginner Reef", "game/scripts/world.gd _generate", "Open, mostly flat pale sand with gentle rises and coral; sparse kelp. Up to 4 slow puffers and only 2 spikefins; rare drifting sunfish in the upper water; 11 small schools, mostly high up; dolphin pods of 2-3 cross the map every 45-90 s and leave."),
    ("Kelp Forest", "game/scripts/world.gd _generate_kelp", "Flat golden sand with small dips, mossy dark boulders, rubble; dense 4-colour multi-frond kelp with open gaps; green-yellow light that darkens inside dense kelp, kelp silhouettes behind, drifting kelp bits. Wildlife: lumpsuckers nesting on kelp, wrasse and kelp perch schools, rare damselfish, dogfish, territorial rockfish, crabs (3 colours x 3 sizes, spawned as the 'crab' group), sea bass in the gaps."),
    ("Fauna behaviours", "game/scripts/creature.gd", "traverse (dolphin pods cross and leave), cruise (sunfish / sea bass drift in a depth band), bottom (dogfish stir sand, bury themselves, burst out in a sand cloud when disturbed), crawler (crabs walk the floor, pause by rocks, scuttle away), nester (lumpsuckers lay eggs on a kelp frond, roam and return), territorial (rockfish sting on contact, defend near their rock but never chase far). Crabs climb one-block steps and pinch on contact. Big fish (sunfish, sea bass, dogfish) use 6-frame swim cycles (body wave, turning tail, fin strokes) played faster the faster they swim; sea bass bolt at 4.5x speed when hit. Fleeing creatures pick a clear escape heading biased upward and away from the seabed. Dolphins (8-frame up-down fluke stroke) porpoise, surge and climb over terrain ahead; big swimmers tilt along their velocity. Every creature checks every 1.5 s whether it is wedged and picks a new reachable target (or turns around); wander targets are always open water in line of sight."),
    ("Rocky Reef", "game/scripts/world.gd _generate_rocky", "Hazard biome about awareness. Rugged pebble / pale sand seabed, partly buried and stacked sediment-rock boulders (jagged pointed shards on their surfaces), sharp angular outcrops, slab shelters with dark space beneath, groups of tall eroded stone pillars (rough or smooth, broken tops or capstones, some bridged by fallen slabs) forming swimming corridors, 1-wide crevices too narrow for the player. Algae, shells, stone chips and pebble piles. Habitat index (_cells): rock tops, pebbles, sand, crevices, walls, boulders."),
    ("Rocky Reef wildlife", "game/scripts/creature.gd + urchin.gd", "Clownfish groups around rocks; lionfish charge when you come close and sting hard on contact; camouflaged stonefish never move and sting on touch; blennies perch on rocks, hop in bursts and hide in crevices; six crabs (orange patrol, red rushes you after raising its claws, tiny pebble crab sits still until you're on it, purple bolts into crevices, hermit withdraws into its shell, large rock crab defends its boulder) - all pinch; big sea stars drift and turn through the water."),
    ("Arctic Waters", "game/scripts/world.gd _generate_arctic", "Cold, quiet, sparse biome. A frozen ice shelf with huge icebergs hanging from it: jagged, rounded, overhanging, broad slabs and deep spires, with glacial blue-ice bands. Some are hollow, with a chamber and an entry tunnel. Ice bridges between close bergs make enclosed corridors; gaps are mostly narrow, with the odd big open stretch, and open water is kept above spawn. Flat pale silt seabed over frost rock, with patches of frozen ice crust, plenty of frost-rock boulders and fallen ice blocks, and dense icy litter: ice-shard piles, strata-banded ice chunks, frozen gravel, broken sheet-ice plates, frozen rubble, ice crystals, and a lone sea pen or brittle star. Icicles hang from the ice above. Ice is translucent (ground darkness capped). Atmosphere: snow-like particles, drifting ice chips, slow showers of chips from the deepest keels, light beams through thin ice, dim rays and a darker depth fade. Parallax glaciers built from strata: white, grey-white and blue-white firn bands on top, a glowing glacial-blue core and darker blue toward the keel. They have wavy, tilted, dithered band lines, sediment lines, crevasses and lit edges and undersides, and come in tabular, pinnacle, dome and arch shapes. Far layers fade into the haze and the near layer is dark navy. A rare whale silhouette drifts past. Habitats come from the seabed and ice line (_arctic_point). Big creatures spawn at least 150 px apart."),
    ("Cold", "game/scripts/game_state.gd COLD + player.gd + ui/hud.gd", "A biome's `cold` value drives Game.cold_exposure. Game.cold (0-1) rises slowly while exposed (about 80 s to full) and recovers when you leave, or faster near the Tide Beacon (cold_warmth). It never touches life. It eases swim, dash and acceleration down to -45% at most and slows the swim animation. Shown only as a 'Chilled' debuff icon under the hotbar, with the stage (Chilly / Cold / Freezing), the current speed penalty and a cold bar; no screen effects. Future warm gear goes through the 'warmth' stat. All tuning values live in the COLD dict."),
    ("Arctic wildlife", "game/scripts/swimmer.gd + jellyfish.gd + sea_spider.gd", "swimmer.gd gives real-animal locomotion: bodies always swim nose-first, and pitch is limited per species (`climb`, shallow for the shark). To rise or dive they angle the body and keep moving sideways, so attacks come as passes and wide loops. They only turn round (an instant flip that sheds speed) once the goal has been behind them for `behind` seconds, and big animals can't turn again for `flip_cd` seconds. Eased speed, look-ahead avoidance within the allowed pitch, and a body-axis collision check. Knockback is a velocity that slides along terrain, and any swimmer that ends up inside blocks glides out to the nearest open spot. Penguins (flock, packs of 2-5) stroke and glide, approach out of curiosity and scatter when you come close. The Greenland shark (stalker; a scarred giant 5x your length) cruises slowly and sinks into the dark; it notices you from far off, turns, surges and bites, then comes back again and again, giving up only when you get well away. The walrus (charger, very aggressive) brings 1-2 calves that follow behind it. It winds up and makes repeated tusk charges; calves join in and butt you, and hurting a calf brings the mother down on you. Narwhals (pod, 2-3) are passive until one is hurt; then the whole pod charges tusk-first until the anger wears off. The lion's mane (jellyfish.gd) has a pulsing bell, 14 fixed-step Verlet tentacles (rasterised to whole pixels) plus oral arms that drape around you. Bell and tentacles both sting, but only the bell can be hit; the tentacles go limp when it dies. Giant sea spiders (sea_spider.gd) walk on 8 IK legs, rear, raise their claws and swipe; young ones (scale 0.45) are weaker and do the same. More arctic char schools (9) and cod groups (8)."),
    ("Sea urchins", "game/scripts/urchin.gd", "Timed melee hazard. Spines pulse: extended (dangerous to touch) -> pulled in (the opening) -> tremble -> snap out, with a ripple lag around the body. Swimming into one never hurts it. Melee in the opening does 1.6x damage ('!'); during the extended phase only 0.4x and the spines prick you back. Seabed urchins sit on boulders; floating ones drift, rise and sink through open water. 4 colours x 3 sizes."),
    ("Fragments", "game/scripts/world.gd shatter_sprite", "Broken rubble, coral, plants and decor break into small chunks cut from their own pixels that drift, sink and fade instead of vanishing."),
    ("Death remains", "game/scripts/remains.gd", "Kills leave a greyed belly-up corpse, a fish skeleton and bone/gore bits that sink, settle and fade."),
    ("Item use", "game/scripts/interact.gd", "Any inventory slot can be selected and used. Tools swing overhead (and hit creatures), weapons thrust; nothing hits through blocks."),
    ("Pixel font", "art/ui/font.py", "Abyssal Pixel BMFont, HUD default at 8; damage/pickup popups at 16."),
    ("Mining", "game/scripts/interact.gd", "Hold LMB with a tool: digs the first block on the line toward the cursor (tunnels in that direction); time = hardness / power (x soft_bonus in sand). Hardness sand .5, hardsand 1.2, coral 1.5, reef 2, copper 2.5, cave 3 (tier 2). RMB digs walls at half time. Cutting kelp drops fiber."),
    ("Building", "game/scripts/interact.gd + world.gd", "Blocks/walls/lanterns/furniture place with LMB within reach; need a neighbouring block or wall (furniture needs floor). Local re-tiling + re-lighting around the change."),
    ("Inventory", "game/scripts/game_state.gd + ui/", "40 slots (row 1 = hotbar, 1-0 / wheel), stack limits per type (blocks 999, lights 99, gear 1). Drag to move, Ctrl-drag splits half, Shift-click hotbar<->bag, RMB quick-equip."),
    ("Equipment & stats", "game/scripts/game_state.gd + ui/doll.gd", "Head/body/legs + 2 accessories. Drag gear onto the mermaid. Base defense 0, regen 1/s, speed 100%; items add. Defense absorbs half its value per hit."),
    ("Life", "game/scripts/game_state.gd + ui/hud.gd", "100 life = 10 hearts (right-aligned above the minimap). Hearts ease toward the real value: a refilling heart fills bottom-up, fades in and glows, then pops when whole; heartbeat under 30 life. Regen pauses 4s after a hit. 0.7s invulnerability after a hit. At 0 you respawn at the Tide Beacon. K = debug damage."),
    ("Crafting", "game/scripts/game_state.gd + ui/hud.gd", "Recipes from recipes.json; some need a Tide Workbench within ~6 tiles. Crafting panel opens with the inventory."),
    ("Creatures & aggro", "game/scripts/creature.gd", "friendly (flees when hit) / passive (aggressive for 20s once hit) / hostile (aggro inside aggro_range). Chase, lunge inside attack_range, give up past 2.5x aggro range. Spawn caps per habitat, refilled every 8s away from the player and spawn. All fish collide with blocks (box slide-move, unstuck if a block is placed on them)."),
    ("Combat", "game/scripts/interact.gd + world.gd", "Weapons thrust toward the cursor: capsule hit test along range px, damage +-15%, knockback. Damage numbers float up."),
    ("Drops & pickups", "game/scripts/pickup.gd", "Mined blocks and creature drop tables spawn floating items that are pulled to the player; stay in the world if the inventory is full."),
    ("Spawn beacon", "game/scripts/world.gd", "Tide Beacon beside the spawn: pulsing pearl, additive light shaft, rising motes, light. Marked on the map."),
    ("Explore map", "game/scripts/explore_map.gd", "1 px per tile, revealed in a 15-tile radius as you swim. Minimap top-right, full map on M."),
    ("Light rays", "game/shaders/rays.gdshader", "9 slanted screen-space shafts that drift, flicker and break up, with surface haze; fade with depth."),
    ("Arrival Reef landmarks", "game/scripts/world.gd", "Sandy spawn clearing, coral arch (east), dry home alcove in a rock hill (west), two cave entrances, starter copper. Fixed seed 1337."),
    ("Auto-tiling", "game/scripts/world.gd", "Each block picks 1 of 16 edge variants from its 4 neighbours + 1 of 3 texture variants."),
    ("Ground darkness", "game/scripts/world.gd", "Blocks darken in steps by distance from open water (8 levels, Terraria-style)."),
    ("Depth darkness", "game/scripts/world.gd", "CanvasModulate goes from blue reef tone to near-black abyss as the player descends; brighter when swimming up."),
    ("Player light", "game/scripts/world.gd", "Small soft light around the player; only noticeable deep down."),
    ("Glow layer", "game/scripts/world.gd + shaders/sway_glow.gdshader", "Glowmasks drawn additive above the darkness, pulsing; cave glow decor also casts small lights (max 60)."),
    ("Plant/coral sway", "shaders/sway.gdshader", "Shears decor sprites over time; amplitude per item from decor.json."),
    ("Giant kelp", "game/scripts/giant_kelp.gd", "Multi-frond kelp in 4 colours (light, medium, dark, olive). Each segment is a spring that lags its neighbour, so sway travels up the frond; it parts around the swimming player, whips when hit and settles slowly. Takes several hits (bends and browns as it weakens), then breaks into falling fragments and rains Kelp drops."),
    ("Bubble vents", "game/scripts/world.gd", "16 seabed spots emitting rising bubbles."),
    ("Plankton", "game/scripts/world.gd", "Glowing drifting particles that fade in and out around the camera."),
    ("Marine snow", "game/scripts/world.gd", "Pale drifting particles in the water."),
    ("Sediment puffs", "game/scripts/player.gd + dust.gd", "Swimming close to blocks kicks up particles in the block's colour; faster = more, sand = most."),
    ("Fish schools", "game/scripts/fish_school.gd", "Leader wanders, followers flock loosely, everyone scatters from the player."),
    ("Parallax", "game/scripts/world.gd", "3 background layers (far 0.1, mid 0.25, near 0.45) + screen-space ocean gradient and sun rays."),
]


def thumb(entry):
    """Make a scaled preview PNG on a dark backdrop; returns docs-relative path."""
    src = Image.open(os.path.join(GAME, entry["file"])).convert("RGBA")
    if entry["category"] == "tile":                       # crop material row, show full-block + edges
        r0 = entry["atlas_rows"][0]
        src = src.crop((0, r0 * 8, 16 * 8, r0 * 8 + 8))
    elif entry.get("frames"):                             # first frame strip
        fw = src.width // entry["frames"]
        src = src.crop((0, 0, fw * min(entry["frames"], 4), src.height))
    scale = max(1, min(6, 160 // max(src.width, src.height, 1)))
    if entry["category"] == "background":
        scale = 1
    im = Image.new("RGBA", (src.width * scale + 8, src.height * scale + 8), BG)
    im.alpha_composite(src.resize((src.width * scale, src.height * scale), Image.NEAREST), (4, 4))
    os.makedirs(IMG, exist_ok=True)
    name = f"{entry['category']}_{entry['name']}.png"
    im.save(os.path.join(IMG, name))
    return f"encyclopedia/{name}", src.size


def main():
    entries = []
    for p in glob.glob(os.path.join(GAME, "assets", "**", "*.json"), recursive=True):
        with open(p) as f:
            for e in json.load(f):
                e["_manifest"] = os.path.relpath(p, ROOT).replace("\\", "/")
                entries.append(e)
    by_cat = {c: [] for c in ORDER}
    for e in entries:
        by_cat.setdefault(e.get("category", "other"), []).append(e)

    lines = [f"# Abyssal — Asset Encyclopedia",
             "",
             f"_Auto-generated by `py catalog.py` on {date.today()} from the asset manifests. "
             f"Do not edit by hand: change the art script, re-run it, then re-run `catalog.py`._",
             "",
             "| Category | Count |", "|---|---|"]
    for c in by_cat:
        if by_cat[c]:
            lines.append(f"| [{TITLES.get(c, c)}](#{TITLES.get(c, c).lower().replace(' ', '-').replace('&', '')}) | {len(by_cat[c])} |")
    lines.append("")

    for c, items in by_cat.items():
        if not items:
            continue
        lines += [f"## {TITLES.get(c, c)}", ""]
        if c == "decor":
            kinds = sorted({i.get("kind", "") for i in items})
            lines.append("Placement kinds: " + ", ".join(f"`{k}`" for k in kinds) + "  ")
            lines.append("_sway = px of shader sway at the top · glow = has a glowmask (pulses, lights caves)_")
            lines.append("")
        lines += ["| Preview | Name | Info | Description |", "|---|---|---|---|"]
        for e in sorted(items, key=lambda e: (e.get("kind", ""), e["name"])):
            path, (w, h) = thumb(e)
            info = [f"{e.get('w', w)}×{e.get('h', h)}px"]
            for k in ("kind", "type", "frames", "parallax", "variants", "disposition", "behaviour",
                      "hp", "damage", "defense", "regen", "speed", "power", "tier", "stack"):
                if k in e:
                    info.append(f"{k}: {e[k]}")
            if e.get("sway"):
                info.append(f"sway {e['sway']}")
            if e.get("glow"):
                info.append("✨ glow")
            if e.get("front"):
                info.append("can be foreground")
            lines.append(f"| ![]({path}) | `{e['name']}` | {'<br>'.join(info)} | {e.get('desc', '')} |")
        lines.append("")

    lines += ["## World systems (in-engine)", "",
              "| System | Where | What it does |", "|---|---|---|"]
    lines += [f"| {a} | `{b}` | {c} |" for a, b, c in SYSTEMS]
    lines.append("")
    lines += ["## How to add an asset", "",
              "1. Add/modify a generator in `pixelkit/` or an art script in `art/<kind>/`.",
              "2. Give it a `desc` in that script's `write_manifest(...)` call.",
              "3. `py draw.py art/<kind>/<script>.py` (exports PNGs + manifest into `game/assets/`).",
              "4. `py catalog.py` to refresh this page.", ""]
    os.makedirs(DOCS, exist_ok=True)
    with open(os.path.join(DOCS, "ENCYCLOPEDIA.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(lines))
    print(f"{len(entries)} entries -> docs/ENCYCLOPEDIA.md")


if __name__ == "__main__":
    main()
