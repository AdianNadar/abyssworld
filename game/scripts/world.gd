extends Node2D
## Sunken Gardens world. Each biome generates as its own test world (F1 Beginner Reef,
## F2 Kelp Forest); see BIOMES for per-biome atmosphere, background and wildlife.
## Terrain is generated, then hand-placed landmarks are stamped in (clearing, coral arch,
## home alcove, cave entrances). Tiles auto-tile from their 4 neighbours and get
## Terraria-style blocky darkening by distance from open water.

const TILE := 8
var W := 320                      # world width in tiles (CHUNK x biomes in the full world)
const CHUNK := 320                # one biome's width
const LAYOUT := ["arctic", "rocky", "reef", "kelp", "wrecks"]   # the full world, left to right
const SEAM := 20                  # columns each side of a biome border that blend into each other
var H := 470                       # world rows (460 in worlds saved before the taller sea: see _sea_layout)
const UNDER := 200                # each biome's own rock reaches this far below its seabed; deep rock below
const CAVE_TOP := 48              # generator caves stay above this depth; _underground carves below it
var S0 := 80                      # seabed row at spawn (70 in older saved worlds)
const SEA_TALL := 10               # rows of open water added over the old sea (blue-water separation)
const NV := 3                     # texture variants per material (atlas rows per material)
const NIGHT_DARK := 0.9           # how far night darkens the sea (Game.night_k() = 1)
const NIGHT_UNDER := 10.0         # blocks: once the whole view is this far under the seabed, night is gone (caves stay as by day)
var _under := 0.0                 # 0 open sea .. 1 underground (night / golden hour scaled by 1 - _under)
const SUNDIAL_NEAR := 10.0        # tiles: within this of a Sundial the HUD shows the time
const LIGHT := [1.0, 0.8, 0.62, 0.47, 0.35, 0.25, 0.17, 0.1]   # brightness by depth into solid ground
const DIRS4: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

enum Mat { SAND, CORAL, REEF, CAVE, HARDSAND, GOLDSAND, MOSSROCK, SEDIMENT, PEBBLES, ICE, BLUEICE, SILT, FROSTROCK,
	WRECKSAND, GRAVEROCK, HULL, DECK, BEAM, SULPHUR, MAGMA, GLASS, IRON, MARBLE, PLANTMUSH, DEEPFROST, GOLDPLATE, BONE,
	FROSTBRICK, MOSSBRICK, CORALBRICK, GRAVEBRICK, SANDSTONE, DARKSTONE, NESTROCK, GOLD, TIPLATE }   # == atlas row groups (art/tiles/sunken_terrain.py)
const MAT_DUST := [Color8(214, 200, 160), Color8(128, 108, 160), Color8(66, 92, 120), Color8(44, 52, 80),
	Color8(160, 120, 76), Color8(226, 170, 70), Color8(70, 92, 66), Color8(170, 96, 56), Color8(176, 132, 96),
	Color8(214, 234, 248), Color8(120, 162, 214), Color8(160, 176, 192), Color8(96, 110, 128),
	Color8(168, 158, 136), Color8(84, 88, 96), Color8(86, 70, 58), Color8(118, 104, 88), Color8(66, 56, 50),
	Color8(200, 180, 70), Color8(255, 120, 40), Color8(190, 230, 245), Color8(208, 144, 92), Color8(222, 218, 208),
	Color8(110, 170, 70), Color8(60, 72, 92), Color8(232, 184, 70), Color8(206, 196, 168),
	Color8(120, 140, 168), Color8(74, 96, 70), Color8(150, 104, 184), Color8(88, 92, 102), Color8(208, 168, 116),
	Color8(70, 62, 92), Color8(92, 64, 74), Color8(236, 190, 60), Color8(150, 166, 182)]
# mining: seconds with a power-1 tool, tool tier needed, item dropped
const HARDNESS := [0.5, 1.5, 2.0, 3.0, 1.2, 0.5, 2.0, 2.2, 0.9, 1.4, 2.4, 0.5, 2.2, 0.5, 2.2, 1.0, 0.9, 1.4, 9.0, 9.0, 0.6, 3.0, 9.0, 0.6, 2.2, 3.0, 1.6, 2.2, 2.0, 1.5, 2.2, 1.6, 3.5, 9.0, 3.2, 3.0]
## Block durability: HP = HARDNESS x HP_PER_HARD; a tool swing takes off its `power` (interact `_mine`).
const HP_PER_HARD := 100.0
func block_hp(m: int) -> float:
	return float(HARDNESS[m]) * HP_PER_HARD
const TIER := [1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 9, 9, 1, 2, 9, 1, 1, 2, 1, 1, 1, 1, 1, 1, 4, 9, 3, 2]   # 9: no tool can mine it yet
const DROP := ["sand", "coral", "reefrock", "caverock", "hardsand", "sand", "mossy_rock", "sediment_rock", "pebbles",
	"ice", "blue_ice", "silt", "frost_rock", "sand", "grave_rock", "wood", "wood", "wood", "", "", "glass_block", "iron_ore", "", "plant_mush", "frost_rock", "gold_plated", "",
	"frost_brick", "mossy_brick", "coral_brick", "grave_brick", "sandstone", "darkstone", "", "gold_ore", "titanium_brick"]
const WALL_DROP := ["sand_wall", "coral_wall", "reef_wall", "cave_wall", "hardsand_wall", "hardsand_wall", "reef_wall", "reef_wall", "hardsand_wall",
	"ice_wall", "ice_wall", "sand_wall", "reef_wall", "sand_wall", "reef_wall", "hull_wall", "hull_wall", "hull_wall", "reef_wall", "reef_wall", "glass_wall", "reef_wall", "", "reef_wall", "reef_wall", "gold_plated_wall", "",
	"frost_brick_wall", "mossy_brick_wall", "coral_brick_wall", "grave_brick_wall", "", "darkstone_wall", "", "", "titanium_brick_wall"]
## Walls: values below NAT are natural (generated) walls - their own rough look, nothing drops
## when broken; walls the player places are stored as material + NAT (crafted look, they drop).
const NAT := 40                  # == NAT_ROWS in art/tiles/sunken_terrain.py (spare rows for new materials)
const OLD_NAT := 26              # saves from before the spare rows stored crafted walls as material + 26
const SOFT := [Mat.SAND, Mat.HARDSAND, Mat.GOLDSAND, Mat.SILT, Mat.WRECKSAND, Mat.PLANTMUSH]
const WOOD := [Mat.HULL, Mat.DECK, Mat.BEAM]     # wreck timber
const ICY := [Mat.ICE, Mat.BLUEICE]      # translucent: never darkens fully however deep inside

## Per-biome look and life. bg = [texture, scroll x, scroll y, ridge y, colour below].
## spawns = [creature, max alive, habitat, spawn chance per refill]
const BIOMES := {
	"reef": {"title": "Beginner Reef",
		"shallow": Color(0.72, 0.82, 1.0), "tone": Color(0.6, 0.7, 0.92), "abyss": Color(0.15, 0.17, 0.3),
		"ocean": [Color(0.11, 0.36, 0.55), Color(0.04, 0.16, 0.32), Color(0.01, 0.04, 0.11)],
		"rays": Color(0.55, 0.85, 1.0), "snow": Color(0.85, 0.95, 1.0, 0.45),
		"bg": [["bg_far", 0.08, 0.16, -78.0, Color8(20, 54, 90)], ["bg_far2", 0.18, 0.28, -82.0, Color8(20, 54, 86)],
			["bg_mid", 0.3, 0.4, -84.0, Color8(8, 26, 50)], ["bg_near", 0.48, 0.58, -96.0, Color8(5, 16, 32)]],
		"spawns": [["puffer", 4, "reef", 1.0], ["pinktail_triggerfish", 1, "open", 1.0], ["sunfish", 1, "upper", 0.25],
			["lanternjaw", 3, "cave", 1.0]]},
	"rocky": {"title": "Rocky Reef",
		"shallow": Color(0.86, 0.94, 1.0), "tone": Color(0.8, 0.86, 0.94), "abyss": Color(0.04, 0.05, 0.08),
		"ocean": [Color(0.08, 0.4, 0.52), Color(0.03, 0.19, 0.32), Color(0.01, 0.05, 0.12)],
		"rays": Color(0.6, 0.95, 1.0), "snow": Color(0.9, 0.95, 1.0, 0.45),
		"bg": [["rocky_far", 0.08, 0.16, -78.0, Color8(66, 78, 88)], ["rocky_far2", 0.18, 0.28, -82.0, Color8(88, 64, 60)],
			["rocky_mid", 0.3, 0.4, -84.0, Color8(112, 60, 38)], ["rocky_near", 0.48, 0.58, -96.0, Color8(30, 18, 12)]],
		"spawns": [["rock_crab", 9, "rock", 1.0], ["rock_crab_red", 5, "floor", 1.0], ["rock_crab_pebble", 6, "pebble", 1.0],
			["rock_crab_purple", 4, "crevice", 1.0], ["rock_crab_hermit", 4, "sand", 1.0], ["rock_crab_large", 3, "boulder", 1.0],
			["stonefish", 3, "stonebed", 1.0], ["blenny", 9, "rocktop", 1.0], ["granulosa_star", 3, "star", 1.0],
			["urchin", 12, "boulder", 1.0], ["urchin_float", 8, "drift", 1.0], ["lionfish", 3, "open", 1.0],
			["lanternjaw", 2, "cave", 1.0]]},
	"kelp": {"title": "Kelp Forest",
		"shallow": Color(0.86, 0.96, 0.7), "tone": Color(0.64, 0.8, 0.56), "abyss": Color(0.17, 0.25, 0.15),
		"ocean": [Color(0.32, 0.52, 0.3), Color(0.13, 0.28, 0.17), Color(0.02, 0.06, 0.04)],
		"rays": Color(0.95, 1.0, 0.55), "snow": Color(0.85, 1.0, 0.7, 0.4),
		"bg": [["kelp_far", 0.08, 0.16, -78.0, Color8(40, 84, 58)], ["kelp_far2", 0.18, 0.28, -82.0, Color8(28, 64, 46)],
			["kelp_mid", 0.3, 0.4, -84.0, Color8(16, 42, 30)], ["kelp_near", 0.48, 0.58, -96.0, Color8(7, 20, 14)]],
		"spawns": [["lumpsucker", 6, "kelp", 1.0], ["dogfish", 4, "seabed", 1.0], ["rockfish", 5, "rock", 1.0],
			["seabass", 5, "open", 1.0], ["crab", 8, "seabed", 1.0], ["lanternjaw", 2, "cave", 1.0]]},
	"arctic": {"title": "Arctic Waters",
		"shallow": Color(0.74, 0.86, 1.0), "tone": Color(0.5, 0.62, 0.86), "abyss": Color(0.12, 0.15, 0.27),
		"ocean": [Color(0.1, 0.27, 0.46), Color(0.03, 0.09, 0.21), Color(0.005, 0.02, 0.06)],
		"rays": Color(0.5, 0.78, 1.0), "rays_k": 0.85, "snow": Color(0.88, 0.95, 1.0, 0.55), "cold": 1.0,
		# bg layers here also hang from the top: 6th value = colour filled above the texture
		"bg": [["arctic_hills", 0.05, 0.12, -40.0, Color8(44, 74, 108)], ["arctic_far", 0.1, 0.2, -138.0, Color8(58, 96, 138), Color8(146, 177, 206)],
			["arctic_mid", 0.25, 0.35, -136.0, Color8(40, 64, 96), Color8(202, 216, 228)],
			["arctic_near", 0.45, 0.55, -156.0, Color8(12, 20, 32), Color8(77, 88, 103)]],
		# few animals, big encounters. Packs (penguins, narwhals) spawn together via "pack";
		# belugas sometimes bring a calf ("baby" in the manifest).
		"spawns": [["penguin", 8, "under_ice", 0.8], ["lions_mane", 5, "water", 1.0], ["sea_spider", 3, "floor", 1.0],
			["sea_spider_young", 5, "floor", 1.0], ["narwhal", 3, "open_mid", 0.45], ["greenland_shark", 1, "deep_open", 0.35],
			["beluga", 1, "mid", 0.5]]},
	"wrecks": {"title": "The Wrecks",
		"shallow": Color(0.66, 0.74, 0.8), "tone": Color(0.46, 0.53, 0.6), "abyss": Color(0.025, 0.035, 0.05),
		"ocean": [Color(0.17, 0.24, 0.29), Color(0.07, 0.11, 0.15), Color(0.012, 0.022, 0.035)],
		"rays": Color(0.62, 0.78, 0.8), "rays_k": 0.5, "snow": Color(0.72, 0.8, 0.78, 0.32),
		"bg": [["wreck_hills", 0.05, 0.12, -82.0, Color8(34, 44, 52)], ["wreck_far", 0.1, 0.2, -78.0, Color8(30, 40, 48)], ["wreck_mid", 0.25, 0.35, -76.0, Color8(20, 27, 33)],
			["wreck_near", 0.45, 0.55, -96.0, Color8(10, 13, 17)]],
		# hardest biome: hostile, mixed encounters around every wreck. Habitats come from the
		# wreck index (_index_wrecks); "pack" species spawn as schools / groups.
		"spawns": [["red_snapper", 16, "wreck_near", 1.0], ["ghostfish", 9, "wreck_near", 0.8], ["barracuda", 4, "open_wreck", 1.0],
			["bull_shark", 2, "hull_open", 0.7], ["octopus", 5, "wreck_surface", 1.0],
			["drowned_cutlass", 5, "wreck_in", 1.0], ["drowned_musket", 4, "wreck_post", 1.0]]},
	# the bottom layer under every biome (in_dark_area): its look takes over by _dark_k; spawns via spawns.txt [dark]
	"dark": {"title": "Dark Caverns",
		"shallow": Color(0.5, 0.48, 0.66), "tone": Color(0.36, 0.34, 0.5), "abyss": Color(0.07, 0.06, 0.12),
		"ocean": [Color(0.04, 0.035, 0.08), Color(0.02, 0.016, 0.045), Color(0.006, 0.005, 0.016)],
		"rays": Color(0.4, 0.35, 0.6), "rays_k": 0.0, "snow": Color(0.62, 0.55, 0.85, 0.22),
		"bg": [], "spawns": []},
}
const BIG_AI := ["stalker", "charger", "pod", "spider", "hunter", "frilled"]   # big encounters keep their distance from each other
const MAX_ATTACKERS := 3          # wrecks: at most this many creatures commit to an attack at once (fairness)
const KELP_COLOURS := ["light", "medium", "dark", "olive"]
const MAX_LIGHTS := 60
# darkness model: modulate colour by depth below the seabed at spawn
const SHALLOW := Color(0.72, 0.82, 1.0)
const REEF_TONE := Color(0.6, 0.7, 0.92)
const ABYSS := Color(0.03, 0.045, 0.09)

@onready var tiles: TileMapLayer = $Tiles
@onready var walls: TileMapLayer = $Walls
@onready var decor_back: Node2D = $DecorBack
@onready var decor_front: Node2D = $DecorFront
@onready var glow_layer: CanvasLayer = $Glow
@onready var fish_root: Node2D = $Fish
@onready var creature_root: Node2D = $Creatures
@onready var player: CharacterBody2D = $Player
@onready var ocean: TextureRect = $Background/Ocean
@onready var rays: ColorRect = $Background/Rays
@onready var explore: Node = $ExploreMap
@onready var interact: Node2D = $Interact
@onready var canvas_mod: CanvasModulate = $CanvasModulate
@onready var parallax_root: Node2D = $Parallax
@onready var dust: Node2D = $Dust

var solid := {}                   # Vector2i -> Mat
var shape := {}                   # Vector2i -> SHAPE_* (hammered half blocks / slopes; absent = full block)
var wall := {}                    # Vector2i -> wall row (== Mat)
var deco := {}                    # floor cell -> Array[Node] standing on it (removed when dug)
var rubble := {}                  # cell the rubble occupies -> Sprite2D
var rubble_defs := {}             # mat ("sand"/"stone"/"coral"/"cave") -> Array[Dictionary]
const RUBBLE_MAT := ["sand", "coral", "stone", "cave", "stone", "sand", "sand", "stone", "stone", "stone", "ice", "ice", "ice", "ice",
	"wreck", "wreck", "wreck", "wreck", "wreck", "", "", "", "", "", "", "", "", "", "", "", "", "", "dark"]   # by Mat
var biome := "reef"
var full := true                  # true: all biomes side by side (LAYOUT); false: one biome test world
var _ox := 0                      # spawn context: tile x where the current biome's chunk starts
var CW := 320                     # spawn context: that chunk's width
var _chunk := 2                   # spawn context: chunk index
var _cells_all: Array = []        # full world: per-chunk habitat index (_cells), world coords
var _weights := {}                # biome -> 0..1 blend weight at the camera
var _cull_t := 0.0
var _enc_t := 0.0
var _patches: Array = []          # glow patches: {l, g, ph, base}
var _pn := FastNoiseLite.new()
var kelps: Array = []             # giant kelp formations (giant_kelp.gd)
var _kelp_bits: CPUParticles2D
var _pod_t := 12.0                # reef: seconds until the next dolphin pod
var objects := {}                 # cell -> {"id", "nodes"} placed objects (lanterns)
var vents: Array = []             # superhot vents (vent.gd), one per Beginner Reef
var protected := {}               # cells (blocks and walls) nothing can mine or blast: the vent, the arena
var no_build := {}                # cells nothing can be built in: the rocky arena
var bare_mush := {}               # plant mush that never grows algae crust or plants (tree canopies)
var mussels: Array = []           # mussel stacks: each an Array of mussel sprites (hit one, all break)
var boss_statue: Sprite2D = null  # the great crab statue in the rocky arena
var statue_broken := false         # cracked once King Crabnaut is beaten: 100 fish guts rebuild it
var _statue_cracks: Array = []
const RESUMMON_COST := 100
var _shake := 0.0                  # screen shake strength (decays)
var _arena := {}                  # rocky arena while generating (local coords): ax, fy, side, door
var icicles: Array = []           # arctic cave icicles that can fall: {"nodes", "t" (regrow timer)}
var _falling: Array = []          # icicles on their way down
var _icicle_t := 0.0
const ICICLE_DAMAGE := 12.0
const ICICLE_REGROW := 30.0
var charges: Array = []           # magma charges + placed charged crystals (charge.gd)
var ropes := {}                   # cell -> true: placed kelp rope (drawn by _rope_layer, swaying)
var _rope_hp := {}                # rope column top cell -> hits left
var _rope_cd := {}                # rope column top cell -> seconds until it can be hit again
var _rope_layer: Node2D
var _rope_tex: Texture2D
var _chain_tex: Texture2D
var vault_storage: Array = []      # Iron Vaults: one shared 30-stack store per world (every vault opens it)
var _rope_t := 0.0
var spawn_point := Vector2.ZERO
var cam: Camera2D
var hdk := 1.0                     # camera zoom at 100% (2 with HD art: world viewport at 2x pixels)
var _n_cluster: FastNoiseLite     # coral clumps
var _n_kelp: FastNoiseLite        # kelp forests (sand only)
var surface := PackedInt32Array()
var rng := RandomNumberGenerator.new()
var decor_defs := {}              # kind -> Array[Dictionary]
var _sway_mats := {}
var _light_tex: GradientTexture2D
var door_shut := {}                      # cells of closed doors: solid to point_solid (creatures, projectiles)
var lightmap: Node2D                    # lightmap.gd: one overlay pass for all lights (ambient = old canvas_mod colour)
var _layers: Array = []
var _far_n := 1                  # parallax: how many far layers (ghost ship / whale go after them)
var _player_light: PointLight2D
var _kelp_tex := {}
var _lights := 0
var _plankton: CPUParticles2D
var ceil_y := PackedInt32Array()  # arctic: first open row under the ice in each column
var _ice_walls: Array = []        # arctic: cells inside iceberg chambers (get ice back walls)
var _whale: Sprite2D              # arctic: distant silhouette gliding through the far layer
var _whale_t := 30.0
var _whale_x := 0.0
var _beams: Array = []
var wrecks: Array = []            # wrecks: {rect: Rect2i, interior: Array, kind, big}
var _wood_top := PackedInt32Array()   # wrecks: topmost wreck-timber row per column (H = none)
var _flicker: Array = []          # wrecks: ghost lights that waver
var _mists: Array = []
var _ghostship: Sprite2D
var _ghost_t := 25.0
var _ghost_x := 0.0
var _silt_t := 3.0
var _inside := 0.0                # wrecks: 0..1 how enclosed by a hull the player is (darkens)
var _tokens := {}                 # wrecks: creature -> seconds left holding an attack slot
var _shot := ""
var _tour := ""                     # --structs=<prefix>: photograph one of every underground structure
var _survey := ""                   # --survey=<prefix>: photograph the surface at 6 points across the world
var structures: Array = []          # every structure built: {"kind", "biome", "c"} (world cells)
var _pillars := 0                   # arena back pillars placed (test check)
var _start := ""                    # --start=arena: begin beside the crab statue (boss testing)
var _swarm_shot := ""               # --swarm=<prefix>: summon The Dead Swarm and photograph every phase
var _bosstest := ""                 # --bosstest[=swarm|crab] / F7 / F9: a boss test world with the boss kit
var _furntest := false              # --furniture / F10: the furniture gallery test world
var _propstest := false             # --props / props_test.bat: sponges, dummies, DPS Meter, cushions
var _tank := ""                     # --tank[=<creature>] / tank_test.bat: the creature tank (_tank_start)
var _snapshot := ""                     # --snap=<prefix>: save the world view every SNAP_EVERY s (SNAP_N shots), then quit
var _snapshot_t := 0.0
var _snapshot_i := 0
const SNAP_EVERY := 3.0
const SNAP_N := 6
var _gallery := false               # --gallery / zoo_test.bat: every creature in its own floating tank (gallery.gd)
var _zoo := false                   # --zoo / zoo_test.bat: the tank filled with one of every creature (_zoo_fill)
var _tank_shot := ""                # --tankshot=<prefix>: photograph the tank's creature, then quit
var _tank_list: Array = []
var _tank_i := 0
var _furn_rooms: Array = []         # its rooms, for --furniture=<prefix> photos
var _frame := 0
var _visitor := ""          # --visitor=<creature>: the smoke test spawns one beside you, then hits it
var _visitor_node: Node2D
var edited := {}                    # cells changed since the world was built (saved; see save_state)
var farm: Node2D                    # farm.gd: algae crust, kelp seed plots, bare mush, Algae Vats
var tanks: Node2D                   # tanks.gd: fish tanks, nets and the creature in your net
var nav = preload("res://scripts/nav.gd").new()   # nav.gd: creature pathing round rock (remade per build)
var hunt: Node2D                    # eco_hunt.gd: predators hunting prey (Living Ocean part 7)
var pelagic: Node2D                 # pelagic.gd: blue water, the open top layer (bait balls, rafts, ocean hunters)
var coral: Node2D                   # coral.gd: the new coral layer (back / mid / front pieces)
var deco_gone := {}                 # floor cells whose plants / coral / rubble were broken (saved)
var built_frame := 0                 # process frame the world finished building ("New!" notices wait)
var _built := false                 # false while generating (and applying a save)
var _loading := false                # building a saved world behind the curtain (yields per stage)


func _ready() -> void:
	nav.setup(self)
	Game.world = self
	cam = player.get_node("Camera2D")
	hdk = 2.0 if Game.hd() else 1.0               # HD player / merfolk boy: the world viewport has 2x the pixels
	cam.zoom = Vector2(hdk, hdk)
	_tk = 1
	tiles.tile_set = _terrain_tileset()
	walls.tile_set = _walls_tileset()
	tiles.scale = Vector2.ONE / _tk                 # HD tiles: 16 px art in 8 px cells
	walls.scale = Vector2.ONE / _tk
	_light_tex = _make_light_tex()
	_load_decor()
	_load_rubble()
	for c in KELP_COLOURS:
		var segs := []
		for v in 4:
			segs.append(load("res://assets/decor/kelp/%s_seg_%d.png" % [c, v]))
		_kelp_tex[c] = {"segs": segs, "top": load("res://assets/decor/kelp/%s_top.png" % c),
				"base": load("res://assets/decor/kelp/%s_base.png" % c)}
	_make_player_light()
	lightmap = preload("res://scripts/lightmap.gd").new()   # every PointLight2D is drawn by the lightmap
	add_child(lightmap)
	lightmap.setup(self)
	_make_marine_snow()
	_make_ambience()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--snap="):
			_snapshot = a.substr(7)
		if a.begins_with("--shot="):
			_shot = a.substr(7)
		elif a.begins_with("--visitor="):
			_visitor = a.substr(10)
		elif a.begins_with("--structs="):
			_tour = a.substr(10)
		elif a.begins_with("--survey="):
			_survey = a.substr(9)
			_tour = "survey"
		elif a.begins_with("--envshot="):
			_envshot = a.substr(10)
		elif a.begins_with("--bgshot="):
			_bgshot = a.substr(9)
		elif a == "--oldsea":
			_oldsea = true
		elif a == "--lootcheck":
			_lootcheck = true
		elif a.begins_with("--perf"):
			_perf = a.substr(7) if a.length() > 6 else "all"
		elif a.begins_with("--bloodshot="):
			_bloodshot = a.substr(12)
		elif a.begins_with("--warmshot="):
			_warmshot = a.substr(11)
		elif a.begins_with("--biome="):
			biome = a.substr(8)
			full = false
		elif a.begins_with("--start="):
			_start = a.substr(8)
		elif a.begins_with("--bosstest"):
			_bosstest = "crab" if a == "--bosstest=crab" else "swarm"
			biome = "rocky" if _bosstest == "crab" else "wrecks"
			full = false
		elif a.begins_with("--furniture"):
			_furntest = true
			if a.begins_with("--furniture="):
				_tour = a.substr(12)                  # photograph every room (see _structure_tour)
			biome = "reef"
			full = false
		elif a.begins_with("--tankshot="):
			_tank_shot = a.substr(11)
		elif a == "--gallery":
			_gallery = true
			_tank = "-"
			_start = "gallery"
			biome = "reef"
			full = false
		elif a == "--zoo":
			_zoo = true
			_tank = "-"
			biome = "reef"
			full = false
		elif a.begins_with("--tank"):
			_tank = a.substr(7) if a.begins_with("--tank=") else "-"
			biome = "reef"
			full = false
		elif a == "--props":
			_propstest = true
			biome = "reef"
			full = false
		elif a.begins_with("--pearls"):
			_pearl_shot = a.substr(9) if a.begins_with("--pearls=") else "-"     # "-": play, no photos
			biome = "reef"
			full = false
		elif a.begins_with("--swarm="):
			_swarm_shot = a.substr(8)
			biome = "wrecks"
			full = false
	if not Saves.preset.is_empty():             # a Preset World from the menu (presets.gd)
		biome = str(Saves.preset.get("biome", "reef"))
		full = bool(Saves.preset.get("full", false))
		_start = str(Saves.preset.get("start", ""))
		if _start == "gallery":                  # Creature Gallery: runs as the creature tank (gallery.gd)
			_gallery = true
			_tank = "-"
	if Saves.active():          # a saved world: the full world from its seed, then its changes
		full = true
		biome = "reef"
		_loading = true         # yields a frame between stages so the curtain's bar moves
		get_tree().paused = true                     # nothing ticks on a half-built world
		await _build_world(int(Saves.world_save.get("seed", 1337)))
		_loading = false
		get_tree().paused = false
		return
	if Game.count_item("coral_pickaxe") == 0 and Game.equip["hook"] == null and Saves.preset.is_empty():
		Game.give_test_kit()    # game.tscn run directly: the dev kit
	_build_world(1337)          # fixed seed = the same world every launch (R = random)
	if _furntest:
		_furniture_test.call_deferred()
	elif _propstest:
		_props_test.call_deferred()
	elif _tank != "":
		_tank_start.call_deferred()
	elif _bosstest == "crab":
		_crab_test.call_deferred()
	elif _bosstest != "":
		_boss_test.call_deferred()


## Props test (--props / props_test.bat): the Beginner Reef test world (never saved) with a flat
## yard right of the beacon: a Training Dummy, a Large Training Dummy and three sea sponge clumps,
## the DPS Meter worn, Kelp Cushions and Sponges in the bag. You start at the left end of the yard.
func _props_test() -> void:
	var x0 := W / 2 + 4
	var x1 := x0 + 44
	var fy := 9999
	for x in range(x0, x1 + 1):
		fy = mini(fy, int(surface[x]) - 1)
	fy = maxi(fy, 24)
	for x in range(x0 - 1, x1 + 2):                      # clear the space, fill under the floor
		for y in range(fy - 10, fy):
			var c := Vector2i(x, y)
			solid.erase(c)
			shape.erase(c)
			_free_deco(c)
			if rubble.has(c):
				rubble[c].queue_free()
				rubble.erase(c)
			ropes.erase(c)
		for y in range(fy, fy + 5):
			var c := Vector2i(x, y)
			_free_deco(c)
			solid[c] = Mat.SAND
			shape.erase(c)
	for c in objects.keys():
		if objects.has(c) and c.x >= x0 - 1 and c.x <= x1 + 1 and c.y >= fy - 10 and c.y < fy:
			remove_object(c)
	_paint()
	place_object(Vector2i(x0 + 8, fy - 1), "dummy")
	place_object(Vector2i(x0 + 15, fy - 1), "large_dummy")
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for dx in [26, 33, 40]:
		_sponge_clump(Vector2i(x0 + dx, fy), r)
	if Game.equip["acc1"] != null:
		Game.add_item(Game.equip["acc1"].id, 1)
	Game.equip["acc1"] = {"id": "dps_meter", "n": 1}
	Game.remove_item("dps_meter", 1)
	if Game.count_item("kelp_cushion") < 20:
		Game.add_item("kelp_cushion", 20 - Game.count_item("kelp_cushion"))
	Game.inventory_changed.emit()
	Game.stats_changed.emit()
	player.position = Vector2((x0 + 2) * TILE + 4, fy * TILE - 12)
	player.velocity = Vector2.ZERO
	Game.popup.emit(player.global_position + Vector2(0, -24), "Props test: dummies, sponges, cushions", Color(1.0, 0.9, 0.5))


## Creature tank (--tank[=<creature>] / tank_test.bat): the Beginner Reef test world (never saved)
## with nothing in it but what you put there - the spawn director, schools and dolphins are off -
## and you can't be hurt. Keys: [ / ] the previous / next creature (replaces the ones out), Enter
## another of it, Backspace clear them all, T they ignore you / hunt you, \ day / noon / night.
## --tankshot=<prefix> also hides the HUD and saves <prefix>_0..5.png as it swims about, then quits.
const TANK_SKIP_AI := ["boss_crab", "voltwing", "narwhal_king", "reef_colossus", "seap", "dead_swarm", "dark_goliath", "dead_swarm_unit", "crab_knight", "npc", "school", "swarm"]


func _tank_start() -> void:
	Game.tank = true
	Game.tank_calm = false
	Game.world_minutes = 10 * 60
	if Game.items.has("crabarang"):                   # the Crabarang in slot 1 to try on the tank
		Game.inv[0] = {"id": "crabarang", "n": 1}
		Game.select(0)
	if Game.items.has("jaws_of_death"):               # the Jaws of Death in slot 2
		Game.inv[1] = {"id": "jaws_of_death", "n": 1}
		Game.select(1)
		Game.inventory_changed.emit()
	for c in creature_root.get_children():
		c.queue_free()
	for sc in fish_root.get_children():
		sc.queue_free()
	_alive.clear()
	_tank_list.clear()
	for n in Game.creatures:
		var d: Dictionary = Game.creatures[n]
		if not str(d.get("ai", "")) in TANK_SKIP_AI and not d.get("boss", false) and not d.get("npc", false):
			_tank_list.append(n)
	_tank_list.sort()
	_tank_i = maxi(0, _tank_list.find(_tank))
	if _gallery:
		Game.tank_calm = true
		preload("res://scripts/gallery.gd").new().build(self)
		return
	player.position = spawn_point + Vector2(0, -7 * TILE)
	player.velocity = Vector2.ZERO
	if _zoo:
		Game.tank_calm = true
		_zoo_fill()
		Game.message("Creature zoo: one of every creature, scattered at random. Enter reshuffle, T calm/hunt, \\ time of day", Color(0.7, 0.9, 1.0))
		return
	_tank_spawn()
	Game.message("Creature tank: [ ] change creature, Enter add one, Backspace clear, T calm/hunt, \\ time of day", Color(0.7, 0.9, 1.0))


## Creature zoo (--zoo / zoo_test.bat): every creature in the game (bosses, NPCs and boss parts
## aside) dropped at random over the whole test world in no order - floor dwellers on the seabed,
## morays in cave walls, schools and plankton swarms as their groups, the rest in open water.
## They never despawn (no director); Enter shuffles them all again.
const ZOO_SKIP := ["boss_crab", "voltwing", "narwhal_king", "reef_colossus", "seap", "seap_probe", "dead_swarm",
		"dark_goliath", "dead_swarm_unit", "crab_knight", "npc"]
const ZOO_FLOOR_AI := ["crawler", "urchin", "anchor", "sand_worm", "bottom", "giant_hermit", "spider", "nester", "sailor", "octopus"]


func _zoo_fill() -> void:
	_tank_clear()
	for sc in fish_root.get_children():
		sc.queue_free()
	var r := RandomNumberGenerator.new()
	r.randomize()
	var names: Array = []
	for n in Game.creatures:
		var d: Dictionary = Game.creatures[n]
		if str(d.get("ai", "")) in ZOO_SKIP or d.get("boss", false) or d.get("npc", false):
			continue
		names.append(n)
	names.shuffle()
	var walls: Array = []                               # cave wall faces for the morays
	for k in 4000:
		var c := Vector2i(r.randi_range(4, W - 5), r.randi_range(10, H - DARK - 10))
		if not solid.has(c) and (solid.has(c + Vector2i.LEFT) != solid.has(c + Vector2i.RIGHT)):
			walls.append(c)
			if walls.size() > 40:
				break
	var made := 0
	for i in names.size():
		var n: String = names[i]
		var d: Dictionary = Game.creatures[n]
		var ai := str(d.get("ai", ""))
		var x := r.randi_range(10, W - 11)
		var floor_y := surface[x]
		for y in range(maxi(2, surface[x] - 30), H - 1):  # the first floor under open water
			if solid.has(Vector2i(x, y)):
				floor_y = y
				break
		if ai == "school":
			_school(n, x, floor_y - r.randi_range(4, 14), 900 + i)
		elif ai == "swarm":
			_swarm(n, x, floor_y - r.randi_range(4, 12), 950 + i)
		elif ai == "moray":
			if walls.is_empty():
				continue
			var c: Vector2i = walls[r.randi() % walls.size()]
			spawn_creature(d, Vector2(c) * TILE + Vector2(4, 4))
		elif ai in ZOO_FLOOR_AI or n in FLOOR_WALKERS or d.get("ground", false) or d.has("temper"):
			spawn_creature(d, Vector2(x, floor_y - 1) * TILE + Vector2(4, 5))
		else:
			var p := Vector2(x * TILE + 4, (floor_y - r.randi_range(3, 22)) * TILE)
			for k in 12:                                    # room for it
				if box_free(p, Vector2(10, 8)):
					break
				p.y -= 8.0
			spawn_creature(d, p)
		made += 1
	Game.message("Zoo: %d creatures" % made, Color(1.0, 0.9, 0.5))


func _tank_clear() -> void:
	for c in creature_root.get_children():
		c.queue_free()
	_alive.clear()


func _tank_spawn() -> void:
	if _tank_list.is_empty():
		return
	var n: String = _tank_list[_tank_i]
	var p := player.global_position + Vector2(player.facing * 64.0 + randf_range(-10, 10), randf_range(-16, 4))
	for k in 8:                                         # open water for it
		if box_free(p, Vector2(6, 6)):
			break
		p.y -= 8.0
	spawn_creature(Game.creatures[n], p)
	Game.message("Tank: %s (%d/%d)" % [n, _tank_i + 1, _tank_list.size()], Color(1.0, 0.9, 0.5))


func _tank_key(k: int) -> bool:
	if _gallery and not k in [KEY_T, KEY_BACKSLASH]:
		return false                                      # the gallery: Enter still works the tank hatches
	match k:
		KEY_BRACKETRIGHT, KEY_BRACKETLEFT:
			_tank_i = posmod(_tank_i + (1 if k == KEY_BRACKETRIGHT else -1), _tank_list.size())
			_tank_clear()
			_tank_spawn.call_deferred()
		KEY_ENTER, KEY_KP_ENTER:
			if _zoo:
				_zoo_fill.call_deferred()
			else:
				_tank_spawn()
		KEY_BACKSPACE:
			_tank_clear()
		KEY_T:
			Game.tank_calm = not Game.tank_calm
			Game.message("Tank: creatures %s" % ("ignore you" if Game.tank_calm else "notice you"), Color(0.7, 0.9, 1.0))
		KEY_BACKSLASH:
			var times := [10 * 60, 12 * 60 + 30, 22 * 60]
			var i := 0
			for j in times.size():
				if absi(int(Game.world_minutes) % 1440 - times[j]) < 30:
					i = (j + 1) % times.size()
			Game.world_minutes = times[i]
			Game.message("Tank: %s" % ["day", "noon", "night"][i], Color(0.7, 0.9, 1.0))
		_:
			return false
	return true


func _tank_photos() -> void:
	_frame += 1
	if _frame == 2:
		var hud = get_node_or_null("/root/GameRoot/HUD/Root")
		if hud:
			hud.visible = false
		$Interact.visible = false
	var at := [150, 200, 250, 300, 350, 400]
	var i := at.find(_frame)
	if i >= 0:
		get_tree().root.get_texture().get_image().save_png("%s_%d.png" % [_tank_shot, i])
	if _frame > at[-1]:
		get_tree().quit()


## Crab test (--bosstest=crab, or F9 in any test world): the Rocky Reef test world (never saved),
## the player beside the crab statue in full iron (the intended tier; Crabplate is in the bag)
## with the boss kit and 999 Fish Guts to rebuild the statue and fight him again.
func _crab_test() -> void:
	Game.give_boss_kit()
	for sl in ["head", "body", "legs"]:
		var st = Game.equip[sl]
		Game.add_item(st.id, 1)
	Game.equip["head"] = {"id": "iron_helmet", "n": 1}
	Game.equip["body"] = {"id": "iron_chestplate", "n": 1}
	Game.equip["legs"] = {"id": "iron_tail", "n": 1}
	Game.remove_item("iron_helmet", 1)
	Game.remove_item("iron_chestplate", 1)
	Game.remove_item("iron_tail", 1)
	Game.add_item("fish_guts", 999)
	Game.inventory_changed.emit()
	Game.stats_changed.emit()
	_start_at_arena()
	Game.popup.emit(player.global_position + Vector2(0, -24), "Crab test: hit the statue. 999 Fish Guts to rebuild it",
			Color(1.0, 0.85, 0.6))


## Boss test (--bosstest, or F7 in any test world): The Wrecks test world (320 tiles, never
## saved), the clock frozen at 10 PM, the player in open water with Game.give_boss_kit.
func _boss_test() -> void:
	Game.give_boss_kit()
	Game.world_minutes = 22.0 * 60.0
	Game.clock_frozen = true
	player.position.y -= 10.0 * TILE
	player.velocity = Vector2.ZERO
	_follow_camera()
	Game.popup.emit(player.global_position + Vector2(0, -24), "Boss test: night, time frozen. Hold the pearl (slot 8) for 5 s",
			Color(0.8, 0.72, 1.0))


## Furniture test (--furniture / furniture_test.bat / F10): the Beginner Reef test world (never
## saved) with a gallery built on the seabed: one labelled room per furniture set (its bricks or
## block for floor, ceiling and dividers, its wall behind) holding every piece - door, chair,
## table, a floor lantern, sofa, lamps on and off, a filled chest and an open one, a chandelier,
## lanterns on the ceiling, a chain and a rope - then a yard with every crafting station, fences,
## short fences, pole stacks and a chest of materials.
const FURN_SETS := [
	["frost", "Frost Rock", Mat.FROSTBRICK, Mat.FROSTROCK, "frost_rock", "frost_brick"],
	["glacial", "Glacial Ice", Mat.BLUEICE, Mat.BLUEICE, "blue_ice", ""],
	["mossy", "Mossy Rock", Mat.MOSSBRICK, Mat.MOSSROCK, "mossy_rock", "mossy_brick"],
	["coral", "Coral", Mat.CORALBRICK, Mat.CORAL, "coralstone", "coral_brick"],
	["grave", "Grave Rock", Mat.GRAVEBRICK, Mat.GRAVEROCK, "grave_rock", "grave_brick"],
	["sandstone", "Sandstone", Mat.SANDSTONE, Mat.SANDSTONE, "sandstone", ""],
	["wood", "Wooden", Mat.DECK, Mat.HULL, "wood", ""],
	["glass", "Glass", Mat.GLASS, Mat.GLASS, "glass_block", ""],
]
const ROOM := 19                    # divider column + 18 inside


func _furniture_test() -> void:
	var yard := 56 + 34                                      # stations + fences, then the farm showcase
	var x0 := W / 2 - (FURN_SETS.size() * ROOM + 1 + yard) / 2
	var x1 := x0 + FURN_SETS.size() * ROOM + yard
	var fy := 9999
	for x in range(x0, x1 + 1):
		fy = mini(fy, int(surface[x]) - 1)
	fy = maxi(fy, 24)
	for x in range(x0 - 1, x1 + 2):                      # clear the space, fill under the floor
		for y in range(fy - 12, fy + 1):
			var c := Vector2i(x, y)
			solid.erase(c)
			wall.erase(c)
			shape.erase(c)
			_free_deco(c)
			if rubble.has(c):
				rubble[c].queue_free()
				rubble.erase(c)
			ropes.erase(c)
		for y in range(fy + 1, fy + 5):                   # a few rows of ground under the floor
			var c := Vector2i(x, y)
			_free_deco(c)
			solid[c] = Mat.SAND
			shape.erase(c)
		solid[Vector2i(x, fy)] = Mat.SAND
		shape.erase(Vector2i(x, fy))
	for c in objects.keys():
		if c.x >= x0 - 1 and c.x <= x1 + 1 and c.y >= fy - 12 and c.y <= fy:
			remove_object(c)
	var label := func(text: String, at: Vector2):
		var l := Label.new()
		l.text = text
		l.add_theme_font_override("font", Game.font)
		l.add_theme_font_size_override("font_size", 8)
		l.position = at
		l.z_index = 20
		decor_back.add_child(l)
	for i in FURN_SETS.size():
		var fs: Array = FURN_SETS[i]
		var k: String = fs[0]
		var bx := x0 + i * ROOM
		var blk: int = fs[2]
		for y in range(fy - 9, fy + 1):                   # shell: floor, ceiling, dividers
			for x in range(bx, bx + ROOM + 1):
				var c := Vector2i(x, y)
				var edge := y == fy or y == fy - 9 or x == bx or x == bx + ROOM
				if edge:
					solid[c] = blk
				else:
					wall[c] = int(fs[3 if k in ["wood"] else 2]) + NAT
		for y in range(fy - 3, fy):                       # doorways in the dividers
			solid.erase(Vector2i(bx, y))
			solid.erase(Vector2i(bx + ROOM, y))
			wall[Vector2i(bx, y)] = blk + NAT
		var ix := bx + 1
		for y in [fy - 1, fy - 2]:                         # natural block and brick on show
			solid[Vector2i(ix + 16, y)] = int(fs[3])
			solid[Vector2i(ix + 17, y)] = blk
		label.call(str(fs[1]), Vector2((bx + 2) * TILE, (fy - 11) * TILE))
		_furn_rooms.append({"kind": k, "c": Vector2i(bx + 10, fy - 5)})
		ropes[Vector2i(ix + 11, fy - 8)] = "chain"
		ropes[Vector2i(ix + 11, fy - 7)] = "chain"
		ropes[Vector2i(ix + 11, fy - 6)] = "chain"
		ropes[Vector2i(ix + 13, fy - 8)] = "kelp_rope"
		ropes[Vector2i(ix + 13, fy - 7)] = "kelp_rope"
		var lantern := "glow_lantern" if k == "wood" else k + "_lantern"
		var put := [[k + "_door", Vector2i(bx, fy - 1)], [k + "_chair", Vector2i(ix + 1, fy - 1)],
				[k + "_table", Vector2i(ix + 2, fy - 1)], [lantern, Vector2i(ix + 5, fy - 1)],
				[k + "_sofa", Vector2i(ix + 6, fy - 1)], [k + "_lamp", Vector2i(ix + 9, fy - 1)],
				[k + "_chest", Vector2i(ix + 10, fy - 1)], [k + "_chest", Vector2i(ix + 12, fy - 1)],
				[k + "_lamp", Vector2i(ix + 14, fy - 1)], [k + "_chandelier", Vector2i(ix + 2, fy - 8)],
				[lantern, Vector2i(ix + 7, fy - 8)], [lantern, Vector2i(ix + 11, fy - 5)],
				[lantern, Vector2i(ix + 13, fy - 6)]]
		for pr in put:
			place_object(pr[1], pr[0], true)
		var full_chest: Dictionary = objects[Vector2i(ix + 10, fy - 1)]
		var stock := []
		for piece in ["chair", "table", "door", "chest", "sofa", "lamp", "chandelier"]:
			stock.append([k + "_" + piece, 5])
		stock.append([lantern, 10])
		stock.append([str(fs[4]), 99])
		if str(fs[5]) != "":
			stock.append([str(fs[5]), 99])
			stock.append([str(fs[5]) + "_wall", 99])
		stock.append(["kelp_cushion", 10])
		if k == "wood":
			stock += [["wood_fence", 30], ["short_fence", 30], ["wood_pole", 30], ["workshop", 1], ["kiln", 1]]
		for j in stock.size():
			full_chest.storage[j] = {"id": stock[j][0], "n": int(stock[j][1])}
		var open_chest: Dictionary = objects[Vector2i(ix + 12, fy - 1)]
		open_chest.sprite.texture = load("res://" + str(Game.items[open_chest.id].lid_frames[1]))
		open_chest["lid_f"] = 2
		_set_lamp(objects[Vector2i(ix + 14, fy - 1)], false)
	var yx := x0 + FURN_SETS.size() * ROOM + 2                 # the yard
	label.call("Stations, fences & poles", Vector2(yx * TILE, (fy - 11) * TILE))
	_furn_rooms.append({"kind": "yard", "c": Vector2i(yx + 14, fy - 5)})
	var cx := yx
	for st in ["coral_shelf", "loom", "anvil", "furnace", "workshop", "kiln", "crumpler", "algae_vat"]:
		place_object(Vector2i(cx, fy - 1), st, true)
		cx += int(Game.items[st].w) + 1
	place_object(Vector2i(cx, fy - 1), "wood_chest", true)
	var mats: Dictionary = objects[Vector2i(cx, fy - 1)]
	var stuff := [["frost_rock", 99], ["blue_ice", 99], ["mossy_rock", 99], ["coralstone", 99], ["grave_rock", 99],
			["sandstone", 99], ["wood", 99], ["glass_block", 99], ["pebbles", 50], ["iron_bar", 99], ["biog", 99],
			["chain", 99], ["kelp_rope", 99], ["reefrock", 50], ["sand", 50], ["golden_sand", 50], ["hardsand", 50],
			["wreck_sand", 50], ["charged_crystal", 20], ["supercrab_plate", 20], ["kelp_fiber", 99], ["algae", 99], ["kelp_seed", 20],
			["plant_mush", 50], ["green_cracker", 5]]
	for j in stuff.size():
		mats.storage[j] = {"id": stuff[j][0], "n": int(stuff[j][1])}
	var fx := cx + 3                                         # fences between pole stacks
	for y in [fy - 1, fy - 2, fy - 3]:
		place_object(Vector2i(fx, y), "wood_pole", true)
	for x in range(fx + 1, fx + 5):
		place_object(Vector2i(x, fy - 1), "wood_fence", true)
	for y in [fy - 1, fy - 2, fy - 3]:
		place_object(Vector2i(fx + 5, y), "wood_pole", true)
	for x in range(fx + 6, fx + 9):
		place_object(Vector2i(x, fy - 1), "short_fence", true)
	place_object(Vector2i(fx + 9, fy - 1), "wood_pole", true)
	for x in range(fx + 11, fx + 14):
		place_object(Vector2i(x, fy - 1), "wood_fence", true)
	for y in [fy - 1, fy - 2, fy - 3, fy - 4, fy - 5]:
		place_object(Vector2i(fx + 15, y), "wood_pole", true)
	_farm_showcase(fx + 19, fy, label)
	_paint()
	Game.add_item("iron_hammer", 1)
	Game.inventory_changed.emit()
	player.position = Vector2((x0 + 4) * TILE + 4, (fy - 1) * TILE)
	player.velocity = Vector2.ZERO
	_follow_camera()
	Game.popup.emit(player.global_position + Vector2(0, -24), "Furniture test: one room per set, stations in the yard",
			Color(1.0, 0.9, 0.6))


## Farming showcase (furniture test world): a plant mush bed with its algae crust - seedlings
## about to grow, planted kelp, bare mush about to sprout - seeds on sand beside it, then four
## Algae Vats: empty, part-filled, brewing (2 lights) and done (pulsing).
func _farm_showcase(fa: int, fy: int, label: Callable) -> void:
	label.call("Farming: plant mush, seeds, algae vats", Vector2(fa * TILE, (fy - 11) * TILE))
	_furn_rooms.append({"kind": "farm", "c": Vector2i(fa + 15, fy - 5)})
	for x in range(fa, fa + 14):                         # the mush bed (2 deep), crusted
		for y in [fy, fy + 1]:
			solid[Vector2i(x, y)] = Mat.PLANTMUSH
		farm.crust[Vector2i(x, fy)] = true
		farm.wait.erase(Vector2i(x, fy))
	farm.queue_redraw()
	var times := {0: 12.0, 2: 25.0, 4: 0.5, 6: 0.5, 8: 1.5}      # seedlings, and kelp grown in a second
	for dx in times:
		var f := Vector2i(fa + 1 + dx, fy)
		if farm.plant(f + Vector2i.UP):
			farm.plots[f].t = float(times[dx])
	for x in range(fa + 11, fa + 14):                    # bare mush: sprouts in 10-30 s
		farm.bare[Vector2i(x, fy)] = rng.randf_range(10.0, 30.0)
	for x in [fa + 15, fa + 17]:                         # seeds on plain sand (4x slower)
		farm.plant(Vector2i(x, fy - 1))
	var vx := fa + 19
	for st in [[0, 0.0], [12, 0.0], [30, 250.0], [30, 360.0]]:
		if place_object(Vector2i(vx, fy - 1), "algae_vat", true):
			var o: Dictionary = objects[Vector2i(vx, fy - 1)]
			o.vat_k = int(st[0])
			o.vat_t = float(st[1])
		vx += 3


## Switch to another biome's test world (F1 reef, F2 kelp, or the start menu).
func load_biome(b: String, seed_ := 1337) -> void:
	Game.clock_frozen = false
	biome = b
	full = false
	_build_world(seed_)


## The full world: Arctic | Rocky | Reef (centre, spawn) | Kelp | Wrecks.
func load_full(seed_ := 1337) -> void:
	Game.clock_frozen = false
	full = true
	_build_world(seed_)


var _seed0 := 0                     # the world's seed: shared noise (underground caves) across biomes


## Loading progress (0..1) for the curtain's bar; on a saved-world load it also waits a frame
## so the curtain redraws. Test worlds never wait, so their build stays synchronous.
func _step(frac: float, label: String) -> void:
	Saves.loading.set_progress(frac, label)
	if _loading:
		await get_tree().process_frame


## Worlds saved before the taller sea (save "h" 460, or no "h") keep the old layout exactly: the
## generators sample noise at world rows, so moving the seabed would change the terrain under their edits.
func _sea_layout() -> void:
	var sv: Dictionary = Saves.world_save if Saves.active() else {}
	var legacy: bool = _oldsea or (not sv.is_empty() and not sv.get("fresh", true) and int(sv.get("h", 460)) == 460)
	H = 460 if legacy else 460 + SEA_TALL
	S0 = 70 if legacy else 70 + SEA_TALL


## Rows of open water over the old sea in this world (0 in older saved worlds).
func sea_extra() -> int:
	return S0 - 70


func _build_world(seed_: int) -> void:
	_sea_layout()
	_built = false
	await _step(0.02, "Filling the ocean...")
	edited.clear()
	deco_gone.clear()
	rng.seed = seed_
	_seed0 = seed_
	_frost_rng = null
	chums.clear()
	var B: Dictionary = BIOMES[biome]
	var g := (ocean.texture as GradientTexture2D).gradient
	for i in 3:
		g.set_color(i, B.ocean[i])
	(rays.material as ShaderMaterial).set_shader_parameter("tint", Vector3(B.rays.r, B.rays.g, B.rays.b))
	kelps.clear()
	_regrow_reset()
	ceil_y.resize(0)
	_ice_walls.clear()
	_beams.clear()
	_patches.clear()
	wrecks.clear()
	_flicker.clear()
	_mists.clear()
	_tokens.clear()
	for v in vents + charges:
		if is_instance_valid(v):
			v.queue_free()
	vents.clear()
	charges.clear()
	for z in ["scalding", "vaporising", "burned"]:
		Game.zone(z, false)
	_ghostship = null
	_ghost_t = rng.randf_range(12.0, 25.0)
	_whale = null
	_whale_t = rng.randf_range(20.0, 40.0)
	Game.cold_exposure = float(B.get("cold", 0.0))
	if _plankton:
		_plankton.color = B.snow
	for n in [decor_back, decor_front, glow_layer, fish_root]:
		for c in n.get_children():
			c.queue_free()
	farm = preload("res://scripts/farm.gd").new()
	farm.world = self
	farm.mush = Mat.PLANTMUSH
	farm.soils = [Mat.SAND, Mat.GOLDSAND, Mat.HARDSAND, Mat.WRECKSAND, Mat.PLANTMUSH]
	decor_back.add_child(farm)
	tanks = preload("res://scripts/tanks.gd").new()       # fish tanks + nets (tanks.gd)
	decor_front.add_child(tanks)
	tanks.setup(self)
	if is_instance_valid(hunt):
		hunt.queue_free()
	nav = preload("res://scripts/nav.gd").new()           # creature pathing (nav.gd)
	nav.setup(self)
	hunt = preload("res://scripts/eco_hunt.gd").new()     # hunting (eco_hunt.gd)
	add_child(hunt)
	hunt.setup(self)
	if is_instance_valid(pelagic):
		pelagic.queue_free()
	pelagic = preload("res://scripts/pelagic.gd").new()   # blue water (pelagic.gd)
	decor_back.add_child(pelagic)
	pelagic.setup(self)
	if is_instance_valid(coral):
		coral.queue_free()
	coral = preload("res://scripts/coral.gd").new()      # the coral layer (Reef / Rocky / Arctic, see _coral_layer)
	add_child(coral)
	coral.setup(self)
	for n in creature_root.get_children():
		n.queue_free()
	for n in get_children():
		if n is StaticBody2D or n.get_script() == preload("res://scripts/pickup.gd"):
			n.queue_free()
	deco.clear()
	shape.clear()
	rubble.clear()
	grass.clear()
	objects.clear()
	door_shut.clear()
	protected.clear()
	no_build.clear()
	bare_mush.clear()
	mussels.clear()
	icicles.clear()
	for ic in _falling:
		if is_instance_valid(ic.node):
			ic.node.queue_free()
	_falling.clear()
	_pearls_reset()
	_clams_reset()
	boss_statue = null
	statue_broken = false
	_statue_cracks.clear()
	boss_ev = {}
	if is_instance_valid(swarm):
		swarm.queue_free()
	swarm = null
	if is_instance_valid(goliath):
		goliath.queue_free()
	goliath = null
	if is_instance_valid(voltwing):
		voltwing.queue_free()
	voltwing = null
	if is_instance_valid(big_boss):
		big_boss.queue_free()
	big_boss = null
	_nest_sealed.clear()
	for n in nests:
		if is_instance_valid(n):
			for b in n.babies:
				if is_instance_valid(b):
					b.queue_free()
			n.queue_free()
	nests.clear()
	_shake = 0.0
	Game.end_boss()
	ropes.clear()
	vault_storage.clear()
	vault_storage.resize(30)
	_rope_hp.clear()
	_rope_cd.clear()
	if _rope_layer == null:
		_rope_tex = load("res://assets/items/kelp_rope_seg.png")
		_chain_tex = load("res://assets/items/chain_seg.png")
		_rope_layer = Node2D.new()
		_rope_layer.draw.connect(_draw_ropes)
		add_child(_rope_layer)
		move_child(_rope_layer, decor_back.get_index() + 1)
	_alive.clear()
	_cells_all.clear()
	structures.clear()
	_weights.clear()
	if full:
		await _build_full(seed_)
		biome = "reef"
		_chunk = LAYOUT.find("reef")
		B = BIOMES[biome]
	else:
		W = CHUNK
		_lights = 0
		_cells.clear()
		_gen_biome(seed_)
		_log_structures(Vector2i.ZERO)
		_cells_all = [_cells]
		_chunk = 0
	if _start != "coral_lab":                    # (the coral lab is a fixed hand-built world)
		await _step(0.78, "Hollowing the Dark Caverns...")
		_dark_carve()
		_dark_habitats()
		_spawn_nests()
		await _step(0.80, "Burying iron...")
		_drop_buried()
		_drop_unsupported()
		_place_iron()
		_place_gold()
		_shape_terrain()
		_place_sponges()
		_lab_scrap()
		_unbury_objects()
		_seagrass()
		await _step(0.84, "Growing coral...")
		_rocky_scatter()
		_coral_pockets()
		_coral_layer()
	var save: Dictionary = Saves.world_save if Saves.active() else {}
	await _step(0.86, "Restoring your changes..." if save.has("cells") else "Planting sponges...")
	if not save.is_empty() and not save.get("fresh", true):
		_apply_save(save)
		_grass_load(save.get("grass_cut", []))
		coral.after_load(edited, save.get("coral_broken", []))
	farm.setup(save)
	await _step(0.90, "Painting the seabed...")
	_paint()
	await _step(0.94, "Waking the fish...")
	respawn()
	_ctx_end()
	_place_beacon(W / 2 - 6)
	if not save.is_empty() and save.get("fresh", true):
		_place_start_chest()
	_make_bits(_bits_path(biome))
	_each_chunk(_spawn_fish)
	_each_chunk(_more_schools)
	_make_plankton()
	respawn()
	_spawn_npc(save)
	tanks.respawn_residents()
	_setup_lab()
	if _start == "arena":
		_start_at_arena()
	elif _start == "dark":
		_start_in_dark()
	elif _start == "spears":
		_start_spears()
	elif _start == "nest":
		_start_at_nest()
	elif _start == "goliath":
		_start_at_nest()
		if not nests.is_empty():
			nests[0].hurt(1.0, nests[0].global_position, 0.0)      # the clutch breaks: the fight starts
	elif (_start == "voltwing" or _start == "voltwing_now") and not Saves.active():
		_voltwing_kit()                              # voltwing_test.bat: the expected gear, the whistle in slot 1
		if _start == "voltwing_now":
			_summon_voltwing()
	elif _start == "voltwing_full" and not Saves.active():   # voltwing_test.bat full: more weapons + potions, all acc slots
		_voltwing_kit()
		var bar := [["ray_whistle", 5], ["soul_resonance", 1], ["julium_mace", 1], ["crystal_saber", 1], ["julium_spear", 1],
				["crystal_pulser", 1], ["icecaster", 1], ["julium_throw_spear", 60], ["crabarang", 1], ["super_fish_juice", 20]]
		for i in Game.INV_SIZE:
			Game.inv[i] = {"id": bar[i][0], "n": bar[i][1]} if i < bar.size() and Game.items.has(bar[i][0]) else null
		Game.equip["acc6"] = {"id": "goliath_goggles", "n": 1}
		Game.equip["acc7"] = {"id": "crabulet", "n": 1}
		Game.equip["potion"] = {"id": "super_fish_juice", "n": 30}
		Game.select(0)
		Game.inventory_changed.emit()
		Game.stats_changed.emit()
	elif _start.begins_with("colossus") and not Saves.active():   # colossus_test.bat [now|spoils]
		_voltwing_kit()
		clams_on = true                              # "after the Goliath": Primal Kelp grows
		var bar := [["primal_kelp_fruit", 3], ["julium_spear", 1], ["crystal_saber", 1], ["icebreaker", 1], ["royal_lance", 1],
				["julium_mace", 1], ["super_fish_juice", 20]]
		if _start == "colossus_spoils":
			bar = [["shell_slam", 1], ["spiky_mace", 1], ["julium_mace", 1], ["ultra_dummy", 2], ["large_dummy", 2],
					["verdant_shell", 50], ["chain", 40], ["julium_bar", 10], ["resonant_crystal", 2]]
			for pair in [["verdant_helmet", "head"], ["verdant_plastron", "body"], ["verdant_tail", "legs"]]:
				Game.equip[pair[1]] = {"id": pair[0], "n": 1}
			Game.equip["acc1"] = {"id": "colossus_helm", "n": 1}
			Game.equip["pet"] = {"id": "sweet_leaves", "n": 1}
		for i in Game.INV_SIZE:
			Game.inv[i] = {"id": bar[i][0], "n": bar[i][1]} if i < bar.size() and Game.items.has(bar[i][0]) else null
		Game.select(0)
		Game.inventory_changed.emit()
		Game.stats_changed.emit()
		if _start == "colossus_now":
			summon_big("reef_colossus", player.global_position)
		elif _start == "colossus":
			grow_primal(true)
	elif _start.begins_with("seap") and not Saves.active():      # seap_test.bat [now|spoils]
		_voltwing_kit()
		clams_on = true
		var bar := [["oceans_bolt", 3], ["royal_lance", 1], ["icebreaker", 1], ["shell_slam", 1], ["julium_spear", 1],
				["crystal_saber", 1], ["super_fish_juice", 20]]
		if _start == "seap_spoils":
			bar = [["piston_fist", 1], ["seap_laser", 1], ["titanium_harpoon", 1], ["titanium_spear", 60],
					["excavator_drill", 1], ["titanium_pickaxe", 1], ["titanium_hammer", 1], ["pressure_jet", 1],
					["titanium_bar", 50], ["titanium_brick", 99]]
			for pair in [["titanium_helmet", "head"], ["titanium_chestplate", "body"], ["titanium_tail", "legs"]]:
				Game.equip[pair[1]] = {"id": pair[0], "n": 1}
			Game.equip["acc6"] = {"id": "sea_jetpack", "n": 1}
			Game.equip["acc7"] = {"id": "thermal_gear", "n": 1}
			Game.equip["hook"] = {"id": "pressure_jet", "n": 1}
			Game.tide = float(Game.tide_top())
		for i in Game.INV_SIZE:
			Game.inv[i] = {"id": bar[i][0], "n": bar[i][1]} if i < bar.size() and Game.items.has(bar[i][0]) else null
		Game.select(0)
		Game.inventory_changed.emit()
		Game.stats_changed.emit()
		if not lab.is_empty():
			var bc: Vector2i = lab.cell
			player.global_position = Vector2((bc.x + 6) * TILE, bc.y * TILE - 2)
			player.velocity = Vector2.ZERO
		if _start == "seap_now" and not lab.is_empty():
			_lab_lit(true)
			summon_big("seap", lab.lens)
	elif _start.begins_with("narwhal") and not Saves.active():   # narwhal_test.bat [now|spoils]
		_voltwing_kit()
		clams_on = true                              # "after the Goliath"
		var bar := [["julium_spear", 1], ["crystal_saber", 1], ["icecaster", 1], ["julium_mace", 1], ["super_fish_juice", 20]]
		if _start == "narwhal_spoils":
			bar = [["royal_lance", 1], ["icebreaker", 1], ["dash_potion", 10], ["julium_spear", 1], ["super_fish_juice", 20],
					["giant_tusk", 3], ["royal_sea_fur", 30], ["icecaster", 2], ["gold_bar", 9], ["green_juice", 20]]
			for pair in [["royal_helmet", "head"], ["royal_coat", "body"], ["royal_tail", "legs"]]:
				Game.equip[pair[1]] = {"id": pair[0], "n": 1}
		for i in Game.INV_SIZE:
			Game.inv[i] = {"id": bar[i][0], "n": bar[i][1]} if i < bar.size() and Game.items.has(bar[i][0]) else null
		Game.select(0)
		Game.inventory_changed.emit()
		Game.stats_changed.emit()
		if _start == "narwhal_now":
			summon_big("narwhal_king", player.global_position + Vector2(240, -40))
		else:
			var pack: Array = []
			for k in 3:
				var nd: Dictionary = Game.creatures["royal_narwhal_calf" if k == 2 else "narwhal"]
				var at := unstick(player.global_position + Vector2(90 + k * 30, -20 + k * 6), Vector2(6, 4))
				var cr := spawn_creature(nd, at)
				pack.append(cr)
				if "pack" in cr:   # creature.gd group fish have no pack
					cr.pack = pack
	elif _start == "voltwing_strong" and not Saves.active():   # voltwing_test.bat strong: the god weapons too
		_voltwing_kit()
		var bar := [["ray_whistle", 20], ["jaws_of_death", 1], ["tentacle_hell", 1], ["bloop_cannon", 1], ["soul_resonance", 1],
				["vital_pearl", 5], ["fish_juice", 10]]
		for i in Game.INV_SIZE:
			Game.inv[i] = {"id": bar[i][0], "n": bar[i][1]} if i < bar.size() else null
		Game.equip["acc6"] = {"id": "goliath_goggles", "n": 1}
		Game.equip["acc7"] = {"id": "crabulet", "n": 1}
		Game.select(0)
		Game.inventory_changed.emit()
		Game.stats_changed.emit()
	elif _start == "jaws_nest" and not Saves.active():   # jaws_test.bat nest: the Goliath nest kit + the Jaws of Death
		_start_at_nest()
		Game.inv[0] = {"id": "jaws_of_death", "n": 1}
		Game.inv[1] = {"id": "tentacle_hell", "n": 1}
		Game.inv[2] = {"id": "bloop_cannon", "n": 1}
		Game.select(0)
		Game.inventory_changed.emit()
	elif _start == "jaws" and not Saves.active():   # jaws_test.bat: the Jaws of Death + Crabarang
		Game.inv[0] = {"id": "jaws_of_death", "n": 1}
		Game.inv[1] = {"id": "crabarang", "n": 1}
		Game.inv[2] = {"id": "tentacle_hell", "n": 1}
		Game.inv[3] = {"id": "bloop_cannon", "n": 1}
		Game.tide_max = Game.TIDE_CAP                # a full tide bar: one Bloop Cannon shot
		Game.tide = float(Game.tide_max)
		Game.select(0)
		Game.inventory_changed.emit()
	elif _start == "minions":                    # minion_test.bat: the Goliath nest kit + every minion worn
		_start_at_nest()
		if not Saves.active():
			for pair in [["ghost_charmer", "acc5"], ["crabulet", "acc6"], ["grouper_egg", "acc7"], ["baby_narwhal", "acc4"]]:
				Game.remove_item(pair[0], 1)
				Game.equip[pair[1]] = {"id": pair[0], "n": 1}
			Game.equip["potion"] = {"id": "fish_juice", "n": 20}
			Game.stats_changed.emit()
			Game.inventory_changed.emit()
	elif _start == "gold":
		_gold_kit()
	elif _start == "autostack":
		_autostack_kit()
	elif _start == "volt_items":
		_volt_items_kit()
	elif _start == "clam":
		_start_at_clam()
	elif _start == "showcase":
		_showcase()
	elif _start == "julium":
		_julium_kit()
	elif _start == "paradise":
		preload("res://scripts/paradise.gd").new().build(self)
	elif _start == "midgame":
		_midgame_kit()
	elif _start == "weapons":
		_weapons_start()
	elif _start == "hermit":
		_hermit_start()
	elif _start == "aquarium":
		preload("res://scripts/aquarium.gd").new().build(self)
		_aquarium_kit()
	elif _start == "coral_lab":
		preload("res://scripts/coral_lab.gd").populate(self)
	elif _start == "gallery":
		pass                                     # built by _tank_start (gallery.gd)
	elif _start == "eco":                        # eco_test.bat: the ecosystem watch world (eco.gd)
		var eco := CanvasLayer.new()
		eco.name = "Eco"
		eco.set_script(load("res://scripts/eco.gd"))
		add_child(eco)
		eco.start(self)
	elif _start != "":
		_start_at_structure(_start)
	if not Saves.preset.is_empty() and not Saves.active():
		preload("res://scripts/presets.gd").apply(self, Saves.preset)
	_setup_parallax()
	explore.setup(self)
	if save.has("map"):
		explore.load_seen(save.map, int(save.get("map_size", 0)))
	_rebuild_door_cells()
	_regionize()
	_built = true
	built_frame = Engine.get_process_frames()
	_step(1.0, "Ready")
	_load_spawns()
	_director_start()
	_pod_t = 10.0
	Game.biome_loaded.emit.call_deferred(B.title)



## Generate + decorate the current `biome` at local coords 0..W (no painting).
func _gen_biome(seed_: int) -> void:
	if _start == "coral_lab":                    # coral_lab.gd lays a fixed test world instead
		preload("res://scripts/coral_lab.gd").terrain(self)
		return
	if biome == "kelp":
		_generate_kelp(seed_)
	elif biome == "rocky":
		_generate_rocky(seed_)
	elif biome == "arctic":
		_generate_arctic(seed_)
	elif biome == "wrecks":
		_generate_wrecks(seed_)
	else:
		_generate(seed_)
	if biome == "kelp":
		_decorate_kelp()
		_place_kelp_forest()
		_dress_pockets()
	elif biome == "rocky":
		_index_rocky()
		_decorate_rocky()
	elif biome == "arctic":
		_decorate_arctic()
	elif biome == "wrecks":
		_index_wrecks()
		_decorate_wrecks()
		_place_wreck_chests()
	else:
		_decorate()
		_arch_dress()
		_place_giant_kelp()
		if not _start in ["paradise", "aquarium", "gallery"]:   # Ocean Paradise / the Aquarium build their own there
			_make_hot_vent()
			_make_seap_lab()
		_place_vents()
	if biome != "wrecks":
		_place_surface_chests()
	_underground(seed_)
	_surface_extras()


## Each biome's own underground: its rock and walls reach UNDER tiles below the seabed,
## then the universal deep rock (cave rock) takes over. Caves run through both: big caverns,
## long winding tunnels and a few shafts that lead down from the upper caves.
const UNDERGROUND := {
	"reef": {"rock": Mat.REEF, "alt": Mat.CORAL, "wall": Mat.REEF},
	"kelp": {"rock": Mat.HARDSAND, "alt": Mat.GOLDSAND, "wall": Mat.HARDSAND},
	"rocky": {"rock": Mat.SEDIMENT, "alt": Mat.PEBBLES, "wall": Mat.SEDIMENT},
	"arctic": {"rock": Mat.FROSTROCK, "alt": Mat.BLUEICE, "wall": Mat.DEEPFROST},
	"wrecks": {"rock": Mat.GRAVEROCK, "alt": Mat.HARDSAND, "wall": Mat.GRAVEROCK},
}


func _underground(seed_: int) -> void:
	var U: Dictionary = UNDERGROUND.get(biome, UNDERGROUND.reef)
	var n_alt := _noise(seed_ + 41, 0.07)
	var n_edge := _noise(seed_ + 42, 0.03)
	var n_dith := _noise(seed_ + 43, 0.25)
	var n_big := _noise(_seed0 + 44, 0.024)           # caverns (world noise: caves run on across biome borders)
	n_big.fractal_octaves = 3
	var n_tun := _noise(_seed0 + 45, 0.018)           # long winding tunnels (thin bands of the noise)
	var n_tun2 := _noise(_seed0 + 46, 0.022)
	var cx := W / 2
	var li := LAYOUT.find(biome)                      # keep a solid rim only at the world's outer edges
	var gx := li * CHUNK if full else 0
	var xl := 2 if not full or li == 0 else -1
	var xr := W - 3 if not full or li == LAYOUT.size() - 1 else W
	_dark_fill(gx)                                    # the Dark Caverns layer: solid darkstone, kept out of the carving
	var floors: Array = []                            # decorated floors before carving (see _drop_floaters)
	for c in deco:
		if solid.has(c):
			floors.append(c)
	if biome == "rocky":
		_rocky_under()
	elif biome == "reef":
		_reef_under(cx)
	elif biome == "wrecks":
		_wrecks_under(cx)
	elif biome == "kelp":
		_kelp_under()
	# shafts: a few meandering ways down from the upper caves
	var shafts: Array = []
	for i in 3:
		var sx := rng.randi_range(20, W - 21)
		if absi(sx - cx) < 24:
			sx += 48 if sx >= cx else -48
		shafts.append(sx)
	var shk := ROCK_TUNNEL_K if biome == "rocky" and sea_extra() > 0 else 1.0
	var shr := 3 if shk > 1.0 else 2
	for sx in shafts:
		var p := Vector2(sx, surface[sx] + rng.randi_range(18, 30))
		var ang := PI / 2.0
		for st in rng.randi_range(160, 260):
			var r := (1.8 + 0.6 * sin(st * 0.15)) * shk
			for oy in range(-shr, shr + 1):
				for ox in range(-shr, shr + 1):
					var c := Vector2i(p) + Vector2i(ox, oy)
					if ox * ox + oy * oy <= r * r and not protected.has(c) and c.x > 1 and c.x < W - 2 and c.y < H - 3 \
							and not (int(solid.get(c, -1)) in WOOD):
						solid.erase(c)
			ang = clampf(ang + rng.randf_range(-0.35, 0.35), 0.5, 2.6)
			p += Vector2(cos(ang), sin(ang))
	for x in W:
		var s0: int = surface[x]
		var deep_y := S0 + 4 + UNDER + int(n_edge.get_noise_1d(x) * 10.0)     # one level across the biome
		for y in range(s0 + 1, H):
			var c := Vector2i(x, y)
			var depth := y - s0
			var deep := y + int(n_dith.get_noise_2d(x, y) * 4.0) >= deep_y
			if wall.has(c) and not protected.has(c) and wall[c] != Mat.HULL:
				if deep:
					wall[c] = Mat.CAVE
				elif wall[c] == Mat.CAVE or (biome == "arctic" and depth >= CAVE_TOP - 6 and wall[c] == Mat.FROSTROCK):
					wall[c] = U.wall
			if not solid.has(c) or protected.has(c):
				continue
			var m: int = solid[c]
			if deep and not m in WOOD:
				m = Mat.CAVE
			elif m == Mat.CAVE:
				m = U.alt if n_alt.get_noise_2d(x, y) > 0.45 else U.rock
			solid[c] = m
			if depth < CAVE_TOP or x < xl or x > xr or y > H - 4 or m in WOOD or (biome in ["rocky", "kelp"] and not deep):
				continue                                   # (rocky's own layer is its tunnel maze, kelp's its bubbles)
			if deco.has(c + Vector2i.UP) or rubble.has(c + Vector2i.UP):
				continue                                   # never undercut decor in the upper caves
			var k := clampf((depth - CAVE_TOP) / 12.0, 0.0, 1.0)     # caves fade in below the upper layer
			var big := n_big.get_noise_2d(x + gx, y * 1.3) > (0.4 - 0.2 * k if biome == "reef" else 0.5 - 0.16 * k)
			var tun := absf(n_tun.get_noise_2d(x + gx, y * 1.4)) < (0.15 if biome == "reef" else 0.1) * k and n_tun2.get_noise_2d(x + gx, y) > -0.35
			if big or tun:
				solid.erase(c)
	_drop_floaters(floors)
	_structures_pre()
	if biome == "rocky":
		_rocky_dress()
	elif biome == "reef":
		_reef_dress()
	elif biome == "wrecks":
		_wrecks_dress()
	elif biome == "kelp":
		_kelp_dress()
	elif biome == "arctic":
		_arctic_dress()
	_structures_post()
	_structures_new()


## Does a world-space rect, grown by one cell all round, overlap any solid block?
func _touches_rock(r: Rect2) -> bool:
	var x0 := floori(r.position.x / TILE) - 1
	var x1 := floori((r.end.x - 0.01) / TILE) + 1
	var y0 := floori(r.position.y / TILE) - 1
	var y1 := floori((r.end.y - 0.01) / TILE) + 1
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if solid.has(Vector2i(x, y)):
				return true
	return false


## Last word on floating decor, for the whole world after every carving pass (structures, the
## Dark Caverns, seam blending, ice shelves): a decor cell whose key isn't rock and none of whose
## sprites touches rock (their outline grown by one block) floats in open water and is removed.
## Cells with an object or a rope / chain keep theirs (decor hung from chains, furniture).
func _drop_unsupported() -> void:
	var gone := {}
	for c in deco.keys():
		if solid.has(c) or objects.has(c) or ropes.has(c):
			continue
		var sprites := 0
		var held := false                              # any sprite of this cell touching rock (on, under, beside)
		for n in deco[c]:
			if not (is_instance_valid(n) and n is Sprite2D and n.texture):
				continue
			sprites += 1
			if _touches_rock((n as Sprite2D).get_global_transform() * (n as Sprite2D).get_rect()):
				held = true
				break
		if held or sprites == 0:
			continue
		var hint := ""
		for n in deco[c]:
			if is_instance_valid(n) and n is Sprite2D and n.texture:
				hint = n.texture.resource_path.get_file() + " @" + str(n.global_position)
				break
		for n in deco[c]:
			if is_instance_valid(n):
				for rc in n.get_meta("rubble_cells", []):
					rubble.erase(rc)
				if n is Node2D and rubble.find_key(n) != null:
					rubble.erase(rubble.find_key(n))
				n.queue_free()
		deco.erase(c)
		var bio := biome_at(c.x * TILE)
		gone[bio] = int(gone.get(bio, 0)) + 1
		if OS.has_environment("DECOR_DEBUG") and gone[bio] <= 12:
			print("FLOAT ", bio, " ", c, " ", hint)
	kelps = kelps.filter(func(k): return is_instance_valid(k) and not k.is_queued_for_deletion())
	mussels = mussels.filter(func(st): return st.all(func(m): return is_instance_valid(m) and not m.is_queued_for_deletion()))
	if OS.is_debug_build() and not gone.is_empty():
		print("decor: floating pieces removed ", gone)


## Decor (plants, coral, rubble) standing on a floor that the underground carving (caverns,
## tunnels, shafts, cave mouths) has since dug away would float in open water: remove it.
## Standing decor that ended up inside the ground (a later pass - reef coral shelves, seam
## blending, sand fill - put a block where it stands) is removed. Hanging decor (icicles,
## ceiling growths) sits below its cell and is kept.
func _drop_buried() -> void:
	var gone := 0
	for c in deco.keys():
		if not solid.has(c + Vector2i.UP):
			continue
		var standing := true
		for n in deco[c]:
			if is_instance_valid(n) and n is Node2D and (n as Node2D).global_position.y >= c.y * TILE + 4:
				standing = false                       # hangs from the cell: not buried
		if not standing:
			continue
		for n in deco[c]:
			if is_instance_valid(n):
				for rc in n.get_meta("rubble_cells", []):
					rubble.erase(rc)
				n.queue_free()
		deco.erase(c)
		gone += 1
	kelps = kelps.filter(func(k): return is_instance_valid(k) and not k.is_queued_for_deletion())
	mussels = mussels.filter(func(st): return st.all(func(m): return is_instance_valid(m) and not m.is_queued_for_deletion()))
	if OS.is_debug_build() and gone > 0:
		print("decor: %d buried pieces removed" % gone)


func _drop_floaters(floors: Array) -> void:
	for c in floors:
		if solid.has(c) or not deco.has(c):
			continue
		for n in deco[c]:
			if is_instance_valid(n):
				for rc in n.get_meta("rubble_cells", []):
					rubble.erase(rc)
				n.queue_free()
		deco.erase(c)


# =================================================================== save files
## Everything that changed since the world was generated (Saves writes it to <id>.dat):
## edited cells (block + wall, -1 = none), broken decor, every placed object (with chest
## contents and door state), kelp ropes, the crab statue, the explored map and the clock.
func save_state() -> Dictionary:
	if not boss_ev.is_empty():
		end_boss()                                   # an unfinished fight is abandoned: the gate reopens
	end_goliath(true)
	end_voltwing()
	end_big_boss()
	var cells := PackedInt32Array()
	for c in edited:
		cells.append_array([c.x, c.y, int(solid.get(c, -1)), int(wall.get(c, -1))])
	var objs: Array = []
	var done := {}
	for c in objects:
		var o: Dictionary = objects[c]
		if done.has(o.origin):
			continue
		done[o.origin] = true
		var vault: bool = Game.items[o.id].get("vault", false)
		var store = o.get("storage", null)
		if int(o.get("crush_n", 0)) > 0 and store != null and store[0] == null:
			store = [{"id": "reefrock", "n": int(o.crush_n)}]   # mid-crush: saved as its reef rock
		objs.append({"id": o.id, "at": o.origin, "open": bool(o.get("open", false)), "held": bool(o.get("held", false)),
				"off": not bool(o.get("on", true)),
				"storage": null if vault else store, "vat": [int(o.get("vat_k", 0)), float(o.get("vat_t", 0.0))],
				"name": str(o.get("name", "")), "placed": bool(o.get("placed", false)), "mount": str(o.get("mount", ""))})
	var kelp_ropes: Array = []
	var chains: Array = []
	for c in ropes:
		(chains if str(ropes[c]) == "chain" else kelp_ropes).append(c)
	var shapes := PackedInt32Array()
	for c in edited:
		if shape.has(c):
			shapes.append_array([c.x, c.y, int(shape[c])])
	return {"v": 1, "nat": NAT, "cells": cells, "shapes": shapes, "gone": deco_gone.keys(), "regrow": _regrow_save(), "grass_cut": _grass_save(), "coral_broken": coral.save(), "objects": objs, "farm": farm.save(), "ropes": kelp_ropes, "chains": chains, "vault": vault_storage,
			"pearls": _pearl_save(), "clams": _clam_save(), "tanks": tanks.save(), "nests": nests.map(func(n): return n.save() if is_instance_valid(n) else 0.0),
			"statue_broken": statue_broken, "npc_name": npc.npc_name if is_instance_valid(npc) else "", "map": explore.seen.compress(FileAccess.COMPRESSION_ZSTD),
			"map_size": explore.seen.size(), "w": W, "h": H}


## Rebuild a saved world's changes on top of the freshly generated one (before painting).
func _apply_save(d: Dictionary) -> void:
	var cells: PackedInt32Array = d.get("cells", PackedInt32Array())
	var old_nat := int(d.get("nat", OLD_NAT))
	for i in range(0, cells.size() - 3, 4):
		var c := Vector2i(cells[i], cells[i + 1])
		var m := cells[i + 2]
		var wl := cells[i + 3]
		if m < 0:
			solid.erase(c)
			_free_deco(c)                            # whatever stood on it is gone too
		else:
			solid[c] = m
			_free_deco(c + Vector2i.DOWN)            # decor where a block now stands
			if rubble.has(c):
				_vent_clear(c)
		if wl < 0:
			wall.erase(c)
		else:
			if wl >= old_nat:
				wl += NAT - old_nat                  # crafted walls saved with an older NAT
			wall[c] = wl
		edited[c] = true
		shape.erase(c)                               # the save holds the shape of every edited cell
	var sh: PackedInt32Array = d.get("shapes", PackedInt32Array())
	for i in range(0, sh.size() - 2, 3):
		var c := Vector2i(sh[i], sh[i + 1])
		if solid.has(c):
			shape[c] = sh[i + 2]
	_pearl_load(d.get("pearls", {}))
	_clam_load(d.get("clams", {}))
	tanks.load_save(d.get("tanks", []))
	var nt: Array = d.get("nests", [])
	for i in mini(nt.size(), nests.size()):
		nests[i].load_state(float(nt[i]))
	var timers := {}
	var rt: Array = d.get("regrow", [])
	for i in range(0, rt.size() - 2, 3):
		timers[Vector2i(int(rt[i]), int(rt[i + 1]))] = float(rt[i + 2])
	for c in d.get("gone", []):
		if deco.has(c):
			_dormant(c, deco[c], timers.get(c, -1.0))   # broken decor waits to regrow
		_free_deco(c)                                # anything that can't regrow
		deco_gone[c] = true
	var gen := {}                                    # where the seed itself put objects (older saves don't say "placed")
	for c in objects:
		gen[objects[c].origin] = true
	var sc = _start_chest_spot()                     # the starter chest only exists in new worlds
	if sc != null:
		gen[sc] = true
	for c in objects.keys():                         # generated objects (wreck chests) are in the save
		var o: Dictionary = objects[c]
		for n in o.get("nodes", []):
			if is_instance_valid(n):
				n.queue_free()
	objects.clear()
	door_shut.clear()
	for od in d.get("objects", []):
		var at: Vector2i = od.at
		var id: String = str(od.id)
		if not Game.items.has(id) or not place_object(at, id, true):
			continue
		var o: Dictionary = objects[at]
		var mt := str(od.get("mount", ""))
		if mt != "" and o.has("mount") and _mount_ok(at, mt):   # keep the side it was mounted on
			o["mount"] = mt
			_mount_light(o)
		if bool(od.get("placed", not gen.has(at))):
			o["placed"] = true
		if o.has("storage") and od.get("storage") is Array:
			var st: Array = od.storage
			for i in mini(st.size(), o.storage.size()):
				var s_ = st[i]
				o.storage[i] = {"id": str(s_.id), "n": int(s_.n)} if Game._stack_ok(s_) else null   # (_stack_ok maps renamed ids)
		if str(od.get("name", "")) != "":
			o["name"] = str(od.name)
		if od.get("off", false) and o.has("on"):
			_set_lamp(o, false)
		if o.has("vat_k") and od.get("vat") is Array and od.vat.size() == 2:
			o.vat_k = int(od.vat[0])
			o.vat_t = float(od.vat[1])
		if od.get("open", false) and o.has("body"):
			_set_door(o, true)
			o["held"] = bool(od.get("held", false))
	if d.has("chains"):
		ropes.clear()                           # the save holds every rope, generated chains included
	for c in d.get("ropes", []):
		ropes[c] = "kelp_rope"
	for c in d.get("chains", []):
		ropes[c] = "chain"
	var vs: Array = d.get("vault", [])
	for i in mini(vs.size(), vault_storage.size()):
		var v_ = vs[i]
		vault_storage[i] = {"id": str(v_.id), "n": int(v_.n)} if Game._stack_ok(v_) else null
	if _rope_layer:
		_rope_layer.queue_redraw()
	if d.get("statue_broken", false):
		_break_statue()
		_shake = 0.0


## Remove the decor standing on floor cell c without drops or fragments (loading a save).
func _free_deco(c: Vector2i) -> void:
	if not deco.has(c):
		return
	for n in deco[c]:
		if is_instance_valid(n):
			for rc in n.get_meta("rubble_cells", []):
				rubble.erase(rc)
			n.queue_free()
	deco.erase(c)


# =================================================================== regrowth
## Broken decor (plants, coral, rubble, mussel heaps, structure decor) and giant kelp grow
## back. A broken piece's nodes are taken out of the world and kept (`_regrow`, keyed by the
## cell it was registered on); once its timer runs out and the spot is out of sight, with its
## floor still there and its space clear, it is put back as it was generated. Kelp is quick
## (REGROW_KELP), everything else slow (REGROW_SLOW), in seconds of play. Timers are saved
## (`regrow`); a regrown piece is no longer in `deco_gone`.
const REGROW_KELP := [120.0, 300.0]
const REGROW_SLOW := [600.0, 1200.0]
const REGROW_FAR := Vector2(46, 28)       # tiles from the player: further than any zoomed-out view
var _regrow := {}                         # cell -> {t, nodes: [[node, parent]], cells, giant?}
var _regrow_t := 0.0


func _regrow_time(kelp: bool) -> float:
	var r: Array = REGROW_KELP if kelp else REGROW_SLOW
	return randf_range(r[0], r[1])


func _is_kelp(n: Node) -> bool:
	var k := str(n.get_meta("dkind", ""))
	return k.contains("kelp") or k == "algae_clump"


## Take broken decor nodes out of the world until they regrow. `t` < 0 = a fresh timer.
func _dormant(p: Vector2i, nodes: Array, t := -1.0) -> void:
	var live: Array = nodes.filter(func(n): return is_instance_valid(n) and not n.is_queued_for_deletion() \
			and n.is_inside_tree() and not n.has_method("shatter"))
	if live.is_empty():
		return
	var cells: Array = []
	for dy in range(-1, 2):                          # every cell the piece was registered on
		for dx in range(-4, 5):
			var q := p + Vector2i(dx, dy)
			if not deco.has(q):
				continue
			var rest: Array = deco[q].filter(func(n): return not n in live)
			if rest.size() < deco[q].size():
				cells.append(q)
				if rest.is_empty():
					deco.erase(q)
				else:
					deco[q] = rest
	if cells.is_empty():
		cells.append(p)
	for st in mussels.duplicate():
		if st.any(func(n): return n in live):
			mussels.erase(st)
	var e: Dictionary = _regrow.get(p, {"t": 0.0, "nodes": [], "cells": []})
	var kelp := false
	for n in live:
		kelp = kelp or _is_kelp(n)
		for rc in n.get_meta("rubble_cells", []):
			rubble.erase(rc)
		e.nodes.append([n, n.get_parent()])
		n.get_parent().remove_child(n)
	for q in cells:
		if not q in e.cells:
			e.cells.append(q)
	var jul := live.any(func(n): return str(n.get_meta("dkind", "")) == "julium")
	e.t = t if t >= 0.0 else maxf(float(e.t), randf_range(JULIUM_REGROW[0], JULIUM_REGROW[1]) if jul else _regrow_time(kelp))
	_regrow[p] = e
	deco_gone[p] = true


func _exit_tree() -> void:
	_regrow_reset()                                  # dormant decor is out of the tree: free it


func _regrow_reset() -> void:
	for p in _regrow:
		for pair in _regrow[p].nodes:
			if is_instance_valid(pair[0]):
				pair[0].free()
	_regrow.clear()


func _regrow_save() -> Array:
	var out: Array = []
	for p in _regrow:
		if not _regrow[p].nodes.is_empty():
			out.append_array([p.x, p.y, snappedf(float(_regrow[p].t), 1.0)])
	return out


func _tick_regrow(delta: float) -> void:
	_regrow_t -= delta
	if _regrow_t > 0.0:
		return
	var step := 1.0 - _regrow_t
	_regrow_t = 1.0
	var pc := Vector2i((player.global_position / TILE).floor())
	for p in _regrow.keys():
		var e: Dictionary = _regrow[p]
		e.t = float(e.t) - step * (farm.MUSH_K if solid.get(p, -1) == Mat.PLANTMUSH else 1.0)   # 4x on plant mush
		if e.t > 0.0:
			continue
		if absi(p.x - pc.x) < REGROW_FAR.x and absi(p.y - pc.y) < REGROW_FAR.y:
			continue                                     # never in view: waits till you're away
		if not solid.has(p) or (solid[p] != Mat.DARKSTONE and e.nodes.any(func(pr): return is_instance_valid(pr[0]) \
				and str(pr[0].get_meta("dkind", "")) == "julium")):   # gone (julium: only on darkstone)
			_regrow.erase(p)
			for pair in e.nodes:
				if is_instance_valid(pair[0]):
					pair[0].free()
			continue
		if e.has("giant"):
			if not _regrow_clear_kelp(p):
				e.t = 60.0
				continue
			var g: Dictionary = e.giant
			var hs: Array = []
			for h in g.heights:
				hs.append(maxi(8, int(h) + rng.randi_range(-6, 6)))
			_add_kelp(p, str(g.colour), hs, bool(g.front))
			kelps[-1].modulate = g.modulate
			_regrow.erase(p)
			continue
		if not _regrow_fits(e):
			e.t = 60.0                                   # something is in the way: try again later
			continue
		_julium_grow(p, e)
		var nodes: Array = []
		var heap := false
		for pair in e.nodes:
			var n = pair[0]
			if not is_instance_valid(n) or not is_instance_valid(pair[1]):
				continue
			pair[1].add_child(n)
			nodes.append(n)
			for rc in n.get_meta("rubble_cells", []):
				rubble[rc] = n
			heap = heap or n.has_meta("home")
		for q in e.cells:
			_register(q, nodes)
			deco_gone.erase(q)
		deco_gone.erase(p)
		if heap:
			mussels.append(nodes)
		_regrow.erase(p)


## Nothing was built where the piece stood: no placed block or object in the space its
## sprites cover (generated decor may overlap the rock it was made against), and rubble
## only comes back to free rubble cells.
func _regrow_fits(e: Dictionary) -> bool:
	for pair in e.nodes:
		var n = pair[0]
		if is_instance_valid(n):
			for rc in n.get_meta("rubble_cells", []):
				if rubble.has(rc) or solid.has(rc):
					return false
		if not is_instance_valid(n) or not n is Sprite2D or n.texture == null:
			continue
		var r := Rect2(n.position, n.texture.get_size()).grow(-2.0)
		var a := Vector2i((r.position / TILE).floor())
		var b := Vector2i((r.end / TILE).floor())
		for y in range(a.y, b.y + 1):
			for x in range(a.x, b.x + 1):
				var q := Vector2i(x, y)
				if e.cells.has(q):
					continue
				if (solid.has(q) and edited.has(q)) or objects.has(q):
					return false                         # something was built there since
	return true


func _regrow_clear_kelp(p: Vector2i) -> bool:
	for dy in range(1, 6):
		var q := p + Vector2i(0, -dy)
		if solid.has(q) or objects.has(q):
			return false
	return true


const START_CHEST := [["mini_trident", 1], ["pocket_watch", 1], ["fish_juice", 5], ["coral", 19], ["kelp_fiber", 10],
	["glow_patch", 5]]


## A new world's starting chest, on the seabed just east of the Tide Beacon.
func _place_start_chest() -> void:
	var sp = _start_chest_spot()
	if sp == null:
		return
	var p: Vector2i = sp
	var x := p.x
	var y := p.y + 1
	for c in [Vector2i(x, y), Vector2i(x + 1, y)]:
		_free_deco(c)                            # clear the coral / rubble it sits on
	for c in [p, p + Vector2i(1, 0)]:
		if rubble.has(c):
			_vent_clear(c)
	if place_object(p, "coral_chest", true):
		var st: Array = objects[p].storage
		for i in START_CHEST.size():
			st[i] = {"id": START_CHEST[i][0], "n": START_CHEST[i][1]}


## Where the starter chest goes (or went) on the untouched seed.
func _start_chest_spot():
	var cx := W / 2
	for dx in range(4, 40):
		for sgn in [1, -1]:
			var x: int = cx + dx * sgn
			if absi(x - (cx - 6)) < 3:
				continue                                 # not on top of the beacon
			var y: int = surface[x]
			if surface[x + 1] != y or protected.has(Vector2i(x, y)):
				continue
			var p := Vector2i(x, y - 1)
			var free := true
			for c in [p, p + Vector2i(1, 0), p + Vector2i(0, -1), p + Vector2i(1, -1)]:
				if solid.has(c) or objects.has(c):
					free = false
			if not free or not solid.has(Vector2i(x, y)) or not solid.has(Vector2i(x + 1, y)):
				continue
			return p
	return null


# =================================================================== reef underground
## Reef underground: wide caverns joined by broad, open galleries (more open and better
## connected than the other undergrounds), with three big cave mouths that open from the
## seabed, away from home, down into them.
func _reef_under(cx: int) -> void:
	var top_y := S0 + 4 + CAVE_TOP
	var bot := S0 + 4 + UNDER - 12
	var halls: Array = []
	for i in 16:
		var hc := Vector2(rng.randf_range(14, W - 15), rng.randf_range(top_y + 8, bot - 8))
		halls.append(hc)
		_cavern(hc, rng.randf_range(12.0, 26.0), rng.randf_range(6.0, 12.0))
	halls.sort_custom(func(a, b): return a.x < b.x)
	for i in halls.size() - 1:                                  # a gallery from each cavern to the next
		var a: Vector2 = halls[i]
		var b: Vector2 = halls[i + 1]
		_tunnel(a, (b - a).angle(), 700, rng.randf_range(2.4, 3.4), b)
	for i in 10:                                                # cross links, some steep
		var a: Vector2 = halls[rng.randi() % halls.size()]
		var b: Vector2 = halls[rng.randi() % halls.size()]
		if a != b and a.distance_to(b) < 150.0:
			_tunnel(a, (b - a).angle(), 500, rng.randf_range(2.0, 3.0), b)
	var mouths: Array = []                                      # three wide cave mouths
	var tries := 0
	while mouths.size() < 3 and tries < 200:
		tries += 1
		var x := rng.randi_range(14, W - 15)
		if absi(x - cx) < 60 or absi(x - _lab_x) < 34 or mouths.any(func(m): return absi(m - x) < 40) \
				or objects.keys().any(func(o): return absi(o.x - x) < 16 and o.y < surface[x] + 12):
			continue
		if (mouths.size() == 0 and x > cx) or (mouths.size() == 1 and x < cx):
			continue                                            # one on each side first
		mouths.append(x)
		var p := Vector2(x, surface[x] - 1)
		var best: Vector2 = halls[0]
		for h in halls:
			if absf(h.x - x) + absf(h.y - top_y) * 0.5 < absf(best.x - x) + absf(best.y - top_y) * 0.5:
				best = h
		_cavern(Vector2(x, surface[x] + 3), rng.randf_range(6.0, 8.0), 4.0, surface[x] - 2)   # flared mouth
		_tunnel(p, PI / 2.0, 800, rng.randf_range(3.2, 4.0), best, surface[x] - 3)
	for x in mouths:                                            # nothing left floating over the mouths
		for dx in range(-14, 15):
			var xx: int = clampi(x + dx, 0, W - 1)
			for y in range(surface[xx] - 6, surface[xx] + 14):
				var c := Vector2i(xx, y)
				if (deco.has(c) and not solid.has(c)) or (rubble.has(c) and not solid.has(c + Vector2i.DOWN) and not rubble.has(c + Vector2i.DOWN)):
					_vent_clear(c)


## An open, ragged-edged cavern (ellipse rx x ry tiles round c).
func _cavern(c: Vector2, rx: float, ry: float, top := S0 + 4 + 20) -> void:
	var ph := rng.randf() * TAU
	for y in range(int(c.y - ry - 2), int(c.y + ry + 3)):
		for x in range(int(c.x - rx - 2), int(c.x + rx + 3)):
			var dx := (x - c.x) / rx
			var dy := (y - c.y) / ry
			var a := atan2(dy, dx)
			if dx * dx + dy * dy > pow(1.0 + 0.18 * sin(a * 3.0 + ph) + 0.1 * sin(a * 7.0 - ph), 2):
				continue
			var q := Vector2i(x, y)
			if q.x < 1 or q.x > W - 2 or q.y < top or q.y > H - 4 or protected.has(q):
				continue
			solid.erase(q)


## Habitat lists for the reef underground spawner ("under": cells with a floor, "under_open":
## open water, "burrow": a hole in a cave wall facing open water, "coral_spot": beside coral)
## and its life: coral, big brain coral, glowing polyps, cave coral, rubble.
## Habitat scan of a biome's underground: "under" (open cells with a floor), "under_open"
## (open water with room around it), "burrow" (a hole in a flat wall face), "ceil" (open
## cells hanging under a ceiling).
func _scan_under() -> Dictionary:
	var under: Array = []
	var open: Array = []
	var burrow: Array = []
	var ceil_: Array = []
	for x in range(3, W - 3):
		for y in range(surface[x] + CAVE_TOP - 6, H - 4):
			var c := Vector2i(x, y)
			if solid.has(c) or protected.has(c):
				continue
			if solid.has(c + Vector2i.DOWN):
				under.append(c)
			elif x % 2 == 0 and y % 2 == 0:
				var free := true
				for oy in range(-2, 3):
					for ox in range(-3, 4):
						if solid.has(c + Vector2i(ox, oy)):
							free = false
							break
					if not free:
						break
				if free:
					open.append(c)
			if solid.has(c + Vector2i.UP) and not solid.has(c + Vector2i.DOWN):
				ceil_.append(c)
			for o in [1, -1]:
				var wc := c + Vector2i(-o, 0)
				if solid.has(wc) and solid.has(wc + Vector2i.UP) and solid.has(wc + Vector2i.DOWN) \
						and not solid.has(c + Vector2i(o, 0)) and not solid.has(c + Vector2i(o * 2, 0)) \
						and not solid.has(c + Vector2i(o * 3, 0)) and not solid.has(c + Vector2i.UP) \
						and not solid.has(c + Vector2i.DOWN) and not protected.has(wc):
					burrow.append(c)
	return {"under": under, "under_open": open, "burrow": burrow, "ceil": ceil_}


func _reef_dress() -> void:
	var under: Array = []
	var open: Array = []
	var burrow: Array = []
	var spots: Array = []
	var used := {}
	for x in range(3, W - 3):
		for y in range(surface[x] + CAVE_TOP - 6, H - 4):
			var c := Vector2i(x, y)
			if solid.has(c) or protected.has(c):
				continue
			if solid.has(c + Vector2i.DOWN):
				under.append(c)
			elif x % 2 == 0 and y % 2 == 0:
				var free := true
				for oy in range(-2, 3):
					for ox in range(-3, 4):
						if solid.has(c + Vector2i(ox, oy)):
							free = false
							break
					if not free:
						break
				if free:
					open.append(c)
			for o in [1, -1]:                                   # a hole in a flat wall face
				var wc := c + Vector2i(-o, 0)
				if solid.has(wc) and solid.has(wc + Vector2i.UP) and solid.has(wc + Vector2i.DOWN) \
						and not solid.has(c + Vector2i(o, 0)) and not solid.has(c + Vector2i(o * 2, 0)) \
						and not solid.has(c + Vector2i(o * 3, 0)) and not solid.has(c + Vector2i.UP) \
						and not solid.has(c + Vector2i.DOWN) and not protected.has(wc):
					burrow.append(c)
	_cells["under"] = under
	_cells["under_open"] = open
	_cells["burrow"] = burrow
	_lights = mini(_lights, MAX_LIGHTS - 70)                    # the caverns get their own glow budget
	for c in under:
		var f: Vector2i = c + Vector2i.DOWN
		if used.has(f) or deco.has(f) or not _floor(f):
			continue
		var r := rng.randf()
		var kind := ""
		if r < 0.06:
			kind = "brain"
		elif r < 0.1:
			kind = "coral_big"
		elif r < 0.36:
			kind = "coral"
		elif r < 0.43:
			kind = "whip"
		elif r < 0.55:
			kind = "glow"
		elif r < 0.64:
			kind = "cave"
		elif r < 0.7:
			kind = "leafy"
		elif r < 0.75:
			kind = "algae_clump"
		elif r < 0.79:
			kind = "sand"
		elif r < 0.85:
			_place_rubble(f, used)
			continue
		else:
			continue
		var list: Array = decor_defs.get(kind, [])
		if list.is_empty():
			continue
		var d: Dictionary = list[rng.randi() % list.size()]
		var span := int(ceil(d.w / float(TILE)))
		var wide: bool = kind in ["brain", "coral_big"]
		if wide:
			for i in span:
				if not _floor(f + Vector2i(i, 0)) or used.has(f + Vector2i(i, 0)):
					wide = false
					d = decor_defs["coral"][rng.randi() % decor_defs["coral"].size()]
					span = int(ceil(d.w / float(TILE)))
					break
		var nodes := _place(d, f + Vector2i(span / 2, 0) if wide else f, true)
		for i in span:
			used[f + Vector2i(i, 0)] = true
			_register(f + Vector2i(i, 0), nodes)
		if kind in ["brain", "coral_big", "coral", "whip"]:
			spots.append(c)
	_cells["coral_spot"] = spots


# =================================================================== kelp underground
## Kelp Forest underground: the rock is sand (golden and hardened), riddled like a sponge with
## enclosed bubble caverns - a few great halls ~30 wide and 20 tall, many medium and small
## bubbles - each joined to its neighbours by short passages. Green plant-mush deposits sit in
## the sand between them.
func _kelp_under() -> void:
	var top_y := S0 + 4 + CAVE_TOP
	var bot := S0 + 4 + UNDER - 10
	var bubbles: Array = []                                  # [centre, rx, ry]
	var tries := 0
	var plan := [[7, 13.0, 16.0, 8.5, 10.5], [26, 6.0, 9.5, 4.5, 7.0], [70, 2.6, 4.8, 2.2, 3.8]]
	for tier in plan:
		var made := 0
		tries = 0
		while made < int(tier[0]) and tries < int(tier[0]) * 40:
			tries += 1
			var rx := rng.randf_range(tier[1], tier[2])
			var ry := rng.randf_range(tier[3], tier[4])
			var c := Vector2(rng.randf_range(rx + 4, W - rx - 5), rng.randf_range(top_y + ry + 2, bot - ry - 2))
			var ok := true
			for b in bubbles:                                # keep a sand wall between bubbles
				var d := Vector2((c.x - b[0].x) / (rx + b[1] + 2.5), (c.y - b[0].y) / (ry + b[2] + 2.0))
				if d.length() < 1.0:
					ok = false
					break
			if not ok:
				continue
			bubbles.append([c, rx, ry])
			made += 1
	for b in bubbles:
		_cavern(b[0], b[1], b[2], top_y)
	for i in bubbles.size():                                 # join each bubble to its nearest neighbours
		var a: Vector2 = bubbles[i][0]
		var near: Array = []
		for j in bubbles.size():
			if j != i:
				near.append([a.distance_to(bubbles[j][0]), j])
		near.sort_custom(func(u, v): return u[0] < v[0])
		for k in mini(near.size(), 2 if rng.randf() < 0.7 else 1):
			var b: Vector2 = bubbles[near[k][1]][0]
			if near[k][0] > 48.0:
				continue
			var r := 1.4 if bubbles[i][1] < 5.0 else 1.9
			_tunnel(a, (b - a).angle(), int(near[k][0]) + 30, r, b, top_y)
	for i in 70:                                             # plant-mush deposits in the sand
		var c := Vector2i(rng.randi_range(4, W - 5), rng.randi_range(top_y, bot))
		var rr := rng.randf_range(1.6, 3.4)
		for oy in range(-4, 5):
			for ox in range(-4, 5):
				var q := c + Vector2i(ox, oy)
				if ox * ox + oy * oy <= rr * rr * rng.randf_range(0.7, 1.2) and solid.has(q) \
						and int(solid[q]) in [Mat.GOLDSAND, Mat.HARDSAND, Mat.CAVE] and not protected.has(q):
					solid[q] = Mat.PLANTMUSH


## Kelp underground dressing: every bubble floor packed with vegetation - tall kelp stalks
## (some glowing), short kelp, leafy plants, algae clumps and sea grass - plus the habitat
## lists ("veg": open cells among the plants) for greenling, moss monsters and the rest.
func _kelp_dress() -> void:
	var sc := _scan_under()
	for k in sc:
		_cells[k] = sc[k]
	_lights = mini(_lights, MAX_LIGHTS - 70)
	var veg: Array = []
	var used := {}
	for c in sc.under:
		var f: Vector2i = c + Vector2i.DOWN
		if used.has(f) or deco.has(f) or not _floor(f):
			continue
		var room := 0                                        # open water overhead, in tiles
		while room < 12 and not solid.has(c + Vector2i(0, -room)):
			room += 1
		var r := rng.randf()
		var kind := ""
		if r < 0.3:
			kind = "kelp_tall"
		elif r < 0.39:
			kind = "kelp_glow"
		elif r < 0.52:
			kind = "kelp"
		elif r < 0.67:
			kind = "leafy"
		elif r < 0.72:
			kind = "leafy_glow"
		elif r < 0.81:
			kind = "algae_clump"
		elif r < 0.9:
			kind = "sand"
		else:
			continue
		var list: Array = decor_defs.get(kind, [])
		var fits: Array = []
		for d in list:                                       # nothing pokes through the bubble's roof
			if float(d.h) <= room * TILE - 3:
				fits.append(d)
		if fits.is_empty():
			fits = decor_defs.get("leafy", []) if room >= 3 else decor_defs.get("algae_clump", [])
			if fits.is_empty():
				continue
		var d: Dictionary = fits[rng.randi() % fits.size()]
		var nodes := _place(d, f, true)
		used[f] = true
		_register(f, nodes)
		veg.append(c)
	_cells["veg"] = veg


# =================================================================== arctic underground
## Arctic underground: the same frost rock and glacial ice as above, with darker deep-frost
## walls; icicles hang from the cave roofs (and fall on you, then grow back), frozen litter
## on the floors.
func _arctic_dress() -> void:
	var sc := _scan_under()
	for k in sc:
		_cells[k] = sc[k]
	var used := {}
	for c in sc.ceil:
		if rng.randf() < 0.24 and solid.has(c + Vector2i.UP) and not used.has(c + Vector2i.UP):
			var list: Array = decor_defs.get("icicle", [])
			if list.is_empty():
				break
			var nodes := _place_hanging(list[rng.randi() % list.size()], c + Vector2i.UP)
			used[c + Vector2i.UP] = true
			_register(c + Vector2i.UP, nodes)
			icicles.append({"nodes": nodes, "t": 0.0})
	for c in sc.under:
		var f: Vector2i = c + Vector2i.DOWN
		if used.has(f) or deco.has(f) or not _floor(f):
			continue
		var r := rng.randf()
		var kind := ""
		if r < 0.1:
			kind = "ice_spike"
		elif r < 0.16:
			kind = "arctic_floor"
		elif r < 0.34:
			kind = "ice_debris"
		elif r < 0.44:
			_place_rubble(f, used)
			continue
		else:
			continue
		var list: Array = decor_defs.get(kind, [])
		if list.is_empty():
			continue
		var d: Dictionary = list[rng.randi() % list.size()]
		_register(f, _place(d, f, true))
		used[f] = true


## Falling icicles: an icicle over the player's head (open water between) breaks off and
## drops; it hurts on a hit, shatters on the floor, and grows back after a while.
func _tick_icicles(delta: float) -> void:
	_icicle_t -= delta
	var pp := player.global_position
	for ic in _falling.duplicate():                          # the ones on their way down
		var s: Sprite2D = ic.node
		ic.v = minf(float(ic.v) + 520.0 * delta, 300.0)
		s.position.y += float(ic.v) * delta
		var tip := s.position + Vector2(s.texture.get_width() * 0.5, s.texture.get_height())
		if tip.distance_to(pp) < 9.0:
			hurt_player(ICICLE_DAMAGE, tip - Vector2(0, 8), null, false)
			ic.dead = true
		elif solid.has(Vector2i((tip / TILE).floor())) or tip.y > H * TILE:
			ic.dead = true
		if ic.dead:
			dust.puff(tip, Vector2(0, -6), Color(0.85, 0.95, 1.0), 6)
			s.queue_free()
			_falling.erase(ic)
	if _icicle_t > 0.0:
		return
	_icicle_t = 0.15
	for ic in icicles:
		var nodes: Array = ic.nodes
		if nodes.is_empty() or not is_instance_valid(nodes[0]):
			continue
		var s: Sprite2D = nodes[0]
		if ic.t > 0.0:                                       # growing back
			ic.t -= 0.15
			if ic.t <= 0.0:
				for n in nodes:
					if is_instance_valid(n):
						n.visible = true
						n.modulate.a = 1.0
			continue
		var x := s.position.x + s.texture.get_width() * 0.5
		var y := s.position.y + s.texture.get_height()
		# only when you swim right up to it: within about a block of its tip (any side)
		var top := pp.y - 12.0                                   # the top of your head
		if absf(pp.x - x) > 12.0 or top - y > 10.0 or pp.y + 12.0 < y - s.texture.get_height():
			continue
		var f := Sprite2D.new()                              # it breaks off
		f.texture = s.texture
		f.centered = false
		f.position = s.position
		decor_front.add_child(f)
		_falling.append({"node": f, "v": 20.0, "dead": false})
		for n in nodes:
			if is_instance_valid(n):
				n.visible = false
		ic.t = ICICLE_REGROW


# =================================================================== wrecks underground
## The Wrecks underground: a mash of old ship timber buried all through the grave-rock
## (beams, plank layers, curved hull strakes), and great caverns that hold whole sunken ships,
## broken ship pieces and their cargo, joined by tunnels.
func _wrecks_under(cx: int) -> void:
	var n0 := wrecks.size()
	var top_y := S0 + 4 + CAVE_TOP
	var bot := S0 + 4 + UNDER - 14
	var seabed := PackedInt32Array()                            # cavern floors, for the ship stamper
	seabed.resize(W)
	seabed.fill(H)
	var halls: Array = []
	var tries := 0
	while halls.size() < 7 and tries < 200:
		tries += 1
		var h := Vector2(rng.randf_range(42, W - 43), rng.randf_range(top_y + 28, bot - 8))
		if halls.any(func(o): return absf(o.x - h.x) < 76 and absf(o.y - h.y) < 40):
			continue
		halls.append(h)
	for h in halls:
		var rx := rng.randf_range(30.0, 38.0)
		var ry := rng.randf_range(16.0, 20.0)
		var fl := int(h.y + ry * 0.45)                          # flat floor
		_cavern(h, rx, ry)
		for x in range(int(h.x - rx - 3), int(h.x + rx + 4)):
			if x < 2 or x > W - 3:
				continue
			for y in range(fl, int(h.y + ry + 4)):
				var c := Vector2i(x, y)
				if not solid.has(c) and not protected.has(c) and y < H - 4:
					solid[c] = Mat.WRECKSAND if y < fl + 2 else Mat.GRAVEROCK
			seabed[x] = fl
		var L := int(rx * 1.15)
		var x0 := int(h.x - rx * 0.62)
		if rng.randf() < 0.65:                                  # a whole ship
			var kinds := ["galleon", "broken", "listing", "ribs"]
			var kind: String = kinds[rng.randi() % kinds.size()]
			_wreck(kind, x0, clampi(L - (12 if kind == "broken" else 0), 30, 44), seabed)
		else:                                                   # broken pieces and cargo
			var x := int(h.x - rx * 0.8)
			while x < int(h.x + rx * 0.8) - 8:
				var w := rng.randi_range(6, 11)
				var r := rng.randf()
				if r < 0.3:
					_platform(x, w, seabed)
				elif r < 0.6:
					_hull_piece(x, w, seabed)
				elif r < 0.8:
					_fallen_mast(x, mini(w + 6, int(h.x + rx * 0.8) - x), seabed)
				else:
					_stuck_beams(x, seabed)
				x += w + rng.randi_range(3, 8)
	halls.sort_custom(func(a, b): return a.x < b.x)
	for i in halls.size() - 1:                                  # tunnels between the caverns
		var a: Vector2 = halls[i]
		var b: Vector2 = halls[i + 1]
		_tunnel(a, (b - a).angle(), 600, rng.randf_range(1.8, 2.6), b)
	if not halls.is_empty():                                    # and one big way down from the seabed
		var hx := -1
		for t in 300:                                           # open seabed, no wreck timber over it
			var x := rng.randi_range(14, W - 15)
			if absi(x - cx) < 50:
				continue
			var clear := true
			for dx in range(-5, 6):
				if _wood_top[x + dx] < H:
					clear = false
					break
			if clear:
				hx = x
				break
		if hx < 0:
			hx = clampi(cx + 90, 14, W - 15)
		var best: Vector2 = halls[0]
		for h in halls:
			if absf(h.x - hx) < absf(best.x - hx):
				best = h
		_tunnel(Vector2(hx, surface[hx] - 1), PI / 2.0, 800, 2.8, best, surface[hx] - 3)
		for dx in range(-8, 9):
			var xx: int = clampi(hx + dx, 0, W - 1)
			for y in range(surface[xx] - 6, surface[xx] + 10):
				var c := Vector2i(xx, y)
				if (deco.has(c) and not solid.has(c)) or (rubble.has(c) and not solid.has(c + Vector2i.DOWN) and not rubble.has(c + Vector2i.DOWN)):
					_vent_clear(c)
	for i in 320:                                               # buried timber (after the carving: it never plugs a tunnel)
		var p := Vector2(rng.randf_range(3, W - 4), rng.randf_range(top_y - 24, bot))
		var r := rng.randf()
		var cells: Array = []
		if r < 0.45:                                            # a beam, any angle
			var a := rng.randf() * PI
			var L := rng.randf_range(6.0, 20.0)
			var thick := rng.randf() < 0.3
			for k in int(L * 2):
				var q := p + Vector2(cos(a), sin(a)) * k * 0.5
				cells.append([Vector2i(q.floor()), Mat.BEAM])
				if thick:
					cells.append([Vector2i(q.floor()) + Vector2i.DOWN, Mat.BEAM])
		elif r < 0.8:                                           # a layer of planking, maybe two
			var L := rng.randi_range(5, 15)
			var sl := rng.randf_range(-0.25, 0.25)
			for k in L:
				var q := Vector2i(int(p.x) + k, int(p.y + k * sl))
				cells.append([q, Mat.DECK])
				if rng.randf() < 0.5:
					cells.append([q + Vector2i(0, 2), Mat.HULL])
		else:                                                   # a curve of hull strakes
			var rad := rng.randf_range(4.0, 8.0)
			var a0 := rng.randf() * TAU
			for k in int(rad * 4):
				var a := a0 + k / (rad * 4.0) * PI
				cells.append([Vector2i((p + Vector2(cos(a), sin(a)) * rad).floor()), Mat.HULL])
		for e in cells:
			var c: Vector2i = e[0]
			if solid.has(c) and not protected.has(c) and c.x > 1 and c.x < W - 2 and c.y < H - 4:
				solid[c] = e[1]
	wrecks.resize(n0)                                           # underground ships aren't surface wrecks


## Habitat lists for the wrecks underground spawner and its dressing: bone heaps, bones,
## barrels, debris, lanterns and hanging rope in the buried ships, grave-floor litter, and
## mussel heaps grown over with small glowing anemones.
func _wrecks_dress() -> void:
	var under: Array = []
	var open: Array = []
	var used := {}
	for x in range(3, W - 3):
		for y in range(surface[x] + CAVE_TOP - 6, H - 4):
			var c := Vector2i(x, y)
			if solid.has(c) or protected.has(c):
				continue
			if solid.has(c + Vector2i.DOWN):
				under.append(c)
			elif x % 2 == 0 and y % 2 == 0 and box_free(Vector2(c) * TILE + Vector2(4, 4), Vector2(20, 12)):
				open.append(c)
			var m: int = solid.get(c + Vector2i.UP, -1)
			if m in WOOD and not solid.has(c + Vector2i.DOWN) and not solid.has(c + Vector2i(0, 2)) \
					and rng.randf() < 0.07 and not deco.has(c + Vector2i.UP):
				var d := _pick_decor("wreck_hang")
				var s: Array = _place_hanging(d, c + Vector2i.UP)
				(s[0] as Sprite2D).material = _sway_mat(0.5, false)
				if d.glow:
					_ghost_light(s[0].position + Vector2(d.w / 2.0, d.h - 3.0), 0.55)
				_register(c + Vector2i.UP, s)
	_cells["under"] = under
	_cells["under_open"] = open
	for c in under:
		var f: Vector2i = c + Vector2i.DOWN
		if used.has(f) or deco.has(f) or not _floor(f):
			continue
		var inside: bool = wall.get(c, -1) == Mat.HULL
		var r := rng.randf()
		var kind := ""
		if inside:
			kind = "bones" if r < 0.12 else ("wreck_debris" if r < 0.26 else ("barrel" if r < 0.34 else ("wreck_lantern" if r < 0.37 else "")))
		else:
			kind = "bone_heap" if r < 0.04 else ("bones" if r < 0.1 else ("barrel" if r < 0.14 else ("wreck_debris" if r < 0.2 \
					else ("wreck_big" if r < 0.215 else ("grave_floor" if r < 0.32 else ("cave" if r < 0.36 else ""))))))
		if kind == "":
			if rng.randf() < 0.12:
				_place_rubble(f, used)
			continue
		var list: Array = decor_defs.get(kind, [])
		if list.is_empty():
			continue
		var d: Dictionary = list[rng.randi() % list.size()]
		var span := int(ceil(d.w / float(TILE)))
		var ok := true
		for i in span:
			if not _floor(f + Vector2i(i, 0)) or used.has(f + Vector2i(i, 0)):
				ok = false
		if not ok:
			continue
		var nodes := _place(d, f + Vector2i(span / 2, 0), true)
		if kind == "wreck_lantern":
			_ghost_light((nodes[0] as Sprite2D).position + Vector2(d.w / 2.0, d.h / 2.0), 0.7)
		for i in span:
			used[f + Vector2i(i, 0)] = true
			_register(f + Vector2i(i, 0), nodes)
	for i in 45:                                                # mussel heaps with anemones on them
		if under.is_empty():
			break
		var c: Vector2i = under[rng.randi() % under.size()]
		if used.has(c + Vector2i.DOWN) or deco.has(c + Vector2i.DOWN) or not _floor(c + Vector2i.DOWN):
			continue
		used[c + Vector2i.DOWN] = true
		_mussel_stack(c, true)
	var infest: Array = []                                      # ghost lice infest a few spots
	for i in 60:
		if open.is_empty() or infest.size() >= 7:
			break
		var c: Vector2i = open[rng.randi() % open.size()]
		if infest.any(func(q): return Vector2(q).distance_to(Vector2(c)) < 40.0):
			continue
		infest.append(c)
	_cells["infest"] = infest
	var inside: Array = []                                      # sea chests in the buried ships
	for c in under:
		if wall.get(c, -1) == Mat.HULL and not deco.has(c + Vector2i.DOWN) and solid.get(c + Vector2i.DOWN, -1) in WOOD:
			inside.append(c)
	for i in range(inside.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = inside[i]
		inside[i] = inside[j]
		inside[j] = tmp
	var placed: Array = []
	for c in inside:
		if placed.size() >= 6:
			break
		if placed.any(func(q): return absi(q.x - c.x) < 24 and absi(q.y - c.y) < 16):
			continue
		var ck := _chest_kind(c, "wrecks", "under")
		if place_object(c, ck[0]):
			placed.append(c)
			rng.randf()                                  # (the old harpoon / cutlass roll: keeps the world rng in step)
			fill_loot(objects[c].storage, ck[1], ck[2], c, false)


# =================================================================== rocky underground
## Rocky Reef underground: an ant-nest. Chambers (nodes) of every size scattered through
## the rock, joined by curved, organic passages (a connected web plus loops and dead-end
## twigs), all leading at last to one short, wide entrance into the buried crab arena: a
## great jagged cave walled in unbreakable rock and the marble ruins of a hall that once
## stood there.
const ARENA_RX := 46                       # arena cave half-width (tiles)
const ARENA_RY := 17                       # arena cave half-height


const ROCK_TUNNEL_K := 1.3       # Rocky tunnel maze passage width in new worlds (x the old radius)


func _rocky_under() -> void:
	var top_y := S0 + 4 + CAVE_TOP
	var fy := S0 + 4 + UNDER - 16              # arena floor row
	var ax := W / 2 + rng.randi_range(-24, 24)
	var side := 1 if rng.randf() < 0.5 else -1
	_arena = {"ax": ax, "fy": fy, "side": side, "keep": {}}
	var door := _build_arena(ax, fy, side)
	_arena["door"] = door
	var ac := Vector2(ax, fy - ARENA_RY + 2)
	var nodes: Array = [[door, 7.0, 5.0]]                    # [centre, rx, ry]; the antechamber first
	for t in 600:
		if nodes.size() >= 75:
			break
		var rx := rng.randf_range(2.6, 7.5) if rng.randf() < 0.8 else rng.randf_range(7.5, 11.0)
		var ry := rx * rng.randf_range(0.55, 0.8)
		var c := Vector2(rng.randf_range(6 + rx, W - 7 - rx), rng.randf_range(top_y + 3 + ry, fy + 2 - ry))
		if pow((c.x - ac.x) / (ARENA_RX + 16.0 + rx), 2) + pow((c.y - ac.y) / (ARENA_RY + 14.0 + ry), 2) < 1.0:
			continue                                         # leave room round the arena's walls
		var ok := true
		for n in nodes:
			if c.distance_to(n[0]) < rx + n[1] + 5.0:
				ok = false
				break
		if ok:
			nodes.append([c, rx, ry])
	for lp in _rock_links:                                   # surface cave shafts end in a little chamber
		nodes.append([lp, 3.5, 2.6])                          # that the tunnel web joins up with
	for n in nodes:
		_cavern(n[0], n[1], n[2], top_y)
	# passages: a spanning web (every chamber reachable), then extra loops
	var linked := {0: true}
	var edges: Array = []
	while linked.size() < nodes.size():
		var best := [-1, -1, 1e9]
		for i in linked:
			for j in nodes.size():
				if linked.has(j):
					continue
				var d: float = (nodes[i][0] as Vector2).distance_to(nodes[j][0])
				if d < best[2]:
					best = [i, j, d]
		linked[best[1]] = true
		edges.append([best[0], best[1]])
	for i in nodes.size():
		if rng.randf() < 0.55:
			var near: Array = []
			for j in nodes.size():
				if j != i:
					near.append([(nodes[i][0] as Vector2).distance_to(nodes[j][0]), j])
			near.sort_custom(func(u, v): return u[0] < v[0])
			var j: int = near[rng.randi() % mini(3, near.size())][1]
			if near[0][0] < 50.0:
				edges.append([i, j])
	var tk := ROCK_TUNNEL_K if sea_extra() > 0 else 1.0     # new worlds: roomier passages (rng draws unchanged)
	for e in edges:
		_curve_tunnel(nodes[e[0]][0], nodes[e[1]][0], rng.randf_range(1.5, 2.1) * tk, top_y)
	for n in nodes:                                          # dead-end twigs off the chambers
		if rng.randf() < 0.45:
			var a := rng.randf() * TAU
			var L := rng.randf_range(9.0, 20.0)
			var tip: Vector2 = n[0] + Vector2(cos(a), sin(a) * 0.6) * (n[1] + L)
			tip.x = clampf(tip.x, 4.0, W - 5.0)
			tip.y = clampf(tip.y, top_y + 2.0, fy + 2.0)
			if pow((tip.x - ac.x) / (ARENA_RX + 10.0), 2) + pow((tip.y - ac.y) / (ARENA_RY + 9.0), 2) > 1.0:
				_curve_tunnel(n[0], tip, rng.randf_range(1.2, 1.6) * tk, top_y)
	var tops: Array = nodes.duplicate()                     # ways in from above: the highest chambers
	tops.sort_custom(func(u, v): return u[0].y < v[0].y)
	for k in 4:
		var n: Array = tops[k]
		_curve_tunnel(n[0], Vector2(n[0].x + rng.randf_range(-14, 14), top_y - 14), 1.7 * tk, S0 + 4 + 20)
	_smooth_caves(top_y - 2, fy + 8)
	var nest: Array = []
	for n in nodes:
		nest.append(Vector2i(n[0]))
	_cells["nest"] = nest


## A curved, organic passage from a to b: a bent (quadratic) path whose width swells and
## narrows a little along the way.
func _curve_tunnel(a: Vector2, b: Vector2, r: float, top: int) -> void:
	var L := a.distance_to(b)
	var mid := (a + b) * 0.5 + (b - a).orthogonal().normalized() * L * rng.randf_range(-0.35, 0.35)
	var ph := rng.randf() * TAU
	var steps := int(L * 2.0) + 2
	for i in steps + 1:
		var t := float(i) / steps
		var p := a.lerp(mid, t).lerp(mid.lerp(b, t), t)
		var rr := r * (0.85 + 0.3 * sin(t * 9.0 + ph))
		var ri := int(ceil(rr))
		for oy in range(-ri, ri + 1):
			for ox in range(-ri, ri + 1):
				if ox * ox + oy * oy > rr * rr:
					continue
				var c := Vector2i(int(round(p.x)) + ox, int(round(p.y)) + oy)
				if c.x < 1 or c.x > W - 2 or c.y < top or c.y > H - 4 or protected.has(c):
					continue
				solid.erase(c)


## Cleans up carved caves between rows y0..y1: knocks off lone spurs and single-tile
## bumps and fills pinholes, so tunnel walls read as smooth, solid rock.
func _smooth_caves(y0: int, y1: int) -> void:
	for pass_ in 2:
		var add: Array = []
		var cut: Array = []
		for y in range(maxi(y0, 2), mini(y1, H - 4)):
			for x in range(2, W - 2):
				var c := Vector2i(x, y)
				if protected.has(c) or no_build.has(c):
					continue
				var n := 0
				var mat := -1
				for oy in range(-1, 2):
					for ox in range(-1, 2):
						if (ox != 0 or oy != 0) and solid.has(c + Vector2i(ox, oy)):
							n += 1
							var m: int = solid[c + Vector2i(ox, oy)]
							if m != Mat.MARBLE and not m in WOOD:
								mat = m
				if solid.has(c):
					if n <= 2 and not int(solid[c]) in [Mat.MARBLE, Mat.IRON, Mat.GOLD]:
						cut.append(c)
				elif n >= 6 and mat >= 0:
					add.append([c, mat])
		for c in cut:
			solid.erase(c)
		for a in add:
			solid[a[0]] = a[1]


func _tunnel(p: Vector2, ang: float, steps: int, r: float, target: Vector2, top := S0 + 4 + 20) -> void:
	for i in steps:
		var rr := r + (0.4 if rng.randf() < 0.15 else 0.0)
		var ri := int(ceil(rr))
		var cp := Vector2i(int(round(p.x)), int(round(p.y)))
		for oy in range(-ri, ri + 1):
			for ox in range(-ri, ri + 1):
				if ox * ox + oy * oy > rr * rr:
					continue
				var c := cp + Vector2i(ox, oy)
				if c.x < 1 or c.x > W - 2 or c.y < top or c.y > H - 4 or protected.has(c) or int(solid.get(c, -1)) in WOOD:
					continue
				solid.erase(c)
		if target != Vector2.INF:
			if p.distance_to(target) < 3.0:
				return
			ang = lerp_angle(ang, (target - p).angle(), 0.12) + rng.randf_range(-0.45, 0.45)
		else:
			ang += rng.randf_range(-0.4, 0.4)
			if absf(sin(ang)) > 0.85:                          # mostly sideways, now and then a climb
				ang = lerp_angle(ang, 0.0 if cos(ang) >= 0.0 else PI, 0.2)
		p += Vector2(cos(ang), sin(ang))
		p.x = clampf(p.x, 2.0, W - 3.0)
		p.y = clampf(p.y, top, H - 5.0)


## The arena: a great jagged cave (a flat floor in the middle for the statue) walled in by
## unbreakable rock. Its inner face is the polished marble of a ruined hall - with gaps where
## the plain rock shows - broken columns rise from the floor and hang from the roof. One short,
## rough tunnel 5 tiles tall leads out on `side`, with no marble round it. The arena can't be
## mined or built in (protected + no_build). Returns the antechamber's centre.
func _build_arena(ax: int, fy: int, side: int) -> Vector2:
	var ac := Vector2(ax, fy - ARENA_RY + 2)
	var n_edge := _noise(rng.randi(), 0.09)
	var n_rim := _noise(rng.randi(), 0.18)
	var n_gap := _noise(rng.randi(), 0.045)
	var inside := func(x: int, y: int, m := 0.0) -> float:   # < 1 inside the jagged cave grown by m tiles
		var dx := (x - ac.x) / (ARENA_RX + m)
		var dy := (y - ac.y) / (ARENA_RY + m)
		return sqrt(dx * dx + dy * dy) * (1.0 + 0.16 * n_edge.get_noise_2d(x, y))
	var interior: Array = []
	for y in range(int(ac.y) - ARENA_RY - 12, fy + 8):
		for x in range(ax - ARENA_RX - 12, ax + ARENA_RX + 13):
			if x < 2 or x > W - 3:
				continue
			var c := Vector2i(x, y)
			var d: float = inside.call(x, y)
			var floor_ := y >= fy - (0 if absi(x - ax) < 30 else int(2.0 * absf(n_edge.get_noise_2d(x * 2.0, 7.0)) * 3.0))
			if d < 1.0 and not floor_:
				solid.erase(c)
				interior.append(c)
				protected[c] = true
				no_build[c] = true
				if n_gap.get_noise_2d(x, y) - 0.35 * d * d > -0.55:   # marble hall wall; crumbled away in places (more near the rim)
					wall[c] = Mat.MARBLE
				else:
					wall.erase(c)
			elif inside.call(x, y, 6.0 + 2.0 * n_rim.get_noise_2d(y, x)) < 1.0 or (floor_ and d < 1.15 and y < fy + 6):
				protected[c] = true                         # the unbreakable shell
				no_build[c] = true
				var inner: bool = inside.call(x, y, 2.5) < 1.0 or (floor_ and y < fy + 2)
				solid[c] = Mat.MARBLE if inner and (y >= fy - 1 or n_rim.get_noise_2d(x, y) > -0.3) else Mat.SEDIMENT
	# the one entrance: a short, rough tunnel 5 tall out through the shell, plain rock round it
	var gate: Array = []
	var gy := int(ac.y) + 6                                       # through the side wall, a little below mid-height
	var x0 := ax
	while inside.call(x0, gy) < 1.0:
		x0 += side
	x0 -= side * 3
	var door := Vector2(x0 + side * 17, gy - 1)
	var keep: Dictionary = _arena.keep
	for k in 18:
		var x := x0 + side * k
		var cy := gy + int(round(sin(k * 0.7) * 0.8))
		var half := 2 + (1 if rng.randf() < 0.35 else 0)
		for y in range(cy - half - 1, cy + 3):
			var c := Vector2i(x, y)
			if y >= cy - half and y <= cy + 2:
				if protected.has(c) and solid.has(c):           # through the shell: sealed while the boss lives
					gate.append(c)
					protected.erase(c)
					no_build.erase(c)
				elif not protected.has(c):
					no_build.erase(c)
				solid.erase(c)
			elif protected.has(c) and solid.has(c):
				solid[c] = Mat.SEDIMENT                           # no marble round the entrance
		for y in range(cy - 7, cy + 7):
			for ox in range(-4, 5):
				keep[Vector2i(x + ox, y)] = true
				var q := Vector2i(x + ox, y)
				if protected.has(q) and solid.get(q, -1) == Mat.MARBLE:
					solid[q] = Mat.SEDIMENT
				if wall.get(q, -1) == Mat.MARBLE:
					wall[q] = Mat.SEDIMENT
	for y in range(int(door.y) - 5, int(door.y) + 6):        # the antechamber outside
		for x in range(int(door.x) - 7, int(door.x) + 8):
			if pow((x - door.x) / 7.0, 2) + pow((y - door.y) / 5.0, 2) <= 1.0 and not protected.has(Vector2i(x, y)):
				solid.erase(Vector2i(x, y))
				keep[Vector2i(x, y)] = true
	_cells["arena_gate"] = gate
	_cells["arena_in"] = interior
	_cells["arena_c"] = [Vector2i(ax, fy)]
	return door


## Statues, broken marble (more of it the closer you get to the arena), mussel stacks, and
## the habitat list ("under": open tunnel cells with a floor) for the underground spawner.
func _rocky_dress() -> void:
	var ax: int = _arena.ax
	var fy: int = _arena.fy
	var door: Vector2 = _arena.door
	var keep: Dictionary = _arena.keep
	var ac := Vector2(ax, fy - ARENA_RY + 2)
	var ring := func(c: Vector2) -> float:                       # ~0 at the arena wall, 1 at 40 tiles out
		var dx := (c.x - ac.x) / (ARENA_RX + 8.0)
		var dy := (c.y - ac.y) / (ARENA_RY + 8.0)
		return clampf((sqrt(dx * dx + dy * dy) - 1.0) * 1.6, 0.0, 1.0)
	var under: Array = []
	for x in range(2, W - 2):
		for y in range(S0 + 4 + CAVE_TOP, fy + 6):
			var c := Vector2i(x, y)
			if not solid.has(c) and solid.has(c + Vector2i.DOWN) and not protected.has(c):
				under.append(c)
	_cells["under"] = under
	var sc := _scan_under()                                     # open cave water + wall holes (morays), off the arena
	var keep_out := func(c: Vector2i) -> bool: return c.y >= fy + 6 or float(ring.call(Vector2(c))) <= 0.0
	_cells["under_open"] = sc.under_open.filter(func(c): return not keep_out.call(c))
	_cells["burrow"] = sc.burrow.filter(func(c): return not keep_out.call(c))
	var pick := func(kind: String) -> Dictionary:
		var l: Array = decor_defs.get(kind, [])
		return l[rng.randi() % l.size()] if not l.is_empty() else {}
	# the hall itself: tall pillars on the back wall, lit braziers between them, and the
	# reef creeping back in over the floor (sand, rubble, coral, weed)
	var floor_at := func(x: int) -> int:                         # first open cell above the floor
		for y in range(int(ac.y) - 4, fy + 8):
			if solid.has(Vector2i(x, y + 1)) and not solid.has(Vector2i(x, y)):
				return y
		return -1
	var room := func(x: int, y: int, h: int) -> bool:            # h tiles of open water above
		for k in h:
			if solid.has(Vector2i(x, y - k)):
				return false
		return true
	_pillars = 0
	for px in [-38, -24, -15, 15, 24, 38]:
		var d: Dictionary = pick.call("ancient_pillar")
		var x: int = ax + px + rng.randi_range(-1, 1)
		var y: int = floor_at.call(x)
		if d.is_empty() or y < 0 or not room.call(x, y, int(d.h) / TILE):
			continue
		var s: Sprite2D = _place(d, Vector2i(x, y + 1), true)[0]
		if s.get_parent() != decor_back:                         # placed first, at the back: behind every other prop
			s.reparent(decor_back)
		_pillars += 1
	var crab: Dictionary = pick.call("ancient_crab")
	if not crab.is_empty():                                      # the great crab, centre stage
		boss_statue = _place(crab, Vector2i(ax, fy), true)[0]
	for lx in [0, -27, -10, 10, 27]:                            # a faint pale glow so the hall reads
		var l := PointLight2D.new()
		l.texture = _light_tex
		l.color = Color(0.82, 0.9, 1.0)
		l.energy = 0.75 if lx == 0 else 0.45
		l.texture_scale = 1.7 if lx == 0 else 1.0
		l.position = Vector2((ax + lx) * TILE + 4, (fy - (9 if lx == 0 else 18)) * TILE)
		decor_back.add_child(l)
	for dx in [-27, -10, 10, 27]:                                # statues between the columns
		var d: Dictionary = pick.call("ancient_fish" if rng.randf() < 0.7 else "ancient_stump")
		if not d.is_empty():
			_place(d, Vector2i(ax + dx + rng.randi_range(-2, 2), fy), true)
	for i in 9:
		var d: Dictionary = pick.call("ancient_bits")
		var bx := ax + rng.randi_range(-28, 28)
		if not d.is_empty() and absi(bx - ax) > 5:
			_place(d, Vector2i(bx, fy), true)
	for px in [-31, -19, 19, 31]:
		var d: Dictionary = pick.call("ancient_lamp")
		var x: int = ax + px
		var y: int = floor_at.call(x)
		if d.is_empty() or y < 0:
			continue
		_place(d, Vector2i(x, y + 1), true)
		var l := PointLight2D.new()
		l.texture = _light_tex
		l.color = Color(0.85, 0.92, 1.0)
		l.energy = 0.7
		l.texture_scale = 0.9
		l.position = Vector2(x * TILE + 4, (y - 2) * TILE)
		decor_back.add_child(l)
	var lamp_d: Dictionary = pick.call("ancient_lamp")             # two to light the way in
	if not lamp_d.is_empty():
		for sx in [-5, 5]:
			var x: int = int(door.x) + sx
			for y in range(int(door.y), int(door.y) + 8):
				if solid.has(Vector2i(x, y + 1)) and not solid.has(Vector2i(x, y)):
					_place(lamp_d, Vector2i(x, y + 1), true)
					var l := PointLight2D.new()
					l.texture = _light_tex
					l.color = Color(0.85, 0.92, 1.0)
					l.energy = 0.55
					l.texture_scale = 0.7
					l.position = Vector2(x * TILE + 4, (y - 2) * TILE)
					decor_back.add_child(l)
					break
	var taken := {}
	for x in range(ax - ARENA_RX + 2, ax + ARENA_RX - 1):
		var y: int = floor_at.call(x)
		if y < 0 or taken.has(x) or absi(x - ax) < 6:
			continue
		var r := rng.randf()
		var kind := ""
		if r < 0.16:
			kind = "sand"
		elif r < 0.30:
			kind = "rocky_floor"
		elif r < 0.38:
			kind = "ancient_bits"
		elif r < 0.45:
			kind = "coral"
		elif r < 0.51:
			kind = "algae_clump"
		elif r < 0.56:
			kind = "leafy"
		elif r < 0.59:
			kind = "whip"
		if kind == "":
			continue
		var d: Dictionary = pick.call(kind)
		if d.is_empty() or not room.call(x, y, maxi(1, int(d.h) / TILE)):
			continue
		for k in range(-1, int(d.w) / TILE + 1):
			taken[x + k] = true
		_register(Vector2i(x, y + 1), _place(d, Vector2i(x, y + 1), true))
	# ruins of the hall that once stood here: broken marble walls standing in the tunnels near
	# the arena (never round the entrance), with fallen blocks lying about
	var near_cells: Array = under.filter(func(c): return ring.call(Vector2(c)) < 0.75 and not keep.has(c))
	for i in 26:
		if near_cells.is_empty():
			break
		var c: Vector2i = near_cells[rng.randi() % near_cells.size()]
		_ruin_wall(c, keep)
	var used := {}
	for c in under:
		if keep.has(c):
			continue
		var near: float = 1.0 - ring.call(Vector2(c))
		var r := rng.randf()
		var f: Vector2i = c + Vector2i.DOWN
		var kind := ""
		if r < 0.03 * near * near and not solid.has(c + Vector2i(0, -1)) and not solid.has(c + Vector2i(0, -2)) \
				and not solid.has(c + Vector2i(0, -3)):
			kind = "ancient_fish"
		elif r < 0.03 * near * near + 0.025 * near and not solid.has(c + Vector2i(0, -1)):
			kind = "ancient_stump"
		elif r < 0.03 * near * near + 0.025 * near + 0.002 + 0.12 * pow(near, 1.5):
			kind = "ancient_bits"
		if kind != "" and not used.has(f):
			var d: Dictionary = pick.call(kind)
			if not d.is_empty():
				used[f] = true
				_register(f, _place(d, f, true))
	# mussel stacks: heaped on the floors of the nest's chambers, a few out in the passages
	var nest: Array = _cells.get("nest", [])
	var by_node := {}
	for c in under:
		for k in nest.size():
			if absi(c.x - nest[k].x) < 9 and absi(c.y - nest[k].y) < 8:
				if not by_node.has(k):
					by_node[k] = []
				by_node[k].append(c)
				break
	for k in by_node:
		var floor_: Array = by_node[k]
		for j in rng.randi_range(0, 3):
			var c: Vector2i = floor_[rng.randi() % floor_.size()]
			if used.has(c + Vector2i.DOWN) or keep.has(c):
				continue
			used[c + Vector2i.DOWN] = true
			_mussel_stack(c)
	for i in 20:
		var c: Vector2i = under[rng.randi() % under.size()]
		if not used.has(c + Vector2i.DOWN) and not keep.has(c):
			used[c + Vector2i.DOWN] = true
			_mussel_stack(c)


## A broken stretch of the old hall's marble wall standing on floor cell c: polished marble
## behind (a wall) with a ragged top, a stub of solid marble rising from the floor, and a
## couple of fallen blocks. Nothing goes in `keep` (the entrance) or protected cells.
func _ruin_wall(c: Vector2i, keep: Dictionary) -> void:
	var w := rng.randi_range(4, 10)
	var h := rng.randi_range(4, 9)
	var x0 := c.x - w / 2
	for x in range(x0, x0 + w):
		var top := c.y - h + rng.randi_range(0, 3) + (2 if rng.randf() < 0.25 else 0)
		for y in range(top, c.y + 1):
			var q := Vector2i(x, y)
			if keep.has(q) or protected.has(q):
				continue
			if not solid.has(q) and rng.randf() < 0.93:
				wall[q] = Mat.MARBLE
	var free := func(q: Vector2i, up: int) -> bool:              # q and `up` cells above it open & allowed
		for k in up + 1:
			var u := q - Vector2i(0, k)
			if solid.has(u) or keep.has(u) or protected.has(u):
				return false
		return true
	var sx := x0 + rng.randi_range(0, w - 1)                      # a standing stub (never blocks the way)
	var hs := rng.randi_range(1, 4)
	var base := Vector2i(sx, c.y)
	if solid.has(base + Vector2i.DOWN) and free.call(base, hs + 3):
		for k in hs:
			solid[base - Vector2i(0, k)] = Mat.MARBLE
	for i in rng.randi_range(0, 2):                               # fallen blocks
		var q := Vector2i(c.x + rng.randi_range(-w, w), c.y - 2)
		while not solid.has(q + Vector2i.DOWN) and q.y < c.y + 6:
			q.y += 1
		if free.call(q, 4):
			solid[q] = Mat.MARBLE


func _mussel_stack(c: Vector2i, anemones := false) -> void:
	var defs: Array = decor_defs.get("mussel", [])
	if defs.is_empty():
		return
	var f := c + Vector2i.DOWN
	var base := Vector2(c.x * TILE + 4, f.y * TILE + 1)
	var n := rng.randi_range(9, 18)
	var nodes: Array = []
	for i in n:
		var lvl := int(4.0 * i / n)                               # a heap: each row narrower and higher
		var d: Dictionary = defs[rng.randi() % defs.size()]
		var s := Sprite2D.new()
		s.texture = d.tex
		s.centered = false
		s.flip_h = rng.randf() < 0.5
		s.position = (base + Vector2(rng.randf_range(-7.0, 7.0) * (1.0 - lvl * 0.22) - int(d.w) / 2, -lvl * 4 - int(d.h))).round()
		s.set_meta("drop", "mussel")
		s.set_meta("home", f)
		decor_back.add_child(s)
		nodes.append(s)
	var an: Array = decor_defs.get("wreck_anemone", [])
	if anemones and not an.is_empty():                         # small anemones grown over the heap
		for i in rng.randi_range(1, 3):
			var d: Dictionary = an[rng.randi() % an.size()]
			var s := Sprite2D.new()
			s.texture = d.tex
			s.centered = false
			s.material = _sway_mat(float(d.sway), false)
			s.position = (base + Vector2(rng.randf_range(-6.0, 6.0) - int(d.w) / 2, -rng.randi_range(4, 12) - int(d.h) + 3)).round()
			decor_back.add_child(s)
			nodes.append(s)
			if d.glow:
				var g := Sprite2D.new()
				g.texture = d.glow_tex
				g.centered = false
				g.position = s.position
				g.material = _sway_mat(float(d.sway), true)
				glow_layer.add_child(g)
				nodes.append(g)
	_register(f, nodes)
	mussels.append(nodes)


## A hit (weapon swing from a to b, or a tool click at a == b): breaks a whole mussel stack,
## or strikes the crab statue. True if it hit something.
func hit_props(a: Vector2, b: Vector2) -> bool:
	var hit := false
	for st in mussels.duplicate():
		var alive: Array = st.filter(func(n): return is_instance_valid(n) and not n.is_queued_for_deletion())
		if alive.is_empty():
			mussels.erase(st)
			continue
		var ctr := Vector2.ZERO
		for n in alive:
			ctr += (n as Sprite2D).position + (n as Sprite2D).texture.get_size() / 2.0
		ctr /= alive.size()
		var q := Geometry2D.get_closest_point_to_segment(ctr, a, b)
		if q.distance_to(ctr) < 10.0:
			for n in alive:
				var pos: Vector2 = (n as Sprite2D).position + Vector2(3, 3)
				if n.get_meta("drop", "") == "mussel":
					spawn_drop(pos, "mussel", 1)
				if not _in_glow(n):
					shatter_sprite(n, 4)
			dust.puff(ctr, Vector2(0, -8), Color(0.3, 0.36, 0.55), 8)
			mussels.erase(st)
			_dormant(alive[0].get_meta("home"), alive)               # the heap grows back later
			hit = true
	if is_instance_valid(boss_statue):
		var r := Rect2(boss_statue.position, boss_statue.texture.get_size()).grow(2.0)
		var q := Geometry2D.get_closest_point_to_segment(r.get_center(), a, b)
		if r.has_point(q):
			_statue_hit(q)
			hit = true
	return hit


## The crab statue was struck: the boss event. The statue resonates and pulses, every way
## into the arena is sealed with marble, and 3 s later the screen shakes and the boss rises
## (its title and health bar show on the HUD via Game.boss). While it lives no other creature
## spawns near the arena and other creatures barely notice the player (Game.lure_k).
## The boss is King Crabnaut (boss_crab.gd), who digs out of the roof above the statue. The
## fight ends when he dies (boss_defeated) or the player leaves (BOSS_LEASH tiles away, e.g.
## after dying): then he and his knights vanish and the entrance reopens.
const BOSS_WAKE := 3.0
const BOSS_LEASH := 80.0
const BOSS_ESCAPE := 200.0              # tiles from the statue: a crab that got out of the arena vanishes
const BOSS_CALM := 90.0                 # tiles round the arena where nothing else spawns
var boss_ev := {}                       # phase "wake"/"fight", t, sealed cells, light


## A click / tap on the crab statue with any item (or an empty hand) starts the summon, or offers
## the repair once it is broken. False while a fight is on, so weapons swing at it as usual.
func tap_statue(at: Vector2) -> bool:
	if not is_instance_valid(boss_statue) or not boss_ev.is_empty():
		return false
	if not Rect2(boss_statue.position, boss_statue.texture.get_size()).grow(2.0).has_point(at):
		return false
	_statue_hit(at)
	return true


func _statue_hit(at: Vector2) -> void:
	dust.puff(at, Vector2(0, -6), Color(0.86, 0.84, 0.8), 6)
	if not boss_ev.is_empty():
		return
	if statue_broken:
		_offer_repair()
		return
	_wake_statue()


## The relic is broken after his defeat: offer 100 fish guts to rebuild it (and wake him).
func _offer_repair() -> void:
	var hud = get_node_or_null("/root/GameRoot/HUD/Root")
	if hud == null or hud.confirm_box.visible:
		return
	var have := Game.count_item("fish_guts")
	if have < RESUMMON_COST:
		Game.popup.emit(boss_statue.position + Vector2(boss_statue.texture.get_width() / 2.0, -6),
				"Needs %d Fish Guts (%d)" % [RESUMMON_COST, have], Color(0.9, 0.8, 0.7))
		return
	hud.confirm("The crab relic lies broken. Offer %d Fish Guts to rebuild it and summon King Crabnaut again?" % RESUMMON_COST,
			func():
				if not boss_ev.is_empty() or Game.count_item("fish_guts") < RESUMMON_COST:
					return
				Game.remove_item("fish_guts", RESUMMON_COST)
				_repair_statue())


## The offering is taken: the pieces glow and knit back together (REPAIR_TIME s), then the
## relic wakes him as before.
const REPAIR_TIME := 2.6


func _repair_statue() -> void:
	var l := PointLight2D.new()
	l.texture = _light_tex
	l.color = Color(1.0, 0.85, 0.55)
	l.energy = 0.0
	l.texture_scale = 1.6
	l.position = boss_statue.position + boss_statue.texture.get_size() / 2.0
	decor_back.add_child(l)
	boss_ev = {"phase": "repair", "t": 0.0, "light": l}


## Statue struck (intact): the resonance, the arena seals, and he wakes (BOSS_WAKE s later).
func _wake_statue() -> void:
	var l := PointLight2D.new()                                  # the resonance glow
	l.texture = _light_tex
	l.color = Color(0.75, 0.9, 1.0)
	l.energy = 0.0
	l.texture_scale = 2.2
	l.position = boss_statue.position + boss_statue.texture.get_size() / 2.0
	decor_back.add_child(l)
	var g := Sprite2D.new()                                      # the statue's glowing double: it throbs
	g.texture = boss_statue.texture
	g.centered = false
	g.position = boss_statue.position
	g.modulate = Color(0.55, 0.85, 1.0, 0.0)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	g.material = add
	glow_layer.add_child(g)
	boss_ev = {"phase": "wake", "t": 0.0, "light": l, "glow": g, "sealed": _seal_arena(true)}


## Close (or reopen) the arena's entrance with marble. Returns the cells sealed.
func _seal_arena(on: bool, cells: Array = []) -> Array:
	if on:
		for cc in _cells_all:
			cells.append_array(cc.get("arena_gate", []))
		var pr := Rect2(player.position - Vector2(4, 13), Vector2(8, 26))
		var inner: Vector2i = cells[0] if not cells.is_empty() else Vector2i.ZERO
		var mid := boss_statue.position.x / TILE
		for c in cells:                                          # the gate's innermost cell
			if absf(c.x - mid) < absf(inner.x - mid):
				inner = c
		for c in cells:
			if Rect2(Vector2(c) * TILE, Vector2(TILE, TILE)).intersects(pr):   # standing in the gate: step in
				player.position = Vector2(inner.x + signf(mid - inner.x) * 3, inner.y) * TILE + Vector2(4, 0)
				break
	for c in cells:
		if on:
			solid[c] = Mat.MARBLE
			protected[c] = true
			dust.puff(Vector2(c) * TILE + Vector2(4, 4), Vector2.ZERO, Color(0.86, 0.86, 0.9), 2)
		else:
			solid.erase(c)
			protected.erase(c)
		_refresh(c)
		explore.cell_changed(c)
	return cells


func _tick_boss(delta: float) -> void:
	if boss_ev.is_empty():
		return
	boss_ev.t += delta
	var t: float = boss_ev.t
	var l: PointLight2D = boss_ev.light
	if boss_ev.phase == "repair":
		var k := clampf(t / REPAIR_TIME, 0.0, 1.0)
		var pulse := 0.5 + 0.5 * sin(t * TAU * 2.0)
		l.energy = (0.4 + 1.6 * k) * (0.5 + 0.5 * pulse)
		var ctr := boss_statue.position + boss_statue.texture.get_size() / 2.0
		boss_statue.modulate = Color(0.5, 0.46, 0.46).lerp(Color(1.4, 1.25, 0.95), k * (0.6 + 0.4 * pulse))
		boss_statue.offset.x = (rng.randf() - 0.5) * 1.5 * k
		for cr in _statue_cracks:                                # the cracks close up
			if is_instance_valid(cr):
				cr.modulate.a = 1.0 - k
		if rng.randf() < 0.7:                                    # motes drawn in to the stone
			var from := ctr + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(24, 48)
			dust.puff(from, (ctr - from) * 1.2, Color(1.0, 0.85, 0.5), 1)
		if t >= REPAIR_TIME:
			for cr in _statue_cracks:
				if is_instance_valid(cr):
					cr.queue_free()
			_statue_cracks.clear()
			statue_broken = false
			boss_statue.modulate = Color(1, 1, 1)
			boss_statue.offset = Vector2.ZERO
			dust.puff(ctr, Vector2(0, -10), Color(1.0, 0.9, 0.6), 16)
			l.queue_free()
			boss_ev = {}
			_wake_statue()
		return
	if boss_ev.phase == "wake":
		var k := t / BOSS_WAKE                                    # pulses that quicken and brighten
		var pulse := 0.5 + 0.5 * sin(t * TAU * (1.0 + 2.5 * k))
		l.energy = (0.8 + 2.2 * k) * (0.3 + 0.7 * pulse)
		boss_ev.glow.modulate.a = (0.45 + 0.55 * k) * (0.35 + 0.65 * pulse)
		boss_ev.glow.scale = Vector2.ONE * (1.0 + 0.04 * pulse * k)
		boss_ev.glow.position = boss_statue.position - boss_statue.texture.get_size() * 0.02 * pulse * k
		if is_instance_valid(boss_statue):
			boss_statue.modulate = Color(1, 1, 1).lerp(Color(1.5, 1.7, 2.0), pulse * k)
			boss_statue.offset.x = (rng.randf() - 0.5) * 2.0 * k  # resonating: a fine shiver
		if t >= BOSS_WAKE:
			boss_ev.phase = "fight"
			boss_ev.t = 0.0
			_shake = 1.0
			boss_ev.glow.queue_free()
			if is_instance_valid(boss_statue):
				boss_statue.modulate = Color(1, 1, 1)
				boss_statue.offset = Vector2.ZERO
				dust.puff(boss_statue.position + boss_statue.texture.get_size() / 2.0, Vector2(0, -10), Color(0.86, 0.84, 0.8), 18)
			_spawn_boss()
	elif boss_ev.phase == "fight":
		l.energy = maxf(0.0, l.energy - delta)
		var fl = boss_ev.get("fight_light")
		if is_instance_valid(fl):
			fl.energy = move_toward(fl.energy, 0.55, delta * 0.4)
		if player.global_position.distance_to(boss_statue.position) > BOSS_LEASH * TILE:
			end_boss()                                           # gone (or died and respawned): reset
			return
		var b = boss_ev.get("boss")                              # safeguard: he got out somehow (or vanished)
		if not is_instance_valid(b) or b.position.distance_to(boss_statue.position) > BOSS_ESCAPE * TILE:
			end_boss()                                           # he's gone; the arena opens so you're never trapped
			Game.message("King Crabnaut burrows away into the rock...", Color(1.0, 0.8, 0.5))
	elif boss_ev.phase == "won":
		l.energy = maxf(0.0, l.energy - delta)
		if t >= 2.0:
			end_boss()
			_break_statue()


func _spawn_boss() -> void:
	var d: Dictionary = Game.creatures.get("king_crabnaut", {})
	if d.is_empty():
		return
	var lo := INF
	var hi := -INF
	var top := INF
	var bot := -INF
	for cc in _cells_all:
		for c in cc.get("arena_in", []):
			lo = minf(lo, c.x)
			hi = maxf(hi, c.x)
			top = minf(top, c.y)
			bot = maxf(bot, c.y)
	var at: Vector2 = boss_statue.position + boss_statue.texture.get_size() / 2.0
	var b := Node2D.new()
	b.set_script(load("res://scripts/boss_crab.gd"))
	creature_root.add_child(b)
	b.setup(self, d, at, rng.randi())
	b.bounds = Rect2((lo + 6.0) * TILE, 0, maxf(8.0, (hi - lo - 12.0)) * TILE, H * TILE)
	if bot >= top:                                               # height too: he is kept inside (boss_crab._keep_in)
		b.bounds.position.y = top * TILE
		b.bounds.size.y = (bot - top + 1.0) * TILE
	boss_ev["boss"] = b
	var fl := PointLight2D.new()                                 # the fight is lit: a dim glow fills the arena
	fl.texture = _light_tex
	fl.color = Color(0.8, 0.86, 1.0)
	fl.energy = 0.0
	fl.texture_scale = maxf(4.0, (hi - lo) * TILE / 110.0)
	fl.position = Vector2((lo + hi) * 0.5 * TILE, at.y - 120.0)
	decor_back.add_child(fl)
	boss_ev["fight_light"] = fl
	Game.start_boss(str(d.get("title", "King Crabnaut")), int(d.hp))


## King Crabnaut is dead: the entrance opens shortly after.
func boss_defeated() -> void:
	if boss_ev.is_empty():
		return
	Game.message("The caverns sparkle...", Color(1.0, 0.92, 0.55))
	boss_ev.phase = "won"
	boss_ev.t = 0.0
	Game.end_boss()


func end_boss() -> void:
	if boss_ev.is_empty():
		return
	if boss_ev.phase in ["wake", "fight"]:
		_break_statue()                                          # abandoned: the summon is used up (repair it again)
	_seal_arena(false, boss_ev.sealed)
	var b = boss_ev.get("boss")
	if is_instance_valid(b):                                     # an abandoned fight: he and his knights go
		for k in b.knights:
			if is_instance_valid(k):
				k.queue_free()
		b.queue_free()
	if is_instance_valid(boss_ev.light):
		boss_ev.light.queue_free()
	var fl = boss_ev.get("fight_light")
	if is_instance_valid(fl):
		fl.queue_free()
	boss_ev = {}
	Game.end_boss()


## He's beaten: the relic cracks and darkens (shards fly off). Rebuilt with fish guts.
func _break_statue() -> void:
	if not is_instance_valid(boss_statue) or statue_broken:
		return
	statue_broken = true
	var sz := boss_statue.texture.get_size()
	var ctr := boss_statue.position + sz / 2.0
	_shake = maxf(_shake, 0.5)
	var crack: Texture2D = load("res://assets/fx/crack.png")
	for i in 7:                                                  # cracks across the stone
		var c := Sprite2D.new()
		c.texture = crack
		c.hframes = 6
		c.frame = 5
		c.centered = false
		c.position = boss_statue.position + Vector2(rng.randf_range(2, sz.x - 10), rng.randf_range(sz.y * 0.2, sz.y - 10)).floor()
		c.z_index = 1
		decor_back.add_child(c)
		_statue_cracks.append(c)
	boss_statue.modulate = Color(0.5, 0.46, 0.46)
	for k in 24:
		dust.puff(ctr + Vector2(rng.randf_range(-sz.x / 3.0, sz.x / 3.0), rng.randf_range(-sz.y / 3.0, sz.y / 3.0)),
				Vector2(rng.randf_range(-30, 30), rng.randf_range(-30, 0)), Color(0.8, 0.78, 0.74), 2)


## True near the arena while the boss event runs: the spawn director stays out of it.
func boss_calm(p: Vector2) -> bool:
	if is_instance_valid(swarm) and p.distance_to(swarm.global_position) < BOSS_CALM * TILE:
		return true
	if is_instance_valid(goliath) and p.distance_to(goliath.global_position) < BOSS_CALM * TILE:
		return true
	if is_instance_valid(voltwing) and p.distance_to(voltwing.global_position) < BOSS_CALM * TILE:
		return true
	if is_instance_valid(big_boss) and p.distance_to(big_boss.global_position) < BOSS_CALM * TILE:
		return true
	return not boss_ev.is_empty() and is_instance_valid(boss_statue) and p.distance_to(boss_statue.position) < BOSS_CALM * TILE


# =================================================================== summoned bosses
## Items with `summon` (the Empty Ghost Pearl) are held up with the use button for
## `summon_time` s (interact.gd `_use_summon`): summon_check says why not (shown as a popup),
## summon_charge draws the gathering souls, summon_boss starts the fight.
## The Dead Swarm (dead_swarm.gd) needs night (Game.is_night) above The Wrecks (zone "wrecks",
## not its underground). It leaves if you die or go SWARM_LEASH tiles away.
const SWARM_LEASH := 110.0
var swarm: Node2D = null


func summon_check(id: String) -> String:
	if not Game.boss.is_empty() or is_instance_valid(swarm) or goliath_up() or is_instance_valid(voltwing) or is_instance_valid(big_boss):
		return "Something already stirs..."
	if id == "voltwing":
		var z := zone_at(player.global_position)
		if z.ends_with(".under") or z == "dark":
			return "Only in the open sea above"
	if id == "reef_colossus" and not zone_at(player.global_position).begins_with("kelp"):
		return "Only in the Kelp Forest"
	if id == "dead_swarm":
		if zone_at(player.global_position) != "wrecks":
			return "Only above The Wrecks"
		if not Game.is_night():
			return "The pearl stays dark. Come back at night"
	return ""


func summon_charge(at: Vector2, k: float) -> void:
	if rng.randf() < 0.35 + 0.6 * k:                             # drowned souls drawn into the pearl
		var from := at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(20, 50 - 20 * k)
		dust.puff(from, (at - from) * 1.6, Color(0.75, 0.95, 0.9) if rng.randf() < 0.6 else Color(0.8, 0.7, 1.0), 1)
	if k > 0.6:
		_shake = maxf(_shake, (k - 0.6) * 0.3)


func summon_boss(id: String, at: Vector2) -> void:
	if id == "voltwing":
		_summon_voltwing()
		return
	if BIG_SCRIPTS.has(id):
		summon_big(id, at)
		return
	if id != "dead_swarm":
		return
	var d: Dictionary = Game.creatures.get("dead_swarm", {})
	if d.is_empty():
		return
	swarm = Node2D.new()
	swarm.set_script(load("res://scripts/dead_swarm.gd"))
	fish_root.add_child(swarm)
	swarm.setup(self, d, at, rng.randi())
	_shake = 0.8
	dust.puff(at, Vector2(0, -10), Color(0.8, 0.7, 1.0), 20)
	Game.start_boss(str(d.get("title", "The Dead Swarm")), int(d.hp))


# =================================================================== Voltwing (boss #4)
## Summoned by the Ray Whistle on the surface: it glides down out of the water above you.
var voltwing: Node2D = null


## Voltwing test kit (test worlds): what a player should have by now - full Julium armour, the
## Soul Resonance, a Grouper Egg minion, speed / defense accessories, 5 Vital Pearls (150 life),
## a full tide bar, 20 Fish Juice - plus two Ray Whistles. Noon (no night spawns).
func _voltwing_kit() -> void:
	var bar := [["ray_whistle", 2], ["soul_resonance", 1], ["julium_spear", 1], ["crystal_saber", 1], ["fish_juice", 10]]
	for i in Game.INV_SIZE:
		Game.inv[i] = {"id": bar[i][0], "n": bar[i][1]} if i < bar.size() and Game.items.has(bar[i][0]) else null
	for pair in [["julium_helmet", "head"], ["julium_chestplate", "body"], ["julium_tail", "legs"]]:
		Game.equip[pair[1]] = {"id": pair[0], "n": 1}
	var accs := ["iron_plate", "current_anklet", "fleeting_charm", "swifterfin_band", "grouper_egg"]
	for i in accs.size():
		Game.equip["acc%d" % (i + 1)] = {"id": accs[i], "n": 1}
	Game.equip["potion"] = {"id": "fish_juice", "n": 20}
	Game.vital = 5
	Game._apply_curse()
	Game.life = Game.max_life
	Game.life_changed.emit()
	Game.tide_max = Game.TIDE_CAP
	Game.tide = float(Game.tide_max)
	Game.world_minutes = 12.0 * 60.0
	Game.select(0)
	Game.inventory_changed.emit()
	Game.stats_changed.emit()


func _summon_voltwing() -> void:
	var d: Dictionary = Game.creatures.get("voltwing", {})
	if d.is_empty():
		return
	voltwing = Node2D.new()
	voltwing.set_script(load("res://scripts/voltwing.gd"))
	creature_root.add_child(voltwing)
	voltwing.setup(self, d, player.global_position + Vector2(rng.randf_range(-60, 60), -150), rng.randi())
	_shake = 0.6
	Game.start_boss(str(d.get("title", "Voltwing")), int(d.hp))
	Game.message("Voltwing has awoken!", Color(1.0, 0.95, 0.4))


# =================================================================== later bosses (one shared slot)
## The Narwhal King, the Reef Colossus and the S.E.A.P. use `big_boss`: summon_big(id, at) makes
## the node (script from BIG_SCRIPTS, def from Game.creatures[id]), big_boss_defeated rolls its
## drops, end_big_boss sends it away (died, too far, saved).
const BIG_SCRIPTS := {"narwhal_king": "res://scripts/narwhal_king.gd", "reef_colossus": "res://scripts/reef_colossus.gd",
		"seap": "res://scripts/seap.gd"}
var big_boss: Node2D = null


func summon_big(id: String, at: Vector2) -> void:
	if is_instance_valid(big_boss) or is_instance_valid(voltwing) or goliath_up() or is_instance_valid(swarm) \
			or not Game.boss.is_empty():
		return
	var d: Dictionary = Game.creatures.get(id, {})
	if d.is_empty() or not BIG_SCRIPTS.has(id):
		return
	big_boss = Node2D.new()
	big_boss.set_script(load(BIG_SCRIPTS[id]))
	creature_root.add_child(big_boss)
	big_boss.setup(self, d, at, rng.randi())
	_shake = 0.6
	Game.start_boss(str(d.get("title", id)), int(d.hp))
	Game.message(str(d.get("title", id)) + " has awoken!", Color(0.8, 0.95, 1.0))


func big_boss_defeated(b: Node2D) -> void:
	if str(b.def.get("name", "")) != "seap":             # (a machine: no blood)
		bleed_from(b, 40.0)
	roll_drops(b.def.get("drops", []), b.global_position)
	var one: Array = b.def.get("drop_one", [])
	if not one.is_empty():
		spawn_drop(b.global_position, str(one[randi() % one.size()]), 1)
	for e in b.def.get("chance_drops", []):              # [id, chance, n]: independent extra rolls
		if randf() < float(e[1]):
			spawn_drop(b.global_position, str(e[0]), int(e[2]))
	big_boss = null
	Game.end_boss()
	_lab_lit(false)
	Game.message(str(b.def.get("title", "The boss")) + " has been defeated!", Color(1.0, 0.95, 0.5))
	if has_method("_after_boss"):
		call("_after_boss")


func end_big_boss() -> void:
	if not is_instance_valid(big_boss):
		big_boss = null
		return
	dust.puff(big_boss.global_position, Vector2(0, -10), Color(0.8, 0.95, 1.0), 12)
	big_boss.leave()
	big_boss = null
	Game.end_boss()


func voltwing_defeated(v: Node2D) -> void:
	bleed_from(v, 34.0)
	roll_drops(v.def.get("drops", []), v.global_position)
	var one: Array = v.def.get("drop_one", [])          # exactly one of these, each as likely
	if not one.is_empty():
		spawn_drop(v.global_position, str(one[randi() % one.size()]), 1)   # truly random (not the world seed)
	for e in v.def.get("chance_drops", []):              # [id, chance, n]: independent extra rolls
		if randf() < float(e[1]):
			spawn_drop(v.global_position, str(e[0]), int(e[2]))
	voltwing = null
	Game.end_boss()
	Game.message("Voltwing has been defeated!", Color(0.7, 0.95, 1.0))


## The fight is abandoned (you died, swam off, or the world is saved).
func end_voltwing() -> void:
	if not is_instance_valid(voltwing):
		voltwing = null
		return
	dust.puff(voltwing.global_position, Vector2(0, -10), Color(0.7, 0.95, 1.0), 12)
	voltwing.leave()
	voltwing = null
	Game.end_boss()


## The swarm burst (the drop is already out): the bar goes.
func swarm_defeated() -> void:
	swarm = null
	Game.end_boss()


## Fight abandoned (you died or swam off): the swarm melts away.
func end_swarm() -> void:
	if not is_instance_valid(swarm):
		return
	dust.puff(swarm.global_position, Vector2(0, -8), Color(0.8, 0.85, 1.0), 16)
	swarm.queue_free()
	swarm = null
	Game.end_boss()


func _tick_swarm() -> void:
	if is_instance_valid(swarm) and player.global_position.distance_to(swarm.global_position) > SWARM_LEASH * TILE:
		end_swarm()


# =================================================================== spawn director
## Creatures only live around the player. The table (data/spawns.txt) lists, per zone (a
## biome's surface "reef", or its underground "reef.under"), what can appear, how many, where,
## how rare, its points (1-4) and class (hostile / passive). Each check the director:
##   1. removes director creatures more than `despawn` tiles away,
##   2. thins out crowded density squares (extras out of sight are removed),
##   3. adds up to `per_check` creatures / packs from the player's zone, in a ring
##      `spawn_near`..`spawn_far` tiles out, while their class's points stay under its cap
##      and the density square they'd land in stays under `density_cap`.
## Creatures also push apart (_separate) so they never sit inside each other.
const SPAWN_FILE := "res://data/spawns.txt"
const UNDER_HABS := ["under", "under_open", "burrow", "coral_spot", "veg", "infest", "moss_lair", "bone_cave", "worm_nest",
	"dark_floor", "dark_open"]
const SPAWN_DEFAULTS := {"interval": 1.0, "per_check": 2.0, "start_fill": 12.0, "spawn_near": 24.0, "spawn_far": 50.0,
	"despawn": 75.0, "cap_radius": 55.0, "hostile_cap": 22.0, "passive_cap": 30.0, "density_cell": 10.0,
	"density_cap": 7.0, "separation": 1.0, "dolphin_pods": 1.0, "night_hostile": 1.5, "night_passive": 0.3,
	"night_wrecks_hostile": 1.25, "night_wrecks_notice": 1.2, "defensive_cap": 24.0, "night_defensive": 1.0}
const UNDER_PICK := {"drowned": ["drowned_cutlass", "drowned_cutlass", "drowned_musket"]}
const UNDER_CRABS := ["rock_crab_orange", "rock_crab_orange", "rock_crab_orange", "rock_crab_red", "rock_crab_red",
	"rock_crab_pebble", "rock_crab_pebble", "rock_crab_purple", "rock_crab_purple", "rock_crab_hermit", "rock_crab_large"]
const UNDER_BOX := {"greenland_shark": Vector2(66, 14), "greenland_shark_young": Vector2(30, 7), "wolffish": Vector2(18, 6),
	"moss_monster": Vector2(12, 6), "kelp_bass": Vector2(10, 5), "grouper": Vector2(20, 10),
	"frilled_shark": Vector2(24, 8), "deep_angler": Vector2(14, 10), "gulper_eel": Vector2(16, 6),
	"mantis_shrimp": Vector2(18, 6), "lead_grey_shark": Vector2(20, 5)}   # room needed to spawn
const FLOOR_WALKERS := ["blue_ringed_octopus", "mantis_shrimp", "crab", "urchin", "reef_snail", "sea_cucumber", "arctic_anemone", "ghost_louse"]
const NO_PUSH_AI := ["anchor", "moray", "sand_worm", "swarm", "school", "traverse", "urchin"]   # rooted / fixed / not crowding
var spawn_cfg := {}
var spawn_lists := {}             # zone -> [{name, max, hab, chance, pts, cls}]
var niche_targets := {}           # zone -> niche -> [day, night] (spawns.txt [<zone>.niches]); *_cap keys = budget overrides
const ECO_CLASSES := ["hostile", "defensive", "passive"]
var _dir_t := 0.0
var _sep_t := 0.0
var _grid := {}                   # density square -> points (rebuilt each check)
var scan := {"hostile": 0, "passive": 0}   # Fish Scanner counts (Game.scan mirrors it)
var _scan_t := 0.0


func _load_spawns() -> void:
	spawn_cfg = SPAWN_DEFAULTS.duplicate()
	spawn_lists = {}
	niche_targets = {}
	var f := FileAccess.open(SPAWN_FILE, FileAccess.READ)
	if f == null:
		push_error("spawn table missing: " + SPAWN_FILE)
		return
	var sec := ""
	while not f.eof_reached():
		var line := f.get_line()
		var h := line.find("#")
		if h >= 0:
			line = line.substr(0, h)
		line = line.replace("\t", " ").strip_edges()
		if line == "":
			continue
		if line.begins_with("["):
			sec = line.trim_prefix("[").trim_suffix("]").strip_edges()
			if sec.ends_with(".niches"):
				niche_targets[sec.trim_suffix(".niches")] = {}
			elif sec != "settings":
				spawn_lists[sec] = []
			continue
		var parts := line.split(" ", false)
		if sec.ends_with(".niches") and parts.size() >= 2:   # niche  day  [night]
			niche_targets[sec.trim_suffix(".niches")][parts[0]] = [float(parts[1]), float(parts[2] if parts.size() >= 3 else parts[1])]
		elif sec == "settings" and parts.size() >= 2:
			spawn_cfg[parts[0]] = float(parts[1])
		elif sec != "" and parts.size() >= 6:
			var when := parts[6].to_lower() if parts.size() >= 7 else "any"
			spawn_lists[sec].append({"name": parts[0], "max": int(parts[1]), "hab": parts[2], "chance": float(parts[3]),
				"pts": clampi(int(parts[4]), 0, 4), "cls": "hostile" if parts[5].to_lower() == "hostile" else "passive",
				"when": when if when in ["day", "night"] else "any",
				"after": parts[7].to_lower() if parts.size() >= 8 else ""})


func _cfg(k: String) -> float:
	return float(spawn_cfg.get(k, SPAWN_DEFAULTS.get(k, 0.0)))


## The zone at p: the biome there, plus ".under" when down in its underground caves.
func zone_at(p: Vector2) -> String:
	if surface.is_empty():
		return biome                                      # (still building)
	if in_dark_area(p):
		return "dark"
	var ci := _chunk_of(p.x)
	var b: String = LAYOUT[ci] if full else biome
	var cx := clampi(int(p.x / TILE), 0, W - 1)
	return b + (".under" if p.y / TILE >= surface[cx] + CAVE_TOP - 12 else "")


func _pts(c: Node) -> int:
	if c.has_meta("pts"):
		return int(c.get_meta("pts"))
	return int(c.def.get("eco_pts", 1)) if c.get("def") != null else 0


## Threat class (art/creatures/niches.py): hostile / defensive (fights back when hit) / passive / none.
func _cls(c: Node) -> String:
	if c.has_meta("cls"):
		return str(c.get_meta("cls"))
	if c.get("def") == null:
		return "none"
	return str(c.def.get("eco_class", "hostile" if str(c.def.get("disposition", "")) == "hostile" else "passive"))


## A spawn line's representative creature def (cached on the line).
func _ln_def(ln: Dictionary) -> Dictionary:
	if not ln.has("def"):
		_ln_eco(ln)
	return ln.def


## A spawn line's niche / threat class / points, from the creature it makes (cached on the line).
func _ln_eco(ln: Dictionary) -> Dictionary:
	if ln.has("eco"):
		return ln.eco
	var n: String = ln.name
	var d: Dictionary = {}
	if n == "crab":
		d = Game.creatures.get(UNDER_CRABS[0], {})
	elif UNDER_PICK.has(n):
		d = Game.creatures.get(UNDER_PICK[n][0], {})
	elif Game.creatures.has(n):
		d = Game.creatures[n]
	else:
		for k in Game.creatures:
			if str(Game.creatures[k].get("group", "")) == n:
				d = Game.creatures[k]
				break
	ln["def"] = d
	ln["eco"] = {"niche": str(d.get("niche", "none")), "cls": str(d.get("eco_class", ln.cls)), "pts": int(d.get("eco_pts", ln.pts))}
	return ln.eco


## This zone's niche targets now (day or night column; frenzy / god spawn rate scale them).
func niche_goal(zone: String, night: bool) -> Dictionary:
	var out := {}
	var t: Dictionary = niche_targets.get(zone, {})
	for k in t:
		if not str(k).ends_with("_cap"):
			out[k] = t[k][1 if night else 0] * _frenzy()
	return out


## The threat budget of a class in a zone (settings, or a `<class>_cap day night` line in its niche table).
func eco_cap(zone: String, cls: String, night: bool) -> float:
	var t: Dictionary = niche_targets.get(zone, {})
	var cap := 0.0
	if t.has(cls + "_cap"):
		cap = t[cls + "_cap"][1 if night else 0]
	else:
		cap = _cfg(cls + "_cap")
		if night:
			cap *= _cfg("night_" + cls)
	if night and zone == "wrecks" and cls == "hostile":
		cap *= _cfg("night_wrecks_hostile")
	return cap * _frenzy()


## What lives round p: groups per niche (a shoal / clump / colony of one niche counts once: each member
## weighs meta eco_w = 1 / its group's size) and threat points per class (within cap_radius). Cached per
## frame and topped up by _note_made, so a burst of spawns in one frame (the start fill) sees itself.
var _cen := {}
var _cen_f := -1


func eco_census(pp: Vector2) -> Dictionary:
	if _cen_f == Engine.get_process_frames() and not _cen.is_empty():
		return _cen
	var niche := {}
	var used := {"hostile": 0, "defensive": 0, "passive": 0, "none": 0}
	var r := _cfg("cap_radius") * TILE
	for c in Game.live_creatures():
		if not is_instance_valid(c) or c.get("def") == null or c.has_meta("leaving") or c.has_meta("pelagic"):
			continue                                      # blue water creatures run on their own (pelagic.gd)
		if c.global_position.distance_to(pp) >= r:
			continue
		var n := str(c.def.get("niche", "none"))
		niche[n] = float(niche.get(n, 0.0)) + float(c.get_meta("eco_w", 1.0))
		var k := _cls(c)
		used[k if used.has(k) else "none"] += _pts(c)
	_cen = {"niche": niche, "used": used}
	_cen_f = Engine.get_process_frames()
	return _cen


## Visit times (Living Ocean part 6): seconds a group stays before it swims off (fades out), by niche;
## crustaceans / bottom dwellers / critters stay until they are far away. Rolled once per group.
const STAY := {"fish": [120, 180], "small": [120, 180], "shoal": [120, 180], "hunter": [150, 300],
	"shark": [90, 180], "giant": [120, 240], "jelly": [120, 240]}
const STUCK_TIME := 6.0          # seconds without moving STUCK_PX = stuck (swimmers only): it leaves
const STUCK_PX := 4.0
const STILL_AI := ["anchor", "ambush", "territorial", "bottom", "moray", "hide", "latch", "hover", "nester",
	"crawler", "cling", "urchin", "sand_worm", "ambusher", "giant_hermit"]   # these sit still on purpose
var _eco_clock := 0.0
var _grp_n := 0
var eco_stats := {"stay": 0, "stuck": 0, "over": 0, "school_left": 0, "school_back": 0}   # eco watch world readout


## A new wander area for a school coming back: the same chunk (so the same biome), the same kind of
## water (its height over the seabed, or open cave water), out of view. Rect2() = try again later.
func _reseat_rect(sc: Node2D) -> Rect2:
	var span: Vector2 = (sc.area as Rect2).size
	var ci := _chunk_of(float(sc.home_x))
	var x0 := ci * CHUNK if full else 0
	var x1 := x0 + (CHUNK if full else W) - 1
	for t in 12:
		var c := Vector2.INF
		if sc.under:
			var cells: Array = _cells_all[ci].get("under_open", []) if ci < _cells_all.size() else []
			if cells.is_empty():
				return Rect2()
			c = Vector2(cells[rng.randi() % cells.size()]) * TILE + Vector2(4, 4)
		else:
			var x := rng.randi_range(x0 + 8, x1 - 8)
			c = Vector2(x * TILE + 4, (float(surface[x]) - float(sc.h_up)) * TILE)
			if not ceil_y.is_empty():
				c.y = maxf(c.y, float(ceil_y[x] + 3) * TILE)
		if _in_view(c, 96.0) or not box_free(c, Vector2(6, 4)) or in_dark(Vector2i((c / TILE).floor())):
			continue
		return Rect2(c - span * Vector2(0.5, 0.3), span)
	return Rect2()


## The species of the school arriving in a departed one's place: any school kind living in the same
## chunk and the same kind of water (caves / open water) and the same hours (day / night / any), so a
## shattered or departed school makes way for another, often different, one.
func _next_school(sc: Node2D) -> Dictionary:
	var ci := _chunk_of(float(sc.home_x))
	var when := str(sc.def.get("when", "any"))
	var pool: Array = []
	for o in fish_root.get_children():
		if o == sc or not o.has_method("is_away") or o.get("under") != sc.under or o.get("pelagic") != null:
			continue
		if _chunk_of(float(o.home_x)) != ci or str(o.def.get("when", "any")) != when:
			continue
		if not str(o.def.name) in pool:
			pool.append(str(o.def.name))
	if pool.is_empty():
		return sc.def
	return Game.creatures.get(pool[rng.randi() % pool.size()], sc.def)


func _stay_of(niche: String) -> float:
	if not STAY.has(niche):
		return 0.0
	return rng.randf_range(float(STAY[niche][0]), float(STAY[niche][1]))


## The cycle, once a director check: groups past their visit time leave, swimmers stuck in one
## place leave, and a niche well over its target sends its furthest group away (out of view first).
var _eco_log := false


func _eco_cycle(dt: float) -> void:
	_eco_clock += dt
	var pp := player.global_position
	for sc in fish_root.get_children():                   # schools that left come back full, somewhere unseen
		if sc.has_method("is_away") and sc.is_away() and _eco_clock > float(sc.back_at):
			var r := _reseat_rect(sc)
			if r != Rect2():
				var nd := _next_school(sc)
				eco_stats.school_back += 1
				print("ECO school back: %s -> %s" % [sc.def.name, nd.name]) if _eco_log else null
				sc.reseat(r, nd)
	var zone := zone_at(pp)
	var goal := niche_goal(zone, Game.is_night())
	var done := {}
	var groups := {}
	for c in Game.live_creatures():
		if not is_instance_valid(c) or not c.has_meta("dir") or c.has_meta("leaving") or c.get("def") == null:
			continue
		var g := int(c.get_meta("grp", 0))
		if not groups.has(g):
			groups[g] = []
		groups[g].append(c)
		if c.has_meta("stay") and _eco_clock - float(c.get_meta("born", 0.0)) > float(c.get_meta("stay")):
			done[g] = true
		# stuck: a swimmer that hasn't moved for STUCK_TIME (wedged in rock, pinned on a corner)
		if not (str(c.def.get("ai", "")) in STILL_AI) and not c.def.get("bottom", false) and c.get("mother") == null:
			var last: Vector2 = c.get_meta("eco_at", Vector2.INF)
			var running: bool = c.visible and c.can_process()   # frozen off screen (_cull) doesn't count as stuck
			if not running or last == Vector2.INF or c.global_position.distance_to(last) > STUCK_PX:
				c.set_meta("eco_at", c.global_position)
				c.set_meta("eco_still", 0.0)
			else:
				var st := float(c.get_meta("eco_still", 0.0)) + dt
				c.set_meta("eco_still", st)
				if c.has_meta("hunting") and st > 3.0 and is_instance_valid(hunt):
					hunt.give_up(c)                       # can't reach its prey: forget it, not the visit
					c.set_meta("eco_still", 0.0)
				elif st > STUCK_TIME * (2.5 if str(c.def.get("niche", "")) == "jelly" else 1.0) and _may_leave(c):
					eco_stats.stuck += 1
					if _eco_log:
						print("ECO stuck: %s at %s" % [c.def.name, str(Vector2i(c.global_position / TILE))])
					leave(c)
	for g in done:
		if groups[g].all(func(m): return _may_leave(m)):
			for m in groups[g]:
				leave(m)
				eco_stats.stay += 1
			groups.erase(g)
	var cen := eco_census(pp)
	for n in goal:
		if float(cen.niche.get(n, 0.0)) < float(goal[n]) + 1.0:
			continue
		var best := -1
		var bd := -1.0
		for g in groups:                                    # the furthest group of that niche, out of view first
			var m: Node2D = groups[g][0]
			if not is_instance_valid(m) or str(m.def.get("niche", "")) != n:
				continue
			var d := m.global_position.distance_to(pp) + (0.0 if _in_view(m.global_position, 32.0) else 10000.0)
			if d > bd and groups[g].all(func(x): return _may_leave(x)):
				bd = d
				best = g
		if best >= 0:
			for m in groups[best]:
				leave(m)
				eco_stats.over += 1
			groups.erase(best)
			_cen_f = -1


## After a spawn: weigh the new group's members (one group = 1 per niche) and add them to the census.
var _made_now: Array = []


func _note_made() -> void:
	if _made_now.is_empty():
		return
	_grp_n += 1                                         # one group: they arrived together, they leave together
	var stay := _stay_of(str(_made_now[0].def.get("niche", "none")))
	var per := {}
	for c in _made_now:
		var n := str(c.def.get("niche", "none"))
		per[n] = int(per.get(n, 0)) + 1
	for c in _made_now:
		var n := str(c.def.get("niche", "none"))
		c.set_meta("eco_w", 1.0 / float(per[n]))
		if n in CAVE_FLOOR_NICHES and zone_at(c.global_position).ends_with(".under"):
			c.set_meta("cave_floor", true)
		c.set_meta("grp", _grp_n)
		c.set_meta("born", _eco_clock)
		if stay > 0.0:
			c.set_meta("stay", stay)
		if _cen_f == Engine.get_process_frames() and not _cen.is_empty():
			_cen.niche[n] = float(_cen.niche.get(n, 0.0)) + 1.0 / float(per[n])
			var k := _cls(c)
			_cen.used[k if _cen.used.has(k) else "none"] += _pts(c)
	_made_now.clear()


func _cell_of(p: Vector2) -> Vector2i:
	var k := _cfg("density_cell") * TILE
	return Vector2i(int(floor(p.x / k)), int(floor(p.y / k)))


## Boss fights clear the stage. When a fight starts every creature near you (not the boss and
## its parts, the merfolk boy or allies) stops what it's doing and swims away up and out; it is
## removed once out of view, and any still left after CLEAR_MAX s fades out where it is. Fish
## schools fade (fish_school.on_shift). Nothing spawns while a boss is up (_try_spawn,
## the director's caps). Also the catch-all leash: BOSS_FAR tiles from the boss ends any fight.
const CLEAR_MAX := 10.0
const CLEAR_R := 60.0                    # tiles round you that are cleared
const BOSS_FAR := 400.0
var _fleeing: Array = []                 # {n, v, t}
var _boss_was := false


func _tick_boss_clear(delta: float) -> void:
	var on := not Game.boss.is_empty()
	if on and not _boss_was:
		_clear_for_boss()
	_boss_was = on
	if on:
		var b := _boss_node()
		if b != null and b.global_position.distance_to(player.global_position) > BOSS_FAR * TILE:
			end_swarm()
			end_goliath()
			end_voltwing()
			end_big_boss()
			end_boss()
	for f in _fleeing:
		var n: Node2D = f.n
		if not is_instance_valid(n):
			f.t = INF
			continue
		f.t += delta
		f.v = f.v.move_toward(f.v.normalized() * 150.0, 120.0 * delta)
		n.global_position += f.v * delta
		var gone: bool = f.t > CLEAR_MAX or (f.t > 0.4 and not _in_view(n.global_position, 40.0))
		if f.t > CLEAR_MAX - 0.6:
			n.modulate.a = clampf((CLEAR_MAX - f.t) / 0.6, 0.0, 1.0)
		if gone:
			if n.has_meta("dir"):
				_release(n)
			else:
				n.remove_from_group("creatures")
				n.queue_free()
			f.t = INF
	_fleeing = _fleeing.filter(func(f): return f.t != INF)


## The node of the fight in progress (for the BOSS_FAR leash).
func _boss_node() -> Node2D:
	if is_instance_valid(swarm):
		return swarm
	if is_instance_valid(goliath):
		return goliath
	if is_instance_valid(voltwing):
		return voltwing
	if is_instance_valid(big_boss):
		return big_boss
	if not boss_ev.is_empty() and is_instance_valid(boss_ev.get("boss")):
		return boss_ev.boss
	return null


func _clear_for_boss() -> void:
	var pp := player.global_position
	for c in Game.live_creatures():
		if not is_instance_valid(c) or c == swarm or c == goliath or c.has_method("is_boss") or c.has_method("is_swarm"):
			continue
		if c.is_in_group("npcs") or c.is_in_group("crab_knights") or c.get("def") == null:
			continue
		var ai := str(c.def.get("ai", ""))
		if ai in ["boss_crab", "crab_knight", "dead_swarm_unit", "school", "swarm"]:
			continue
		if c.global_position.distance_to(pp) > CLEAR_R * TILE:
			continue
		c.process_mode = Node.PROCESS_MODE_DISABLED   # its AI stops: it just leaves
		c.remove_from_group("creatures")              # no longer a target or a threat
		var side := signf(c.global_position.x - pp.x)
		if side == 0.0:
			side = 1.0
		var v := Vector2(side * 0.6, -1.0).normalized() * 40.0   # up and away from you
		c.set_meta("fleeing", true)
		_fleeing.append({"n": c, "v": v, "t": 0.0})


# ------------------------------------------------------------------ fading in and out (Living Ocean part 2)
## Creatures fade in when they spawn (spawn_creature) and fade out when they leave in view
## (`leave`: off screen they just go). A leaving creature is out of the "creatures" group at
## once (no longer a target or a threat; hurt_player ignores it) and swims on while it fades.
const FADE_IN := 0.8
const FADE_OUT := 1.0
var _fading := {}                        # node -> +1 (in) / -1 (out)


func fade_in(c: Node2D) -> void:
	c.modulate.a = 0.0
	_fading[c] = 1


## Make a creature leave: fades out where you can see it, gone at once where you can't.
func leave(c: Node2D) -> void:
	if not is_instance_valid(c) or c.has_meta("leaving"):
		return
	if not _in_view(c.global_position, 32.0):
		_gone(c)
		return
	c.set_meta("leaving", true)
	c.remove_from_group("creatures")
	_fading[c] = -1


## A creature may leave now unless it is a hostile close enough to be after you.
func _may_leave(c: Node2D) -> bool:
	if c.get("anger") != null and float(c.anger) > 0.0:
		return false                                      # fighting back: it stays until it calms down
	if c.get("def") == null or str(c.def.get("disposition", "")) != "hostile":
		return true
	return c.global_position.distance_to(player.global_position) > _notice_of(c) * Game.lure_k() + 16.0


func _gone(c: Node2D) -> void:
	_fading.erase(c)
	if hunt:
		hunt.forget(c)
	if c.has_meta("dir"):
		_release(c)
	else:
		c.remove_from_group("creatures")
		c.queue_free()


func _tick_fades(delta: float) -> void:
	for c in _fading.keys():
		if not is_instance_valid(c) or c.is_queued_for_deletion() or c.has_meta("fleeing"):
			_fading.erase(c)
			continue
		if int(_fading[c]) > 0:
			c.modulate.a = minf(1.0, c.modulate.a + delta / FADE_IN)
			if c.modulate.a >= 1.0:
				_fading.erase(c)
		else:
			c.modulate.a = maxf(0.0, c.modulate.a - delta / FADE_OUT)
			if c.modulate.a <= 0.0:
				_gone(c)


## Remove a creature the director made (it's far away / crowded): it frees its slot.
func _release(c: Node2D) -> void:
	if hunt:
		hunt.forget(c)
	var key: String = c.get_meta("spawn_key", "")
	_alive[key] = maxi(0, int(_alive.get(key, 1)) - 1)
	_tokens.erase(c)
	c.remove_from_group("creatures")
	c.queue_free()


func _director_tick(delta: float) -> void:
	# the Wrecks surface by night: hostiles there notice you from further (Game.lure_k)
	Game.zone_aggro = _cfg("night_wrecks_notice") if Game.is_night() and zone_at(player.global_position) == "wrecks" else 1.0
	if _tank != "":
		return                                        # the creature tank: only what you put in it
	_separate(delta)
	_scan_tick(delta)
	_dir_t -= delta
	if _dir_t > 0.0:
		return
	_dir_t = _cfg("interval") / (Game.spawn_rate if Game.god() else 1.0)
	_eco_cycle(_cfg("interval"))
	var pp := player.global_position
	var far := _cfg("despawn") * TILE
	_grid.clear()
	var crowd := {}
	for c in Game.live_creatures():
		if not c.has_meta("dir"):
			continue
		if c.global_position.distance_to(pp) > far:
			_release(c)
			continue
		if c.has_meta("leaving"):
			continue                                      # already fading out
		var when: String = c.get_meta("when", "any")      # nightfall / daybreak: the other shift leaves (fading if seen)
		if when != "any" and (when == "night") != Game.is_night() and _may_leave(c):
			leave(c)
			continue
		var g := _cell_of(c.global_position)
		_grid[g] = int(_grid.get(g, 0)) + _pts(c)
		if not crowd.has(g):
			crowd[g] = []
		crowd[g].append(c)
	var cap := int(_cfg("density_cap") * _frenzy())
	for g in crowd:                                          # thin crowded squares (out of sight only)
		if int(_grid[g]) <= cap:
			continue
		var list: Array = crowd[g]
		list.sort_custom(func(a, b): return a.global_position.distance_to(pp) > b.global_position.distance_to(pp))
		for c in list:
			if int(_grid[g]) <= cap or c.global_position.distance_to(pp) < 200.0:
				break
			_grid[g] = int(_grid[g]) - _pts(c)
			_release(c)
	_declutter(pp)
	for i in int(_cfg("per_check") * (Game.spawn_rate if Game.god() else 1.0)):
		_try_spawn(false)


## Head count crowding (the point-based density cap above lets passive floor life pile up: crabs, urchins,
## snails, starfish weigh 0): a CROWD_CELL square holds at most CROWD_MAX creatures (a spawn group counts
## once, calves never). Out of view the extras are released (the spawner puts life back elsewhere); in
## view one at a time fades off, only once a square is badly stuffed.
const CROWD_CELL := 6              # tiles
const CROWD_MAX := 3
const CROWD_SEEN := 5              # in view: only past this many
const SPAWN_GAP := 40.0            # px: a new spawn needs fewer than SPAWN_GAP_N creatures this close
const SPAWN_GAP_N := 2


func _crowd_key(c: Node2D) -> Variant:
	if c.get("mother") != null or c.has_meta("pelagic") or c.is_in_group("npcs") or c.has_meta("tank") \
			or c.has_meta("leaving") or c.has_method("is_boss"):
		return null
	if c.has_meta("cave_floor"):
		return null                                    # crabs / urchins in the caves: thick on purpose
	return c.get_meta("grp") if c.has_meta("grp") else c.get_instance_id()


const CAVE_FLOOR_NICHES := ["crust", "bottom"]
const CAVE_FLOOR_GAP := 14.0       # px: cave floor life keeps only this much from its own kind


func _floor_near(p: Vector2, r: float) -> int:
	var n := 0
	for c in Game.live_creatures():
		if is_instance_valid(c) and c.has_meta("cave_floor") and c.global_position.distance_squared_to(p) < r * r:
			n += 1
	return n


func _heads_near(p: Vector2, r: float) -> int:
	var seen := {}
	for c in Game.live_creatures():
		if is_instance_valid(c) and c.global_position.distance_squared_to(p) < r * r:
			var k = _crowd_key(c)
			if k != null:
				seen[k] = true
	return seen.size()


func _declutter(pp: Vector2) -> void:
	var cell := float(CROWD_CELL * TILE)
	var sq := {}                                       # square -> {group key -> [creatures]}
	for c in Game.live_creatures():
		if not is_instance_valid(c) or not c.has_meta("dir") or c.global_position.distance_to(pp) > 520.0:
			continue
		var k = _crowd_key(c)
		if k == null:
			continue
		var g := Vector2i(int(floor(c.global_position.x / cell)), int(floor(c.global_position.y / cell)))
		if not sq.has(g):
			sq[g] = {}
		if not sq[g].has(k):
			sq[g][k] = []
		sq[g][k].append(c)
	var faded := false
	for g in sq:
		var groups: Array = sq[g].values()
		if groups.size() <= CROWD_MAX:
			continue
		groups.sort_custom(func(a, b): return _seen_k(a) < _seen_k(b))   # out of view first
		var extra := groups.size() - CROWD_MAX
		for grp in groups:
			if extra <= 0:
				break
			var seen := _seen_k(grp) > 0
			if seen:
				if faded or groups.size() <= CROWD_SEEN or not _may_leave(grp[0]):
					continue
				faded = true
				for c in grp:
					leave(c)
			else:
				for c in grp:
					_release(c)
			extra -= 1
			eco_stats["crowd"] = int(eco_stats.get("crowd", 0)) + 1


func _seen_k(grp: Array) -> int:
	for c in grp:
		if is_instance_valid(c) and _in_view(c.global_position):
			return 1
	return 0


## Frenzy (Frenzying Potion, a debuff): +50% spawn caps, line maximums and crowding allowance.
func _frenzy() -> float:
	return (FRENZY_K if Game.buffs.has("frenzy") else 1.0) * (Game.spawn_rate if Game.god() else 1.0)


const FRENZY_K := 1.5


## Fill the area round the player at the start (closer ring, several checks).
func _director_start() -> void:
	_grid.clear()
	for i in int(_cfg("start_fill")):
		_try_spawn(true)
		_try_spawn(true)


## True when p is on screen (plus a margin in px).
func _in_view(p: Vector2, margin := 0.0) -> bool:
	var half := get_viewport_rect().size * 0.5 + Vector2(margin, margin)
	var c := cam.get_screen_center_position()
	return absf(p.x - c.x) < half.x and absf(p.y - c.y) < half.y


func _cap_usage(pp: Vector2) -> Dictionary:
	return eco_census(pp).used


## Hard ceiling on live creatures, whatever the caps and night multipliers say (phones lower).
const MAX_LIVE := 110
const MAX_LIVE_MOBILE := 80


## Cave floor life (crabs, urchins in the caves: meta cave_floor) counts a third: it sits still and is
## frozen off screen, so the caves can be thick with it without crowding everything else out.
func too_many() -> bool:
	var n := 0.0
	for c in Game.live_creatures():
		n += CAVE_FLOOR_W if is_instance_valid(c) and c.has_meta("cave_floor") else 1.0
	return n >= (MAX_LIVE_MOBILE if OS.has_feature("mobile") or _perf != "" else MAX_LIVE)
const CAVE_FLOOR_W := 0.34


func _try_spawn(initial: bool) -> void:
	var pp := player.global_position
	if boss_calm(pp) or not Game.boss.is_empty() or too_many():
		return
	var zone := zone_at(pp)
	var night := Game.is_night()
	var list: Array = []
	for ln in spawn_lists.get(zone, []) + (spawn_lists.get("night", []) if not zone.ends_with(".under") and zone != "dark" else []):
		if ln.get("after", "") == "goliath" and not clams_on:   # 8th column: only once the Dark Goliath has fallen
			continue
		if ln.when == "any" or (ln.when == "night") == night:
			list.append(ln)
	if list.is_empty():
		return
	if niche_targets.has(zone):
		_try_niche(list, zone, night, initial)
		return
	var used := _cap_usage(pp)
	var order := range(list.size())
	for i in range(order.size() - 1, 0, -1):                # shuffle: no line always goes first
		var j := rng.randi() % (i + 1)
		var t = order[i]
		order[i] = order[j]
		order[j] = t
	for idx in order:
		var ln: Dictionary = list[idx]
		var rush: bool = manta_rush > 0 and ln.name == "manta_ray"   # just after the first Goliath: mantas everywhere
		if rng.randf() > float(ln.chance) * (MANTA_RUSH_K if rush else 1.0):
			continue
		var key: String = zone + ":" + str(ln.name)
		var wild: bool = night and zone == "wrecks" and ln.cls == "hostile"   # the Wrecks by night: even more
		var most := int(ceil(float(ln.max) * _cfg("night_wrecks_hostile"))) if wild else int(ln.max)
		most = int(ceil(most * _frenzy()))
		if rush:
			most *= 3
		if int(_alive.get(key, 0)) >= most:
			continue
		var cap := _cfg("hostile_cap") if ln.cls == "hostile" else _cfg("passive_cap")
		if night:                                           # night: +50% hostile, -70% passive
			cap *= _cfg("night_hostile") if ln.cls == "hostile" else _cfg("night_passive")
		if wild:
			cap *= _cfg("night_wrecks_hostile")
		cap *= _frenzy()
		if used[ln.cls] + int(ln.pts) > cap:
			continue
		var got := _spawn_line(ln, key, zone, initial)
		if rush and got > 0:
			manta_rush = maxi(0, manta_rush - got)
		if got > 0:
			return


## Height layer (art/creatures/niches.py LAYER): the creature's preferred band of open water at column x,
## as (top y, bottom y) px; Vector2.INF when it has none or y is down in the caves (the cave decides there).
## Kept under the Arctic ice and a little under the world's top.
## Per-biome height layers that replace a species' own (tiles over the seabed): Kelp turtles
## swim high, up near the surface of the forest.
const LAYER_BIOME := {"kelp": {"sea_turtle": [26, 52]}}


func layer_band(d: Dictionary, x: float, y := -INF) -> Vector2:
	if not d.has("layer") or surface.is_empty():
		return Vector2.INF
	var cx := clampi(int(x / TILE), 0, W - 1)
	var lay: Array = LAYER_BIOME.get(_biome_at(cx), {}).get(str(d.get("name", "")), d.layer)
	var sb := float(surface[cx]) * TILE
	if y != -INF and y > sb + TILE:
		return Vector2.INF
	var top := sb - float(lay[1]) * TILE
	var bot := sb - float(lay[0]) * TILE
	var roof := 6.0 * TILE
	if not ceil_y.is_empty():
		roof = maxf(roof, float(ceil_y[cx]) * TILE + 10.0)
	top = maxf(top, roof)
	bot = maxf(bot, top + 8.0)
	return Vector2(top, bot)


## The niche spawner (Living Ocean): fill the niche furthest below its target first (deficit / target,
## a little jitter so close ones take turns), then a species of it by chance (rarity), line max and
## the zone's threat budget for its class. Lines of niches with no target (critters, plankton) are
## always tried now and then. Returns after one successful spawn.
const NICHE_FREE_K := 0.3        # how often the untargeted lines (sand worms ...) get a try


func _try_niche(list: Array, zone: String, night: bool, initial: bool) -> void:
	var census := eco_census(player.global_position)
	var have: Dictionary = census.niche
	var used: Dictionary = census.used
	var goal := niche_goal(zone, night)
	var by := {}
	for ln in list:
		var n: String = _ln_eco(ln).niche
		if not goal.has(n):
			n = "_free"
		if not by.has(n):
			by[n] = []
		by[n].append(ln)
	var order: Array = []
	for n in by:
		var w := 0.0
		if n == "_free":
			w = NICHE_FREE_K * rng.randf()
		else:
			var tg: float = goal[n]
			if tg <= 0.0 or float(have.get(n, 0)) >= tg:
				continue
			w = (tg - float(have.get(n, 0))) / tg + rng.randf() * 0.25
		order.append([w, n])
	order.sort_custom(func(a, b): return a[0] > b[0])
	for o in order:
		var lines: Array = by[o[1]].duplicate()
		for i in range(lines.size() - 1, 0, -1):
			var j := rng.randi() % (i + 1)
			var t = lines[i]
			lines[i] = lines[j]
			lines[j] = t
		for ln in lines:
			var rush: bool = manta_rush > 0 and ln.name == "manta_ray"
			if rng.randf() > float(ln.chance) * (MANTA_RUSH_K if rush else 1.0):
				continue
			var eco := _ln_eco(ln)
			var key: String = zone + ":" + str(ln.name)
			var most := int(ln.max)
			if night and zone == "wrecks" and eco.cls == "hostile":
				most = int(ceil(most * _cfg("night_wrecks_hostile")))
			most = int(ceil(most * _frenzy())) * (3 if rush else 1)
			if int(_alive.get(key, 0)) >= most:
				continue
			if eco.cls in ECO_CLASSES and float(used.get(eco.cls, 0)) + eco.pts > eco_cap(zone, eco.cls, night):
				continue
			var got := _spawn_line(ln, key, zone, initial)
			if rush and got > 0:
				manta_rush = maxi(0, manta_rush - got)
			if got > 0:
				return


## Find a spot for a table line in the ring round the player and make it there.
func _spawn_line(ln: Dictionary, key: String, zone: String, initial: bool) -> int:
	var pp := player.global_position
	var ci := _chunk_of(pp.x)
	var under := zone.ends_with(".under")
	var near := (12.0 if initial else _cfg("spawn_near")) * TILE
	var far := _cfg("spawn_far") * TILE
	var hab: String = ln.hab
	var cells: Array = _cells_all[ci].get(hab, []) if hab in UNDER_HABS else []
	if hab in UNDER_HABS and cells.is_empty():
		return 0
	for t in (120 if hab in UNDER_HABS else 40):           # cave cells span the whole stretch: most miss the ring
		var p: Vector2
		var c := Vector2i(-9999, -9999)
		if hab in UNDER_HABS:
			c = cells[rng.randi() % cells.size()]
			p = Vector2(c) * TILE + Vector2(4, 5)
		else:
			_ctx(ci)
			p = _habitat_point(hab)
			if p != Vector2.INF and h_is_floor(hab):
				p.y += 1.0
			_ctx_end()
			if p == Vector2.INF:
				continue
		var dd := p.distance_to(pp)
		if dd < near or dd > far:
			continue
		if (zone == "dark") != in_dark(Vector2i((p / TILE).floor())):
			continue                                     # Dark Caverns life stays in, everything else out
		if not under and p.distance_to(spawn_point) < 22.0 * TILE:
			continue                                     # home stays safe
		if not (hab in UNDER_HABS) and not h_is_floor(hab):   # open water: inside the creature's height layer
			var band := layer_band(_ln_def(ln), p.x)
			if band != Vector2.INF:
				var q := Vector2(p.x, rng.randf_range(band.x, band.y))
				if box_free(q, Vector2(6, 4)):
					p = q
		if int(_grid.get(_cell_of(p), 0)) + int(_ln_eco(ln).pts) > int(_cfg("density_cap")):
			continue
		if under and str(_ln_def(ln).get("niche", "")) in CAVE_FLOOR_NICHES:
			if _floor_near(p, CAVE_FLOOR_GAP) >= 2:
				continue                                 # cave floor life: thick, just not stacked
		elif _heads_near(p, SPAWN_GAP) >= SPAWN_GAP_N:
			continue                                     # spaced out: not on top of others (corners, walls)
		_made_now.clear()
		var n := _make(ln, key, p, c)
		_note_made()
		if n > 0:
			return n
	return 0


func _spawn_def(what: String, p := Vector2.INF) -> Dictionary:
	if what == "crab" and Game.creatures.has(UNDER_CRABS[0]) and (zone_at(p).ends_with(".under") if p != Vector2.INF else true):
		return Game.creatures[UNDER_CRABS[rng.randi() % UNDER_CRABS.size()]]   # caves: rock crabs; the seabed: crab group
	if what in ["urchin", "urchin_float", "urchin_mini"]:
		var u := _urchin_def(what, _colony_col(p) if p != Vector2.INF else URCHIN_COLS[rng.randi() % URCHIN_COLS.size()])
		if not u.is_empty():
			return u
	if UNDER_PICK.has(what):
		var pl: Array = UNDER_PICK[what]
		return Game.creatures.get(pl[rng.randi() % pl.size()], {})
	if what == "ghost_louse" and Game.creatures.has("ghost_louse"):
		return Game.creatures["ghost_louse_large" if rng.randf() < 0.2 else "ghost_louse"]
	if _species_known(what):
		return _pick_species(what)
	return {}


func _dir_spawn(d: Dictionary, q: Vector2, key: String, ln: Dictionary) -> Node2D:
	var cr := spawn_creature(d, q, key)
	_made_now.append(cr)
	cr.set_meta("dir", true)
	var pts := int(d.get("eco_pts", ln.pts))           # each creature its own threat (babies / young: 0)
	cr.set_meta("pts", pts)
	cr.set_meta("cls", str(d.get("eco_class", ln.cls)))
	cr.set_meta("when", str(ln.get("when", "any")))
	var g := _cell_of(q)
	_grid[g] = int(_grid.get(g, 0)) + pts
	return cr


## Make one table line's creature (or pack / cluster / family) at p. c = the habitat cell
## for underground habitats. Returns how many were made (0 = the spot didn't suit it).
func _make(ln: Dictionary, key: String, p: Vector2, c: Vector2i) -> int:
	var what: String = ln.name
	var cell_ok := c.x > -9999
	if cell_ok:
		if what.ends_with("seahorse"):
			p.y -= 10.0
		elif what == "moss_monster":                        # lurking just above the plants
			p.y -= 8.0
		elif what == "drowned":                             # standing on the floor
			p.y = c.y * TILE + 8 - 11
			if not box_free(p, Vector2(4, 10)):
				return 0
		elif what in ["whitetip", "lead_grey_shark", "tang", "lanternjaw", "moray", "honeycomb_moray"]:
			p.y -= 1.0
		if what in FLOOR_WALKERS and (solid.has(c + Vector2i.LEFT) or solid.has(c + Vector2i.RIGHT)):
			return 0
	if UNDER_BOX.has(what) and not box_free(p, UNDER_BOX[what]):
		return 0
	if solid.has(Vector2i((p / TILE).floor())):
		return 0
	var d := _spawn_def(what, p)
	if d.is_empty():
		return 0
	if _is_big(d) and _big_nearby(p, 150.0):
		return 0                                          # big encounters never stack on top of each other
	var left := int(ln.max) - int(_alive.get(key, 0))
	var n := 1
	if d.has("pack"):
		if left < int(d.pack[0]):
			return 0                                      # no room for a whole pack
		n = clampi(rng.randi_range(int(d.pack[0]), int(d.pack[1])), 1, left)
	var made := 0
	var pack: Array = []
	for j in n:
		var q := p if j == 0 else unstick(p + Vector2(rng.randf_range(-24, 24), rng.randf_range(-10, 10)), Vector2(6, 4))
		var cr := _dir_spawn(d, q, key, ln)
		made += 1
		if d.has("pack"):
			pack.append(cr)
			if "pack" in cr:   # creature.gd group fish have no pack
				cr.pack = pack
			if j == n - 1 and what == "narwhal" and rng.randf() < (ROYAL_CALF if clams_on else ROYAL_CALF * ROYAL_EARLY) \
					and Game.creatures.has("royal_narwhal_calf"):   # a crowned calf: 1 pod in 4 (1 in 8 before the Goliath)
				var rq := unstick(q + Vector2(rng.randf_range(-30, -14), rng.randf_range(-6, 6)), Vector2(6, 4))
				var rc := _dir_spawn(Game.creatures["royal_narwhal_calf"], rq, key, ln)
				pack.append(rc)
				if "pack" in rc:   # creature.gd group fish have no pack
					rc.pack = pack
				made += 1
		if d.has("baby") and Game.creatures.has(str(d.baby)) and rng.randf() < float(d.get("baby_chance", 0.35)):
			var bn: Array = d.get("baby_n", [1, 1])        # turtles: 1-2 babies
			for bi in rng.randi_range(int(bn[0]), int(bn[1])):
				var bq := unstick(q + Vector2(rng.randf_range(-24, -14), rng.randf_range(4, 10)), Vector2(6, 4))
				var bb := _dir_spawn(Game.creatures[str(d.baby)], bq, key, ln)
				bb.mother = cr                           # creature.gd: stays tucked in beside her
				made += 1
		if d.has("brood") and rng.randf() < float(d.get("brood_chance", 1.0)):   # jelly families: smaller ones clump round it
			if pack.is_empty():
				pack.append(cr)
				if "pack" in cr:   # creature.gd group fish have no pack
					cr.pack = pack
			for b in d.brood:
				if not Game.creatures.has(str(b[0])):
					continue
				for k in rng.randi_range(int(b[1]), int(b[2])):
					var jq := unstick(q + Vector2(rng.randf_range(-30, 30), rng.randf_range(-16, 14)), Vector2(6, 5))
					var jc := _dir_spawn(Game.creatures[str(b[0])], jq, key, ln)
					pack.append(jc)
					if "pack" in jc:   # creature.gd group fish have no pack
						jc.pack = pack
					made += 1
		if d.has("calves") and Game.creatures.has(str(d.calf)):
			for k in rng.randi_range(int(d.calves[0]), int(d.calves[1])):
				var cq := unstick(q + Vector2(rng.randf_range(-40, -20), rng.randf_range(4, 16)), Vector2(6, 5))
				var calf := _dir_spawn(Game.creatures[str(d.calf)], cq, key, ln)
				calf.mother = cr
				cr.calves.append(calf)
				made += 1
	if what == "sand_worm" and cell_ok:                     # a nest: the rest of the worms spread over the patch
		var spots := worm_spots(c)
		spots.shuffle()
		var taken: Array = [c.x]
		var want := mini(rng.randi_range(4, 8), left)
		for q in spots:
			if made >= want:
				break
			if taken.any(func(x): return absi(x - q.x) < 2):
				continue
			taken.append(q.x)
			_dir_spawn(d, Vector2(q) * TILE + Vector2(4, 5), key, ln)
			made += 1
	if what == "ghost_louse":                               # an infestation: more crawl about the spot
		for j in rng.randi_range(2, 4):
			var q := p + Vector2(rng.randf_range(-40, 40), rng.randf_range(-16, 8))
			if box_free(q, Vector2(8, 5)):
				_dir_spawn(Game.creatures["ghost_louse_large" if rng.randf() < 0.15 else "ghost_louse"], q, key, ln)
				made += 1
	if what == "urchin_mini":                               # mini urchins grow in clusters of 3-6 on the rocks
		var mc: String = str(d.name).trim_prefix("urchin_mini_")   # one colony: one colour
		for j in mini(rng.randi_range(2, 5), left - made):
			var q := p + Vector2(rng.randf_range(-14, 14), rng.randf_range(-5, 2))
			if box_free(q, Vector2(2, 2)):
				_dir_spawn(_urchin_def("urchin_mini", mc), q, key, ln)
				made += 1
	if what == "urchin":                                    # seabed urchins: a little colony of 2-4, one colour, mixed sizes
		var uc := _urchin_col_of(str(d.name))
		for j in mini(rng.randi_range(1, 3), left - made):
			var q := p + Vector2(rng.randf_range(-22, 22), rng.randf_range(-4, 0))
			if not solid.has(Vector2i((q / TILE).floor())) and box_free(q, Vector2(3, 3)):
				_dir_spawn(_urchin_def("urchin", uc), q, key, ln)   # urchin.gd settles it onto the rock below
				made += 1
	if what == "arctic_anemone" and cell_ok:                # anemones grow in clusters along the floor
		for j in rng.randi_range(2, 5):
			var q: Vector2i = c + Vector2i(rng.randi_range(-5, 5), 0)
			for dy in range(-2, 3):
				var qq := q + Vector2i(0, dy)
				if not solid.has(qq) and solid.has(qq + Vector2i.DOWN):
					_dir_spawn(_pick_species("arctic_anemone"), Vector2(qq) * TILE + Vector2(4, 5), key, ln)
					made += 1
					break
	if what == "grouper" and Game.creatures.has("grouper_young"):
		for j in rng.randi_range(0, 2):
			var q := p + Vector2(rng.randf_range(-24, 24), rng.randf_range(-10, 10))
			if box_free(q, Vector2(10, 5)):
				_dir_spawn(Game.creatures["grouper_young"], q, key, ln)
				made += 1
	return made


## Creatures push apart so they never overlap: each pair closer than their body sizes is
## nudged apart (floor walkers only sideways), never into terrain. Small schooling fish and
## plankton (not creatures) and rooted things (anemones, morays, urchins) are left be -
## though others are still pushed off them.
func _separate(delta: float) -> void:
	if _cfg("separation") <= 0.0:
		return
	_sep_t -= delta
	if _sep_t > 0.0:
		return
	_sep_t = 0.1
	var pp := player.global_position
	var hash_ := {}
	var bodies: Array = []
	for c in Game.live_creatures():
		if not is_instance_valid(c) or not c.visible or c.global_position.distance_to(pp) > 520.0 or not c.has_method("_half"):
			continue
		var h: Vector2 = c._half()
		if h.x < 3.5:
			continue
		var b := {"c": c, "h": h, "fixed": str(c.def.get("ai", "")) in NO_PUSH_AI or c.get("held") == true}
		bodies.append(b)
		var k := Vector2i((c.global_position / 48.0).floor())
		if not hash_.has(k):
			hash_[k] = []
		hash_[k].append(b)
	for a in bodies:
		var ca: Node2D = a.c
		if a.fixed:
			continue
		var k := Vector2i((ca.global_position / 48.0).floor())
		var push := Vector2.ZERO
		for oy in range(-1, 2):
			for ox in range(-1, 2):
				for b in hash_.get(k + Vector2i(ox, oy), []):
					if b == a:
						continue
					var cb: Node2D = b.c
					var dv := ca.global_position - cb.global_position
					var need := Vector2(a.h.x + b.h.x, a.h.y + b.h.y) * 0.85
					if absf(dv.x) >= need.x or absf(dv.y) >= need.y:
						continue
					var ov := minf(need.x - absf(dv.x), need.y - absf(dv.y))
					var dir := dv.normalized() if dv.length() > 0.1 else Vector2.from_angle(rng.randf() * TAU)
					push += dir * minf(ov, 6.0) * (1.0 if b.fixed else 0.5)
		if push == Vector2.ZERO:
			continue
		var ground := str(ca.def.get("ai", "")) == "crawler"
		if ground:
			push.y = 0.0
		var step := push.limit_length(3.0)
		var np := ca.global_position + step
		if box_free(np, a.h):
			ca.global_position = np


## Fish Scanner: counts creatures within its radius (hostile vs passive), for the HUD.
func _scan_tick(delta: float) -> void:
	_scan_t -= delta
	if _scan_t > 0.0:
		return
	_scan_t = 0.5
	var r := float(Game.stats().get("scanner", 0.0)) * TILE
	if r <= 0.0:
		Game.scan = {}
		return
	var pp := player.global_position
	var h := 0
	var ps := 0
	for c in Game.live_creatures():
		if c.global_position.distance_to(pp) > r:
			continue
		var angry: bool = c.get("anger") != null and float(c.get("anger")) > 0.0
		if _cls(c) == "hostile" or angry:
			h += 1
		else:
			ps += 1
	var schools := 0
	for f in fish_root.get_children():                     # small fish in schools count as passive
		var ar = f.get("area")
		if ar is Rect2 and (ar as Rect2).get_center().distance_to(pp) < r and str(f.def.get("ai", "")) == "school":
			ps += f._fish.size()
			schools += 1
	Game.scan = {"hostile": h, "passive": ps, "radius": int(Game.stats().get("scanner", 0.0))}


func _bits_path(b: String) -> String:
	return {"kelp": "res://assets/fx/kelp_bit.png", "arctic": "res://assets/fx/ice_bit.png",
			"wrecks": "res://assets/fx/splinter_bit.png"}.get(b, "")


## Full world: each biome is generated by its own generator as a CHUNK-wide world, then
## shifted into place (cells, habitat index, and every node its decorator made), and the
## borders between neighbours are blended.
func _build_full(seed_: int) -> void:
	var n := LAYOUT.size()
	var acc := {"solid": {}, "wall": {}, "deco": {}, "rubble": {}, "objects": {}, "protected": {}, "no_build": {}, "ropes": {}, "bare_mush": {}}
	var surf := PackedInt32Array()
	surf.resize(CHUNK * n)
	var ceil_all := PackedInt32Array()
	ceil_all.resize(CHUNK * n)
	ceil_all.fill(0)
	var wood_all := PackedInt32Array()
	wood_all.resize(CHUNK * n)
	wood_all.fill(H)
	var wrecks_all: Array = []
	var kelps_all: Array = []
	var parents: Array = [decor_back, decor_front, glow_layer, self]
	for i in n:
		biome = LAYOUT[i]
		W = CHUNK
		await _step(0.04 + 0.74 * i / n, "Growing the %s..." % str(BIOMES[biome].title).trim_prefix("The "))
		# The nodes that exist before this chunk: everything else under these parents after
		# _gen_biome is this chunk's and gets shifted. A set, not a child count: a count goes
		# wrong when older nodes are freed mid-build (a saved-world load yields a frame per
		# step, which flushes queue_free) and left this chunk's first props unshifted in the Arctic.
		var before: Array = []
		for par in parents:
			var have := {}
			for c in par.get_children():
				have[c] = true
			before.append(have)
		solid = {}
		wall = {}
		deco = {}
		rubble = {}
		objects = {}
		protected = {}
		no_build = {}
		bare_mush = {}
		ropes = {}
		_cells = {}
		kelps = []
		wrecks = []
		ceil_y.resize(0)
		_wood_top.resize(0)
		_lights = 0
		_gen_biome(seed_ + i * 7919)
		var o := Vector2i(i * CHUNK, 0)
		_log_structures(o)
		var off := Vector2(o * TILE)
		for k in parents.size():
			var par: Node = parents[k]
			var had: Dictionary = before[k]
			for c in par.get_children():
				if had.has(c) or c.is_queued_for_deletion():
					continue
				if c is Node2D:
					(c as Node2D).position += off
		for key in ["solid", "wall", "rubble", "protected", "no_build", "ropes", "bare_mush"]:
			var src: Dictionary = get(key)
			for c in src:
				if (c.x < 0 and i > 0) or (c.x >= CHUNK and i < n - 1):
					continue                           # a chunk's own edge column is not a border here
				acc[key][c + o] = src[c]
		for c in deco:
			acc.deco[c + o] = deco[c]
		var shifted: Array = []                       # multi-cell objects share one dict: shift it once
		for c in objects:
			var ob: Dictionary = objects[c]
			if shifted.any(func(x): return is_same(x, ob)):
				acc.objects[c + o] = ob
				continue
			shifted.append(ob)
			if ob.has("origin"):
				ob.origin = ob.origin + o
			if ob.has("cells"):
				var cs: Array = []
				for q in ob.cells:
					cs.append(q + o)
				ob.cells = cs
			acc.objects[c + o] = ob
		var cells := {}
		for key in _cells:
			var arr: Array = []
			for c in _cells[key]:
				arr.append(c + o)
			cells[key] = arr
		_cells_all.append(cells)
		for x in CHUNK:
			surf[o.x + x] = surface[x]
			if ceil_y.size() == CHUNK:
				ceil_all[o.x + x] = ceil_y[x]
			if _wood_top.size() == CHUNK:
				wood_all[o.x + x] = _wood_top[x]
		for w in wrecks:
			var r: Rect2i = w.rect
			w.rect = Rect2i(r.position + o, r.size)
			var inner: Array = []
			for c in w.get("interior", []):
				inner.append(c + o)
			w.interior = inner
			wrecks_all.append(w)
		kelps_all.append_array(kelps)
	W = CHUNK * n
	solid = acc.solid
	wall = acc.wall
	deco = acc.deco
	rubble = acc.rubble
	objects = acc.objects
	protected = acc.protected
	no_build = acc.no_build
	bare_mush = acc.bare_mush
	ropes = acc.ropes
	surface = surf
	ceil_y = ceil_all
	_wood_top = wood_all
	wrecks = wrecks_all
	kelps = kelps_all
	for i in range(1, n):
		_blend_seam(i * CHUNK)


## Smooth one biome border: the seabed eases from one side's height to the other's over
## 2*SEAM columns; everything above the new seabed there (walls of the edge, ice, timber,
## decor) is cleared so the biomes meet in open water.
func _blend_seam(sx: int) -> void:
	var a := sx - SEAM - 1
	var b := sx + SEAM
	var la: int = surface[a]
	var rb: int = surface[b]
	var mat_l: int = solid.get(Vector2i(a, la), Mat.SAND)
	var mat_r: int = solid.get(Vector2i(b, rb), Mat.SAND)
	for x in range(a + 1, b):
		var t := smoothstep(0.0, 1.0, float(x - a) / float(b - a))
		var top := int(round(lerpf(la, rb, t)))
		var m: int = mat_l if x < sx else mat_r
		if m in WOOD or m in ICY:
			m = Mat.SAND
		for y in H:
			var c := Vector2i(x, y)
			if y < top:
				solid.erase(c)
				wall.erase(c)
				if rubble.has(c):
					rubble[c].queue_free()
					rubble.erase(c)
			elif y < top + 6 and (not solid.has(c) or solid[c] in WOOD or solid[c] in ICY):
				solid[c] = m if y < top + 3 else Mat.HARDSAND
		surface[x] = top
		ceil_y[x] = 0
		_wood_top[x] = H
		for c in deco.keys():
			if c.x == x and c.y < top + 1:
				for nd in deco[c]:
					if is_instance_valid(nd):
						nd.queue_free()
				deco.erase(c)
	var n := _noise(sx, 0.18)                          # ragged, dithered material border underground
	for y in H:
		for x in range(a + 1, sx):                     # left half; each swap mixes both sides
			var c := Vector2i(x, y)
			if not solid.has(c) or y < surface[x]:
				continue
			var k := 1.0 - absf(x - sx + 0.5) / float(SEAM)
			if (n.get_noise_2d(x, y) * 0.5 + 0.5) * 1.1 < k * 0.95:
				var mirror := Vector2i(2 * sx - 1 - x, y)
				if solid.has(mirror) and not (solid[mirror] in WOOD) and not (solid[mirror] in ICY):
					var m2: int = solid[mirror]
					solid[mirror] = solid[c]
					solid[c] = m2
	var x0 := float((a + 1) * TILE)
	var x1 := float(b * TILE)
	for par in [decor_back, decor_front, glow_layer]:
		for c in par.get_children():
			if c is Node2D and c.position.x >= x0 - 4.0 and c.position.x <= x1 + 4.0:
				var cx := clampi(int(c.position.x / TILE), 0, W - 1)
				if c.position.y < surface[cx] * TILE + 2:
					c.queue_free()
	for k in kelps.duplicate():
		if is_instance_valid(k) and k.position.x >= x0 - 8.0 and k.position.x <= x1 + 8.0:
			k.queue_free()
			kelps.erase(k)


## Run f() once per biome chunk with the spawn context set (biome, _ox, CW, _cells).
func _each_chunk(f: Callable, only_near := false) -> void:
	for i in _cells_all.size():
		if only_near and full and absi(i - _chunk_of(player.position.x)) > 1:
			continue
		_ctx(i)
		f.call()
	_ctx_end()


func _ctx(i: int) -> void:
	_chunk = i
	biome = LAYOUT[i] if full else biome
	_ox = i * CHUNK if full else 0
	CW = CHUNK if full else W
	_cells = _cells_all[i]


## Back to the biome the player is in.
func _ctx_end() -> void:
	if full:
		_ctx(_chunk_of(player.position.x if player else W * TILE / 2.0))
	else:
		_ctx(0)
	_ox = 0
	CW = W


func _chunk_of(px: float) -> int:
	return clampi(int(px / TILE) / CHUNK, 0, LAYOUT.size() - 1) if full else 0


## Spawn-count key: per chunk in the full world, so each biome keeps its own numbers.
func _akey(name_: String) -> String:
	return "%d:%s" % [_chunk, name_] if full else name_


## Blend weights of the biomes at world x (px): 1 inside a biome, crossfading over the
## SEAM columns either side of a border.
func biome_weights(px: float) -> Dictionary:
	if not full:
		return {biome: 1.0}
	var f := clampf(px / TILE / CHUNK, 0.0, LAYOUT.size() - 0.0001)
	var i := int(f)
	var fr := f - i
	var z := float(SEAM) / CHUNK
	var out := {LAYOUT[i]: 1.0}
	if fr < z and i > 0:
		var t := 0.5 + 0.5 * fr / z
		out = {LAYOUT[i]: t, LAYOUT[i - 1]: 1.0 - t}
	elif fr > 1.0 - z and i < LAYOUT.size() - 1:
		var t := 0.5 + 0.5 * (1.0 - fr) / z
		out = {LAYOUT[i]: t, LAYOUT[i + 1]: 1.0 - t}
	return out


func biome_at(px: float) -> String:
	return LAYOUT[_chunk_of(px)] if full else biome


## The player crossed into another biome: swap its particles, title card, runtime effects.
func _enter_biome(b: String) -> void:
	if b != "wrecks":
		_inside = 0.0
		if _ghostship:
			_ghostship.queue_free()
			_ghostship = null
	if b != "arctic" and _whale:
		_whale.queue_free()
		_whale = null
	biome = b
	_ctx_end()
	_make_bits(_bits_path(b))
	if _plankton:
		_plankton.queue_free()
		_plankton = null
	_make_plankton()
	Game.biome_entered.emit(BIOMES[b].title)


## Creatures and schools far from the camera sleep (no processing, hidden).
## Creatures past the view edge + SLOW_PAD think every SLOW_EVERY frames (with that much delta,
## staggered); past FREEZE_PAD they are frozen and hidden (fish schools by their wander area).
const SLOW_PAD := 24.0
const FREEZE_PAD := 176.0
const SLOW_EVERY := 3
var _slow := {}          # node -> true
var _slow_frame := 0


## The world rect the camera shows (zoom and HD included).
func view_rect() -> Rect2:
	var vp := get_viewport()
	return vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()


func _can_slow(n: Node) -> bool:
	if not n.is_in_group("creatures") or n.is_in_group("npcs") or not n.has_method("_process"):
		return false
	return not (n in _allies.values() or n in _pets.values())


func _tick_slow(delta: float) -> void:
	_slow_frame += 1
	var dt := minf(delta * SLOW_EVERY, 0.1)
	for n in _slow.keys():
		if not is_instance_valid(n) or not n.is_inside_tree():
			_slow.erase(n)
		elif (n.get_instance_id() + _slow_frame) % SLOW_EVERY == 0:
			n._process(dt)


# ------------------------------------------------------------------ decor regions (perf)
## After the build every loose decor sprite / particle / light under DecorBack, DecorFront and
## Glow moves into a REGION x REGION tile box (a plain Node2D at the origin, so positions don't
## change); `_tick_regions` hides the boxes away from the view so the renderer skips them
## entirely (16k loose sprites cost ~4.5 ms of render CPU a frame on a PC, every frame).
## Scripted nodes (kelp, farm, tanks, drifters, coral layers) and containers stay put; decor
## made later (regrowth into its old box, new placements) just joins the layer directly.
const REGION := 32
const REGION_PAD := 24 * 8          # px round the view: big sprites and edge lights never pop
var _regions := {}                  # [layer id, Vector2i] -> Node2D
var _shown: Array = []


func _in_glow(n: Node) -> bool:
	var p := n.get_parent()
	return p == glow_layer or (p != null and p.get_parent() == glow_layer and p.has_meta("region"))


func _regionize() -> void:
	_regions.clear()
	_shown.clear()
	for layer in [decor_back, decor_front, glow_layer]:
		var move: Array = []
		for c in layer.get_children():
			if c.get_script() != null or c.has_meta("region") or c.is_queued_for_deletion():
				continue
			if c is Sprite2D or c is CPUParticles2D or c is PointLight2D or c is AnimatedSprite2D:
				move.append(c)
		var at: int = move[0].get_index() if not move.is_empty() else 0   # boxes go where the decor was (keeps draw order vs coral layers)
		var made: Array = []
		for c in move:
			var p: Vector2 = c.position
			if c is Sprite2D and c.texture:
				var r: Rect2 = c.get_rect()
				p = c.position + (r.position + r.size * 0.5) * c.scale
			var key := [layer.get_instance_id(), Vector2i(floori(p.x / (REGION * TILE)), floori(p.y / (REGION * TILE)))]
			var box: Node2D = _regions.get(key)
			if box == null:
				box = Node2D.new()
				box.set_meta("region", key[1])
				box.visible = false
				layer.add_child(box)
				_regions[key] = box
				made.append(box)
			c.reparent(box, false)
		for box in made:
			layer.move_child(box, at)
			at += 1
	_tick_regions(true)


func _tick_regions(force := false) -> void:
	if _regions.is_empty():
		return
	var vr := view_rect().grow(REGION_PAD)
	var span := float(REGION * TILE)
	var a := Vector2i(floori(vr.position.x / span), floori(vr.position.y / span))
	var b := Vector2i(floori(vr.end.x / span), floori(vr.end.y / span))
	if not force and not _shown.is_empty() and _shown[0] == a and _shown[1] == b:
		return
	_shown = [a, b]
	for key in _regions:
		var box = _regions[key]                   # untyped: boxes of the last build may be freed
		if not is_instance_valid(box):
			continue
		var c: Vector2i = key[1]
		box.visible = c.x >= a.x and c.x <= b.x and c.y >= a.y and c.y <= b.y


func _cull(delta: float) -> void:
	_cull_t -= delta
	if _cull_t > 0.0:
		return
	_cull_t = 0.4
	var vr := view_rect()
	var vc := vr.get_center()
	var vh := vr.size * 0.5
	for root in [creature_root, fish_root]:
		for n in root.get_children():
			if not (n is Node2D):
				continue
			if n.get("travel_dir") != null and float(n.get("travel_dir")) != 0.0:
				continue
			if n.get("knights") != null or n.get("colour") != null or n.get("units") != null \
					or n.has_method("is_boss"):               # boss fights: always active
				continue
			if n.has_meta("fleeing") or n.has_meta("perf_off"):
				continue                                  # leaving for a boss fight (_tick_boss_clear) / perf.gd switched it off
			if _chill.has(n) or n.has_meta("netted"):
				continue                                  # chilled (_tick_chill runs it) / in your net
			var p: Vector2 = n.global_position
			var ar = n.get("area")
			if ar is Rect2:                               # fish school: its wander area
				p = (ar as Rect2).get_center()
			var dx := absf(p.x - vc.x)
			var dy := absf(p.y - vc.y)
			var near := dx < vh.x + FREEZE_PAD and dy < vh.y + FREEZE_PAD
			if n.has_method("on_shift") and not n.on_shift() and n.modulate.a <= 0.01:
				near = false                              # a day / night school out of its hours
			if n.has_method("is_away") and n.is_away():
				near = false                              # a school that left (comes back via _eco_cycle)
			var slow := near and (dx > vh.x + SLOW_PAD or dy > vh.y + SLOW_PAD) and _can_slow(n)
			if slow:
				_slow[n] = true                           # off screen: _tick_slow runs it every SLOW_EVERY frames
			else:
				_slow.erase(n)
			n.process_mode = Node.PROCESS_MODE_INHERIT if near and not slow else Node.PROCESS_MODE_DISABLED
			n.visible = near


## Fishapedia: anything within a quarter of the player's length (8px), edge to edge, counts
## as encountered. The player is a capsule; long creatures test their body axis.
func _encounters(delta: float) -> void:
	_enc_t -= delta
	if _enc_t > 0.0:
		return
	_enc_t = 0.2
	var pp := player.global_position
	var pa := pp + Vector2(0, -9)
	var pb := pp + Vector2(0, 9)
	const REACH := 8.0 + 4.0                           # 1/4 player length + capsule radius
	for c in creature_root.get_children():
		if not c.is_in_group("creatures") or not c.visible or c.get("def") == null:
			continue
		if Game.seen.has(Game.bestiary_key(c.def)):
			continue
		var d := INF
		if c.has_method("axis") and c.has_method("body"):
			var ax: Vector2 = c.axis()
			var L: float = c.body().x
			var cc: Vector2 = c.centre()
			var q := Geometry2D.get_closest_points_between_segments(pa, pb, cc - ax * L, cc + ax * L)
			d = q[0].distance_to(q[1]) - c.body().y
		else:
			var r: float = c.hit_radius() if c.has_method("hit_radius") else 6.0
			var q2 := Geometry2D.get_closest_point_to_segment(c.global_position, pa, pb)
			d = q2.distance_to(c.global_position) - r
		if d <= REACH:
			Game.encounter(c.def)
	for sc in fish_root.get_children():
		if not sc.visible or sc.get("def") == null or Game.seen.has(Game.bestiary_key(sc.def)):
			continue
		var by_pos: bool = sc.has_method("fish_pos")
		for f in sc._fish:
			var fp := Vector2.INF
			if by_pos:
				if sc.fish_ok(f):
					fp = sc.fish_pos(f)
			elif is_instance_valid(f.get("node")):
				fp = (f.node as Node2D).global_position
			if fp != Vector2.INF and Geometry2D.get_closest_point_to_segment(fp, pa, pb).distance_to(fp) <= REACH + 3.0:
				Game.encounter(sc.def)
				break


func _tick_patches(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for i in range(_patches.size() - 1, -1, -1):
		var P: Dictionary = _patches[i]
		if not is_instance_valid(P.l):
			_patches.remove_at(i)
			continue
		var n1 := _pn.get_noise_1d(t * 18.0 + P.ph)             # slow breathing + uneven twitches
		var n2 := _pn.get_noise_1d(t * 70.0 + P.ph * 3.0)
		var k := 0.75 + 0.25 * sin(t * 1.3 + P.ph) + n1 * 0.35 + n2 * 0.12
		P.l.energy = clampf(0.55 + k * 0.6, 0.2, 1.6) * 1.3   # glow torch: 30% brighter
		P.l.texture_scale = P.base * (0.85 + 0.2 * k)
		if P.g and is_instance_valid(P.g):
			P.g.modulate.a = clampf(0.45 + k * 0.5, 0.15, 1.0)


## Home Pearl: light spirals in round you for half a second (home_warp.gd), then warp_home.
func go_home() -> void:
	var w := Node2D.new()
	w.set_script(load("res://scripts/home_warp.gd"))
	add_child(w)
	w.setup(self)


func warp_home() -> void:
	dust.puff(player.global_position, Vector2(0, -12), Color(0.7, 1.0, 0.95), 18)
	if player.has_method("unhook"):
		player.unhook()
	respawn()
	dust.puff(player.global_position, Vector2(0, -12), Color(0.7, 1.0, 0.95), 18)
	Game.popup.emit(player.global_position + Vector2(0, -16), "Home", Color(0.7, 1.0, 0.95))


## Put the player on the arena floor a little way from the crab statue (--start=arena).
func _start_at_arena() -> void:
	for cs in _cells_all:
		var l: Array = cs.get("arena_c", [])
		if l.is_empty():
			continue
		var c: Vector2i = l[0]
		var x := c.x - 14
		for y in range(c.y - 12, c.y + 10):
			if not solid.has(Vector2i(x, y)) and not solid.has(Vector2i(x, y - 1)) and not solid.has(Vector2i(x, y - 2)) \
					and solid.has(Vector2i(x, y + 1)):
				player.position = Vector2(x * TILE + 4, (y - 1) * TILE)
				player.velocity = Vector2.ZERO
				_follow_camera()
				return


func respawn() -> void:
	player.stand_up()
	player.position = Vector2(W / 2 * TILE + 4, (surface[W / 2] - 3) * TILE)
	player.velocity = Vector2.ZERO
	for k in _pets:                                  # pets come with you (they never despawn while worn)
		if is_instance_valid(_pets[k]):
			_pets[k].position = player.position + Vector2(-10, -12)
	_follow_camera()


## The camera sits exactly on the player's whole-pixel position (no smoothing), so the
## world scrolls in clean 1px steps and the player never wobbles against it.
## View zoom (=/- keys, Ctrl+wheel) lives in the HUD (hud.step_zoom): it resizes the world's
## viewport and scales it by whole screen pixels, so the camera itself stays at zoom 1.
var view_k := 2.0                  # HUD (640x360) pixels per world pixel, set by the HUD


func step_zoom(dir: int) -> void:
	var hud = get_node_or_null("/root/GameRoot/HUD/Root")
	if hud:
		hud.step_zoom(dir)


func _follow_camera() -> void:
	var c := player.position.round() + Vector2(0, -4)
	if cam.zoom.x >= 0.5 * hdk:                                  # keep the view inside the world
		var half := get_viewport_rect().size * 0.5 / cam.zoom
		c.x = clampf(c.x, half.x, maxf(half.x, W * TILE - half.x))
		c.y = clampf(c.y, half.y, maxf(half.y, H * TILE - half.y))
	cam.position = c
	if _shake > 0.0:                                             # screen shake (boss arrival)
		_shake = maxf(0.0, _shake - get_process_delta_time() * 1.2)
		var a := 5.0 * _shake * _shake
		cam.offset = Vector2(rng.randf_range(-a, a), rng.randf_range(-a, a)).round()
	elif cam.offset != Vector2.ZERO:
		cam.offset = Vector2.ZERO
	_paint_near()


## Graphics settings (Touch.cfg, hud Settings menu): Effects low hides the light rays and the
## parallax layers; Glow Lights fewer switches off the creatures' own lights (checked twice a second).
var _gfx_t := 0.0


func _tick_gfx(delta: float) -> void:
	var fx_on := str(Touch.cfg.get("effects", "high")) != "low"
	if rays.visible != fx_on:
		rays.visible = fx_on
		parallax_root.visible = fx_on
	_gfx_t -= delta
	if _gfx_t > 0.0:
		return
	_gfx_t = 0.5
	var glow := str(Touch.cfg.get("lights", "all")) != "fewer"
	for c in Game.live_creatures():
		if not is_instance_valid(c):
			continue
		for ch in c.get_children():
			if ch is PointLight2D and ch.enabled != glow:
				if glow and ch.has_meta("gfx_off"):
					ch.enabled = true
					ch.remove_meta("gfx_off")
				elif not glow and ch.enabled:
					ch.enabled = false
					ch.set_meta("gfx_off", true)   # only lights this setting put out come back


func _process(delta: float) -> void:
	_tick_gfx(delta)
	if _envshot != "" and _built:
		_env_shot()
	if _bgshot != "" and _built:
		_bg_shot()
	if _warmshot != "" and _built:
		_warm_shot()
	if _bloodshot != "" and _built:
		_blood_shot()
	if _lootcheck and _built:
		_loot_check()
	if _perf != "" and _built and not has_node("Perf"):
		var pf := Node.new()
		pf.name = "Perf"
		pf.set_script(load("res://scripts/perf.gd"))
		add_child(pf)
		pf.start(self, _perf)
	if _start == "weapons" and not Saves.active():
		_weapons_tick(delta)
	if show_hitboxes and _hb_node:
		_hb_node.queue_redraw()
	if Game.bound() != Game.buffs.has("evil_bind"):   # Evil Bind lasts exactly as long as the boss fight
		if Game.bound():
			Game.add_buff("evil_bind", INF)
		else:
			Game.clear_buff("evil_bind")
	_rope_t += delta
	if not ropes.is_empty():
		for k in _rope_cd.keys():
			_rope_cd[k] -= delta
		_rope_layer.queue_redraw()
	_follow_camera()
	_iframes -= delta
	if biome == "arctic":
		_arctic_tick(delta)
	elif biome == "wrecks":
		_wreck_tick(delta)
	if biome in ["reef", "kelp"] and _cfg("dolphin_pods") > 0.0 and not Game.is_night() and _tank == "":
		_pod_t -= delta
		if _pod_t <= 0.0:
			_pod_t = rng.randf_range(45.0, 90.0)
			_spawn_dolphin_pod()
	_cull(delta)
	_tick_fades(delta)
	_tick_regions()
	_tick_chill(delta)
	_tick_toxic(delta)
	_tick_poison(delta)
	_tick_wavers(delta)
	_tick_slow(delta)
	_director_tick(delta)
	_tick_icicles(delta)
	_tick_regrow(delta)
	_tick_grass(delta)
	_tick_pearls(delta)
	_tick_clams(delta)
	_tick_boss(delta)
	_tick_swarm()
	_encounters(delta)
	_tick_patches(delta)
	_weights = biome_weights(cam.get_screen_center_position().x if full else 0.0)
	if full:
		var here := biome_at(player.global_position.x)
		if here != biome:
			_enter_biome(here)
	var in_dk := in_dark_area(player.global_position)   # the Dark Caverns are a biome of their own (title card)
	if in_dk != _dark_was:
		_dark_was = in_dk
		Game.biome_entered.emit(BIOMES.dark.title if in_dk else BIOMES[biome].title)
	var B: Dictionary = BIOMES[biome]
	var rows := player.position.y / TILE - S0          # + = below the reef floor
	var depth := pow(clampf((rows - 2.0) / 38.0, 0.0, 1.0), 0.75)
	var up := clampf(-rows / 50.0, 0.0, 1.0)            # swimming up toward the light
	var col := Color(0, 0, 0)
	var oc: Array = [Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]
	var ray := Color(0, 0, 0)
	var rays_k := 0.0
	var cold := 0.0
	var snow := Color(0, 0, 0, 0)
	_dark_k = move_toward(_dark_k, 1.0 if in_dark_area(player.global_position) else 0.0, delta * 2.0)
	var looks: Dictionary = {}                           # surface biomes give way to the Dark Caverns below
	for b in _weights:
		looks[b] = float(_weights[b]) * (1.0 - _dark_k)
	if _dark_k > 0.0:
		looks["dark"] = _dark_k
	for b in looks:                                      # biome look, crossfaded at the borders
		var wb: float = looks[b]
		var Bb: Dictionary = BIOMES[b]
		col += (Bb.tone as Color).lerp(Bb.shallow, up).lerp(Bb.abyss, depth) * wb
		for k in 3:
			oc[k] += (Bb.ocean[k] as Color) * wb
		ray += (Bb.rays as Color) * wb
		rays_k += float(Bb.get("rays_k", 1.0)) * wb
		cold += float(Bb.get("cold", 0.0)) * wb
		snow += (Bb.snow as Color) * wb
	col.a = 1.0
	if full:
		var g := (ocean.texture as GradientTexture2D).gradient
		for k in 3:
			g.set_color(k, oc[k])
		(rays.material as ShaderMaterial).set_shader_parameter("tint", Vector3(ray.r, ray.g, ray.b))
		Game.cold_exposure = cold
		if _plankton:
			_plankton.color = snow
	if biome == "kelp":                                 # dense kelp cuts the light
		col = col.darkened(0.3 * _kelp_density(player.global_position))
	elif biome == "wrecks":                             # inside a hull it is very dark
		col = col.darkened(0.42 * _inside)
	col = col.darkened(DARK_DIM * _dark_k)              # Dark Caverns: the darkstone walls swallow 20% of the light
	var nk := Game.night_k()                            # night: the sea goes almost pitch dark
	_under = 1.0 if _dark_k >= 1.0 else _sea_hidden()
	var nk_sea := nk                                    # the open sea itself stays dark at night
	nk *= 1.0 - _under                                  # underground with no open sea in view: night changes nothing
	col = col.darkened(NIGHT_DARK * nk)
	col.a = 1.0
	canvas_mod.color = Color.WHITE                     # darkness lives in the lightmap now
	lightmap.ambient = col
	ocean.modulate = Color(1, 1, 1).lerp(Color(1.3, 1.25, 1.2), up).lerp(Color(0.05, 0.07, 0.12), depth) \
			.lerp(Color(0.02, 0.03, 0.06), nk_sea * 0.92)
	var rm := rays.material as ShaderMaterial
	var spx := clampi(int(player.global_position.x / TILE), 0, W - 1)   # rays: depth under the local seabed
	var ray_depth := pow(clampf((player.global_position.y / TILE - surface[spx] - 2.0) / 38.0, 0.0, 1.0), 0.75)
	rm.set_shader_parameter("fade", clampf(1.0 - ray_depth * 1.2, 0.0, 1.0) * (1.0 + up * 0.6) * rays_k * (1.0 - nk * (1.0 - MOON_RAYS)))
	rm.set_shader_parameter("cam_x", cam.position.x)
	if _plankton:
		_plankton.position = cam.position
	if _kelp_bits:
		_kelp_bits.position = cam.position
	_tick_env(ray, rays_k, nk, ray_depth, up, oc)
	Game.cold_warmth = clampf(1.6 - player.global_position.distance_to(spawn_point + Vector2(0, -14)) / 40.0, 0.0, 1.0)
	var held = Game.selected_def()
	if held != null and held.type == "light":
		_player_light.texture_scale = maxf(0.85, 0.5 * float(held.light))   # same reach as when placed
		_player_light.energy = 0.35 + depth * 1.2
		_player_light.color = Color(0.7, 1.0, 0.95)
	else:
		_player_light.texture_scale = 0.85
		_player_light.energy = 0.12 + depth * 1.0
		_player_light.color = Color(0.75, 0.95, 1.0)
	_player_light.energy += nk * (1.0 - depth) * 0.55   # at night your own glow is all there is
	var lb := float(Game.stats().light_bonus) / 100.0   # Deadman's Mining Kit / Glow Juice: +100% light range
	if lb > 0.0:
		_player_light.texture_scale *= 1.0 + lb           # range first: +100% = twice as far
		_player_light.energy *= 1.0 + lb * 0.2            # and only a little brighter
	if Game.cursed():                                  # Ghostly Curse: translucent and glowing, light reaching further
		_player_light.energy *= 1.3
		_player_light.texture_scale *= 1.5
		_player_light.color = Color(0.7, 1.0, 1.0)
		player.sprite.self_modulate = Color(0.8, 1.0, 1.0, 0.55 + 0.08 * sin(Time.get_ticks_msec() / 400.0))
	else:
		player.sprite.self_modulate = Color.WHITE
	_player_light.energy *= 1.0 - DARK_DIM * _dark_k     # Dark Caverns: your light too
	if Game.buffs.has("inked"):                          # strawberry squid ink: every glow you give off is snuffed out
		_player_light.energy = 0.0
	_tick_ally()
	if _snapshot != "" and _built:
		_snapshot_t += delta
		if _snapshot_t >= SNAP_EVERY * (_snapshot_i + 1):
			get_viewport().get_texture().get_image().save_png("%s_%d.png" % [_snapshot, _snapshot_i])
			_snapshot_i += 1
			if _snapshot_i >= SNAP_N:
				get_tree().quit()
	_tick_pet()
	_tick_guardian()
	_tick_primal(delta)
	_tick_sundials(delta)
	_tick_decoy(delta)
	_chum_targets()
	if is_instance_valid(hunt):
		hunt.tick(delta)
	if is_instance_valid(pelagic) and _tank == "" and not "--nopelagic" in OS.get_cmdline_user_args():
		pelagic.tick(delta)
	_tick_chum(delta)
	_tick_goliath()
	_tick_boss_clear(delta)
	_tick_chest_label()
	_tick_lab(delta)
	if Game.life <= 0.0:
		end_swarm()                                  # died: the swarm leaves
		end_goliath()                                # and the Dark Goliath sinks back into the dark
		end_voltwing()
		end_big_boss()
		Game.life = Game.max_life
		Game.tide = float(Game.tide_max)
		Game.life_changed.emit()
		respawn()
	_update_doors()
	_tick_lids(delta)
	_tick_crumplers()
	_update_parallax()
	if _shot != "":
		_autoplay()
	elif _swarm_shot != "":
		_swarm_test(delta)
	elif _pearl_shot != "":
		_pearl_test()
	elif _tour != "":
		_structure_tour()
	if _tank_shot != "":
		_tank_photos()


func _unhandled_input(event: InputEvent) -> void:
	if Saves.active():
		return                      # saved worlds: no test-world keys (F1-F6, F8)
	if _pearl_shot == "-" and event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_BACKSLASH:
		Game.world_minutes = 5.0 * 60.0 + 57.0     # pearl test: skip to just before dawn
		get_viewport().set_input_as_handled()
		return
	if _tank != "" and event is InputEventKey and event.pressed and not event.echo and _tank_key(event.keycode):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("regen") and _start == "coral_lab":
		preload("res://scripts/coral_lab.gd").reroll(self)     # the coral lab: reroll the coral only
	elif event.is_action_pressed("regen"):
		_build_world(randi())
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F6:
		load_full()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F1:
		load_biome("reef")
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F2:
		load_biome("kelp")
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F3:
		load_biome("rocky")
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F4:
		load_biome("arctic")
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F5:
		load_biome("wrecks")
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F7:
		end_swarm()
		load_biome("wrecks")
		_boss_test()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F9:
		end_swarm()
		end_boss()
		load_biome("rocky")
		_crab_test()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F12:
		toggle_hitboxes()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F10:
		end_swarm()
		end_boss()
		load_biome("reef")
		_furniture_test()


# =================================================================== tilesets
var _tk := 1                       # tile art pixels per world pixel (2: HD tile atlases)


func _tile_tex(path: String) -> Texture2D:
	return load(path.replace("res://assets/", "res://assets_hd/") if _tk == 2 else path)


func _terrain_tileset() -> TileSet:
	var ts := TileSet.new()
	var T := TILE * _tk
	ts.tile_size = Vector2i(T, T)
	ts.add_physics_layer()
	var src := TileSetAtlasSource.new()
	src.texture = _tile_tex("res://assets/tiles/terrain_atlas.png")
	src.texture_region_size = Vector2i(T, T)
	ts.add_source(src, 0)
	var h := T / 2.0
	var sq := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	for y in src.texture.get_height() / T:
		for x in src.texture.get_width() / T:
			var c := Vector2i(x, y)
			src.create_tile(c)
			# alternative id == light level (0 = fully lit)
			for lvl in LIGHT.size():
				var alt := 0 if lvl == 0 else src.create_alternative_tile(c)
				var td := src.get_tile_data(c, alt)
				var l: float = LIGHT[lvl]
				td.modulate = Color(l, l * 1.02, minf(1.0, l * 1.15))
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, sq)
	var sh := TileSetAtlasSource.new()               # hammered shapes: column = SHAPE - 1
	sh.texture = _tile_tex("res://assets/tiles/terrain_shapes.png")
	sh.texture_region_size = Vector2i(T, T)
	ts.add_source(sh, 1)
	var polys := [
		[Vector2(-h, 0), Vector2(h, 0), Vector2(h, h), Vector2(-h, h)],   # half
		[Vector2(h, -h), Vector2(h, h), Vector2(-h, h)],                    # slope, solid bottom-right
		[Vector2(-h, -h), Vector2(h, h), Vector2(-h, h)],                   # bottom-left
		[Vector2(-h, -h), Vector2(h, -h), Vector2(h, h)],                   # top-right
		[Vector2(-h, -h), Vector2(h, -h), Vector2(-h, h)]]                  # top-left
	for y in sh.texture.get_height() / T:
		for x in 5:
			var c := Vector2i(x, y)
			sh.create_tile(c)
			for lvl in LIGHT.size():
				var alt := 0 if lvl == 0 else sh.create_alternative_tile(c)
				var td := sh.get_tile_data(c, alt)
				var l: float = LIGHT[lvl]
				td.modulate = Color(l, l * 1.02, minf(1.0, l * 1.15))
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, PackedVector2Array(polys[x]))
	return ts


func _walls_tileset() -> TileSet:
	var ts := TileSet.new()
	var T := TILE * _tk
	ts.tile_size = Vector2i(T, T)
	var src := TileSetAtlasSource.new()
	src.texture = _tile_tex("res://assets/tiles/walls_atlas.png")
	src.texture_region_size = Vector2i(T, T)
	ts.add_source(src, 0)
	for y in src.texture.get_height() / T:
		for x in src.texture.get_width() / T:
			src.create_tile(Vector2i(x, y))
	return ts


# =================================================================== generation
func _noise(seed_: int, freq: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = freq
	return n


func _generate(seed_: int) -> void:
	solid.clear()
	_vent_side = 1 if hash([_seed0, seed_, "vent_side"]) % 2 == 0 else -1   # (the arch and worms plan round it)
	_lab_x = -9999
	_arch_x = -1
	var n_hill := _noise(seed_, 0.012)
	var n_bump := _noise(seed_ + 1, 0.09)
	var n_cave := _noise(seed_ + 2, 0.055)
	n_cave.fractal_octaves = 2
	var n_mat := _noise(seed_ + 3, 0.035)
	var n_patch := _noise(seed_ + 5, 0.022)      # coral patches on the sandy seabed
	var n_pocket := _noise(seed_ + 7, 0.07)      # sand pockets inside rock
	_n_cluster = _noise(seed_ + 8, 0.07)
	_n_kelp = _noise(seed_ + 9, 0.03)
	var cx := W / 2
	var alcove_x := cx - 28

	# --- seabed height
	surface.resize(W)
	for x in W:
		var amp := 3.5 + 6.0 * clampf((cx - x) / 50.0, 0.0, 1.0)      # gentle rises; bigger westward (Coral Meadows)
		var h := S0 + n_hill.get_noise_1d(x) * amp + n_bump.get_noise_1d(x) * 1.5
		var d := absf(x - cx)
		if d < 18:
			h = lerpf(S0, h, clampf((d - 11.0) / 7.0, 0.0, 1.0))       # flat sandy clearing at spawn
		var hd := absf(x - alcove_x)
		if hd < 13:
			h = minf(h, S0 - 10 + maxf(0.0, hd - 8.0) * 2.2)          # rocky hill that holds the home alcove
		var zone := n_patch.get_noise_1d(x) - (0.22 - clampf((cx - 45 - x) / 40.0, 0.0, 1.0) * 0.35)
		if zone > 0.0 and d > 24 and hd >= 15:                         # coral patches build up into mounds
			h -= minf(zone * 30.0, 5.0) * (0.6 + 0.4 * n_bump.get_noise_1d(x * 2 + 50))
		surface[x] = int(round(h))

	# --- fill materials: a sandy seabed with coral-stone patches, hardened sand beneath,
	# reef rock below that, cave rock deep down
	for x in W:
		var west := clampf((cx - 45 - x) / 40.0, 0.0, 1.0)              # Coral Meadows: more patches
		var coral_zone := n_patch.get_noise_1d(x) > 0.22 - west * 0.35 and absf(x - cx) > 20
		var sand_d := 4 + int(n_bump.get_noise_1d(x * 3) * 2)
		var hard_d := 13 + int(n_hill.get_noise_1d(x * 4) * 5)
		for y in range(surface[x], H):
			var depth := y - surface[x]
			var m: int
			if depth < sand_d:
				m = Mat.CORAL if coral_zone else Mat.SAND
			elif depth < hard_d:
				m = Mat.CORAL if coral_zone and depth < sand_d + 4 else Mat.HARDSAND
			elif depth < 38:
				m = Mat.CORAL if n_mat.get_noise_2d(x, y) > 0.3 else Mat.REEF
				if n_pocket.get_noise_2d(x, y) > 0.45:
					m = Mat.SAND if n_pocket.get_noise_2d(x, y) > 0.55 else Mat.HARDSAND
			else:
				m = Mat.CAVE
			if absf(x - alcove_x) < 13 and depth < 10:
				m = Mat.REEF
			solid[Vector2i(x, y)] = m

	# --- caves (keep the spawn area solid)
	for p in solid.keys():
		var depth: int = p.y - surface[p.x]
		if depth > 9 and depth < CAVE_TOP and absf(p.x - cx) > 14 and n_cave.get_noise_2d(p.x, p.y) > 0.3 - depth * 0.0015:
			solid.erase(p)

	# --- landmarks
	_stamp_alcove(alcove_x)
	_stamp_arch(cx + 24)
	var ew := cx + (66 if _vent_side > 0 else 52)                   # (past the vent when it's east)
	_worm(Vector2(ew, surface[ew] - 1), 1.1, 80, 2.6)                # cave entrance east
	_worm(Vector2(cx - 62, surface[cx - 62] - 1), 1.9, 70, 2.3)      # cave entrance west
	var seabed := surface.duplicate()
	_coral_shelves(cx)

	# --- background walls (behind everything below the seabed)
	wall.clear()
	for x in W:
		for y in range(seabed[x] + 3, H):                          # (open water under the coral shelves)
			var depth := y - seabed[x]
			wall[Vector2i(x, y)] = Mat.SAND if depth < 6 else (Mat.HARDSAND if depth < 16 else (Mat.REEF if depth < 38 else Mat.CAVE))

	# --- invisible-ish world border
	for y in range(-1, H + 1):
		solid[Vector2i(-1, y)] = Mat.CAVE
		solid[Vector2i(W, y)] = Mat.CAVE
	for x in range(-1, W + 1):
		solid[Vector2i(x, H)] = Mat.CAVE
		solid[Vector2i(x, -1)] = Mat.CAVE


## Layered reef: on the coral patches (away from home) coral grows up in tiers: slabs one or
## two thick on coral stems, each tier narrower and higher, with hollows beneath.
func _coral_shelves(cx: int) -> void:
	var x := 12
	while x < W - 26:
		if absi(x - cx) < 70 or int(solid.get(Vector2i(x, surface[x]), -1)) != Mat.CORAL or rng.randf() < 0.3:
			x += rng.randi_range(3, 7)
			continue
		var w := rng.randi_range(7, 13)
		for t in rng.randi_range(1, 3):
			var x0 := x + rng.randi_range(-1, 1) + t * rng.randi_range(1, 2)
			var ww := w - t * 3
			if ww < 4:
				break
			var base := W
			for sx in range(x0, x0 + ww):
				base = mini(base, surface[sx])
			var hy := base - rng.randi_range(3, 5)
			if hy < 16:
				break
			var stem := x0 + (0 if rng.randf() < 0.5 else ww - 2)
			for sx in [stem, stem + 1]:
				for sy in range(hy, surface[sx] + 1):
					solid[Vector2i(sx, sy)] = Mat.CORAL
			var th := 1 if rng.randf() < 0.4 else 2
			for sx in range(x0, x0 + ww):
				var edge := mini(sx - x0, x0 + ww - 1 - sx)
				for k in th:
					if k > 0 and edge == 0:
						continue                                        # rounded slab ends
					solid[Vector2i(sx, hy + k)] = Mat.CORAL
				surface[sx] = mini(surface[sx], hy)
		x += w + rng.randi_range(5, 14)


## Kelp Forest: a mostly flat golden seabed with small dips and rises, algae-covered dark
## boulders and stone clusters, hardened sand and reef rock below, a few deep caves.
func _generate_kelp(seed_: int) -> void:
	solid.clear()
	var n_hill := _noise(seed_, 0.02)
	var n_bump := _noise(seed_ + 1, 0.12)
	var n_cave := _noise(seed_ + 2, 0.05)
	n_cave.fractal_octaves = 2
	_n_cluster = _noise(seed_ + 8, 0.07)
	_n_kelp = _noise(seed_ + 9, 0.045)
	var cx := W / 2
	surface.resize(W)
	for x in W:
		var h := S0 + n_hill.get_noise_1d(x) * 4.0 + n_bump.get_noise_1d(x) * 1.2
		if absf(x - cx) < 9:
			h = S0
		surface[x] = int(round(h))
	for x in W:
		var sand_d := 5 + int(n_bump.get_noise_1d(x * 3) * 2)
		var hard_d := 14 + int(n_hill.get_noise_1d(x * 4) * 4)
		for y in range(surface[x], H):
			var depth := y - surface[x]
			var m: int = Mat.GOLDSAND if depth < sand_d else (Mat.HARDSAND if depth < hard_d else (Mat.REEF if depth < 42 else Mat.CAVE))
			solid[Vector2i(x, y)] = m
	# boulders and stone clusters sitting on (and sunk into) the seabed
	var placed := 0
	var tries := 0
	while placed < 26 and tries < 400:
		tries += 1
		var bx := rng.randi_range(4, W - 5)
		if absf(bx - cx) < 10:
			continue
		var rx := rng.randf_range(1.5, 5.0)
		var ry := rx * rng.randf_range(0.55, 0.85)
		var by := surface[bx] - ry * 0.35
		for yy in range(int(by - ry) - 1, int(by + ry) + 2):
			for xx in range(int(bx - rx) - 1, int(bx + rx) + 2):
				var d := pow((xx - bx) / rx, 2) + pow((yy - by) / ry, 2)
				if d <= 1.0 + rng.randf_range(-0.12, 0.08):
					solid[Vector2i(xx, yy)] = Mat.MOSSROCK
		placed += 1
		if rng.randf() < 0.5:                       # a smaller stone or two beside it
			var sx := bx + (rng.randi_range(4, 7) * (1 if rng.randf() < 0.5 else -1))
			if sx > 1 and sx < W - 2:
				solid[Vector2i(sx, surface[sx] - 1)] = Mat.MOSSROCK
	_kelp_pockets(cx)
	for x in W:                                     # surface = topmost block per column
		for y in range(0, H):
			if solid.has(Vector2i(x, y)):
				surface[x] = y
				break
	for p in solid.keys():
		var depth: int = p.y - surface[p.x]
		if depth > 16 and depth < CAVE_TOP and n_cave.get_noise_2d(p.x, p.y) > 0.42 - depth * 0.002:
			solid.erase(p)
	wall.clear()
	for x in W:
		for y in range(surface[x] + 3, H):
			var depth := y - surface[x]
			wall[Vector2i(x, y)] = Mat.GOLDSAND if depth < 6 else (Mat.HARDSAND if depth < 16 else (Mat.REEF if depth < 42 else Mat.CAVE))
	for y in range(-1, H + 1):
		solid[Vector2i(-1, y)] = Mat.CAVE
		solid[Vector2i(W, y)] = Mat.CAVE
	for x in range(-1, W + 1):
		solid[Vector2i(x, H)] = Mat.CAVE
		solid[Vector2i(x, -1)] = Mat.CAVE


## Kelp Forest pocket mounds: 2-3 low mossy domes on the seabed, hollow inside, open at both
## ends at floor level so you can swim straight through. _dress_pockets fills them with
## vegetation once the forest is planted.
var _pockets: Array = []          # {x0, x1, top} of each hollow (local columns, roof row)


func _kelp_pockets(cx: int) -> void:
	_pockets.clear()
	var tries := 0
	var want := rng.randi_range(2, 3)
	while _pockets.size() < want and tries < 60:
		tries += 1
		var mx := rng.randi_range(24, W - 25)
		if absi(mx - cx) < 26 or _pockets.any(func(q): return absi((q.x0 + q.x1) / 2 - mx) < 50):
			continue
		var rx := rng.randf_range(12.0, 16.0)
		var ry := rng.randf_range(8.0, 10.0)
		var base := int(surface[mx])
		var irx := rx - 3.0
		var iry := ry - 3.0
		var roof := {}
		for xx in range(int(mx - rx), int(mx + rx) + 1):
			var dx := (xx - mx) / rx
			if absf(dx) > 1.0:
				continue
			var h := ry * sqrt(1.0 - dx * dx) * rng.randf_range(0.94, 1.06)
			roof[xx] = int(base - h)
			for yy in range(int(base - h), surface[xx] + 1):   # the dome, mossy rock over sand
				solid[Vector2i(xx, yy)] = Mat.MOSSROCK if yy < base - 2 else Mat.GOLDSAND
		var top := base
		for xx in range(int(mx - rx), int(mx + rx) + 1):
			var floor_y: int = surface[xx]
			var idx := (xx - mx) / irx
			var ih := iry * sqrt(maxf(0.0, 1.0 - idx * idx)) if absf(idx) <= 1.0 else 0.0
			ih = maxf(ih, 4.0)                                   # the doorways: always room to swim
			if absf(idx) > 1.0 and absf(xx - mx) > rx - 1.0:
				ih = 4.0
			if roof.has(xx) and absf(idx) <= 1.0:
				ih = minf(ih, float(floor_y - int(roof[xx]) - 2))   # at least 2 blocks of roof
				if ih < 4.0:                                    # low near the rim: build the roof up instead
					ih = 4.0
					for yy in range(floor_y - 6, floor_y - 4):
						solid[Vector2i(xx, yy)] = Mat.MOSSROCK
			for yy in range(int(floor_y - ih), floor_y):
				solid.erase(Vector2i(xx, yy))
			top = mini(top, int(floor_y - ih))
		_pockets.append({"x0": int(mx - rx), "x1": int(mx + rx), "top": top, "floor": base})


func _dress_pockets() -> void:
	for pk in _pockets:
		var x0: int = pk.x0
		var x1: int = pk.x1
		var y0: int = pk.top - 1
		var y1: int = pk.floor + 1
		for x in range(x0 + 1, x1):
			var f := Vector2i(x, y1)
			while f.y > y0 and not (solid.has(f) and not solid.has(f + Vector2i.UP)):
				f.y -= 1
			if not solid.has(f) or solid.has(f + Vector2i.UP):
				continue
			var room := 0
			while room < 12 and not solid.has(f + Vector2i(0, -1 - room)):
				room += 1
			if room < 3 or room >= 12:
				continue                                         # outside: the dome's top
			for nd in deco.get(f, []):                           # whatever the forest put in here
				if is_instance_valid(nd):
					nd.queue_free()
			deco.erase(f)
			if rng.randf() < 0.2:
				continue
			var r := rng.randf()
			var kind := "leafy" if r < 0.35 else ("leafy_glow" if r < 0.55 else ("kelp_glow" if r < 0.7 else ("algae_clump" if r < 0.88 else "kelp")))
			var fits: Array = decor_defs.get(kind, []).filter(func(d): return float(d.h) <= room * TILE - 3)
			if fits.is_empty():
				fits = decor_defs.get("algae_clump", [])
			if fits.is_empty():
				continue
			_register(f, _place(fits[rng.randi() % fits.size()], f, true))
	kelps = kelps.filter(func(k): return is_instance_valid(k) and not k.is_queued_for_deletion())


## Rocky Reef: rugged pebble / sand seabed with boulders (some buried), angular outcrops,
## stacked rocks, slab shelters, groups of tall eroded stone pillars and narrow crevices.
var _cells := {}                   # rocky habitat index: name -> Array[Vector2i] (open cells)


func _generate_rocky(seed_: int) -> void:
	solid.clear()
	var n_hill := _noise(seed_, 0.025)
	var n_bump := _noise(seed_ + 1, 0.15)
	var n_mat := _noise(seed_ + 3, 0.06)
	var n_cave := _noise(seed_ + 2, 0.05)
	n_cave.fractal_octaves = 2
	_n_cluster = _noise(seed_ + 8, 0.07)
	_n_kelp = _noise(seed_ + 9, 0.045)
	var cx := W / 2
	surface.resize(W)
	for x in W:
		var h := S0 + n_hill.get_noise_1d(x) * 6.0 + n_bump.get_noise_1d(x) * 2.2
		if absf(x - cx) < 9:
			h = S0
		surface[x] = int(round(h))
	for x in W:
		var m := n_mat.get_noise_1d(x)
		for y in range(surface[x], H):
			var depth := y - surface[x]
			var mat: int
			if depth < 3:
				var sand: int = Mat.SAND
				mat = sand if m < -0.2 else (Mat.PEBBLES if m > 0.05 or rng.randf() < 0.25 else sand)
			elif depth < 6:
				mat = Mat.PEBBLES if m > -0.2 else Mat.HARDSAND
			else:
				mat = Mat.SEDIMENT if depth < 44 else Mat.CAVE
			solid[Vector2i(x, y)] = mat
	var keep_clear := func(x: int) -> bool: return absf(x - cx) < 13
	var bg_wall := {}                                # background rock (walls only), laid after wall.clear()
	# --- broad low mounds the seabed rolls over
	for i in 7:
		var mx := rng.randi_range(10, W - 11)
		if keep_clear.call(mx):
			continue
		var rx := rng.randf_range(7.0, 15.0)
		_blob(mx, surface[mx] + 1.0, rx, rng.randf_range(3.0, 5.5))
	# --- pillar groups (fewer and shorter than before); about half stand only as background
	#     towers: their rock is a wall you swim in front of
	var gx := 14
	while gx < W - 14:
		gx += rng.randi_range(22, 40)
		if keep_clear.call(gx) or keep_clear.call(gx + 10):
			continue
		var back := rng.randf() < 0.5
		var n := 1 if back else rng.randi_range(1, 3)
		var before := {}
		if back:
			before = solid.duplicate()
		var px := gx
		for i in n:
			if px >= W - 6:
				break
			var tall := rng.randi_range(14, 26) if back else rng.randi_range(12, 32)
			_pillar(px, rng.randi_range(3, 5) if back else rng.randi_range(3, 7), tall, rng.randf() < 0.5, rng.randf() < 0.45)
			px += rng.randi_range(7, 14)
		if not back and n >= 2 and rng.randf() < 0.4:    # a fallen slab bridging two pillars
			var by := surface[gx] - rng.randi_range(7, 11)
			for xx in range(gx, mini(px - 6, W - 2) + 1):
				for yy in range(by, by + 2):
					solid[Vector2i(xx, yy)] = Mat.SEDIMENT
		if back:
			for q in solid.keys():
				if not before.has(q):
					solid.erase(q)
					bg_wall[q] = true
		gx = px
	# --- rock terraces: a flat-topped cliff with shelves stepping down one side and dark
	#     rock wall behind the hollows under them
	for i in 5:
		var tx := rng.randi_range(14, W - 26)
		if keep_clear.call(tx) or keep_clear.call(tx + 12):
			continue
		_terrace(tx, 1 if rng.randf() < 0.5 else -1, bg_wall)
	# --- boulders, partly buried, sometimes stacked
	for i in 34:
		var bx := rng.randi_range(4, W - 5)
		if keep_clear.call(bx):
			continue
		var rx := rng.randf_range(1.5, 5.5)
		var ry := rx * rng.randf_range(0.6, 0.9)
		var by := surface[bx] - ry * rng.randf_range(0.1, 0.6)
		_blob(bx, by, rx, ry)
		if rng.randf() < 0.35:
			var r2 := rx * rng.randf_range(0.45, 0.7)
			_blob(bx + rng.randf_range(-1, 1), by - ry - r2 * 0.6, r2, r2 * 0.8)
	# --- angular outcrops with sharp edges
	for i in 14:
		var ox := rng.randi_range(6, W - 7)
		if keep_clear.call(ox):
			continue
		var pts := PackedVector2Array()
		var rr := rng.randf_range(3.0, 8.0)
		var k := rng.randi_range(4, 6)
		for j in k:
			var a := TAU * j / k + rng.randf_range(-0.3, 0.3)
			pts.append(Vector2(cos(a) * rr * rng.randf_range(0.6, 1.3), sin(a) * rr * rng.randf_range(0.5, 1.0)))
		var oy := surface[ox] - rr * 0.3
		for yy in range(int(oy - rr * 1.3), int(oy + rr) + 1):
			for xx in range(int(ox - rr * 1.4), int(ox + rr * 1.4) + 1):
				if xx > 0 and xx < W - 1 and Geometry2D.is_point_in_polygon(Vector2(xx - ox, yy - oy), pts):
					solid[Vector2i(xx, yy)] = Mat.SEDIMENT
	# --- slab shelters: a flat rock roof on two supports, dark space underneath
	for i in 6:
		var sx := rng.randi_range(8, W - 20)
		if keep_clear.call(sx) or keep_clear.call(sx + 12):
			continue
		var span := rng.randi_range(8, 13)
		var gap := rng.randi_range(3, 4)
		var top := mini(surface[sx], surface[sx + span]) - gap - 2
		for xx in range(sx, sx + span + 1):
			for yy in range(top, top + 2):
				solid[Vector2i(xx, yy)] = Mat.SEDIMENT
		for leg in [sx, sx + span - 1]:
			for xx in range(leg, leg + 2):
				for yy in range(top + 2, surface[xx] + 1):
					solid[Vector2i(xx, yy)] = Mat.SEDIMENT
	_rock_caves.clear()
	_rock_links.clear()
	_rock_zones.clear()
	if sea_extra() > 0:                             # newer worlds: 1-2 stacked surface cave complexes
		_rocky_caves(seed_, bg_wall)
	for x in W:                                     # surface = topmost block per column
		for y in range(0, H):
			if solid.has(Vector2i(x, y)):
				surface[x] = y
				break
	# --- crevices: narrow 1-wide slots cut down into big rocks (too narrow for the player)
	for i in 40:
		var cxx := rng.randi_range(4, W - 5)
		var top := surface[cxx]
		var p := Vector2i(cxx, top)
		if solid.get(p, -1) != Mat.SEDIMENT or not solid.has(p + Vector2i.LEFT) or not solid.has(p + Vector2i.RIGHT):
			continue
		for d in rng.randi_range(2, 4):
			var q := p + Vector2i(0, d)
			if solid.has(q + Vector2i(-1, 0)) and solid.has(q + Vector2i(1, 0)) and solid.has(q + Vector2i(0, 1)):
				solid.erase(q)
	for p in solid.keys():                          # no lone floating blocks
		if p.y < S0 + 4 and not solid.has(p + Vector2i.UP) and not solid.has(p + Vector2i.DOWN) \
				and (not solid.has(p + Vector2i.LEFT) or not solid.has(p + Vector2i.RIGHT)):
			solid.erase(p)
	for x in W:
		for y in range(0, H):
			if solid.has(Vector2i(x, y)):
				surface[x] = y
				break
	for p in solid.keys():
		var depth: int = p.y - surface[p.x]
		if depth > 14 and depth < CAVE_TOP and n_cave.get_noise_2d(p.x, p.y) > 0.42 - depth * 0.002 and not _in_rock_cave(p):
			solid.erase(p)
	wall.clear()
	for x in W:
		var g := S0 + int(n_hill.get_noise_1d(x) * 6.0)
		for y in range(maxi(g, surface[x]) + 3, H):
			var depth := y - g
			wall[Vector2i(x, y)] = Mat.PEBBLES if depth < 6 else (Mat.SEDIMENT if depth < 44 else Mat.CAVE)
	for q in bg_wall:
		if not solid.has(q):
			wall[q] = Mat.SEDIMENT
	for y in range(-1, H + 1):
		solid[Vector2i(-1, y)] = Mat.CAVE
		solid[Vector2i(W, y)] = Mat.CAVE
	for x in range(-1, W + 1):
		solid[Vector2i(x, H)] = Mat.CAVE
		solid[Vector2i(x, -1)] = Mat.CAVE


## Rocky surface cave complexes (newer worlds, own rng): a long rock mass on the seabed holding
## 2-3 levels of winding tunnels stacked on top of each other, open at both ends, joined by
## shafts and a chamber or two where they open right up; one shaft from the lowest level drops
## through the seabed to the tunnel maze below (`_rock_links`, joined in by `_rocky_under`).
## Boxes in `_rock_caves` (habitats rock_cave / rock_cave_open in `_index_rocky`).
const ROCK_CAVE_W := [40, 60]       # mass width in tiles
const ROCK_CAVE_H := [22, 30]       # mass height over the seabed
var _rock_caves: Array = []         # Rect2i per complex (this chunk)
var _rock_links: Array = []         # Vector2 shaft bottoms for _rocky_under
var _rock_zones: Array = []         # structure log entries (kind rock_cave), added in _structures_pre


func _rocky_caves(seed_: int, bg: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_ * 7 + 9311
	var cx := W / 2
	var n := 2 if r.randf() < 0.6 else 1
	var xs: Array = []
	for t in 60:
		if xs.size() >= n:
			break
		var x := r.randi_range(44, W - 45)
		if absi(x - cx) < 46:
			continue
		var ok := true
		for o in xs:
			if absi(x - int(o)) < 110:
				ok = false
		if ok:
			xs.append(x)
	var keep := rng                                   # _blob / _curve_tunnel draw from rng: lend ours
	rng = r
	for x in xs:
		_rock_cave_at(int(x), r, bg)
	rng = keep


func _rock_cave_at(mx: int, r: RandomNumberGenerator, bg: Dictionary) -> void:
	var w := r.randi_range(ROCK_CAVE_W[0], ROCK_CAVE_W[1])
	var h := r.randi_range(ROCK_CAVE_H[0], ROCK_CAVE_H[1])
	var x0 := clampi(mx - w / 2, 8, W - 9 - w)
	var x1 := x0 + w
	var base := 0
	for x in range(x0, x1 + 1):
		base = maxi(base, surface[x])
	# the mass: a rolling top profile filled down to the seabed, softened by blobs on top
	var ph := r.randf() * TAU
	var tops := {}                                               # column -> top row of the mass
	var hump := func(x: float) -> float:
		var t := clampf((float(x) - x0) / float(w), 0.0, 1.0)
		return pow(sin(t * PI), 0.45)                            # steep ends, broad top
	for x in range(x0, x1 + 1):
		var top := base - int(round(h * float(hump.call(x)) + sin(x * 0.4 + ph) * 1.4 + sin(x * 1.1 + ph * 2.0) * 0.7))
		tops[x] = top
		for y in range(top, surface[x] + 1):
			solid[Vector2i(x, y)] = Mat.SEDIMENT
	for i in r.randi_range(4, 7):
		var bx := r.randf_range(x0 + 4, x1 - 4)
		_blob(bx, base - h * float(hump.call(bx)) + 1.0, r.randf_range(3.0, 7.0), r.randf_range(2.0, 3.5))
	# tunnel levels stacked under the profile (a roof of 4+ everywhere), each dipping out to the
	# seabed past both ends of the mass
	var levels := clampi(int((h - 9) / 8) + 1, 2, 4)                 # 8+ rows apart, a roof of 5+ over the top one
	var gap := float(h - 9) / float(levels - 1)
	var level_y := func(i: int, _x: float) -> float:
		return base - 3.0 - gap * i
	var ys: Array = []
	for i in levels:
		var amp := r.randf_range(0.5, 1.0)
		var lph := r.randf() * TAU
		var rad := r.randf_range(1.5, 1.8)
		var prev := Vector2(x0 - 7, float(level_y.call(i, x0)))
		var x := float(x0 - 7)
		while x <= x1 + 7:                          # straight through: it comes out the flanks at its own height
			x += 3.0
			var p := Vector2(x, float(level_y.call(i, x)) + sin(x * 0.17 + lph) * amp)
			if p.y > float(tops.get(int(x), -999)) + 3.0 or prev.y > float(tops.get(int(prev.x), -999)) + 3.0 \
					or not tops.has(int(x)):
				_rock_carve_line(prev, p, rad)
			prev = p
		ys.append(float(level_y.call(i, (x0 + x1) * 0.5)))
	# shafts between neighbouring levels
	for i in levels - 1:
		for k in r.randi_range(2, 3):
			var sx := r.randf_range(x0 + w * 0.2, x1 - w * 0.2)
			_rock_carve_line(Vector2(sx, level_y.call(i, sx)), Vector2(sx + r.randf_range(-4, 4), level_y.call(i + 1, sx)), r.randf_range(1.5, 1.9))
	# where it opens right up: big chambers spanning two levels
	for k in (1 if r.randf() < 0.6 else 0):
		var i := r.randi_range(0, levels - 2)
		var cxx := r.randf_range(x0 + w * 0.25, x1 - w * 0.25)
		var c := Vector2(cxx, (float(level_y.call(i, cxx)) + float(level_y.call(i + 1, cxx))) * 0.5)
		var rx := r.randf_range(4.0, 6.0)
		var ry := minf(r.randf_range(3.0, 4.5), (float(level_y.call(i, cxx)) - float(level_y.call(i + 1, cxx))) * 0.5 + 2.0)
		for yy in range(int(c.y - ry) - 1, int(c.y + ry) + 2):
			for xx in range(int(c.x - rx) - 1, int(c.x + rx) + 2):
				if yy > int(tops.get(xx, -999)) + 3 and pow((xx - c.x) / rx, 2) + pow((yy - c.y) / ry, 2) <= 1.0 + r.randf_range(-0.1, 0.05):
					solid.erase(Vector2i(xx, yy))
	# the way down: from the lowest level through the seabed to the tunnel maze below
	var dx := r.randf_range(x0 + w * 0.3, x1 - w * 0.3)
	var p := Vector2(dx, level_y.call(0, dx))
	var bottom := float(S0 + 4 + CAVE_TOP + 5)
	var ang := PI / 2.0
	while p.y < bottom:
		var q := p + Vector2(cos(ang), sin(ang)) * 3.0
		_rock_carve_line(p, q, 1.8)
		p = q
		ang = clampf(ang + r.randf_range(-0.4, 0.4), 1.0, 2.1)
	_rock_links.append(p)
	# dark rock behind every hollow under the profile (and down the shaft)
	for x in range(x0 - 8, x1 + 9):
		var top: int = int(tops.get(x, base - 1))
		for y in range(top, int(bottom) + 3):
			var c2 := Vector2i(x, y)
			if not solid.has(c2):
				bg[c2] = true
	_rock_caves.append(Rect2i(x0 - 8, base - h - 3, w + 16, h + 6))
	_rock_zones.append({"kind": "rock_cave", "c": Vector2i(int(dx), int(level_y.call(0, dx)))})


func _in_rock_cave(p: Vector2i) -> bool:
	for b in _rock_caves:
		if (b as Rect2i).grow(2).has_point(p):
			return true
	return false


func _rock_carve_line(a: Vector2, b: Vector2, rad: float) -> void:
	var steps := int(a.distance_to(b) * 2.0) + 1
	var ri := int(ceil(rad))
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		for oy in range(-ri, ri + 1):
			for ox in range(-ri, ri + 1):
				if ox * ox + oy * oy > rad * rad:
					continue
				var c := Vector2i(int(round(p.x)) + ox, int(round(p.y)) + oy)
				if c.x > 1 and c.x < W - 2 and c.y > 1 and c.y < H - 4:
					solid.erase(c)


func _blob(cx: float, cy: float, rx: float, ry: float, mat: int = Mat.SEDIMENT) -> void:
	for yy in range(int(cy - ry) - 1, int(cy + ry) + 2):
		for xx in range(int(cx - rx) - 1, int(cx + rx) + 2):
			if xx < 1 or xx > W - 2:
				continue
			var d := pow((xx - cx) / rx, 2) + pow((yy - cy) / ry, 2)
			if d <= 1.0 + rng.randf_range(-0.12, 0.08):
				solid[Vector2i(xx, yy)] = mat


## Tall stone pillar from the seabed: tapering, rough or smooth sides, eroded / broken top,
## sometimes a wider capstone.
## Rocky terrace at column x: a flat-topped cliff 7-11 tall, then 2-3 shelves (2 thick)
## jutting out toward `dir`, each lower than the last, with rock wall filling the space behind
## and under them (bg).
func _terrace(x: int, dir: int, bg: Dictionary) -> void:
	var base := surface[x]
	var cw := rng.randi_range(4, 7)
	var top := base - rng.randi_range(7, 11)
	var x0 := x if dir > 0 else x + 12
	for xx in range(x0 - cw / 2, x0 + cw / 2 + 1):        # the cliff
		for yy in range(top + (1 if rng.randf() < 0.25 else 0), surface[clampi(xx, 0, W - 1)] + 1):
			if xx > 0 and xx < W - 1:
				solid[Vector2i(xx, yy)] = Mat.SEDIMENT
	var sy := top + rng.randi_range(1, 2)
	var sx := x0 + dir * (cw / 2 + 1)
	for k in rng.randi_range(2, 3):                       # shelves off the cliff face, longer lower down
		var ln := rng.randi_range(3, 5) + k * rng.randi_range(2, 3)
		for j in range(0, ln + 1):
			var xx := sx + dir * j
			if xx < 2 or xx > W - 3 or sy >= surface[xx] - 2:
				break
			var thick := 2 if j < ln - 1 else 1                 # the lip thins at the tip
			for yy in range(sy, sy + thick):
				solid[Vector2i(xx, yy)] = Mat.SEDIMENT
			for yy in range(sy + thick, surface[xx] + 1):      # dark rock behind the hollow
				bg[Vector2i(xx, yy)] = true
		sy += rng.randi_range(3, 4)


func _pillar(x: int, w: int, h: int, rough: bool, broken: bool) -> void:
	var base := surface[clampi(x, 0, W - 1)] + 1
	var lean := rng.randf_range(-0.08, 0.08)
	var cap := not broken and rng.randf() < 0.3
	var ph := rng.randf() * TAU
	for i in h:
		var y := base - i
		var t := float(i) / h
		var half := w * 0.5 * (1.0 - 0.25 * t) * (1.0 + 0.7 * pow(1.0 - t, 6.0))
		if rough:                                   # smooth erosion bands, not per-row noise
			half += sin(i * 0.35 + ph) * 0.8 + sin(i * 0.9 + ph * 2.0) * 0.35
		var c := x + i * lean
		if broken and t > 0.9:
			half *= rng.randf_range(0.3, 1.0)
		for xx in range(int(round(c - half)), int(round(c + half)) + 1):
			if xx > 0 and xx < W - 1:
				solid[Vector2i(xx, y)] = Mat.SEDIMENT
	if cap:
		var top := base - h
		_blob(x + h * lean, top, w * 0.9 + 1.0, 1.6)


## Index the open cells creatures live in: rock tops, pebbles, sand, crevices, walls, boulders.
func _index_rocky() -> void:
	for k in ["rocktop", "pebble", "sand", "crevice", "wall", "boulder", "floor", "rock_cave", "rock_cave_open"]:
		_cells[k] = []
	for bx in _rock_caves:                            # inside the surface cave complexes
		var b: Rect2i = bx
		for y in range(b.position.y, b.end.y):
			for x in range(maxi(b.position.x, 2), mini(b.end.x, W - 2)):
				var c := Vector2i(x, y)
				if solid.has(c) or not wall.has(c):
					continue
				var roofed := false
				for k in range(1, 7):
					if solid.has(c + Vector2i(0, -k)):
						roofed = true
						break
				if not roofed:
					continue
				if solid.has(c + Vector2i.DOWN):
					_cells.rock_cave.append(c)
				elif not solid.has(c + Vector2i.UP) and not solid.has(c + Vector2i(0, 2)):
					_cells.rock_cave_open.append(c)
	for p in solid.keys():
		if p.x < 2 or p.x > W - 3 or p.y < 2 or p.y >= H - 1:
			continue
		var up: Vector2i = p + Vector2i.UP
		var m: int = solid[p]
		var exposed: bool = p.y <= surface[p.x] + 2
		if not solid.has(up) and exposed:
			_cells.floor.append(up)
			if solid.has(up + Vector2i.LEFT) and solid.has(up + Vector2i.RIGHT):
				_cells.crevice.append(up)
			elif m == Mat.SEDIMENT:
				_cells.rocktop.append(up)
				if p.y < surface[p.x] + 1 and _rock_mass(p) > 10:
					_cells.boulder.append(up)
			elif m == Mat.PEBBLES:
				_cells.pebble.append(up)
			elif m == Mat.SAND or m == Mat.GOLDSAND:
				_cells.sand.append(up)
		if m == Mat.SEDIMENT and exposed:
			for side in [Vector2i.LEFT, Vector2i.RIGHT]:
				var q: Vector2i = p + side
				if not solid.has(q) and solid.has(p + Vector2i.UP) and solid.has(p + Vector2i.DOWN):
					_cells.wall.append(q)


func _rock_mass(p: Vector2i) -> int:
	var n := 0
	for dy in range(0, 3):
		for dx in range(-2, 3):
			if solid.get(p + Vector2i(dx, dy), -1) == Mat.SEDIMENT:
				n += 1
	return n


## Rocky Reef floor dressing: pebbles, stone chips and shells on sand / pebble beds, algae
## on rock tops, rubble.
func _decorate_rocky() -> void:
	var used := {}
	for y in range(1, H):
		for x in range(1, W - 1):
			var p := Vector2i(x, y)
			if used.has(p) or not _floor(p) or absf(x - W / 2) < 3:
				continue
			var cave := y > surface[x] + 3
			var mat: int = solid[p]
			var r := rng.randf()
			var kind := ""
			if cave:
				kind = "cave" if r < 0.12 else ""
			elif mat == Mat.SEDIMENT:
				kind = "shards" if r < 0.45 else ("algae" if r < 0.58 else ("rocky_floor" if r < 0.66 else ""))
			else:
				kind = "rocky_floor" if r < 0.42 else ("sand" if r < 0.5 else "")
			if kind == "" and not cave and rng.randf() < 0.18:
				_place_rubble(p, used)
				continue
			if kind == "":
				continue
			var list: Array = decor_defs[kind]
			var d: Dictionary = _kelp_variety(list[rng.randi() % list.size()], p)
			var nodes := _place(d, p, cave)
			used[p] = true
			_register(p, nodes)


func _stamp_alcove(ax: int) -> void:
	# a dry pocket in the hill, opening toward the clearing: first-home spot
	for x in range(ax - 6, ax + 4):
		for y in range(S0 - 6, S0):
			solid.erase(Vector2i(x, y))
	for x in range(ax + 4, ax + 14):
		for y in range(S0 - 4, S0):
			solid.erase(Vector2i(x, y))


## The Beginner Reef's landmark arch (always there, 24 tiles east of spawn; the vent and lab keep
## clear of it): a tall coral arch over a lining of carved reef stone, a marble keystone with a
## coral lantern on a chain under it and blue banners (_arch_dress), glowing coral along its crown
## and a fish statue at each foot.
var _arch_x := -1
var _arch_base := 0


func _stamp_arch(ax: int) -> void:
	var base := surface[ax]
	_arch_x = ax
	_arch_base = base
	for x in range(ax - 12, ax + 13):
		for y in range(base - 19, base + 1):
			var dx := float(x - ax)
			var dy := float(base - y)
			var od := pow(dx / 11.0, 2) + pow(dy / 18.0, 2)
			var idd := pow(dx / 6.0, 2) + pow(dy / 13.0, 2)
			var c := Vector2i(x, y)
			if od <= 1.0 and idd > 1.0:
				solid[c] = Mat.REEF if idd < 1.45 else Mat.CORAL
			elif idd <= 1.0 and y < base:
				solid.erase(c)
	for dx in range(-1, 2):                                   # the keystone
		solid[Vector2i(ax + dx, base - 13)] = Mat.MARBLE
	solid[Vector2i(ax, base - 14)] = Mat.MARBLE
	for x in range(ax - 12, ax + 13):      # make sure pillars stand on ground
		for y in range(base, base + 4):
			if not solid.has(Vector2i(x, y)):
				solid[Vector2i(x, y)] = Mat.SAND


func _arch_dress() -> void:
	if _arch_x < 0:
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed0, "arch"])
	var keep := rng
	rng = r
	var ax := _arch_x
	var base := _arch_base
	_clear_decor(func(q): return absi(q.x - ax) <= 14 and q.y >= base - 21 and q.y <= base)
	for x in range(ax - 11, ax + 12):                         # glowing coral along its crown
		var y := base - 21
		while y < base and not solid.has(Vector2i(x, y)):
			y += 1
		if y < base - 6 and rng.randf() < 0.55:
			_put("glow" if rng.randf() < 0.6 else "coral", Vector2i(x, y))
	for y in range(base - 12, base - 9):                      # a lantern on a chain from the keystone
		ropes[Vector2i(ax, y)] = "chain"
	_prop("res://assets/items/coral_lantern.png", Vector2i(ax, base - 10), true, 1,
			"res://assets/items/coral_lantern_glow.png", Color(1.0, 0.65, 0.85))
	for bx in [ax - 3, ax + 3]:                               # banners under the inner arch
		var cy := base - 2
		while cy > base - 16 and not solid.has(Vector2i(bx, cy)):
			cy -= 1
		_prop("res://assets/items/banner_blue_wave.png", Vector2i(bx, cy), true, 6)
	for sx in [ax - 13, ax + 13]:                             # a fish statue at each foot
		_put("ancient_fish", Vector2i(sx, int(surface[sx])))
	rng = keep


func _worm(start: Vector2, ang: float, steps: int, r: float) -> void:
	var p := start
	var ri := int(ceil(r))
	for i in steps:
		for oy in range(-ri, ri + 1):
			for ox in range(-ri, ri + 1):
				if ox * ox + oy * oy <= r * r:
					solid.erase(Vector2i(p) + Vector2i(ox, oy))
		ang = clampf(ang + rng.randf_range(-0.3, 0.3), 0.35, 2.8)
		p += Vector2(cos(ang), sin(ang))


# =================================================================== painting
func _hash(p: Vector2i) -> int:
	return absi((p.x * 73856093) ^ (p.y * 19349663))


func _mask(p: Vector2i) -> int:
	var m := 0
	if _covers(p + Vector2i.UP, 4): m |= 1
	if _covers(p + Vector2i.RIGHT, 8): m |= 2
	if _covers(p + Vector2i.DOWN, 1): m |= 4
	if _covers(p + Vector2i.LEFT, 2): m |= 8
	return m


# =================================================================== half blocks & slopes
## Hammered shapes (Coral / Wooden / Iron Hammer; some generated by _shape_terrain).
## A hammer cycles full -> half -> the four slopes -> full.
const SHAPE_HALF := 1
const SHAPE_BR := 2           # slope: solid bottom-right triangle (rises to the right)
const SHAPE_BL := 3           # solid bottom-left (rises to the left)
const SHAPE_TR := 4           # solid top-right (ceiling)
const SHAPE_TL := 5           # solid top-left (ceiling)
## Which whole sides each shape fills (1 up, 2 right, 4 down, 8 left): a neighbour only hides
## its edge against a full side.
const SHAPE_SIDES := [15, 4, 6, 12, 3, 9]
const SHAPE_SOLIDS := [Mat.SAND, Mat.CORAL, Mat.REEF, Mat.CAVE, Mat.HARDSAND, Mat.GOLDSAND, Mat.MOSSROCK, Mat.SEDIMENT,
	Mat.PEBBLES, Mat.ICE, Mat.BLUEICE, Mat.SILT, Mat.FROSTROCK, Mat.WRECKSAND, Mat.GRAVEROCK, Mat.PLANTMUSH, Mat.DEEPFROST,
	Mat.DARKSTONE]


## Does solid cell q fill its side `side` (bit as in SHAPE_SIDES)?
func _covers(q: Vector2i, side: int) -> bool:
	if not solid.has(q):
		return false
	return SHAPE_SIDES[int(shape.get(q, 0))] & side != 0


## Is the point (world px) inside solid ground, shapes included?
## Rock as bosses see it: fish tank glass (tanks.cells) never stops or traps a boss.
func boss_solid(c: Vector2i) -> bool:
	return solid.has(c) and not (tanks != null and tanks.cells.has(c))


func boss_point_solid(pt: Vector2) -> bool:
	if tanks != null and tanks.cells.has(Vector2i((pt / TILE).floor())):
		return false
	return point_solid(pt)


func point_solid(pt: Vector2) -> bool:
	var c := Vector2i((pt / TILE).floor())
	if not solid.has(c):
		return door_shut.has(c)                       # a closed door stops creatures, shots and hits too
	var k := int(shape.get(c, 0))
	if k == 0:
		return true
	var lx := pt.x / TILE - c.x
	var ly := pt.y / TILE - c.y
	match k:
		SHAPE_HALF: return ly >= 0.5
		SHAPE_BR: return ly >= 1.0 - lx
		SHAPE_BL: return ly >= lx
		SHAPE_TR: return ly <= lx
		SHAPE_TL: return ly <= 1.0 - lx
	return true


## World-gen smoothing: one-block steps in floors and ceilings become slopes and lone bumps
## become half blocks - only in patches (SHAPE_PATCH of the area, by noise) and not every
## step inside them, so the terrain keeps its blocky feel. Never under decor, rubble,
## objects or ropes, in protected / no-build cells or by the spawn.
const SHAPE_PATCH := 0.0       # noise threshold (-1..1): 0 = about half the world
const SHAPE_CHANCE := 0.8      # chance a qualifying step inside a patch is shaped


func _shape_terrain() -> void:
	var n := _noise(_seed0 + 77, 0.045)
	var r := RandomNumberGenerator.new()
	r.seed = _seed0 + 78
	var S := func(q: Vector2i) -> bool: return solid.has(q)
	var moved := {}
	for c in solid.keys():
		var up := solid.has(c + Vector2i.UP)
		var dn := solid.has(c + Vector2i.DOWN)
		if up == dn:
			continue                                           # only floors and ceilings
		if not int(solid[c]) in SHAPE_SOLIDS or protected.has(c) or no_build.has(c):
			continue
		if absi(c.x - W / 2) < 12 or n.get_noise_2d(c.x, c.y) < SHAPE_PATCH:
			continue
		var lf: bool = S.call(c + Vector2i.LEFT)
		var rt: bool = S.call(c + Vector2i.RIGHT)
		var k := 0
		if not up and dn:                                      # a floor
			if objects.has(c + Vector2i.UP) or ropes.has(c + Vector2i.UP):
				continue
			var dl: bool = S.call(c + Vector2i(-1, 1))
			var dr: bool = S.call(c + Vector2i(1, 1))
			if not lf and rt and dl:
				k = SHAPE_BR
			elif lf and not rt and dr:
				k = SHAPE_BL
			elif not lf and not rt and dl and dr:
				k = SHAPE_HALF
		elif up and not dn:                                    # a ceiling
			if objects.has(c + Vector2i.DOWN) or ropes.has(c + Vector2i.DOWN):
				continue
			if not lf and rt and S.call(c + Vector2i(-1, -1)):
				k = SHAPE_TR
			elif lf and not rt and S.call(c + Vector2i(1, -1)):
				k = SHAPE_TL
		if k != 0 and r.randf() < SHAPE_CHANCE:
			shape[c] = k
			var dy := 4.0 if k == SHAPE_HALF else (3.0 if k <= SHAPE_BL else -3.0)
			for nd in deco.get(c, []):                     # decor settles onto the lower surface
				if is_instance_valid(nd) and not moved.has(nd):
					moved[nd] = true
					nd.position.y += dy
			var rb = rubble.get(c + Vector2i.UP)
			if k <= SHAPE_BL and rb != null and is_instance_valid(rb) and not moved.has(rb):
				moved[rb] = true
				rb.position.y += dy


## Hammer hit: the next shape in the cycle. Returns false when the block can't be shaped.
func hammer(p: Vector2i) -> bool:
	if tanks.pick_up(p):                                # a hammer on a tank picks it up (when empty)
		return true
	if not solid.has(p) or protected.has(p) or no_build.has(p):
		return false
	if not int(solid[p]) in SHAPE_SOLIDS and not int(solid[p]) in [Mat.HULL, Mat.DECK, Mat.BEAM, Mat.GLASS, Mat.IRON, Mat.GOLD, Mat.GOLDPLATE, Mat.MARBLE,
			Mat.FROSTBRICK, Mat.MOSSBRICK, Mat.CORALBRICK, Mat.GRAVEBRICK, Mat.SANDSTONE]:
		return false
	if objects.has(p + Vector2i.UP) or deco.has(p):
		return false                                   # something stands on it
	var k := (int(shape.get(p, 0)) + 1) % 6
	if k == 0:
		shape.erase(p)
	else:
		shape[p] = k
	_refresh(p)
	explore.cell_changed(p)
	return true


## Tiles are painted lazily in REG x REG regions as the camera comes near them (the world is
## too big to paint at once); regions on screen are painted at once, the ring around it one
## per frame.
const REG := 32
var _painted := {}                 # region -> true


func _paint() -> void:
	tiles.clear()
	walls.clear()
	_painted.clear()


func _paint_near() -> void:
	var half := get_viewport_rect().size * 0.5 / cam.zoom
	var c := cam.position
	var a := Vector2i(((c - half) / (TILE * REG)).floor())
	var b := Vector2i(((c + half) / (TILE * REG)).floor())
	var budget := 1
	for ry in range(a.y - 1, b.y + 2):
		for rx in range(a.x - 1, b.x + 2):
			var r := Vector2i(rx, ry)
			if _painted.has(r) or rx < -1 or ry < -1 or rx * REG > W or ry * REG > H:
				continue
			var on_screen := rx >= a.x and rx <= b.x and ry >= a.y and ry <= b.y
			if not on_screen:
				if budget <= 0:
					continue
				budget -= 1
			_paint_region(r)


func _paint_region(r: Vector2i) -> void:
	_painted[r] = true
	var x0 := r.x * REG
	var y0 := r.y * REG
	var dist := _light_box(x0, y0, x0 + REG - 1, y0 + REG - 1, LIGHT.size() + 1)
	for y in range(y0, y0 + REG):
		for x in range(x0, x0 + REG):
			var p := Vector2i(x, y)
			if solid.has(p):
				_paint_tile(p, int(dist.get(p, LIGHT.size())))
			if wall.has(p):
				_paint_wall(p)


## Distance into solid ground (capped at LIGHT.size()) for every block in the box
## [x0..x1] x [y0..y1] grown by `m`; exact for the cells at least LIGHT.size() inside it.
func _light_box(x0: int, y0: int, x1: int, y1: int, m: int) -> Dictionary:
	var dist := {}
	var q: Array[Vector2i] = []
	for y in range(y0 - m, y1 + m + 1):
		for x in range(x0 - m, x1 + m + 1):
			var p := Vector2i(x, y)
			if not solid.has(p):
				continue
			if not solid.has(p + Vector2i.UP) or not solid.has(p + Vector2i.DOWN) or not solid.has(p + Vector2i.LEFT) \
					or not solid.has(p + Vector2i.RIGHT) or not solid.has(p + Vector2i(1, 1)) or not solid.has(p + Vector2i(-1, 1)) \
					or not solid.has(p + Vector2i(1, -1)) or not solid.has(p + Vector2i(-1, -1)):
				dist[p] = 1
				q.append(p)
	var i := 0
	while i < q.size():
		var p := q[i]
		i += 1
		var dp: int = dist[p]
		if dp >= LIGHT.size():
			continue
		for d in DIRS4:
			var n := p + d
			if solid.has(n) and not dist.has(n) and n.x >= x0 - m and n.x <= x1 + m and n.y >= y0 - m and n.y <= y1 + m:
				dist[n] = dp + 1
				q.append(n)
	return dist


func _paint_tile(p: Vector2i, d: int) -> void:
	if tanks != null and tanks.cells.has(p):          # tank glass: drawn by tanks.gd as one piece
		tiles.erase_cell(p)
		return
	if not solid.has(p):
		tiles.erase_cell(p)
		shape.erase(p)
		return
	var lvl := mini(d - 1, LIGHT.size() - 1)
	if solid[p] == Mat.MAGMA:
		lvl = 0                         # magma glows
	elif solid[p] == Mat.GLASS:
		lvl = 0                         # clear glass: lit like open water, the wall behind shows through
	if solid[p] in ICY:
		lvl = mini(lvl, 3)              # ice is translucent: even deep inside a berg it keeps a cold glow
	if shape.has(p):
		tiles.set_cell(p, 1, Vector2i(int(shape[p]) - 1, int(solid[p]) * NV + _hash(p) % NV), lvl)
		return
	tiles.set_cell(p, 0, Vector2i(_mask(p), int(solid[p]) * NV + _hash(p) % NV), lvl)


func _paint_wall(p: Vector2i) -> void:
	if wall.has(p):
		walls.set_cell(p, 0, Vector2i(_hash(p) % NV, int(wall[p])))
	else:
		walls.erase_cell(p)


## Re-tile and re-light the neighbourhood of a changed cell. Light depth is capped at
## LIGHT.size(), so a box of radius R+cap is enough to get every cell within R right.
func _refresh(c: Vector2i) -> void:
	const R := 9
	if farm:
		farm.touch(c)
	_grass_check(c)
	_grass_check(c + Vector2i.UP)
	if coral:
		coral.check(c)
	var dist := _light_box(c.x - R, c.y - R, c.x + R, c.y + R, LIGHT.size() + 1)
	for y in range(c.y - R, c.y + R + 1):
		for x in range(c.x - R, c.x + R + 1):
			var p := Vector2i(x, y)
			_paint_tile(p, int(dist.get(p, LIGHT.size())))
	if _built:
		_remount_near(c)


# =================================================================== digging & building
func in_world(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < W and p.y < H


func _support(p: Vector2i) -> bool:
	if wall.has(p):
		return true
	for d in DIRS4:
		if solid.has(p + d):
			return true
	return false


func _clear_deco(p: Vector2i) -> void:
	if farm and farm.owns(p):
		farm.cut(p)                                  # a planted / sprouted plot (farm.gd)
		return
	if deco.has(p) and _built:
		deco_gone[p] = true
	if deco.has(p):
		var keep: Array = []
		for n in deco[p]:
			if is_instance_valid(n) and not n.is_queued_for_deletion() and n.is_inside_tree():
				if n.has_method("shatter"):
					n.shatter()           # giant kelp breaks apart and rains kelp
					continue
				if n is Sprite2D and not _in_glow(n):
					shatter_sprite(n)
				if n.has_meta("rubble_cells"):
					for c in n.get_meta("rubble_cells"):
						rubble.erase(c)
				if n.has_meta("drop"):
					spawn_drop(Vector2(p) * TILE + Vector2(4, -4), n.get_meta("drop"), int(n.get_meta("drop_n", 1)))
					if _built and str(n.get_meta("drop")) == "kelp_fiber" and randf() < farm.SEED_CHANCE:
						spawn_drop(Vector2(p) * TILE + Vector2(4, -6), "kelp_seed", 1)   # 1 in 10 kelp: a seed
				if n.has_meta("drop2"):
					spawn_drop(Vector2(p) * TILE + Vector2(4, -6), n.get_meta("drop2"), 1)
				if _built:
					keep.append(n)        # kept out of the world until it regrows
				else:
					n.queue_free()
		if not keep.is_empty():
			_dormant(p, keep)
		deco.erase(p)


## Removes a block; returns its material (or -1). Plants standing on it go too.
## Cut a plant standing in cell p (it is registered on the floor cell below).
func cut_plant(p: Vector2i) -> bool:
	var f := p + Vector2i.DOWN
	if solid.has(p) or not deco.has(f) or julium_at(p) != NO_CELL:
		return false
	_clear_deco(f)
	return true


func break_tile(p: Vector2i) -> int:
	if not solid.has(p) or not in_world(p):
		return -1
	var m: int = solid[p]
	if farm.take_crust(p):                           # plant mush: its algae crust drops too
		spawn_drop(Vector2(p) * TILE + Vector2(4, 2), "algae", 1)
	solid.erase(p)
	shape.erase(p)
	_clear_deco(p)
	_refresh(p)
	explore.cell_changed(p)
	return m


func can_place(p: Vector2i) -> bool:
	if not in_world(p) or solid.has(p) or objects.has(p) or no_build.has(p) or on_statue(p) or not _support(p):
		return false
	var cell := Rect2(Vector2(p) * TILE, Vector2(TILE, TILE))
	return not cell.intersects(Rect2(player.position - Vector2(4, 13), Vector2(8, 26)))


## Cells on or in front of the crab statue (its sprite + 1 block round the sides and top): no
## blocks, objects or ropes there.
func on_statue(c: Vector2i) -> bool:
	if not is_instance_valid(boss_statue):
		return false
	var r := Rect2(boss_statue.global_position, boss_statue.texture.get_size()).grow_individual(TILE, TILE, TILE, -1)
	return r.intersects(Rect2(Vector2(c) * TILE, Vector2(TILE, TILE)))


func place_tile(p: Vector2i, m: int) -> bool:
	if not can_place(p):
		return false
	solid[p] = m
	shape.erase(p)
	_clear_deco(p + Vector2i.DOWN)      # decor standing on the block below is crushed
	break_rubble(p)
	_refresh(p)
	explore.cell_changed(p)
	return true


func break_wall(p: Vector2i) -> int:
	if not wall.has(p) or solid.has(p):
		return -1
	var r: int = wall[p]
	wall.erase(p)
	_paint_wall(p)
	explore.cell_changed(p)
	if _built:
		_remount_near(p)
	return r


func place_wall(p: Vector2i, row: int) -> bool:
	if not in_world(p) or wall.has(p) or solid.has(p) or no_build.has(p) or on_statue(p):
		return false
	var ok := false
	for d in DIRS4:
		if wall.has(p + d) or solid.has(p + d):
			ok = true
	if not ok:
		return false
	wall[p] = row + NAT                          # a crafted wall (see NAT)
	_paint_wall(p)
	explore.cell_changed(p)
	return true


## Placeable objects. Lights (glow lanterns) take one cell on any surface or wall.
## Furniture (def.w x def.h cells, anchored bottom-left at the cursor) needs floor under
## every column; doors are 1x3 and block the way while closed.
## Hanging furniture (chandeliers, def.hang) is anchored top-left and hangs down; def.heights
## gives a per-column height (the Workshop: 4 wide, 2 tall, its pipe column 3).
func _object_cells(p: Vector2i, def: Dictionary) -> Array:
	var cells := []
	var hs: Array = def.get("heights", [])
	var down: bool = def.get("hang", false)
	for dx in int(def.get("w", 1)):
		var h: int = int(hs[dx]) if dx < hs.size() else int(def.get("h", 1))
		for dy in h:
			cells.append(p + Vector2i(dx, dy if down else -dy))
	return cells


## Why an object can't go at p ("" = it can): the checks place_object makes (also the big-furniture
## placement ghost in interact.gd). Training dummies are swum through, so they may go over you.
func place_check(p: Vector2i, def: Dictionary) -> String:
	var cells := _object_cells(p, def)
	var prect := Rect2(player.position - Vector2(4, 13), Vector2(8, 26))
	for c in cells:
		if not in_world(c):
			return "Can't build here"
		if objects.has(c):
			return "Something's in the way"
		if solid.has(c):
			return "Blocks in the way"
		if on_statue(c) or (no_build.has(c) and (def.get("door", false) or _nest_cells.has(c))):
			return "Can't build here"       # the arena allows furniture and lights, but no doors; a nest nothing
		if def.type == "furniture" and not def.has("fence") and not def.has("dummy") \
				and Rect2(Vector2(c) * TILE, Vector2(TILE, TILE)).intersects(prect):
			return "You're in the way"
	if def.has("fence"):                             # fences and poles: decor, like a background wall
		if not _fence_support(p):
			return "Needs support"
	elif def.get("hang", false):                     # chandeliers: under a ceiling, a chain or a rope
		var hung := false
		for dx in int(def.w):
			var q := p + Vector2i(dx, -1)
			if solid.has(q) or ropes.has(q):
				hung = true
		if not hung:
			return "Needs a ceiling"
	elif def.type == "furniture":
		for dx in int(def.w):
			if not solid.has(p + Vector2i(dx, 1)):
				return "Needs flat ground"
	elif not _support(p) and not ropes.has(p + Vector2i.UP):
		return "Needs support"                       # lanterns also hang from the end of a chain or rope
	return ""


## force: rebuilding a saved world (no checks against the player, the floor or the arena).
## Chest names (hud Name button): kept on the object, saved with it, shown over the chest while
## you are within CHEST_NAME_NEAR blocks (_tick_chest_label).
const CHEST_NAME_NEAR := 2.5
var _chest_label: Label


func chest_name(cell: Vector2i) -> String:
	return str(objects.get(cell, {}).get("name", ""))


func set_chest_name(cell: Vector2i, n: String) -> void:
	if not objects.has(cell):
		return
	var o: Dictionary = objects[cell]
	if n == "":
		o.erase("name")
	else:
		o["name"] = n


func _tick_chest_label() -> void:
	if _chest_label == null:
		_chest_label = Label.new()
		_chest_label.add_theme_font_override("font", Game.font)
		_chest_label.add_theme_font_size_override("font_size", 8)
		_chest_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6))
		_chest_label.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.1))
		_chest_label.add_theme_constant_override("outline_size", 2)
		_chest_label.z_index = 20
		_chest_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(_chest_label)
	var pp := player.global_position
	var best: Dictionary = {}
	var bd := CHEST_NAME_NEAR * TILE + 8.0
	var seen := {}
	var pc := Vector2i((pp / TILE).floor())
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			var o = objects.get(pc + Vector2i(dx, dy))
			if o == null or not o.has("name") or seen.has(o.origin):
				continue
			seen[o.origin] = true
			var d: Dictionary = Game.items[o.id]
			var w := int(d.get("w", 1))
			var ctr := Vector2(o.origin.x * TILE + w * TILE / 2.0, o.origin.y * TILE + 4.0)
			var dist := ctr.distance_to(pp)
			if dist < bd:
				bd = dist
				best = o
	if best.is_empty():
		_chest_label.visible = false
		return
	var d2: Dictionary = Game.items[best.id]
	var h := int(d2.get("h", 1))
	_chest_label.text = str(best.name)
	_chest_label.size = Vector2.ZERO
	_chest_label.reset_size()
	var w2 := int(d2.get("w", 1))
	_chest_label.position = Vector2(roundf(best.origin.x * TILE + w2 * TILE / 2.0 - _chest_label.size.x / 2.0),
			(best.origin.y - h + 1) * TILE - _chest_label.size.y - 1.0)
	_chest_label.visible = true


var _wavers: Array = []                # placed flag / banner sprites (frame sheets)
var _wave_t := 0.0
const WAVE_FPS := 7.0


var _bells: Array = []                 # placed Sunken Bell objects
var _lures: Array = []                 # rung bells: {at, until (ms)} - passive fish drift over
const BELL_R := 320.0
const BELL_TIME := 15.0


## Sunken Bell: a click rings it - it swings, sends out ripples and calls passive fish over.
func tap_bell(p: Vector2i) -> bool:
	if not objects.has(p) or not Game.items[objects[p].id].get("bell", false):
		return false
	var o: Dictionary = objects[p]
	if float(o.get("bell_t", 99.0)) < 0.6:
		return true                                    # still swinging hard from the last ring
	o.bell_t = 0.0
	var s: Sprite2D = o.sprite
	var at: Vector2 = s.global_position + Vector2(s.texture.get_width() / float(s.hframes) / 2.0, 10.0)
	_lures = _lures.filter(func(l): return l.at.distance_to(at) > 4.0)
	_lures.append({"at": at, "until": Time.get_ticks_msec() + int(BELL_TIME * 1000.0)})
	Game.popup.emit(at + Vector2(0, -16), "Dong!", Color(1.0, 0.88, 0.45))
	for k in 3:
		ripple(at, 36.0 + k * 20.0, k * 0.25, Color(1.0, 0.92, 0.6, 0.55))
	return true


func ripple(at: Vector2, radius: float, delay := 0.0, col := Color(1, 1, 1, 0.5)) -> void:
	var r := Node2D.new()
	r.set_script(preload("res://scripts/ripple.gd"))
	r.position = at
	r.r1 = radius
	r.delay = delay
	r.col = col
	r.z_index = 6
	decor_front.add_child(r)


func _tick_bells(delta: float) -> void:
	var keep: Array = []
	for o in _bells:
		var s = o.get("sprite")
		if s == null or not is_instance_valid(s):
			continue
		keep.append(o)
		var bt: float = float(o.get("bell_t", 99.0))
		if bt > 6.0:
			continue
		bt += delta
		o.bell_t = bt
		var ang := 0.32 * sin(bt * 8.0) * exp(-bt * 0.7)
		var n: int = s.hframes
		s.frame = clampi(roundi((ang + 0.32) / 0.64 * float(n - 1)), 0, n - 1)
	_bells = keep
	var now := Time.get_ticks_msec()
	_lures = _lures.filter(func(l): return now < int(l.until))


func _tick_wavers(delta: float) -> void:
	_tick_bells(delta)
	_wave_t += delta
	if _wave_t < 1.0 / WAVE_FPS:
		return
	_wave_t = 0.0
	var keep: Array = []
	for s in _wavers:
		if is_instance_valid(s) and s.is_inside_tree():
			s.frame = (s.frame + 1) % s.hframes
			keep.append(s)
	_wavers = keep


func place_object(p: Vector2i, id: String, force := false) -> bool:
	var def: Dictionary = Game.items[id]
	if def.has("tank"):                                  # fish tanks: a box of glass (tanks.gd)
		return tanks.place(p, def, force)
	var cells := _object_cells(p, def)
	if force:
		for c in cells:
			if not in_world(c) or objects.has(c):
				return false
	elif place_check(p, def) != "":
		return false
	var o := {"id": id, "nodes": [], "cells": cells, "origin": p, "open": false}
	if def.get("vault", false):
		o["storage"] = vault_storage                # every vault shares the world's one store
	elif def.has("chest"):
		var st: Array = []
		st.resize(int(def.chest))
		o["storage"] = st
	var s := Sprite2D.new()
	s.texture = def.world_tex if not def.has("sprite") else load("res://" + def.sprite)
	if def.has("fence"):
		s.centered = false                     # 8 px cell + 1 px each side to join onto a pole
		s.position = Vector2(p.x * TILE - 1, (p.y + 1) * TILE - s.texture.get_height())
	elif def.get("hang", false):
		s.centered = false
		s.position = Vector2(p.x * TILE - 1, p.y * TILE - 1)
	elif def.type == "furniture":
		s.centered = false
		# sink the 1px outline into the floor so legs touch the ground
		s.position = Vector2(p.x * TILE - 1, (p.y + 1) * TILE - s.texture.get_height() + 2)
	else:
		var th := float(s.texture.get_height())
		s.position = Vector2(p) * TILE + Vector2(TILE / 2, TILE / 2)
		if solid.has(p + Vector2i.DOWN):
			s.position.y = (p.y + 1) * TILE - th / 2.0 + 1.0       # stands on the floor
		elif solid.has(p + Vector2i.UP) or ropes.has(p + Vector2i.UP):
			s.position.y = p.y * TILE + th / 2.0 - 1.0             # hangs from the ceiling / chain / rope
	decor_back.add_child(s)
	o.nodes.append(s)
	o["sprite"] = s
	if def.get("crumpler", false):                  # the press's pumping rams (crumpler.gd)
		var pr := Node2D.new()
		pr.set_script(load("res://scripts/crumpler.gd"))
		pr.world = self
		pr.ram = load("res://" + str(def.ram))
		pr.rock = Game.items["reefrock"].world_tex
		pr.rock_col = mat_color(Mat.REEF)
		s.add_child(pr)
		o["press"] = pr
		_presses.append(o)
		pr.finished.connect(_crumpled.bind(o))
	if def.get("vat", false):                        # Algae Vat: liquid, motes and lights (vat.gd)
		farm.add_vat(o)
	if def.has("dummy"):                             # Training Dummies: hittable, wobble (dummy.gd)
		var dm := Node2D.new()
		dm.set_script(load("res://scripts/dummy.gd"))
		decor_back.add_child(dm)
		dm.setup(self, s, int(def.dummy))
		o.nodes.append(dm)
	if def.get("bell", false):                       # Sunken Bell: swing frames, rung by tap_bell
		s.hframes = int(def.get("frames", 5))
		s.frame = s.hframes / 2
		o["bell_t"] = 99.0
		_bells.append(o)
	if def.has("wave"):                              # flags / banners: a frame sheet rippling (_tick_wavers)
		s.hframes = int(def.wave)
		s.frame = posmod(p.x * 3 + p.y, s.hframes)
		_wavers.append(s)
	if def.get("sundial", false):                    # the Sundial: its hand and glows (sundial.gd)
		var dial := Node2D.new()
		dial.set_script(load("res://scripts/sundial.gd"))
		s.add_child(dial)
		dial.setup(self)
		o["dial"] = dial
		_sundials.append(o)
	var gp := "res://assets/items/%s_glow.png" % id
	if def.has("sprite"):
		gp = "res://" + str(def.sprite).replace(".png", "_glow.png")
	if def.type == "light" or def.has("light_col"):
		var furn: bool = def.type == "furniture"
		if ResourceLoader.exists(gp):
			var g := Sprite2D.new()
			g.texture = load(gp)
			g.centered = not furn
			g.position = s.position
			g.material = _sway_mat(0.0, true)
			glow_layer.add_child(g)
			o.nodes.append(g)
			o["glow"] = g
		var l := PointLight2D.new()
		l.texture = _light_tex
		l.texture_scale = 0.5 * float(def.get("light", 1.0))
		l.energy = 1.1
		l.color = Color(0.65, 1.0, 0.9) if not def.has("light_col") else Color(str(def.light_col))
		l.position = s.position + (s.texture.get_size() / 2.0 if furn else Vector2.ZERO)
		if def.has("light_at"):                        # lamps, chandeliers, the workshop lamp
			l.position = s.position + Vector2(1, 1) + Vector2(def.light_at[0], def.light_at[1])
		o["light"] = l
		if furn and def.has("light") and not def.get("resonant", false):
			l.texture_scale = 0.5 * float(def.light)    # a steady glow in the set's colour
		elif furn:                                     # furnace: glows like a fire
			l.texture_scale = 0.9
			if def.get("resonant", false):             # resonant crystal: only a small pulsing glow
				l.texture_scale = 0.22
				l.energy = 0.7
			_patches.append({"l": l, "g": null, "ph": randf() * 100.0, "base": l.texture_scale})
		decor_back.add_child(l)
		o.nodes.append(l)
		if def.type == "light":                        # torches / lanterns: floor, side block, ceiling or wall
			o["mount"] = _light_mount(p, def)
			_mount_light(o)
		if def.get("flicker", false):                  # glow patch: a slow, uneven, living pulse
			l.color = Color(0.45, 1.0, 0.8)
			_patches.append({"l": l, "g": o.nodes[o.nodes.size() - 2] if o.nodes.size() > 2 else null,
					"ph": randf() * 100.0, "base": l.texture_scale})
	if def.get("door", false):
		var body := StaticBody2D.new()
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = Vector2(TILE, TILE * 3)
		cs.shape = rs
		body.add_child(cs)
		body.position = Vector2(p.x * TILE + 4, (p.y - 1) * TILE + 4)
		add_child(body)
		o.nodes.append(body)
		o["body"] = cs
		for c in cells:
			door_shut[c] = true
	for c in cells:
		objects[c] = o
		explore.cell_changed(c)
	if coral and _built:                              # built over: the coral there goes (2 blocks round a chest)
		var near: Array = cells
		if def.has("chest"):
			near = []
			for c in cells:
				for dy in range(-2, 3):
					for dx in range(-2, 3):
						near.append(c + Vector2i(dx, dy))
		coral.clear_cells(near)
	if def.get("lamp", false):
		o["on"] = true
	if def.has("fence"):
		_fence_refresh(p)
	return true


# ------------------------------------------------------------------ fences, lamps, chest lids
## Fences (tall / short) and wood poles: decor you swim through. A fence joins whatever fence or
## pole stands beside it (rails run to that edge, one pixel further onto a pole); a pole stack
## shows its pointed top only on the highest piece.
func _fence_kind(c: Vector2i) -> String:
	return str(Game.items[objects[c].id].get("fence", "")) if objects.has(c) else ""


func _fence_support(p: Vector2i) -> bool:
	if solid.has(p + Vector2i.DOWN) or wall.has(p):
		return true
	for d in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if _fence_kind(p + d) != "":
			return true
	return false


func _fence_join(c: Vector2i) -> int:
	var k := _fence_kind(c)
	return 0 if k == "" else (2 if k == "pole" else 1)


func _fence_look(o: Dictionary) -> void:
	var p: Vector2i = o.origin
	var path: String
	if str(Game.items[o.id].fence) == "pole":
		path = "res://assets/items/fence/wood_pole_%s.png" % ("mid" if _fence_kind(p + Vector2i.UP) == "pole" else "top")
	else:
		path = "res://assets/items/fence/%s_%d%d.png" % [o.id, _fence_join(p + Vector2i.LEFT), _fence_join(p + Vector2i.RIGHT)]
	o.sprite.texture = load(path)


func _fence_refresh(p: Vector2i) -> void:
	var done := {}
	for d in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP]:
		var c: Vector2i = p + d
		if _fence_kind(c) != "" and not done.has(objects[c].origin):
			done[objects[c].origin] = true
			_fence_look(objects[c])


## Lamps: right-click switches them; off = no light, no glow, the unlit sprite.
func toggle_lamp(p: Vector2i) -> bool:
	if not objects.has(p) or not Game.items[objects[p].id].get("lamp", false):
		return false
	_set_lamp(objects[p], not objects[p].get("on", true))
	return true


func _set_lamp(o: Dictionary, on: bool) -> void:
	var def: Dictionary = Game.items[o.id]
	o["on"] = on
	o.sprite.texture = def.world_tex if on else load("res://" + str(def.sprite_off))
	for k in ["glow", "light"]:
		if o.has(k) and is_instance_valid(o[k]):
			o[k].visible = on
	dust.puff(o.sprite.position + Vector2(5, 6), Vector2(0, -3), Color(def.light_col) if on else Color(0.5, 0.5, 0.6), 2)


## Chest lids: the chest being looked into opens over 0.2 s (closed -> half -> open) and closes
## again the same way when its window shuts.
const LID_TIME := 0.2
var _lids := {}


## The Crumpler: whatever is left in its one slot when its window closes is crushed into the
## same number of Reef Rock (2 s, crumpler.gd), which then drops out of its chute.
var _presses: Array = []
var _sundials: Array = []            # placed Sundials (their object dicts)


## Everything a player attack can hit: creatures, plus props (group "props": Training Dummies,
## floating Kelp Cushions), which have hurt() / hit_radius() (/ hit_test) like creatures do.
func targets() -> Array:
	return Game.targets()


var biog_balls: Array = []           # thrown Biog Balls, oldest first (biog_ball.gd MAX)
var cushions: Array = []             # floating Kelp Cushions, oldest first (cushion.gd MAX at once)
var _dial_t := 0.0


## Within 10 tiles of a placed Sundial the HUD shows the time (Game.near_sundial).
func _tick_sundials(delta: float) -> void:
	_dial_t -= delta
	if _dial_t > 0.0:
		return
	_dial_t = 0.25
	var near := false
	for o in _sundials.duplicate():
		if not is_instance_valid(o.get("dial")) or not objects.has(o.origin):
			_sundials.erase(o)
			continue
		var c := (Vector2(o.origin) + Vector2(1, -1.5)) * TILE
		if c.distance_to(player.global_position) < SUNDIAL_NEAR * TILE:
			near = true
	Game.near_sundial = near


func _tick_crumplers() -> void:
	for i in range(_presses.size() - 1, -1, -1):
		var o: Dictionary = _presses[i]
		if not objects.has(o.origin) or objects[o.origin] != o or not is_instance_valid(o.press):
			_presses.remove_at(i)
			continue
		if o.press.crushing() or o.storage[0] == null or (Game.chest != null and Game.chest == o.storage):
			continue
		o["crush_n"] = int(o.storage[0].n)
		o["crush_id"] = "coralstone" if str(o.storage[0].id) == "coral" else "reefrock"   # coral -> Coral Blocks
		o.storage[0] = null
		o.press.crush()


func _crumpled(o: Dictionary) -> void:
	var n: int = int(o.get("crush_n", 0))
	o["crush_n"] = 0
	if n <= 0 or not objects.has(o.origin) or objects[o.origin] != o:
		return
	var at := Vector2(o.origin) * TILE + Vector2(17, -4)
	var out: String = str(o.get("crush_id", "reefrock"))
	var stack: int = int(Game.items[out].get("stack", 999))
	while n > 0:
		var k := mini(n, stack)
		spawn_drop(at, out, k)
		n -= k


func _tick_lids(delta: float) -> void:
	var cc: Vector2i = Game.chest_cell
	var open_at = null
	if Game.chest != null and objects.has(cc) and Game.items[objects[cc].id].has("lid_frames"):
		open_at = objects[cc].origin
		_lids[open_at] = objects[cc]
	for at in _lids.keys():
		var o: Dictionary = _lids[at]
		if not objects.has(at) or objects[at] != o:
			_lids.erase(at)
			continue
		var target := 1.0 if open_at == at else 0.0
		var t := move_toward(float(o.get("lid", 0.0)), target, delta / LID_TIME)
		o["lid"] = t
		var f := 0 if t < 0.25 else (1 if t < 0.75 else 2)
		if int(o.get("lid_f", 0)) != f:
			o["lid_f"] = f
			var def: Dictionary = Game.items[o.id]
			o.sprite.texture = def.world_tex if f == 0 else load("res://" + str(def.lid_frames[f - 1]))
		if t == 0.0 and target == 0.0:
			_lids.erase(at)


var _allies := {}                    # ally kind -> Sprite2D: one of each summon type at once


## Summon accessories (Ghost Charmer, Crabulet...): every different ally type equipped keeps
## its own companion around the player; two of the same type still give only one.
## Pets (items with `pet`, worn in the Pet equip slot, e.g. Tiny Glow -> tiny_glow.gd): kept
## (remade if ever freed) for as long as one is equipped, through death and respawn.
var _pets := {}


func _tick_pet() -> void:
	var want := {}
	for k in Game.EQUIP_SLOTS:
		var st = Game.equip[k]
		if st != null and Game.items[st.id].has("pet"):
			want[str(Game.items[st.id].pet)] = true
	for kind in _pets.keys():
		if not want.has(kind) or not is_instance_valid(_pets[kind]):
			if is_instance_valid(_pets[kind]):
				_pets[kind].queue_free()
			_pets.erase(kind)
	for kind in want:
		if not _pets.has(kind):
			var n := Node2D.new()
			n.set_script(load("res://scripts/%s.gd" % kind))
			add_child(n)
			n.setup(self)
			_pets[kind] = n


## Verdant set: the Turtle Guardian (turtle_guardian.gd); Colossus's Helm: the dash shell.
var guardian: Node2D = null
var _dash_shell: Node2D = null


func _tick_guardian() -> void:
	var want := Game.wearing_set("verdant")
	if want and not is_instance_valid(guardian):
		guardian = Node2D.new()
		guardian.set_script(load("res://scripts/turtle_guardian.gd"))
		add_child(guardian)
		guardian.setup(self)
	elif not want and is_instance_valid(guardian):
		guardian.queue_free()
		guardian = null
	var helm := float(Game.stats().get("dash_guard", 0.0)) > 0.0
	if helm and not is_instance_valid(_dash_shell):
		_dash_shell = Node2D.new()
		_dash_shell.set_script(load("res://scripts/dash_shell.gd"))
		add_child(_dash_shell)
		_dash_shell.setup(player)
	elif not helm and is_instance_valid(_dash_shell):
		_dash_shell.queue_free()
		_dash_shell = null


## Primal Kelp (after the Dark Goliath): one grows somewhere on the Kelp Forest seabed every
## PRIMAL_MIN..PRIMAL_MAX s, out of view (at most PRIMAL_CAP at once). Any hit breaks it and it
## drops one Primal Kelp Fruit (the Reef Colossus's summon). Not saved: it simply grows again.
const PRIMAL_MIN := 300.0
const PRIMAL_MAX := 600.0
const PRIMAL_CAP := 2
var _primal_t := 120.0
var primal: Array = []


func _tick_primal(delta: float) -> void:
	if not clams_on:
		return
	primal = primal.filter(func(n): return is_instance_valid(n))
	_primal_t -= delta
	if _primal_t > 0.0 or primal.size() >= PRIMAL_CAP:
		return
	_primal_t = randf_range(PRIMAL_MIN, PRIMAL_MAX)
	grow_primal(false)


func grow_primal(near := false) -> Node2D:
	for i in 60:
		var x := randi_range(4, W - 5)
		if near:
			x = clampi(int(player.global_position.x / TILE) + randi_range(6, 14) * (1 if randf() < 0.5 else -1), 4, W - 5)
		var y := int(surface[x])
		var at := Vector2(x * TILE + TILE / 2.0, y * TILE)
		if not zone_at(at + Vector2(0, -12)).begins_with("kelp") or solid.has(Vector2i(x, y - 1)) or not solid.has(Vector2i(x, y)):
			continue
		if not near and _in_view(at):
			continue
		var n := Node2D.new()
		n.set_script(load("res://scripts/primal_kelp.gd"))
		decor_back.add_child(n)
		n.setup(self, at)
		primal.append(n)
		return n
	return null


func _tick_ally() -> void:
	var want := {}
	for k in Game.EQUIP_SLOTS:
		var st = Game.equip[k]
		if st != null and Game.items[st.id].has("ally"):
			var d: Dictionary = Game.items[st.id]
			if not want.has(str(d.ally)) or float(d.get("ally_damage", 10)) > float(want[str(d.ally)].get("ally_damage", 10)):
				want[str(d.ally)] = d
	for kind in _allies.keys():
		if not want.has(kind) or not is_instance_valid(_allies[kind]):
			if is_instance_valid(_allies[kind]):
				_allies[kind].queue_free()
			_allies.erase(kind)
	for kind in want:
		var def: Dictionary = want[kind]
		var dmg := float(def.get("ally_damage", 10))
		if kind == "crab_knight" and Game.wearing_set("crabplate"):
			dmg *= 1.2                                      # Crabplate set: the knight hits 20% harder
		dmg += float(Game.stats().minion_damage)            # Sea Leather armour: every minion hits harder
		dmg = roundf(dmg)                                   # whole numbers only: the popup shows exactly what lands
		if not _allies.has(kind):
			var a := Sprite2D.new()
			a.set_script(preload("res://scripts/crab_ally.gd") if kind == "crab_knight" else preload("res://scripts/ally.gd"))
			add_child(a)
			if kind == "crab_knight":
				a.setup(self, dmg)
			else:
				a.setup(self, dmg, kind)
			_allies[kind] = a
		_allies[kind].dmg = dmg


# =================================================================== ores, chests, arc attacks
const ROCKS := [Mat.CORAL, Mat.REEF, Mat.CAVE, Mat.MOSSROCK, Mat.SEDIMENT, Mat.FROSTROCK, Mat.GRAVEROCK, Mat.PEBBLES,
	Mat.HARDSAND]


## Iron veins: fat random-walk clusters in rock anywhere from 10 tiles under the seabed down
## to the bottom of the world, spread evenly.
func _place_iron() -> void:
	var n := int(W / 320.0 * 90.0)
	for v in n:
		var x := rng.randi_range(6, W - 7)
		if (full and LAYOUT[_chunk_of(x * TILE)] == "arctic") or (not full and biome == "arctic"):
			continue                                     # every biome has iron but the Arctic
		var top: int = surface[x] + 10
		if top >= H - 6:
			continue
		var c := Vector2i(x, rng.randi_range(top, H - 5))
		for k in rng.randi_range(10, 22):
			for q in [c, c + Vector2i.RIGHT, c + Vector2i.DOWN]:
				if (q == c or rng.randf() < 0.6) and solid.get(q, -1) in ROCKS and not protected.has(q):
					solid[q] = Mat.IRON
			c += DIRS4[rng.randi() % 4]
			if c.y < top or c.y >= H - 2 or c.x < 2 or c.x >= W - 2:
				break


## Gold ore (Mat.GOLD, tier 3 = the Iron Pickaxe): small veins of 4-5 blocks, half as many as
## iron's, in the same rock and biomes (not the Arctic), above the Dark Caverns. Its own rng, so
## the rest of the world (and every saved world) generates exactly as before.
func _place_gold() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = _seed0 + 4421
	var n := int(W / 320.0 * 45.0)
	for v in n:
		var x := r.randi_range(6, W - 7)
		if (full and LAYOUT[_chunk_of(x * TILE)] == "arctic") or (not full and biome == "arctic"):
			continue
		var top: int = surface[x] + 12
		var bot := H - DARK - 4
		if top >= bot:
			continue
		var c := Vector2i(x, r.randi_range(top, bot))
		var want := r.randi_range(4, 5)
		var got := 0
		for k in 14:
			if solid.get(c, -1) in ROCKS and not protected.has(c):
				solid[c] = Mat.GOLD
				got += 1
				if got >= want:
					break
			c += DIRS4[r.randi() % 4]
			if c.y < top or c.y >= bot or c.x < 2 or c.x >= W - 2:
				break


## Sea chests inside the wrecks: each holds a harpoon or a cutlass (50/50), and the biome
## always has at least one of each.
func _place_wreck_chests() -> void:
	var cells: Array = _cells.get("wreck_in", []).duplicate()
	for i in range(cells.size() - 1, 0, -1):            # seeded shuffle
		var j := rng.randi_range(0, i)
		var tmp = cells[i]
		cells[i] = cells[j]
		cells[j] = tmp
	var want := maxi(1, int(wrecks.size() / 2.0))           # about one chest per two wrecks
	var placed: Array = []
	for c in cells:
		if placed.size() >= want:
			break
		if placed.any(func(q): return absi(q.x - c.x) < 12):
			continue
		var ck := _chest_kind(c, "wrecks", "under", false)   # (seabed hulls: never gold)
		var ok_ := place_object(c, ck[0])
		if ok_:
			placed.append(c)
	for i in placed.size():
		var ck := _chest_kind(placed[i], "wrecks", "under", false)
		fill_loot(objects[placed[i]].storage, ck[1], ck[2], placed[i])


## LEGACY loot tables (before the chest revamp): only _legacy_loot reads them, for its world-rng draws.
## Chest loot: every chest holds a primary item, 2 secondaries, 2 tertiaries and a bonus.
##   primary   surface chests (all biomes but The Wrecks): one chest accessory (CHEST_ACC + SURFACE_ACC weights);
##             underground: 30% the biome's weapon (UNDER_WEAPON; Rocky's loose tunnel chests:
##             Burrowing Claws), else a chest accessory; The Wrecks: 30% a treasure (Harpoon 12%,
##             Row Boat 10%, Cutlass 8%), else 2-4 Fish Souls.
##   secondary 2 different picks from SECONDARY (underground chests pick iron twice as often)
##   tertiary  2 different picks from TERTIARY ("ground" = the biome's ground block, GROUND)
##   bonus     The Wrecks: a Ghost Pearl Fragment (always) and 25% a Fin Potion; elsewhere 50% one
##             of Glow Juice 1-2 (40%), Dynamite 2-4 (30%), Iron Spears 5-10 (30%).
const UNDER_WEAPON := {"reef": "fish_skinner", "kelp": "kelp_lash", "arctic": "icecaster", "rocky": "burrowing_claws"}   # (rocky: an accessory)
const FROSTBITE_CHANCE := 0.2          # an Arctic chest holds a Frostbite Ring
var _frost_rng: RandomNumberGenerator = null
const CHEST_ACC := [["swiftfin_band", 30], ["rubber_glove", 25], ["pocket_watch", 20], ["rusty_goggles", 15], ["tiny_glow", 10]]
const SURFACE_ACC := [["dps_meter", 15]]            # surface chests only, on top of CHEST_ACC
const WRECK_TREASURE := [["harpoon", 12], ["row_boat", 10], ["cutlass", 8]]
const SECONDARY := [["iron_bar", 2, 6], ["fish_juice", 2, 4], ["kelp_rope", 20, 40], ["cooked_mussel", 5, 15], ["wood", 4, 10],
	["coral", 10, 20]]
const TERTIARY := [["biog", 10, 30], ["fish_guts", 15, 30], ["ground", 30, 50]]
const BONUS := [["glow_juice", 1, 2, 40], ["dynamite", 2, 4, 30], ["iron_spear", 5, 10, 30]]
const GROUND := {"reef": "sand", "kelp": "sand", "rocky": "sediment_rock", "arctic": "silt", "wrecks": "sand"}


func _weighted(list: Array) -> String:
	var tot := 0
	for e in list:
		tot += int(e[e.size() - 1])
	var r := rng.randi() % tot
	for e in list:
		r -= int(e[e.size() - 1])
		if r < 0:
			return str(e[0])
	return str(list[0][0])


## Two different entries of `table` ([id, lo, hi]); `weights` (same length) or even odds.
func _two_of(table: Array, weights: Array = []) -> Array:
	var pool := []
	for i in table.size():
		pool.append(table[i] + [int(weights[i]) if not weights.is_empty() else 1])
	var out := []
	for k in 2:
		var id := _weighted(pool)
		for e in pool:
			if e[0] == id:
				out.append([id, rng.randi_range(int(e[1]), int(e[2]))])
				pool.erase(e)
				break
	return out


## where: "surface", "under" (structure chests, Rocky's loose tunnel chests) - b "wrecks" is
## always the wreck table.
const WRECK_GOLD_DEPTH := 20             # tiles under the seabed: a wreck chest this deep is "underground"


## Chest loot (the chest revamp; tables below, drafted in tools/chest_sim.html). where = "surface",
## "under" or "gold"; b = biome, "dark" for the Dark Caverns. Rolled with the chest's own rng (seeded
## from the world seed + cell); _legacy_loot still makes the old draws on the world rng so everything
## generated after a chest (and every older save) comes out the same.
##   surface : SURFACE_LOOT accessory, Glow Patches, 50% Fish Juice, Arctic 50% Anti-Icing, iron bars
##   under   : 30% the biome item (BIOME_ITEM) else an UNDER_LOOT accessory; biog balls (sticky in the
##             Wrecks / Dark Caverns); 50% juice else a potion; ball ammo (AMMO_LOOT); iron (+ Throwing
##             Dynamite) or, in the Dark Caverns, julium / gold bars; Wrecks: a ghost pearl fragment + souls
##   gold    : GOLD_EXCL + an UNDER_LOOT accessory + the biome item (+ GOLD_BIOME), double light / ammo,
##             5 potions, juice + one Super Fish Juice, gold + iron (Dark Caverns: julium + gold) bars
##   every chest: one FILL stack + the biome's ground block (GROUND)
const SURFACE_LOOT := [["swiftfin_band", 30], ["rubber_glove", 25], ["dps_meter", 15], ["fish_scanner", 15], ["swimometer", 15], ["magnet", 15]]
const UNDER_LOOT := [["rusty_goggles", 25], ["healing_necklace", 25], ["tidal_necklace", 20], ["depth_gauge", 15], ["tiny_glow", 5]]
const BIOME_ITEM := {"reef": [["fish_skinner", 1]], "kelp": [["kelp_lash", 1], ["current_anklet", 1]], "rocky": [["burrowing_claws", 1]],
	"arctic": [["icecaster", 1], ["frostbite_ring", 1]], "wrecks": [["harpoon", 12], ["row_boat", 10], ["cutlass", 8]]}   # dark: none yet
const GOLD_BIOME := {"dark": [["gulper_gun", 1]]}
const GOLD_EXCL := [["current_anklet", 35], ["swifterfin_band", 35], ["tiny_glow", 30]]
const POTION_LOOT := [["regen_potion", 25], ["glow_juice", 20], ["fin_potion", 20], ["poison_potion", 15], ["tide_potion", 10], ["anti_icing_juice", 10]]
const AMMO_LOOT := {"arctic": ["snowball", 15, 30], "dark": ["crystal_shot", 10, 20], "other": ["sand_ball", 15, 30]}
const FILL_LOOT := [["kelp_rope", 20, 40], ["cooked_mussel", 3, 8], ["biog", 10, 25], ["wood", 4, 10], ["fish_guts", 10, 25]]
const GOLD_CHEST_K := 0.1                # underground chests that are gold chests
## chest furniture per biome (underground), surface chests are wooden
const CHEST_OF := {"reef": "coral_chest", "kelp": "mossy_chest", "rocky": "sandstone_chest", "arctic": "frost_chest",
	"wrecks": "grave_chest", "dark": "glass_chest"}


func fill_loot(st: Array, b: String, where := "under", at := Vector2i(-1, -1), legacy := true) -> void:
	if legacy:                                       # (older chest spots made these world-rng draws)
		_legacy_loot(b, "surface" if where == "surface" else "under", at)
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed0, at.x, at.y, b, where, "loot2"])
	var pick := func(list: Array) -> String:
		var tot := 0
		for e in list:
			tot += int(e[1])
		var k := r.randi() % tot
		for e in list:
			k -= int(e[1])
			if k < 0:
				return str(e[0])
		return str(list[0][0])
	var got: Array = []
	var juice := func(lo: int, hi: int):
		got.append(["super_fish_juice" if r.randf() < (0.3 if b == "dark" else 0.15) else "fish_juice", r.randi_range(lo, hi)])
	var pot := func(lo: int, hi: int):
		got.append(["anti_icing_juice" if b == "arctic" and r.randf() < 0.5 else pick.call(POTION_LOOT), r.randi_range(lo, hi)])
	if where == "surface":
		got.append([pick.call(SURFACE_LOOT), 1])
		got.append(["glow_patch", r.randi_range(4, 8)])
		if r.randf() < 0.5:
			juice.call(1, 2)
		if b == "arctic" and r.randf() < 0.5:
			got.append(["anti_icing_juice", r.randi_range(1, 2)])
		got.append(["iron_bar", r.randi_range(2, 5)])
	else:
		var gold := where == "gold"
		var bi: Array = BIOME_ITEM.get(b, [])
		if gold:
			got.append([pick.call(GOLD_EXCL), 1])
			got.append([pick.call(UNDER_LOOT), 1])
			if not bi.is_empty():
				got.append([pick.call(bi), 1])
			if GOLD_BIOME.has(b):
				got.append([pick.call(GOLD_BIOME[b]), 1])
		elif not bi.is_empty() and r.randf() < 0.3:
			got.append([pick.call(bi), 1])
		else:
			got.append([pick.call(UNDER_LOOT), 1])
		var gk := 2 if gold else 1
		got.append(["sticky_biog_ball" if b in ["wrecks", "dark"] else "biog_ball", r.randi_range(3, 6) * gk])
		if gold:
			for i in 5:
				pot.call(1, 2)
			juice.call(2, 4)
			got.append(["super_fish_juice", 1])
		elif r.randf() < 0.5:
			juice.call(1, 3)
		else:
			pot.call(1, 3)
		var am: Array = AMMO_LOOT.get(b, AMMO_LOOT.other)
		got.append([am[0], r.randi_range(int(am[1]), int(am[2])) * gk])
		if b == "dark":                                  # Dark Caverns: julium + gold, never iron
			if gold:
				got.append(["julium_bar", r.randi_range(4, 6)])
				got.append(["gold_bar", r.randi_range(4, 8)])
			else:
				if r.randf() < 0.4:
					got.append(["julium_bar", r.randi_range(2, 3)])
				if r.randf() < 0.5:
					got.append(["gold_bar", r.randi_range(1, 3)])
			got.append(["throwing_dynamite", r.randi_range(3, 6) if gold else r.randi_range(1, 3)])
		elif gold:
			got.append(["gold_bar", r.randi_range(4, 8)])
			got.append(["iron_bar", r.randi_range(6, 12)])
			got.append(["throwing_dynamite", r.randi_range(3, 6)])
		else:
			got.append(["iron_bar", r.randi_range(2, 6)])
			if r.randf() < 0.5:
				got.append(["throwing_dynamite", r.randi_range(1, 3)])
		if b == "wrecks":
			got.append(["ghost_pearl_fragment", 1])
			got.append(["fish_soul", r.randi_range(2, 4)])
	var f: Array = FILL_LOOT[r.randi() % FILL_LOOT.size()]
	got.append([f[0], r.randi_range(int(f[1]), int(f[2]))])
	got.append([GROUND.get(b, "sand"), r.randi_range(20, 40)])
	got = got.filter(func(e): return Game.items.has(str(e[0])))
	for i in st.size():
		st[i] = {"id": got[i][0], "n": int(got[i][1])} if i < got.size() else null


## The old loot rolls, kept only for their draws on the world rng (see fill_loot).
func _legacy_loot(b: String, where := "under", at := Vector2i(-1, -1)) -> void:
	var got: Array = []
	if b == "wrecks":
		if rng.randf() < 0.3:
			got.append([_weighted(WRECK_TREASURE), 1])
		else:
			got.append(["fish_soul", rng.randi_range(2, 4)])
	elif where == "under" and UNDER_WEAPON.has(b) and rng.randf() < 0.3:
		got.append([UNDER_WEAPON[b], 1])
	else:
		got.append([_weighted(CHEST_ACC + SURFACE_ACC if where == "surface" else CHEST_ACC), 1])
	var w := [2 if where == "under" else 1, 1, 1, 1, 1, 1]          # underground chests favour iron
	got.append_array(_two_of(SECONDARY, w))
	for e in _two_of(TERTIARY):
		got.append([GROUND.get(b, "sand") if e[0] == "ground" else e[0], e[1]])
	if b == "wrecks":
		got.append(["ghost_pearl_fragment", 1])          # fragments only in wreck chests
		if rng.randf() < 0.25:
			got.append(["fin_potion", 1])
	elif rng.randf() < 0.5:
		var id := _weighted(BONUS.map(func(e): return [e[0], e[3]]))
		for e in BONUS:
			if e[0] == id:
				got.append([id, rng.randi_range(int(e[1]), int(e[2]))])



## Surface chests: SURFACE_KEEP (1-2) per biome chunk (not The Wrecks, whose hulls hold their own),
## sitting on flat open seabed at least 50 tiles apart and clear of the spawn. The placement still
## makes its SURFACE_CHESTS trials with the world rng (so the underground generated after it, and
## every older save, comes out the same), then all but 1-2 of them, picked by their own rng, go.
const SURFACE_CHESTS := 3
const SURFACE_KEEP := Vector2i(1, 2)


func _place_surface_chests() -> void:
	_place_surface_trials()
	var mine: Array = []
	for c in objects:
		var o: Dictionary = objects[c]
		if c == o.origin and o.get("surface_loot", false):
			mine.append(c)
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed0, biome, "surface_chests"])
	var keep := r.randi_range(SURFACE_KEEP.x, SURFACE_KEEP.y)
	while mine.size() > keep:
		var c: Vector2i = mine.pop_at(r.randi_range(0, mine.size() - 1))
		var o: Dictionary = objects[c]
		for n in o.nodes:
			n.queue_free()
		for q in o.cells:
			objects.erase(q)
			door_shut.erase(q)
	for c in mine:
		objects[c].erase("surface_loot")


func _place_surface_trials() -> void:
	var placed: Array = []
	for t in 400:
		if placed.size() >= SURFACE_CHESTS:
			break
		var x := rng.randi_range(12, W - 14)
		if absi(x - W / 2) < 24 or placed.any(func(q): return absi(q - x) < 50):
			continue
		var y := int(surface[x])
		if int(surface[x + 1]) != y:
			continue
		var c := Vector2i(x, y - 1)
		if not _chest_fits(c):
			continue
		_clear_decor(func(q): return q.y == y and (q.x == x or q.x == x + 1))
		if loot_chest(c, biome, false, "surface"):
			placed.append(x)
			objects[c]["surface_loot"] = true          # marked for _place_surface_chests


## A loot chest at floor cell c (bottom-left of the 2x2 chest), `force` = no floor needed
## (a chest hung on chains). Returns true if placed.
## [chest item id, biome, where] for a loot chest at c: Dark Caverns chests are "dark", and 1 in 10
## underground chests (GOLD_CHEST_K, own rng from the cell) is a gold chest.
func _chest_kind(c: Vector2i, b: String, where: String, can_gold := true) -> Array:
	if where != "surface" and in_dark(c):
		b = "dark"
	var gr := RandomNumberGenerator.new()
	gr.seed = hash([_seed0, c.x, c.y, "gold_chest"])
	if where == "under" and can_gold and gr.randf() < GOLD_CHEST_K:
		where = "gold"
	return ["wood_chest" if where == "surface" else ("gold_chest" if where == "gold" else str(CHEST_OF.get(b, "wood_chest"))), b, where]


func loot_chest(c: Vector2i, b: String, force := false, where := "under") -> bool:
	var ck := _chest_kind(c, b, where)
	var id: String = ck[0]
	b = ck[1]
	where = ck[2]
	for dy in 2:
		for dx in 2:
			var q := c + Vector2i(dx, -dy)
			solid.erase(q)
			deco.erase(q)
	if not place_object(c, id, force):
		return false
	fill_loot(objects[c].storage, b, where, c)
	return true


## Resonant crystal: struck by anything weaker than the Crab Axe it rings - a wave of light
## spreads out from it (at most every 3 s).
func resonate(p: Vector2i, force := false) -> void:
	if not objects.has(p):
		return
	var o: Dictionary = objects[p]
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(o.get("reso_t", -99.0)) < 3.0 and not force:
		return
	o["reso_t"] = now
	var fx := Node2D.new()
	fx.set_script(preload("res://scripts/resonance.gd"))
	var spr: Sprite2D = o.sprite
	fx.position = spr.position + spr.texture.get_size() / 2.0
	add_child(fx)


func chest_storage(p: Vector2i):
	return objects[p].get("storage") if objects.has(p) else null


## A sword slash: hits every creature in front of `origin` within `reach` px and `half`
## radians of `dir`, once each.
func attack_arc(origin: Vector2, dir: Vector2, reach: float, half: float, dmg: float, knock: float) -> Array:
	var struck: Array = []                              # creatures and props hit (the Ray Sweeper's rays start there)
	knock *= 1.0 + float(Game.stats().knockback) / 100.0      # Rubber Glove: +25%
	hit_props(origin, clip_to_solid(origin, origin + dir * reach))
	var rays: Array = []                                # the swing as 5 rays, each stopped by walls
	for k in 5:
		rays.append(clip_to_solid(origin, origin + dir.rotated(lerpf(-half, half, k / 4.0)) * reach))
	for c in targets():
		var d: Vector2 = c.global_position - origin
		var rr := 7.0
		if c.has_method("hit_radius"):
			rr = c.hit_radius()
		var hit := d.length() < reach + rr and absf(d.angle_to(dir)) < half \
				and clip_to_solid(origin, c.global_position).distance_to(c.global_position) < 2.0 \
				and hit_body(c, origin, c.global_position, 3.0)   # small: the circle; big: its drawn body
		if not hit:
			for e in rays:                                # the blade's rays, stopped by walls, touch the body
				if hit_body(c, origin, e):
					hit = true
					break
		if hit:
			c.hurt(dmg * randf_range(0.9, 1.1), origin, knock)
			struck.append(c)
	for k in 3:                                         # the world (rubble, kelp, fish, charges, debris)
		var a := dir.rotated(lerpf(-half, half, k / 2.0))
		var b := clip_to_solid(origin, origin + a * reach)
		for sc in fish_root.get_children():
			if sc.has_method("hit_segment"):
				sc.hit_segment(origin, b, dmg)
		for kk in kelps.duplicate():
			if is_instance_valid(kk) and absf(kk.global_position.x - origin.x) < 60.0:
				kk.hit_test(origin, b, dmg)
		for ch in charges.duplicate():
			if is_instance_valid(ch) and Geometry2D.get_closest_point_to_segment(ch.centre(), origin, b).distance_to(ch.centre()) < 7.0:
				ch.hit()
		for d in get_tree().get_nodes_in_group("drifters"):
			if Geometry2D.get_closest_point_to_segment(d.global_position, origin, b).distance_to(d.global_position) < 7.0:
				d.hit(a)
		for i in 5:
			break_rubble(Vector2i((origin.lerp(b, i / 4.0) / TILE).floor()))
	return struck


# =================================================================== superhot vent
const Vent = preload("res://scripts/vent.gd")
const VENT_DEPTH := 38


## Carve the superhot vent about a screen (40 tiles) to one side of spawn: a mound of
## unmineable sulphurstone, a deep shaft lined with it, magma on the lip.
func _make_hot_vent() -> void:
	rng.randf()                                         # (the side is picked in _generate now)
	var side := _vent_side
	var vx := W / 2 - 46 if side < 0 else W / 2 + 48    # east: clear of the arch
	var g: int = surface[vx]
	for dx in range(-3, 4):
		g = mini(g, int(surface[vx + dx]))
	var top := {}
	for dx in range(-9, 10):
		var x := vx + dx
		var h := int(round(4.0 * (1.0 - pow(absf(dx) / 9.5, 1.6))))
		var t := g - h
		top[x] = t
		for y in range(t - 12, t):
			_vent_clear(Vector2i(x, y))
			solid.erase(Vector2i(x, y))
		var bottom := maxi(int(surface[x]), g) + 5 + rng.randi_range(0, 2)
		for y in range(t, bottom + 1):
			var c := Vector2i(x, y)
			_vent_clear(c)
			solid[c] = Mat.SULPHUR
			if y > t + 1:
				wall[c] = Mat.SULPHUR
		surface[x] = t
	var mt: int = top[vx]
	for y in range(mt, g + VENT_DEPTH):                 # the shaft, lined with sulphurstone
		for dx in range(-1, 2):
			solid.erase(Vector2i(vx + dx, y))
			wall[Vector2i(vx + dx, y)] = Mat.SULPHUR
		for dx in [-3, -2, 2, 3]:
			if y > g:
				solid[Vector2i(vx + dx, y)] = Mat.SULPHUR
	for y in range(g + VENT_DEPTH, g + VENT_DEPTH + 3):
		for dx in range(-3, 4):
			solid[Vector2i(vx + dx, y)] = Mat.SULPHUR
	for dx in [-3, -2, 2, 3]:                           # magma on the lip
		solid[Vector2i(vx + dx, int(top[vx + dx]))] = Mat.MAGMA
		solid[Vector2i(vx + dx, int(top[vx + dx]) + 1)] = Mat.MAGMA
	for k in kelps.duplicate():                         # no giant kelp in the heat
		if absf(k.position.x / TILE - vx) < 14.0:
			kelps.erase(k)
			k.queue_free()
	for x in range(vx - 12, vx + 13):                  # nothing around the vent can be mined or blasted
		for y in range(mt - 2, g + VENT_DEPTH + 8):
			protected[Vector2i(x, y)] = true
	var m := Vector2i(vx, mt)
	var cs: Array = []
	var ds: Array = []
	for dx in [-7, -5, 5, 7]:
		cs.append(Vector2i(vx + dx, int(top[vx + dx]) - 1) - m)
	for dx in [-9, -8, -6, -4, 4, 6, 8, 9]:
		ds.append(Vector2i(vx + dx, int(top[vx + dx]) - 1) - m)
	var v := Node2D.new()
	v.set_script(Vent)
	v.position = Vector2(vx * TILE + 4, mt * TILE)
	add_child(v)
	v.setup(self, g + VENT_DEPTH - mt, cs, ds)
	vents.append(v)


## The S.E.A.P. lab: a raised titanium unit on the Reef surface, LAB_OFF tiles from spawn on the side
## away from the vent. Cells are relative to (lx, f) with f = the lab floor's top row:
##   slab      rows f..f+1, x -13..18 (Titanium Plate), standing on I-beam stilts (STILTS, sprites
##             with X braces, made in _setup_lab) over LAB_GAP rows of open water down to the ground g
##   hall      x -12..12, rows f-10..f-1: outer walls with a 4-tall doorway at the floor and glass
##             windows above, an eave roof, a titanium back wall with glass panels
##   upper     x -9..3, rows f-16..f-11 over the hall (glass band in its walls)
##   annex     x 13..18, rows f-6..f-1 on the right: glass roof light, its own 4-tall door
## The mast (2 tiles either side of x MAST) rises from the hall floor through holes in both roofs; the
## beacon sprite (seap_beacon(.png|_lit.png), 128 x 200) stands on the floor there. Everything in the
## box is protected. _cells["seap_lab"] = [mast base cell].
const LAB_OFF := 100                 # far enough that it can't be seen from spawn
const LAB_GAP := 3
const MAST := -3
const STILTS := [-12, -5, 2, 9, 16]
var _vent_side := 1
var _lab_x := -9999                   # the lab's middle column (the reef's cave mouths keep off it)
var lab := {}                       # {"cell", "sprite", "light", "lit"} once built


func _make_seap_lab() -> void:
	var lx := W / 2 - 6 - _vent_side * LAB_OFF
	_lab_x = lx + 2
	var hs: Array = []
	for dx in range(-14, 20):
		hs.append(int(surface[lx + dx]))
	hs.sort()
	var g: int = hs[hs.size() / 2]                    # the median ground
	var f := g - LAB_GAP - 2                          # the floor's top row
	var T := Mat.TIPLATE
	var put := func(dx: int, y: int, m: int) -> void:
		var c := Vector2i(lx + dx, y)
		_vent_clear(c)
		solid[c] = m
	var bg := func(dx: int, y: int, m: int) -> void:
		wall[Vector2i(lx + dx, y)] = m
	for dx in range(-15, 21):                         # clear the box down to the ground, protect it
		for y in range(f - 18, g):
			var c := Vector2i(lx + dx, y)
			_vent_clear(c)
			solid.erase(c)
			wall.erase(c)
			protected[c] = true
		var x := lx + dx
		if int(surface[x]) < g:                       # bumps are cut down to the ground
			surface[x] = g
	for dx in range(-13, 19):                         # the slab
		put.call(dx, f, T)
		put.call(dx, f + 1, T)
	# the hall
	for dx in range(-12, 13):
		for y in range(f - 9, f):
			var panel: bool = (absi(dx) >= 6 and absi(dx) <= 9 and y >= f - 8 and y <= f - 5)
			bg.call(dx, y, Mat.GLASS if panel else T)
	for side in [-1, 1]:
		var wx: int = 12 * side
		for y in range(f - 9, f - 4):
			put.call(wx, y, Mat.GLASS if (y >= f - 8 and y <= f - 6) else T)
	for dx in range(-13, 14):
		if dx < MAST - 1 or dx > MAST + 1:            # the main roof, a hole for the mast
			put.call(dx, f - 10, T)
	# the upper storey
	for dx in range(-9, 4):
		for y in range(f - 15, f - 10):
			bg.call(dx, y, Mat.GLASS if (y == f - 13 and dx != MAST) else T)
	for wx in [-9, 3]:
		for y in range(f - 15, f - 10):
			put.call(wx, y, Mat.GLASS if (y >= f - 14 and y <= f - 12) else T)
	for dx in range(-10, 5):
		if dx < MAST - 1 or dx > MAST + 1:
			put.call(dx, f - 16, T)
	# the annex on the right: a low room with a glass roof light and its own door
	for dx in range(13, 19):
		for y in range(f - 5, f):
			bg.call(dx, y, T)
	for dx in range(12, 20):
		put.call(dx, f - 6, Mat.GLASS if dx >= 14 and dx <= 16 else T)
	put.call(18, f - 5, T)
	put.call(12, f - 5, T)
	for k in kelps.duplicate():                       # no giant kelp through the lab
		if absf(k.position.x / TILE - lx) < 22.0:
			kelps.erase(k)
			k.queue_free()
	_cells["seap_lab"] = [Vector2i(lx + MAST, f - 1)]


## Wreckage strewn over the seabed round the S.E.A.P. lab (decor kind lab_scrap, structures.py),
## outside its own footprint. Own rng: the world's sequence is left alone.
func _lab_scrap() -> void:
	if not decor_defs.has("lab_scrap"):
		return
	var cell = null
	for cs in _cells_all:
		if (cs as Dictionary).has("seap_lab") and not cs.seap_lab.is_empty():
			cell = cs.seap_lab[0]
	if cell == null:
		return
	var lx: int = cell.x - MAST
	var keep := rng.state
	rng.seed = hash(Vector2i(lx, 7331))
	var n := 0
	for i in 60:
		if n >= 14:
			break
		var dx := rng.randi_range(-27, 33)
		if dx > -17 and dx < 23:                         # not under the lab itself
			continue
		var x := lx + dx
		if x < 1 or x >= W - 1:
			continue
		var f := Vector2i(x, int(surface[x]))
		if _put("lab_scrap", f):
			n += 1
	rng.state = keep


func _setup_lab() -> void:
	lab = {}
	var cell = null
	for cs in _cells_all:
		if (cs as Dictionary).has("seap_lab") and not cs.seap_lab.is_empty():
			cell = cs.seap_lab[0]
	if cell == null:
		return
	var lx: int = cell.x - MAST
	var f: int = cell.y + 1                            # the floor's top row
	var spr := Sprite2D.new()                          # the beacon mast, standing on the floor
	spr.texture = load("res://assets/items/seap_beacon.png")
	spr.centered = false
	var sz := spr.texture.get_size()
	spr.position = Vector2(cell.x * TILE + 4 - floorf(sz.x / 2.0), f * TILE - sz.y + 1)
	decor_back.add_child(spr)
	var beam: Texture2D = load("res://assets/items/ti_beam.png")
	var brace: Texture2D = load("res://assets/items/ti_brace.png")
	var tops := []
	for dx in STILTS:                                  # I-beam stilts from under the slab to the ground
		var x: int = lx + dx
		var y0 := f + 2
		var y1 := y0
		while y1 < H - 1 and not solid.has(Vector2i(x, y1)):
			y1 += 1
		var st := Sprite2D.new()
		st.texture = beam
		st.centered = false
		st.region_enabled = true
		st.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		st.region_rect = Rect2(0, 0, 8, (y1 - y0 + 1) * TILE)
		st.position = Vector2(x * TILE, y0 * TILE)
		decor_back.add_child(st)
		tops.append(x)
	for i in range(tops.size() - 1):                   # X braces between neighbouring stilts
		var br := Sprite2D.new()
		br.texture = brace
		br.centered = false
		br.position = Vector2(tops[i] * TILE + 4 - 1, (f + 2) * TILE - 1)
		decor_back.add_child(br)
	var light := PointLight2D.new()
	light.texture = _light_tex
	light.color = Color(1.0, 0.25, 0.3)
	light.energy = 0.35
	light.texture_scale = 2.0
	light.position = spr.position + Vector2(floorf(sz.x / 2.0), 30)
	decor_back.add_child(light)
	var lamps: Array = []                              # blue ceiling lamps (red while the S.E.A.P. is corrupted)
	for lc in [Vector2i(-10, -9), Vector2i(4, -9), Vector2i(9, -9), Vector2i(-7, -15), Vector2i(1, -15), Vector2i(15, -5)]:
		var at := Vector2((lx + lc.x) * TILE + 4, (f + lc.y) * TILE)
		var ll := PointLight2D.new()
		ll.texture = _light_tex
		ll.color = LAB_BLUE
		ll.energy = 1.6
		ll.texture_scale = 1.9
		ll.position = at + Vector2(0, 6)
		decor_back.add_child(ll)
		lamps.append({"at": at, "light": ll})
	if is_instance_valid(_lab_fx):
		_lab_fx.queue_free()
	_lab_fx = Node2D.new()                             # lamps, prompt, sky pulse, fight sparks (_draw_lab)
	_lab_fx.z_index = 9
	_lab_fx.draw.connect(_draw_lab)
	add_child(_lab_fx)
	if is_instance_valid(_lab_glow):
		_lab_glow.queue_free()
	_lab_glow = Node2D.new()                           # the lamps' coloured glow cones (additive, unshaded)
	var gm := CanvasItemMaterial.new()
	gm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	gm.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_lab_glow.material = gm
	_lab_glow.z_index = 9
	_lab_glow.draw.connect(_draw_lab_glow)
	add_child(_lab_glow)
	lab = {"cell": cell, "sprite": spr, "light": light, "lit": false, "lens": light.position, "lamps": lamps,
			"pulse": 99.0, "arcs": [], "arc_t": 0.0, "red": false}
	structures.append({"kind": "seap_lab", "biome": "reef", "c": cell})


const LAB_BLUE := Color(0.15, 0.55, 1.0)
const LAB_RED := Color(1.0, 0.1, 0.12)
const LAB_PULSE := 2.8                 # s the red sky pulse lasts when the beacon powers up
const LAB_NEAR := 6                    # tiles from the beacon's base: the prompt shows, taps work
var _lab_fx: Node2D
var _lab_glow: Node2D
var _lab_label: Label


## The lab each frame: the prompt at the beacon's base (with an Ocean's Bolt: summon; without:
## needs electricity), lamps blue / red (red while the S.E.A.P. is corrupted), the sky pulse and
## the electric crackle round the mast during the fight (blue, red in the second form).
func _tick_lab(delta: float) -> void:
	if lab.is_empty() or not is_instance_valid(_lab_fx):
		return
	lab.pulse = float(lab.pulse) + delta
	var fighting: bool = is_instance_valid(big_boss) and str(big_boss.def.get("name", "")) == "seap"
	var red: bool = fighting and bool(big_boss.p2)
	if red != bool(lab.red):
		lab.red = red
		for l in lab.lamps:
			l.light.color = LAB_RED if red else LAB_BLUE
	if fighting:
		lab.light.color = LAB_RED if red else LAB_BLUE
		lab.light.energy = 1.2 + 0.4 * sin(lab.pulse * 14.0)
		lab.arc_t = float(lab.arc_t) - delta
		if lab.arc_t <= 0.0:                           # new crackling arcs off the lens and down the mast
			lab.arc_t = 0.07
			var arcs: Array = []
			var lens: Vector2 = lab.lens
			for i in 3:
				var to := lens + Vector2(randf_range(-40, 40), randf_range(-30, 90))
				var pts := PackedVector2Array([lens])
				var n := 6
				for j in range(1, n):
					var q := lens.lerp(to, float(j) / n)
					pts.append(q + Vector2(randf_range(-5, 5), randf_range(-5, 5)))
				pts.append(to)
				arcs.append(pts)
			lab.arcs = arcs
	else:
		lab.arcs = []
	# the prompt
	if _lab_label == null:
		_lab_label = Label.new()
		_lab_label.add_theme_font_override("font", Game.font)
		_lab_label.add_theme_font_size_override("font_size", 8)
		_lab_label.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.1))
		_lab_label.add_theme_constant_override("outline_size", 2)
		_lab_label.z_index = 20
		_lab_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(_lab_label)
	var b: Vector2i = lab.cell
	var base := Vector2(b.x * TILE + 4, b.y * TILE)
	var show := not fighting and Game.boss.is_empty() and base.distance_to(player.global_position) <= LAB_NEAR * TILE + 8.0
	_lab_label.visible = show
	if show:
		var has := Game.count_item("oceans_bolt") > 0
		_lab_label.text = ("%s the beacon to summon S.E.A.P." % ("Tap" if Touch.active() else "Click")) if has \
				else "Needs electricity"
		_lab_label.add_theme_color_override("font_color", Color(0.6, 0.9, 1.0) if has else Color(1.0, 0.55, 0.5))
		_lab_label.reset_size()
		_lab_label.position = (base + Vector2(-_lab_label.size.x / 2.0, -26)).round()
	_lab_fx.queue_redraw()
	if is_instance_valid(_lab_glow) and (fighting or randf() < 0.2 or red != bool(lab.get("glow_red", false))):
		lab.glow_red = red
		_lab_glow.queue_redraw()


## Each ceiling lamp throws a strong coloured cone of light down into the room (flickering a
## little while the S.E.A.P. fights).
func _draw_lab_glow() -> void:
	var col := LAB_RED if lab.get("red", false) else LAB_BLUE
	var flick := 1.0 if not lab.get("red", false) else 0.8 + 0.2 * sin(Time.get_ticks_msec() * 0.03)
	for l in lab.get("lamps", []):
		var at: Vector2 = l.at + Vector2(0, 2)
		for k in 3:                                    # layered: wide and faint to narrow and bright
			var w := 22.0 - k * 6.0
			var h := 44.0 - k * 10.0
			var a := (0.07 + k * 0.05) * flick
			_lab_glow.draw_colored_polygon(PackedVector2Array([at + Vector2(-3 + k, 0), at + Vector2(3 - k, 0),
					at + Vector2(w, h), at + Vector2(-w, h)]), Color(col.r, col.g, col.b, a))
		_lab_glow.draw_circle(at, 4.0, Color(col.r, col.g, col.b, 0.55 * flick))
		_lab_glow.draw_circle(at, 1.5, Color(1, 1, 1, 0.8))


func _draw_lab() -> void:
	var red: bool = lab.get("red", false)
	var col := LAB_RED if red else LAB_BLUE
	for l in lab.get("lamps", []):                     # ceiling lamps: a dark housing, a bright strip
		var at: Vector2 = l.at
		_lab_fx.draw_rect(Rect2(at + Vector2(-3, 0), Vector2(6, 2)), Color(0.12, 0.15, 0.2))
		_lab_fx.draw_rect(Rect2(at + Vector2(-2, 1), Vector2(4, 1)), col.lightened(0.4))
		_lab_fx.draw_circle(at + Vector2(0, 2), 5.0, Color(col.r, col.g, col.b, 0.12))
	var lens: Vector2 = lab.get("lens", Vector2.ZERO)
	var pt: float = lab.get("pulse", 99.0)
	if pt < LAB_PULSE:                                 # the power-up: a red pulse fired up into the sky
		var k := 1.0 - pt / LAB_PULSE
		var top := lens.y - minf(pt * 900.0, 1400.0)
		_lab_fx.draw_line(lens, Vector2(lens.x, top), Color(1.0, 0.2, 0.25, 0.25 * k), 18.0)
		_lab_fx.draw_line(lens, Vector2(lens.x, top), Color(1.0, 0.45, 0.45, 0.7 * k), 5.0)
		_lab_fx.draw_line(lens, Vector2(lens.x, top), Color(1, 0.9, 0.9, 0.9 * k), 1.0)
		for i in 5:                                    # rings racing up the beam
			var rt := pt - i * 0.18
			if rt < 0.0:
				continue
			var y := lens.y - rt * 700.0
			var w := 10.0 + rt * 14.0
			var a := clampf(1.0 - rt / 1.6, 0.0, 1.0) * k
			_lab_fx.draw_arc(Vector2(lens.x, y), w, 0, TAU, 20, Color(1.0, 0.3, 0.3, 0.6 * a), 2.0)
		_lab_fx.draw_circle(lens, 10.0 + 6.0 * k, Color(1.0, 0.3, 0.3, 0.35 * k))
	var arcs: Array = lab.get("arcs", [])
	if not arcs.is_empty():                            # the fight: the mast crackles with electricity
		var t: float = lab.pulse
		_lab_fx.draw_circle(lens, 13.0 + 3.0 * sin(t * 20.0), Color(col.r, col.g, col.b, 0.18))
		_lab_fx.draw_circle(lens, 6.0 + 2.0 * sin(t * 31.0), Color(col.r, col.g, col.b, 0.35))
		for pts in arcs:
			_lab_fx.draw_polyline(pts, Color(col.r, col.g, col.b, 0.45), 3.0)
			_lab_fx.draw_polyline(pts, col.lightened(0.6), 1.0)


## Lights the beacon up (an Ocean's Bolt went in) or lets it die again (a faint red glow, pulsing).
func _lab_lit(on: bool) -> void:
	if lab.is_empty():
		return
	lab.lit = on
	if on:
		lab.pulse = 0.0                                # fire the red pulse into the sky
	lab.sprite.texture = load("res://assets/items/seap_beacon%s.png" % ("_lit" if on else ""))
	lab.light.color = Color(0.4, 0.85, 1.0) if on else Color(1.0, 0.25, 0.3)
	lab.light.energy = 1.4 if on else 0.35
	lab.light.texture_scale = 4.0 if on else 2.0


## A click / tap on the beacon's base (5 x 3 cells over lab.cell): without an Ocean's Bolt it only
## sputters; with one (consumed) it powers up and the lens fires a beam that calls the S.E.A.P. down.
func tap_lab_beacon(p: Vector2i) -> bool:
	if lab.is_empty():
		return false
	var b: Vector2i = lab.cell
	if absi(p.x - b.x) > 2 or p.y < b.y - 2 or p.y > b.y:
		return false
	var base := Vector2(b.x * TILE + 4, b.y * TILE)
	if base.distance_to(player.global_position) > LAB_NEAR * TILE + 8.0:
		Game.popup.emit(player.global_position + Vector2(0, -16), "Too far away", Color(1.0, 0.8, 0.6))
		return true
	if is_instance_valid(big_boss) or not Game.boss.is_empty():
		return true
	if Game.count_item("oceans_bolt") <= 0:
		Game.popup.emit(base + Vector2(0, -20), "Needs electricity", Color(1.0, 0.55, 0.5))
		Game.message("The beacon is dead. It needs a jolt of electricity...", Color(0.6, 0.85, 1.0))
		for i in 4:
			dust.puff(base + Vector2(randf_range(-8, 8), -10), Vector2(randf_range(-20, 20), -20), Color(1.0, 0.5, 0.5), 1)
		return true
	Game.remove_item("oceans_bolt", 1)
	_lab_lit(true)
	_shake = 0.5
	Game.message("The Ocean's Bolt surges up the mast... the lens blazes and fires a beam into the sky!",
			Color(0.6, 0.9, 1.0))
	summon_big("seap", lab.lens)
	return true


## Remove decor / rubble on a cell without any debris (used while generating).
func _vent_clear(c: Vector2i) -> void:
	for q in [c, c + Vector2i.DOWN]:
		if deco.has(q):
			for n in deco[q]:
				if is_instance_valid(n):
					n.queue_free()
			deco.erase(q)
	if rubble.has(c):
		var r = rubble[c]
		if is_instance_valid(r):
			for rc in r.get_meta("rubble_cells", [c]):
				rubble.erase(rc)
			r.queue_free()
		rubble.erase(c)


## Explosion: hurts every creature and the player within `r` px; sets off other charges.
## smoke = the Sulphur Screen's black cloud instead of a fire flash.
## blocks > 0: also blows up every block it can (not the vent's) within that many tiles;
## they drop as items.
func explode(pos: Vector2, r: float, dmg: float, smoke: bool, blocks := 0.0, linger := 1.0, ink := false) -> void:
	if Game.bound():
		blocks = 0.0                                   # Evil Bind (boss fight): blasts still hurt, blocks stay
	var fx := Node2D.new()
	fx.set_script(preload("res://scripts/blast.gd"))
	fx.position = pos
	add_child(fx)
	fx.setup(r, smoke, Color(1.0, 0.55, 0.15), linger, ink)
	if amb:
		amb.ring(pos, r * 1.5)                     # shockwave ripple + a burst of bubbles
	if not smoke:
		var l := PointLight2D.new()
		l.texture = _light_tex
		l.texture_scale = r / 40.0
		l.color = Color(1.0, 0.6, 0.25)
		l.energy = 2.0
		fx.add_child(l)
		dust.puff(pos, Vector2(0, -14), Color(1.0, 0.6, 0.25), 14)
	else:
		dust.puff(pos, Vector2(0, -6), Color(0.1, 0.1, 0.12), 12)
	for c in targets():
		if hit_body(c, pos, pos, r):                  # the blast reaches any part of the body
			c.hurt(dmg, pos, 140.0)
	for sc in fish_root.get_children():
		if sc.has_method("hit_segment"):
			sc.hit_segment(pos - Vector2(r, 0), pos + Vector2(r, 0), dmg)
	for k in kelps.duplicate():
		if is_instance_valid(k) and absf(k.global_position.x - pos.x) < r + 10.0:
			k.hit_test(pos - Vector2(r, 0), pos + Vector2(r, 0), dmg)
	for ch in charges.duplicate():
		if is_instance_valid(ch) and ch.centre().distance_to(pos) < r:
			ch.hit()
	if player.global_position.distance_to(pos) < r + 6.0:
		_iframes = 0.0
		hurt_player(dmg, pos, null, false)
	if blocks > 0.0:
		_blast_blocks(pos, blocks)


func _blast_blocks(pos: Vector2, rad: float) -> void:
	var c0 := Vector2i((pos / TILE).floor())
	var R := int(ceil(rad))
	var got := {}
	var cap := Game.mine_tier()                         # no blasting through what your best pick can't mine
	for dy in range(-R, R + 1):
		for dx in range(-R, R + 1):
			if dx * dx + dy * dy > rad * rad:
				continue
			var p := c0 + Vector2i(dx, dy)
			if rubble.has(p):
				break_rubble(p)
			if not solid.has(p) or not in_world(p) or protected.has(p) or int(TIER[solid[p]]) >= 9 \
					or int(TIER[solid[p]]) > cap:
				continue
			var m: int = solid[p]
			if farm.take_crust(p):
				got["algae"] = int(got.get("algae", 0)) + 1
			solid.erase(p)
			_clear_deco(p)
			explore.cell_changed(p)
			if DROP[m] != "":
				got[DROP[m]] = int(got.get(DROP[m], 0)) + 1
			if rng.randf() < 0.3:
				dust.puff(Vector2(p) * TILE + Vector2(4, 4), Vector2(0, -8), mat_color(m), 2)
	_refresh(c0)
	for id in got:
		spawn_drop(pos + Vector2(rng.randf_range(-10, 10), rng.randf_range(-8, 4)), id, got[id])


## Place a Charged Crystal (needs something to rest on, like a lantern).
func place_charge(p: Vector2i, id := "charged_crystal") -> bool:
	if not in_world(p) or solid.has(p) or objects.has(p) or ropes.has(p) or not _support(p):
		return false
	for ch in charges:
		if is_instance_valid(ch) and Vector2i((ch.global_position / TILE - Vector2(0, 0.5)).floor()) == p:
			return false
	var c := Node2D.new()
	c.set_script(preload("res://scripts/charge.gd"))
	c.position = Vector2(p) * TILE + Vector2(4, 8)
	add_child(c)
	c.setup(self, false, id)
	return true


## Right-click: light a placed stick of dynamite.
func light_at(p: Vector2i) -> bool:
	for ch in charges:
		if is_instance_valid(ch) and ch.manual() and Vector2i((ch.global_position / TILE - Vector2(0, 0.5)).floor()) == p:
			ch.hit()
			return true
	return false


## Tool click on a cell: lights a charge's fuse or breaks a sulphur deposit there.
func hit_at(p: Vector2i) -> bool:
	var pc := Vector2(p) * TILE + Vector2(4, 4)
	if hit_props(pc, pc):
		return true
	for ch in charges:
		if is_instance_valid(ch) and not ch.manual() and Vector2i((ch.global_position / TILE - Vector2(0, 0.5)).floor()) == p:
			ch.hit()
			return true
	for v in vents:
		if is_instance_valid(v) and v.hit_cell(p):
			return true
	return false


func throw_item(def: Dictionary, from: Vector2, to: Vector2) -> void:
	if str(def.get("kind", "")) == "dynamite":          # Throwing Dynamite: lit, lands, blows (thrown_dynamite.gd)
		var td := Sprite2D.new()
		td.set_script(preload("res://scripts/thrown_dynamite.gd"))
		decor_front.add_child(td)
		td.setup(self, def, from, to)
		return
	if str(def.get("kind", "")) == "biog_ball":         # Biog Balls: thrown glowsticks (biog_ball.gd)
		var bb := Sprite2D.new()
		bb.set_script(preload("res://scripts/biog_ball.gd"))
		decor_front.add_child(bb)
		bb.setup(self, def, from, to)
		biog_balls.append(bb)
		while biog_balls.size() > bb.MAX:
			var old = biog_balls.pop_front()
			if is_instance_valid(old):
				old.fade_out()
		return
	if str(def.get("kind", "")) == "cushion":           # Kelp Cushion: floats, bursts when hit (cushion.gd)
		var cu := Sprite2D.new()
		cu.set_script(preload("res://scripts/cushion.gd"))
		decor_front.add_child(cu)
		cu.setup(self, def, from, to)
		cushions.append(cu)
		while cushions.size() > cu.MAX:
			var old = cushions.pop_front()
			if is_instance_valid(old):
				old.pop(false)
		return
	var t := Sprite2D.new()
	t.set_script(preload("res://scripts/thrown.gd"))
	add_child(t)
	t.setup(self, def, from, to)


# =================================================================== kelp rope
## Top and bottom rows of the rope column through (x, y) (or its nearest rope cell
## within 1 row). Returns (1, 0) when there is no rope there.
func rope_span_near(x: int, y: int) -> Vector2i:
	for dy in [0, 1, -1]:
		if ropes.has(Vector2i(x, y + dy)):
			return rope_span(Vector2i(x, y + dy))
	return Vector2i(1, 0)


func rope_span(p: Vector2i) -> Vector2i:
	var t := p.y
	while ropes.has(Vector2i(p.x, t - 1)):
		t -= 1
	var b := p.y
	while ropes.has(Vector2i(p.x, b + 1)):
		b += 1
	return Vector2i(t, b)


## Sideways sway (px) of a rope cell: still at its anchor, swinging more further along,
## like a strand of kelp.
func rope_sway(p: Vector2i) -> float:
	var sp := rope_span(p)
	var i := p.y - sp.x
	if not solid.has(Vector2i(p.x, sp.x - 1)) and solid.has(Vector2i(p.x, sp.y + 1)):
		i = sp.y - p.y                       # standing up from the floor: anchored at the bottom
	var amp := minf(float(i) * 0.3, 3.0)
	return sin(_rope_t * 1.2 + p.x * 0.7 - i * 0.3) * amp + sin(_rope_t * 2.3 + i * 0.5) * amp * 0.25


## Place kelp rope: hangs from a block above (or stands on one below), or continues a rope.
## Clicking an existing rope extends it from its bottom end.
func place_rope(p: Vector2i, id := "kelp_rope") -> bool:
	if ropes.has(p):
		p = Vector2i(p.x, rope_span(p).y + 1)
	if not in_world(p) or solid.has(p) or objects.has(p) or ropes.has(p) or on_statue(p) or (no_build.has(p) and _nest_cells.has(p)):
		return false
	var up := p + Vector2i.UP
	var dn := p + Vector2i.DOWN
	if not (solid.has(up) or solid.has(dn) or ropes.has(up) or ropes.has(dn)):
		return false
	ropes[p] = id
	return true


func _rope_id(c: Vector2i) -> String:
	return "chain" if str(ropes.get(c, "")) == "chain" else "kelp_rope"


## A hit on a rope: after a few hits the whole rope falls apart into kelp rope.
func hit_rope(p: Vector2i) -> bool:
	if not ropes.has(p):
		return false
	var sp := rope_span(p)
	var key := Vector2i(p.x, sp.x)
	if float(_rope_cd.get(key, 0.0)) > 0.0:
		return true
	_rope_cd[key] = 0.2
	_rope_hp[key] = int(_rope_hp.get(key, 3)) - 1
	dust.puff(Vector2(p) * TILE + Vector2(4, 4), Vector2(0, -4), Color(0.78, 0.85, 0.66), 3)
	if int(_rope_hp[key]) > 0:
		return true
	_rope_hp.erase(key)
	_rope_cd.erase(key)
	for y in range(sp.x, sp.y + 1):
		var c := Vector2i(p.x, y)
		var pos := Vector2(c) * TILE + Vector2(4.0 + rope_sway(c), 4)
		var rid := _rope_id(c)
		ropes.erase(c)
		_remain(_chain_tex if rid == "chain" else _rope_tex, pos, Vector2(randf_range(-14, 14), randf_range(-8, 4)), randf_range(-3, 3),
				randf_range(2.0, 4.0), randf_range(10, 18))
		spawn_drop(pos, rid, 1)
	_remount_near(Vector2i(p.x, sp.y + 1))          # a lantern hung from the rope's end
	return true


func _draw_ropes() -> void:
	var vs := get_viewport_rect().size / cam.zoom.x + Vector2(120, 80)
	var view := Rect2(cam.position - vs * 0.5, vs)
	for c: Vector2i in ropes:
		var pos := Vector2(c) * TILE
		if not view.has_point(pos):
			continue
		var chain := str(ropes[c]) == "chain"
		var tex := _chain_tex if chain else _rope_tex
		var a := rope_sway(c) * (0.25 if chain else 1.0)            # chain hangs heavier: barely sways
		var b := (rope_sway(c + Vector2i.DOWN) * (0.25 if chain else 1.0)) if ropes.has(c + Vector2i.DOWN) else a
		# two halves so the strand bends smoothly between cells
		_rope_layer.draw_texture_rect_region(tex, Rect2(pos + Vector2(2.0 + a, 0), Vector2(4, 4)), Rect2(0, 0, 4, 4))
		_rope_layer.draw_texture_rect_region(tex, Rect2(pos + Vector2(2.0 + (a + b) * 0.5, 4), Vector2(4, 4)), Rect2(0, 4, 4, 4))


## Chests (objects with storage) are opened and broken only within CHEST_REACH blocks of the
## diver with nothing solid between (any of the chest's cells counts).
const CHEST_REACH := 6.0


func chest_in_reach(p: Vector2i, from: Vector2, blocks := CHEST_REACH) -> bool:
	if not objects.has(p):
		return false
	for c in objects[p].cells:
		var r := Rect2(Vector2(c) * TILE, Vector2(TILE, TILE))
		var near := Vector2(clampf(from.x, r.position.x, r.end.x), clampf(from.y, r.position.y, r.end.y))
		if from.distance_to(near) <= blocks * TILE and line_open(from, r.get_center()):
			return true
	return false


## A chest breaks only when it is empty (the Iron Vault keeps its shared store, so it always can).
func chest_empty(p: Vector2i) -> bool:
	var o: Dictionary = objects.get(p, {})
	if not o.has("storage") or Game.items[o.id].get("vault", false):
		return true
	return o.storage.all(func(st): return st == null)


## Light mounts (torches / lanterns, item type "light"): "floor" (stands on the block below), "left" /
## "right" (a side block: the `wall_sprite` sconce from sconce_art.py, mirrored for "right"), "ceil"
## (hangs from a block, chain or rope above), "back" (on a background wall only). A light keeps its
## mount while that support stands; when it goes, `_remount_near` picks the next one, or pops the
## light off as an item when nothing holds it.
func _light_mount(p: Vector2i, def: Dictionary) -> String:
	if solid.has(p + Vector2i.DOWN):
		return "floor"
	var l := solid.has(p + Vector2i.LEFT)
	var r := solid.has(p + Vector2i.RIGHT)
	var roof := solid.has(p + Vector2i.UP) or ropes.has(p + Vector2i.UP)
	if (l or r) and def.has("wall_sprite") and not roof:   # in a top corner the sconce would poke into the roof
		if l and r:                                  # both: the one facing you
			return "left" if player.position.x >= p.x * TILE + TILE / 2 else "right"
		return "left" if l else "right"
	if roof:
		return "ceil"
	if wall.has(p):
		return "back"
	if l or r:                                       # a light with no sconce art: centred on the side
		return "back"
	return ""


func _mount_ok(p: Vector2i, m: String) -> bool:
	match m:
		"floor": return solid.has(p + Vector2i.DOWN)
		"left": return solid.has(p + Vector2i.LEFT) and not _roofed(p)
		"right": return solid.has(p + Vector2i.RIGHT) and not _roofed(p)
		"ceil": return solid.has(p + Vector2i.UP) or ropes.has(p + Vector2i.UP)
		"back": return wall.has(p) or solid.has(p + Vector2i.LEFT) or solid.has(p + Vector2i.RIGHT)
	return true                                      # "" = placed by the generator, left alone


func _roofed(p: Vector2i) -> bool:
	return solid.has(p + Vector2i.UP) or ropes.has(p + Vector2i.UP)


func _mount_light(o: Dictionary) -> void:
	var def: Dictionary = Game.items[o.id]
	var p: Vector2i = o.origin
	var s: Sprite2D = o.sprite
	var m := str(o.get("mount", ""))
	var gp := "res://assets/items/%s_glow.png" % o.id
	var at: Vector2
	if (m == "left" or m == "right") and def.has("wall_sprite"):
		s.texture = load("res://" + str(def.wall_sprite))
		gp = "res://" + str(def.wall_sprite).replace(".png", "_glow.png")
		s.centered = false
		s.flip_h = m == "right"
		var off := Vector2(float(def.wall_off[0]), float(def.wall_off[1]))
		var lp := Vector2(float(def.wall_light[0]), float(def.wall_light[1]))
		var tw := float(s.texture.get_width())
		s.position = Vector2(p) * TILE + off
		if m == "right":
			s.position.x = (p.x + 1) * TILE - off.x - tw
			lp.x = tw - lp.x
		at = s.position + lp
	else:
		s.texture = def.world_tex
		s.centered = true
		s.flip_h = false
		var th := float(s.texture.get_height())
		s.position = Vector2(p) * TILE + Vector2(TILE / 2, TILE / 2)
		if m == "floor":
			s.position.y = (p.y + 1) * TILE - th / 2.0 + 1.0
		elif m == "ceil":
			s.position.y = p.y * TILE + th / 2.0 - 1.0
		at = s.position
	if o.has("glow") and is_instance_valid(o.glow):
		var g: Sprite2D = o.glow
		if ResourceLoader.exists(gp):
			g.texture = load(gp)
		g.centered = s.centered
		g.flip_h = s.flip_h
		g.position = s.position
	if o.has("light") and is_instance_valid(o.light):
		o.light.position = at


## A block, wall or rope at c changed: lights on c or beside it re-mount or fall off.
func _remount_near(c: Vector2i) -> void:
	for d in [Vector2i.ZERO, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var q: Vector2i = c + d
		if not objects.has(q):
			continue
		var o: Dictionary = objects[q]
		if not o.has("mount") or _mount_ok(q, str(o.mount)):
			continue
		var m := _light_mount(q, Game.items[o.id])
		if m == "":
			var id := remove_object(q)
			spawn_drop(Vector2(q) * TILE + Vector2(4, 4), id, 1)
		else:
			o["mount"] = m
			_mount_light(o)


func remove_object(p: Vector2i) -> String:
	if not objects.has(p):
		return ""
	var o: Dictionary = objects[p]
	if o.has("storage") and not Game.items[o.id].get("vault", false):   # a mined chest spills (a vault keeps its shared store)
		var at := Vector2(o.origin) * TILE + Vector2(8, 0)
		for i in o.storage.size():
			var st = o.storage[i]
			if st != null:
				spawn_drop(at + Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 2)), str(st.id), int(st.n))
				o.storage[i] = null
	if o.has("vat_k") and farm.vat_done(o):          # a finished brew still comes out (brewing: lost)
		spawn_drop(Vector2(o.origin) * TILE + Vector2(8, -8), "algae", farm.YIELD)
	if int(o.get("crush_n", 0)) > 0:                 # mined mid-crush: the rock still comes out
		spawn_drop(Vector2(o.origin) * TILE + Vector2(8, 0), "reefrock", int(o.crush_n))
		o["crush_n"] = 0
	if Game.chest != null and o.get("storage") == Game.chest:
		var hud = get_node_or_null("/root/GameRoot/HUD/Root")
		if hud:
			hud.close_chest()
	for n in o.nodes:
		n.queue_free()
	for c in o.cells:
		objects.erase(c)
		door_shut.erase(c)
		explore.cell_changed(c)
	if Game.items[o.id].has("fence"):
		_fence_refresh(o.origin)
	return o.id


## Click a door to open or close it (doors never open by themselves).
## Shiny Gold Relic (item `relic`): tapping it shows its message.
func tap_relic(p: Vector2i) -> bool:
	if not objects.has(p) or not Game.items[objects[p].id].has("relic"):
		return false
	var o: Dictionary = objects[p]
	var top: Vector2 = o.sprite.global_position + Vector2(o.sprite.texture.get_width() / 2.0, -4.0)
	Game.popup.emit(top, str(Game.items[o.id].relic), Color(1.0, 0.85, 0.35))
	for k in 8:
		dust.puff(top + Vector2(randf_range(-10, 10), randf_range(0, 18)), Vector2(0, -10), Color(1.0, 0.9, 0.5), 1)
	return true


## Gold Throne (item `seat`): a click within SEAT_REACH blocks sits you on it, 1 block up from its
## floor, facing out the way you came from (player.sit; any move stands you up).
const SEAT_REACH := 3.0


func tap_seat(p: Vector2i) -> bool:
	if not objects.has(p) or not Game.items[objects[p].id].get("seat", false):
		return false
	var o: Dictionary = objects[p]
	var def: Dictionary = Game.items[o.id]
	var ctr := Vector2(o.origin.x * TILE + int(def.w) * TILE / 2.0, o.origin.y * TILE + TILE / 2.0)
	if ctr.distance_to(player.global_position) > SEAT_REACH * TILE + 8.0:
		Game.popup.emit(player.global_position + Vector2(0, -16), "Too far away", Color(1.0, 0.8, 0.6))
		return true
	if Game.riding:
		return true
	var face := -1.0 if player.global_position.x > ctr.x + 4.0 else 1.0
	player.sit(Vector2(ctr.x, o.origin.y * TILE - 10.0), face)   # on the seat, 1 block above the floor
	return true


## Burst Statue (item `burst`): a click within BURST_REACH blocks makes it ring (burst_fx.gd,
## BURST_WIND s), then flings you away from it: up when you are above its top, else left / right
## by which side you are on (never down), BURST_SPEED px/s. Flat BURST_DMG (armour ignored) and
## Burst! for BURST_TIME s. Each statue rests BURST_CD s between bursts.
const BURST_REACH := 5.0
const BURST_WIND := 0.5
const BURST_SPEED := 300.0
const BURST_DMG := 30.0
const BURST_TIME := 1.0
const BURST_CD := 1.0


func tap_burst(p: Vector2i) -> bool:
	if not objects.has(p) or not Game.items[objects[p].id].get("burst", false):
		return false
	var o: Dictionary = objects[p]
	var ctr := _burst_centre(o)
	if ctr.distance_to(player.global_position) > BURST_REACH * TILE + 8.0:
		Game.popup.emit(player.global_position + Vector2(0, -16), "Too far away", Color(1.0, 0.8, 0.6))
		return true
	var now := Time.get_ticks_msec() / 1000.0
	if now < float(o.get("burst_t", -99.0)):
		return true
	o["burst_t"] = now + BURST_WIND + BURST_CD
	var fx := Node2D.new()
	fx.set_script(load("res://scripts/burst_fx.gd"))
	add_child(fx)
	fx.setup(self, ctr + Vector2(0, -6), BURST_WIND, _burst_launch.bind(o))
	return true


func _burst_centre(o: Dictionary) -> Vector2:
	var def: Dictionary = Game.items[o.id]
	return Vector2(o.origin.x * TILE + int(def.w) * TILE / 2.0, (o.origin.y - int(def.h) + 1) * TILE + int(def.h) * TILE / 2.0)


func _burst_launch(o: Dictionary) -> void:
	if not objects.has(o.origin):
		return                                    # broken while it rang
	var def: Dictionary = Game.items[o.id]
	var ctr := _burst_centre(o)
	var top := float((o.origin.y - int(def.h) + 1) * TILE)
	var pp: Vector2 = player.global_position
	if pp.distance_to(ctr) > BURST_REACH * TILE + 16.0:
		return                                    # swam out of its reach while it rang
	var dir := Vector2.UP if pp.y + 6.0 < top else Vector2(1.0 if pp.x >= ctr.x else -1.0, 0.0)
	if Game.riding and Game.equip.get("mount") != null:
		player.toggle_ride(Game.items[Game.equip.mount.id])     # thrown off the mount
	player.burst(dir * BURST_SPEED)
	Game.add_buff("burst", BURST_TIME)
	if not Game.god():
		Game.life = maxf(0.0, Game.life - BURST_DMG)      # flat: no defense
		Game.life_changed.emit()
		Game.popup.emit(pp + Vector2(0, -14), str(int(BURST_DMG)), Color(1.0, 0.45, 0.6))
	_shake = maxf(_shake, 0.35)
	for k in 14:
		dust.puff(pp, dir.rotated(randf_range(-0.8, 0.8)) * randf_range(20.0, 70.0), Color(1.0, 0.6, 0.9), 1)


## Ray Sweeper: a ray sweeps through the creature struck at `at` (ray_sweep.gd).
func ray_sweep(def: Dictionary, from: Vector2, at: Vector2) -> void:
	var r := Node2D.new()
	r.set_script(preload("res://scripts/ray_sweep.gd"))
	add_child(r)
	r.setup(self, def, from, at)


## Sand Launcher: one blob of sand from `from` toward `to` (sand_blob.gd).
func fire_sand(def: Dictionary, from: Vector2, to: Vector2) -> void:
	var b := Sprite2D.new()
	b.set_script(preload("res://scripts/sand_blob.gd"))
	add_child(b)
	b.setup(self, def, from, to)


## Autostack: chests you placed (object flag `placed`) within AUTOSTACK_R blocks of the player,
## nearest first. Each entry is the chest's object dict.
const AUTOSTACK_R := 8.0


func autostack_chests() -> Array:
	var pp := player.global_position
	var out: Array = []
	var done := {}
	for c in objects:
		var o: Dictionary = objects[c]
		if done.has(o.origin) or not o.get("placed", false) or not o.has("storage"):
			continue
		done[o.origin] = true
		var at := Vector2(o.origin) * TILE + Vector2(TILE, 0)
		if at.distance_to(pp) <= AUTOSTACK_R * TILE:
			out.append(o)
	out.sort_custom(func(a, b): return (Vector2(a.origin) * TILE).distance_squared_to(pp) < (Vector2(b.origin) * TILE).distance_squared_to(pp))
	return out


func toggle_door(p: Vector2i) -> bool:
	if not objects.has(p) or not Game.items[objects[p].id].get("door", false):
		return false
	var o: Dictionary = objects[p]
	if o.open:                                        # never shut a door on the diver standing in it
		var centre := Vector2(o.origin.x * TILE + 4, (o.origin.y - 1) * TILE + 4)
		var d := (player.global_position - centre).abs()
		if d.x < 9.0 and d.y < 18.0:
			return true
	_set_door(o, not o.open)
	o["held"] = o.open
	return true


## door_shut from `objects` (after chunks are merged and saves applied).
func _rebuild_door_cells() -> void:
	door_shut.clear()
	for c in objects:
		var o: Dictionary = objects[c]
		if Game.items.has(o.id) and Game.items[o.id].get("door", false) and not o.get("open", false):
			door_shut[c] = true


func _set_door(o: Dictionary, open_: bool) -> void:
	if o.open == open_:
		return
	var def: Dictionary = Game.items[o.id]
	o.open = open_
	o.body.set_deferred("disabled", open_)
	for c in o.cells:
		if open_:
			door_shut.erase(c)
		else:
			door_shut[c] = true
	o.sprite.texture = load("res://" + (def.sprite_open if open_ else def.sprite))
	dust.puff(o.sprite.position + Vector2(4, 20), Vector2(0, -4), Color(0.7, 0.5, 0.8), 3)


func _update_doors() -> void:
	pass                                              # doors only open / close when clicked (toggle_door)


## Is a box (centre, half-size in px) clear of solid blocks? Checks corners and edge
## midpoints, enough for boxes up to one tile (8px) per half-size.
func box_free(c: Vector2, half: Vector2) -> bool:
	for sx in [-1.0, 0.0, 1.0]:
		for sy in [-1.0, 0.0, 1.0]:
			if point_solid(c + Vector2(sx * half.x, sy * half.y)):
				return false
	return true


## Moves a box by vel*delta without entering blocks: x then y separately (so it slides
## along walls), in sub-steps of <= 2px. Returns [new_pos, new_vel, bumped].
func slide_move(pos: Vector2, vel: Vector2, half: Vector2, delta: float) -> Array:
	var move := vel * delta
	var steps := maxi(1, int(ceil(move.length() / 2.0)))
	var step := move / steps
	var bumped := false
	for i in steps:
		if step.x != 0.0:
			if box_free(pos + Vector2(step.x, 0), half):
				pos.x += step.x
			else:
				vel.x = -vel.x * 0.3
				step.x = 0.0
				bumped = true
		if step.y != 0.0:
			if box_free(pos + Vector2(0, step.y), half):
				pos.y += step.y
			else:
				vel.y = -vel.y * 0.3
				step.y = 0.0
				bumped = true
	return [pos, vel, bumped]


## If a box ended up inside blocks (a block placed on it, spawned badly), push it to the
## nearest free spot within ~3 tiles. Returns the (possibly unchanged) position.
func unstick(pos: Vector2, half: Vector2) -> Vector2:
	if box_free(pos, half):
		return pos
	for r in range(2, 26, 2):
		for k in 16:
			var p := pos + Vector2.from_angle(k * TAU / 16.0) * r
			if box_free(p, half):
				return p
	return pos


## First solid cell on the segment a -> b (world px), or null.
func ray_first_solid(a: Vector2, b: Vector2):
	var n := int(ceil(a.distance_to(b))) + 1
	for i in n + 1:
		var c := Vector2i((a.lerp(b, float(i) / n) / TILE).floor())
		if solid.has(c):
			return c
	return null


## Is the segment a -> b clear of solid ground? The first HIT_SKIP_A px from a (an attacker's mouth
## or claw may poke into a block it is pressed against) and the last 5 px are not checked.
const HIT_SKIP_A := 7.0
func line_open(a: Vector2, b: Vector2) -> bool:
	var dist := a.distance_to(b)
	if dist <= HIT_SKIP_A + 5.0:
		return true
	var dir := (b - a) / dist
	var t := HIT_SKIP_A
	while t < dist - 5.0:
		if point_solid(a + dir * t):
			return false
		t += 2.0
	return true


# =================================================================== hitboxes
## One hit rule for every player attack: does the segment a-b (a == b for a point), widened by
## `pad` px, touch target c?
##   small (sprite frame <= SMALL_HIT px both ways): the old circle round its position
##   larger: the drawn sprite itself, pixel by pixel (the frame showing now, flipped / turned /
##     scaled as drawn), so long bodies are hit nose to tail and empty water over the back misses
##   multi-part bodies (their own hit_test: arms, tentacles, chains, boss parts): that too
## Swimmer's capsule hit_test is replaced by the sprite mask.
const SMALL_HIT := 16.0
const HIT_SLACK := 1.5                 # px of forgiveness round the drawn pixels
var _masks := {}                       # texture RID -> Image (alpha read per pixel)
var show_hitboxes := false             # debug: F12 draws every target's hit shape


## Fish schools and plankton swarms (fish_root children with hit_segment) along a-b: every player
## projectile calls this so the small school fish take hits too.
func hit_schools(a: Vector2, b: Vector2, dmg: float) -> void:
	for sc in fish_root.get_children():
		if sc.has_method("hit_segment"):
			sc.hit_segment(a, b, dmg)


## The same for a burst of radius r round `at` (four diameters through it).
func hit_schools_circle(at: Vector2, r: float, dmg: float) -> void:
	for k in 4:
		var d := Vector2.from_angle(k * PI / 4.0) * r
		hit_schools(at - d, at + d, dmg)


func hit_body(c, a: Vector2, b: Vector2, pad := 0.0) -> bool:
	if not tanks.hittable(c):
		return false                                     # in a tank: only reachable from inside it
	if _hit_body(c, a, b, pad):
		if amb and Time.get_ticks_msec() - int(c.get_meta("bub_ms", 0)) > 150:
			c.set_meta("bub_ms", Time.get_ticks_msec())   # hit bubbles (at most ~7 bursts a second per target)
			amb.burst(c.global_position, 4, 3.0, 26.0)
		if c.is_in_group("creatures") and not c.is_in_group("npcs"):
			struck = c                                 # minions go for what you hit
			struck_ms = Time.get_ticks_msec()
			var fb := float(Game.stats().frostbite)
			if fb > 0.0:
				chill(c, fb)                             # Frostbite Ring
		return true
	return false


# ------------------------------------------------------------------ chill (Frostbite Ring)
## A chilled creature runs at CHILL_K speed: its own processing is switched off and the world runs
## it with a shortened delta each frame, so every AI slows the same way (movement, attacks,
## animation). Tinted frosty blue. Bosses are never chilled.
const CHILL_K := 0.5
const CHILL_TINT := Color(0.65, 0.85, 1.25)
var _chill := {}                        # node -> ms it thaws


func chill(c, secs: float) -> void:
	if not is_instance_valid(c) or c.has_method("is_boss") or c.get("dead") == true:
		return
	if not _chill.has(c) and c is CanvasItem:
		(c as CanvasItem).self_modulate = CHILL_TINT
	_chill[c] = Time.get_ticks_msec() + int(secs * 1000.0)
	_slow.erase(c)
	c.process_mode = Node.PROCESS_MODE_DISABLED


func _tick_chill(delta: float) -> void:
	if _chill.is_empty():
		return
	var now := Time.get_ticks_msec()
	for c in _chill.keys():
		if not is_instance_valid(c) or not c.is_inside_tree() or c.is_queued_for_deletion():
			_chill.erase(c)
			continue
		if now >= int(_chill[c]) or c.get("dead") == true:
			_chill.erase(c)
			if c is CanvasItem:
				(c as CanvasItem).self_modulate = Color.WHITE
			c.process_mode = Node.PROCESS_MODE_INHERIT
			continue
		c.process_mode = Node.PROCESS_MODE_DISABLED
		if c.has_method("_process"):
			c._process(delta * CHILL_K)
		if c.has_method("_physics_process"):
			c._physics_process(delta * CHILL_K)
		if is_instance_valid(c) and c is CanvasItem and randf() < delta * 6.0:
			dust.puff((c as Node2D).global_position, Vector2(0, -8), Color(0.8, 0.95, 1.0), 1)


# ------------------------------------------------------------------ poison (Poison Potion)
## Toxic (buff from the Poison Potion): any creature touching you (its drawn body over yours, checked
## every TOXIC_EVERY s) or hitting you up close is poisoned: POISON_DPS damage a second for
## POISON_TIME s, dealt in 1 s ticks (damage numbers), tinted green. Touching again refreshes it.
const TOXIC_EVERY := 0.2
const POISON_DPS := 5.0
const POISON_TIME := 10.0
const POISON_TINT := Color(0.7, 1.2, 0.6)
var _poison := {}                       # node -> {"left": s, "tick": s to the next damage}
var _toxic_t := 0.0


func poison(c, dps := POISON_DPS, secs := POISON_TIME) -> void:
	if not is_instance_valid(c) or c.get("dead") == true or not c.has_method("hurt") \
			or c.is_in_group("npcs") or c.is_in_group("allies"):
		return
	if not _poison.has(c):
		_poison[c] = {"left": secs, "tick": 1.0, "dps": dps}
		if c is CanvasItem and not _chill.has(c):
			(c as CanvasItem).self_modulate = POISON_TINT
	else:
		_poison[c].left = maxf(float(_poison[c].left), secs)


func _tick_poison(delta: float) -> void:
	if _poison.is_empty():
		return
	for c in _poison.keys():
		if not is_instance_valid(c) or not c.is_inside_tree() or c.is_queued_for_deletion() or c.get("dead") == true:
			_poison.erase(c)
			continue
		var st: Dictionary = _poison[c]
		st.left = float(st.left) - delta
		st.tick = float(st.tick) - delta
		if float(st.tick) <= 0.0:
			st.tick = 1.0
			c.hurt(float(st.dps), (c as Node2D).global_position, 0.0)
			if is_instance_valid(c):
				dust.puff((c as Node2D).global_position, Vector2(0, -6), Color(0.55, 0.95, 0.35), 2)
		if float(st.left) <= 0.0 and is_instance_valid(c):
			_poison.erase(c)
			if c is CanvasItem and not _chill.has(c):
				(c as CanvasItem).self_modulate = Color.WHITE


func _tick_toxic(delta: float) -> void:
	if not Game.buffs.has("toxic"):
		return
	_toxic_t -= delta
	if _toxic_t > 0.0:
		return
	_toxic_t = TOXIC_EVERY
	var pp: Vector2 = player.global_position
	for c in Game.live_creatures():
		if not is_instance_valid(c) or c.is_in_group("npcs") or c.is_in_group("allies"):
			continue
		if (c as Node2D).global_position.distance_to(pp) > 80.0 or not tanks.hittable(c):
			continue
		if _hit_body(c, pp + Vector2(0, -4), pp + Vector2(0, 4), 3.0):
			poison(c)


var struck: Node2D = null              # the last creature a player attack touched (minions focus it)
var struck_ms := -100000
const STRUCK_KEEP := 6000              # ms


## What the player is fighting, if anything recent and still alive within `far` px of them.
func player_focus(far: float) -> Node2D:
	if struck == null or not is_instance_valid(struck) or Time.get_ticks_msec() - struck_ms > STRUCK_KEEP \
			or struck.get("dead") == true or struck.global_position.distance_to(player.global_position) > far:
		return null
	return struck


## Minions keep apart: a push away from every other minion within `r` px.
func ally_push(me: Node2D, r: float) -> Vector2:
	var push := Vector2.ZERO
	for a in _allies.values():
		if a != me and is_instance_valid(a):
			var d: Vector2 = me.global_position - a.global_position
			if d.length() < r:
				push += (d.normalized() if d.length() > 0.1 else Vector2.from_angle(randf() * TAU)) * (r - d.length())
	return push


func _hit_body(c, a: Vector2, b: Vector2, pad: float) -> bool:
	if not is_instance_valid(c):
		return false
	var spr: Sprite2D = _hit_sprite(c)
	var custom: bool = c.has_method("hit_test") and not _capsule_only(c)
	if custom and c.hit_test(a, b):
		return true
	if spr == null or not spr.visible or spr.texture == null:
		return not custom and _hit_circle(c, a, b, pad)
	var fs := _frame_size(spr) * spr.global_scale.abs()
	if fs.x <= SMALL_HIT and fs.y <= SMALL_HIT:
		return not custom and _hit_circle(c, a, b, pad)
	var ctr := spr.global_transform * spr.get_rect().get_center()
	var reach := fs.length() * 0.5 + pad + HIT_SLACK
	if Geometry2D.get_closest_point_to_segment(ctr, a, b).distance_to(ctr) > reach:
		return false                                   # broad phase: nowhere near the sprite
	return _hit_mask(spr, a, b, pad)


func _hit_circle(c, a: Vector2, b: Vector2, pad: float) -> bool:
	var rr := 7.0
	if c.has_method("hit_radius"):
		rr = c.hit_radius()
	var p: Vector2 = c.global_position
	return Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < rr + pad


func _hit_sprite(c) -> Sprite2D:
	var s = c.get("sprite")
	if s is Sprite2D and is_instance_valid(s):
		return s
	s = c.get("spr")
	if s is Sprite2D and is_instance_valid(s):
		return s
	return c if c is Sprite2D else null


## swimmer.gd / predator.gd use a capsule only; scripts that override hit_test keep theirs.
func _capsule_only(c) -> bool:
	var sc: Script = c.get_script()
	return sc != null and sc.resource_path.get_file() in ["swimmer.gd", "predator.gd"]


func _frame_size(spr: Sprite2D) -> Vector2:
	if spr.region_enabled:
		return spr.region_rect.size
	return spr.texture.get_size() / Vector2(maxi(1, spr.hframes), maxi(1, spr.vframes))


func _mask_of(tex: Texture2D) -> Image:
	var k := tex.get_rid()
	if not _masks.has(k):
		var im: Image = tex.get_image()
		if im != null and im.is_compressed():
			im.decompress()
		_masks[k] = im
	return _masks[k]


## Walk a-b in the sprite's own pixels (1 px steps), testing the disc of `pad` round each step.
func _hit_mask(spr: Sprite2D, a: Vector2, b: Vector2, pad: float) -> bool:
	var im := _mask_of(spr.texture)
	if im == null:
		return true                                    # can't read it: the broad phase decides
	var inv := (spr.global_transform).affine_inverse()
	var rect := spr.get_rect()
	var fsz := _frame_size(spr)
	var origin := spr.region_rect.position if spr.region_enabled else \
			Vector2(spr.frame % maxi(1, spr.hframes), spr.frame / maxi(1, spr.hframes)) * fsz
	var k := maxf(0.01, (absf(spr.global_scale.x) + absf(spr.global_scale.y)) * 0.5)
	var r := (pad + HIT_SLACK) / k                     # in sprite pixels
	var la: Vector2 = inv * a
	var lb: Vector2 = inv * b
	var n := maxi(1, int(ceil(la.distance_to(lb))))
	var ring: Array = [Vector2.ZERO]
	if r >= 0.5:
		for i in 8:
			ring.append(Vector2.RIGHT.rotated(i * TAU / 8.0) * r)
			ring.append(Vector2.RIGHT.rotated(i * TAU / 8.0) * r * 0.5)
	for i in n + 1:
		var lp := la.lerp(lb, float(i) / n)
		for o in ring:
			var u: Vector2 = lp + o - rect.position
			if u.x < 0.0 or u.y < 0.0 or u.x >= fsz.x or u.y >= fsz.y:
				continue
			if spr.flip_h:
				u.x = fsz.x - 1.0 - u.x
			if spr.flip_v:
				u.y = fsz.y - 1.0 - u.y
			var px := Vector2i(origin + u.floor())
			if px.x >= 0 and px.y >= 0 and px.x < im.get_width() and px.y < im.get_height() \
					and im.get_pixelv(px).a > 0.3:
				return true
	return false


var _hb_node: Node2D = null


## Debug (F12, test worlds): overlay every target's hit shape (yellow circle = small, red = sprite pixels).
func toggle_hitboxes() -> void:
	show_hitboxes = not show_hitboxes
	if _hb_node == null:
		_hb_node = Node2D.new()
		_hb_node.z_index = 200
		add_child(_hb_node)
		_hb_node.draw.connect(func(): _draw_hitboxes(_hb_node))
	_hb_node.visible = show_hitboxes


func _draw_hitboxes(n: Node2D) -> void:
	for c in targets():
		if not is_instance_valid(c) or not c is Node2D:
			continue
		var spr := _hit_sprite(c)
		if spr == null or spr.texture == null or (_frame_size(spr) * spr.global_scale.abs()).x <= SMALL_HIT \
				and (_frame_size(spr) * spr.global_scale.abs()).y <= SMALL_HIT:
			var rr: float = c.hit_radius() if c.has_method("hit_radius") else 7.0
			n.draw_arc(n.to_local(c.global_position), rr, 0.0, TAU, 24, Color(1, 1, 0, 0.8), 1.0)
			continue
		var im := _mask_of(spr.texture)
		if im == null:
			continue
		var fsz := _frame_size(spr)
		var rect := spr.get_rect()
		var origin := spr.region_rect.position if spr.region_enabled else \
				Vector2(spr.frame % maxi(1, spr.hframes), spr.frame / maxi(1, spr.hframes)) * fsz
		var xf := spr.global_transform
		for y in range(0, int(fsz.y), 2):
			for x in range(0, int(fsz.x), 2):
				var u := Vector2(x, y)
				var sx := fsz.x - 1.0 - u.x if spr.flip_h else u.x
				var sy := fsz.y - 1.0 - u.y if spr.flip_v else u.y
				var px := Vector2i(origin + Vector2(sx, sy))
				if px.x < im.get_width() and px.y < im.get_height() and im.get_pixelv(px).a > 0.3:
					n.draw_rect(Rect2(n.to_local(xf * (rect.position + u)), Vector2(2, 2)), Color(1, 0.2, 0.2, 0.45))


## A player hit from `a` (the weapon / shot) may reach creature `c` only with no block between
## them: samples the line every 2 px, stopping 4 px short of the creature's centre (it may sit
## against rock). Long bodies tested by their own hit_test are left to the clipped segment.
func hits_open(a: Vector2, c) -> bool:
	var b: Vector2 = (c as Node2D).global_position
	var dist := a.distance_to(b)
	if dist <= 4.0:
		return true
	var dir := (b - a) / dist
	var t := 0.0
	while t < dist - 4.0:
		if point_solid(a + dir * t):
			return false
		t += 2.0
	return true


## Where a segment stops at the first solid block.
func clip_to_solid(a: Vector2, b: Vector2) -> Vector2:
	var n := int(ceil(a.distance_to(b))) + 1
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		if solid.has(Vector2i((p / TILE).floor())):
			return p
	return b


## The Workshop does everything the Coral Platform does (so the platform is redundant once you have one).
const STATION_ALSO := {"coral_shelf": ["workshop"]}
const STATION_RX := 12     # crafting reach in tiles round the diver (sideways / up-down)
const STATION_RY := 10


func near_station(id: String) -> bool:
	var ok: Array = [id] + STATION_ALSO.get(id, [])
	var c := Vector2i((player.global_position / TILE).floor())
	for y in range(c.y - STATION_RY, c.y + STATION_RY + 1):
		for x in range(c.x - STATION_RX, c.x + STATION_RX + 1):
			var p := Vector2i(x, y)
			if objects.has(p) and objects[p].id in ok:
				return true
	return false


# =================================================================== combat & drops
func spawn_drop(pos: Vector2, id: String, n: int) -> void:
	var d := Sprite2D.new()
	d.set_script(load("res://scripts/pickup.gd"))
	d.position = pos
	add_child(d)
	d.setup(self, id, n, Vector2(randf_range(-20, 20), randf_range(-30, -10)))


## A weapon swing: hits every creature (and school fish) in a capsule from `origin`
## along `dir` out to `reach` px.
func attack(origin: Vector2, dir: Vector2, reach: float, dmg: float, knock: float) -> void:
	knock *= 1.0 + float(Game.stats().knockback) / 100.0      # Rubber Glove: +25%
	var a := origin
	var b := clip_to_solid(origin, origin + dir * reach)      # no hitting through blocks
	hit_props(a, b)
	for i in 9:
		break_rubble(Vector2i((a.lerp(b, i / 8.0) / TILE).floor()))
	for c in targets():
		if c.has_method("brush"):
			c.brush(a, b)                  # e.g. jellyfish tentacles swing aside (no damage)
		var q := Geometry2D.get_closest_point_to_segment(c.global_position, a, b)
		if hit_body(c, a, b) and (c.has_method("hit_test") or hits_open(q, c)):
			c.hurt(dmg * randf_range(0.85, 1.15), origin, knock)
	for sc in fish_root.get_children():
		if sc.has_method("hit_segment"):
			sc.hit_segment(a, b, dmg)
	for k in kelps.duplicate():
		if is_instance_valid(k) and absf(k.global_position.x - a.x) < 60.0:
			k.hit_test(a, b, dmg)
	for ch in charges.duplicate():
		if is_instance_valid(ch) and Geometry2D.get_closest_point_to_segment(ch.centre(), a, b).distance_to(ch.centre()) < 7.0:
			ch.hit()
	for d in get_tree().get_nodes_in_group("drifters"):
		if Geometry2D.get_closest_point_to_segment(d.global_position, a, b).distance_to(d.global_position) < 7.0:
			d.hit(dir)
	for v in vents:
		if is_instance_valid(v):
			v.hit_segment(a, b)
	if not ropes.is_empty():
		var hitc := {}
		for i in 9:
			var c := Vector2i((a.lerp(b, i / 8.0) / TILE).floor())
			if ropes.has(c) and not hitc.has(c.x):
				hitc[c.x] = true
				hit_rope(c)


var _iframes := 0.0


## Creature attacks can't reach you through solid blocks: the line from `from` (the biting mouth,
## claw, sting...) to you must be open. `walls` false = world hazards (explosions, icicles) that
## already decide their own reach. The Dead Swarm's ghosts pass through rock, so they are exempt.
var _zap_ms := 0


# ------------------------------------------------------------------ Fish Food (chum.gd)
var chums: Array = []
const CHUM_DRIFT := 28.0               # px/s passive fish and schools drift toward a chum cloud


func chum_cloud(at: Vector2) -> void:
	var c := Node2D.new()
	c.set_script(preload("res://scripts/chum.gd"))
	decor_front.add_child(c)
	c.setup(self, at)
	chums.append(c)


## A cloud is used up: everything aimed at it goes back to the player, then it goes.
func chum_done(c: Node) -> void:
	chums.erase(c)
	for k in Game.live_creatures():
		if is_instance_valid(k) and "player" in k and k.player == c:
			k.player = player
	c.queue_free()


func _chum_of(c: Node) -> Node:
	if c == null or not is_instance_valid(c) or not "player" in c:
		return null
	var p = c.get("player")
	return p if p != null and p in chums else null


## Hostiles near a cloud take it as their target (re-applied every decoy tick, after the boy's);
## passive creatures and schools drift over to it every frame.
func _chum_targets() -> void:
	for ch in chums:
		if not is_instance_valid(ch):
			continue
		for c in Game.live_creatures():
			if not is_instance_valid(c) or c.is_in_group("npcs") or not "player" in c or c.get("def") == null:
				continue
			if c.has_meta("hunting") or c.has_meta("eco_threat"):
				continue
			var d: Dictionary = c.def
			if str(d.get("ai", "")) in DECOY_SKIP_AI or d.get("boss", false) or c.has_method("is_boss"):
				continue
			if not (str(d.get("disposition", "")) == "hostile" or (c.has_method("aggressive") and c.aggressive())):
				continue
			if c.global_position.distance_to(ch.global_position) < ch.PULL:
				c.player = ch


func _tick_chum(delta: float) -> void:
	if chums.is_empty() and _lures.is_empty():
		return
	var spots: Array = []                              # [at, pull, stop]: chum clouds and rung bells
	for ch in chums:
		if is_instance_valid(ch):
			spots.append([ch.global_position, ch.PULL, ch.RADIUS * 0.5])
	for l in _lures:
		spots.append([l.at, BELL_R, 18.0])
	for sp in spots:
		var at: Vector2 = sp[0]
		var pull: float = sp[1]
		for c in Game.live_creatures():
			if not is_instance_valid(c) or c.is_in_group("npcs") or c.get("def") == null or c.has_method("is_boss"):
				continue
			if str(c.def.get("disposition", "")) == "hostile":
				continue
			var to: Vector2 = at - c.global_position
			if to.length() < pull and to.length() > float(sp[2]):
				var nxt: Vector2 = c.global_position + to.normalized() * CHUM_DRIFT * delta
				if not point_solid(nxt):
					c.global_position = nxt
		for sc in fish_root.get_children():           # schools: their wander area slides over
			var ar = sc.get("area")
			if ar is Rect2 and (ar as Rect2).get_center().distance_to(at) < pull * 1.5:
				var dv: Vector2 = (at - (ar as Rect2).get_center()).limit_length(CHUM_DRIFT * delta)
				sc.set("area", Rect2((ar as Rect2).position + dv, (ar as Rect2).size))


func hurt_player(amount: float, from: Vector2, src: Node = null, walls := true) -> void:
	if src != null and is_instance_valid(src) and src.has_meta("leaving"):
		return                                     # fading out as it leaves: harmless
	if src != null and is_instance_valid(src) and src.has_meta("hunting") and is_instance_valid(hunt):
		hunt.bite(src)                             # it was biting its prey (eco_hunt.gd)
		return
	var ch := _chum_of(src)
	if ch != null:
		ch.bite()                                  # it was biting at a chum cloud
		return
	if _hit_npc(amount, from, src):
		return                                     # the attack was aimed at the merfolk boy
	if src != null and is_instance_valid(src) and src.has_meta("eco_fight") and is_instance_valid(hunt):
		var foe = src.get_meta("eco_fight")
		if is_instance_valid(foe) and hunt.fight_hit(foe, amount, from):   # a mako biting back at the tiger shark hunting it
			src.remove_meta("eco_fight")
			src.player = player
		return
	if src != null and is_instance_valid(src) and "player" in src and src.player != player:
		return                                     # aimed at something else (a predator it's fending off)
	if Game.buffs.has("toxic") and src != null and is_instance_valid(src) and src.is_in_group("creatures") \
			and (src as Node2D).global_position.distance_to(player.global_position) < 40.0:
		poison(src)                                # Toxic: whatever bites you is poisoned
	if _iframes > 0.0 or Game.god():
		return
	if walls and not (src != null and src.has_method("is_swarm")) and not line_open(from, player.global_position):
		return                                     # a wall is in the way
	if src != null and "def" in src and "crab" in str(src.def.get("name", "")):
		amount *= 1.0 - clampf(float(Game.stats().crab_resist) / 100.0, 0.0, 1.0)   # Crabulet: -50%
	if is_instance_valid(guardian) and guardian.catch(from):
		dust.puff(player.global_position + (from - player.global_position).normalized() * 20.0, Vector2.ZERO, Color(0.6, 1.0, 0.8), 4)
		return                                     # the Turtle Guardian's shield took it
	var blk := float(Game.stats().block)
	if blk > 0.0 and randf() * 100.0 < blk:           # Shell Buckler: the hit glances off
		_iframes = 0.4
		Game.popup.emit(player.global_position + Vector2(0, -12), "Blocked!", Color(0.75, 1.0, 0.6))
		dust.puff(player.global_position + (from - player.global_position).normalized() * 8.0, Vector2.ZERO, Color(0.7, 0.9, 0.5), 4)
		return
	var zap := float(Game.stats().storm_zap)
	if zap > 0.0 and src != null and is_instance_valid(src) and src.is_in_group("creatures") \
			and not src.is_in_group("npcs") and src.has_method("hurt") and Time.get_ticks_msec() >= _zap_ms:
		_zap_ms = Time.get_ticks_msec() + 500                  # Storm Charm: a bolt onto whatever hit you
		var b := Node2D.new()
		b.set_script(preload("res://scripts/boltrain.gd"))
		add_child(b)
		b.setup(self, {"damage": zap, "radius": 14.0, "knockback": 40.0}, (src as Node2D).global_position)
	var d := Game.damage(amount)
	_iframes = 0.7 if d >= 5.0 else 0.25           # chip hits (swarms of small things) can't shield you from big ones
	Game.popup.emit(player.global_position + Vector2(0, -12), str(int(d)), Color(1, 0.35, 0.35))
	var kb := 1.0 - clampf(float(Game.stats().knockback_resist) / 100.0, 0.0, 1.0)   # Iron Shield: -50%
	player.velocity = (player.velocity + (player.global_position - from).normalized() * 120.0 * kb).limit_length(200.0)   # hits stack, but never fling you into rock
	player.flash(0.7)


# =================================================================== NPCs (merfolk_boy.gd)
## The Cursed Merfolk Boy: one per world, by the Tide Beacon. His name is picked once per world
## (from the seed, and kept in the save). Hostile creatures near him are pointed at him instead of
## you (_tick_decoy sets their `player`), notice him from def.aggro_bonus x as far (decoy_k), and
## their hits on him come through hurt_player -> _hit_npc.
var npc: Node2D = null
var _decoy_t := 0.0
var _decoyed: Array = []                       # creatures currently after him
const DECOY_SKIP_AI := ["octopus", "jelly", "urchin", "anchor", "traverse", "school"]


func _spawn_npc(save: Dictionary) -> void:
	var d: Dictionary = Game.creatures.get("merfolk_boy", {})
	if d.is_empty():
		return
	var names: Array = d.get("names", ["Finn"])
	var nm := str(save.get("npc_name", ""))
	if not nm in names:
		var r := RandomNumberGenerator.new()
		r.seed = _seed0 * 7919 + 13              # the world's own pick: same seed, same boy
		nm = str(names[r.randi() % names.size()])
	npc = Node2D.new()
	npc.set_script(preload("res://scripts/merfolk_boy.gd"))
	creature_root.add_child(npc)
	npc.setup(self, d, unstick(spawn_point + Vector2(14, -14), Vector2(5, 7)), nm)


## The boy is alive and can be targeted.
func npc_up() -> bool:
	return is_instance_valid(npc) and not npc.dead and npc.is_in_group("creatures")


## Notice-range factor for creature c: x1.5 while it's after the boy (he's an easy mark).
func decoy_k(c: Node) -> float:
	if _eco_clock < float(c.get_meta("bored_until", 0.0)):
		return 0.0                                        # lost interest in you (eco_hunt.gd moods)
	return float(npc.def.get("aggro_bonus", 1.5)) if is_instance_valid(npc) and c.get("player") == npc else 1.0


func _notice_of(c: Node) -> float:
	var d: Dictionary = c.def
	for k in ["aggro_range", "notice", "trigger", "lunge"]:
		if d.has(k):
			return float(d[k])
	return 90.0


func _tick_decoy(delta: float) -> void:
	_decoy_t -= delta
	if _decoy_t > 0.0:
		return
	_decoy_t = 0.15
	var up := npc_up()
	var np: Vector2 = npc.global_position if up else Vector2.INF
	var pp := player.global_position
	var bonus: float = float(npc.def.get("aggro_bonus", 1.5)) if up else 1.0
	_decoyed.clear()
	for c in Game.live_creatures():
		if not is_instance_valid(c) or c == npc or c.is_in_group("npcs") or not "player" in c or c.get("def") == null:
			continue
		if c.has_meta("hunting") or c.has_meta("eco_threat"):
			continue                                      # hunting prey / running from a predator (eco_hunt.gd)
		var on_npc: bool = c.player == npc and up
		if not up:
			if c.player != player:
				c.player = player
			continue
		var d: Dictionary = c.def
		if str(d.get("ai", "")) in DECOY_SKIP_AI or d.get("boss", false) or c.has_method("is_boss"):
			continue
		if not (str(d.get("disposition", "")) == "hostile" or c.has_meta("npc_foe")):
			if on_npc:
				c.player = player
			continue
		var r := _notice_of(c) * Game.lure_k() * bonus
		var dn: float = c.global_position.distance_to(np)
		var dp: float = c.global_position.distance_to(pp)
		var want := dn < r and dn / bonus < dp
		if on_npc:
			want = dn < r * 1.6 and dn / bonus < dp * 1.25      # stays on him a while (no flicker)
		c.player = npc if want else player
		if want:
			_decoyed.append(c)


## A creature's attack (world.hurt_player) that was aimed at the boy lands on him instead.
func _hit_npc(amount: float, from: Vector2, src: Node) -> bool:
	if not npc_up():
		return false
	var np: Vector2 = npc.global_position
	if src != null and is_instance_valid(src) and src.get("player") == npc:
		npc.hurt_by(amount, from, src)
		return true
	if src != null or _decoyed.is_empty():
		return false
	if from.distance_to(np) < from.distance_to(player.global_position) and from.distance_to(np) < 40.0:
		var best: Node = null                        # who did it: the nearest creature after him
		var bd := INF
		for c in _decoyed:
			if is_instance_valid(c) and c.global_position.distance_to(from) < bd:
				bd = c.global_position.distance_to(from)
				best = c
		npc.hurt_by(amount, from, best)
		return true
	return false


## A creature's shot (projectile.gd) passing through the boy hits him.
func npc_shot(pos: Vector2, dmg: float) -> bool:
	if npc_up() and npc.covers(pos):
		npc.hurt_by(dmg, pos, null)
		return true
	return false


## The NPC under p, if you're close enough to talk (12 blocks).
func npc_at(p: Vector2) -> Node2D:
	if npc_up() and npc.covers(p) and npc.global_position.distance_to(player.global_position) < 12.0 * TILE:
		return npc
	return null


func talk_npc(n: Node2D) -> void:
	var hud = get_node_or_null("/root/GameRoot/HUD/Root")
	if hud:
		hud.open_dialogue(n)


## Rolls a creature's drop table: [[item, chance, min, max], ...]
func roll_drops(drops: Array, pos: Vector2) -> void:
	for d in drops:
		if rng.randf() < float(d[1]):
			spawn_drop(pos, d[0], rng.randi_range(int(d[2]), int(d[3])))


## A bonefish struck something: it bursts into bones, hurting everything close by.
func bone_burst(src: Node2D, pos: Vector2, r: float, dmg: float) -> void:
	var s := Sprite2D.new()                                     # its current frame flies apart as bones
	var at := AtlasTexture.new()
	var spr: Sprite2D = src.sprite
	var fw := spr.texture.get_width() / spr.hframes
	at.atlas = spr.texture
	at.region = Rect2(spr.frame * fw, 0, fw, spr.texture.get_height())
	s.texture = at
	s.flip_h = spr.scale.x < 0.0
	creature_root.add_child(s)
	s.global_position = spr.global_position
	shatter_sprite(s, 12)
	s.queue_free()
	dust.puff(pos, Vector2(0, -8), Color(0.9, 0.86, 0.74), 16)
	var l := PointLight2D.new()
	l.texture = _light_tex
	l.texture_scale = r / 40.0
	l.color = Color(1.0, 0.72, 0.5)
	l.energy = 1.4
	l.position = pos
	add_child(l)
	get_tree().create_timer(0.15).timeout.connect(l.queue_free)
	for c in Game.live_creatures():
		if c == src:
			continue
		var rr := 7.0
		if c.has_method("hit_radius"):
			rr = c.hit_radius()
		if c.global_position.distance_to(pos) < r + rr * 0.5:
			c.hurt(dmg * 0.5, pos, 90.0)
	if player.global_position.distance_to(pos) < r + 6.0:
		_iframes = 0.0
		hurt_player(dmg, pos, null, false)
	creature_killed(src)
	src.queue_free()


## Blood (or a glow) for a creature dying: size from its hit radius.
## Cover (Living Ocean part 8): the nearest open cell within r tiles where a small fish can tuck in:
## a nook (4+ of its 8 neighbours rock), sea grass, or coral. INF = none; reachable in a straight line.
func cover_near(p: Vector2, r: int) -> Vector2:
	var c0 := Vector2i((p / TILE).floor())
	var best := Vector2.INF
	var bd := INF
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var c := c0 + Vector2i(dx, dy)
			if solid.has(c):
				continue
			var d := float(dx * dx + dy * dy)
			if d >= bd or d > float(r * r):
				continue
			var ok: bool = grass.has(c) or (is_instance_valid(coral) and coral.has(c))
			if not ok:
				var n := 0
				for o in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]:
					if solid.has(c + o):
						n += 1
				ok = n >= 4
			if not ok:
				continue
			var at := Vector2(c) * TILE + Vector2(4, 4)
			if ray_first_solid(p, at) != null:
				continue
			bd = d
			best = at
	return best


## A fish reached its cover: it tucks in and is gone (fades out where you can see it).
func hide_in_cover(c: Node2D) -> void:
	c.remove_meta("cover_to")
	if is_instance_valid(hunt):
		hunt.escapes += 1
	leave(c)


## Eaten by a predator (eco_hunt.gd): blood / ghost glow, no drops, no remains, gone.
func eco_kill(c: Node2D) -> void:
	bleed_from(c)
	if hunt:
		hunt.forget(c)
		hunt.add_carrion(c.global_position)
	_fading.erase(c)
	if c.has_meta("dir"):
		_release(c)
	else:
		c.remove_from_group("creatures")
		c.queue_free()


func bleed_from(c: Node2D, size := -1.0) -> void:
	if blood == null or not is_instance_valid(c):
		return
	if size < 0.0:
		size = float(c.hit_radius()) if c.has_method("hit_radius") else 6.0
	var d: Dictionary = c.get("def") if c.get("def") is Dictionary else {}
	var nm := str(d.get("name", ""))
	var ai := str(d.get("ai", ""))
	if nm in Game.UNDEAD or "ghost" in nm or ai == "dead_swarm_unit":
		blood.shine(c.global_position, size, GHOST_GLOW)
		return
	if ai == "jelly" or d.has("glow_light"):
		var col := Color(str(d.get("glow_light", d.get("light_col", "#ff9959"))))
		blood.shine(c.global_position, size, col)
		return
	var v = c.get("vel")
	blood.spill(c.global_position, size, v if v is Vector2 else Vector2.ZERO)


## Blood at a point (school fish, bosses without a creature node).
func bleed(at: Vector2, size: float, vel := Vector2.ZERO) -> void:
	if blood:
		blood.spill(at, size, vel)


func creature_died(c: Node2D) -> void:
	creature_killed(c)
	spawn_remains(c.global_position, c.sprite, true)
	c.queue_free()


## Bookkeeping for a kill (drops, spawn counts) without removing the node, for creatures
## that play their own death (jellyfish tentacles collapsing, a sea spider curling up).
const ROYAL_CALF := 0.25
const ROYAL_EARLY := 0.5                # before the Dark Goliath is beaten the crowned calf is half as common

func creature_killed(c: Node2D) -> void:
	if hunt:
		hunt.forget(c)
		hunt.add_carrion(c.global_position)
	dust.puff(c.global_position, Vector2(0, -8), Color(0.95, 0.9, 1.0), 12)
	bleed_from(c)
	if Game.wearing_set("verdant") and "turtle" in str(c.def.get("name", "")) and not c.has_method("is_boss"):
		Game.life = maxf(0.0, Game.life - 999.0)       # the Verdant set's curse: never harm a turtle
		Game.life_changed.emit()
		Game.message("The Verdant armour turns on you. You monster.", Color(1.0, 0.4, 0.4))
	if bool(c.def.get("royal", false)):                  # the crowned calf: its father comes
		Game.message("A furious call echoes through the ice...", Color(0.7, 0.92, 1.0))
		summon_big("narwhal_king", c.global_position + Vector2(260.0 * (1.0 if randf() < 0.5 else -1.0), -40))
	roll_drops(c.def.get("drops", []), c.global_position)
	var one: Array = c.def.get("drop_one", [])                # exactly one of these, each as likely
	if not one.is_empty():
		spawn_drop(c.global_position, str(one[randi() % one.size()]), 1)   # truly random (not the world seed)
	var key: String = c.get_meta("spawn_key", c.def.get("group", c.def.name))
	_alive[key] = maxi(0, int(_alive.get(key, 1)) - 1)
	_tokens.erase(c)
	c.remove_from_group("creatures")


const Remains = preload("res://scripts/remains.gd")
var _remain_tex := {}


func _remain(tex: Texture2D, pos: Vector2, v: Vector2, spin: float, life: float, sink: float) -> Sprite2D:
	var r := Sprite2D.new()
	r.set_script(Remains)
	r.texture = tex
	r.position = pos
	r.z_index = 3
	creature_root.add_child(r)
	r.setup(self, v, spin, life, sink)
	return r


## Corpse (the creature's sprite, belly-up and greyed) + a skeleton + bone and gore bits.
func spawn_remains(pos: Vector2, spr: Sprite2D, big: bool) -> void:
	if _remain_tex.is_empty():
		for k in ["fishbone", "fishbone_big", "bone_bit", "gore_bit"]:
			_remain_tex[k] = load("res://assets/fx/%s.png" % k)
	if spr:
		var corpse := _remain(spr.texture, pos, Vector2(randf_range(-6, 6), -6), randf_range(-0.6, 0.6), 7.0, 7.0)
		corpse.hframes = spr.hframes
		corpse.frame = 0
		corpse.flip_v = true
		corpse.flip_h = spr.flip_h
		corpse.self_modulate = Color(0.62, 0.6, 0.72)
	_remain(_remain_tex["fishbone_big" if big else "fishbone"], pos + Vector2(0, -2),
			Vector2(randf_range(-14, 14), randf_range(-22, -10)), randf_range(-3, 3), 6.0, 9.0)
	for i in (6 if big else 3):
		var k := "gore_bit" if i % 2 == 0 else "bone_bit"
		_remain(_remain_tex[k], pos, Vector2(randf_range(-30, 30), randf_range(-34, 4)),
				randf_range(-8, 8), randf_range(2.5, 4.5), 14.0)


# =================================================================== creature spawning
var _alive := {}              # creature name -> count
var _spawn_t := 0.0
## Make one creature with the right script for its ai. spawn_key = the spawn-table name it
## counts against (so deaths free up the right slot).
func spawn_creature(d: Dictionary, p: Vector2, spawn_key := "") -> Node2D:
	var c := Node2D.new()
	var path := "res://scripts/creature.gd"
	match str(d.get("ai", "")):
		"urchin": path = "res://scripts/urchin.gd"
		"hunter", "ambusher", "ghost", "shoal", "cruiser", "eel", "bonefish", "grouper", "squid", "marlin": path = "res://scripts/predator.gd"
		"frilled": path = "res://scripts/frilled_shark.gd"
		"moray": path = "res://scripts/moray.gd"
		"octopus": path = "res://scripts/octopus.gd"
		"sailor": path = "res://scripts/sailor.gd"
		"flock", "stalker", "charger", "pod": path = "res://scripts/swimmer.gd"
		"jelly": path = "res://scripts/jellyfish.gd"
		"spider": path = "res://scripts/sea_spider.gd"
		"sand_worm": path = "res://scripts/sand_worm.gd"
		"giant_hermit": path = "res://scripts/giant_hermit.gd"
	c.set_script(load(path))
	creature_root.add_child(c)
	c.setup(self, d, p, rng.randi())
	if not d.get("boss", false) and not c.has_method("is_boss"):
		fade_in(c)                                     # every creature arrives softly
	var key := spawn_key if spawn_key != "" else str(d.get("group", d.name))
	c.set_meta("spawn_key", key)
	_alive[key] = int(_alive.get(key, 0)) + 1
	return c


func _is_big(d: Dictionary) -> bool:
	return str(d.get("ai", "")) in BIG_AI and not bool(d.get("young", false))


func _big_nearby(p: Vector2, r: float) -> bool:
	for c in Game.live_creatures():
		if _is_big(c.def) and c.global_position.distance_to(p) < r:
			return true
	return false


func _species_known(name_: String) -> bool:
	if Game.creatures.has(name_):
		return true
	for k in Game.creatures:
		if str(Game.creatures[k].get("group", "")) == name_:
			return true
	return false


## A spawn name is a species, or a group (e.g. "crab" = any crab_<colour>_<size>).
# ------------------------------------------------------------------ urchin colonies
## Urchins grow in colonies of one colour: each COLONY_CELL x COLONY_CELL tile patch has its own
## colour (world seed hash); COLONY_ODD of urchins are a neighbour's colour so edges blend.
const URCHIN_COLS := ["purple", "black", "darkred", "brown"]
const COLONY_CELL := 14
const COLONY_ODD := 0.15
const URCHIN_SIZE_W := {"s": 0.5, "m": 0.35, "l": 0.15}


func _colony_col(p: Vector2) -> String:
	var c := Vector2i((p / (TILE * COLONY_CELL)).floor())
	if rng.randf() < COLONY_ODD:
		c += Vector2i(rng.randi_range(-1, 1), rng.randi_range(-1, 1))
	return URCHIN_COLS[posmod(hash([_seed0, c.x, c.y, "urchin"]), URCHIN_COLS.size())]


func _urchin_col_of(n: String) -> String:
	for col in URCHIN_COLS:
		if ("_" + col) in n:
			return col
	return URCHIN_COLS[0]


## An urchin def of that kind and colour: seabed (size by URCHIN_SIZE_W), floating (any size) or mini.
func _urchin_def(kind: String, col: String) -> Dictionary:
	var name_ := ""
	if kind == "urchin_mini":
		name_ = "urchin_mini_" + col
	else:
		var r := rng.randf()
		var sz := "s" if r < URCHIN_SIZE_W.s else ("m" if r < URCHIN_SIZE_W.s + URCHIN_SIZE_W.m else "l")
		name_ = ("urchin_float_" if kind == "urchin_float" else "urchin_") + col + "_" + sz
	return Game.creatures.get(name_, {})


func _pick_species(name_: String) -> Dictionary:
	if Game.creatures.has(name_):
		return Game.creatures[name_]
	var opts := []
	for k in Game.creatures:
		if str(Game.creatures[k].get("group", "")) == name_:
			opts.append(Game.creatures[k])
	return opts[rng.randi() % opts.size()]


func _habitat_point(h: String) -> Vector2:
	if biome == "arctic":
		return _arctic_point(h)
	if biome == "wrecks":
		return _wreck_point(h)
	var x := _ox + rng.randi_range(6, CW - 7)
	var y: int
	match h:
		"open":
			y = surface[x] - rng.randi_range(8, 18)
			if biome == "kelp" and _kelp_density(Vector2(x * TILE, y * TILE)) > 0.5:
				return Vector2.INF                  # sea bass want the open gaps
		"reef": y = surface[x] - rng.randi_range(2, 5)
		"upper":                                     # high water: a column inside the spawn ring (few lines, rare hits otherwise)
			var px := int(player.global_position.x / TILE)
			if px >= _ox and px < _ox + CW:
				x = clampi(px + rng.randi_range(int(_cfg("spawn_near")), int(_cfg("spawn_far")) - 6) * (1 if rng.randf() < 0.5 else -1), _ox + 6, _ox + CW - 7)
			y = maxi(8, surface[x] - rng.randi_range(22, 34))
		"cave": y = surface[x] + rng.randi_range(14, 60)
		"seabed": y = surface[x] - 1
		"rocktop", "pebble", "sand", "crevice", "boulder", "floor", "stonebed", "rock", "star", "rock_cave", "rock_cave_open":
			if biome == "rocky":
				var key := h
				if h == "rock":
					key = "rocktop"
				elif h == "stonebed":
					key = "pebble" if rng.randf() < 0.6 else "sand"
				elif h == "star":
					key = ["rocktop", "sand", "wall", "wall", "pebble"][rng.randi() % 5]
				var list: Array = _cells.get(key, [])
				if list.is_empty():
					return Vector2.INF
				var c: Vector2i = list[rng.randi() % list.size()]
				return Vector2(c.x * TILE + 4, c.y * TILE + 4)
			if h != "rock":
				return Vector2.INF
			if int(solid.get(Vector2i(x, surface[x]), -1)) != Mat.MOSSROCK:
				return Vector2.INF
			y = surface[x] - 1
		"drift":
			y = surface[x] - rng.randi_range(4, 26)
		"kelp":
			if kelps.is_empty():
				return Vector2.INF
			var k: Node2D = kelps[rng.randi() % kelps.size()]
			var kp: Vector2 = k.global_position + Vector2(rng.randf_range(-12, 12), -rng.randf_range(16, 80))
			x = int(kp.x / TILE)
			y = int(kp.y / TILE)
	var p := Vector2i(x, y)
	if not in_world(p) or solid.has(p) or solid.has(p + Vector2i.LEFT) or solid.has(p + Vector2i.RIGHT):
		return Vector2.INF
	if h == "cave" and not wall.has(p):
		return Vector2.INF
	return Vector2(p) * TILE + Vector2(4, 4)


# =================================================================== decor
func _load_rubble() -> void:
	var f := FileAccess.open("res://assets/decor/rubble/rubble.json", FileAccess.READ)
	for d in JSON.parse_string(f.get_as_text()):
		d["tex"] = load("res://" + d.file)
		if d.mat == "grass":                          # sea grass layer: "<shade>_<blocks tall>"
			var gk := "%s_%d" % [d.shade, int(d.tall)]
			if not grass_defs.has(gk):
				grass_defs[gk] = []
			grass_defs[gk].append(d)
			continue
		var into: Dictionary = rubble_live if "_live_" in str(d.name) else rubble_defs
		if not into.has(d.mat):
			into[d.mat] = []
		into[d.mat].append(d)


## Living rubble (brain coral, sea grass; bleached coral in the Wrecks) replaces LIVE_K of the
## ordinary piles in the biomes listed in LIVE_BIOMES, near the seabed. Picked by a cell hash
## (no rng draw), so older worlds keep the rest of their layout.
var rubble_live := {}
var grass_defs := {}               # "<shade>_<blocks tall>" -> sea grass tufts (the swaying layer, `_seagrass`)
var grass := {}                    # cell over the floor -> sea grass Sprite2D
const LIVE_K := 0.2
const LIVE_BIOMES := {"wreck": ["wrecks"]}   # (reef / kelp brain mounds retired with the old coral)
const LIVE_DEPTH := 14             # tiles under the column's surface it may still grow


func _live_rubble(d: Dictionary, p: Vector2i) -> Dictionary:
	var list: Array = rubble_live.get(d.mat, [])
	if list.is_empty() or not biome in LIVE_BIOMES.get(d.mat, []):
		return d
	if p.x >= 0 and p.x < surface.size() and p.y > surface[p.x] + LIVE_DEPTH:
		return d
	var h := absi((p.x * 83492791) ^ (p.y * 2971215073)) % 1000
	if float(h) / 1000.0 >= LIVE_K:
		return d
	var wide := int(d.w) > 10                # same footprint, so placement (and the rng) is unchanged
	var same: Array = list.filter(func(e): return (int(e.w) > 10) == wide)
	return d if same.is_empty() else same[(h / 7) % same.size()]


## Rubble sits on floor cell p (1 or 2 tiles wide). Purely decorative.
func _place_rubble(p: Vector2i, used: Dictionary) -> void:
	var m := int(solid[p])
	var list: Array = rubble_defs.get(RUBBLE_MAT[m] if m < RUBBLE_MAT.size() else "", [])
	if list.is_empty():
		return
	var d: Dictionary = _live_rubble(list[rng.randi() % list.size()], p)
	var wide := int(d.w) > 10
	if wide and (not _floor(p + Vector2i.RIGHT) or used.has(p + Vector2i.RIGHT)):
		return
	var s := Sprite2D.new()
	s.texture = d.tex
	s.centered = false
	s.flip_h = rng.randf() < 0.5
	var span := TILE * (2 if wide else 1)
	s.position = Vector2(p.x * TILE + (span - int(d.w)) / 2, p.y * TILE - int(d.h) + 2)
	decor_back.add_child(s)
	var cells := [p + Vector2i.UP]
	if wide:
		cells.append(p + Vector2i(1, -1))
	s.set_meta("rubble_cells", cells)
	s.set_meta("rubble_mat", int(solid[p]))
	for c in cells:
		rubble[c] = s
		used[c + Vector2i.DOWN] = true
		_register(c + Vector2i.DOWN, [s])


## Breaks rubble occupying `cell` (any tool or weapon). Drops nothing, just a puff.
func break_rubble(cell: Vector2i) -> bool:
	if coral and coral.hit(cell):
		return true
	if _hit_coral(cell):
		return true
	var hit_grass := _cut_grass(cell)
	if not rubble.has(cell):
		return hit_grass
	var s = rubble[cell]                          # untyped: it may already have been freed
	if is_instance_valid(s):
		dust.puff(s.position + s.texture.get_size() / 2.0, Vector2(0, -8), mat_color(int(s.get_meta("rubble_mat"))), 6)
		shatter_sprite(s)
		var cells: Array = s.get_meta("rubble_cells")
		for c in cells:
			rubble.erase(c)
		if _built:
			_dormant(cells[0] + Vector2i.DOWN, [s])  # regrows later
		else:
			s.queue_free()
	else:
		rubble.erase(cell)
	return true


## Sea grass: a layer over everything else on the floor (it takes no decor slot, so kelp, coral,
## rubble and plots share its cells). Tufts up to 4 blocks tall in yellowish / green / brownish
## clumps from noise: thick through the Kelp Forest (seabed and underground), patches on the
## Reef sand. Any hit cuts a tuft (hidden, `grass_cut` timer, regrows out of view like kelp);
## a tuft whose floor is dug or whose cell is built in goes for good. Placed at the end of the
## build on the whole world (own noise + rng); cut timers saved as `grass_cut`.
const GRASS_FLOOR := [Mat.SAND, Mat.HARDSAND, Mat.GOLDSAND, Mat.PLANTMUSH]
const GRASS_UNDER := [Mat.CAVE, Mat.MOSSROCK, Mat.SEDIMENT]   # extra floors underground
const GRASS_BIOMES := {"kelp": [0.05, 0.3], "reef": [0.42, 0.0]}   # biome -> [surface threshold, underground threshold] (lower = more; 0 = none)
const GRASS_FRONT := 0.2           # share drawn in front of the diver, for depth
const GRASS_SHADES := ["yellow", "green", "brown"]
var grass_cut := {}                # cell -> seconds until it regrows
var _grass_t := 0.0


## The coral layer (coral.gd) on every Beginner Reef, Rocky Reef and Arctic chunk, surface and
## underground, plus a sparse dark-coloured set on Dark Caverns darkstone (rules biome "dark"; never structures, protected or no-build cells, or built blocks).
## It replaces the old coral decor there (coral / coral_big / brain / whip), which is still placed
## by the generators so their rng draws, and so every other layout, stay the same.
const CORAL_BIOMES := ["reef", "rocky", "arctic", "wrecks"]   # wrecks: bleached (rules "bleach")
const OLD_CORAL := ["coral", "coral_big", "brain", "whip", "glow", "cave", "bleached", "bleached_big"]   # retired everywhere
const CORAL_GROUND := [Mat.SAND, Mat.CORAL, Mat.REEF, Mat.CAVE, Mat.HARDSAND, Mat.GOLDSAND, Mat.MOSSROCK,
	Mat.SEDIMENT, Mat.PEBBLES, Mat.SILT, Mat.FROSTROCK, Mat.DEEPFROST, Mat.IRON, Mat.GOLD]
const CORAL_WRECK_GROUND := [Mat.WRECKSAND, Mat.GRAVEROCK, Mat.SAND, Mat.CAVE, Mat.HULL, Mat.DECK, Mat.BEAM]   # ship wood too


## Small enclosed pockets carved into solid rock underground (own rng, before the coral) so the
## coral finds grottos to fill: ellipses rx 3-6 / ry 2-4, only where the rock round them is whole
## (they stay sealed), natural rock, not protected, not the Dark Caverns. Per chunk: CORAL_POCKETS.
const CORAL_POCKETS := {"reef": 26, "rocky": 18, "arctic": 16}
const POCKET_ROCK := [Mat.CAVE, Mat.REEF, Mat.SAND, Mat.HARDSAND, Mat.MOSSROCK, Mat.SEDIMENT, Mat.PEBBLES,
	Mat.SILT, Mat.FROSTROCK, Mat.DEEPFROST]


func _coral_pockets() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(["coral_pockets", _seed0])
	for i in (LAYOUT.size() if full else 1):
		var b: String = LAYOUT[i] if full else biome
		var want := int(CORAL_POCKETS.get(b, 0))
		var x0 := i * CHUNK if full else 0
		var made := 0
		for t in want * 30:
			if made >= want:
				break
			var cx := r.randi_range(x0 + 10, x0 + CHUNK - 11)
			var cy := r.randi_range(int(surface[clampi(cx, 0, W - 1)]) + 14, H - DARK - 14)
			var rx := r.randi_range(3, 6)
			var ry := r.randi_range(2, 4)
			var ok := true
			for dy in range(-ry - 2, ry + 3):
				for dx in range(-rx - 2, rx + 3):
					var c := Vector2i(cx + dx, cy + dy)
					if not solid.has(c) or not int(solid[c]) in POCKET_ROCK or protected.has(c) or no_build.has(c) \
							or in_dark(c) or objects.has(c):
						ok = false
						break
				if not ok:
					break
			if not ok:
				continue
			for dy in range(-ry, ry + 1):
				for dx in range(-rx, rx + 1):
					var e := pow(dx / (rx + 0.5), 2.0) + pow(dy / (ry + 0.5), 2.0)
					if e <= 1.0 + r.randf_range(-0.12, 0.05):
						var c := Vector2i(cx + dx, cy + dy)
						solid.erase(c)
						shape.erase(c)
						_free_deco(c)
			made += 1


## Rocky Reef dressing (own rng, end of the build, before the coral so it grows on them): sand
## drifts over the seabed's top blocks in noise patches, and reef-rock boulders 2-3 blocks wide
## (1-2 tall, rounded with slopes) scattered over the seabed and the underground floors.
const ROCKY_SAND := 0.12           # noise threshold for the sand patches (-1..1, lower = more)
const BOULDERS_TOP := 22           # per Rocky chunk on the seabed
const BOULDERS_UNDER := 45         # per Rocky chunk underground
const BOULDER_ROCK := [Mat.SEDIMENT, Mat.PEBBLES, Mat.MOSSROCK, Mat.SAND, Mat.CAVE, Mat.REEF]


func _rocky_scatter() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(["rocky_scatter", _seed0])
	var n := FastNoiseLite.new()
	n.seed = r.randi()
	n.frequency = 0.045
	for i in (LAYOUT.size() if full else 1):
		if (LAYOUT[i] if full else biome) != "rocky":
			continue
		var x0 := i * CHUNK if full else 0
		var x1 := mini(x0 + CHUNK, W)
		for x in range(maxi(x0, 1), x1 - 1):                   # sand drifts on the top blocks
			if n.get_noise_1d(x) < ROCKY_SAND:
				continue
			var y := _top_solid(x)
			if y < 0 or y < int(surface[x]) - 4:
				continue                                         # not on pillar tops
			for k in (2 if n.get_noise_1d(x + 999) > 0.0 else 1):
				var c := Vector2i(x, y + k)
				if solid.has(c) and int(solid[c]) in BOULDER_ROCK and not protected.has(c) and not no_build.has(c):
					solid[c] = Mat.SAND
		var placed := 0
		for t in BOULDERS_TOP * 6:                               # boulders on the seabed
			if placed >= BOULDERS_TOP:
				break
			var x := r.randi_range(x0 + 2, x1 - 5)
			var y := _top_solid(x)
			if y > 0 and _boulder(Vector2i(x, y), r):
				placed += 1
		placed = 0
		for t in BOULDERS_UNDER * 12:                            # and on cave floors
			if placed >= BOULDERS_UNDER:
				break
			var x := r.randi_range(x0 + 2, x1 - 5)
			var y := r.randi_range(int(surface[x]) + 8, H - DARK - 8)
			if solid.has(Vector2i(x, y)) or in_dark(Vector2i(x, y)):
				continue
			while y < H - DARK and not solid.has(Vector2i(x, y + 1)):
				y += 1
			if _boulder(Vector2i(x, y + 1), r):
				placed += 1


func _top_solid(x: int) -> int:
	for y in range(1, H):
		if solid.has(Vector2i(x, y)):
			return y
	return -1


## A boulder standing on floor row f.y from f.x: w 2-3, h 1-2, on a flat floor with open room.
func _boulder(f: Vector2i, r: RandomNumberGenerator) -> bool:
	var w := r.randi_range(2, 3)
	var h := 1 if w == 2 and r.randf() < 0.5 else r.randi_range(1, 2)
	for dx in w:
		var g := f + Vector2i(dx, 0)
		if not solid.has(g) or shape.has(g) or not int(solid[g]) in BOULDER_ROCK:
			return false
		for dy in range(1, h + 3):                             # room above (and a little more to swim by)
			var c := g - Vector2i(0, dy)
			if solid.has(c) or protected.has(c) or no_build.has(c) or objects.has(c) or ropes.has(c) or in_dark(c):
				return false
	for dx in w:
		_free_deco(f + Vector2i(dx, 0))                         # whatever grew on that floor goes
		for dy in range(1, h + 1):
			var c := f + Vector2i(dx, -dy)
			_free_deco(c)
			var rb = rubble.get(c)
			if is_instance_valid(rb):
				for rc in rb.get_meta("rubble_cells", []):
					rubble.erase(rc)
				rb.queue_free()
			rubble.erase(c)
			if grass.has(c):
				if is_instance_valid(grass[c]):
					grass[c].queue_free()
				grass.erase(c)
			solid[c] = Mat.REEF
	var top := f.y - h                                            # rounded top: slopes on the end cells
	shape[Vector2i(f.x, top)] = SHAPE_BR
	shape[Vector2i(f.x + w - 1, top)] = SHAPE_BL
	return true


## Cells coral must leave clear: every object (chests, furniture) and landmark decor (statues,
## structure props, giant bones...) plus 2 cells round each, other decor / rubble / grass themselves, and the home beacon / spawn area.
const CORAL_LANDMARKS := ["ruin_", "ancient_merfolk", "ancient_fish", "gold_rubble", "lab_scrap", "bone_big",
	"crate", "frozen_crate", "sled", "ice_throne", "obelisk", "lure", "coral_altar"]
const CORAL_BEACON_CLEAR := 7      # tiles each side of the beacon / spawn
const CORAL_NO_ROOT := ["kelp", "kelp_tall", "kelp_glow", "kelp_brown", "glow_kelp", "leafy", "leafy_glow", "algae",
	"algae_clump", "sponge", "sponge_small"]
const CORAL_SAND := [Mat.SAND, Mat.GOLDSAND, Mat.HARDSAND]   # coral grows far less on bare sand


func _coral_keep_clear() -> Dictionary:
	var out := {}
	var grow := func(r: Rect2, m := 1) -> void:
		for y in range(int(floor((r.position.y + 1) / TILE)) - m, int(floor((r.end.y - 2) / TILE)) + 1 + m):
			for x in range(int(floor((r.position.x + 1) / TILE)) - m, int(floor((r.end.x - 2) / TILE)) + 1 + m):
				out[Vector2i(x, y)] = true
	for c in objects:                                          # chests / objects: 2 blocks round them
		grow.call(Rect2(Vector2(c) * TILE, Vector2(TILE, TILE)), 2)
		var o: Dictionary = objects[c]
		if is_instance_valid(o.get("sprite")):
			grow.call((o.sprite as Sprite2D).get_global_transform() * (o.sprite as Sprite2D).get_rect(), 2)
	for c in deco:
		for n in deco[c]:
			if not (n is Sprite2D) or not is_instance_valid(n):
				continue
			var k := str(n.get_meta("dkind", ""))
			var land := k.contains("statue")
			for pre in CORAL_LANDMARKS:
				if k.begins_with(pre):
					land = true
			# landmarks (statues, props) get 2 blocks round them; plants, sponges and the rest
			# just their own drawn box, so coral never overlaps them
			grow.call((n as Sprite2D).get_global_transform() * (n as Sprite2D).get_rect(), 2 if land else 0)
	for c in rubble:
		var rb = rubble[c]
		if is_instance_valid(rb):
			grow.call((rb as Sprite2D).get_global_transform() * (rb as Sprite2D).get_rect(), 0)
	for c in grass:
		var g = grass[c]
		if is_instance_valid(g):
			grow.call((g as Sprite2D).get_global_transform() * (g as Sprite2D).get_rect(), 0)
	var bx := W / 2 - 6                                          # _place_beacon(W / 2 - 6); spawn is beside it
	var by := int(surface[bx])
	for x in range(bx - CORAL_BEACON_CLEAR, W / 2 + CORAL_BEACON_CLEAR + 1):
		for y in range(by - 12, by + 3):
			out[Vector2i(x, y)] = true
	return out


func _coral_layer() -> void:
	for c in deco.keys():                                   # the old coral goes, in every biome
		var old := false
		for n in deco[c]:
			if is_instance_valid(n) and str(n.get_meta("dkind", "")) in OLD_CORAL:
				old = true
		if not old:
			continue
		for n in deco[c]:
			if is_instance_valid(n):
				for rc in n.get_meta("rubble_cells", []):
					rubble.erase(rc)
				n.queue_free()
		deco.erase(c)
	coral.keep_clear = _coral_keep_clear()
	coral.no_root = {}                                       # floors with sea grass / kelp / plants on them
	for c in grass:
		coral.no_root[c + Vector2i.DOWN] = true
	for c in deco:
		for n in deco[c]:
			if is_instance_valid(n) and str(n.get_meta("dkind", "")) in CORAL_NO_ROOT:
				coral.no_root[c] = true
	var ok := func(c: Vector2i) -> bool:
		return not in_dark(c) and not protected.has(c) and not no_build.has(c) and not objects.has(c)
	var base := hash(["coral", _seed0])
	if full:
		for i in LAYOUT.size():
			if LAYOUT[i] in CORAL_BIOMES:
				coral.populate(Rect2i(i * CHUNK, 1, CHUNK, H - 2), LAYOUT[i], base + i * 7717, ok,
						CORAL_WRECK_GROUND if LAYOUT[i] == "wrecks" else [])
	elif biome in CORAL_BIOMES:
		coral.populate(Rect2i(1, 1, W - 2, H - 2), biome, base, ok, CORAL_WRECK_GROUND if biome == "wrecks" else [])
	var dark_ok := func(c: Vector2i) -> bool:               # the Dark Caverns: their own sparse coral
		return in_dark(c) and not protected.has(c) and not no_build.has(c) and not objects.has(c)
	coral.populate(Rect2i(1, H - DARK - 8, W - 2, DARK + 7), "dark", base + 99991, dark_ok, [Mat.DARKSTONE])


func _seagrass() -> void:
	grass.clear()
	grass_cut.clear()
	if grass_defs.is_empty() or _start in ["paradise", "aquarium", "gallery"]:
		return
	var n := FastNoiseLite.new()                     # clumps
	n.seed = hash([_seed0, "grass"])
	n.frequency = 0.09
	var sh := FastNoiseLite.new()                    # which shade a clump is
	sh.seed = hash([_seed0, "grass_shade"])
	sh.frequency = 0.045
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed0, "grass_tufts"])
	for x in range(1, W - 1):
		var b := _biome_at(x)
		if not GRASS_BIOMES.has(b):
			continue
		var th: Array = GRASS_BIOMES[b]
		var top := int(surface[x])
		for y in range(maxi(1, top - 2), H - DARK):
			var f := Vector2i(x, y)
			if not solid.has(f):
				continue
			var c := f + Vector2i.UP
			var under := y > top + 2
			var fm := int(solid[f])
			if solid.has(c) or not (fm in GRASS_FLOOR or (under and fm in GRASS_UNDER)) or shape.has(f) or objects.has(c) \
					or no_build.has(c) or protected.has(f) or in_dark(f):
				continue
			var t: float = th[1] if under else th[0]
			if t <= 0.0:
				continue
			var v := (n.get_noise_2d(x, y * 1.6) + 1.0) * 0.5      # 0..1
			var k := (v - t) / maxf(0.01, 1.0 - t)                  # 0 at the clump edge .. 1 at its heart
			if k <= 0.0 or r.randf() > 0.35 + k:
				continue
			var room := 0                                            # open cells above (max 4)
			while room < 4 and not solid.has(c + Vector2i(0, -room)):
				room += 1
			var tall := clampi(int(round(1.0 + k * 3.2 + r.randf_range(-0.6, 0.6))), 1, room)
			var sv := (sh.get_noise_2d(x, y) + 1.0) * 0.5
			var shade: String = GRASS_SHADES[0 if sv < 0.38 else (1 if sv < 0.68 else 2)]
			if r.randf() < 0.15:
				shade = GRASS_SHADES[r.randi() % 3]
			var list: Array = grass_defs.get("%s_%d" % [shade, tall], [])
			if list.is_empty():
				continue
			var d: Dictionary = list[r.randi() % list.size()]
			var s := Sprite2D.new()
			s.texture = d.tex
			s.centered = false
			s.flip_h = r.randf() < 0.5
			s.position = Vector2(x * TILE + TILE / 2 - int(d.w) / 2 + r.randi_range(-2, 2), y * TILE - int(d.h) + 1)
			s.material = _sway_mat(1.2 + 0.4 * tall, false)
			if r.randf() < GRASS_FRONT:
				s.modulate = Color(0.82, 0.86, 0.82)
				decor_front.add_child(s)
			else:
				decor_back.add_child(s)
			grass[c] = s


## Any hit on a tuft's cell cuts it (hidden till it regrows).
func _cut_grass(cell: Vector2i) -> bool:
	var g = grass.get(cell)
	if g == null or grass_cut.has(cell) or not is_instance_valid(g):
		return false
	dust.puff(g.position + g.texture.get_size() * Vector2(0.5, 0.7), Vector2(0, -6), Color(0.4, 0.55, 0.3), 4)
	g.visible = false
	grass_cut[cell] = randf_range(REGROW_KELP[0], REGROW_KELP[1])
	return true


## A tuft whose floor is gone or whose cell was built in is removed for good.
func _grass_check(c: Vector2i) -> void:
	var g = grass.get(c)
	if g != null and (solid.has(c) or not solid.has(c + Vector2i.DOWN)):
		if is_instance_valid(g):
			g.queue_free()
		grass.erase(c)
		grass_cut.erase(c)


func _tick_grass(delta: float) -> void:
	_grass_t -= delta
	if _grass_t > 0.0 or grass_cut.is_empty():
		return
	_grass_t = 1.0
	var pc := Vector2i((player.global_position / TILE).floor())
	for c in grass_cut.keys():
		grass_cut[c] = float(grass_cut[c]) - 1.0
		if grass_cut[c] > 0.0 or (absi(c.x - pc.x) < REGROW_FAR.x and absi(c.y - pc.y) < REGROW_FAR.y):
			continue
		grass_cut.erase(c)
		var g = grass.get(c)
		if is_instance_valid(g):
			g.visible = true


func _grass_save() -> Array:
	var out: Array = []
	for c in grass_cut:
		out.append_array([c.x, c.y, snappedf(float(grass_cut[c]), 1.0)])
	return out


func _grass_load(a: Array) -> void:
	for c in grass.keys():
		_grass_check(c)
	for i in range(0, a.size() - 2, 3):
		var c := Vector2i(int(a[i]), int(a[i + 1]))
		if grass.has(c) and is_instance_valid(grass[c]):
			grass[c].visible = false
			grass_cut[c] = float(a[i + 2])


## Coral snaps off when any attack hits it (not only tools): looks down up to 3 cells for the
## floor cell the coral stands on.
func _hit_coral(cell: Vector2i) -> bool:
	for k in range(1, 4):
		var f := cell + Vector2i(0, k)
		if deco.has(f):
			for n in deco[f]:
				if is_instance_valid(n) and (str(n.get_meta("drop", "")) == "coral" or str(n.get_meta("dkind", "")).begins_with("bleached")):
					_clear_deco(f)
					return true
			return false
		if solid.has(f):
			return false
	return false


func _load_decor() -> void:
	var defs: Array = []
	for path in ["res://assets/decor/decor.json", "res://assets/decor/arctic/arctic_decor.json", "res://assets/decor/wreck/wreck_decor.json",
			"res://assets/decor/ancient/ancient_decor.json", "res://assets/decor/kelp_under/kelp_under.json",
			"res://assets/decor/structures/structures.json", "res://assets/decor/sponge/sponges.json",
			"res://assets/decor/dark/dark_decor.json"]:
		var f := FileAccess.open(path, FileAccess.READ)
		if f:
			defs += JSON.parse_string(f.get_as_text())
	for d in defs:
		d["tex"] = load("res://" + d.file)
		if d.glow:
			d["glow_tex"] = load("res://" + str(d.file).replace(".png", "_glow.png"))
		if not decor_defs.has(d.kind):
			decor_defs[d.kind] = []
		decor_defs[d.kind].append(d)


func _sway_mat(amp: float, glow: bool) -> ShaderMaterial:
	var key := "%s_%s" % [amp, glow]
	if not _sway_mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/sway_glow.gdshader" if glow else "res://shaders/sway.gdshader")
		m.set_shader_parameter("amp", amp)
		_sway_mats[key] = m
	return _sway_mats[key]


func _floor(p: Vector2i) -> bool:
	return solid.has(p) and not solid.has(p + Vector2i.UP) and not solid.has(p + Vector2i(0, -2))


func _decorate() -> void:
	var cx := W / 2
	var used := {}
	for y in range(1, H):
		for x in range(1, W - 1):
			var p := Vector2i(x, y)
			if used.has(p) or not _floor(p):
				continue
			var cave := y > surface[x] + 3
			var mat: int = solid[p]
			var r := rng.randf()
			var kind := ""
			var clump := _n_cluster.get_noise_2d(x, y)      # > 0: inside a coral clump
			if cave:
				kind = "cave" if r < 0.2 else ("glow" if r < 0.3 else ("sand" if r < 0.38 else ""))
			elif absf(x - cx) < 3:
				continue
			elif mat == Mat.CORAL:
				if clump > -0.15:      # dense, bunched reef
					kind = "brain" if r < 0.05 else "coral_big" if r < 0.2 else ("coral" if r < 0.7 else ("whip" if r < 0.8 else ("glow" if r < 0.92 else "")))
				else:
					kind = "glow" if r < 0.15 else ("sand" if r < 0.4 else "")
			elif mat == Mat.SAND:
				if clump > 0.3 and absf(x - cx) > 12:      # an occasional coral bommie on the sand
					kind = "coral_big" if r < 0.15 else ("coral" if r < 0.65 else ("glow" if r < 0.8 else "sand"))
				elif _n_kelp.get_noise_1d(x) > 0.1:
					kind = "kelp" if r < 0.45 else ("sand" if r < 0.75 else "")
				else:
					kind = "kelp" if r < 0.12 else ("sand" if r < 0.5 else ("glow" if r < 0.54 else ""))
			else:
				kind = "glow" if r < 0.15 else ("sand" if r < 0.45 else ("coral" if r < 0.55 and clump > 0.2 else ""))
			if kind == "":
				if rng.randf() < (0.4 if cave else 0.3) and absf(x - cx) >= 3:
					_place_rubble(p, used)
				continue
			var list: Array = decor_defs[kind]
			var d: Dictionary = _kelp_variety(list[rng.randi() % list.size()], p)
			var span := int(ceil(d.w / float(TILE)))
			if kind == "coral_big" or kind == "brain":
				var ok := true
				for i in span:
					if not _floor(p + Vector2i(i, 0)) or used.has(p + Vector2i(i, 0)):
						ok = false
				if not ok:
					d = decor_defs["coral"][rng.randi() % decor_defs["coral"].size()]
					span = int(ceil(d.w / float(TILE)))
			var nodes := _place(d, p + Vector2i(span / 2, 0) if kind in ["coral_big", "brain"] and d.kind == kind else p, cave)
			for i in span:
				used[p + Vector2i(i, 0)] = true
				_register(p + Vector2i(i, 0), nodes)
			if not cave and mat == Mat.CORAL and clump > -0.15 and rng.randf() < 0.5:
				var bd: Dictionary = decor_defs["coral"][rng.randi() % decor_defs["coral"].size()]
				var back := _place(bd, p + Vector2i(rng.randi_range(-1, 1), 0) if _floor(p + Vector2i(1, 0)) and _floor(p + Vector2i(-1, 0)) else p, false)
				var first: Node = nodes[0]
				for n in back:                                   # a second, shadowed layer behind
					if n.get_parent() == first.get_parent():     # (just behind it: keeps the chunk order)
						n.get_parent().move_child(n, first.get_index())
						n.modulate = Color(0.62, 0.66, 0.8)
					elif n.get_parent() == decor_back or n.get_parent() == decor_front:
						n.modulate = Color(0.62, 0.66, 0.8)
				_register(p, back)


## Beginner Reef: only a few lone stands of giant kelp on the open sand.
func _place_giant_kelp() -> void:
	var cx := W / 2
	var x := 2
	while x < W - 2:
		var y := surface[x]
		var p := Vector2i(x, y)
		if absf(x - cx) > 6 and _floor(p) and solid[p] == Mat.SAND and _n_cluster.get_noise_2d(x, y) < 0.3 \
				and _n_kelp.get_noise_1d(x) > 0.15:
			var heights := [rng.randi_range(10, 22)]
			if rng.randf() < 0.4:
				heights.append(rng.randi_range(8, 18))
			_add_kelp(p, KELP_COLOURS[rng.randi() % 2], heights, rng.randf() < 0.12)
			x += rng.randi_range(6, 14)
		else:
			x += rng.randi_range(10, 26)


func _place_vents() -> void:
	var bub := [load("res://assets/fx/bubble_s.png"), load("res://assets/fx/bubble_m.png")]
	var placed := 0
	var tries := 0
	while placed < 16 and tries < 400:
		tries += 1
		var x := rng.randi_range(4, W - 5)
		var y := surface[x]
		if absf(x - W / 2) < 5 or not _floor(Vector2i(x, y)):
			continue
		for i in 2:
			var v := CPUParticles2D.new()
			v.texture = bub[i]
			v.amount = 4 if i == 0 else 2
			v.lifetime = 6.0
			v.preprocess = 6.0
			v.randomness = 0.8
			v.position = Vector2(x * TILE + 4, y * TILE)
			v.direction = Vector2.UP
			v.spread = 12.0
			v.initial_velocity_min = 4.0
			v.initial_velocity_max = 10.0
			v.gravity = Vector2(0, -9)
			v.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
			v.emission_sphere_radius = 2.0
			v.color = Color(1, 1, 1, 0.8)
			decor_back.add_child(v)
		placed += 1


func _make_plankton() -> void:
	_plankton = CPUParticles2D.new()
	_plankton.amount = 140
	_plankton.lifetime = 7.0
	_plankton.preprocess = 7.0
	_plankton.local_coords = false
	_plankton.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_plankton.emission_rect_extents = Vector2(340, 200)
	_plankton.direction = Vector2(0, -1)
	_plankton.spread = 180.0
	_plankton.initial_velocity_min = 1.0
	_plankton.initial_velocity_max = 4.0
	_plankton.gravity = Vector2(0, -0.8)
	var cols := Gradient.new()
	cols.set_color(0, Color(0.35, 0.95, 1.0))
	cols.set_color(1, Color(0.9, 0.45, 1.0))
	cols.add_point(0.5, Color(0.55, 1.0, 0.6))
	_plankton.color_initial_ramp = cols
	if biome == "wrecks":                            # few, pale ghostly motes instead of bright plankton
		var gc := Gradient.new()
		gc.set_color(0, Color(0.55, 0.75, 0.72))
		gc.set_color(1, Color(0.6, 0.9, 0.8))
		_plankton.color_initial_ramp = gc
		_plankton.amount = 26
		_plankton.gravity = Vector2(0, -0.4)
	if biome == "arctic":                            # no glowing plankton: pale snow-like flecks drifting down
		_plankton.color_initial_ramp = null
		_plankton.color = BIOMES.arctic.snow
		_plankton.amount = 70
		_plankton.direction = Vector2(0.2, 1)
		_plankton.spread = 40.0
		_plankton.gravity = Vector2(0, 1.4)
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.3, Color(1, 1, 1, 0.9))
	fade.add_point(0.6, Color(1, 1, 1, 0.25))
	fade.add_point(0.8, Color(1, 1, 1, 0.8))
	_plankton.color_ramp = fade
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_plankton.material = mat
	glow_layer.add_child(_plankton)


## Material at a world position, or -1 for open water. Used by the player for sediment puffs.
func solid_at(pos: Vector2) -> int:
	return int(solid.get(Vector2i(floori(pos.x / TILE), floori(pos.y / TILE)), -1))


## Wild short kelp comes in varieties: KELP_GLOW_K of it is rare glowing kelp, KELP_BROWN_K brown.
## Picked by a hash of the cell (no rng draw), so older worlds keep the rest of their layout.
const KELP_GLOW_K := 0.03
const KELP_BROWN_K := 0.3


func _kelp_variety(d: Dictionary, p: Vector2i) -> Dictionary:
	if d.kind != "kelp":
		return d
	var h := float(absi((p.x * 73856093) ^ (p.y * 19349663)) % 1000) / 1000.0
	var kind := "glow_kelp" if h < KELP_GLOW_K else ("kelp_brown" if h < KELP_GLOW_K + KELP_BROWN_K else "")
	if kind == "" or not decor_defs.has(kind):
		return d
	var list: Array = decor_defs[kind]
	return list[absi(p.x + p.y * 7) % list.size()]


func mat_color(m: int) -> Color:
	return MAT_DUST[m]


func _register(p: Vector2i, nodes: Array) -> void:
	if not deco.has(p):
		deco[p] = []
	deco[p].append_array(nodes)


func _place(d: Dictionary, p: Vector2i, cave: bool) -> Array:
	var s := Sprite2D.new()
	s.texture = d.tex
	s.centered = false
	s.position = Vector2(p.x * TILE + TILE / 2 - int(d.w) / 2, p.y * TILE - int(d.h) + 1)
	if d.sway > 0.0:
		s.material = _sway_mat(d.sway, false)
	var front: bool = d.front and rng.randf() < 0.5
	(decor_front if front else decor_back).add_child(s)
	s.set_meta("dkind", str(d.kind))
	var nodes: Array = [s]
	if d.kind in ["kelp", "kelp_tall", "kelp_glow", "kelp_brown", "glow_kelp"]:   # every kelp breaks to plain kelp
		s.set_meta("drop", "kelp_fiber")
		if d.kind == "glow_kelp":
			s.set_meta("drop2", "glow_kelp_seed")             # rare wild glowing kelp: always a seed (farm.gd drops it for grown ones)
	elif d.kind in ["sponge", "sponge_small"]:
		s.set_meta("drop", "sponge")
	elif d.kind == "julium":                                  # 1 Julium Crystal per block of height
		s.set_meta("drop", "julium_crystal")
		s.set_meta("drop_n", ceili(float(d.h) / TILE))
	elif str(d.kind).begins_with("coral") or d.kind == "brain":
		s.set_meta("drop", "coral")
		s.set_meta("drop_n", 2 if d.kind in ["coral_big", "brain"] else 1)
	if d.glow and not d.kind in ["kelp_glow", "glow_kelp"] and not str(d.kind).begins_with("ancient") and not d.kind in NO_BIOG:
		s.set_meta("drop2", "biog")
	if d.glow:
		var g := Sprite2D.new()
		g.texture = d.glow_tex
		g.centered = false
		g.position = s.position
		g.material = _sway_mat(d.sway, true)
		glow_layer.add_child(g)
		nodes.append(g)
		if (cave or d.kind == "glow_kelp" or p.y > surface[p.x] + 1 or rng.randf() < 0.15) and _lights < MAX_LIGHTS:
			_lights += 1
			var l := PointLight2D.new()
			l.texture = _light_tex
			l.texture_scale = 0.35 + d.h / 120.0
			l.energy = 0.8
			l.color = Color(1.0, 0.72, 0.9) if d.kind == "julium" else (Color(0.4, 1.0, 0.75) if d.kind == "glow_kelp" else Color(0.5, 0.9, 1.0))
			l.position = s.position + Vector2(d.w / 2.0, d.h / 2.0)
			decor_back.add_child(l)
			nodes.append(l)
	return nodes


## Tide Beacon: the spawn marker. Pedestal + pulsing pearl, a light shaft and rising motes.
func _place_beacon(bx: int) -> void:
	var y := surface[bx]
	var base := Vector2(bx * TILE + 4, y * TILE)
	spawn_point = base
	var s := Sprite2D.new()
	s.texture = load("res://assets/decor/beacon.png")
	s.position = base + Vector2(0, -9)
	decor_back.add_child(s)
	var g := Sprite2D.new()
	g.texture = load("res://assets/decor/beacon_glow.png")
	g.position = s.position
	g.material = _sway_mat(0.0, true)
	glow_layer.add_child(g)
	var beam := Sprite2D.new()
	beam.texture = load("res://assets/fx/beam.png")
	var top := -40.0                                  # to the top of the world (and a bit past)
	if not ceil_y.is_empty():
		top = float(ceil_y[bx]) * TILE              # arctic: up to the underside of the ice
	beam.scale.y = (base.y - 14.0 - top) / float(beam.texture.get_height())
	beam.position = Vector2(base.x, (base.y - 14.0 + top) / 2.0)
	var bm := CanvasItemMaterial.new()
	bm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	beam.material = bm
	glow_layer.add_child(beam)
	var tw := beam.create_tween().set_loops()   # dies with the beam on rebuild
	tw.tween_property(beam, "modulate:a", 0.45, 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(beam, "modulate:a", 1.0, 1.6).set_trans(Tween.TRANS_SINE)
	var l := PointLight2D.new()
	l.texture = _light_tex
	l.texture_scale = 1.1
	l.energy = 1.3
	l.color = Color(0.55, 1.0, 0.95)
	l.position = base + Vector2(0, -14)
	decor_back.add_child(l)
	var motes := CPUParticles2D.new()
	motes.amount = 14
	motes.lifetime = 3.0
	motes.preprocess = 3.0
	motes.position = base + Vector2(0, -14)
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = 4.0
	motes.direction = Vector2.UP
	motes.spread = 20.0
	motes.initial_velocity_min = 6.0
	motes.initial_velocity_max = 14.0
	motes.gravity = Vector2(0, -2)
	var fade := Gradient.new()
	fade.set_color(0, Color(0.6, 1.0, 0.95, 1.0))
	fade.set_color(1, Color(0.9, 0.6, 1.0, 0.0))
	motes.color_ramp = fade
	motes.material = bm
	glow_layer.add_child(motes)


# =================================================================== fish
func _spawn_fish() -> void:
	_spawn_plankton()
	if biome == "wrecks":
		return                                        # every fish here is a creature (snapper schools etc.)
	if biome == "arctic":
		var ao: Array = _cells.get("under_open", [])
		for i in 9:                                   # sea angel clusters drifting through the caves
			if ao.is_empty():
				break
			var c: Vector2i = ao[rng.randi() % ao.size()]
			_swarm("sea_angel", c.x, c.y, 400 + i)
		for i in 9:                                   # char schools under and around the ice
			var x := _ox + rng.randi_range(20, CW - 20)
			if surface[x] - ceil_y[x] > 12:
				_school("arctic_char", x, ceil_y[x] + rng.randi_range(3, 10), 80 + i)
		for i in 8:                                   # cod: loners and small groups low down
			var x := _ox + rng.randi_range(12, CW - 12)
			_school("cod", x, surface[x] - rng.randi_range(4, 9), 90 + i)
		return
	if biome == "rocky":
		var spots: Array = _cells.get("rocktop", []) + _cells.get("boulder", [])
		for i in 12:                                  # clownfish groups around rocks and pillar bases
			if spots.is_empty():
				break
			var c: Vector2i = spots[rng.randi() % spots.size()]
			_school("clownfish", c.x, c.y - rng.randi_range(1, 4), 70 + i)
		return
	if biome == "kelp":
		var veg: Array = _cells.get("veg", [])
		for i in 22:                                  # greenling hiding among the cave plants
			if veg.is_empty():
				break
			var c: Vector2i = veg[rng.randi() % veg.size()]
			_school("greenling", c.x, c.y - 2, 420 + i)
		for i in 9:                                   # wrasse: busy groups mid/upper forest
			var x := _ox + rng.randi_range(20, CW - 20)
			_school("wrasse", x, surface[x] - rng.randi_range(10, 24), i)
		for i in 7:                                   # kelp perch: bigger mid-water schools
			var x := _ox + 20 + i * (CW - 40) / 7 + rng.randi_range(0, 20)
			_school("kelp_perch", x, surface[x] - rng.randi_range(12, 22), 30 + i)
		for i in 2:                                   # damselfish: rare loners / pairs
			var x := _ox + rng.randi_range(12, CW - 12)
			_school("damselfish", x, surface[x] - rng.randi_range(3, 8), 50 + i)
		return
	var open: Array = _cells.get("under_open", [])
	var cave_fish := ["cardinalfish", "chromis", "fairy_basslet"]
	for i in 15:                                      # small schools in the caverns below the reef
		if open.is_empty():
			break
		var c: Vector2i = open[rng.randi() % open.size()]
		_school(cave_fish[i % cave_fish.size()], c.x, c.y, 200 + i)
	var species := ["fish_yellow", "fish_orange", "fish_blue", "fish_pink"]
	for i in 11:                                      # reef schools, mostly in the upper water (by day)
		var x := _ox + CW / 2 - 140 + i * 26 + rng.randi_range(-8, 8)
		var up := rng.randf() < 0.75
		_school(species[i % species.size()], x, surface[x] - (rng.randi_range(18, 30) if up else rng.randi_range(9, 14)), i)
	var night_fish := ["flashlight_fish", "glassy_sweeper", "soldierfish"]
	for i in 9:                                       # night schools: out from the reef after dark
		if not Game.creatures.has(night_fish[i % 3]):
			break
		var x := _ox + CW / 2 - 130 + i * 32 + rng.randi_range(-8, 8)
		_school(night_fish[i % 3], x, surface[x] - rng.randi_range(6, 20), 600 + i)


## Surface fish batch (art/creatures/surface_fish.py): extra schools per surface biome (not The
## Wrecks). Own rng, so older worlds keep every other draw.
var _frng := RandomNumberGenerator.new()


func _more_schools() -> void:
	_frng.seed = hash([_seed0, biome, _chunk, "schools2"])
	var keep := rng
	rng = _frng
	for i in 4:                                       # striped croakers: every biome
		var x := _ox + 20 + i * (CW - 40) / 4 + rng.randi_range(0, 30)
		if biome == "arctic":
			if surface[x] - ceil_y[x] > 14:
				_school("striped_croaker", x, ceil_y[x] + (surface[x] - ceil_y[x]) / 2, 800 + i)
		else:
			_school("striped_croaker", x, surface[x] - rng.randi_range(6, 16), 800 + i)
	var uo: Array = _cells.get("under_open", [])
	match biome:
		"reef":
			for i in 6:                               # blue-green damselfish over the reef...
				var x := _ox + rng.randi_range(20, CW - 20)
				_school("blue_green_damselfish", x, surface[x] - rng.randi_range(3, 9), 810 + i)
			for i in 6:                               # ...and in its caves
				if uo.is_empty():
					break
				var c: Vector2i = uo[rng.randi() % uo.size()]
				_school("blue_green_damselfish", c.x, c.y, 820 + i)
			var cave_fish := ["cardinalfish", "chromis", "fairy_basslet"]
			for i in 10:                              # more small schools in the caverns (Living Ocean density)
				if uo.is_empty():
					break
				var c: Vector2i = uo[rng.randi() % uo.size()]
				_school(cave_fish[i % cave_fish.size()], c.x, c.y, 890 + i)
			for i in 2:                               # golden herodant: rare
				if rng.randf() < 0.3:
					var x := _ox + rng.randi_range(30, CW - 30)
					_school("golden_herodant", x, surface[x] - rng.randi_range(10, 22), 830 + i)
			var reef := ["anthias", "butterflyfish", "moorish_idol"]
			for i in 12:                              # just above the coral
				var x := _ox + CW / 2 - 150 + i * 25 + rng.randi_range(-8, 8)
				var sp: String = reef[i % reef.size()]
				_school(sp, x, surface[x] - rng.randi_range(4, 12), 700 + i)
		"kelp":
			for i in 5:                               # sardines: big schools in the open upper water
				var x := _ox + 20 + i * (CW - 40) / 5 + rng.randi_range(0, 24)
				_school("sardine", x, surface[x] - rng.randi_range(18, 30), 720 + i)
			for i in 8:                               # senoritas: small groups among the fronds
				var x := _ox + rng.randi_range(20, CW - 20)
				_school("senorita", x, surface[x] - rng.randi_range(5, 16), 730 + i)
			var kr := RandomNumberGenerator.new()      # Kelp Living Ocean schools: own rng (world rng unchanged)
			kr.seed = _seed0 + 9131 + _ox
			for i in 10:                              # pink maomao + butterfly perch round the kelp
				var x := _ox + kr.randi_range(20, CW - 20)
				_school("pink_maomao" if i % 2 == 0 else "butterfly_perch", x, surface[x] - kr.randi_range(4, 14), 900 + i)
			var open: Array = _cells.get("under_open", [])
			var cave := ["pink_maomao", "butterfly_perch", "kelp_perch", "wrasse", "senorita", "greenling"]
			for i in 14:                              # cave schools in the bigger caverns
				if open.is_empty():
					break
				var c: Vector2i = open[kr.randi() % open.size()]
				_school(cave[i % cave.size()], c.x, c.y, 920 + i)
		"rocky":
			var spots: Array = _cells.get("rocktop", []) + _cells.get("boulder", [])
			for i in 14:                              # tetras and sergeant majors round the rocks
				if spots.is_empty():
					break
				var c: Vector2i = spots[rng.randi() % spots.size()]
				_school("cardinal_tetra" if i % 2 == 0 else "sergeant_major", c.x, c.y - rng.randi_range(2, 6), 740 + i)
			for i in 5:                               # yellowtail jacks streaming through the open water
				var x := _ox + 20 + i * (CW - 40) / 5 + rng.randi_range(0, 24)
				_school("yellowtail_jack", x, surface[x] - rng.randi_range(14, 26), 760 + i)
			for i in 2:                               # Clark's anemonefish: rare, round the rocks
				if rng.randf() < 0.3 and not spots.is_empty():
					var c: Vector2i = spots[rng.randi() % spots.size()]
					_school("clarks_anemonefish", c.x, c.y - rng.randi_range(1, 4), 880 + i)
			var cave_fish := ["cardinalfish", "sergeant_major", "cardinal_tetra"]
			for i in 8:                               # small schools in the tunnel maze (Living Ocean)
				if uo.is_empty():
					break
				var c: Vector2i = uo[rng.randi() % uo.size()]
				_school(cave_fish[i % cave_fish.size()], c.x, c.y, 900 + i)
			var rco: Array = _cells.get("rock_cave_open", [])
			for i in 3:                               # and in the surface cave complexes
				if rco.is_empty():
					break
				var c: Vector2i = rco[rng.randi() % rco.size()]
				_school(cave_fish[i % cave_fish.size()], c.x, c.y, 910 + i)
		"arctic":
			for i in 5:                               # anchovies in the open water...
				var x := _ox + rng.randi_range(20, CW - 20)
				if surface[x] - ceil_y[x] > 14:
					_school("anchovy", x, ceil_y[x] + rng.randi_range(4, 10), 840 + i)
			for i in 6:                               # ...and down in the caves
				if uo.is_empty():
					break
				var c: Vector2i = uo[rng.randi() % uo.size()]
				_school("anchovy", c.x, c.y, 850 + i)
			for i in 7:                               # capelin under the ice
				var x := _ox + rng.randi_range(20, CW - 20)
				if surface[x] - ceil_y[x] > 12:
					_school("capelin", x, ceil_y[x] + rng.randi_range(3, 8), 770 + i)
			for i in 6:                               # herring in the open water
				var x := _ox + rng.randi_range(20, CW - 20)
				if surface[x] - ceil_y[x] > 16:
					_school("herring", x, ceil_y[x] + (surface[x] - ceil_y[x]) / 2 + rng.randi_range(-3, 3), 780 + i)
		"wrecks":
			for i in 5:                               # hatchetfish: big silver schools over the wrecks...
				var x := _ox + 20 + i * (CW - 40) / 5 + rng.randi_range(0, 24)
				_school("hatchetfish", x, surface[x] - rng.randi_range(12, 24), 860 + i)
			for i in 5:                               # ...and in the halls below
				if uo.is_empty():
					break
				var c: Vector2i = uo[rng.randi() % uo.size()]
				_school("hatchetfish", c.x, c.y, 870 + i)
	rng = keep


func _school(species: String, x: int, top_row: int, seed_: int) -> void:
	var d: Dictionary = Game.creatures[species]
	var sp: Dictionary = d.get("school", {"count": [4, 7], "span": [140, 72]})
	var span := Vector2(sp.span[0], sp.span[1])
	var school := Node2D.new()
	school.set_script(load("res://scripts/fish_school.gd"))
	fish_root.add_child(school)
	var rect := Rect2(Vector2(x * TILE, maxi(2, top_row) * TILE) - span * Vector2(0.5, 0.3), span)
	school.setup(d, rng.randi_range(int(sp.count[0]), int(sp.count[1])), rect, player, seed_, self)


## A plankton / krill swarm (plankton.gd) centred on tile (x, row).
func _swarm(species: String, x: int, row: int, seed_: int) -> void:
	if not Game.creatures.has(species):
		return
	var d: Dictionary = Game.creatures[species]
	var sp: Dictionary = d.get("school", {"count": [40, 60], "span": [160, 60]})
	var span := Vector2(sp.span[0], sp.span[1])
	var sw := Node2D.new()
	sw.set_script(load("res://scripts/plankton.gd"))
	fish_root.add_child(sw)
	var rect := Rect2(Vector2(x * TILE, maxi(2, row) * TILE) - span * 0.5, span)
	sw.setup(d, rng.randi_range(int(sp.count[0]), int(sp.count[1])), rect, player, seed_, self)


## Surface plankton for each biome (and krill in the Arctic): big drifting swarms.
func _spawn_plankton() -> void:
	var kind: String = {"reef": "plankton_reef", "rocky": "plankton_reef", "kelp": "plankton_kelp",
		"arctic": "plankton_arctic", "wrecks": "plankton_wrecks"}.get(biome, "plankton_reef")
	for i in 7:
		var x := _ox + 20 + i * (CW - 40) / 7 + rng.randi_range(0, 18)
		var row := rng.randi_range(5, 14)
		if biome == "arctic":
			row = ceil_y[x] + rng.randi_range(4, 9) if ceil_y.size() > x else row
		if row < surface[x] - 6:
			_swarm(kind, x, row, 300 + i)
	if biome == "arctic":
		for i in 5:                                   # krill in the open water
			var x := _ox + rng.randi_range(20, CW - 20)
			var top: int = ceil_y[x] if ceil_y.size() > x else 8
			if surface[x] - top > 24:
				_swarm("krill", x, rng.randi_range(top + 10, surface[x] - 10), 320 + i)


func h_is_floor(h: String) -> bool:
	return h in ["seabed", "rock"] and biome != "rocky"


## Where dolphin pods roam (px): the open waters of the Reef and the Kelp Forest. Tall
## wrecks and the arctic ice are no place for them.
func dolphin_range() -> Vector2:
	if not full:
		return Vector2(2 * TILE, (W - 2) * TILE)
	var a := mini(LAYOUT.find("reef"), LAYOUT.find("kelp"))
	var b := maxi(LAYOUT.find("reef"), LAYOUT.find("kelp"))
	# kept DOLPHIN_EDGE tiles back from a neighbouring biome (the Wrecks' hulls near the seam trap them)
	return Vector2(a * CHUNK * TILE + DOLPHIN_EDGE * TILE, (b + 1) * CHUNK * TILE - DOLPHIN_EDGE * TILE)


const DOLPHIN_EDGE := 24


## A dolphin's swimming lane at column x: the open band of water (5 tiles tall) nearest to y,
## kept up in the mid water (not under the seabed). Returns y in px.
func dolphin_lane(x: float, y: float) -> float:
	var cx := clampi(int(x / TILE), 0, W - 1)
	var r0 := int(y / TILE)
	var top := 4
	var bot: int = surface[cx] - 4
	for d in 40:
		for r in [r0 - d, r0 + d]:
			if r < top or r > bot:
				continue
			var free := true
			for k in range(-2, 3):
				for ox in [-1, 0, 1]:
					if solid.has(Vector2i(clampi(cx + ox, 0, W - 1), r + k)):
						free = false
						break
				if not free:
					break
			if free:
				return r * TILE + 4.0
	return y


## Dolphin pod: bottlenose (2-3) or spinner (3-5) dolphins swim across the open waters (Reef +
## Kelp Forest) in one direction, then leave; often with a calf tucked in beside one of them.
func _spawn_dolphin_pod() -> void:
	var sp := "spinner_dolphin" if rng.randf() < 0.5 else "bottlenose_dolphin"
	var pr := rng.randf()                                 # pods: a lone dolphin now and then, mostly 3, sometimes 5
	var n := 1 if pr < 0.12 else (3 if pr < 0.72 else 5)
	var dir := 1.0 if rng.randf() < 0.5 else -1.0
	var dr := dolphin_range()
	var r0 := int(dr.x / TILE) - 2
	var r1 := int(dr.y / TILE) + 2
	var x0: float = float(r0 + 3) * TILE if dir > 0 else float((r1 - 3) * TILE)
	var y0 := float(S0 - rng.randi_range(18, 28)) * TILE
	var pod: Array = []
	for i in n:
		var c := Node2D.new()
		c.set_script(load("res://scripts/creature.gd"))
		creature_root.add_child(c)
		c.setup(self, Game.creatures[sp], Vector2(x0 - dir * i * 22.0, y0 + (i % 2) * 9.0 - 4.0), rng.randi())
		c.travel_dir = dir
		pod.append(c)
	var calf := sp + "_calf"
	if Game.creatures.has(calf) and rng.randf() < 0.5:
		for j in (2 if n >= 4 and rng.randf() < 0.3 else 1):
			var m: Node2D = pod[j]
			var b := Node2D.new()
			b.set_script(load("res://scripts/creature.gd"))
			creature_root.add_child(b)
			b.setup(self, Game.creatures[calf], m.position + Vector2(-dir * 8.0, 7.0), rng.randi())
			b.travel_dir = dir
			b.mother = m


## How crowded with kelp the water around `p` is (0..1).
func _kelp_density(p: Vector2) -> float:
	var n := 0
	for k in kelps:
		if is_instance_valid(k) and absf(k.global_position.x - p.x) < 40.0 and p.y > k.global_position.y - k.height_px() and p.y < k.global_position.y + 8.0:
			n += 1
	return clampf(n / 6.0, 0.0, 1.0)


func kelp_broken(k: Node2D) -> void:
	kelps.erase(k)
	if not _built or k.is_queued_for_deletion():
		return
	var p := Vector2i(floori(k.position.x / TILE), floori((k.position.y - 1.0) / TILE))
	if _regrow.has(p):
		return
	_regrow[p] = {"t": _regrow_time(true), "nodes": [], "cells": [], "giant": {"colour": k.colour,
		"heights": k.heights.duplicate(), "front": k.get_parent() == decor_front, "modulate": k.modulate}}


## Kelp Forest floor life: small kelp and seagrass on the sand, rubble on rocks and sand.
func _decorate_kelp() -> void:
	var cx := W / 2
	var used := {}
	for y in range(1, H):
		for x in range(1, W - 1):
			var p := Vector2i(x, y)
			if used.has(p) or not _floor(p) or absf(x - cx) < 3:
				continue
			var cave := y > surface[x] + 3
			var mat: int = solid[p]
			var r := rng.randf()
			var kind := ""
			if cave:
				kind = "cave" if r < 0.15 else ("glow" if r < 0.22 else "")
			elif mat == Mat.MOSSROCK:
				kind = "sand" if r < 0.25 else ""
				if kind == "" and rng.randf() < 0.45:
					_place_rubble(p, used)
					continue
			else:
				kind = "kelp" if r < 0.22 else ("sand" if r < 0.5 else "")
				if kind == "" and rng.randf() < 0.25:
					_place_rubble(p, used)
					continue
			if kind == "":
				continue
			var list: Array = decor_defs[kind]
			var d: Dictionary = _kelp_variety(list[rng.randi() % list.size()], p)
			var nodes := _place(d, p, cave)
			used[p] = true
			_register(p, nodes)


## Dense forest of giant kelp in 4 colours, with open swimming gaps where the noise dips.
func _place_kelp_forest() -> void:
	var cx := W / 2
	var x := 2
	while x < W - 2:
		var dens := _n_kelp.get_noise_1d(x)
		var y := surface[x]
		var p := Vector2i(x, y)
		if dens > -0.28 and absf(x - cx) > 5 and _floor(p) and solid[p] in [Mat.GOLDSAND, Mat.HARDSAND]:
			var tall := clampi(int(lerpf(18, 46, clampf(dens + 0.6, 0.0, 1.0)) + rng.randi_range(-6, 6)), 12, y - 6)
			var heights := []
			for f in (1 if rng.randf() < 0.3 else rng.randi_range(2, 3)):
				heights.append(maxi(8, tall - rng.randi_range(0, 12)))
			var ci := int(clampf((_n_cluster.get_noise_1d(x * 2) + 1.0) * 2.0, 0.0, 3.99))
			if rng.randf() < 0.3:
				ci = rng.randi() % 4
			_add_kelp(p, KELP_COLOURS[ci], heights, rng.randf() < 0.18)
			x += rng.randi_range(2, 4) if dens > 0.05 else rng.randi_range(3, 7)
		else:
			x += 2


func _add_kelp(p: Vector2i, colour: String, heights: Array, front: bool) -> void:
	var k := Node2D.new()
	k.set_script(load("res://scripts/giant_kelp.gd"))
	k.position = Vector2(p.x * TILE + 4, p.y * TILE + 1)
	(decor_front if front else decor_back).add_child(k)
	k.setup(self, _kelp_tex[colour], heights, rng)
	k.colour = colour
	if front:
		k.modulate = Color(0.82, 0.88, 0.85, 0.94)
	kelps.append(k)
	_register(p, [k])


## Drifting fragments around the camera: kelp bits (Kelp Forest), ice fragments (Arctic).
func _make_bits(tex_path: String) -> void:
	if _kelp_bits:
		_kelp_bits.queue_free()
		_kelp_bits = null
	if tex_path == "":
		return
	var p := CPUParticles2D.new()
	p.texture = load(tex_path)
	p.amount = 80
	p.lifetime = 10.0
	p.preprocess = 10.0
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(340, 200)
	p.direction = Vector2(1, 0.4)
	p.spread = 70.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 6.0
	p.gravity = Vector2(0, 1.2)
	p.angular_velocity_min = -40.0
	p.angular_velocity_max = 40.0
	p.color = Color(0.9, 1.0, 0.8, 0.8)
	if tex_path.ends_with("splinter_bit.png"):       # splinters and grit drifting off the wrecks
		p.amount = 22
		p.direction = Vector2(1, 0.15)
		p.spread = 50.0
		p.initial_velocity_min = 1.5
		p.initial_velocity_max = 5.0
		p.gravity = Vector2(0, 0.7)
		p.color = Color(0.8, 0.78, 0.72, 0.7)
	if tex_path.ends_with("ice_bit.png"):            # sparse glinting ice fragments sinking slowly
		p.amount = 18
		p.direction = Vector2(0.3, 1)
		p.gravity = Vector2(0, 1.8)
		p.color = Color(0.85, 0.95, 1.0, 0.7)
	add_child(p)
	_kelp_bits = p


## Break a sprite into small falling chunks cut from its own pixels (for rubble, coral,
## plants...) so things never just pop out of existence.
var _chunk_cache := {}


func shatter_sprite(s: Sprite2D, max_pieces := 14) -> void:
	var tex := s.texture
	if tex == null:
		return
	var rects: Array
	if _chunk_cache.has(tex):
		rects = _chunk_cache[tex]
	else:
		rects = []
		var img := (tex as HDTexture).image_1x() if tex is HDTexture else tex.get_image()
		if img == null:
			return
		if img.is_compressed():
			img.decompress()
		var cs := 3 if maxi(img.get_width(), img.get_height()) <= 16 else 4
		for y in range(0, img.get_height(), cs):
			for x in range(0, img.get_width(), cs):
				var r := Rect2i(x, y, mini(cs, img.get_width() - x), mini(cs, img.get_height() - y))
				var opaque := 0
				for yy in range(r.position.y, r.end.y):
					for xx in range(r.position.x, r.end.x):
						if img.get_pixel(xx, yy).a > 0.5:
							opaque += 1
				if opaque >= 3:
					rects.append(r)
		_chunk_cache[tex] = rects
	if rects.is_empty():
		return
	var tl := s.global_position + s.offset
	if s.centered:
		tl -= tex.get_size() / 2.0
	var centre := tl + tex.get_size() / 2.0
	var pick := rects.duplicate()
	pick.shuffle()
	for r: Rect2i in pick.slice(0, max_pieces):
		var fx := r.position.x if not s.flip_h else tex.get_width() - r.end.x
		var pos := tl + Vector2(fx, r.position.y) + Vector2(r.size) / 2.0
		var f := Sprite2D.new()
		f.set_script(Remains)
		f.texture = tex
		f.region_enabled = true
		f.region_rect = Rect2(r)
		f.flip_h = s.flip_h
		f.position = pos
		f.modulate = s.modulate
		f.z_index = 2
		creature_root.add_child(f)
		var out := (pos - centre).normalized() * randf_range(8, 22) + Vector2(randf_range(-6, 6), randf_range(-14, -4))
		f.setup(self, out, randf_range(-6, 6), randf_range(1.4, 2.8), 16.0)


# =================================================================== atmosphere
func _make_light_tex() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t


func _make_player_light() -> void:
	_player_light = PointLight2D.new()
	_player_light.texture = _light_tex
	_player_light.texture_scale = 0.85
	_player_light.color = Color(0.75, 0.95, 1.0)
	player.add_child(_player_light)


func _make_marine_snow() -> void:
	var p := CPUParticles2D.new()
	p.amount = 220
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(340, 200)
	p.direction = Vector2(1, 0.3)
	p.spread = 60.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 4.0
	p.gravity = Vector2(0, 1.5)
	p.color = Color(0.85, 0.95, 1.0, 0.45)
	player.get_node("Camera2D").add_child(p)


## ------------------------------------------------------------------ environment (ambience.gd, caustics.gd)
## Time-of-day light: warm dawn (around 6:30 AM) and dusk (around 6:45 PM), bright white noon, faint blue
## moonlight at night (MOON_RAYS of the day strength). sun_col / caustic_k feed caustics.gd; fog_col is
## the live water colour the background layers fade toward (bg_layer.gdshader).
const MOON_RAYS := 0.28
const MOON_COL := Color(0.55, 0.7, 1.1)
const DAWN_COL := Color(1.3, 0.82, 0.52)
const DUSK_COL := Color(1.35, 0.7, 0.6)
## Dawn / dusk colour keys [minute, colour, strength]: purple-pink -> peach-gold -> pale (5-10 AM),
## gold -> deep orange -> red-pink -> purple -> night (3:30-9 PM). `_warm(m)` blends between them.
const WARM_KEYS := [
	[300.0, Color(0.55, 0.32, 0.78), 0.0], [360.0, Color(0.86, 0.4, 0.72), 0.8], [420.0, Color(1.0, 0.48, 0.24), 1.0],
	[510.0, Color(1.0, 0.66, 0.22), 0.85], [600.0, Color(1.0, 0.86, 0.55), 0.0],
	[930.0, Color(1.0, 0.8, 0.36), 0.0], [990.0, Color(1.0, 0.64, 0.16), 0.8], [1050.0, Color(1.0, 0.38, 0.06), 1.0],
	[1110.0, Color(0.96, 0.2, 0.26), 1.0], [1170.0, Color(0.58, 0.24, 0.62), 0.8], [1260.0, Color(0.3, 0.2, 0.5), 0.0]]
const WARM_SKY := [0.85, 0.4]              # glow over the ocean backdrop at the top / bottom of the screen
## per biome: [hue it leans to, how far] (Arctic colder pinks, Wrecks a hazy rust)
const WARM_BIOME := {"arctic": [Color(1.0, 0.55, 0.8), 0.45], "wrecks": [Color(0.85, 0.5, 0.34), 0.5]}
var _sky_glow: ColorRect
const NOON_COL := Color(1.15, 1.12, 1.04)
const OCCL_N := 160
const DEPTH_TINT := 0.2                     # how far the seabed (and below) leans toward the water's hue                         # occlusion strip samples across the view
## [fog_k, wobble px] for the far / mid / near layers (bg_layer.gdshader)
const LAYER_LOOK := [[0.16, 1.0], [0.08, 1.5], [0.03, 2.0], [0.03, 2.0]]
## background life per biome (bg_life.gd): big shapes in the far distance, schools / jellies in the middle
## far: big (silhouettes) + far_schools; mid: schools, swim (single fish, swim_n at once), jellies;
## near: near (closer silhouettes, near_n) + near_schools. Silhouettes from art/backgrounds/bg_life.py.
const LIFE := {
	"reef": {"big": ["whale_shark", "manta", "turtle", "eagle_ray", "dolphin"], "far_schools": 5, "schools": 9,
			"swim": ["fish", "tang", "tuna", "barracuda", "squid", "fish", "tang"], "swim_n": 7, "jellies": 2,
			"near": ["tuna", "barracuda", "eagle_ray", "grouper", "turtle", "tang"], "near_n": 3, "near_schools": 2},
	"kelp": {"big": ["shark", "turtle", "seal", "dolphin"], "far_schools": 4, "schools": 8,
			"swim": ["fish", "barracuda", "tuna", "squid", "fish"], "swim_n": 6, "jellies": 1,
			"near": ["seal", "grouper", "barracuda", "fish"], "near_n": 2, "near_schools": 2},
	"rocky": {"big": ["shark", "whale", "manta", "eagle_ray"], "far_schools": 4, "schools": 8,
			"swim": ["fish", "tang", "grouper", "barracuda", "squid", "fish"], "swim_n": 7, "jellies": 1,
			"near": ["grouper", "tuna", "eagle_ray", "shark", "fish"], "near_n": 3, "near_schools": 2},
	"arctic": {"big": ["shark", "whale", "seal"], "far_schools": 2, "schools": 4,
			"swim": ["fish", "squid", "seal", "fish"], "swim_n": 4, "jellies": 5,
			"near": ["seal", "tuna"], "near_n": 1, "near_schools": 1},
	"wrecks": {"big": ["shark", "whale_shark", "shark"], "far_schools": 2, "schools": 4,
			"swim": ["barracuda", "fish", "squid", "grouper"], "swim_n": 4, "jellies": 3,
			"near": ["barracuda", "grouper", "shark"], "near_n": 2, "near_schools": 1},
}
const FG := {"reef": "fg_reef", "kelp": "fg_kelp", "rocky": "fg_rock", "wrecks": "fg_rock", "arctic": "fg_ice"}
const FG_FX := 1.3                          # foreground scroll factor (faster than the world)
var amb: Node2D                             # ambience.gd
var blood: Node2D                           # blood.gd (world.bleed / bleed_from)
var detector: Node2D                        # metal_detector.gd (Metal Detector accessory)
var sparkle: Node2D                         # sparkle.gd: glints on ores, julium, crystals, chests
## creatures that leave a faint glow instead of blood: ghosts / the undead (Game.UNDEAD, names with
## "ghost") in GHOST_GLOW, glowing jellies / urchins in their own light colour
const GHOST_GLOW := Color(0.55, 1.0, 0.9)
var caustics: Node2D                        # caustics.gd
var sun_col := Color(1, 1, 1)
var caustic_k := 0.0
var fog_col := Color(0.05, 0.2, 0.35)
var _occl_img: Image
var _occl_tex: ImageTexture
var _front_rays: ColorRect
var _fg: Array = []                         # [node, width, biome]
var _haze: Node2D
var cave_bg: Node2D                         # cave_bg.gd: deep cave backdrops over the natural walls
var _depth_rect: ColorRect                  # depth colour gradient (shaders/depth_tint.gdshader)


func _make_ambience() -> void:
	detector = Node2D.new()                      # metal_detector.gd: Metal Detector highlights
	detector.set_script(preload("res://scripts/metal_detector.gd"))
	detector.setup(self)
	add_child(detector)
	sparkle = Node2D.new()                       # sparkle.gd: subtle glints on treasure
	sparkle.set_script(preload("res://scripts/sparkle.gd"))
	sparkle.setup(self)
	sparkle.z_index = 20
	add_child(sparkle)
	blood = Node2D.new()                         # blood.gd: blood clouds / ghost glow from kills
	blood.set_script(preload("res://scripts/blood.gd"))
	add_child(blood)
	blood.setup(self)
	_sky_glow = ColorRect.new()                  # dawn / dusk glow over the ocean backdrop
	_sky_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky_glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sg := ShaderMaterial.new()
	sg.shader = preload("res://shaders/sky_glow.gdshader")
	_sky_glow.material = sg
	ocean.get_parent().add_child(_sky_glow)
	ocean.get_parent().move_child(_sky_glow, ocean.get_index() + 1)
	amb = preload("res://scripts/ambience.gd").new()
	add_child(amb)
	amb.setup(self)
	caustics = preload("res://scripts/caustics.gd").new()
	add_child(caustics)
	caustics.setup(self, amb)
	_occl_img = Image.create(OCCL_N, 1, false, Image.FORMAT_L8)
	_occl_img.fill(Color(1, 1, 1))
	_occl_tex = ImageTexture.create_from_image(_occl_img)
	var rm := rays.material as ShaderMaterial
	rm.set_shader_parameter("occl", _occl_tex)
	rm.set_shader_parameter("use_occl", 1.0)
	rm.set_shader_parameter("motes", 0.8)
	rm.set_shader_parameter("strength", 0.85)
	rm.set_shader_parameter("ripples", 0.2)
	rm.set_shader_parameter("shimmer", 1.0)
	_front_rays = ColorRect.new()                # the same shafts in front of the play field, weaker
	_front_rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fm := rm.duplicate() as ShaderMaterial
	fm.set_shader_parameter("front", 1.0)
	fm.set_shader_parameter("strength", 0.34)
	fm.set_shader_parameter("motes", 1.0)
	fm.set_shader_parameter("shimmer", 0.0)
	fm.set_shader_parameter("ripples", 0.12)
	_front_rays.material = fm
	_front_rays.z_index = 100
	add_child(_front_rays)
	_depth_rect = ColorRect.new()                # depth colour gradient: the scene takes the water's hue with depth
	_depth_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dm := ShaderMaterial.new()
	dm.shader = preload("res://shaders/depth_tint.gdshader")
	_depth_rect.material = dm
	_depth_rect.z_index = 145
	add_child(_depth_rect)


## 0 while any open sea above the seabed is in view, rising to 1 once the top of the view is
## NIGHT_UNDER blocks under the seabed across the whole view (then night / golden hour are lifted).
func _sea_hidden() -> float:
	var view := view_rect()
	var deep := INF
	for i in 7:
		var x := clampi(int((view.position.x + view.size.x * i / 6.0) / TILE), 0, W - 1)
		deep = minf(deep, view.position.y / TILE - surface[x])   # blocks the view's top edge sits under the seabed
	return clampf(deep / NIGHT_UNDER, 0.0, 1.0)


## Dawn / dusk colour at minute m (alpha = strength 0..1), from WARM_KEYS.
static func _warm(m: float) -> Color:
	for i in WARM_KEYS.size() - 1:
		var a: Array = WARM_KEYS[i]
		var b: Array = WARM_KEYS[i + 1]
		if m >= a[0] and m < b[0]:
			var t := smoothstep(0.0, 1.0, (m - a[0]) / (b[0] - a[0]))
			var c: Color = (a[1] as Color).lerp(b[1], t)
			c.a = lerpf(a[2], b[2], t)
			return c
	return Color(1, 1, 1, 0)


static func _bump(m: float, c: float, w: float) -> float:
	return smoothstep(0.0, 1.0, clampf(1.0 - absf(m - c) / w, 0.0, 1.0))


func _tick_env(ray: Color, rays_k: float, nk: float, depth: float, up: float, oc: Array) -> void:
	if amb == null:
		return
	var m := fmod(Game.world_minutes, 1440.0)
	var wc := _warm(m)                                   # dawn 5-10 AM, dusk 3:30-9 PM (WARM_KEYS)
	for bn in WARM_BIOME:                                # Arctic pinker, Wrecks rustier
		var wb: float = _weights.get(bn, 0.0) if full else (1.0 if biome == bn else 0.0)
		if wb > 0.0:
			var wa := wc.a
			wc = wc.lerp(WARM_BIOME[bn][0], WARM_BIOME[bn][1] * wb)
			wc.a = wa
	var wk := wc.a * (1.0 - _under) * (1.0 - _dark_k)    # (not underground)
	var warm := Color(wc.r, wc.g, wc.b) * (1.0 / maxf(0.01, maxf(wc.r, maxf(wc.g, wc.b))))
	var tod := Color(1, 1, 1).lerp(Color(warm.r * 1.4, warm.g * 1.25, warm.b * 1.1), wk * 0.9).lerp(NOON_COL, _bump(m, 750.0, 150.0))
	var grade := Color(1, 1, 1).lerp(Color(0.75 + warm.r * 0.55, 0.7 + warm.g * 0.4, 0.65 + warm.b * 0.35), wk)
	ocean.modulate = ocean.modulate * Color(1, 1, 1).lerp(grade, 0.6)
	lightmap.ambient = lightmap.ambient * Color(1, 1, 1).lerp(grade, 0.7)    # blocks, creatures and hills catch it
	var sgm := _sky_glow.material as ShaderMaterial
	var glow_k := wk * (1.0 - depth * 0.85) * (1.0 - Game.night_k() * 0.6)
	_sky_glow.visible = glow_k > 0.003
	sgm.set_shader_parameter("col", Color(wc.r, wc.g, wc.b) * (0.75 + 0.25 * minf(1.0, ocean.modulate.v)))
	sgm.set_shader_parameter("k_top", WARM_SKY[0] * glow_k)
	sgm.set_shader_parameter("k_bot", WARM_SKY[1] * glow_k)
	var rc := Color(ray.r * tod.r, ray.g * tod.g, ray.b * tod.b).lerp(MOON_COL * 0.7, nk)
	var rm := rays.material as ShaderMaterial
	rm.set_shader_parameter("tint", Vector3(rc.r, rc.g, rc.b))
	sun_col = rc
	caustic_k = clampf(1.0 - depth * 1.3, 0.0, 1.0) * rays_k * (1.0 - nk * (1.0 - MOON_RAYS * 0.8)) * (1.0 - _dark_k)
	var view := view_rect()
	for i in OCCL_N:                              # light occlusion strip: first solid row per column
		var wx := view.position.x + (i + 0.5) * view.size.x / OCCL_N
		var row: int = amb.top_row(int(floor(wx / TILE)))
		var v := clampf((row * TILE - view.position.y) / view.size.y, 0.0, 1.0)
		_occl_img.set_pixel(i, 0, Color(v, v, v))
	_occl_tex.update(_occl_img)
	var on := rays.visible
	_front_rays.visible = on
	if on:
		_front_rays.position = view.position
		_front_rays.size = view.size
		var fm := _front_rays.material as ShaderMaterial
		for k in ["tint", "fade", "cam_x"]:
			fm.set_shader_parameter(k, rm.get_shader_parameter(k))
		for sm in [rm, fm]:
			sm.set_shader_parameter("cam", view.position)
			sm.set_shader_parameter("view_px", view.size)
		rm.set_shader_parameter("top_v", -view.position.y / view.size.y)
		rm.set_shader_parameter("shimmer", clampf(1.0 - (view.position.y - sea_extra() * TILE) / 420.0, 0.0, 1.0))
	fog_col = (oc[0] as Color).lerp(oc[1], 0.45) * ocean.modulate
	fog_col = fog_col.lerp(Color(wc.r, wc.g, wc.b) * fog_col.v * 1.8, wk * 0.6)    # background haze takes the glow
	fog_col.a = 1.0
	_depth_rect.visible = rays.visible
	if _depth_rect.visible:
		_depth_rect.position = view.position
		_depth_rect.size = view.size
		var w0 := oc[0] as Color                     # the water's hue at full brightness
		var hue := w0 / maxf(0.001, maxf(w0.r, maxf(w0.g, w0.b)))
		var dmat := _depth_rect.material as ShaderMaterial
		dmat.set_shader_parameter("cam", view.position)
		dmat.set_shader_parameter("view_px", view.size)
		dmat.set_shader_parameter("sea_px", float(S0 * TILE))
		dmat.set_shader_parameter("deep", Color(1, 1, 1).lerp(Color(hue, 1.0), DEPTH_TINT))


## Background: per biome far -> near (the generic haze first, then far layers, far life (big
## shapes), mid layers, mid life (schools, jellies), near layers); every layer uses bg_layer.gdshader
## (wobble + fog toward the water colour). The soft foreground (FG) is a world node at z 140.
func _setup_parallax() -> void:
	for c in parallax_root.get_children():
		c.queue_free()
	for f in _fg:
		f[0].queue_free()
	_fg.clear()
	_layers.clear()
	if cave_bg:
		cave_bg.queue_free()
	cave_bg = preload("res://scripts/cave_bg.gd").new()
	add_child(cave_bg)
	move_child(cave_bg, walls.get_index() + 1)       # right over the walls, under the blocks
	cave_bg.setup(self, LAYOUT if full else [biome])
	var cam0 := spawn_point + Vector2(0, -7 * TILE)  # anchored at the spawn height, wherever you start
	_bg_anchor = cam0.y
	var bl: Array = LAYOUT if full else [biome]
	var specs: Array = [["", "haze"]]                # [biome, spec | "haze" | "life_far" | "life_mid", depth]
	for depth_i in 4:
		for b in bl:
			if depth_i < BIOMES[b].bg.size():
				specs.append([b, BIOMES[b].bg[depth_i], depth_i])
		if depth_i == 0:
			_far_n = specs.size()
			for b in bl:
				if LIFE.has(b):
					specs.append([b, "life_far"])
		if depth_i == 1:
			for b in bl:
				if LIFE.has(b):
					specs.append([b, "life_mid"])
		if depth_i == 2:
			for b in bl:
				if LIFE.has(b):
					specs.append([b, "life_near"])
	var shader := preload("res://shaders/bg_layer.gdshader")
	for bs in specs:
		if bs[1] is String:
			_add_special(bs[0], bs[1], cam0, shader)
			continue
		var spec: Array = bs[1]
		var look: Array = LAYER_LOOK[mini(int(bs[2]), LAYER_LOOK.size() - 1)]
		var layer := Node2D.new()
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("fog_k", look[0])
		mat.set_shader_parameter("wob", look[1] * (0.35 if spec.size() > 5 else 1.0))
		mat.set_shader_parameter("speed", 0.6 + 0.25 * int(bs[2]))
		layer.material = mat
		parallax_root.add_child(layer)
		var tex: Texture2D = load("res://assets/bg/%s.png" % spec[0])
		for k in int(ceil(680.0 / tex.get_width())) + 1:     # covers the widest (zoomed-out) view
			var s := Sprite2D.new()
			s.texture = tex
			s.centered = false
			s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			s.use_parent_material = true
			s.position = Vector2(k * tex.get_width(), 0)
			layer.add_child(s)
		var below := ColorRect.new()
		below.color = spec[4]
		below.use_parent_material = true
		below.position = Vector2(0, tex.get_height())
		below.size = Vector2(tex.get_width() * (int(ceil(680.0 / tex.get_width())) + 1), H * TILE + 800)
		layer.add_child(below)
		if spec.size() > 5:                           # layers that hang from the top (arctic ice)
			var above := ColorRect.new()
			above.color = spec[5]
			above.use_parent_material = true
			above.position = Vector2(0, -4000)
			above.size = Vector2(tex.get_width() * (int(ceil(680.0 / tex.get_width())) + 1), 4000)
			layer.add_child(above)
		var fy: float = spec[2]
		var base_y := cam0.y * fy - 90.0 + float(spec[3])
		_layers.append({"node": layer, "fx": spec[1], "fy": fy, "base": base_y, "w": tex.get_width(), "b": bs[0], "mat": mat})
	for b in bl:                                      # soft foreground along the seabed
		if not FG.has(b):
			continue
		var tex: Texture2D = load("res://assets/bg/%s.png" % FG[b])
		var n := Node2D.new()
		n.z_index = 140
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("tint_only", 1.0)
		mat.set_shader_parameter("wob", 2.5)
		mat.set_shader_parameter("speed", 1.1)
		n.material = mat
		for k in int(ceil(900.0 / tex.get_width())) + 1:
			var s := Sprite2D.new()
			s.texture = tex
			s.centered = false
			s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			s.use_parent_material = true
			s.position = Vector2(k * tex.get_width(), -tex.get_height())
			n.add_child(s)
		add_child(n)
		_fg.append([n, tex.get_width(), b, mat])


func _add_special(b: String, kind: String, cam0: Vector2, shader: Shader) -> void:
	if kind == "haze":                                # generic farthest layer, tinted from the water
		var tex: Texture2D = load("res://assets/bg/bg_haze.png")
		var layer := Node2D.new()
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("tint_only", 1.0)
		mat.set_shader_parameter("wob", 0.6)
		layer.material = mat
		parallax_root.add_child(layer)
		for k in int(ceil(680.0 / tex.get_width())) + 1:
			var s := Sprite2D.new()
			s.texture = tex
			s.centered = false
			s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			s.use_parent_material = true
			s.position = Vector2(k * tex.get_width(), 0)
			layer.add_child(s)
		var hb := ColorRect.new()                     # filled under the haze texture (no seam)
		hb.use_parent_material = true
		hb.position = Vector2(0, tex.get_height())
		hb.size = Vector2(tex.get_width() * (int(ceil(680.0 / tex.get_width())) + 1), H * TILE + 800)
		layer.add_child(hb)
		var fy := 0.12
		_haze = layer
		_layers.append({"node": layer, "fx": 0.05, "fy": fy, "base": cam0.y * fy - 90.0 - 70.0, "w": tex.get_width(),
				"b": "", "mat": mat, "haze": true})
		return
	var tier: int = ["life_far", "life_mid", "life_near"].find(kind)
	var n := Node2D.new()
	n.set_script(preload("res://scripts/bg_life.gd"))
	parallax_root.add_child(n)
	var fx: float = [0.08, 0.2, 0.4][tier]
	var fy: float = [0.15, 0.3, 0.48][tier]
	n.setup(self, LIFE[b], tier)
	_layers.append({"node": n, "fx": fx, "fy": fy, "base": 0.0, "w": 0, "b": b, "life": true})


var _half_w := 160.0
var _bgshot := ""                  # --bgshot=<prefix>: backgrounds at the top / 50 / 30 / 10 tiles over the seabed (test)
var _oldsea := false               # --oldsea: build with the pre-Dec-25 sea height (H 460 / S0 70), to compare
var _bg_f := 0


func _bg_shot() -> void:
	_bg_f += 1
	var ups := [999, 60, 40, 20, 6]
	var i := _bg_f / 90
	if i >= ups.size():
		get_tree().quit()
		return
	var x := spawn_point.x + 40.0
	var sb := float(surface[int(x / TILE)] * TILE)
	var y := maxf(5.0 * TILE, sb - float(ups[i]) * TILE)
	player.global_position = Vector2(x, y)
	player.velocity = Vector2.ZERO
	Game.world_minutes = 12.0 * 60.0
	if _bg_f % 90 == 89:
		print("bgshot ", i, " up ", int((sb - y) / TILE), " cam ", cam.get_screen_center_position())
		get_tree().root.get_texture().get_image().save_png("%s_%d.png" % [_bgshot, i])


var _envshot := ""                 # --envshot=<prefix>: dawn / noon up high / effects / dusk / night photos
var _warmshot := ""                # --warmshot=<prefix>: one photo an hour through dawn (5-10 AM) and dusk (3-9 PM)
var _warm_f := 0
var _perf := ""                    # --perf[=voltwing|night]: perf.gd benchmark (phone creature cap), prints PERF lines and quits
var _lootcheck := false           # --lootcheck: prints every generated chest (type, biome, contents) and quits


func _loot_check() -> void:
	_lootcheck = false
	var kinds := {}
	for c in objects:
		var o: Dictionary = objects[c]
		if c != o.origin or not o.has("storage") or o.get("placed", false):
			continue
		var items: Array = []
		for st in o.storage:
			if st != null:
				items.append("%s x%d" % [st.id, st.n])
		var k := "%s %s" % [o.id, zone_at(Vector2(c) * TILE)]
		kinds[k] = int(kinds.get(k, 0)) + 1
		print("CHEST ", o.id, " ", c, " ", zone_at(Vector2(c) * TILE), ": ", ", ".join(items))
	print("CHEST TOTALS ", kinds)
	get_tree().quit()


var _bloodshot := ""               # --bloodshot=<prefix>: kills a fish, a shark, a ghost and a jelly, photos over 30 s
var _blood_f := 0
var _blood_c: Array = []


func _blood_shot() -> void:
	_blood_f += 1
	var f := _blood_f
	var hud = get_node_or_null("/root/GameRoot/HUD/Root")
	if hud:
		hud.visible = false
	Game.clock_frozen = true
	Game.world_minutes = 720.0
	Game.tank = true
	var home := spawn_point + Vector2(0, -40)
	if f < 40:
		player.global_position = home
	if f == 40:
		var i := 0
		for n in ["spikefin", "lemon_shark", "ghostfish", "moon_jelly", "hammerhead"]:
			if Game.creatures.has(n):
				var c := spawn_creature(Game.creatures[n], home + Vector2(-70 + i * 36, -10 + (i % 2) * 22))
				_blood_c.append(c)
			else:
				print("bloodshot: no creature ", n)
			i += 1
	if f == 46:
		for c in _blood_c:
			if is_instance_valid(c) and c.has_method("hurt"):
				c.hurt(99999.0, c.global_position + Vector2(0, -4), 0.0)
	var shots := {60: 0, 160: 1, 400: 2, 900: 3, 1500: 4, 2100: 5}
	if shots.has(f):
		get_tree().root.get_texture().get_image().save_png("%s_%d.png" % [_bloodshot, shots[f]])
		if f == 2100:
			get_tree().quit()
const WARM_TIMES := [300, 360, 420, 480, 540, 600, 900, 960, 1020, 1080, 1140, 1200, 1260]


func _warm_shot() -> void:
	_warm_f += 1
	var hud = get_node_or_null("/root/GameRoot/HUD/Root")
	if hud:
		hud.visible = false
	Game.clock_frozen = true
	if _warm_f < 50:
		player.global_position = spawn_point + Vector2(0, -60)
		Game.world_minutes = WARM_TIMES[0]
		return
	var i := (_warm_f - 50) / 12
	if (_warm_f - 50) % 12 == 11:
		var m: int = WARM_TIMES[i]
		get_tree().root.get_texture().get_image().save_png("%s_%02d%02d.png" % [_warmshot, m / 60, m % 60])
		if i + 1 >= WARM_TIMES.size():
			get_tree().quit()
			return
		Game.world_minutes = WARM_TIMES[i + 1]
var _env_f := 0
var _env_fish: Node2D


func _env_shot() -> void:
	_env_f += 1
	var f := _env_f
	var hud = get_node_or_null("/root/GameRoot/HUD/Root")
	if hud:
		hud.visible = false
	Game.clock_frozen = true
	var home := spawn_point + Vector2(0, -20)
	var snap := func(i: int):
		print("envshot ", i, " player ", player.global_position, " spawn ", spawn_point, " cam ", cam.get_screen_center_position())
		get_tree().root.get_texture().get_image().save_png("%s_%d.png" % [_envshot, i])
	if f == 2:
		Game.world_minutes = 450.0
		player.global_position = home
	elif f == 70:
		snap.call(0)
		Game.world_minutes = 750.0
		player.global_position = Vector2(home.x + 200, 150)
	elif f == 76:
		for L in _layers:
			if L.has("life"):
				L.node.debug_fill()
	elif f == 150:
		snap.call(1)
		player.global_position = home
		_env_fish = spawn_creature(Game.creatures["spikefin"], home + Vector2(-80, -30))
	elif f > 150 and f < 186:
		player.velocity = Vector2(230, -20)
		if is_instance_valid(_env_fish):
			_env_fish.global_position += Vector2(5, 0)
		if f == 170:
			amb.ring(home + Vector2(110, -10), 40.0)
			amb.burst(home + Vector2(60, -20), 8)
			dust.shatter(home + Vector2(30, 12), mat_color(solid.get(Vector2i(((home + Vector2(30, 12)) / 8.0).floor()), 0)))
	elif f == 186:
		snap.call(2)
		Game.world_minutes = 1110.0
		player.global_position = home
	elif f == 250:
		snap.call(3)
		Game.world_minutes = 1380.0
	elif f == 320:
		snap.call(4)
		Game.world_minutes = 750.0
		var best := Vector2i(-1, -1)                  # a wide open cavern: nothing solid within 5 blocks
		var r := RandomNumberGenerator.new()
		r.seed = 7
		for t in 4000:
			var cc := Vector2i(r.randi_range(8, W - 8), r.randi_range(S0 + 30, H - DARK - 4))
			var ok := cc.y > surface[cc.x] + 20
			for dy in range(-5, 6):
				for dx in range(-5, 6):
					if ok and solid.has(cc + Vector2i(dx, dy)):
						ok = false
			if ok:
				best = cc
				break
		print("envshot cavern ", best)
		if best.x >= 0:
			player.global_position = Vector2(best * TILE) + Vector2(4, 4)
	elif f == 400:
		snap.call(5)
		Game.world_minutes = 1380.0                   # the same cavern at night: should look the same
	elif f == 460:
		snap.call(6)
		for t in 3000:                                # night, just under the seabed (the sea still in view)
			var x := int(spawn_point.x / TILE) + (t % 120) - 60
			var y := surface[clampi(x, 0, W - 1)] + 3 + t / 120 % 4
			if x > 0 and x < W and not solid.has(Vector2i(x, y)):
				player.global_position = Vector2(x * TILE + 4, y * TILE + 4)
				print("envshot shallow ", Vector2i(x, y))
				break
	elif f == 520:
		snap.call(7)
		get_tree().quit()


var _bg_anchor := 0.0               # world y the background layers are anchored to (spawn height)


## The background art was drawn for the old water column (spawn to the world top before the sea grew
## SEA_TALL rows): above the anchor the camera's rise is squeezed into that span, so the top of the sea
## and the seabed both show the layers exactly as before.
func _bg_cam(c: Vector2) -> Vector2:
	if c.y >= _bg_anchor or sea_extra() <= 0 or _bg_anchor <= 0.0:
		return c
	var k := maxf(0.2, (_bg_anchor - sea_extra() * TILE) / _bg_anchor)
	return Vector2(c.x, _bg_anchor + (c.y - _bg_anchor) * k)


func _update_parallax() -> void:
	var c := _bg_cam(cam.get_screen_center_position())
	var cy_real := cam.get_screen_center_position().y
	_half_w = get_viewport_rect().size.x * 0.5 / cam.zoom.x
	var depth := clampf((c.y / TILE - S0 + 4.0) / 30.0, 0.0, 1.0)     # under the seabed: nothing to see
	for L in _layers:
		var n: Node2D = L.node
		var a: float = (_weights.get(L.b, 0.0) if full else 1.0) if L.b != "" else 1.0
		n.visible = a > 0.0
		n.modulate.a = a
		if L.has("life"):
			n.position = Vector2(c.x * (1.0 - L.fx), cy_real - c.y * L.fy).round()
			n.view_c = Vector2(c.x * L.fx, c.y * L.fy)
			n.half = Vector2(_half_w, 100.0)
			n.active = depth < 0.6
			continue
		n.position = Vector2(c.x - _half_w - fposmod(c.x * L.fx, L.w), cy_real - c.y * L.fy + L.base).round()
		if L.has("haze"):
			L.mat.set_shader_parameter("tint", Color(fog_col.lightened(0.07), 0.55))
		else:
			L.mat.set_shader_parameter("fog", fog_col)
	var fg_on := parallax_root.visible
	for f in _fg:
		var n: Node2D = f[0]
		var a: float = _weights.get(f[2], 0.0) if full else 1.0
		var sx := clampi(int(c.x / TILE), 0, W - 1)
		var sea := float(surface[sx] * TILE) if surface.size() > sx else c.y + 100.0
		var hh := get_viewport_rect().size.y * 0.5 / cam.zoom.y
		var below := sea - (c.y + hh)                                   # px the seabed lies under the view
		a *= clampf(below / 40.0, 0.0, 1.0)            # only while the seabed is out of sight: never over terrain
		n.visible = fg_on and a > 0.01
		if not n.visible:
			continue
		n.position = Vector2(c.x - _half_w - 40.0 - fposmod(c.x * FG_FX, f[1]), c.y + hh + 10.0 + below * 0.12).round()
		(f[3] as ShaderMaterial).set_shader_parameter("tint", Color(fog_col.darkened(0.55), 0.82 * a))


# =================================================================== debug autoplay
## godot --path game -- --shot=C:/dir/prefix  -> prefix_0..3.png while swimming around
func _autoplay() -> void:
	_frame += 1
	var hud = get_node_or_null("/root/GameRoot/HUD/Root")
	if _visitor != "" and Game.creatures.has(_visitor):
		if _frame == 20:
			_visitor_node = spawn_creature(Game.creatures[_visitor], player.global_position + Vector2(40, -6))
		elif _frame == 200 and is_instance_valid(_visitor_node):
			_visitor_node.hurt(10.0, player.global_position, 10.0)
		elif _frame == 196 and is_instance_valid(_visitor_node):
			player.global_position = _visitor_node.global_position + Vector2(-30, -10)
	if _frame == 25:                       # hammer check: cycle the floor block under the player
		var hc := Vector2i((player.global_position / TILE).floor())
		while not solid.has(hc) and hc.y < H:
			hc.y += 1
		var seq := []
		for i in 6:
			hammer(hc)
			seq.append(int(shape.get(hc, 0)))
		print("hammer cycle ", hc, " ", seq, " shaped cells ", shape.size())
	match _frame:
		40: _snap(0)
		41:                       # dig down with the excavator
			Game.select(2)
			interact.debug_use = true
		42, 70, 100, 130:
			interact.debug_cell = Vector2i((player.global_position / TILE).floor()) + Vector2i(0, 2)
		150:
			var c := Node2D.new()
			c.set_script(load("res://scripts/creature.gd"))
			creature_root.add_child(c)
			c.setup(self, Game.creatures["spikefin"], player.global_position + Vector2(18, -4), 1)
		160:
			interact.debug_use = false
			Game.select(0)        # trident thrust at it
			interact.debug_cell = Vector2i(((player.global_position + Vector2(18, -4)) / TILE).floor())
			interact.debug_use = true
		230:
			interact.debug_use = false
			interact.debug_cell = null
			for c in Game.live_creatures():
				if c.global_position.distance_to(player.global_position) < 80.0 and c != _visitor_node:
					c.hurt(999.0, player.global_position, 10.0)
		236:
			_snap(1)
		237: if hud: hud.toggle_inventory(true)
		245: _snap(2)
		246:
			if hud:
				hud.toggle_inventory(false)
				hud.toggle_map(true)
		255: _snap(3)
		256:
			if hud: hud.toggle_map(false)
			Input.action_press("move_left")
			Input.action_press("swim_up")
		300:
			Game.life = 63.5          # show a part-filled heart in the last shot
			Game.life_changed.emit()
		320:
			Input.action_release("move_left")
			Input.action_release("swim_up")
			cam.zoom = Vector2(0.25, 0.25) * hdk
			player.position = Vector2(W / 2 * TILE, (S0 + 10) * TILE)
		335: _snap(4)
		336: get_tree().quit()


## --start=<kind> (bone_cave, treasure, arch, clearing, crate, lair, igloo, shrine): begin
## beside the first structure of that kind in the full world.
func _start_at_structure(kind: String) -> void:
	for z in structures:
		if z.kind == kind:
			var c: Vector2i = z.c
			var p := c
			for dy in range(0, 12):                     # an open spot at or above it
				if not solid.has(c + Vector2i(0, -dy)) and not solid.has(c + Vector2i(0, -dy - 1)):
					p = c + Vector2i(0, -dy)
					break
			player.position = Vector2(p) * TILE + Vector2(4, 0)
			player.velocity = Vector2.ZERO
			print("start at %s %s" % [kind, c])
			return
	print("no %s in this world" % kind)


func _log_structures(o: Vector2i) -> void:
	for z in _zones + _zones_extra:
		var c: Vector2i = z.c
		if z.kind == "lair":
			c = z.end + Vector2i(-6 * signi(z.end.x - z.c.x), 0)
		structures.append({"kind": z.kind, "biome": biome, "c": c + o})


## godot --path game -- --structs=C:/dir/prefix -> prefix_<kind>.png: one photo of each
## structure type (the first one built), zoomed out, then quits.
var _tour_list: Array = []


func _structure_tour() -> void:
	_frame += 1
	if _frame == 2:
		var seen := {}
		for z in structures:
			if not seen.has(z.kind):
				seen[z.kind] = true
				_tour_list.append(z)
		Touch.cfg["god_mode"] = true                  # (not saved) nothing interrupts the tour
		Game.input_locked = true
		for n in (1 if not _furn_rooms.is_empty() else 4):
			step_zoom(-1)                             # zoomed out
		var hud = get_node_or_null("/root/GameRoot/HUD/Root")
		if hud:
			hud.visible = false
		$Interact.visible = false
		var l := PointLight2D.new()                   # a photographer's lamp
		l.texture = _light_tex
		l.texture_scale = 9.0
		l.energy = 1.1
		l.color = Color(0.9, 0.95, 1.0)
		l.name = "TourLight"
		if _furn_rooms.is_empty():                    # (furniture photos: only the sets' own lights)
			player.add_child(l)
		player.visible = false
		if not _furn_rooms.is_empty():
			_tour_list = _furn_rooms.duplicate()
		print("tour: ", _tour_list.map(func(z): return "%s@%s" % [z.kind, z.c]))
		if _survey != "":
			_tour_list.clear()
			for j in 6:
				var x := int(W * (j + 0.5) / 6.0)
				_tour_list.append({"kind": str(j), "c": Vector2i(x, surface[x] - 8)})
			for j in _pockets.size():
				var pk: Dictionary = _pockets[j]
				_tour_list.append({"kind": "pocket%d" % j, "c": Vector2i((pk.x0 + pk.x1) / 2, pk.floor - 4)})
	var i := (_frame - 10) / 40
	var k := (_frame - 10) % 40
	if _frame < 10:
		return
	if i >= _tour_list.size():
		get_tree().quit()
		return
	var z: Dictionary = _tour_list[i]
	if k == 0:
		player.position = Vector2(z.c) * TILE + Vector2(4, 4)
		player.velocity = Vector2.ZERO
		for c in Game.live_creatures():
			if c.global_position.distance_to(player.position) < 200.0:
				c.queue_free()
	elif k < 38:
		player.position = Vector2(z.c) * TILE + Vector2(4, 4)
		player.velocity = Vector2.ZERO
	elif k == 38:
		get_tree().root.get_texture().get_image().save_png("%s_%s.png" % [_survey if _survey != "" else _tour, z.kind])
		print("tour shot ", z.kind, " at ", z.c)


## --swarm=<prefix>: night above The Wrecks, hold the Empty Ghost Pearl up, then step through
## the fight (life kept full) and photograph it as <prefix>_<second>.png: the summoning, schooling
## + strikes, attack 1 (volley), attack 2 (blob), the shark before and after a hit, the bare core,
## the pearl reforming, the drop.
var _sw_t := 0.0
var _sw_i := 0


func _swarm_test(delta: float) -> void:
	_sw_t += delta
	Game.life = Game.max_life
	var steps := [[0.5, "start"], [3.0, "snap"], [6.0, "release"], [10.0, "snap"], [10.5, "volley"], [12.8, "snap"],
			[19.0, "blob"], [21.5, "snap"], [22.0, "break"], [23.0, "half"], [27.0, "snap"], [28.0, "hit_shark"],
			[29.0, "snap"], [29.5, "bare"], [31.0, "snap"], [31.5, "hit"], [33.2, "snap"], [35.5, "snap"], [36.0, "quit"]]
	if _sw_i >= steps.size() or _sw_t < float(steps[_sw_i][0]):
		return
	var what: String = steps[_sw_i][1]
	_sw_i += 1
	var sw = swarm
	match what:
		"start":
			Game.world_minutes = 22.0 * 60.0
			player.position.y -= 10.0 * TILE
			Game.inv[0] = {"id": "empty_ghost_pearl", "n": 1}
			Game.select(0)
			Game.inventory_changed.emit()
			interact.debug_use = true
		"release":
			interact.debug_use = false
			print("swarm summoned: ", is_instance_valid(swarm), " boss=", Game.boss)
		"snap":
			_shot = _swarm_shot
			_snap(_sw_t as int)
			_shot = ""
			if is_instance_valid(sw):
				print("  phase=", sw.phase, " hp=", sw.hp, " units alive=", sw.units.filter(func(u): return not u.dead).size(), " shots=", sw.shots.size())
		"volley":
			if is_instance_valid(sw): sw._start_volley()
		"blob":
			if is_instance_valid(sw): sw._start_blob()
		"break":
			if is_instance_valid(sw) and not sw.blob.is_empty():
				sw._pt = 5.0
				sw.blob_hurt(9999.0, player.global_position, 0.0)
		"half":
			if is_instance_valid(sw):
				sw.hurt(sw.hp - sw.max_hp * 0.5 + 1.0, player.global_position, 0.0)
		"hit_shark":
			if is_instance_valid(sw):
				sw.shark.alpha = 1.0
				sw.shark.state = "charge"
				sw.hurt(900.0, player.global_position, 0.0)
				print("  shark hit: state=", sw.shark.state, " hp=", sw.hp, " scale=", sw._shark_s())
		"bare":
			if is_instance_valid(sw):
				sw.shark.state = "tell"
				sw.shark.alpha = 1.0
				sw.hurt(sw.hp, player.global_position, 0.0)
		"hit":
			if is_instance_valid(sw):
				sw._pt = 1.0
				sw.hurt(10.0, player.global_position, 0.0)
		"quit":
			print("swarm test done: boss=", Game.boss, " swarm=", is_instance_valid(swarm))
			get_tree().quit()


# =================================================================== dark caverns
## The Dark Caverns: the bottom DARK rows of the whole world, under every biome's underground.
## Each chunk fills them with solid darkstone first (_dark_fill: darkstone walls behind, and
## protected while the chunk generates, so no biome cave carving reaches in). Once the world is
## put together, _dark_carve hollows the inside into one organic sponge from one side of the
## world to the other: a meandering spine tunnel that always runs through, plus noise chambers
## and holes. A ~3-block darkstone strip (DARK_STRIP, its top edge wobbling a block or two)
## stays solid along the top and the bottom, so the only way in is to dig through it (darkstone
## needs a tier 4 tool: the Crab Axe). Dressed with darkstone stalactites / stalagmites,
## glowing plants, glowing things dangling from the roof, darkstone rubble and bone heaps (no
## coral). Spawn zone "dark" (zone_at) only inside, in front of the darkstone walls; the light
## there is DARK_DIM dimmer. Uses its own rng: the rest of the world is unchanged.
const DARK := 60
const DARK_STRIP := 3
const DARK_DIM := 0.2
var dark_top := PackedInt32Array()   # per column: first darkstone row (the top of the strip)
var _dark_was := false                # the Dark Caverns title card was shown (player inside)
var _dark_k := 0.0                    # eased 0..1: the player is in the Dark Caverns


const JULIUM_CHANCE := 0.042       # per open darkstone floor cell in the caverns
const JULIUM_TIERS := [0.2, 0.55]   # a new cluster is small below 0.2, tall below 0.55, else large (3 blocks)
const JULIUM_REGROW := [480.0, 720.0]   # s: a mined cluster grows back (one size bigger if it fits)
const JULIUM_HITS := 250.0         # julium cluster HP: tool power per swing (Crab Axe 2 swings, Julium / Titanium Pickaxe 3, faster)
const NO_CELL := Vector2i(-99999, -99999)
var _julium_hits := {}             # floor cell -> power dealt so far


## The floor cell of the julium cluster covering cell c (NO_CELL: none). A tall cluster
## covers the two cells above its floor.
func julium_at(c: Vector2i) -> Vector2i:
	for dy in [1, 2, 3]:
		var f: Vector2i = c + Vector2i(0, dy)
		if not deco.has(f) or not solid.has(f):
			continue
		for n in deco[f]:
			if is_instance_valid(n) and str(n.get_meta("dkind", "")) == "julium" and n is Sprite2D:
				if (n as Sprite2D).texture.get_height() > (dy - 1) * TILE:
					return f
		return NO_CELL
	return NO_CELL


## Julium cluster growth levels by sprite height: 0 small (1 block), 1 tall (2), 2 large (3).
func _julium_tier(h: float) -> int:
	return 0 if h <= TILE else 1 if h <= 2 * TILE else 2


func _julium_defs(tier: int) -> Array:
	return decor_defs.get("julium", []).filter(func(d): return _julium_tier(float(d.h)) == tier)


## A julium cluster of growth level `tier` on floor cell f (smaller if the larger won't fit).
func _put_julium(f: Vector2i, tier: int) -> void:
	if deco.has(f) or not solid.has(f) or solid.has(f + Vector2i.UP):
		return
	while tier > 0 and solid.has(f + Vector2i(0, -tier - 1)):
		tier -= 1
	var list := _julium_defs(tier)
	if list.is_empty():
		list = decor_defs.get("julium", [])
	if list.is_empty():
		return
	_register(f, _place(list[rng.randi() % list.size()], f, true))


## A mined julium cluster growing back: one level bigger when there is room above it.
func _julium_grow(p: Vector2i, e: Dictionary) -> void:
	var main: Sprite2D = null
	for pair in e.nodes:
		if is_instance_valid(pair[0]) and pair[0] is Sprite2D and str(pair[0].get_meta("dkind", "")) == "julium":
			main = pair[0]
	if main == null:
		return
	var tier := _julium_tier(main.texture.get_height())
	if tier >= 2 or solid.has(p + Vector2i(0, -tier - 2)):
		return
	var list := _julium_defs(tier + 1)
	if list.is_empty():
		return
	var d: Dictionary = list[randi() % list.size()]
	main.texture = d.tex
	main.position = Vector2(p.x * TILE + TILE / 2 - int(d.w) / 2, p.y * TILE - int(d.h) + 1)
	main.set_meta("drop_n", ceili(float(d.h) / TILE))
	for pair in e.nodes:
		var n = pair[0]
		if not is_instance_valid(n) or n == main:
			continue
		if n is Sprite2D:
			n.texture = d.glow_tex
			n.position = main.position
		elif n is PointLight2D:
			n.position = main.position + Vector2(d.w / 2.0, d.h / 2.0)
			n.texture_scale = 0.35 + d.h / 120.0


## A tool hit on the julium cluster standing on floor cell f. Returns "" when it broke or
## took the hit, otherwise why not.
func hit_julium(f: Vector2i, def: Dictionary) -> String:
	if int(def.get("tier", 0)) < 4:
		return "Too hard: needs a Crab Axe or better"
	_julium_hits[f] = float(_julium_hits.get(f, 0.0)) + float(def.get("power", 1.0))
	dust.puff(Vector2(f) * TILE + Vector2(4, -5), Vector2(0, -8), Color(0.98, 0.78, 0.92), 5)
	if float(_julium_hits[f]) >= JULIUM_HITS:
		_julium_hits.erase(f)
		_clear_deco(f)                              # drops its crystals, then grows back in time
	return ""


## Dark Caverns spawn habitats (after the carve), added to each chunk's habitat index:
## dark_floor = an open cell on the caverns' floor, dark_open = open water with room round it
## (every other cell). Only cells in the cavern proper (in_dark_area) count.
func _dark_habitats() -> void:
	for x in range(2, W - 2):
		var ci: int = clampi(x / CHUNK, 0, _cells_all.size() - 1) if full else 0
		var cells: Dictionary = _cells_all[ci]
		for y in range(dark_top[x] + DARK_STRIP, H - 1):
			var c := Vector2i(x, y)
			if solid.has(c) or _nest_cells.has(c) or not in_dark_area(Vector2(c) * TILE + Vector2(4, 4)):
				continue
			if solid.has(c + Vector2i.DOWN) and not solid.has(c + Vector2i.UP):
				if not cells.has("dark_floor"):
					cells["dark_floor"] = []
				cells["dark_floor"].append(c)
			elif x % 2 == 0 and y % 2 == 0:
				var open := true
				for dy in range(-1, 2):
					for dx in range(-2, 3):
						if solid.has(c + Vector2i(dx, dy)):
							open = false
				if open:
					if not cells.has("dark_open"):
						cells["dark_open"] = []
					cells["dark_open"].append(c)
	var nf := 0
	var no := 0
	for cc in _cells_all:
		nf += cc.get("dark_floor", []).size()
		no += cc.get("dark_open", []).size()
	print("dark caverns: %d floor cells, %d open-water cells" % [nf, no])


## A strawberry squid's ink cloud at pos (ink_cloud.gd, tuned by the squid's def).
func ink_cloud(pos: Vector2, def: Dictionary) -> void:
	var n := Node2D.new()
	n.set_script(preload("res://scripts/ink_cloud.gd"))
	add_child(n)
	n.setup(self, pos, def)


func _dark_noise() -> FastNoiseLite:
	return _noise(_seed0 + 90, 0.045)


## Column (world x) -> the first darkstone row: H - DARK, wobbling by up to 2 blocks.
func _dark_row(n: FastNoiseLite, xg: int) -> int:
	return H - DARK + int(round(n.get_noise_1d(xg) * 2.2))


func _dark_fill(gx: int) -> void:
	var n := _dark_noise()
	for x in range(-1, W + 1):
		for y in range(_dark_row(n, x + gx), H + 1):
			var c := Vector2i(x, y)
			if deco.has(c):
				for nd in deco[c]:
					if is_instance_valid(nd):
						nd.queue_free()
				deco.erase(c)
			rubble.erase(c)
			solid[c] = Mat.DARKSTONE
			if x >= 0 and x < W and y < H:
				wall[c] = Mat.DARKSTONE
			protected[c] = true


## Is world cell c inside the darkstone layer (strip included)?
func in_dark(c: Vector2i) -> bool:
	return c.x >= 0 and c.x < dark_top.size() and c.y >= dark_top[c.x]


## In the Dark Caverns proper: below the top strip, in front of a darkstone wall.
func in_dark_area(p: Vector2) -> bool:
	var c := Vector2i((p / TILE).floor())
	return c.x >= 0 and c.x < dark_top.size() and c.y >= dark_top[c.x] + DARK_STRIP \
			and int(wall.get(c, -1)) in [Mat.DARKSTONE, Mat.NESTROCK]


func _dark_carve() -> void:
	var n := _dark_noise()
	dark_top.resize(W)
	for x in W:
		dark_top[x] = _dark_row(n, x)
	var r := RandomNumberGenerator.new()
	r.seed = _seed0 + 91
	var n_sp := _noise(_seed0 + 92, 0.085)              # the sponge: holes and pillars
	n_sp.fractal_octaves = 3
	var n_ch := _noise(_seed0 + 93, 0.03)               # bigger chambers
	var n_y := _noise(_seed0 + 94, 0.02)                # the spine's wander
	var n_r := _noise(_seed0 + 95, 0.06)                # and its width
	var ph := r.randf() * TAU
	var bot := H - 1 - DARK_STRIP                       # last open row above the bottom strip
	for x in W:
		var top := dark_top[x] + DARK_STRIP             # first open row under the top strip
		for y in range(dark_top[x], H + 1):
			protected.erase(Vector2i(x, y))
		if x < 2 or x > W - 3:
			continue                                     # the world's outer rim stays solid
		var mid := (top + bot) / 2.0
		var span := (bot - top) / 2.0
		var yc := mid + span * 0.5 * sin(x * 0.012 + ph) + span * 0.35 * n_y.get_noise_1d(x)
		var rad := 4.0 + 2.5 * (n_r.get_noise_1d(x) * 0.5 + 0.5)
		yc = clampf(yc, top + rad, bot - rad)
		for y in range(top, bot + 1):
			var c := Vector2i(x, y)
			var dy := absf(y - yc)
			var open := dy < rad \
					or n_sp.get_noise_2d(x, y * 1.35) > 0.1 \
					or n_ch.get_noise_2d(x, y * 1.2) > 0.32
			if open:
				solid.erase(c)
	_dark_nests()
	_dark_dress(r)
	_nest_dress()
	_dark_structs()


## Floors: stalagmites, glowing plants, bone heaps, darkstone rubble. Roofs: stalactites and
## glowing things dangling down.
func _dark_dress(r: RandomNumberGenerator) -> void:
	var keep := rng                                      # _put / _hang / _place_rubble use `rng`:
	rng = r                                              # lend them the caverns' own
	var used := {}
	for x in range(2, W - 2):
		for y in range(dark_top[x] + DARK_STRIP, H):
			var c := Vector2i(x, y)
			if not solid.has(c) or _nest_cells.has(c):
				continue
			if not solid.has(c + Vector2i.UP) and not solid.has(c + Vector2i(0, -2)) and not used.has(c):
				var k := r.randf()
				if r.randf() < JULIUM_CHANCE and solid[c] == Mat.DARKSTONE and not solid.has(c + Vector2i(0, -3)):
					var rt := r.randf()                       # julium ore: only on darkstone, down here
					_put_julium(c, 0 if rt < JULIUM_TIERS[0] else 1 if rt < JULIUM_TIERS[1] else 2)
				elif k < 0.06:
					_put("stalag_dark", c)
				elif k < 0.21:
					_put("dark_glow", c)
				elif k < 0.235:
					_put("bone_heap", c)
				elif k < 0.32:
					_place_rubble(c, used)
			if not solid.has(c + Vector2i.DOWN) and not solid.has(c + Vector2i(0, 2)) and not solid.has(c + Vector2i(0, 3)):
				var k := r.randf()
				if k < 0.09:
					_hang("stal_dark", c)
				elif k < 0.16:
					_hang("dark_hang", c)
	rng = keep


# =================================================================== grouper nests (the Dark Goliath)
## NESTS grouper nests in the Dark Caverns (one in a test world), one per equal stretch of the
## world at a random spot in its middle, so never close together. Each is an oval chamber
## (NEST_RX x NEST_RY) with a shell of Evil Nest Blocks (Mat.NESTROCK: nothing breaks them) and
## nest-rock walls, a bowl in the middle of its floor holding the egg clutch, and a tunnel out
## each side to the caverns. Every cell within NEST_R tiles of the eggs is protected (no mining,
## hammering or blasting) and no_build. Dressed with nest rocks, fish skeletons, bone heaps and
## giant bones (_nest_dress). The clutch and its babies are grouper_nest.gd (_spawn_nests); a
## broken clutch wakes the Dark Goliath (dark_goliath.gd, wake_goliath) and seals both tunnels
## (`_seal_nest`: the gate cells found by `_nest_gate`) until the fight ends.
## The cavern's own rng is untouched: nests use their own.
const NESTS := 3
const NEST_RX := 28                # 25% bigger dens (was 22 x 10, protected radius 24)
const NEST_RY := 13
const NEST_R := 30
const GOLIATH_LEASH := 110.0           # tiles from its nest: the fight is abandoned
var nests: Array = []                   # grouper_nest.gd nodes
var goliath: Node2D = null
var _nest_at: Array = []                # [egg floor cell, chamber centre cell, gate cells] per nest
var _nest_sealed: Array = []            # cells closed for the Goliath fight
var _nest_cells := {}                   # every nest cell (the caverns' dressing and spawns leave them alone)


func _dark_nests() -> void:
	_nest_at.clear()
	_nest_cells.clear()
	var r := RandomNumberGenerator.new()
	r.seed = _seed0 + 97
	var n := NESTS if W > CHUNK else 1
	var sec := float(W) / n
	var wob := _noise(_seed0 + 98, 0.12)
	var bot := H - 1 - DARK_STRIP
	for i in n:
		var x := clampi(int(sec * i + sec * r.randf_range(0.3, 0.7)), NEST_RX + 40, W - NEST_RX - 41)
		var top := dark_top[x] + DARK_STRIP
		var cy := (top + bot) / 2 + 2
		var fy := cy + NEST_RY - 3                       # the bowl's floor: the eggs stand on it
		var egg := Vector2i(x, fy)
		for dy in range(-NEST_R - 1, NEST_R + 2):
			for dx in range(-NEST_R - 6, NEST_R + 7):
				var c := Vector2i(x + dx, cy + dy)
				if not in_world(c) or c.y < dark_top[c.x] + DARK_STRIP or c.y > bot:
					continue
				var e := pow(dx / float(NEST_RX), 2.0) + pow(dy / float(NEST_RY), 2.0)
				var w := wob.get_noise_2d(c.x, c.y) * 0.18
				var in_r := Vector2(c - egg).length() <= NEST_R
				if e >= 1.55 + w and not in_r:
					continue
				_nest_cells[c] = true
				if e < 1.0 + w:
					solid.erase(c)                       # the chamber
				elif e < 1.45 + w or solid.has(c):
					solid[c] = Mat.NESTROCK              # its shell: whole, the tunnels are the ways in
				wall[c] = Mat.NESTROCK
				if in_r:
					protected[c] = true
					no_build[c] = true
		var gates: Array = []
		for side in [-1, 1]:                             # a way in from each side
			var y0 := cy + 1
			for k in range(NEST_RX - 2, NEST_RX + 70):
				var cx: int = x + side * k
				var open_beyond := k > NEST_RX + 6 and not solid.has(Vector2i(cx, y0)) and not solid.has(Vector2i(cx, y0 - 1))
				for dy in range(-2, 2):
					solid.erase(Vector2i(cx, y0 + dy))
				if open_beyond:
					break
			gates.append_array(_nest_gate(x, y0, side))
		for dx in range(-15, 16):                        # the bowl: a flat floor with a raised rim
			for y in range(fy + 1, cy + NEST_RY + 3):
				var c := Vector2i(x + dx, y)
				if in_world(c) and y <= bot:
					solid[c] = Mat.NESTROCK
					_nest_cells[c] = true
			for y in range(fy - 7, fy + 1):
				solid.erase(Vector2i(x + dx, y))
			if absi(dx) >= 11:
				solid[Vector2i(x + dx, fy)] = Mat.NESTROCK
		_nest_at.append([egg, Vector2i(x, cy), gates])


## The gate of a nest tunnel: two columns of its open cells, the first place out from the chamber
## where the tunnel has rock above and below it (so filling them closes the way through).
func _nest_gate(x: int, y0: int, side: int) -> Array:
	for k in range(NEST_RX - 2, NEST_RX + 60):
		var cx := x + side * k
		if solid.has(Vector2i(cx, y0 - 3)) and solid.has(Vector2i(cx, y0 + 2)) \
				and solid.has(Vector2i(cx + side, y0 - 3)) and solid.has(Vector2i(cx + side, y0 + 2)):
			var out: Array = []
			for j in [0, 1]:
				for dy in range(-2, 2):
					var c := Vector2i(cx + side * j, y0 + dy)
					if not solid.has(c):
						out.append(c)
			return out
	return []


## Nest dressing: lumpy nest rocks, fish skeletons, bone heaps and the odd giant bone on the
## floor, darkstone stalactites and a few glowing strands under the roof (never in the bowl).
func _nest_dress() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = _seed0 + 99
	var keep := rng
	rng = r
	for na in _nest_at:
		var egg: Vector2i = na[0]
		for c in _nest_cells:
			if not solid.has(c) or (absi(c.x - egg.x) <= 13 and absi(c.y - egg.y) <= 3):
				continue
			if not solid.has(c + Vector2i.UP) and not solid.has(c + Vector2i(0, -2)):
				var k := r.randf()
				if k < 0.10:
					_put("nest_rock", c)
				elif k < 0.19:
					_put("nest_bones", c)
				elif k < 0.24:
					_put("bone_heap", c)
				elif k < 0.255:
					_put("bone_big", c)
			elif not solid.has(c + Vector2i.DOWN) and not solid.has(c + Vector2i(0, 2)) and not solid.has(c + Vector2i(0, 3)):
				var k := r.randf()
				if k < 0.1:
					_hang("stal_dark", c)
				elif k < 0.13:
					_hang("dark_hang", c)
	rng = keep


func _spawn_nests() -> void:
	for na in _nest_at:
		var nd := Node2D.new()
		nd.set_script(load("res://scripts/grouper_nest.gd"))
		decor_back.add_child(nd)
		var egg: Vector2i = na[0]
		var mid: Vector2i = na[1]
		nd.setup(self, Vector2(egg.x * TILE + 4.0, egg.y * TILE + TILE), Vector2(mid) * TILE + Vector2(4, 4))
		nd.gates = na[2]
		nests.append(nd)
		structures.append({"kind": "grouper_nest", "biome": "dark", "c": egg})


func goliath_up() -> bool:
	return is_instance_valid(goliath)


## The clutch of nest n was broken: both tunnels are sealed with Evil Nest Block and the Dark
## Goliath's face fades in out of the dark (dark_goliath.gd "intro"). One boss at a time.
func wake_goliath(n: Node2D) -> void:
	if goliath_up() or not Game.boss.is_empty() or is_instance_valid(swarm) or is_instance_valid(voltwing) or is_instance_valid(big_boss):
		return
	var d: Dictionary = Game.creatures.get("dark_goliath", {})
	if d.is_empty():
		return
	goliath = Node2D.new()
	goliath.set_script(load("res://scripts/dark_goliath.gd"))
	creature_root.add_child(goliath)
	goliath.setup(self, d, n, rng.randi())
	goliath.set_meta("nest", n)
	_seal_nest(n.gates)
	_shake = maxf(_shake, 0.5)
	Game.start_boss(str(d.get("title", "The Dark Goliath")), int(d.hp))


func _tick_goliath() -> void:
	if not goliath_up():
		return
	var n = goliath.get_meta("nest")
	var home: Vector2 = n.centre if is_instance_valid(n) else goliath.global_position
	if player.global_position.distance_to(home) > GOLIATH_LEASH * TILE:
		end_goliath()


## Beaten: the bar goes and it drops def.drops (Sea Leather, fish guts, Goliath Eyes) where it died.
func goliath_defeated(g: Node2D) -> void:
	bleed_from(g, 50.0)
	roll_drops(g.def.get("drops", []), g.global_position)
	goliath = null
	_unseal_nest()
	Game.end_boss()
	Game.message("The Dark Goliath has been defeated!", Color(0.7, 0.85, 1.0))
	if not clams_on:                                 # the first win: giant clams grow in the caves from now on
		clams_on = true
		manta_rush = MANTA_RUSH
		_fill_clams()
		Game.message("Giant clams have grown in the caves below...", Color(1.0, 0.45, 0.5))


## The fight is abandoned (you died, swam off, or the world is saved): it sinks back into the
## dark. `now` frees it at once.
func end_goliath(now := false) -> void:
	if not goliath_up():
		return
	if now:
		goliath.queue_free()
	else:
		goliath.leave()
	goliath = null
	_unseal_nest()
	Game.end_boss()


## Closes a nest's tunnels for the fight (a diver standing in a gate is put inside).
func _seal_nest(cells: Array) -> void:
	_unseal_nest()
	if cells.is_empty():
		return
	var pr := Rect2(player.position - Vector2(4, 13), Vector2(8, 26))
	for c in cells:
		if Rect2(Vector2(c) * TILE, Vector2(TILE, TILE)).intersects(pr):
			var n = goliath.get_meta("nest") if goliath_up() else null
			if n:
				var mid: float = n.centre.x / TILE
				player.position = Vector2(c.x + signf(mid - c.x) * 4, c.y) * TILE + Vector2(4, 0)
			break
	for c in cells:
		if solid.has(c):
			continue
		solid[c] = Mat.NESTROCK
		protected[c] = true
		_nest_sealed.append(c)
		dust.puff(Vector2(c) * TILE + Vector2(4, 4), Vector2.ZERO, Color(0.5, 0.3, 0.4), 2)
		_refresh(c)
		explore.cell_changed(c)


func _unseal_nest() -> void:
	for c in _nest_sealed:
		solid.erase(c)
		_refresh(c)
		explore.cell_changed(c)
		dust.puff(Vector2(c) * TILE + Vector2(4, 4), Vector2.ZERO, Color(0.5, 0.3, 0.4), 1)
	_nest_sealed.clear()


## The Dark Goliath fight kit (test worlds, on top of the Dark Caverns kit): Julium armour worn
## (the Crabplate set in the bag to swap), Iron Shield / Current Anklet / Fleeting Charm / Swiftfin
## Band worn, a hotbar of weapons from every class, 30 Fish Juice in the Potion slot and sand in
## the ammo slot. The Crab Axe and julium tools move to the bag.
func _goliath_kit() -> void:
	if Saves.active():
		return
	var bar := [["julium_spear", 1], ["crystal_saber", 1], ["julium_mace", 1], ["crystal_pulser", 1],
			["crab_lance", 1], ["crystal_cutter", 1], ["harpoon", 1], ["sand_launcher", 1], ["inkscreen", 20], ["iron_spear", 30]]
	var moved: Array = []
	for i in bar.size():
		if Game.inv[i] != null and not str(Game.inv[i].id) in bar.map(func(b): return b[0]):
			moved.append(Game.inv[i])
		Game.inv[i] = {"id": bar[i][0], "n": bar[i][1]}
	for i in range(bar.size(), Game.INV_SIZE):                 # no doubles of the hotbar weapons in the bag
		if Game.inv[i] != null and str(Game.inv[i].id) in bar.map(func(b): return b[0]):
			Game.inv[i] = null
	for it in moved:
		Game.add_item(str(it.id), int(it.n))
	for pair in [["julium_helmet", "head"], ["julium_chestplate", "body"], ["julium_tail", "legs"]]:
		Game.remove_item(pair[0], 1)
		Game.equip[pair[1]] = {"id": pair[0], "n": 1}
	var accs := ["iron_plate", "current_anklet", "fleeting_charm", "swifterfin_band"]   # defense, speed and dash
	for i in accs.size():
		Game.remove_item(accs[i], 1)
		Game.equip["acc%d" % (i + 1)] = {"id": accs[i], "n": 1}
	Game.add_item("soul_resonance", 1)
	Game.equip["potion"] = {"id": "fish_juice", "n": 20}
	Game.equip["ammo1"] = {"id": "sand", "n": 999}
	Game.select(0)
	Game.inventory_changed.emit()
	Game.stats_changed.emit()


## --start=gold (gold_test.bat, test worlds only): every item from the gold / Burst Statue / Goliath
## spoils batch. Gold armour worn, Goliath Goggles on, Fish Juice in the Potion slot; the hotbar holds
## the gold gear, the Soul Resonance, the statue, the throne, plated blocks and Frenzying Potions; the
## bag the rest, the stations to craft them and a few chests to try Stack / Dump / Name.
func _gold_kit() -> void:
	if Saves.active():
		return
	var bar := [["gold_trident", 1], ["gold_pickaxe", 1], ["gold_shovel", 1], ["gold_hammer", 1], ["gold_spear", 30],
			["soul_resonance", 1], ["burst_statue", 3], ["gold_throne", 2], ["gold_plated", 250], ["frenzying_potion", 5]]
	var bag := [["home_pearl", 1], ["fish_juice", 10], ["gold_plated_wall", 250], ["gold_ore", 60], ["gold_bar", 99],
			["sea_leather", 20], ["goliath_eye", 4], ["crystal_pulser", 1], ["vengeful_ghost_pearl", 1], ["rusty_goggles", 1],
			["gold_chair", 2], ["gold_table", 1], ["gold_door", 2], ["gold_chest", 3], ["gold_sofa", 1], ["gold_lamp", 2],
			["gold_chandelier", 1], ["gold_lantern", 5], ["wood_chest", 2], ["anvil", 1], ["furnace", 1], ["workshop", 1],
			["blender", 1], ["kelp_cushion", 5], ["resonant_crystal", 3], ["sulphur", 30], ["wood", 60], ["reefrock", 200],
			["fish_soul", 5], ["glow_juice", 5]]
	var all := bar + bag
	for i in Game.INV_SIZE:
		Game.inv[i] = null
		if i < all.size() and Game.items.has(all[i][0]):
			Game.inv[i] = {"id": all[i][0], "n": mini(int(all[i][1]), int(Game.items[all[i][0]].get("stack", 999)))}
	for pair in [["gold_helmet", "head"], ["gold_chestplate", "body"], ["gold_tail", "legs"]]:
		Game.equip[pair[1]] = {"id": pair[0], "n": 1}
	Game.equip["acc1"] = {"id": "goliath_goggles", "n": 1}
	Game.equip["potion"] = {"id": "fish_juice", "n": 30}
	Game.select(0)
	Game.inventory_changed.emit()
	Game.stats_changed.emit()


## Fills the bag (bar first) and wears the given gear; ids missing from items.json are skipped.
func _test_kit(bar: Array, bag: Array, wear: Dictionary) -> void:
	var all := bar + bag
	for i in Game.INV_SIZE:
		Game.inv[i] = null
		if i < all.size() and Game.items.has(all[i][0]):
			Game.inv[i] = {"id": all[i][0], "n": mini(int(all[i][1]), int(Game.items[all[i][0]].get("stack", 999)))}
	for slot in wear:
		var v = wear[slot]
		if Game.items.has(v[0]):
			Game.equip[slot] = {"id": v[0], "n": int(v[1])}
	Game.select(0)
	Game.inventory_changed.emit()
	Game.stats_changed.emit()


const MID_WEAR := {"head": ["titanium_helmet", 1], "body": ["titanium_chestplate", 1], "legs": ["titanium_tail", 1],
		"acc1": ["royal_scarf", 1], "acc2": ["shell_buckler", 1], "acc3": ["storm_charm", 1],
		"acc4": ["frostbite_ring", 1], "acc5": ["depth_gauge", 1], "potion": ["super_fish_juice", 20]}

## --start=midgame (midgame_test.bat): the mid-game batch - nets, tanks, fish food, the Sunken Bell, flags and
## banners, Tide Regen Potions, the new accessories worn, with the stations and materials to craft them.
func _midgame_kit() -> void:
	if Saves.active():
		return
	_test_kit([["kelp_net", 1], ["reinforced_net", 1], ["fish_food", 30], ["tank_medium", 2], ["fishbowl", 2],
			["sunken_bell", 2], ["titanium_pickaxe", 1], ["titanium_hammer", 1], ["titanium_spear", 1], ["tide_potion", 10]],
			[["tank_small", 2], ["tank_large", 1], ["flag_red", 2], ["flag_blue", 2], ["flag_green", 2], ["flag_yellow", 2],
			["flag_purple", 2], ["flag_black", 2], ["white_flag", 2], ["royal_flag", 2], ["banner_crab", 1], ["banner_swarm", 1],
			["banner_goliath", 1], ["banner_voltwing", 1], ["banner_narwhal", 1], ["banner_colossus", 1], ["banner_seap", 1],
			["titanium_torch", 30], ["giant_tusk", 2], ["glass_block", 999], ["kiln", 1], ["loom", 1], ["anvil", 1],
			["blender", 1], ["kelp_rope", 99], ["kelp_fiber", 99], ["wood", 99], ["gold_bar", 40], ["titanium_bar", 40],
			["fish_juice", 20], ["biog", 60], ["shining_pearl", 10], ["glass_bottle", 10], ["oceans_bolt", 2],
			["verdant_shell", 30], ["iron_plate", 1], ["home_pearl", 1], ["reefrock", 200]], MID_WEAR)


## --start=aquarium (aquarium_test.bat): everything for catching fish and keeping them in tanks.
func _aquarium_kit() -> void:
	if Saves.active():
		return
	_test_kit([["kelp_net", 1], ["reinforced_net", 1], ["fish_food", 50], ["fishbowl", 3], ["tank_small", 3],
			["tank_medium", 3], ["tank_large", 2], ["titanium_hammer", 1], ["titanium_pickaxe", 1], ["sunken_bell", 2]],
			[["glass_block", 999], ["glass_block", 999], ["kiln", 1], ["blender", 1], ["anvil", 1], ["loom", 1],
			["fish_juice", 30], ["biog", 99], ["kelp_fiber", 99], ["kelp_rope", 99], ["titanium_bar", 40], ["chain", 40],
			["gold_bar", 40], ["wood", 99], ["reefrock", 300], ["titanium_torch", 30], ["titanium_spear", 1],
			["super_fish_juice", 10], ["home_pearl", 1]], MID_WEAR)


## --start=hermit (hermit_test.bat): Rocky Reef test world, two Giant Hermit Crabs on the sand nearby and a
## post-Goliath kit to fight them with.
func _hermit_start() -> void:
	if not Saves.active():
		_test_kit([["royal_lance", 1], ["shell_slam", 1], ["piston_fist", 1], ["icebreaker", 1], ["crystal_pulser", 1],
				["titanium_harpoon", 1], ["boltrain", 1], ["titanium_pickaxe", 1], ["fish_food", 20], ["reinforced_net", 1]],
				[["super_fish_juice", 20], ["dash_potion", 5], ["home_pearl", 1], ["titanium_torch", 20], ["reefrock", 200]],
				MID_WEAR)
		Game.tide_max = maxi(Game.tide_max, 30)
		Game.tide = float(Game.tide_top())
	var made := 0
	for dx in [110, -110, 160, -160, 210, -210, 260, -260]:
		if made >= 2:
			break
		var x: float = player.global_position.x + dx
		for dy in range(-40, 60, 4):
			var p := Vector2(x, player.global_position.y + dy)
			if not point_solid(p) and not point_solid(p + Vector2(18, 0)) and not point_solid(p - Vector2(18, 0)) \
					and point_solid(p + Vector2(0, 26)):
				spawn_creature(Game.creatures["giant_hermit"], p + Vector2(0, -2))
				made += 1
				break


## --start=weapons (weapons_test.bat): every melee / gun effect to try - all swords (slashes, the Ray
## Sweeper's rays), all spears (thrust streaks), the Kelp Lash whip, Crabarang, Piston Fist, Royal Lance
## and the guns, with ammo. Training dummies stand on the seabed to the right; WEAPON_FISH target
## fish are kept round you (the Ray Sweeper's rays only fire off creatures).
const WEAPON_FISH := ["tang", "seabass", "blenny"]
const WEAPON_FISH_N := 6
var _wf_t := 0.0


func _weapons_start() -> void:
	if Saves.active():
		return
	_test_kit([["ray_sweeper", 1], ["cutlass", 1], ["fish_skinner", 1], ["gold_trident", 1], ["iron_spike", 1],
			["kelp_lash", 1], ["crabarang", 1], ["turtle_launcher", 1], ["kelp_gun", 1], ["julium_gun", 1]],
			[["crystal_cutter", 1], ["crystal_saber", 1], ["coral_spear", 1], ["mini_trident", 1], ["crab_lance", 1],
			["julium_spear", 1], ["royal_lance", 1], ["piston_fist", 1], ["sand_launcher", 1], ["jaws_of_death", 1],
			["icecaster", 1], ["crystal_pulser", 1], ["soul_resonance", 1], ["icebreaker", 1], ["boltrain", 1],
			["seap_laser", 1], ["book_of_souls", 1], ["harpoon", 1], ["titanium_harpoon", 1], ["spiky_mace", 1],
			["shell_slam", 1], ["kelp_fiber", 999], ["sand_ball", 999], ["crystal_shot", 999], ["dummy", 4], ["large_dummy", 2], ["ultra_dummy", 1],
			["super_fish_juice", 20], ["home_pearl", 1]], MID_WEAR)
	Game.tide_max = 50                                  # the tidal weapons: a full Tidal Charge
	Game.tide = float(Game.tide_top())
	var base := Vector2i((player.global_position / TILE).floor())
	for dx in [7, 11, 15, 19]:                          # dummies on the floor to the right
		var c := Vector2i(base.x + dx, base.y - 6)
		while not solid.has(c + Vector2i(0, 1)) and c.y < base.y + 30:
			c.y += 1
		place_object(c, "dummy" if dx < 15 else "large_dummy", true)


func _weapons_tick(delta: float) -> void:
	_wf_t -= delta
	if _wf_t > 0.0 or not _built or not Game.boss.is_empty():
		return
	_wf_t = 2.0
	var near := 0
	for c in Game.live_creatures():
		if is_instance_valid(c) and c.has_meta("weapon_fish"):
			near += 1
	for i in WEAPON_FISH_N - near:
		var id: String = WEAPON_FISH[randi() % WEAPON_FISH.size()]
		if not Game.creatures.has(id):
			continue
		for tries in 12:
			var p: Vector2 = player.global_position + Vector2(randf_range(40, 140) * (1 if randf() < 0.7 else -1), randf_range(-50, 10))
			if not point_solid(p):
				var f = spawn_creature(Game.creatures[id], p)
				if f:
					f.set_meta("weapon_fish", true)
				break


## --start=autostack (autostack_test.bat): the balanced weapons, the Julium Pickaxe, doors, blocks
## and stacks to sort. Beside spawn: two chests placed "by you" (Autostack uses them; each already
## holds one kind of item) and, further off, one generated chest (Autostack ignores it).
func _autostack_kit() -> void:
	if Saves.active():
		return
	var bar := [["julium_pickaxe", 1], ["fish_skinner", 1], ["crab_lance", 1], ["crabarang", 1], ["harpoon", 1],
			["julium_mace", 1], ["kelp_lash", 1], ["icecaster", 1], ["sand_launcher", 1], ["wood_door", 10]]
	var bag := [["coral_door", 10], ["wood_chest", 10], ["coral_chest", 10], ["reefrock", 500], ["coral", 300],
			["sand", 400], ["wood", 300], ["sandstone", 200], ["iron_ore", 80], ["fish_guts", 60], ["sand", 200],
			["coral", 120], ["wood", 90], ["reefrock", 150], ["home_pearl", 1]]
	var all := bar + bag
	for i in Game.INV_SIZE:
		Game.inv[i] = null
		if i < all.size() and Game.items.has(all[i][0]):
			Game.inv[i] = {"id": all[i][0], "n": mini(int(all[i][1]), int(Game.items[all[i][0]].get("stack", 999)))}
	Game.equip["potion"] = {"id": "fish_juice", "n": 20}
	Game.equip["ammo1"] = {"id": "sand", "n": 200}
	Game.select(0)
	var pc := Vector2i((player.global_position / TILE).floor())
	var seeds := [[4, "wood_chest", [["sand", 1], ["wood", 1]], true], [-6, "coral_chest", [["reefrock", 1], ["coral", 1]], true],
			[14, "wood_chest", [["sand", 1], ["iron_ore", 1]], false]]
	for sd in seeds:
		for dx in [0, 1, -1, 2, -2, 3, -3]:
			var x: int = pc.x + int(sd[0]) + dx
			var y := pc.y
			while y < H - 1 and not solid.has(Vector2i(x, y + 1)):
				y += 1
			var at := Vector2i(x, y)
			if place_object(at, str(sd[1])):
				var o: Dictionary = objects[at]
				if sd[3]:
					o["placed"] = true
				else:
					o["name"] = "Generated (ignored)"
				for k in (sd[2] as Array).size():
					o.storage[k] = {"id": sd[2][k][0], "n": int(sd[2][k][1])}
				break
	Game.inventory_changed.emit()
	Game.stats_changed.emit()


## --start=volt_items (volt_items_test.bat): the Voltwing's spoils and the new spears to try -
## Ray Sweeper, Ocean's Boltshot, Julium Throwing Spears, Ray Wings worn, the Ray Saddle in the mount
## slot, a Ray Whistle to call the (stronger) Voltwing, Fish Juice and the julium kit's armour.
func _volt_items_kit() -> void:
	if Saves.active():
		return
	var bar := [["ray_sweeper", 1], ["boltrain", 1], ["julium_throw_spear", 99], ["julium_pickaxe", 1], ["ray_whistle", 3],
			["gold_spear", 30], ["fish_juice", 20], ["crab_meat", 6], ["oceans_bolt", 1], ["home_pearl", 1]]
	for i in Game.INV_SIZE:
		Game.inv[i] = null
		if i < bar.size() and Game.items.has(bar[i][0]):
			Game.inv[i] = {"id": bar[i][0], "n": mini(int(bar[i][1]), int(Game.items[bar[i][0]].get("stack", 999)))}
	for pair in [["julium_helmet", "head"], ["julium_chestplate", "body"], ["julium_tail", "legs"],
			["ray_wings", "acc1"], ["ray_mount", "mount"]]:
		if Game.items.has(pair[0]):
			Game.equip[pair[1]] = {"id": pair[0], "n": 1}
	Game.equip["potion"] = {"id": "fish_juice", "n": 20}
	Game.select(0)
	Game.inventory_changed.emit()
	Game.stats_changed.emit()


## --start=nest: the Dark Caverns kit + the Goliath kit (test worlds), beside the first grouper nest.
## --start=goliath: the same, and the clutch breaks at once (the Dark Goliath rises).
func _start_at_nest() -> void:
	_dark_kit()
	_goliath_kit()
	if nests.is_empty():
		print("no grouper nest in this world")
		return
	var n: Node2D = nests[0]
	player.position = n.global_position + Vector2(-60, -16)
	player.velocity = Vector2.ZERO
	_follow_camera()


## --start=spears (spear_test.bat): every thrust weapon, bonemeal, bones, kelp seeds and two
## training dummies in the hotbar (what was there goes to the bag), and kelp seedlings planted
## on the floor round spawn to try the bonemeal on. Test worlds only.
func _start_spears() -> void:
	if Saves.active():
		return
	var bar := [["gold_trident", 1], ["mini_trident", 1], ["iron_spike", 1], ["coral_spear", 1], ["crab_lance", 1],
			["bonemeal", 30], ["kelp_seed", 20], ["bone", 5], ["dummy", 2], ["coral_pickaxe", 1]]
	var moved: Array = []
	for i in bar.size():
		if Game.inv[i] != null:
			moved.append(Game.inv[i])
		Game.inv[i] = {"id": bar[i][0], "n": bar[i][1]}
	for it in moved:
		Game.add_item(str(it.id), int(it.n))
	Game.select(3)                                     # the Coral Spear
	Game.inventory_changed.emit()
	var px := int(player.position.x / TILE)
	var planted := 0
	for dx in [-3, 3, -5, 5, -7, 7, -9, 9, -11, 11, -13, 13]:
		var x: int = px + int(dx)
		if not in_world(Vector2i(x, 1)):
			continue
		for y in range(1, H - 1):
			var c := Vector2i(x, y)
			if solid.has(c + Vector2i.DOWN) and not solid.has(c):
				if farm.plant(c):
					planted += 1
				break
		if planted >= 6:
			break


## The Dark Caverns test kit (test worlds only): Crab Axe (selected), the julium tools and
## weapons, Inkscreens, the iron, Crabplate and Julium armour sets and King Crabnaut's spoils in
## the bag (nothing worn), julium / resonant / ink materials and a full tide bar.
func _dark_kit() -> void:
	if not Saves.active():                             # test worlds: the Dark Caverns gear in the hotbar
		var bar := [["crab_axe", 1], ["julium_pickaxe", 1], ["julium_spear", 1], ["julium_mace", 1],
				["crystal_pulser", 1], ["crystal_cutter", 1], ["crystal_saber", 1], ["inkscreen", 10],
				["julium_hammer", 1], ["julium_shovel", 1]]
		for i in Game.INV_SIZE:                        # a clean bag: everything in the kit fits
			Game.inv[i] = {"id": bar[i][0], "n": bar[i][1]} if i < bar.size() else null
		for pair in [["iron_helmet", 1], ["iron_chestplate", 1], ["iron_tail", 1],          # three armour sets to pick from
				["crabplate_helmet", 1], ["crabplate_chestpiece", 1], ["crabplate_legs", 1],
				["julium_helmet", 1], ["julium_chestplate", 1], ["julium_tail", 1],
				["crab_lance", 1], ["sand_launcher", 1], ["crabulet", 1], ["sand_ball", 300],   # King Crabnaut's spoils
				["julium_crystal", 40], ["julium_bar", 60], ["resonant_crystal", 4], ["ink_sack", 5],
				["sulphur_screen", 5], ["chain", 20]]:
			Game.add_item(pair[0], pair[1])
		for sl in ["head", "body", "legs"]:            # nothing worn: pick a set from the bag
			Game.equip[sl] = null
		Game.tide_max = Game.TIDE_CAP                  # a full tide bar for the Crystal Pulser
		Game.tide = float(Game.tide_max)
		Game.select(0)
		Game.inventory_changed.emit()
		Game.stats_changed.emit()


## --start=dark: begin in the Dark Caverns, on the spine near the middle of the world. Test
## worlds get the Dark Caverns kit: Crab Axe (selected), the julium tools and weapons, Inkscreens,
## the iron, Crabplate and Julium armour sets and King Crabnaut's spoils in the bag (nothing
## worn), julium / resonant / ink materials and a full tide bar.
func _start_in_dark() -> void:
	_dark_kit()
	for dx in range(0, 200):
		for sgn in [1, -1]:
			var x: int = W / 2 + dx * sgn
			if x < 2 or x > W - 3:
				continue
			for y in range(dark_top[x] + DARK_STRIP, H - 2):
				if not solid.has(Vector2i(x, y)) and not solid.has(Vector2i(x, y - 1)) and not solid.has(Vector2i(x, y - 2)) \
						and solid.has(Vector2i(x, y + 1)):
					player.position = Vector2(x * TILE + 4, (y - 1) * TILE)
					player.velocity = Vector2.ZERO
					_follow_camera()
					return


# =================================================================== shining pearls
## At night Shining Pearls (shining_pearl.gd) fall through the water: PEARLS_NIGHT a night over
## the full world (scaled down in the narrower test worlds), spread over what is left of the night,
## each on the first floor below the open water of a random column (under an ice shelf in the
## Arctic), never within PEARL_GAP tiles of a pearl that landed earlier the same night. A hit
## knocks one loose as an item; when night ends the rest fade (end_pearls). Saved: the pearls on
## the ground, the night's landing spots and count.
const PEARLS_NIGHT := 20
const PEARL_GAP := 6.0
var pearls: Array = []             # live shining_pearl.gd nodes
var _pearl_spots: Array = []       # this night's landing cells (Vector2)
var _pearl_n := 0                  # fallen this night
var _pearl_t := 5.0                # s to the next one
var _pearl_night := false
var _pearl_shot := ""              # --pearls=<prefix>: drop one by the player and photograph it


func _tick_pearls(delta: float) -> void:
	if not _built:
		return
	var night := Game.is_night()
	if night != _pearl_night:
		_pearl_night = night
		if night:
			_pearl_n = 0
			_pearl_spots.clear()
			_pearl_t = randf_range(5.0, 30.0)
		else:
			end_pearls()
	if not night:
		return
	var want := maxi(1, roundi(PEARLS_NIGHT * W / 1600.0))
	if _pearl_n >= want or _pearl_shot != "":
		return
	_pearl_t -= delta
	if _pearl_t > 0.0:
		return
	var m := fmod(Game.world_minutes, 1440.0)       # 1 game minute = 1 s
	var left := (360.0 - m) if m < 360.0 else (1800.0 - m)
	_pearl_t = randf_range(0.3, 1.7) * maxf(5.0, left - 20.0) / float(want - _pearl_n)
	drop_pearl()


## Drop a pearl on a random column (or column `at_x`, ignoring the gap). False if no spot was found.
func drop_pearl(at_x := -1) -> bool:
	for attempt in 16:
		var x := at_x if at_x >= 0 else randi_range(3, W - 4)
		if biome_at(x * TILE) == "arctic":
			continue                                  # ice shelves catch them: no pearls in Arctic Waters
		var f := _pearl_floor(x)
		if f.y < 0 or (x < surface.size() and f.y > surface[x] + PEARL_DEEP):
			continue                                  # would fall down a shaft: more than PEARL_DEEP under the seabed
		var cell := Vector2(x, f.y)
		var clear := true
		for sp in _pearl_spots:
			if cell.distance_to(sp) <= PEARL_GAP:
				clear = false
				break
		if not clear and at_x < 0:
			continue
		_pearl_spots.append(cell)
		_pearl_n += 1
		var to := Vector2(x * TILE + TILE / 2.0, f.y * TILE - 6.0)
		_add_pearl(Vector2(to.x, f.x * TILE - 24.0), to, false)
		return true
	return false


## Column x: (first open-water row, the floor row below it); (-1, -1) if there is none.
const PEARL_DEEP := 20     # rows under the column's seabed: a pearl landing deeper is never dropped


func _pearl_floor(x: int) -> Vector2i:
	var y := 0
	while y < H and solid.has(Vector2i(x, y)):      # an ice shelf / anything over the water
		y += 1
	var top := y
	while y < H and not solid.has(Vector2i(x, y)):
		y += 1
	if y >= H or y - top < 3:
		return Vector2i(-1, -1)
	return Vector2i(top, y)


func _add_pearl(from: Vector2, to: Vector2, landed: bool) -> Node2D:
	var p := Node2D.new()
	p.set_script(preload("res://scripts/shining_pearl.gd"))
	add_child(p)
	p.setup(self, from, to, landed)
	pearls.append(p)
	return p


## The hovering pearl under `at` within `reach` px of the player (a click with anything, even a
## pickaxe, knocks it loose: new characters have no weapon).
func pearl_at(at: Vector2, reach: float) -> Node2D:
	for p in pearls:
		if is_instance_valid(p) and p.state in ["land", "ground"] and p.global_position.distance_to(at) < 9.0 \
				and p.global_position.distance_to(player.global_position) < reach:
			return p
	return null


func pearl_gone(p: Node2D) -> void:
	pearls.erase(p)


## Night is over: every pearl still out there fades away.
func end_pearls() -> void:
	for p in pearls:
		if is_instance_valid(p):
			p.fade()
	pearls.clear()
	_pearl_spots.clear()
	_pearl_n = 0


func _pearls_reset() -> void:
	for p in pearls:
		if is_instance_valid(p):
			p.queue_free()
	pearls.clear()
	_pearl_spots.clear()
	_pearl_n = 0
	_pearl_night = Game.is_night()
	_pearl_t = randf_range(5.0, 30.0)


func _pearl_save() -> Dictionary:
	var on: Array = []
	for p in pearls:
		if is_instance_valid(p) and p.state in ["land", "ground"]:
			on.append(p.ground)
	return {"on": on, "spots": _pearl_spots.duplicate(), "n": _pearl_n} if Game.is_night() else {}


func _pearl_load(d: Dictionary) -> void:
	if d.is_empty() or not Game.is_night():
		return
	_pearl_n = int(d.get("n", 0))
	_pearl_spots = Array(d.get("spots", [])).duplicate()
	for g in d.get("on", []):
		_add_pearl(g, g, true)


var _pt_f := 0
var _pt_i := 0


## --pearls=<prefix>: Beginner Reef at 10 PM, 20 max tide. A pearl falls 6 tiles right of the
## player; shots: falling (0), the landing burst (1), hovering (2), knocked loose (3), tide spent
## by the Icecaster with the orbs refilling (4), after a Tidal Charm (5). Then quits.
func _pearl_test() -> void:
	_pt_f += 1
	if _pearl_shot == "-":
		_pearl_play()
		return
	var p: Node2D = pearls[0] if not pearls.is_empty() and is_instance_valid(pearls[0]) else null
	if _pt_f == 10:
		Game.world_minutes = 22.0 * 60.0
		Game.clock_frozen = true
		Game.tide_max = 20
		Game.tide = 20.0
		var px := int(player.global_position.x / TILE) + 6
		print("pearl dropped: ", drop_pearl(px), " floor=", _pearl_floor(px), " player=", player.global_position)
	elif _pt_i == 0 and p != null and p.state == "fall" and p.position.y > p.ground.y - 70.0:
		_pearl_snap(0)
	elif _pt_i == 1 and p != null and p.state == "land" and p.t > 0.12:
		_pearl_snap(1)
	elif _pt_i == 2 and p != null and p.state == "ground" and p.t > 1.3:
		_pearl_snap(2)
		print("pearl is a prop: ", p in targets())
		p.hurt(5.0, player.global_position)
		_pt_f = 1000
	elif _pt_i == 3 and _pt_f == 1030:
		_pearl_snap(3)
		Game.inv[0] = {"id": "icecaster", "n": 1}
		Game.select(0)
		Game.inventory_changed.emit()
		for i in 4:
			print("icecaster spend 3: ", Game.spend_tide(3.0), " tide=", Game.tide)
		_pt_f = 2000
	elif _pt_i == 4 and _pt_f == 2030:
		_pearl_snap(4)
		Game.tide = 2.0
		print("short (2 tide, cost 3): ", Game.spend_tide(3.0))
		Game.inv[1] = {"id": "tidal_charm", "n": 2}
		Game.use_item(Game.items.tidal_charm, {"kind": "inv", "key": 1})
		print("charm: max=", Game.tide_max, " tide=", Game.tide, " rate=", Game.tide_rate())
		_pt_f = 3000
	elif _pt_i == 5 and _pt_f == 3020:
		_pearl_snap(5)
		print("pearl test done")
		get_tree().quit()
	elif _pt_f == 900:
		print("pearl test timed out: state=", p.state if p else "none")
		get_tree().quit()


## --pearls / pearl_test.bat: the Beginner Reef at 10 PM with the Icecaster and 20 max tide; while
## it is night a pearl falls within 14 tiles of you (on screen) every 5 s, the first after 1 s
## (the 6-block gap holds between the pearls lying there; collected ones free their spot).
## \ skips to just before dawn, when the rest fade. Nothing is saved.
func _pearl_play() -> void:
	if _pt_f == 10:
		Game.world_minutes = 22.0 * 60.0
		Game.tide_max = 20
		Game.tide = 20.0
		var slot := 0                                  # the Icecaster in the hotbar (first free slot, else 1),
		for i in 10:                                   # selected
			if Game.inv[i] == null:
				slot = i
				break
		Game.inv[slot] = {"id": "icecaster", "n": 1}
		Game.select(slot)
		Game.inventory_changed.emit()
		Game.message("Pearl test: pearls fall beside you every 5 s. \\ skips to dawn.", Color(0.6, 0.85, 1.0))
		_pearl_t = 1.0
	if _pt_f < 10 or not Game.is_night():
		return
	_pearl_t -= get_process_delta_time()
	if _pearl_t > 0.0:
		return
	_pearl_t = 5.0
	_pearl_spots.clear()                       # (test only: collected pearls free their spot again)
	for pl in pearls:
		if is_instance_valid(pl):
			_pearl_spots.append(Vector2(floorf(pl.ground.x / TILE), floorf((pl.ground.y + 6.0) / TILE)))
	var px := int(player.global_position.x / TILE)
	for i in 10:
		var x := clampi(px + randi_range(-14, 14), 3, W - 4)       # on screen
		var f := _pearl_floor(x)
		if f.y < 0:
			continue
		var cell := Vector2(x, f.y)
		if _pearl_spots.any(func(sp): return cell.distance_to(sp) <= PEARL_GAP):
			continue
		drop_pearl(x)
		return


func _pearl_snap(i: int) -> void:
	_shot = _pearl_shot
	_snap(i)
	_shot = ""
	_pt_i = i + 1


func _snap(i: int) -> void:
	get_tree().root.get_texture().get_image().save_png("%s_%d.png" % [_shot, i])
	print("snap ", i, " player=", player.position, " life=", Game.life)


# =================================================================== arctic waters
## Arctic Waters: a frozen surface shelf across the whole top of the map with enormous
## icebergs hanging from it (jagged, rounded or overhanging keels; some hollow inside with
## an opening below; neighbours sometimes nearly touching or bridged into enclosed ice
## corridors) above a tall, empty water column and a flat pale silt seabed with frost-rock
## boulders and a few ice blocks resting on it.
func _generate_arctic(seed_: int) -> void:
	solid.clear()
	var n_hill := _noise(seed_, 0.018)
	var n_bump := _noise(seed_ + 1, 0.1)
	var n_raise := _noise(seed_ + 2, 0.009)
	var n_cave := _noise(seed_ + 3, 0.05)
	n_cave.fractal_octaves = 2
	var n_band := _noise(seed_ + 4, 0.09)
	_n_cluster = _noise(seed_ + 8, 0.07)
	_n_kelp = _noise(seed_ + 9, 0.045)
	var cx := W / 2
	var floor0 := S0 + 6                                  # deeper seabed: a tall water column under the ice
	var sea := PackedInt32Array()
	sea.resize(W)
	surface.resize(W)
	for x in W:
		var h := floor0 + n_hill.get_noise_1d(x) * 3.0 + n_bump.get_noise_1d(x) * 0.8
		var r := n_raise.get_noise_1d(x)
		if r > 0.3:
			h -= (r - 0.3) * 16.0                         # the odd raised, uneven stretch
		if absf(x - cx) < 10:
			h = floor0
		sea[x] = int(round(h))
		surface[x] = sea[x]
	for x in W:
		for y in range(sea[x], H):
			var depth := y - sea[x]
			solid[Vector2i(x, y)] = Mat.SILT if depth < 5 else (Mat.FROSTROCK if depth < 46 else Mat.CAVE)
	if sea_extra() > 0:
		_arctic_ice(seed_, cx, sea, n_band)          # the taller sea: a broken 2-block sheet + a few icebergs
	else:
		_arctic_ice_old(cx, sea, n_bump, n_band)    # worlds saved before it keep their solid shelf
	# --- seabed: frost-rock boulders and a few ice blocks resting on the silt
	for x2 in W:                                          # frozen crust: icy patches along the silt
		if absf(x2 - cx) > 8 and n_band.get_noise_1d(x2 * 1.7) > 0.28:
			solid[Vector2i(x2, sea[x2])] = Mat.ICE
			if n_band.get_noise_1d(x2 * 1.7 + 40.0) > 0.4:
				solid[Vector2i(x2, sea[x2] + 1)] = Mat.ICE
	for i in 28:
		var bx := rng.randi_range(4, W - 5)
		if absf(bx - cx) < 12:
			continue
		var rx := rng.randf_range(1.2, 3.6)
		_blob(bx, sea[bx] - rx * 0.3, rx, rx * rng.randf_range(0.55, 0.8), Mat.FROSTROCK)
	for i in 18:
		var bx := rng.randi_range(4, W - 5)
		if absf(bx - cx) < 12:
			continue
		var rx := rng.randf_range(1.4, 4.2)
		var ry := rx * rng.randf_range(0.6, 1.1)
		_blob(bx, sea[bx] - ry * 0.5, rx, ry, Mat.ICE if rng.randf() < 0.75 else Mat.BLUEICE)
	# surface = top of the seabed in each column (scan down from just above the floor)
	for xx in W:
		surface[xx] = sea[xx]
		for y in range(sea[xx] - 8, sea[xx] + 1):
			if solid.has(Vector2i(xx, y)):
				surface[xx] = y
				break
	for p in solid.keys():                                # a few deep caves under the seabed
		if p.y > sea[p.x]:
			var depth: int = p.y - sea[p.x]
			if depth > 16 and depth < CAVE_TOP and n_cave.get_noise_2d(p.x, p.y) > 0.42 - depth * 0.002:
				solid.erase(p)
	# ceiling line: first open row above the seabed going up
	ceil_y.resize(W)
	for xx in W:
		var y := surface[xx] - 1
		while y > 0 and not solid.has(Vector2i(xx, y - 1)):
			y -= 1
		ceil_y[xx] = y
	wall.clear()
	for xx in W:
		for y in range(sea[xx] + 3, H):
			var depth := y - sea[xx]
			wall[Vector2i(xx, y)] = Mat.SILT if depth < 6 else (Mat.FROSTROCK if depth < 46 else Mat.CAVE)
	for p in _ice_walls:
		if not solid.has(p):
			wall[p] = Mat.ICE
	for y in range(-1, H + 1):
		solid[Vector2i(-1, y)] = Mat.CAVE
		solid[Vector2i(W, y)] = Mat.CAVE
	for xx in range(-1, W + 1):
		solid[Vector2i(xx, H)] = Mat.CAVE
		solid[Vector2i(xx, -1)] = Mat.ICE


## One iceberg keel hanging from the shelf. kind 0 jagged (faceted, stepped, broken teeth),
## 1 rounded (smooth bulb), 2 overhang (narrow neck, wide belly you can swim under).
## Glacial blue-ice bands run through the core; hollow ones get a chamber with a way in.

## The old Arctic top (worlds saved before the taller sea): a solid shelf 2-4 rows thick right across,
## icebergs close together with ice bridges.
func _arctic_ice_old(cx: int, sea: PackedInt32Array, n_bump: FastNoiseLite, n_band: FastNoiseLite) -> void:
	# --- the frozen surface shelf
	for x in W:
		var shelf := 3 + int(round(n_bump.get_noise_1d(x * 0.5) * 1.5))
		for y in range(0, shelf):
			solid[Vector2i(x, y)] = Mat.ICE
	# --- icebergs
	var x := rng.randi_range(2, 14)
	var prev_end := -100
	var prev_depth := 0
	while x < W - 8:
		var kind := rng.randi() % 3
		var w := rng.randi_range(10, 40)
		var r := rng.randf()
		if r < 0.12:
			kind = 3                                       # broad flat slab
			w = rng.randi_range(30, 56)
		elif r < 0.27:
			kind = 4                                       # narrow spire reaching deep
			w = rng.randi_range(5, 9)
		var mid := x + w / 2
		var lowest := 999
		for xx in range(maxi(0, x - 2), mini(W, x + w + 2)):
			lowest = mini(lowest, sea[xx])
		var depth := mini(rng.randi_range(20, 62), lowest - 16)
		if kind == 3:
			depth = rng.randi_range(14, 26)
		elif kind == 4:
			depth = lowest - rng.randi_range(12, 22)
		if absf(mid - cx) < w / 2 + 12:
			depth = mini(depth, rng.randi_range(6, 11))   # open water above the spawn
		var hollow := kind < 3 and w >= 24 and depth >= 30 and rng.randf() < 0.65
		_iceberg(mid, w, depth, kind, hollow, n_band)
		if x - prev_end <= 5 and prev_end > 0 and rng.randf() < 0.55:
			var by := mini(depth, prev_depth) * rng.randf_range(0.35, 0.6)   # ice bridge: an enclosed corridor above it
			for xx in range(prev_end - 3, x + 4):
				for yy in range(int(by), int(by) + rng.randi_range(2, 3)):
					solid[Vector2i(xx, yy)] = Mat.ICE
		prev_end = x + w
		prev_depth = depth
		var g := rng.randf()                               # mostly close together; now and then a big open gap
		x += w + (rng.randi_range(2, 4) if g < 0.35 else (rng.randi_range(5, 12) if g < 0.85 else rng.randi_range(18, 30)))


## The Arctic top: ICE_COVER of the width under a 2-block sheet (gaps ICE_GAP_MIN+ wide, ice runs
## ICE_RUN_MIN+), open over spawn, and one medium iceberg every ICE_BERG_GAP blocks hanging from the sheet.
const ICE_COVER := 0.7
const ICE_GAP_MIN := 3
const ICE_RUN_MIN := 4
const ICE_BERG_GAP := [40, 60]


func _ice_sheet(vals: Array, cut: float, bergs: Array, cx: int) -> Array:
	var ice: Array = []
	for x in W:
		ice.append(float(vals[x]) >= cut and absi(x - cx) > 5)
	for bx in bergs:                                   # every iceberg hangs from the sheet
		for k in range(bx - 9, bx + 10):
			if k >= 0 and k < W and absi(k - cx) > 5:
				ice[k] = true
	for pass_ in 2:                                    # no slivers: short gaps close, short runs open
		var x := 0
		while x < W:
			var e := x
			while e < W and ice[e] == ice[x]:
				e += 1
			if (not ice[x] and e - x < ICE_GAP_MIN and x > 0 and e < W) or (ice[x] and e - x < ICE_RUN_MIN):
				for k in range(x, e):
					ice[k] = not ice[k]
			x = e
	return ice


func _arctic_ice(seed_: int, cx: int, sea: PackedInt32Array, n_band: FastNoiseLite) -> void:
	var n_gap := _noise(seed_ + 91, 0.045)
	var n_lump := _noise(seed_ + 92, 0.2)
	var x0 := rng.randi_range(14, 30)
	var bergs: Array = []
	while x0 < W - 10:
		if absi(x0 - cx) > 14:
			bergs.append(x0)
		x0 += rng.randi_range(ICE_BERG_GAP[0], ICE_BERG_GAP[1])
	var vals: Array = []
	for x in W:
		vals.append(n_gap.get_noise_1d(x))
	var sorted := vals.duplicate()
	sorted.sort()
	var ice: Array = []
	var q := 1.0 - ICE_COVER
	while q < 0.8:                                     # raise the gap share until the finished sheet is ~ICE_COVER
		ice = _ice_sheet(vals, float(sorted[int(W * q)]), bergs, cx)
		if float(ice.count(true)) / W <= ICE_COVER + 0.015:
			break
		q += 0.01
	for x in W:
		if not ice[x]:
			continue
		for y in 2:
			solid[Vector2i(x, y)] = Mat.ICE
		if n_lump.get_noise_1d(x) > 0.45:
			solid[Vector2i(x, 2)] = Mat.ICE            # the odd lump under the sheet
	for bx in bergs:
		var r := rng.randf()
		var kind := rng.randi() % 3
		var w := rng.randi_range(8, 16)
		var depth := rng.randi_range(14, 24)
		if r < 0.3:
			kind = 3                                   # broad flat slab
			w = rng.randi_range(14, 24)
			depth = rng.randi_range(7, 11)
		elif r < 0.42:
			kind = 4                                   # the odd deep spire
			w = rng.randi_range(4, 7)
			depth = rng.randi_range(14, 20)
		var lowest := 999
		for xx in range(maxi(0, bx - w / 2 - 2), mini(W, bx + w / 2 + 2)):
			lowest = mini(lowest, sea[xx])
		depth = mini(depth, lowest - 16)
		_iceberg(bx, w, depth, kind, false, n_band)


func _iceberg(cx: int, w: int, depth: int, kind: int, hollow: bool, n_band: FastNoiseLite) -> void:
	var knots: Array = []
	for i in 8:
		knots.append(rng.randf_range(0.7, 1.15))
	var ph := rng.randf() * TAU
	var lean := rng.randf_range(-0.12, 0.12)
	var halves := PackedFloat32Array()
	for y in depth:
		var t := float(y) / depth
		var half: float
		match kind:
			1:
				half = w * 0.5 * sqrt(maxf(0.0, 1.0 - pow(t, 2.2)))
			2:
				half = w * 0.5 * (0.55 + 0.6 * sin(minf(1.0, t * 1.3) * PI * 0.8)) * sqrt(maxf(0.0, 1.0 - pow(t, 3.0)))
			3:
				half = w * 0.5 * pow(maxf(0.0, 1.0 - pow(t, 3.0)), 0.5) * (knots[y % 7] * 0.15 + 0.88)
			4:
				half = maxf(0.6, w * 0.5 * pow(1.0 - t, 0.6) + (0.6 if y % 5 < 2 else 0.0))
			_:
				var k := t * 7.0
				var i := mini(6, int(k))
				var f: float = lerpf(knots[i], knots[i + 1], k - i)
				half = w * 0.5 * pow(1.0 - t, 0.75) * f
				if y % 3 == 0:
					half += rng.randf_range(-0.8, 0.8)
		halves.append(half)
		var c := cx + sin(t * 2.4 + ph) * w * 0.07 + y * lean
		for xx in range(int(round(c - half)), int(round(c + half)) + 1):
			if xx < 0 or xx >= W:
				continue
			var p := Vector2i(xx, y)
			var inner := absf(xx - c) < half - 3.0 and y > 3
			solid[p] = Mat.BLUEICE if inner and n_band.get_noise_2d(xx * 0.6, y * 1.6) > 0.15 else Mat.ICE
	if kind == 0:                                         # broken icicle-teeth along the keel
		for i in rng.randi_range(1, 3):
			var y0 := int(depth * rng.randf_range(0.45, 0.85))
			var tx := cx + int(rng.randf_range(-0.5, 0.5) * halves[y0]) + int(y0 * lean)
			for k in rng.randi_range(3, 7):
				solid[Vector2i(tx, y0 + k)] = Mat.ICE
				if k < 2:
					solid[Vector2i(tx + 1, y0 + k)] = Mat.ICE
	if not hollow:
		return
	# --- a chamber inside, entered from below (or from the side)
	var cy := int(depth * rng.randf_range(0.38, 0.5))
	var rx := halves[cy] * 0.62
	var ry := depth * 0.24
	var ccx := cx + cy * lean
	for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
		for xx in range(int(ccx - rx) - 1, int(ccx + rx) + 2):
			var d := pow((xx - ccx) / rx, 2) + pow((y - cy) / ry, 2)
			if d <= 1.0 + rng.randf_range(-0.08, 0.05) and y > 4:
				solid.erase(Vector2i(xx, y))
				_ice_walls.append(Vector2i(xx, y))
	var side := rng.randf() < 0.35
	var p := Vector2(ccx + rng.randf_range(-rx * 0.4, rx * 0.4), cy + ry * 0.6)
	var dir := Vector2(1.0 if rng.randf() < 0.5 else -1.0, 0.35) if side else Vector2(rng.randf_range(-0.3, 0.3), 1)
	for i in depth:                                      # tunnel 3-4 wide out to open water
		for oy in range(-2, 2):
			for ox in range(-2, 2):
				var q := Vector2i(p) + Vector2i(ox, oy)
				if q.y > 4 and solid.has(q):
					solid.erase(q)
					_ice_walls.append(q)
		p += dir.normalized()
		if p.y >= depth + 2 or absf(p.x - cx) > halves[clampi(int(p.y), 0, depth - 1)] + 3:
			break


## Arctic floor and ceiling dressing. Deliberately sparse: frost stones, a lone sea pen or
## brittle star, ice crystals, frozen rubble; icicles hanging from the ice, and slow showers
## of ice chips from the lowest keels.
func _decorate_arctic() -> void:
	var cx := W / 2
	var used := {}
	var tips: Array = []
	for y in range(1, H):
		for x in range(1, W - 1):
			var p := Vector2i(x, y)
			if solid.get(p, -1) in ICY and not solid.has(p + Vector2i.DOWN) and not solid.has(p + Vector2i(0, 2)) \
					and y < surface[x] - 4:
				if y >= 4 and rng.randf() < 0.32:
					var list: Array = decor_defs["icicle"]
					_register(p, _place_hanging(list[rng.randi() % list.size()], p))
				if y > ceil_y[x] - 2 and y > 8:
					tips.append(p)
				continue
			if used.has(p) or not _floor(p) or absf(x - cx) < 3:
				continue
			var cave := y > surface[x] + 3
			var r := rng.randf()
			var kind := ""
			if cave:
				kind = "ice_spike" if r < 0.08 else ""
			else:                                       # icy litter: debris, crystals, the odd living thing
				kind = "arctic_floor" if r < 0.07 else ("ice_spike" if r < 0.13 else ("ice_debris" if r < 0.31 else ""))
				if kind == "" and rng.randf() < 0.23:
					_place_rubble(p, used)
					continue
			if kind == "":
				continue
			var list: Array = decor_defs[kind]
			var d: Dictionary = _kelp_variety(list[rng.randi() % list.size()], p)
			used[p] = true
			_register(p, _place(d, p, cave))
	tips.sort_custom(func(a, b): return a.y > b.y)       # the deepest keel points shed ice chips
	var chip := load("res://assets/fx/ice_bit.png")
	var done := {}
	for t in tips:
		if done.size() >= 14:
			break
		if done.has(t.x / 6):
			continue
		done[t.x / 6] = true
		var e := CPUParticles2D.new()
		e.texture = chip
		e.amount = 3
		e.lifetime = 16.0
		e.preprocess = 16.0
		e.randomness = 0.9
		e.position = Vector2(t.x * TILE + 4, (t.y + 1) * TILE)
		e.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		e.emission_rect_extents = Vector2(6, 1)
		e.direction = Vector2.DOWN
		e.spread = 20.0
		e.initial_velocity_min = 1.0
		e.initial_velocity_max = 4.0
		e.gravity = Vector2(0, 2.0)
		e.angular_velocity_min = -60.0
		e.angular_velocity_max = 60.0
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 0))
		fade.set_color(1, Color(1, 1, 1, 0))
		fade.add_point(0.1, Color(1, 1, 1, 0.95))
		fade.add_point(0.8, Color(1, 1, 1, 0.6))
		e.color_ramp = fade
		decor_back.add_child(e)
	_place_ice_beams()


## A sprite hanging from the underside of solid cell p (its top edge against the ice).
func _place_hanging(d: Dictionary, p: Vector2i) -> Array:
	var s := Sprite2D.new()
	s.texture = d.tex
	s.centered = false
	s.position = Vector2(p.x * TILE + TILE / 2 - int(d.w) / 2, (p.y + 1) * TILE - 1)
	decor_back.add_child(s)
	if d.glow and d.kind == "dark_hang":
		s.set_meta("drop2", "biog")                   # Dark Caverns: glowing vines / pods drop biog like glow plants
	var nodes: Array = [s]
	if d.glow:
		var g := Sprite2D.new()
		g.texture = d.glow_tex
		g.centered = false
		g.position = s.position
		g.material = _sway_mat(0.0, true)
		glow_layer.add_child(g)
		nodes.append(g)
	return nodes


## Light shafts through the gaps between icebergs: where the shelf is all that's overhead
## for a stretch, a slanted additive beam falls into the dark water and slowly breathes.
func _place_ice_beams() -> void:
	var tex := load("res://assets/fx/beam.png")
	var run := 0
	for x in range(1, W):
		var open := ceil_y[x] <= 6
		if open:
			run += 1
		if (not open or x == W - 1) and run >= 4:
			var mx := x - run / 2
			if rng.randf() < 0.75:
				var b := Sprite2D.new()
				b.texture = tex
				var top := float(ceil_y[mx]) * TILE
				var bottom := float(surface[mx]) * TILE * rng.randf_range(0.55, 0.85)
				b.scale = Vector2(clampf(run * 0.25, 1.0, 3.0), (bottom - top) / float(tex.get_height()))
				b.position = Vector2(mx * TILE + 4, (top + bottom) / 2.0)
				b.skew = rng.randf_range(-0.25, 0.25)
				var bm := CanvasItemMaterial.new()
				bm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
				b.material = bm
				b.modulate = Color(0.55, 0.8, 1.0, 0.5)
				glow_layer.add_child(b)
				_beams.append({"node": b, "ph": rng.randf() * TAU, "sp": rng.randf_range(0.25, 0.5)})
		if not open:
			run = 0


## Per-frame arctic atmosphere: breathing light beams and the occasional colossal whale
## silhouette gliding through the far parallax layer.
func _arctic_tick(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for b in _beams:
		if is_instance_valid(b.node):
			b.node.modulate.a = 0.3 + 0.22 * sin(t * b.sp + b.ph) + 0.06 * sin(t * 1.7 + b.ph * 3.0)
	var c := cam.get_screen_center_position()
	if _whale == null or not is_instance_valid(_whale):
		_whale_t -= delta
		if _whale_t > 0.0 or _layers.is_empty():
			return
		_whale = Sprite2D.new()
		_whale.texture = load("res://assets/bg/arctic_whale.png")
		var dir := 1.0 if rng.randf() < 0.5 else -1.0
		_whale.flip_h = dir < 0.0
		_whale.set_meta("dir", dir)
		_whale.set_meta("y", rng.randf_range(-30.0, 30.0))
		_whale.modulate.a = 0.0
		parallax_root.add_child(_whale)
		parallax_root.move_child(_whale, _far_n)               # between the far and mid layers
		_whale_x = -260.0 if dir > 0.0 else 260.0         # screen-space offset from centre
		return
	var dir: float = _whale.get_meta("dir")
	_whale_x += dir * 5.0 * delta
	_whale.position = Vector2(c.x + _whale_x, c.y - 10.0 + float(_whale.get_meta("y")) + sin(t * 0.2) * 4.0).round()
	_whale.rotation = sin(t * 0.35) * 0.03
	var edge := 1.0 - clampf((absf(_whale_x) - 150.0) / 110.0, 0.0, 1.0)
	_whale.modulate.a = 0.6 * edge
	if absf(_whale_x) > 262.0:
		_whale.queue_free()
		_whale = null
		_whale_t = rng.randf_range(55.0, 110.0)


## Arctic habitats: depth bands between the ice ceiling and the seabed of a column.
func _arctic_point(h: String) -> Vector2:
	var x := _ox + rng.randi_range(6, CW - 7)
	var top := ceil_y[x]
	var bot := surface[x]
	if bot - top < 8:
		return Vector2.INF
	var y: int
	match h:
		"under_ice": y = top + rng.randi_range(2, 6)
		"open_mid": y = int(lerpf(top, bot, rng.randf_range(0.35, 0.65)))
		"deep_open": y = int(lerpf(top, bot, rng.randf_range(0.55, 0.8)))
		"mid": y = int(lerpf(top, bot, rng.randf_range(0.3, 0.7)))
		"floor": y = bot - 3
		_: y = int(lerpf(top, bot, rng.randf_range(0.12, 0.85)))
	var p := Vector2(x * TILE + 4, y * TILE + 4)
	if not box_free(p, Vector2(12, 6)) or not box_free(p + Vector2(20, 0), Vector2(6, 6)) \
			or not box_free(p - Vector2(20, 0), Vector2(6, 6)):
		return Vector2.INF
	return p


# =================================================================== the wrecks
## The Wrecks (shipwreck graveyard): an old grey-beige seabed with rocky stretches, darker
## sediment patches and half-buried stones, and the defining feature - enormous wooden ships
## stamped in from a side-view model (_ship_cell). Each ship is buried keel-first, sometimes
## tilted, listing on its side, split in two, or stripped to keel and ribs. Inside: a sand-filled
## hold, a lower and a main deck with hatches and a collapsed section, bulkheads with doorways,
## a stern castle cabin, gun ports; outside: broken masts with yards, rails, a bowsprit, breaches
## through the hull (ways in) and gaps that show the water behind. Smaller wreckage lies between:
## platforms on posts, curved hull sections, beams jutting from the sand, fallen masts.
const SH_NONE := -1               # _ship_cell results below 0 (>= 0 = a Mat)
const SH_AIR := -2                # inside the hull: open, with a hull back wall
const SH_PORT := -3               # inside the hull but the wall is gone (gun port / gap: water shows)
const SH_HOLE := -4               # breach: shell and wall both gone


func _generate_wrecks(seed_: int) -> void:
	solid.clear()
	wall.clear()
	var n_hill := _noise(seed_, 0.016)
	var n_bump := _noise(seed_ + 1, 0.11)
	var n_cave := _noise(seed_ + 2, 0.05)
	n_cave.fractal_octaves = 2
	var n_mat := _noise(seed_ + 3, 0.045)
	_n_cluster = _noise(seed_ + 8, 0.07)
	_n_kelp = _noise(seed_ + 9, 0.045)
	var cx := W / 2
	var floor0 := S0 + 4
	surface.resize(W)
	for x in W:
		var h := floor0 + n_hill.get_noise_1d(x) * 4.5 + n_bump.get_noise_1d(x) * 1.2
		if absf(x - cx) < 10:
			h = floor0
		surface[x] = int(round(h))
	for x in W:
		var m := n_mat.get_noise_1d(x)
		for y in range(surface[x], H):
			var depth := y - surface[x]
			var mat: int = Mat.HARDSAND if depth < 13 else (Mat.GRAVEROCK if depth < 46 else Mat.CAVE)
			if depth < 4:
				mat = Mat.WRECKSAND
				if absf(x - cx) > 12 and m > 0.42:
					mat = Mat.GRAVEROCK                        # rocky stretch
				elif absf(x - cx) > 12 and m > 0.3 and depth < 2:
					mat = Mat.HARDSAND                         # darker sediment patch
			solid[Vector2i(x, y)] = mat
		for y in range(surface[x] + 3, H):
			var depth := y - surface[x]
			wall[Vector2i(x, y)] = Mat.WRECKSAND if depth < 6 else (Mat.HARDSAND if depth < 14 else (Mat.GRAVEROCK if depth < 46 else Mat.CAVE))
	for i in 34:                                              # stones, many half-buried
		var bx := rng.randi_range(4, W - 5)
		if absf(bx - cx) < 12:
			continue
		var rx := rng.randf_range(1.1, 3.6)
		_blob(bx, surface[bx] - rx * rng.randf_range(-0.1, 0.45), rx, rx * rng.randf_range(0.5, 0.8), Mat.GRAVEROCK)
	var seabed := surface.duplicate()
	_place_wrecks(seabed)
	_wood_top.resize(W)
	for x in W:                                               # seabed line ignores the wreck timber
		_wood_top[x] = H
		var found := false
		for y in range(0, H):
			var m: int = solid.get(Vector2i(x, y), -1)
			if m in WOOD:
				_wood_top[x] = mini(_wood_top[x], y)
			elif m >= 0 and y >= seabed[x] - 8 and not found:
				surface[x] = y
				found = true
	for p in solid.keys():                                    # a few deep caves
		var depth: int = p.y - surface[p.x]
		if depth > 16 and depth < CAVE_TOP and not solid[p] in WOOD and n_cave.get_noise_2d(p.x, p.y) > 0.42 - depth * 0.002:
			solid.erase(p)
	for y in range(-1, H + 1):
		solid[Vector2i(-1, y)] = Mat.CAVE
		solid[Vector2i(W, y)] = Mat.CAVE
	for x in range(-1, W + 1):
		solid[Vector2i(x, H)] = Mat.CAVE
		solid[Vector2i(x, -1)] = Mat.CAVE


## Big wrecks across the map (never over the spawn clearing), smaller wreckage between them.
func _place_wrecks(seabed: PackedInt32Array) -> void:
	var cx := W / 2
	var kinds := ["galleon", "broken", "ribs", "listing", "galleon", "broken"]
	for i in range(kinds.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = kinds[i]
		kinds[i] = kinds[j]
		kinds[j] = tmp
	var x := rng.randi_range(5, 10)
	var k := 0
	var last_end := 3
	var gaps: Array = []
	while true:
		var kind: String = kinds[k % kinds.size()]
		var L := rng.randi_range(30, 40) if kind == "ribs" else rng.randi_range(42, 56)
		var span := L + (12 if kind == "broken" else 6)
		if x < cx + 14 and x + span > cx - 14:
			x = cx + 14 + rng.randi_range(0, 3)
			continue
		if x + span > W - 4:
			break
		gaps.append([last_end, x - 2])
		_wreck(kind, x + 3, L, seabed)
		last_end = x + span
		x += span + rng.randi_range(9, 20)
		k += 1
	gaps.append([last_end, W - 3])
	for g in gaps:
		_wreckage(int(g[0]), int(g[1]), seabed)


func _wreck(kind: String, x0: int, L: int, seabed: PackedInt32Array) -> void:
	var D := rng.randi_range(13, 15) if kind != "ribs" else 11
	var lower := D - 6
	var s := {"L": float(L), "D": float(D), "kind": kind, "f": 1.0 if rng.randf() < 0.5 else -1.0,
		"castle": 6.0 if kind != "ribs" else 0.0, "castle_t": rng.randf_range(0.2, 0.26), "lower": float(lower),
		"noise": _noise(rng.randi(), 0.35), "rib_off": rng.randf() * 4.0, "ports": kind != "ribs",
		"bowsprit": rng.randf_range(7.0, 12.0) if rng.randf() < 0.75 else 0.0, "bow_a": rng.randf_range(0.25, 0.5),
		"hatches": [], "lower_gaps": [], "bulk": [], "masts": [], "holes": [], "collapse": [], "ulo": -99.0, "uhi": 999.0,
		"cut_lo": false, "cut_hi": false}
	var bury := D - 11 if kind != "ribs" else 2
	for i in 2:                                               # hatches in the main deck
		var u := L * rng.randf_range(0.3, 0.7)
		s.hatches.append([u, u + rng.randf_range(3.0, 4.5)])
	if rng.randf() < 0.6:                                     # a collapsed stretch: boards slope into the hold
		var u := L * rng.randf_range(0.32, 0.6)
		s.collapse = [u, u + rng.randf_range(7.0, 10.0)]
		s.hatches.append(s.collapse)
	for i in 2:
		var u := L * rng.randf_range(0.25, 0.75)
		s.lower_gaps.append([u, u + 4.5])
	s.bulk.append(L * rng.randf_range(0.4, 0.46))
	if rng.randf() < 0.5:
		s.bulk.append(L * rng.randf_range(0.62, 0.68))
	var mast_max := 0.0
	for i in 3:                                               # masts: mostly snapped, yards askew
		if kind == "ribs" or rng.randf() < 0.15:
			continue
		var full := D + rng.randi_range(18, 30) + (6 if i == 1 else 0)
		var broken := rng.randf() < 0.65
		var top := D + (full - D) * (rng.randf_range(0.3, 0.75) if broken else 1.0)
		var yards := []
		for kk in [0.5, 0.8]:
			var yv: float = D + (full - D) * kk
			if yv < top - 1.5:
				yards.append({"v": yv, "half": rng.randf_range(3.5, 7.0) * (1.25 if i == 1 else 1.0),
					"slope": 0.0 if rng.randf() < 0.55 else rng.randf_range(-0.7, 0.7)})
		s.masts.append({"u": L * [0.3, 0.52, 0.76][i], "w": 2.0 if i == 1 else 1.0, "top": top, "yards": yards})
		mast_max = maxf(mast_max, top - D)
	# breaches (shell + wall gone: ways in) and gaps (wall only: the water shows through)
	s.holes.append([L * rng.randf_range(0.84, 0.9), D * 0.32 + bury * 0.5, 3.0, 3.2, false])
	s.holes.append([rng.randf_range(0.5, 2.0), D + 2.5, 2.2, 2.6, false])
	for i in rng.randi_range(1, 2):
		s.holes.append([L * rng.randf_range(0.3, 0.75), D - rng.randf_range(0.0, 1.5), rng.randf_range(2.0, 3.5), rng.randf_range(2.0, 3.0), false])
	for i in rng.randi_range(2, 3):
		s.holes.append([L * rng.randf_range(0.2, 0.8), rng.randf_range(lower - 2.0, D - 2.0), rng.randf_range(2.0, 4.5), rng.randf_range(1.5, 3.0), true])
	s["vmax"] = D + 7.0 + mast_max + 2.0
	var info := {"kind": kind, "interior": [], "rect": Rect2i(), "big": kind != "ribs"}
	var sand_y := 0
	for xx in range(x0, mini(W, x0 + L)):
		sand_y += seabed[xx]
	sand_y = sand_y / L + rng.randi_range(-1, 0)
	var f: float = s.f
	match kind:
		"broken":                                             # split in two, halves sagging into the gap
			var uc := L * rng.randf_range(0.42, 0.56)
			var gap := rng.randf_range(7.0, 11.0)
			var a1 := rng.randf_range(0.05, 0.14)
			var a2 := rng.randf_range(0.04, 0.12)
			var stern_x := x0 + uc * 0.5
			var bow_x := x0 + uc + gap + (L - uc) * 0.5
			if f < 0.0:
				stern_x = x0 + gap + (L - uc) + uc * 0.5
				bow_x = x0 + (L - uc) * 0.5
			var s1 := s.duplicate()
			s1.uhi = uc
			s1.cut_hi = true
			_stamp_ship(s1, Vector2(stern_x, sand_y + bury + 1.5), -a1, sand_y, info, seabed, 0.0, uc)
			var s2 := s.duplicate()
			s2.ulo = uc
			s2.cut_lo = true
			_stamp_ship(s2, Vector2(bow_x, sand_y + bury + 1.0), a2, sand_y, info, seabed, uc, float(L))
		"listing":                                            # heeled over steeply, one end driven deep
			var a := rng.randf_range(0.26, 0.38) * (1.0 if rng.randf() < 0.5 else -1.0)
			_stamp_ship(s, Vector2(x0 + L * 0.5, sand_y + bury + 1), a, sand_y, info, seabed, 0.0, float(L))
		_:
			var a := rng.randf_range(-0.05, 0.05)
			_stamp_ship(s, Vector2(x0 + L * 0.5, sand_y + bury), a, sand_y, info, seabed, 0.0, float(L))
	wrecks.append(info)


## Rasterise part [u0, u1] of a ship. O = world tile point of the keel at the part's centre,
## a = tilt (+ = bow up). Every world cell is mapped back into ship space (u along the keel
## toward the bow, v up from the keel), so tilted ships have no holes.
func _stamp_ship(s: Dictionary, O: Vector2, a: float, sand_y: int, info: Dictionary, seabed: PackedInt32Array, u0: float, u1: float) -> void:
	var f: float = s.f
	var F := Vector2(f * cos(a), -sin(a))
	var U := Vector2(-f * sin(a), -cos(a))
	var pu := (u0 + u1) * 0.5
	var vmax: float = s.vmax
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for cu in [u0 - 3.0, u1 + 3.0 + float(s.bowsprit)]:
		for cv in [-2.0, vmax]:
			var q: Vector2 = O + F * (cu - pu) + U * cv
			lo = lo.min(q)
			hi = hi.max(q)
	var r: Rect2i = info.rect
	for y in range(maxi(1, int(lo.y) - 1), mini(H - 1, int(hi.y) + 2)):
		for x in range(maxi(1, int(lo.x) - 1), mini(W - 1, int(hi.x) + 2)):
			var d := Vector2(x + 0.5, y + 0.5) - O
			var u := pu + d.dot(F)
			var v := d.dot(U)
			var c := _ship_cell(s, u, v)
			if c == SH_NONE:
				continue
			var p := Vector2i(x, y)
			if c == SH_AIR or c == SH_PORT:
				if y >= sand_y:
					solid[p] = Mat.WRECKSAND                 # the hold has silted up
				else:
					solid.erase(p)
					info.interior.append(p)
				if c == SH_AIR:
					wall[p] = Mat.HULL
				else:
					wall.erase(p)
			elif c == SH_HOLE:
				if y < seabed[x]:
					solid.erase(p)
					wall.erase(p)
			else:
				solid[p] = c
				if _in_hull(s, u, v):
					wall[p] = Mat.HULL
			r = r.merge(Rect2i(x, y, 1, 1)) if r.size != Vector2i.ZERO else Rect2i(x, y, 1, 1)
	info.rect = r


func _hull_bottom(s: Dictionary, t: float) -> float:
	var D: float = s.D
	if t < 0.1:
		return D * 0.42 * (1.0 - t / 0.1)                     # raked stern
	if t > 0.72:
		return D * 0.92 * pow((t - 0.72) / 0.28, 1.7)         # curved bow rising to the stem
	return 0.0


func _hull_top(s: Dictionary, t: float) -> float:
	return float(s.D) + (float(s.castle) if t < float(s.castle_t) else 0.0)


func _in_hull(s: Dictionary, u: float, v: float) -> bool:
	if u < 0.0 or u > float(s.L):
		return false
	var t := u / float(s.L)
	return v >= _hull_bottom(s, t) and v <= _hull_top(s, t)


func _in_gap(gaps: Array, u: float) -> bool:
	for g in gaps:
		if u >= float(g[0]) and u < float(g[1]):
			return true
	return false


## What is at ship-space point (u, v)? A Mat, or one of the SH_ codes.
func _ship_cell(s: Dictionary, u: float, v: float) -> int:
	var nz: FastNoiseLite = s.noise
	if (s.cut_hi and u > float(s.uhi) + nz.get_noise_1d(v * 2.3) * 2.5) or (s.cut_lo and u < float(s.ulo) + nz.get_noise_1d(v * 2.3 + 40.0) * 2.5):
		return SH_NONE                                        # torn-off end: open cross-section
	var L: float = s.L
	var D: float = s.D
	var t := u / L
	var top := _hull_top(s, t)
	var inside := _in_hull(s, u, v)
	if not inside:
		for m in s.masts:                                     # masts and their yards
			var mc: float = m.u + m.w * 0.5
			if u >= m.u and u < m.u + m.w and v >= top - 0.5 and v < float(m.top) + nz.get_noise_1d(u * 9.0) * 1.5:
				return Mat.BEAM
			for yd in m.yards:
				if absf(u - mc) < float(yd.half) and absf(v - (float(yd.v) + (u - mc) * float(yd.slope))) < 0.55:
					return Mat.BEAM
		if s.bowsprit > 0.0 and u > L - 2.0:
			var bp := Vector2(u - (L - 2.0), v - (D + 0.5))
			var bd := Vector2(cos(s.bow_a), sin(s.bow_a))
			var along := bp.dot(bd)
			if along > 0.0 and along < float(s.bowsprit) and absf(bp.cross(bd)) < 0.6:
				return Mat.BEAM
		if s.kind != "ribs" and u > 1.0 and u < L * 0.86 and v >= top and v < top + 2.0:   # broken rail
			if v < top + 1.0 and fposmod(u, 3.0) < 1.0 and nz.get_noise_1d(u * 0.8 + 9.0) > -0.25:
				return Mat.BEAM
			if v >= top + 1.0 and nz.get_noise_1d(u * 0.5 + 30.0) > 0.12:
				return Mat.DECK
		return SH_NONE
	var bottom := _hull_bottom(s, t)
	var boundary := not (_in_hull(s, u - 1.1, v) and _in_hull(s, u + 1.1, v) and _in_hull(s, u, v - 1.1) and _in_hull(s, u, v + 1.1))
	if s.kind == "ribs":                                      # stripped to the keel and frames
		if v - bottom < 1.3 or (boundary and (u < 1.3 or (t > 0.8 and v > D * 0.5))):
			return Mat.BEAM
		if fposmod(u + float(s.rib_off), 4.0) < 1.0:
			return Mat.BEAM
		if fposmod(v, 3.0) < 1.0 and nz.get_noise_1d(u * 0.3 + v * 7.0) > 0.35:
			return Mat.HULL                                   # a few surviving strakes
		return SH_AIR if nz.get_noise_2d(u * 0.25, v * 0.4) > 0.4 else SH_PORT
	for h in s.holes:
		var q := pow((u - float(h[0])) / float(h[2]), 2) + pow((v - float(h[1])) / float(h[3]), 2)
		if q <= 1.0 + nz.get_noise_2d(u * 1.7, v * 2.3) * 0.35:
			if not h[4]:
				return SH_HOLE
			if not boundary:
				return SH_PORT
	if boundary:
		if v >= top - 1.05:
			if _in_gap(s.hatches, u):
				return SH_AIR
			return Mat.DECK
		if t < float(s.castle_t) and u > L * float(s.castle_t) - 1.2 and v > D - 0.2 and v < D + 4.3:
			return SH_AIR                                     # door into the stern castle
		return Mat.HULL
	if s.collapse.size() == 2 and u >= float(s.collapse[0]) and u < float(s.collapse[1]):
		var k := (u - float(s.collapse[0])) / (float(s.collapse[1]) - float(s.collapse[0]))
		var ramp := lerpf(D - 0.5, float(s.lower) + 1.0, k if s.f > 0.0 else 1.0 - k)
		if absf(v - ramp) < 0.6:
			return Mat.DECK                                   # the fallen deck slopes into the hold
	if absf(v - float(s.lower)) < 0.5 and v - bottom > 2.0 and not _in_gap(s.lower_gaps, u):
		return Mat.DECK
	if t < float(s.castle_t) and absf(v - (D - 0.5)) < 0.5 and not (u > L * 0.06 and u < L * 0.06 + 4.0):
		return Mat.DECK                                       # cabin floor (with a hatch down)
	for b in s.bulk:
		if u >= float(b) and u < float(b) + 1.0:
			var fl := bottom + 1.0 if v < float(s.lower) else float(s.lower) + 0.5
			if v - fl > 4.3:
				return Mat.HULL                               # bulkhead with a doorway at each level
	if s.ports and t > 0.18 and t < 0.86 and absf(v - (float(s.lower) + 3.0)) < 0.5 and fposmod(u, 5.0) < 1.0:
		return SH_PORT                                        # gun ports
	if t < float(s.castle_t) and absf(v - (D + 3.0)) < 0.5 and fposmod(u, 4.0) < 1.0 and u > 1.5:
		return SH_PORT                                        # cabin windows
	return SH_AIR


## Smaller wreckage across a stretch of seabed.
func _wreckage(x0: int, x1: int, seabed: PackedInt32Array) -> void:
	var cx := W / 2
	var x := x0 + rng.randi_range(2, 6)
	while x < x1 - 6:
		var w := rng.randi_range(6, 12)
		if x + w > x1 or (x < cx + 13 and x + w > cx - 13):
			x += 4
			continue
		var r := rng.randf()
		if r < 0.24:
			_platform(x, w, seabed)
		elif r < 0.44:
			_hull_piece(x, w, seabed)
		elif r < 0.64:
			_stuck_beams(x, seabed)
			w = 4
		elif r < 0.8:
			w = mini(x1 - x, rng.randi_range(12, 22))
			_fallen_mast(x, w, seabed)
		x += w + rng.randi_range(5, 13)


## A broken deck platform on posts; sometimes one end has collapsed onto the sand.
func _platform(x: int, n: int, seabed: PackedInt32Array) -> void:
	var y := seabed[x] - rng.randi_range(4, 7)
	var slump := rng.randf() < 0.45
	for i in n:
		var yy := y
		if slump and i > n / 2:
			yy = int(lerpf(y, seabed[x + i] - 1, float(i - n / 2) / float(n - n / 2)))
		solid[Vector2i(x + i, yy)] = Mat.DECK
	for px in [x + 1, x + n / 2 + (0 if slump else n / 2 - 2)]:
		for yy in range(y + 1, seabed[px] + 1):
			solid[Vector2i(px, yy)] = Mat.BEAM
	_record_small(Rect2i(x, y, n, seabed[x] - y))


## A curved section of hull planking lying half-buried: a shelter to swim under.
func _hull_piece(x: int, n: int, seabed: PackedInt32Array) -> void:
	var rx := n * 0.5 + 1.0
	var ry := rng.randf_range(4.0, 6.5)
	var c := Vector2(x + rx, seabed[x + n / 2] + 1.5)
	var a0 := rng.randf_range(PI * 1.05, PI * 1.25)
	var a1 := rng.randf_range(PI * 1.7, PI * 1.95)
	for yy in range(int(c.y - ry) - 1, int(c.y) + 1):
		for xx in range(int(c.x - rx) - 1, int(c.x + rx) + 2):
			var d := Vector2((xx + 0.5 - c.x) / rx, (yy + 0.5 - c.y) / ry)
			var ang := fposmod(atan2(d.y, d.x), TAU)
			if absf(d.length() - 1.0) < 1.2 / ry and ang >= a0 and ang <= a1:
				solid[Vector2i(xx, yy)] = Mat.HULL
	_record_small(Rect2i(int(c.x - rx), int(c.y - ry), int(rx * 2), int(ry)))


## One or two heavy beams driven into the sand at an angle.
func _stuck_beams(x: int, seabed: PackedInt32Array) -> void:
	for i in (1 if rng.randf() < 0.6 else 2):
		var a := rng.randf_range(0.6, 1.35)
		var sx := 1.0 if rng.randf() < 0.5 else -1.0
		var L := rng.randi_range(6, 13)
		var p := Vector2(x + i * 2 + 0.5, seabed[x] + 2)
		for k in L * 2:
			var q := p + Vector2(cos(a) * sx, -sin(a)) * k * 0.5
			solid[Vector2i(q.floor())] = Mat.BEAM
	_record_small(Rect2i(x - 6, seabed[x] - 12, 14, 12))


## A fallen mast lying along the seabed with a yard still sticking up from it.
func _fallen_mast(x: int, n: int, seabed: PackedInt32Array) -> void:
	for i in n:
		solid[Vector2i(x + i, seabed[x + i] - 1)] = Mat.BEAM
	var yx := x + rng.randi_range(2, n - 3)
	var a := rng.randf_range(0.9, 1.4)
	for k in rng.randi_range(8, 12):
		var q := Vector2(yx + 0.5, seabed[yx] - 1) + Vector2(cos(a) * 0.5, -sin(a)) * k
		solid[Vector2i(q.floor())] = Mat.BEAM
	_record_small(Rect2i(x, seabed[x] - 8, n, 8))


func _record_small(r: Rect2i) -> void:
	wrecks.append({"kind": "small", "interior": [], "rect": r, "big": false})


## Habitat index for the wrecks (open cells): inside hulls, on decks, around wrecks, on
## timber / rock surfaces (octopus), and open water above the big hulls.
func _index_wrecks() -> void:
	for k in ["wreck_in", "deck", "wreck_near", "wreck_surface", "hull_open"]:
		_cells[k] = []
	var seen := {}
	for w in wrecks:
		var r: Rect2i = (w.rect as Rect2i).grow(6)
		for y in range(maxi(3, r.position.y - 4), mini(H - 2, r.end.y)):
			for x in range(maxi(2, r.position.x), mini(W - 2, r.end.x)):
				var p := Vector2i(x, y)
				if seen.has(p) or solid.has(p) or y >= surface[x]:
					continue
				seen[p] = true
				var below: int = solid.get(p + Vector2i.DOWN, -1)
				var clear := not solid.has(p + Vector2i.UP) and not solid.has(p + Vector2i(0, -2))
				if wall.get(p, -1) == Mat.HULL:
					if clear and (below in WOOD or below == Mat.WRECKSAND):
						_cells.wreck_in.append(p)
				elif below in WOOD and clear:
					_cells.deck.append(p)
				elif not solid.has(p + Vector2i.LEFT) and not solid.has(p + Vector2i.RIGHT) and clear:
					_cells.wreck_near.append(p)
				for d in DIRS4:
					var m: int = solid.get(p + d, -1)
					if m in WOOD or m == Mat.GRAVEROCK:
						_cells.wreck_surface.append(p)
						break
		if w.big:
			for x in range(maxi(4, w.rect.position.x), mini(W - 4, w.rect.end.x), 3):
				if _wood_top[x] < H:
					_cells.hull_open.append(Vector2i(x, maxi(4, _wood_top[x] - rng.randi_range(6, 16))))


func _wreck_point(h: String) -> Vector2:
	if h in ["open", "upper", "drift", "reef"]:          # night visitors from the shared [night] list
		h = "open_wreck"
	var key := h
	if h == "wreck_post":
		key = "deck" if rng.randf() < 0.45 else "wreck_in"
	elif h == "open_wreck":                              # open water, above the timber
		var x := _ox + rng.randi_range(8, CW - 9)
		var y := surface[x] - rng.randi_range(10, 30)
		if _wood_top[x] < H:
			y = mini(y, _wood_top[x] - 5)
		var q := Vector2(x * TILE + 4, y * TILE + 4)
		if y < 4 or not box_free(q, Vector2(14, 6)):
			return Vector2.INF
		return q
	var list: Array = _cells.get(key, [])
	if list.is_empty():
		return Vector2.INF
	var c: Vector2i = list[rng.randi() % list.size()]
	var p := Vector2(c.x * TILE + 4, c.y * TILE + 4)
	if key == "hull_open" and not box_free(p, Vector2(26, 9)):
		return Vector2.INF
	if key in ["deck", "wreck_in"]:                     # standing on the floor of the cell
		p.y = c.y * TILE + 8 - 11
		if not box_free(p, Vector2(4, 10)):
			return Vector2.INF
	elif key == "wreck_near" and not box_free(p, Vector2(5, 5)):
		return Vector2.INF
	return p


## Dressing: bones, debris and the odd ghost lantern on decks and in holds; bones, wreckage,
## big remains (anchors, cannons, skeletons) and grey stones on the seabed; ropes, chains and
## lanterns hanging under decks; tattered sails from the yards; breakable crates and barrels.
## Then drifting debris, bubbles leaking from the hulls, ghost motes inside, low mist.
func _decorate_wrecks() -> void:
	var cx := W / 2
	var used := {}
	for y in range(1, H):
		for x in range(1, W - 1):
			var p := Vector2i(x, y)
			var m: int = solid.get(p, -1)
			if m < 0:
				continue
			if m in WOOD and not solid.has(p + Vector2i.DOWN) and not solid.has(p + Vector2i(0, 2)) and not solid.has(p + Vector2i(0, 3)):
				var yard: bool = m == Mat.BEAM and solid.get(p + Vector2i.LEFT, -1) == Mat.BEAM and solid.get(p + Vector2i.RIGHT, -1) == Mat.BEAM
				if yard and rng.randf() < 0.22 and not deco.has(p + Vector2i.LEFT):
					var s: Array = _place_hanging(_pick_decor("sail"), p)
					(s[0] as Sprite2D).material = _sway_mat(1.6, false)
					(s[0] as Sprite2D).modulate = Color(1, 1, 1, 0.82)
					_register(p, s)
				elif wall.get(p + Vector2i.DOWN, -1) == Mat.HULL and rng.randf() < 0.1:
					var d := _pick_decor("wreck_hang")
					var s: Array = _place_hanging(d, p)
					(s[0] as Sprite2D).material = _sway_mat(0.5, false)
					if d.glow:
						_ghost_light(s[0].position + Vector2(d.w / 2.0, d.h - 3.0), 0.55)
					_register(p, s)
			if used.has(p) or not _floor(p) or absf(x - cx) < 3:
				continue
			var inside: bool = wall.get(p + Vector2i.UP, -1) == Mat.HULL
			var cave: bool = y > surface[x] + 3 and not inside
			var r := rng.randf()
			var kind := ""
			if cave:
				kind = "cave" if r < 0.1 else ""
			elif inside:
				kind = "bones" if r < 0.13 else ("wreck_debris" if r < 0.27 else ("wreck_lantern" if r < 0.31 else ""))
				if kind == "" and rng.randf() < 0.3:
					_place_rubble(p, used)
					continue
			elif m in WOOD:
				kind = "wreck_debris" if r < 0.08 else ("bones" if r < 0.12 else "")
			else:
				kind = "bones" if r < 0.035 else ("wreck_debris" if r < 0.09 else ("wreck_big" if r < 0.11 else ("grave_floor" if r < 0.22 else "")))
				if kind == "" and rng.randf() < 0.1:
					_place_rubble(p, used)
					continue
			if kind == "":
				continue
			var d := _pick_decor(kind)
			var span := int(ceil(d.w / float(TILE)))
			if span > 1:
				var ok := true
				for i in span:
					if not _floor(p + Vector2i(i, 0)) or used.has(p + Vector2i(i, 0)):
						ok = false
				if not ok:
					continue
			var nodes := _place(d, p + Vector2i(span / 2, 0), cave)
			if kind == "wreck_lantern":
				var s0: Sprite2D = nodes[0]
				_ghost_light(s0.position + Vector2(d.w / 2.0, d.h / 2.0), 0.7)
			for i in span:
				used[p + Vector2i(i, 0)] = true
				_register(p + Vector2i(i, 0), nodes)
	_place_drifters()
	_wreck_atmosphere()


func _pick_decor(kind: String) -> Dictionary:
	var list: Array = decor_defs[kind]
	return list[rng.randi() % list.size()]


## A pale green-cyan light that wavers (ghost lanterns, lit windows).
func _ghost_light(pos: Vector2, scale_: float) -> void:
	if _lights >= MAX_LIGHTS:
		return
	_lights += 1
	var l := PointLight2D.new()
	l.texture = _light_tex
	l.texture_scale = scale_
	l.energy = 0.9
	l.color = Color(0.5, 1.0, 0.78) if rng.randf() < 0.6 else Color(0.5, 0.88, 1.0)
	l.position = pos
	decor_back.add_child(l)
	_flicker.append({"node": l, "ph": rng.randf() * TAU, "base": 0.9})


## Debris suspended in the water: planks, barrel staves, crates, rope, bones and skulls that
## drift, bob and turn slowly, each at its own pace; the player nudges them aside.
func _place_drifters() -> void:
	var list: Array = decor_defs.get("drift", [])
	if list.is_empty():
		return
	var n := 0
	var tries := 0
	while n < 44 and tries < 600:
		tries += 1
		var x := rng.randi_range(4, W - 5)
		if absf(x - W / 2) < 6:
			continue
		var near := _wood_top[x] < H
		if not near and rng.randf() < 0.5:
			continue
		var y := surface[x] - (rng.randi_range(2, 24) if near else rng.randi_range(3, 14))
		var p := Vector2(x * TILE + 4, y * TILE + 4)
		if not box_free(p, Vector2(6, 4)):
			continue
		var d: Dictionary = list[rng.randi() % list.size()]
		var s := Sprite2D.new()
		s.set_script(load("res://scripts/drifter.gd"))
		s.texture = d.tex
		var front := rng.randf() < 0.18
		(decor_front if front else decor_back).add_child(s)
		s.setup(self, p, rng.randi(), front)
		n += 1


func _wreck_atmosphere() -> void:
	var bub := [load("res://assets/fx/bubble_s.png"), load("res://assets/fx/bubble_m.png")]
	var mote := load("res://assets/fx/ghost_mote.png")
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for w in wrecks:
		if not w.big:
			continue
		var r: Rect2i = w.rect
		for i in 2:                                     # air still leaking from the hull
			var x := rng.randi_range(r.position.x + 2, r.end.x - 3)
			if _wood_top[x] >= H:
				continue
			var v := CPUParticles2D.new()
			v.texture = bub[rng.randi() % 2]
			v.amount = 3
			v.lifetime = 7.0
			v.preprocess = 7.0
			v.randomness = 0.9
			v.explosiveness = 0.4
			v.position = Vector2(x * TILE + 4, _wood_top[x] * TILE)
			v.direction = Vector2.UP
			v.spread = 10.0
			v.initial_velocity_min = 3.0
			v.initial_velocity_max = 8.0
			v.gravity = Vector2(0, -8)
			v.color = Color(1, 1, 1, 0.65)
			decor_back.add_child(v)
		if w.interior.size() > 20:                      # ghost motes drifting through the dark inside
			var e := CPUParticles2D.new()
			e.texture = mote
			e.amount = clampi(w.interior.size() / 40, 6, 16)
			e.lifetime = 6.0
			e.preprocess = 6.0
			var lo := Vector2(INF, INF)
			var hi := Vector2(-INF, -INF)
			for c in w.interior:
				lo = lo.min(Vector2(c))
				hi = hi.max(Vector2(c))
			e.position = (lo + hi + Vector2.ONE) * 0.5 * TILE
			e.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			e.emission_rect_extents = (hi - lo + Vector2.ONE) * 0.5 * TILE
			e.direction = Vector2.UP
			e.spread = 60.0
			e.initial_velocity_min = 1.0
			e.initial_velocity_max = 4.0
			e.gravity = Vector2(0, -1.0)
			var fade := Gradient.new()
			fade.set_color(0, Color(0.6, 1.0, 0.85, 0.0))
			fade.set_color(1, Color(0.6, 0.9, 1.0, 0.0))
			fade.add_point(0.4, Color(0.6, 1.0, 0.85, 0.7))
			e.color_ramp = fade
			e.material = add
			glow_layer.add_child(e)
	var mist_tex := GradientTexture2D.new()                # low banks of mist drifting along the seabed
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	mist_tex.gradient = g
	mist_tex.fill = GradientTexture2D.FILL_RADIAL
	mist_tex.fill_from = Vector2(0.5, 0.5)
	mist_tex.fill_to = Vector2(1.0, 0.5)
	mist_tex.width = 64
	mist_tex.height = 64
	for i in 9:
		var x := rng.randf_range(10, W - 10) * TILE
		var m := Sprite2D.new()
		m.texture = mist_tex
		m.scale = Vector2(rng.randf_range(4.5, 8.0), rng.randf_range(0.9, 1.6))
		m.position = Vector2(x, (surface[int(x / TILE)] - rng.randf_range(2.0, 6.0)) * TILE)
		m.modulate = Color(0.7, 0.8, 0.82, rng.randf_range(0.07, 0.12))
		decor_front.add_child(m)
		_mists.append({"node": m, "v": rng.randf_range(1.5, 4.0) * (1.0 if rng.randf() < 0.5 else -1.0), "ph": rng.randf() * TAU})


## Per-frame wreck atmosphere: wavering ghost lights, drifting mist, silt clouds, the darkness
## inside hulls, attack slots, and now and then a ghost ship gliding through the far water.
func _wreck_tick(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for f in _flicker:
		if is_instance_valid(f.node):
			var k: float = 0.78 + 0.16 * sin(t * 2.3 + f.ph) + 0.08 * sin(t * 7.1 + f.ph * 2.0)
			if fmod(t + f.ph, 9.0) < 0.12:
				k *= 0.4                                     # the odd stutter
			f.node.energy = float(f.base) * k
	for m in _mists:
		if is_instance_valid(m.node):
			m.node.position.x += float(m.v) * delta
			m.node.modulate.a = 0.08 + 0.035 * sin(t * 0.3 + float(m.ph))
			if m.node.position.x < -200.0 or m.node.position.x > W * TILE + 200.0:
				m.v = -float(m.v)
	for c in _tokens.keys():
		_tokens[c] = float(_tokens[c]) - delta
		if not is_instance_valid(c) or float(_tokens[c]) <= 0.0 or not c.is_in_group("creatures"):
			_tokens.erase(c)
	var pc := Vector2i((player.global_position / TILE).floor())
	var enclosed: bool = wall.get(pc, -1) == Mat.HULL and wall.get(pc + Vector2i(0, -2), -1) == Mat.HULL
	_inside = move_toward(_inside, 1.0 if enclosed else 0.0, delta * 1.5)
	_silt_t -= delta
	if _silt_t <= 0.0:                                   # a slow cloud of sediment somewhere nearby
		_silt_t = rng.randf_range(2.0, 4.5)
		var x := clampi(pc.x + rng.randi_range(-22, 22), 2, W - 3)
		var p := Vector2(x * TILE + 4, surface[x] * TILE - 2)
		dust.puff(p, Vector2(rng.randf_range(-5, 5), -4), mat_color(int(solid.get(Vector2i(x, surface[x]), Mat.WRECKSAND))), 9)
	var c := cam.get_screen_center_position()
	if _ghostship == null or not is_instance_valid(_ghostship):
		_ghost_t -= delta
		if _ghost_t > 0.0 or _layers.is_empty():
			return
		_ghostship = Sprite2D.new()
		_ghostship.texture = load("res://assets/bg/wreck_ghostship.png")
		var dir := 1.0 if rng.randf() < 0.5 else -1.0
		_ghostship.flip_h = dir < 0.0
		_ghostship.set_meta("dir", dir)
		_ghostship.set_meta("y", rng.randf_range(-40.0, 0.0))
		_ghostship.modulate.a = 0.0
		var gm := CanvasItemMaterial.new()
		gm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_ghostship.material = gm
		parallax_root.add_child(_ghostship)
		parallax_root.move_child(_ghostship, _far_n)          # between the far and mid layers
		_ghost_x = -300.0 if dir > 0.0 else 300.0
		return
	var gdir: float = _ghostship.get_meta("dir")
	_ghost_x += gdir * 4.0 * delta
	_ghostship.position = Vector2(c.x + _ghost_x, c.y - 30.0 + float(_ghostship.get_meta("y")) + sin(t * 0.25) * 3.0).round()
	_ghostship.rotation = sin(t * 0.3) * 0.02
	var edge := 1.0 - clampf((absf(_ghost_x) - 160.0) / 140.0, 0.0, 1.0)
	_ghostship.modulate.a = (0.32 + 0.08 * sin(t * 1.3)) * edge
	if absf(_ghost_x) > 302.0:
		_ghostship.queue_free()
		_ghostship = null
		_ghost_t = rng.randf_range(50.0, 100.0)


## Attack slots (wrecks): a creature asks before committing to an attack run; at most
## MAX_ATTACKERS hold one at a time, so encounters stay hard but never pile on unavoidably.
func take_attack(c: Node) -> bool:
	if c.has_meta("hunting") or c.has_meta("eco_fight"):
		return true                                       # hunting prey / fighting a shark: no slot needed
	if biome != "wrecks":
		return true
	if _tokens.has(c):
		_tokens[c] = 4.0
		return true
	for k in _tokens.keys():
		if not is_instance_valid(k):
			_tokens.erase(k)
	if _tokens.size() >= MAX_ATTACKERS:
		return false
	_tokens[c] = 4.0
	return true


func drop_attack(c: Node) -> void:
	_tokens.erase(c)


# =================================================================== underground structures
## Two structures per biome underground, each with a loot chest (fill_loot): reef - a crumpled
## reef-stone archway, a glowing clearing with a chest hung on chains; kelp - overgrown wooden
## crates in the bubbles, a winding moss monster lair (habitat "moss_lair"); arctic - an
## abandoned ice igloo, an ice shrine; wrecks - a bone cave (habitat "bone_cave") and a
## gold-plated treasure shrine. Rocky gets loose loot chests and extra cave litter. Every
## underground gets stalactites / ceiling rubble and a rare resonant crystal.
## _structures_pre carves and builds the blocks before the biome's dressing; _structures_post
## clears the dressing out of them and adds their own decor, chests and habitats.
var _zones: Array = []
var _struct_trials := 0
var _zones_extra: Array = []         # loose chests etc. (for the structure log)
var _why := {}                       # (debug) why trials were dropped
const NO_BIOG := ["stal_dark", "stalag_dark", "julium", "bone_big", "reef_pillar", "ice_pillar", "igloo_furn", "moss_drape", "moss_mound", "bone_spike", "rib_arch",
	"gold_pile", "treasure", "gold_rubble", "ruin_rubble",
	"crate", "frozen_crate", "sled", "ice_throne", "obelisk", "lure", "coral_altar"]


## Structure placement: every biome's underground gets STRUCT_TRIALS attempts - one per
## STRUCT_TRIAL_TILES tiles of its underground - alternating between its two structure types.
## Each attempt picks a random spot in the placeable area (snapping to a nearby open cave so
## it connects) and is dropped if it would sit closer than STRUCT_GAP_SAME tiles to a structure
## of the same type or STRUCT_GAP_OTHER to any other, or on protected ground / a buried ship.
## No count limit: how many fit is down to the trials and the spacing.
const STRUCT_TYPES := {
	"reef": [["arch", 12, 7], ["clearing", 16, 9]],
	"kelp": [["crate", 8, 7], ["lair", 6, 4]],
	"arctic": [["igloo", 12, 7], ["shrine", 16, 9]],
	"wrecks": [["bone_cave", 18, 9], ["treasure", 8, 6]],
}
const STRUCT_TRIAL_TILES := 1000
const STRUCT_GAP_SAME := 30
const STRUCT_GAP_OTHER := 20
const STRUCT_EDGE := 12              # keep clear of the biome's sides (structures across a border stay apart)


## Tiles of this biome's own underground (below the generator caves, above the deep rock).
func _struct_tiles() -> int:
	var n := 0
	for x in W:
		n += maxi(0, S0 + UNDER - (surface[x] + CAVE_TOP))
	return n


## The floor row under q for a treasure shrine (-1: none, or too bumpy / sloped there).
func _treasure_floor(q: Vector2i) -> int:
	if solid.has(q):
		return -1
	var fy := q.y
	while fy < q.y + 16 and not solid.has(Vector2i(q.x, fy)):
		fy += 1
	if not solid.has(Vector2i(q.x, fy)) or fy - 12 < surface[q.x] + CAVE_TOP:
		return -1
	var bad := 0                                       # columns with a bump (carved away) or a dip (filled)
	for dx in range(-7, 8):
		var y := fy - 3
		while y <= fy + 3 and not solid.has(Vector2i(q.x + dx, y)):
			y += 1
		if y > fy + 3 or y == fy - 3 or absi(y - fy) > 1:
			bad += 1
	return fy if bad <= 5 else -1


func _rect_gap(a: Rect2i, b: Rect2i) -> float:
	var dx := maxi(0, maxi(a.position.x - b.end.x, b.position.x - a.end.x))
	var dy := maxi(0, maxi(a.position.y - b.end.y, b.position.y - a.end.y))
	return sqrt(float(dx * dx + dy * dy))


## One placement trial for a structure of `kind` (half-size rx x ry): a zone dict, or {}.
func _struct_trial(kind: String, rx: int, ry: int, chest := true) -> Dictionary:
	var x0 := rx + STRUCT_EDGE
	var x1 := W - rx - STRUCT_EDGE - 1
	if x1 <= x0:
		return {}
	var x := rng.randi_range(x0, x1)
	var top := surface[x] + CAVE_TOP + ry + 6
	var bot := mini(S0 + UNDER - ry, H - ry - 12)
	if bot <= top:
		_why["no_room"] = int(_why.get("no_room", 0)) + 1
		return {}
	var c := Vector2i(x, rng.randi_range(top, bot))
	if solid.has(c):                                   # snap to an open cave nearby, so it can be found
		var found := false
		for r in range(2, 10, 2):
			for d in [Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r), Vector2i(r, r), Vector2i(-r, r), Vector2i(r, -r), Vector2i(-r, -r)]:
				var q: Vector2i = c + d
				if not solid.has(q) and q.y >= top and q.y <= bot and q.x >= x0 and q.x <= x1:
					c = q
					found = true
					break
			if found:
				break
	var z := {"kind": kind, "c": c, "rx": rx, "ry": ry, "chest": chest}
	var rect := Rect2i(c.x - rx - 2, c.y - ry - 3, rx * 2 + 5, ry * 2 + 6)
	if kind == "lair":                                 # the burrow's course, worked out up front
		var dir := 1 if rng.randf() < 0.5 else -1
		var ph := rng.randf() * TAU
		var pts: Array = []
		var p := Vector2(c)
		for st in 60:
			p.x += dir
			p.y = c.y + sin(st * 0.14 + ph) * 6.0 + st * 0.08
			pts.append(Vector2i(p))
		var end := Vector2i(p) + Vector2i(dir * 5, 0)
		if end.x - 8 < STRUCT_EDGE or end.x + 8 > W - STRUCT_EDGE or end.y + 6 > H - 12:
			return {}
		z["pts"] = pts
		z["end"] = end
		var lo := Vector2i(mini(c.x, end.x - 7), c.y)
		var hi := Vector2i(maxi(c.x, end.x + 7), c.y)
		for q in pts + [end + Vector2i(0, -6), end + Vector2i(0, 3)]:
			lo = Vector2i(mini(lo.x, q.x - 3), mini(lo.y, q.y - 3))
			hi = Vector2i(maxi(hi.x, q.x + 3), maxi(hi.y, q.y + 3))
		rect = Rect2i(lo, hi - lo + Vector2i.ONE)
	if kind == "treasure":                             # it stands on a real, fairly flat floor:
		var fy := -1                                   # this trial looks at a few spots near its pick
		for t in 8:
			var q := c + (Vector2i.ZERO if t == 0 else Vector2i(rng.randi_range(-14, 14), rng.randi_range(-6, 6)))
			if q.x < x0 or q.x > x1:
				continue
			fy = _treasure_floor(q)
			if fy >= 0:
				c = q
				z["c"] = c
				break
		if fy < 0:
			_why["uneven"] = int(_why.get("uneven", 0)) + 1
			return {}
		z["fy"] = fy
		rect = Rect2i(c.x - 9, fy - 13, 19, 16)
	if _arena_box.size.x > 0 and _arena_box.intersects(rect):
		_why["arena"] = int(_why.get("arena", 0)) + 1
		return {}
	for o in _zones:
		var need: float = NEW_GAP                      # a structure with no chest only needs room
		if chest and bool(o.get("chest", true)):       # chest to chest: the old spacing
			need = STRUCT_GAP_SAME if o.kind == kind else STRUCT_GAP_OTHER
		if _rect_gap(rect, o.rect) < need:
			_why["gap"] = int(_why.get("gap", 0)) + 1
			return {}
	var wood := 0
	var seen := 0
	for yy in range(rect.position.y, rect.end.y, 2):
		for xx in range(rect.position.x, rect.end.x, 2):
			var q := Vector2i(xx, yy)
			seen += 1
			if protected.has(q) or no_build.has(q) or objects.has(q):
				_why["blocked"] = int(_why.get("blocked", 0)) + 1
				return {}
			if int(solid.get(q, -1)) in WOOD or (wall.get(q, -1) == Mat.HULL and not solid.has(q)):
				wood += 1
	if wood > seen / 8:                                # more than 1/8 timber: a buried ship is there
		_why["ship"] = int(_why.get("ship", 0)) + 1
		return {}                                      # (don't carve through a buried ship)
	z["rect"] = rect
	return z


func _room(c: Vector2i, rx: int, ry: int, floor_mat: int, wall_mat: int) -> int:
	_cavern(Vector2(c), rx, ry)
	var fy := c.y + ry - 3
	for x in range(c.x - rx - 1, c.x + rx + 2):
		for y in range(fy, fy + 3):
			var q := Vector2i(x, y)
			if not protected.has(q) and (not solid.has(q) or y == fy):
				solid[q] = floor_mat
		for y in range(c.y - ry - 2, fy):
			var q := Vector2i(x, y)
			if not solid.has(q) and not wall.has(q):
				wall[q] = wall_mat
	return fy


func _structures_pre() -> void:
	_zones = []
	_zones_extra = []
	if biome == "rocky":
		_zones_extra.append_array(_rock_zones)
	_why = {}
	var U: Dictionary = UNDERGROUND.get(biome, UNDERGROUND.reef)
	var types: Array = STRUCT_TYPES.get(biome, [])
	if types.is_empty():
		return
	var trials := maxi(1, _struct_tiles() / STRUCT_TRIAL_TILES)
	_struct_trials = trials
	for t in trials:
		var pl: Array = types[t % types.size()]        # the types take turns
		var kind: String = pl[0]
		var rx: int = pl[1]
		var ry: int = pl[2]
		var z := _struct_trial(kind, rx, ry)
		if z.is_empty():
			continue
		var c: Vector2i = z.c
		var fm: int = {"treasure": Mat.GOLDPLATE, "shrine": Mat.BLUEICE, "igloo": Mat.ICE}.get(kind, U.rock)
		if kind == "lair":
			_build_lair(z)
		elif kind != "treasure":
			z["fy"] = _room(c, rx, ry, fm, U.wall)
		var fy: int = z.get("fy", 0)
		match kind:
			"arch":
				for y in range(fy - 9, fy):
					for x in range(c.x - 5, c.x + 6):
						var leg := (x <= c.x - 4 or x >= c.x + 4) and y >= fy - 8
						var lintel := y <= fy - 8 and not (x == c.x + 2 or (x == c.x + 3 and y == fy - 9))
						if (leg or lintel) and rng.randf() < (0.92 if leg else 0.8):
							solid[Vector2i(x, y)] = Mat.CORAL if rng.randf() < 0.2 else Mat.REEF
				for i in 3:                                       # fallen chunks of the arch
					var x: int = c.x + int([-9, -7, 6, 8][rng.randi() % 4])
					solid[Vector2i(x, fy - 1)] = Mat.REEF
			"crate":
				var door := -1 if rng.randf() < 0.5 else 1
				for y in range(fy - 6, fy):
					for x in range(c.x - 4, c.x + 4):
						var q := Vector2i(x, y)
						var edge := y == fy - 6 or x == c.x - 4 or x == c.x + 3
						var opening := (x == (c.x - 4 if door < 0 else c.x + 3)) and y >= fy - 4
						if edge and not opening:
							solid[q] = Mat.BEAM if (x == c.x - 4 or x == c.x + 3) and y == fy - 6 else Mat.DECK
						else:
							solid.erase(q)
							wall[q] = Mat.DECK
			"igloo":
				for dy in range(0, 8):
					for dx in range(-8, 9):
						var q := Vector2i(c.x + dx, fy - 1 - dy)
						var d := pow(dx / 7.5, 2) + pow(dy / 6.0, 2)
						if d > 1.0:
							continue
						var door := dy <= 2 and dx >= 5
						if d > 0.62 and not door:
							solid[q] = Mat.ICE
						else:
							solid.erase(q)
							wall[q] = Mat.ICE
			"shrine":
				for x in range(c.x - 4, c.x + 4):
					solid[Vector2i(x, fy - 1)] = Mat.BLUEICE
				for y in range(c.y - ry, fy):
					for x in range(c.x - rx + 3, c.x + rx - 2):
						if not solid.has(Vector2i(x, y)):
							wall[Vector2i(x, y)] = Mat.BLUEICE
			"treasure":
				_build_treasure(z)
			"bone_cave":
				_build_bone_cave(z)
		_zones.append(z)


## The treasure shrine: a small wooden cradle standing on the cave floor - a deck platform
## topped with gold plates, beams up the sides with doorways low down, a top beam with chains
## hanging from it and slatted wooden walls behind. Gaps under it are filled with ground so
## it never floats. 15 x 12 tiles.
func _build_treasure(z: Dictionary) -> void:
	var c: Vector2i = z.c
	var fy: int = z.fy
	for y in range(fy - 12, fy):                     # room for it (corners kept: no box-shaped hole)
		for x in range(c.x - 8, c.x + 9):
			var q := Vector2i(x, y)
			if protected.has(q) or (absi(x - c.x) >= 8 and y < fy - 10):
				continue
			solid.erase(q)
	for x in range(c.x - 7, c.x + 8):                # ground under the platform: nothing floats
		var y := fy
		while y < fy + 8 and not solid.has(Vector2i(x, y)):
			solid[Vector2i(x, y)] = Mat.GRAVEROCK
			y += 1
	for x in range(c.x - 7, c.x + 8):
		solid[Vector2i(x, fy - 1)] = Mat.DECK            # the deck platform
	for x in range(c.x - 6, c.x + 7):
		solid[Vector2i(x, fy - 2)] = Mat.GOLDPLATE       # gold plates: the top layer only
	for x in [c.x - 7, c.x + 7]:                       # corner beams with a doorway low down
		for y in range(fy - 11, fy - 1):
			if y < fy - 2 and y > fy - 6:
				continue
			solid[Vector2i(x, y)] = Mat.BEAM
	for x in range(c.x - 7, c.x + 8):
		solid[Vector2i(x, fy - 11)] = Mat.BEAM           # the top beam
	for x in [c.x - 4, c.x + 4]:                       # short cage bars hanging from it
		solid[Vector2i(x, fy - 10)] = Mat.BEAM
	for y in range(fy - 12, fy):                     # slatted wooden walls behind
		for x in range(c.x - 7, c.x + 8):
			wall[Vector2i(x, y)] = Mat.BEAM if (x - c.x) % 3 == 0 else Mat.DECK
	z["rect"] = Rect2i(c.x - 9, fy - 13, 19, 16)


## The bone cave: bone walls (grave rock patched with bones) and great bones of bone block
## jutting from the floor and the cave sides, a knob at each end.
func _build_bone_cave(z: Dictionary) -> void:
	var c: Vector2i = z.c
	var fy: int = z.fy
	var rx: int = z.rx
	var ry: int = z.ry
	z["chest_x"] = c.x + rng.randi_range(-8, 7)
	var patches := _noise(rng.randi(), 0.16)          # bone walls come in rough patches
	for y in range(c.y - ry - 3, fy + 1):
		for x in range(c.x - rx - 3, c.x + rx + 4):
			var q := Vector2i(x, y)
			var edge := pow(float(x - c.x) / (rx + 3), 2) + pow(float(y - c.y) / (ry + 3), 2)
			if not protected.has(q) and patches.get_noise_2d(x, y) > -0.15 + edge * 0.25:
				wall[q] = Mat.BONE
	var n := rng.randi_range(5, 8)
	for i in n:
		var side := rng.randf() < 0.3
		var p: Vector2
		var ang: float
		if side:                                       # out of the cave wall
			var sx := -1 if rng.randf() < 0.5 else 1
			var y := rng.randi_range(c.y - 2, fy - 3)
			var x := c.x
			while absi(x - c.x) < rx + 3 and not solid.has(Vector2i(x, y)):
				x += sx
			p = Vector2(x, y)
			ang = (PI if sx > 0 else 0.0) + rng.randf_range(-0.5, 0.5)
		else:                                          # up out of the floor
			var x := c.x + rng.randi_range(-rx + 2, rx - 2)
			if absi(x - int(z.chest_x)) <= 3:
				continue
			p = Vector2(x, fy)
			ang = -PI / 2.0 + rng.randf_range(-0.8, 0.8)
		var L := rng.randi_range(4, 7)
		var dir := Vector2(cos(ang), sin(ang))
		var end := p
		for k in L + 1:
			var q := Vector2i((p + dir * k).round())
			if protected.has(q) or int(solid.get(q, -1)) in WOOD:
				break
			solid[q] = Mat.BONE
			end = Vector2(q)
		var perp := Vector2i(Vector2(-dir.y, dir.x).round())
		for e in [end, p + dir]:                       # knobbed ends
			for o in [perp, -perp]:
				var q: Vector2i = Vector2i(e) + o
				if not protected.has(q) and not int(solid.get(q, -1)) in WOOD:
					solid[q] = Mat.BONE


## The moss monster lair: a long winding burrow lined with moss rock, ending in a den.
func _build_lair(z: Dictionary) -> void:
	var path := {}
	for pt in z.pts:
		for oy in range(-3, 4):
			for ox in range(-3, 4):
				var q: Vector2i = pt + Vector2i(ox, oy)
				if q.x < 2 or q.x > W - 3 or q.y > H - 6 or protected.has(q) or int(solid.get(q, -1)) in WOOD:
					continue
				if ox * ox + oy * oy <= 5:
					solid.erase(q)
					path[q] = true
	var end: Vector2i = z.end
	_cavern(Vector2(end), 6, 4)
	var fy := end.y + 1
	for x in range(end.x - 6, end.x + 7):
		for y in range(end.y - 5, fy):
			if not solid.has(Vector2i(x, y)):
				path[Vector2i(x, y)] = true
		for y in range(fy, fy + 2):
			solid[Vector2i(x, y)] = Mat.MOSSROCK
			path.erase(Vector2i(x, y))
	for q in path.keys():                           # mossy lining and walls: a look of its own
		wall[q] = Mat.MOSSROCK
		for oy in range(-2, 3):
			for ox in range(-2, 3):
				var n: Vector2i = q + Vector2i(ox, oy)
				if solid.has(n) and not protected.has(n) and not int(solid[n]) in WOOD:
					solid[n] = Mat.MOSSROCK
	z["path"] = path
	z["end"] = end
	z["fy"] = fy



# =================================================================== new structures (size-varied)
## Added on top of the old structures by _structures_new (after _structures_post), with their own
## rng (lent to _put / _hang / loot_chest while it runs) so the rest of generation - and saved
## worlds - stay as they were apart from where these carve. Per type: [kind, sizes [[w, h]] for
## S / M / L, chest chance, underground tiles per trial]. One that rolls a chest keeps the old
## spacing from every other chest structure (so chests stay as common); one without only needs
## NEW_GAP tiles of room.
const NEW_STRUCTS := {
	"rocky": [["ruin", [[32, 22], [46, 26], [78, 30]], 0.5, 3000],
		["opening", [[40, 24], [56, 28], [72, 32]], 0.0, 6000]],
	"arctic": [["expedition", [[30, 22], [44, 24], [62, 28]], 0.5, 3500],
		["palace", [[30, 26], [46, 34], [66, 38]], 0.5, 4500]],
	"reef": [["coral_temple", [[30, 22], [40, 30], [56, 30]], 0.5, 3500]],
	"kelp": [["under_forest", [[34, 24], [48, 28], [64, 32]], 0.4, 3500],
		["forager_camp", [[32, 22], [44, 22], [60, 22]], 0.5, 4000]],
}
const NEW_SIZE_W := [0.45, 0.35, 0.2]       # chance of S / M / L
const NEW_GAP := 6
const NEW_TRIES := 10                      # spots tried per trial
const NEW_MAX := 4                         # at most this many of one type per biome
var _srng := RandomNumberGenerator.new()
var _arena_box := Rect2i()                 # rocky: the crab arena and a margin (no structure there)


func _structures_new() -> void:
	var types: Array = NEW_STRUCTS.get(biome, [])
	_arena_box = Rect2i()
	if biome == "rocky" and not _arena.is_empty():
		var ax: int = _arena.ax
		var afy: int = _arena.fy
		_arena_box = Rect2i(ax - ARENA_RX - 14, afy - ARENA_RY * 2 - 14, ARENA_RX * 2 + 28, ARENA_RY * 2 + 30)
	if types.is_empty():
		return
	_srng.seed = hash([_seed0, biome, "structures2"])
	var keep := rng
	rng = _srng
	var made: Array = []
	_why = {}
	var tiles := _struct_tiles()
	var counts := {}
	var order: Array = []                       # the types take turns until each has had its trials
	for ty in types:
		counts[ty[0]] = maxi(1, tiles / int(ty[3]))
	var left := true
	while left:
		left = false
		for ty in types:
			if int(counts[ty[0]]) > 0:
				counts[ty[0]] = int(counts[ty[0]]) - 1
				order.append(ty)
				left = true
	var built := {}
	for ty in order:
		if int(built.get(ty[0], 0)) >= NEW_MAX:
			continue
		var r := rng.randf()
		var k := 0 if r < NEW_SIZE_W[0] else (1 if r < NEW_SIZE_W[0] + NEW_SIZE_W[1] else 2)
		var sz: Array = ty[1][k]
		var chest: bool = rng.randf() < float(ty[2])
		var z := {}
		for tries in NEW_TRIES:                     # a few spots; a chest one that won't fit the
			if tries == NEW_TRIES / 2:              # chest spacing is built without its chest
				chest = false
			z = _struct_trial(str(ty[0]), int(sz[0]) / 2, int(sz[1]) / 2, chest)
			if not z.is_empty():
				break
		if z.is_empty():
			continue
		built[ty[0]] = int(built.get(ty[0], 0)) + 1
		z["size"] = k
		match str(ty[0]):
			"ruin":
				_ruin(z)
			"opening":
				_opening(z)
			"expedition":
				_expedition(z)
			"palace":
				_palace(z)
			"coral_temple":
				_coral_temple(z)
			"under_forest":
				_under_forest(z)
			"forager_camp":
				_forager_camp(z)
		_zones.append(z)
		made.append(z)
	for key in ["under", "under_open", "burrow", "coral_spot", "veg", "infest", "ceil"]:
		if _cells.has(key):
			_cells[key] = _cells[key].filter(func(q): return not solid.has(q))
	icicles = icicles.filter(func(ic): return ic.nodes.all(func(n): return is_instance_valid(n) and not n.is_queued_for_deletion()))
	rng = keep
	_arena_box = Rect2i()                       # (only for this biome's new structures)
	print("new structures %s (%d trials, dropped %s): %s" % [biome, order.size(), _why, made.map(func(m): return "%s/%s%s" % [m.kind, "SML"[int(m.size)], "+chest" if m.chest else ""])])


## A block / crafted wall that never touches protected ground.
func _blk(q: Vector2i, m: int) -> void:
	if not protected.has(q):
		solid[q] = m


func _clr(q: Vector2i) -> void:
	if not protected.has(q):
		solid.erase(q)


func _cwall(x0: int, y0: int, x1: int, y1: int, m: int) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			wall[Vector2i(x, y)] = m + NAT


## Clears what the biome's dressing left in a new structure's box (decor, rubble, stalactites).
func _clear_zone(rect: Rect2i) -> void:
	_clear_decor(func(q): return rect.has_point(q))


## A sprite prop that drops nothing (banners, flags, fences, lanterns, tables of the ruins): stands
## on floor cell f, or hangs under ceiling cell f. `frames` = a sheet's frame count (one is shown).
func _prop(path: String, f: Vector2i, hang := false, frames := 1, glow := "", light := Color(0, 0, 0, 0)) -> void:
	if not ResourceLoader.exists(path):
		return
	var tex: Texture2D = load(path)
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.centered = false
	sp.hframes = frames
	sp.frame = rng.randi() % frames
	var fw := tex.get_width() / frames
	sp.position = Vector2(f.x * TILE + TILE / 2 - fw / 2, (f.y + 1) * TILE if hang else f.y * TILE - tex.get_height() + 1)
	if not hang and (path.get_file().begins_with("flag_") or path.get_file().begins_with("white_flag")):
		sp.position.x = f.x * TILE + 2              # a flag's pole (its left 4 px) stands on the cell
	decor_back.add_child(sp)
	sp.set_meta("dkind", "ruin_prop")
	var nodes: Array = [sp]
	if frames > 1:
		_wavers.append(sp)                          # flags / banners ripple like placed ones
	if glow != "" and ResourceLoader.exists(glow):
		var g := Sprite2D.new()
		g.texture = load(glow)
		g.centered = false
		g.hframes = frames
		g.frame = sp.frame
		g.position = sp.position
		glow_layer.add_child(g)
		nodes.append(g)
		if frames > 1:
			_wavers.append(g)
	if light.a > 0.0 and _lights < MAX_LIGHTS:
		_lights += 1
		var l := PointLight2D.new()
		l.texture = _light_tex
		l.texture_scale = 0.5
		l.energy = 0.8
		l.color = Color(light.r, light.g, light.b)
		l.position = sp.position + Vector2(fw / 2.0, tex.get_height() / 2.0)
		decor_back.add_child(l)
		nodes.append(l)
	_register(f, nodes)


func _fence_row(x0: int, x1: int, f: int) -> void:
	for x in range(x0, x1 + 1):
		_prop("res://assets/items/fence/wood_fence_%d%d.png" % [0 if x == x0 else 1, 0 if x == x1 else 1], Vector2i(x, f))


## Rocky: a district of the drowned city, built square and true and broken in whole sections.
## S a pillared shrine, M a temple whose corner fell in (a wooden scaffold props it up), L the
## temple between two two-storey houses joined by a fenced walkway (one house's top caved in).
## Sandstone brick, marble columns floor to roof, beam lintels, banners, flags, merfolk and fish
## statues, gold rubble and broken brick where it fell. A chest some of the time (z.chest).
func _ruin(z: Dictionary) -> void:
	var c: Vector2i = z.c
	var k: int = z.size
	var w: int = z.rx * 2
	var h: int = z.ry * 2
	var fy: int = c.y + int(z.ry) - 3
	z["fy"] = fy
	var U: Dictionary = UNDERGROUND[biome]
	_cavern(Vector2(c.x, fy - h * 0.34), w / 2.0 - 3.0, h * 0.42)
	for x in range(c.x - w / 2 + 3, c.x + w / 2 - 3):          # a level floor, nothing hollow under it
		if not solid.has(Vector2i(x, fy - 1)):                 # (sandstone only where the hall is open)
			_blk(Vector2i(x, fy), Mat.SANDSTONE)
		elif not solid.has(Vector2i(x, fy)):
			_blk(Vector2i(x, fy), int(U.rock))
		_underside(x, fy, c.x, w, int(U.rock))
	z["rect"] = Rect2i(c.x - w / 2, fy - h + 4, w, h)
	_clear_zone(z.rect)
	var cx := c.x
	if k == 0:
		var top := _shrine(fy, cx, 9, 13, [cx - 7, cx - 3, cx + 3, cx + 7], Vector3i.ZERO)
		_put("ancient_merfolk", Vector2i(cx, fy - 2))
		_prop("res://assets/items/banner_blue_wave.png", Vector2i(cx - 5, top + 1), true, 6)
		_prop("res://assets/items/banner_blue_wave.png", Vector2i(cx + 5, top + 1), true, 6)
		_put("ancient_fish", Vector2i(cx + 10, fy - 1))        # on the plinth's lower step
		_put("gold_rubble", Vector2i(cx + 12, fy))
		if z.chest:
			loot_chest(Vector2i(cx - 13, fy - 1), biome)        # (the shrine's columns fill its inside)
	else:
		var half := 12
		var top := _shrine(fy, cx, half, 17, [cx - 10, cx - 6, cx + 6, cx + 10], Vector3i(cx + 8, cx + half + 1, fy - 12))
		_put("ancient_merfolk", Vector2i(cx, fy - 2))
		_put("ancient_fish", Vector2i(cx - 3, fy - 2))
		_put("ancient_fish", Vector2i(cx + 4, fy - 2))
		_put("ancient_lamp", Vector2i(cx - 8, fy - 2))
		_prop("res://assets/items/banner_red_wave.png", Vector2i(cx - 8, top + 1), true, 6)
		_prop("res://assets/items/banner_red_wave.png", Vector2i(cx - 4, top + 1), true, 6)
		var sx := cx + half + 1                                 # the scaffold under the fallen corner
		for y in range(fy - 12, fy):
			_blk(Vector2i(sx, y), Mat.BEAM)
		for x in range(cx + 7, sx + 1):
			_blk(Vector2i(x, fy - 12), Mat.DECK)
		_fence_row(cx + 8, sx - 1, fy - 12)
		_put("ruin_rubble", Vector2i(cx + 9, fy - 2))
		_put("gold_rubble", Vector2i(cx + 11, fy))
		_put("ruin_rubble", Vector2i(cx + 14, fy))
		_prop("res://assets/items/flag_red_wave.png", Vector2i(cx - half - 4, fy), false, 6)
		if z.chest:
			loot_chest(Vector2i(cx + 1, fy - 3), biome)
	if k == 2:
		_ruin_house(c.x - w / 2 + 5, c.x - w / 2 + 14, fy, false, cx)
		_ruin_house(c.x + w / 2 - 15, c.x + w / 2 - 6, fy, true, cx)
		for x in range(c.x - w / 2 + 15, cx - 13):              # the walkway to the temple
			_blk(Vector2i(x, fy - 7), Mat.DECK)
		_fence_row(c.x - w / 2 + 15, cx - 14, fy - 7)
	for x in range(c.x - w / 2 + 4, c.x + w / 2 - 4, 2):       # stalactites: natural rock only
		var y: int = fy - 4
		while y > fy - h and not solid.has(Vector2i(x, y)):
			y -= 1
		if solid.get(Vector2i(x, y), -1) == int(U.rock) and not solid.has(Vector2i(x, y + 2)) and rng.randf() < 0.3:
			_hang("stal_rocky", Vector2i(x, y))


## The shrine / temple block: a two-step plinth, crafted sandstone walls behind, marble columns
## (sandstone base and capital) from the plinth to a brick-and-beam entablature, an evenly stepped
## pediment. broken = (x0, x1, lowest row) of a corner that fell in as a whole (x1 = 0: none).
## Returns the entablature's top row.
func _shrine(fy: int, tx: int, half: int, height: int, cols: Array, broken: Vector3i) -> int:
	var top := fy - height
	for y in range(top - 3, fy - 1):                          # room for it (its own footprint only)
		for x in range(tx - half - 1, tx + half + 2):
			_clr(Vector2i(x, y))
	for i in 2:
		for x in range(tx - half - 1 + i, tx + half + 2 - i):
			_blk(Vector2i(x, fy - 1 - i), Mat.SANDSTONE)
	var base := fy - 2
	_cwall(tx - half + 1, top + 1, tx + half - 1, base - 1, Mat.SANDSTONE)
	for x in cols:
		for y in range(top + 2, base - 1):
			_blk(Vector2i(x, y), Mat.MARBLE)
		for dx in [-1, 0, 1]:
			_blk(Vector2i(x + dx, base - 1), Mat.SANDSTONE)
			_blk(Vector2i(x + dx, top + 2), Mat.SANDSTONE)
	for x in range(tx - half - 1, tx + half + 2):
		_blk(Vector2i(x, top), Mat.SANDSTONE)
		_blk(Vector2i(x, top + 1), Mat.BEAM if absi(x - tx) <= half else Mat.SANDSTONE)
	for i in range(1, 4):
		for x in range(tx - half + i * 2, tx + half - i * 2 + 1):
			_blk(Vector2i(x, top - i), Mat.SANDSTONE)
	if broken.y != 0:
		for y in range(top - 4, broken.z + 1):
			for x in range(broken.x, broken.y + 1):
				_clr(Vector2i(x, y))
		for x in range(broken.x, broken.y + 1):
			wall.erase(Vector2i(x, top + 1))
	return top



## A two-storey sandstone house of the drowned city: deck upper floor, windows in the crafted
## walls, a lantern and table on each floor, a yellow banner; `collapse` caves the top storey in.
func _ruin_house(x0: int, x1: int, fy: int, collapse: bool, cx: int) -> void:
	for st in 2:
		var f := fy - st * 6
		for y in range(f - 6, f):
			for x in [x0, x1]:
				var door: bool = st == 0 and y >= f - 3 and x == (x1 if x0 < cx else x0)
				if not door:
					_blk(Vector2i(x, y), Mat.SANDSTONE)
			for x in range(x0 + 1, x1):
				_clr(Vector2i(x, y))
				var win: bool = (x - x0) % 4 == 2 and (y == f - 4 or y == f - 3)
				if not win:
					wall[Vector2i(x, y)] = Mat.SANDSTONE + NAT
		for x in range(x0, x1 + 1):
			_blk(Vector2i(x, f - 6), Mat.DECK if st == 0 else Mat.SANDSTONE)
		_prop("res://assets/items/sandstone_table.png", Vector2i((x0 + x1) / 2, f))
		_prop("res://assets/items/sandstone_lantern.png", Vector2i((x0 + x1) / 2 + 2, f - 6), true, 1,
				"res://assets/items/sandstone_lantern_glow.png", Color(1.0, 0.8, 0.55))
	if collapse:
		for y in range(fy - 12, fy - 6):
			for x in range(x0 + 2, x1 + 1):
				_clr(Vector2i(x, y))
		for x in range(x0 + 2, x1):
			wall.erase(Vector2i(x, fy - 11))
		_put("ruin_rubble", Vector2i(x0 + 3, fy))
		_put("gold_rubble", Vector2i(x1 - 2, fy))
	_prop("res://assets/items/banner_yellow_wave.png", Vector2i(x0 + 1, fy - 12), true, 6)


## Rocky: a wider opening - a broad organic gallery with hourglass rock columns where stalactites
## met stalagmites, stalactites, and old marble bits on the floor. No chest.
func _opening(z: Dictionary) -> void:
	var c: Vector2i = z.c
	var k: int = z.size
	var rx: int = z.rx
	var ry: int = z.ry
	var U: Dictionary = UNDERGROUND[biome]
	_cavern(Vector2(c), rx - 3.0, ry - 3.0)
	z["fy"] = c.y + ry - 3
	z["rect"] = Rect2i(c.x - rx, c.y - ry, rx * 2, ry * 2)
	_clear_zone(z.rect)
	for i in k + 1:
		var x := c.x - rx + int((rx * 2.0) * (i + 1) / (k + 2)) + rng.randi_range(-2, 2)
		var top := c.y
		while top > c.y - ry and not solid.has(Vector2i(x, top)):
			top -= 1
		var bot := c.y
		while bot < c.y + ry and not solid.has(Vector2i(x, bot)):
			bot += 1
		if bot - top < 6:
			continue
		for y in range(top, bot + 1):
			var t := absf((y - (top + bot) / 2.0) / maxf(1.0, (bot - top) / 2.0))
			var wd := int(round(t * 2.4))
			for dx in range(-wd, wd + 1):
				_blk(Vector2i(x + dx, y), int(U.rock) if absi(dx) < wd or wd == 0 else Mat.PEBBLES)
	for x in range(c.x - rx + 3, c.x + rx - 3):
		var f := c.y
		while f < c.y + ry and not solid.has(Vector2i(x, f)):
			f += 1
		if solid.has(Vector2i(x, f)) and not solid.has(Vector2i(x, f - 1)) and rng.randf() < 0.12:
			_put("ancient_bits" if rng.randf() < 0.6 else "ancient_stump", Vector2i(x, f))
		var cy := c.y
		while cy > c.y - ry and not solid.has(Vector2i(x, cy)):
			cy -= 1
		if solid.get(Vector2i(x, cy), -1) == int(U.rock) and not solid.has(Vector2i(x, cy + 2)) and rng.randf() < 0.2:
			_hang("stal_rocky", Vector2i(x, cy))


## The usual start of a new structure: an organic hall round the floor (w x h*ch), a flat-floored
## room clear_h rows tall across its middle (tapering at the ends), a level floor at fy (floor_mat
## where the hall is open, the biome rock under it), its rect, and the biome's dressing cleared.
func _hall(z: Dictionary, floor_mat: int, ch := 0.42, clear_h := 7) -> int:
	var c: Vector2i = z.c
	var w: int = z.rx * 2
	var h: int = z.ry * 2
	var fy: int = c.y + int(z.ry) - 3
	z["fy"] = fy
	var rock := int(UNDERGROUND[biome].rock)
	_cavern(Vector2(c.x, fy - h * 0.34), w / 2.0 - 3.0, h * ch)
	var x0 := c.x - w / 2 + 3
	var x1 := c.x + w / 2 - 4
	for x in range(x0, x1 + 1):
		var edge := mini(x - x0, x1 - x)
		var hh := clear_h - maxi(0, 3 - edge) * 2
		for y in range(fy - hh, fy):
			_clr(Vector2i(x, y))
		if not solid.has(Vector2i(x, fy - 1)):
			_blk(Vector2i(x, fy), floor_mat)
		elif not solid.has(Vector2i(x, fy)):
			_blk(Vector2i(x, fy), rock)
		_underside(x, fy, c.x, w, rock)
	z["rect"] = Rect2i(c.x - w / 2, fy - h + 4, w, h)
	_clear_zone(z.rect)
	return fy


## Rock under a structure's floor down to whatever is below, deepest in the middle (a rounded,
## uneven underside where the floor crosses a cave, not a flat slab).
func _underside(x: int, fy: int, cx: int, w: int, rock: int) -> void:
	var t := absf(x - cx) / (w / 2.0)
	var depth := 3 + int(round(6.0 * (1.0 - t * t) + 1.5 * sin(x * 0.9)))
	for y in range(fy + 1, fy + 1 + depth):
		if solid.has(Vector2i(x, y)):
			break
		_blk(Vector2i(x, y), rock)


## Stalactites from the natural rock over a structure (never from what it built).
func _stals(z: Dictionary, fy: int, kind: String, chance := 0.3) -> void:
	var c: Vector2i = z.c
	var w: int = z.rx * 2
	var h: int = z.ry * 2
	var rock := int(UNDERGROUND[biome].rock)
	for x in range(c.x - w / 2 + 4, c.x + w / 2 - 4, 2):
		var y: int = fy - 4
		while y > fy - h and not solid.has(Vector2i(x, y)):
			y -= 1
		if solid.get(Vector2i(x, y), -1) == rock and not solid.has(Vector2i(x, y + 2)) and rng.randf() < chance:
			_hang(kind, Vector2i(x, y))


## A plain light (no sprite) at px, within the light budget.
func _lamp_at(px: Vector2, col: Color, sc := 0.5, en := 0.8) -> void:
	if _lights >= MAX_LIGHTS:
		return
	_lights += 1
	var l := PointLight2D.new()
	l.texture = _light_tex
	l.texture_scale = sc
	l.energy = en
	l.color = col
	l.position = px
	decor_back.add_child(l)


func _cell_px(c: Vector2i) -> Vector2:
	return Vector2(c.x * TILE + 4, c.y * TILE + 4)


## Arctic: a lost expedition's camp locked in the ice. A timber hut (beam frame, plank walls, pitched
## deck roof under snow-ice) with ice grown over its back corner; a fenced yard with a sled, crates
## and a white flag. M adds a scaffold over a dig pit with a rope down; L a second hut.
func _expedition(z: Dictionary) -> void:
	var c: Vector2i = z.c
	var k: int = z.size
	var w: int = z.rx * 2
	var fy := _hall(z, Mat.ICE, 0.42, 8)
	var hx := c.x - w / 2 + 5
	_hut(hx, hx + 9, fy, z.chest)
	for y in range(fy - 10, fy):                              # ice grown over the back corner
		for x in range(hx - 3, hx + 3):
			var d := Vector2((x - hx + 1) / 3.2, (y - fy + 5) / 5.5).length()
			if d < 1.0 + 0.25 * sin(x * 1.7 + y * 0.9) and not (x > hx and y > fy - 8):
				_blk(Vector2i(x, y), Mat.BLUEICE if (x + y) % 5 else Mat.ICE)
	var yard := hx + 12
	_fence_row(yard, yard + 2, fy)
	_put("sled", Vector2i(yard + 5, fy))
	_put("frozen_crate", Vector2i(yard + 8, fy))
	_prop("res://assets/items/white_flag_wave.png", Vector2i(yard + 10, fy), false, 6, "res://assets/items/white_flag_wave_glow.png")
	if k >= 1:                                                # a scaffold over a dig pit
		var px := c.x + w / 2 - 12
		for x in range(px, px + 5):
			for y in range(fy, fy + 3):
				_clr(Vector2i(x, y))
		for y in range(fy - 6, fy):
			_blk(Vector2i(px - 1, y), Mat.BEAM)
			_blk(Vector2i(px + 5, y), Mat.BEAM)
		for x in range(px - 1, px + 6):
			_blk(Vector2i(x, fy - 6), Mat.DECK)
		_fence_row(px, px + 4, fy - 6)
		for y in range(fy - 5, fy + 3):
			ropes[Vector2i(px + 2, y)] = "kelp_rope"
		_put("frozen_crate", Vector2i(px + 4, fy + 3))
	if k == 2:
		_hut(c.x + 2, c.x + 10, fy, false)
	_stals(z, fy, "stal_arctic", 0.3)


func _hut(x0: int, x1: int, fy: int, chest: bool) -> void:
	for y in range(fy - 11, fy):
		for x in range(x0 - 1, x1 + 2):
			_clr(Vector2i(x, y))
	for y in range(fy - 7, fy):
		for x in [x0, x1]:
			if not (x == x1 and y >= fy - 3):                  # the door side
				_blk(Vector2i(x, y), Mat.BEAM)
	_cwall(x0 + 1, fy - 7, x1 - 1, fy - 1, Mat.HULL)
	for x in range(x0, x1 + 1):
		_blk(Vector2i(x, fy - 7), Mat.BEAM)
	for i in range(1, 4):                                     # pitched plank roof
		for x in range(x0 - 1 + i, x1 + 2 - i):
			_blk(Vector2i(x, fy - 7 - i), Mat.DECK)
		_blk(Vector2i(x0 - 1 + i, fy - 8 - i), Mat.ICE)        # snow-ice on its steps
		_blk(Vector2i(x1 + 1 - i, fy - 8 - i), Mat.ICE)
	for x in range(x0 + 2, x1 - 1):
		_blk(Vector2i(x, fy - 11), Mat.ICE)
	var mid := (x0 + x1) / 2
	_prop("res://assets/items/wood_table.png", Vector2i(x0 + 3, fy))
	_prop("res://assets/items/wood_chair.png", Vector2i(x0 + 1, fy))
	_prop("res://assets/items/frost_lantern.png", Vector2i(mid, fy - 7), true, 1,
			"res://assets/items/frost_lantern_glow.png", Color(0.6, 0.8, 1.0))
	if chest:
		loot_chest(Vector2i(x0 + 6, fy - 1), biome)


## Arctic: a ruined palace of blue ice and frost brick - the throne hall (throne, ice pillars, a
## glacial chandelier, a broken gap in its stepped roof); M adds two spires; L two more and a gallery
## with broken pillars on the roof.
func _palace(z: Dictionary) -> void:
	var c: Vector2i = z.c
	var k: int = z.size
	var w: int = z.rx * 2
	var fy := _hall(z, Mat.FROSTBRICK, 0.46, 12)
	var cx := c.x
	var hx := 8 if k == 0 else 10
	for x in range(c.x - w / 2 + 3, c.x + w / 2 - 3):
		_blk(Vector2i(x, fy), Mat.FROSTBRICK)
		_blk(Vector2i(x, fy + 1), Mat.FROSTBRICK)
	for y in range(fy - 16, fy):
		for x in range(cx - hx - 1, cx + hx + 2):
			_clr(Vector2i(x, y))
	for y in range(fy - 11, fy):
		for x in range(cx - hx, cx + hx + 1):
			if (x == cx - hx or x == cx + hx) and y < fy - 4:
				_blk(Vector2i(x, y), Mat.BLUEICE)
			wall[Vector2i(x, y)] = Mat.FROSTBRICK + NAT
	for i in 4:
		for x in range(cx - hx + i, cx + hx + 1 - i):
			if not (i == 0 and (x == cx + 4 or x == cx + 5)):
				_blk(Vector2i(x, fy - 12 - i), Mat.BLUEICE)
	_put("ice_throne", Vector2i(cx, fy))
	_put("ice_pillar", Vector2i(cx - hx + 3, fy))
	_put("ice_pillar", Vector2i(cx + hx - 3, fy))
	_prop("res://assets/items/glacial_chandelier.png", Vector2i(cx, fy - 12), true, 1,
			"res://assets/items/glacial_chandelier_glow.png", Color(0.55, 0.75, 1.0))
	if z.chest:
		loot_chest(Vector2i(cx + 3, fy - 1), biome)
	if k >= 1:
		_spire(cx - hx - 4, fy - 22, fy)
		_spire(cx + hx + 4, fy - 20, fy)
	if k == 2:
		_spire(c.x - w / 2 + 6, fy - 14, fy)
		_spire(c.x + w / 2 - 7, fy - 15, fy)
		for x in range(cx - hx + 3, cx + hx - 2):
			_blk(Vector2i(x, fy - 16), Mat.FROSTBRICK)
		_put("ice_pillar", Vector2i(cx - 5, fy - 16))
		_put("ice_pillar", Vector2i(cx + 5, fy - 16))
	_stals(z, fy, "stal_arctic", 0.25)


func _spire(x: int, top: int, fy: int) -> void:
	for y in range(top, fy):
		var wd := maxi(0, (y - top) / 5)
		for xx in range(x - wd, x + wd + 1):
			_blk(Vector2i(xx, y), Mat.BLUEICE if absi(xx - x) == wd else Mat.FROSTBRICK)
	_blk(Vector2i(x, top - 1), Mat.ICE)


## Reef: a sunken temple of coral brick in a timber frame - beam walls, deck floors, coral doors in
## the ground-floor doorways, coral table and chairs, blue banners, chains from the ceiling with
## coral lanterns, the glowing coral altar (upstairs in M / L). A Coral Platform half the time, an
## Anvil one time in ten. L adds a broken side gallery; glowing coral has grown round it.
func _coral_temple(z: Dictionary) -> void:
	var c: Vector2i = z.c
	var k: int = z.size
	var w: int = z.rx * 2
	var fy := _hall(z, int(UNDERGROUND[biome].rock), 0.45, 9)
	var cx := c.x
	var hw := 9 if k == 0 else 10
	var floors: Array = [fy] if k == 0 else [fy, fy - 10]
	var roof: int = floors[-1] - 10
	for y in range(roof - 4, fy):
		for x in range(cx - hw - 1, cx + hw + 2):
			_clr(Vector2i(x, y))
	var lamp := "res://assets/items/coral_lantern.png"
	var lamp_g := "res://assets/items/coral_lantern_glow.png"
	for i in floors.size():
		var f: int = floors[i]
		_cwall(cx - hw + 1, f - 9, cx + hw - 1, f - 1, Mat.CORALBRICK)
		for y in range(f - 9, f):
			for x in [cx - hw, cx + hw]:
				if not (i == 0 and y >= f - 3):              # ground-floor doorways
					_blk(Vector2i(x, y), Mat.BEAM)
		for x in range(cx - hw, cx + hw + 1):
			_blk(Vector2i(x, f - 10), Mat.CORALBRICK if i == floors.size() - 1 else Mat.DECK)
		if i == 0 and k > 0:
			for x in [cx + 6, cx + 7]:
				_clr(Vector2i(x, f - 10))                       # a hatch up to the next floor
		for bx in [cx - 6, cx + 6]:
			_prop("res://assets/items/banner_blue_wave.png", Vector2i(bx, f - 10), true, 6)
		for j in 3:
			var x: int = [cx - 8, cx - 1, cx + 8][j]
			var n := 2 if j == 1 else 3
			for y in range(f - 9, f - 9 + n):
				ropes[Vector2i(x, y)] = "chain"
			if j != 1:
				_prop(lamp, Vector2i(x, f - 10 + n), true, 1, lamp_g, Color(1.0, 0.65, 0.85))
	for i in range(1, 4):                                     # stepped brick roof
		for x in range(cx - hw + i * 2, cx + hw - i * 2 + 1):
			_blk(Vector2i(x, roof - i), Mat.CORALBRICK)
	place_object(Vector2i(cx - hw, fy - 1), "coral_door", true)
	place_object(Vector2i(cx + hw, fy - 1), "coral_door", true)
	var plat := rng.randf() < 0.5
	var anvil := rng.randf() < 0.1
	if k == 0:
		_put("coral_altar", Vector2i(cx, fy))
		_prop("res://assets/items/coral_chair.png", Vector2i(cx - 7, fy))
		_prop("res://assets/items/coral_table.png", Vector2i(cx - 5, fy))
		_prop("res://assets/items/coral_chair.png", Vector2i(cx - 3, fy))
		if z.chest:
			loot_chest(Vector2i(cx + 3, fy - 1), biome)
		if plat:
			place_object(Vector2i(cx + 6, fy - 1), "coral_shelf", true)
		elif anvil:
			place_object(Vector2i(cx + 6, fy - 1), "anvil", true)
	else:
		_prop("res://assets/items/coral_chair.png", Vector2i(cx - 8, fy))
		_prop("res://assets/items/coral_table.png", Vector2i(cx - 6, fy))
		_prop("res://assets/items/coral_chair.png", Vector2i(cx - 4, fy))
		if z.chest:
			loot_chest(Vector2i(cx, fy - 1), biome)
		if plat:
			place_object(Vector2i(cx + 3, fy - 1), "coral_shelf", true)
		if anvil:
			place_object(Vector2i(cx + 6, fy - 1), "anvil", true)
		var up: int = floors[1]
		_put("coral_altar", Vector2i(cx, up))
		_put("reef_pillar", Vector2i(cx - 4, up))
		_put("reef_pillar", Vector2i(cx + 4, up))
	var out_x1 := c.x + w / 2 - 4
	if k == 2:                                                # the broken side gallery
		var gx := cx + hw + 1
		for y in range(fy - 7, fy):
			for x in range(gx, gx + 10):
				_clr(Vector2i(x, y))
		_cwall(gx, fy - 7, gx + 5, fy - 1, Mat.CORALBRICK)
		for x in range(gx, gx + 5):
			_blk(Vector2i(x, fy - 8), Mat.CORALBRICK)
		for y in range(fy - 8, fy):
			_blk(Vector2i(gx + 10, y), Mat.BEAM)
	for x in range(c.x - w / 2 + 4, out_x1):                  # glowing coral grown round it
		if absi(x - cx) <= hw + 1 or rng.randf() > 0.4:
			continue
		var f := Vector2i(x, fy)
		while f.y > fy - 6 and solid.has(f + Vector2i.UP):
			f.y -= 1
		_put("glow" if rng.randf() < 0.6 else "coral", f)
	_stals(z, fy, "stal_reef", 0.3)


## Kelp: an underground forest - wooden trees (beam trunks thinning upward, roots over the floor,
## branches) with plant-mush canopies (nothing grows on top of them: bare_mush), soft light under
## each canopy and undergrowth on the floor. L has a treehouse with a rope up to it.
func _under_forest(z: Dictionary) -> void:
	var c: Vector2i = z.c
	var k: int = z.size
	var fy := _hall(z, Mat.PLANTMUSH, 0.45, 8)
	var xs: Array = [[-7, 5], [-15, -4, 10], [-24, -13, -1, 12, 23]][k]
	var hs: Array = [[12, 9], [14, 10, 16], [12, 17, 10, 19, 11]][k]
	for i in xs.size():
		_tree(c.x + int(xs[i]), fy, int(hs[i]), 3 if int(hs[i]) > 12 else 2)
	if k == 2:                                                # the treehouse in the tallest
		var tx: int = c.x + int(xs[3])
		var py := fy - 11
		for x in range(tx - 4, tx + 6):
			_blk(Vector2i(x, py), Mat.DECK)
			for y in range(py - 3, py):
				if x < tx or x > tx + 1:
					_clr(Vector2i(x, y))
		_fence_row(tx - 4, tx - 3, py)
		_fence_row(tx + 5, tx + 5, py)
		for y in range(py + 1, fy):
			ropes[Vector2i(tx - 3, y)] = "kelp_rope"
		_lamp_at(_cell_px(Vector2i(tx + 3, py - 2)), Color(1.0, 0.85, 0.55), 0.45, 0.7)
		if z.chest:
			loot_chest(Vector2i(tx + 2, py - 1), biome)
	elif z.chest:
		loot_chest(Vector2i(c.x + int(xs[1 if k == 1 else 0]) + 3, fy - 1), biome)
	var w: int = z.rx * 2
	var under := ["leafy", "leafy", "kelp_tall", "algae_clump", "leafy_glow", "kelp_glow"]
	for x in range(c.x - w / 2 + 4, c.x + w / 2 - 4):
		if rng.randf() < 0.35:
			_put(under[rng.randi() % under.size()], Vector2i(x, fy))


func _tree(x: int, fy: int, height: int, spread: int) -> void:
	var top := fy - height
	for y in range(top, fy):
		_blk(Vector2i(x, y), Mat.BEAM)
		if y > top + height / 3:
			_blk(Vector2i(x + 1, y), Mat.BEAM)
	for d in [-1, 1]:                                         # roots
		var n := rng.randi_range(2, 4)
		for i in range(1, n + 1):
			_blk(Vector2i(x + (0 if d < 0 else 1) + d * i, fy - (1 if i < n else 0)), Mat.BEAM)
	var tips: Array = []
	for b in spread:                                          # branches
		var d := -1 if b % 2 == 0 else 1
		var y0 := top + 2 + b * maxi(2, height / (spread + 2))
		var L := rng.randi_range(3, 5)
		for i in range(1, L + 1):
			_blk(Vector2i(x + (0 if d < 0 else 1) + d * i, y0 - i / 2), Mat.BEAM)
		tips.append(Vector2i(x + (0 if d < 0 else 1) + d * L, y0 - L / 2))
	tips.append(Vector2i(x, top))
	for t in tips:                                            # plant-mush canopies, bare on top
		for dy in range(-2, 1):
			for dx in range(-2, 3):
				if absi(dx) + absi(dy) <= 3 and rng.randf() < 0.85:
					var q: Vector2i = t + Vector2i(dx, dy - 1)
					if not solid.has(q):
						_blk(q, Mat.PLANTMUSH)
						bare_mush[q] = true
		_lamp_at(_cell_px(t + Vector2i.DOWN), Color(0.45, 0.9, 0.5), 0.45, 0.7)


## Kelp: a forager's camp - a deck platform with a post and fence, table and chair, a lantern on a
## rope from the roof, a green flag, fenced plant-mush plots of kelp and a few crates.
func _forager_camp(z: Dictionary) -> void:
	var c: Vector2i = z.c
	var k: int = z.size
	var w: int = z.rx * 2
	var fy := _hall(z, Mat.HARDSAND, 0.36, 6)
	var x0 := c.x - w / 2
	for x in range(x0 + 6, c.x + 3):
		_blk(Vector2i(x, fy - 1), Mat.DECK)
	for y in range(fy - 3, fy - 1):
		_blk(Vector2i(x0 + 6, y), Mat.BEAM)
	_fence_row(x0 + 7, x0 + 9, fy - 1)
	_prop("res://assets/items/wood_chair.png", Vector2i(x0 + 10, fy - 1))
	_prop("res://assets/items/wood_table.png", Vector2i(x0 + 12, fy - 1))
	if z.chest:
		loot_chest(Vector2i(c.x - 2, fy - 2), biome)
	var lx := x0 + 14                                         # a lantern on a rope from the roof
	var cy := fy - 3
	while cy > fy - 16 and not solid.has(Vector2i(lx, cy)):
		cy -= 1
	if solid.has(Vector2i(lx, cy)):
		var n := mini(5, fy - 5 - cy)
		if n > 0:
			for y in range(cy + 1, cy + 1 + n):
				ropes[Vector2i(lx, y)] = "kelp_rope"
			_prop("res://assets/items/glow_lantern.png", Vector2i(lx, cy + n), true, 1,
					"res://assets/items/glow_lantern_glow.png", Color(1.0, 0.85, 0.55))
	_prop("res://assets/items/flag_green_wave.png", Vector2i(c.x + 4, fy), false, 6, "res://assets/items/flag_green_wave_glow.png")
	var plots: Array = [6, 12, 18].slice(0, k + 1)
	for p in plots:
		var px: int = c.x + int(p)
		for dx in 4:
			_blk(Vector2i(px + dx, fy), Mat.PLANTMUSH)
			_put("kelp", Vector2i(px + dx, fy))
		_fence_row(px - 1, px - 1, fy)
	for i in k + 1:
		_put("crate", Vector2i(x0 + 4 + i * 2, fy))


# =================================================================== Dark Caverns structures
## Built by _dark_structs (end of _dark_carve, own rng) in the bottom DARK rows, away from the
## grouper nests: [kind, S / M / L [w, h], chest chance (M / L only)]. Small rooms (at most ~10 tall).
const DARK_STRUCTS := [["obelisk_grotto", [[18, 12], [22, 13], [26, 14]], 0.4],
	["lantern_hall", [[22, 13], [30, 13], [38, 13]], 0.0]]


func _dark_structs() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed0, "dark_structs"])
	var keep := rng
	rng = r
	var made: Array = []
	var trials := maxi(4, W / 110)
	for t in trials:
		var ty: Array = DARK_STRUCTS[t % 2]
		var rr := r.randf()
		var k := 0 if rr < NEW_SIZE_W[0] else (1 if rr < NEW_SIZE_W[0] + NEW_SIZE_W[1] else 2)
		var sz: Array = ty[1][k]
		var w: int = sz[0]
		var h: int = sz[1]
		var x := r.randi_range(w / 2 + 4, W - w / 2 - 5)
		var top := 0
		for xx in [x - w / 2, x, x + w / 2]:
			top = maxi(top, int(dark_top[xx]) + DARK_STRIP + h + 1)
		var bot := H - DARK_STRIP - 4
		var chest: bool = k >= 1 and r.randf() < float(ty[2])
		if bot < top:
			continue
		var fy := r.randi_range(top, bot)
		var rect := Rect2i(x - w / 2, fy - h + 1, w, h + 2)
		var ok := true
		for o in made:
			if _rect_gap(rect, o.rect) < (STRUCT_GAP_OTHER if chest and o.chest else NEW_GAP):
				ok = false
		for yy in range(rect.position.y - 2, rect.end.y + 2, 2):
			for xx in range(rect.position.x - 2, rect.end.x + 2, 2):
				var q := Vector2i(xx, yy)
				if _nest_cells.has(q) or protected.has(q) or objects.has(q):
					ok = false
		if not ok:
			continue
		var z := {"kind": ty[0], "c": Vector2i(x, fy - 3), "rect": rect, "fy": fy, "size": k, "chest": chest, "w": w, "h": h}
		_dark_room(z)
		if ty[0] == "obelisk_grotto":
			_obelisk_grotto(z)
		else:
			_lantern_hall(z)
		made.append(z)
		structures.append({"kind": ty[0], "biome": "dark", "c": Vector2i(x, fy - 2)})
	rng = keep
	print("dark structures: %s" % [made.map(func(m): return "%s/%s%s" % [m.kind, "SML"[int(m.size)], "+chest" if m.chest else ""])])


func _dark_room(z: Dictionary) -> void:
	var x: int = z.c.x
	var fy: int = z.fy
	var w: int = z.w
	var h: int = z.h
	for xx in range(x - w / 2, x + w / 2 + 1):                # a shell of darkstone first, so the
		for y in range(fy - h + 1, fy + 3):                   # room has a roof and walls
			var q := Vector2i(xx, y)
			if not _nest_cells.has(q) and not protected.has(q):
				solid[q] = Mat.DARKSTONE
	_cavern(Vector2(x, fy - 4), w / 2.0 - 3.0, 4.6 if z.kind == "obelisk_grotto" else 3.6, 0)
	for xx in range(x - w / 2 + 2, x + w / 2 - 2):
		for y in range(fy - 3, fy):
			_clr(Vector2i(xx, y))
		for y in range(fy, fy + 3):
			_blk(Vector2i(xx, y), Mat.DARKSTONE)
	for side in [-1, 1]:                                      # a doorway out at each end
		var xx: int = x + side * (w / 2 - 3)
		for i in 16:
			for y in range(fy - 3, fy):
				_clr(Vector2i(xx, y))
			xx += side
			if i > 3 and not solid.has(Vector2i(xx, fy - 2)) and not solid.has(Vector2i(xx, fy - 1)):
				break
	_clear_zone(z.rect)


## A crystal grotto: a rune-lit obelisk on a darkstone step, every floor spot packed with julium
## (real, mineable ore) and crystals hanging from the roof. A chest some of the time (M / L).
func _obelisk_grotto(z: Dictionary) -> void:
	var x: int = z.c.x
	var fy: int = z.fy
	var w: int = z.w
	var h: int = z.h
	for xx in range(x - 2, x + 3):
		_blk(Vector2i(xx, fy - 1), Mat.DARKSTONE)
	_put("obelisk", Vector2i(x, fy - 1))
	_lamp_at(_cell_px(Vector2i(x, fy - 4)), Color(0.5, 1.0, 0.9), 0.9, 1.1)
	for xx in range(x - w / 2 + 3, x + w / 2 - 3):
		if absi(xx - x) <= 2 or (z.chest and (xx == x + 3 or xx == x + 4)):
			continue
		if not solid.has(Vector2i(xx, fy - 1)):
			_put_julium(Vector2i(xx, fy), rng.randi_range(0, 2))
		var cy := fy - 2
		while cy > fy - h and not solid.has(Vector2i(xx, cy)):
			cy -= 1
		if solid.has(Vector2i(xx, cy)) and rng.randf() < 0.7:
			_hang_julium(Vector2i(xx, cy))
	if z.chest:
		loot_chest(Vector2i(x + 3, fy - 1), _biome_at(x))


## A julium cluster hanging from a roof cell (looks only: it drops nothing).
func _hang_julium(c: Vector2i) -> void:
	if deco.has(c) or solid.has(c + Vector2i.DOWN):
		return
	var list: Array = _julium_defs(rng.randi_range(0, 1))
	if list.is_empty():
		return
	var d: Dictionary = list[rng.randi() % list.size()]
	var s := Sprite2D.new()
	s.texture = d.tex
	s.centered = false
	s.flip_v = true
	s.position = Vector2(c.x * TILE + TILE / 2 - int(d.w) / 2, (c.y + 1) * TILE - 1)
	s.set_meta("dkind", "ruin_prop")
	decor_back.add_child(s)
	var nodes: Array = [s]
	if d.glow:
		var g := Sprite2D.new()
		g.texture = d.glow_tex
		g.centered = false
		g.flip_v = true
		g.position = s.position
		glow_layer.add_child(g)
		nodes.append(g)
	_register(c, nodes)


## A low hall lit only by angler lures hanging from its roof, bones and stalagmites on the floor.
func _lantern_hall(z: Dictionary) -> void:
	var x: int = z.c.x
	var fy: int = z.fy
	var w: int = z.w
	for xx in range(x - w / 2 + 4, x + w / 2 - 4, 2):
		var cy := fy - 2
		while cy > fy - 10 and not solid.has(Vector2i(xx, cy)):
			cy -= 1
		if solid.has(Vector2i(xx, cy)) and rng.randf() < 0.8 and _hang("lure", Vector2i(xx, cy)):
			_lamp_at(_cell_px(Vector2i(xx, cy + 3)), Color(1.0, 0.82, 0.4), 0.4, 0.7)
	for xx in range(x - w / 2 + 3, x + w / 2 - 3, 3):
		if rng.randf() < 0.4:
			_put("stalag_dark" if rng.randf() < 0.5 else "nest_bones", Vector2i(xx, fy))


func _biome_at(x: int) -> String:
	return str(LAYOUT[clampi(x / CHUNK, 0, LAYOUT.size() - 1)]) if full else biome


# =================================================================== surface extras
## Surface landmarks added after a chunk is generated, with their own rng (the rest of the chunk
## is as before): statues and sandstone pillars here and there (reef, kelp, rocky), sand castles
## with coloured flags (reef, kelp, wrecks), the Kelp Forest's deep overgrown cave opening and its
## two plant-mush trees (one large, one small), gold debris round the Wrecks' ships.
var _surf_used: Array = []
const CASTLES := [
	[".F...", ".#.#.", ".###.", ".###.", "#####"],
	["F.......F", "#.#...#.#", "###...###", "###.#.###", "#########", "#########"],
	[".....F.....", "....#.#....", ".F..###..F.", ".#.#####.#.", ".#########.", "###########", "###########"],
]
const CASTLE_FLAGS := ["red", "blue", "yellow", "green", "purple"]


func _surface_extras() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed0, biome, "surface2"])
	var keep := rng
	rng = r
	_surf_used = []
	if biome == "reef" and _arch_x >= 0:
		_surf_used.append([_arch_x - 15, _arch_x + 15])
	if biome == "kelp":
		_kelp_cave()
		_mush_trees()
	if biome in ["reef", "kelp", "rocky"]:
		_surface_relics(3)
	if biome in ["reef", "kelp", "wrecks"]:
		_sand_castles(1 + (1 if rng.randf() < 0.5 else 0))
	if biome == "wrecks":
		_wreck_gold()
		_wreck_seabed()                 # last, so the extras above keep their draws
	rng = keep


## The Wrecks seabed: patches of bleached coral (dull white copies of the reef coral, decor kinds
## bleached / bleached_big; they break like coral but drop nothing and grow back) and more bones
## (bones, bone_heap, now and then a giant bone_big), on open sand only, never on ships.
const BLEACH_PATCH := 0.14         # chance a column starts a coral patch
const BLEACH_FILL := 0.75          # share of a patch's columns that get coral
const SEABED_BONES := 0.035       # chance per surface column of bones between the patches
const SEABED_FLOOR := [Mat.WRECKSAND, Mat.SAND, Mat.HARDSAND, Mat.GRAVEROCK, Mat.SILT]


func _wreck_seabed() -> void:
	var left := 0
	var x := 2
	while x < W - 2:
		var f := Vector2i(x, surface[x])
		var ok := _seabed_ok(f)
		if left == 0 and ok and rng.randf() < BLEACH_PATCH:
			left = rng.randi_range(4, 11)
		if left > 0:
			left -= 1
			if ok and rng.randf() < BLEACH_FILL:
				var big := rng.randf() < 0.18 and _flat_run(f, 3)
				_put("bleached_big" if big else "bleached", f)
		elif ok:
			var r := rng.randf()
			if r < 0.006 and _flat_run(f, 6):
				_put("bone_big", f)
				x += 4
			elif r < 0.02 and _flat_run(f, 3):
				_put("bone_heap", f)
			elif r < SEABED_BONES:
				_put("bones", f)
		x += 1


func _seabed_ok(f: Vector2i) -> bool:
	if not in_world(f) or not solid.has(f) or not int(solid[f]) in SEABED_FLOOR:
		return false
	if solid.has(f + Vector2i.UP) or deco.has(f) or objects.has(f + Vector2i.UP) or no_build.has(f + Vector2i.UP):
		return false
	for u in _surf_used:
		if f.x >= int(u[0]) and f.x <= int(u[1]):
			return false
	return true


## n columns either side of f are floor at the same height with open water above.
func _flat_run(f: Vector2i, n: int) -> bool:
	for dx in range(-n, n + 1):
		var c := f + Vector2i(dx, 0)
		if not solid.has(c) or solid.has(c + Vector2i.UP) or objects.has(c + Vector2i.UP):
			return false
	return true


## A stretch of seabed wid wide (bumps of at most 2) with need_up rows of open water over it, away
## from spawn and from the other extras; returns its left x or -1.
func _surf_spot(wid: int, need_up: int) -> int:
	for t in 60:
		var x0 := rng.randi_range(12, W - 13 - wid)
		if absi(x0 + wid / 2 - W / 2) < 18 + wid / 2:
			continue
		var lo := 99999
		var hi := -1
		var ok := true
		for x in range(x0, x0 + wid):
			var g := int(surface[x])
			lo = mini(lo, g)
			hi = maxi(hi, g)
			if not solid.has(Vector2i(x, g)) or int(solid[Vector2i(x, g)]) in WOOD or protected.has(Vector2i(x, g)) \
					or no_build.has(Vector2i(x, g - 1)) or objects.has(Vector2i(x, g - 1)):
				ok = false
				break
		if not ok or hi - lo > 2:
			continue
		for x in range(x0 - 1, x0 + wid + 1):
			for y in range(lo - need_up, lo):
				if solid.has(Vector2i(x, y)) or ropes.has(Vector2i(x, y)) or objects.has(Vector2i(x, y)):
					ok = false
		for u in _surf_used:
			if x0 - 4 < int(u[1]) and x0 + wid + 4 > int(u[0]):
				ok = false
		if ok:
			_surf_used.append([x0, x0 + wid])
			return x0
	return -1


## The ground row under a spot from _surf_spot: dips filled with sand, decor and giant kelp cleared.
func _span_ground(x0: int, wid: int, up := 12) -> int:
	var g := 99999
	for x in range(x0, x0 + wid):
		g = mini(g, int(surface[x]))
	for x in range(x0, x0 + wid):
		for y in range(g, int(surface[x])):
			solid[Vector2i(x, y)] = Mat.SAND
	_clear_decor(func(q): return q.x >= x0 - 1 and q.x <= x0 + wid and q.y >= g - up and q.y <= g + 1)
	for kp in kelps.duplicate():
		var kx: float = kp.position.x / TILE
		if kx >= x0 - 2 and kx <= x0 + wid + 2:
			kelps.erase(kp)
			kp.queue_free()
	return g


func _sand_castles(n: int) -> void:
	for i in n:
		var t: Array = CASTLES[rng.randi() % CASTLES.size()]
		var wid: int = str(t[0]).length()
		var x0 := _surf_spot(wid, t.size() + 4)
		if x0 < 0:
			continue
		var g := _span_ground(x0, wid, t.size() + 4)
		for row in t.size():
			var line: String = t[t.size() - 1 - row]          # bottom row first
			for dx in wid:
				var q := Vector2i(x0 + dx, g - 1 - row)
				if line[dx] == "#":
					solid[q] = Mat.SAND
				elif line[dx] == "F":
					var col: String = CASTLE_FLAGS[rng.randi() % CASTLE_FLAGS.size()]
					_prop("res://assets/items/flag_%s_wave.png" % col, q + Vector2i.DOWN, false, 6,
							"res://assets/items/flag_%s_wave_glow.png" % col)
		_zones_extra.append({"kind": "sand_castle", "c": Vector2i(x0 + wid / 2, g - t.size() - 2)})


func _surface_relics(n: int) -> void:
	for i in n:
		if rng.randf() < 0.5:                                 # a statue
			var x0 := _surf_spot(3, 7)
			if x0 < 0:
				continue
			var g := _span_ground(x0, 3)
			_put("ancient_merfolk" if rng.randf() < 0.6 else "ancient_fish", Vector2i(x0 + 1, g))
		else:                                                 # a sandstone pillar, some broken
			var hgt := rng.randi_range(3, 6)
			var x0 := _surf_spot(3, hgt + 3)
			if x0 < 0:
				continue
			var g := _span_ground(x0, 3)
			for dx in 3:
				solid[Vector2i(x0 + dx, g - 1)] = Mat.SANDSTONE
			for y in range(g - 1 - hgt, g - 1):
				solid[Vector2i(x0 + 1, y)] = Mat.SANDSTONE
			if rng.randf() < 0.6:
				for dx in 3:
					solid[Vector2i(x0 + dx, g - 2 - hgt)] = Mat.SANDSTONE
			else:
				var rx := x0 + (3 if rng.randf() < 0.5 else -1)
				_put("ruin_rubble", Vector2i(rx, int(surface[rx])))


## Kelp: two trees on the seabed (one large, one small): a bending wooden trunk (beam) with a flared
## foot, side boughs (large) and lumpy plant-mush canopies with nothing growing on them.
func _mush_trees() -> void:
	for big in [true, false]:
		var wid := 17 if big else 11
		var ht := 16 if big else 9
		var x0 := _surf_spot(wid, ht + 6)
		if x0 < 0:
			continue
		var g := _span_ground(x0, wid, ht + 6)
		_mush_tree(x0 + wid / 2, g, ht, big)


func _mush_tree(x: int, g: int, ht: int, big: bool) -> void:
	var put := func(q: Vector2i) -> void:                    # canopy: plant mush, nothing grows on it
		solid[q] = Mat.PLANTMUSH
		bare_mush[q] = true
	var wood := func(q: Vector2i) -> void:                   # trunk, foot and boughs: wooden beam
		solid[q] = Mat.BEAM
	var bend := 1.6 if big else 0.9
	var tw := 2 if big else 1
	var xs := {}
	for i in ht:
		var y := g - 1 - i
		var xo := x + int(round(sin(i * 0.28) * bend))
		xs[y] = xo
		for dx in tw:
			wood.call(Vector2i(xo + dx, y))
	for dx in range(-2, tw + 2):                              # flared foot
		wood.call(Vector2i(x + dx, g - 1))
	for dx in range(-1, tw + 1):
		wood.call(Vector2i(x + dx, g - 2))
	var crowns: Array = [[Vector2i(int(xs[g - ht]) + tw / 2, g - ht), 7.0 if big else 4.5, 3.6 if big else 2.6]]
	if big:
		for b in [[-1, 0.55], [1, 0.75]]:                     # two side boughs
			var y0: int = g - int(ht * float(b[1]))
			var bx: int = int(xs[y0]) + (0 if int(b[0]) < 0 else tw - 1)
			var L := 4
			for i in range(1, L + 1):
				wood.call(Vector2i(bx + int(b[0]) * i, y0 - i / 2))
			crowns.append([Vector2i(bx + int(b[0]) * L, y0 - L / 2 - 1), 3.2, 2.0])
	for cr in crowns:
		var cc: Vector2i = cr[0]
		var rx: float = cr[1]
		var ry: float = cr[2]
		for y in range(int(cc.y - ry - 1), int(cc.y + ry + 2)):
			for xx in range(int(cc.x - rx - 1), int(cc.x + rx + 2)):
				var dx := (xx - cc.x) / rx
				var dy := (y - cc.y) / ry
				if dx * dx + dy * dy < 1.0 + 0.22 * sin(xx * 1.3 + y * 2.1) and solid.get(Vector2i(xx, y), -1) != Mat.BEAM:
					put.call(Vector2i(xx, y))
		for xx in range(int(cc.x - rx + 1), int(cc.x + rx)):  # drips under the canopy
			if rng.randf() < 0.3:
				var y := int(cc.y + ry)
				while solid.has(Vector2i(xx, y)) and y < cc.y + ry + 3:
					y += 1
				if solid.has(Vector2i(xx, y - 1)):
					put.call(Vector2i(xx, y))


## Kelp: a natural cave opening that goes deep - a flared mouth in the seabed and a winding tunnel
## down to an overgrown chamber, every floor along it grown with kelp and leafy plants (glowing
## ones too), moss hanging from its roof. Kept clear of spawn and the structures.
func _kelp_cave() -> void:
	for t in 150:
		var x := rng.randi_range(40, W - 41)
		if absi(x - W / 2) < 34:
			continue
		var gy := int(surface[x])
		if not solid.has(Vector2i(x, gy)):
			continue
		var near := false                                     # never under a chest or other object
		for o in objects.keys():
			if absi(o.x - x) < 16 and o.y > gy - 8 and o.y < gy + 14:
				near = true
				break
		if near:
			continue
		var target := Vector2(x + rng.randi_range(-30, 30), gy + rng.randi_range(70, 100))
		var box := Rect2i(mini(x, int(target.x)) - 12, gy - 4, absi(int(target.x) - x) + 24, int(target.y) - gy + 16)
		if _zones.any(func(z): return z.has("rect") and box.intersects(z.rect)):
			continue
		var a := Vector2(x, gy)
		if objects.keys().any(func(o): return Geometry2D.get_closest_point_to_segment(Vector2(o), a, target).distance_to(Vector2(o)) < 14.0):
			continue                                          # (its route keeps clear of chests)
		var before := {}
		for y in range(box.position.y, box.end.y):
			for xx in range(box.position.x, box.end.x):
				if solid.has(Vector2i(xx, y)):
					before[Vector2i(xx, y)] = true
		_cavern(Vector2(x, gy + 3), 6.5, 4.0, gy - 2)
		_tunnel(Vector2(x, gy - 1), PI / 2.0, 900, 3.4, target, gy - 3)
		_cavern(target, 10.0, 6.0)
		var veg: Array = _cells.get("veg", [])
		var plants := ["kelp_tall", "kelp_tall", "kelp_glow", "leafy", "leafy", "leafy_glow", "algae_clump", "kelp"]
		for q in before:
			if solid.has(q):
				continue
			var f: Vector2i = q + Vector2i.DOWN
			if solid.has(f) and not solid.has(q + Vector2i.UP) and rng.randf() < 0.6:
				if _put(plants[rng.randi() % plants.size()], f):
					veg.append(q)
			var cl: Vector2i = q + Vector2i.UP
			if solid.has(cl) and not solid.has(q + Vector2i.DOWN) and rng.randf() < 0.25:
				_hang("moss_drape", cl)
		_cells["veg"] = veg
		_zones_extra.append({"kind": "kelp_cave", "c": Vector2i(x, gy + 6)})
		return


## The Wrecks: gold debris (gold rubble, coin heaps) on the seabed round every surface ship.
func _wreck_gold() -> void:
	for wr in wrecks:
		var rc: Rect2i = wr.rect
		var n := 3 if wr.get("big", false) else 2
		for i in n * 4:
			if n <= 0:
				break
			var x := rng.randi_range(rc.position.x - 8, rc.end.x + 8)
			if x < 2 or x > W - 3:
				continue
			var y := rc.position.y
			while y < rc.end.y + 12 and not solid.has(Vector2i(x, y)):
				y += 1
			var f := Vector2i(x, y)
			if not solid.has(f) or int(solid[f]) in WOOD or solid.has(f + Vector2i.UP):
				continue
			if _put("gold_rubble" if rng.randf() < 0.6 else "gold_pile", f):
				n -= 1


## Sea sponges: rare bright yellow clumps (a 2 x 2 sponge with 2-3 little ones beside it) on any
## open floor, surface or underground, SPONGE_CLUMPS per biome chunk at least SPONGE_GAP tiles
## apart. Placed after generation with their own rng (the world rng and older saves are untouched);
## broken ones drop a Sponge each and regrow like other decor.
const SPONGE_CLUMPS := Vector2i(7, 11)
const SPONGE_GAP := 24
const SPONGE_SURFACE := 0.2              # share of the trials made on the seabed (the rest in caves)


## Later passes (seams, cave smoothing, ore veins, the dark carve) can fill an object's cells with
## rock: the chest then hid behind the terrain while it still showed on the map and could be
## clicked. Clear the rock out of every object's cells.
func _unbury_objects() -> void:
	for c in objects:
		if solid.has(c):
			solid.erase(c)
			shape.erase(c)
			_clear_deco(c)
	_support_objects()


## No floating chests: a standing object (chest, station...) whose ground a later cave, tunnel or
## mouth dug away gets a block back under every open cell of its bottom row (the ground material
## next to it, else sand). Hung things (chandeliers, chests on chains or ropes) are left alone.
func _support_objects() -> void:
	var seen := {}
	var fixed := 0
	for c in objects:
		var o: Dictionary = objects[c]
		if seen.has(o.origin):
			continue
		seen[o.origin] = true
		var def: Dictionary = Game.items.get(str(o.id), {})
		if def.get("hang", false) or def.has("tank"):
			continue
		var cells: Array = o.cells
		if cells.any(func(q): return ropes.has(q + Vector2i.UP)):
			continue                                      # hung on a chain / rope
		var bottom := -99999
		for q in cells:
			bottom = maxi(bottom, q.y)
		for q in cells:
			if q.y != bottom:
				continue
			var b: Vector2i = q + Vector2i.DOWN
			if solid.has(b):
				continue
			var m := Mat.SAND
			for n in [b + Vector2i.LEFT, b + Vector2i.RIGHT, b + Vector2i.DOWN, b + Vector2i(-2, 0), b + Vector2i(2, 0)]:
				if solid.has(n) and not int(solid[n]) in WOOD:
					m = int(solid[n])
					break
			solid[b] = m
			shape.erase(b)
			fixed += 1
	if fixed > 0:
		print("objects: %d floor blocks put back under floating objects" % fixed)


func _place_sponges() -> void:
	var big: Array = decor_defs.get("sponge", [])
	var small: Array = decor_defs.get("sponge_small", [])
	if big.is_empty() or small.is_empty():
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed0, "sea_sponges"])
	var placed: Array = []
	for i in (LAYOUT.size() if full else 1):
		var x0 := i * CHUNK if full else 0
		var want := r.randi_range(SPONGE_CLUMPS.x, SPONGE_CLUMPS.y)
		var got := 0
		for t in 900:
			if got >= want:
				break
			var x := x0 + r.randi_range(4, CHUNK - 6)
			var y: int
			if r.randf() < SPONGE_SURFACE:
				y = int(surface[x])
			else:
				y = r.randi_range(int(surface[x]) + 12, H - 6)
				var k := 0
				while k < 24 and not (solid.has(Vector2i(x, y)) and not solid.has(Vector2i(x, y - 1))):
					y += 1
					k += 1
			var f := Vector2i(x, y)
			if not _sponge_ok(f, true) or placed.any(func(q): return absi(q.x - x) < SPONGE_GAP and absi(q.y - y) < SPONGE_GAP):
				continue
			_sponge_clump(f, r)
			placed.append(f)
			got += 1


## One clump: the big sponge on floor cells f and f + 1, 2-3 little ones beside it where they fit.
func _sponge_clump(f: Vector2i, r: RandomNumberGenerator) -> void:
	var big: Array = decor_defs.get("sponge", [])
	var small: Array = decor_defs.get("sponge_small", [])
	var bn := _place(big[r.randi() % big.size()], f, true)
	bn[0].position.x += TILE / 2                       # 2 wide: over this cell and the next
	_register(f, bn)
	var n := r.randi_range(2, 3)
	for dx in ([-1, 2, -2, 3] if r.randf() < 0.5 else [2, -1, 3, -2]):
		if n <= 0:
			break
		var q := f + Vector2i(dx, 0)
		if _sponge_ok(q, false):
			_register(q, _place(small[r.randi() % small.size()], q, true))
			n -= 1


## Can a sponge stand on floor cell f (2 wide for the big one)? Open water above, a plain block
## (no slope), nothing else standing there, nothing built or protected.
func _sponge_ok(f: Vector2i, wide: bool) -> bool:
	for dx in (2 if wide else 1):
		var c := f + Vector2i(dx, 0)
		if not in_world(c) or not solid.has(c) or shape.has(c) or deco.has(c) or protected.has(c) or no_build.has(c):
			return false
		for dy in [1, 2]:
			var u := c - Vector2i(0, dy)
			if solid.has(u) or objects.has(u) or ropes.has(u) or rubble.has(u) or deco.has(u):
				return false
	return true


func _clear_decor(test: Callable) -> void:
	for c in deco.keys():
		if not test.call(c):
			continue
		for n in deco[c]:
			if is_instance_valid(n):
				for rc in n.get_meta("rubble_cells", []):
					rubble.erase(rc)
				n.queue_free()
		deco.erase(c)


func _put(kind: String, f: Vector2i) -> bool:
	var list: Array = decor_defs.get(kind, [])
	if list.is_empty() or deco.has(f) or not solid.has(f) or solid.has(f + Vector2i.UP):
		return false
	_register(f, _place(list[rng.randi() % list.size()], f, true))
	return true


func _hang(kind: String, c: Vector2i) -> bool:
	var list: Array = decor_defs.get(kind, [])
	if list.is_empty() or deco.has(c) or not solid.has(c) or solid.has(c + Vector2i.DOWN):
		return false
	_register(c, _place_hanging(list[rng.randi() % list.size()], c))
	return true


func _structures_post() -> void:
	for z in _zones:
		var c: Vector2i = z.c
		var fy: int = z.fy
		var rx: int = z.rx
		var ry: int = z.ry
		var room := Rect2i(c.x - rx - 1, c.y - ry - 2, rx * 2 + 3, fy - (c.y - ry - 2) + 1)
		match z.kind:
			"crate":
				_clear_decor(func(q): return q.x >= c.x - 3 and q.x <= c.x + 2 and q.y >= fy - 6 and q.y <= fy)
			"lair":
				var path: Dictionary = z.path
				_clear_decor(func(q): return path.has(q + Vector2i.UP) or path.has(q + Vector2i.DOWN))
			"igloo":
				_clear_decor(func(q): return q.x >= c.x - 7 and q.x <= c.x + 7 and q.y >= fy - 7 and q.y <= fy)
			"treasure":
				var tr: Rect2i = z.rect
				_clear_decor(func(q): return tr.has_point(q))
			_:
				_clear_decor(func(q): return room.has_point(q))
		match z.kind:
			"arch":
				loot_chest(Vector2i(c.x - 1, fy - 1), biome)
				for x in range(c.x - rx + 2, c.x + rx - 1):
					if absi(x - c.x) > 6 and rng.randf() < 0.3:
						_put("cave", Vector2i(x, fy))
			"clearing":
				_put("reef_pillar", Vector2i(c.x - 11, fy))
				_put("reef_pillar", Vector2i(c.x + 10, fy))
				for x in range(c.x - rx + 1, c.x + rx):
					if absi(x - c.x) > 1 and not x in [c.x - 11, c.x + 10] and rng.randf() < 0.65:
						_put("glow" if rng.randf() < 0.5 else "cave", Vector2i(x, fy))
				loot_chest(Vector2i(c.x - 1, fy - 5), biome, true)
				for x in [c.x - 1, c.x]:                        # the chains it hangs from
					var y := fy - 7
					while y > fy - 30 and not solid.has(Vector2i(x, y - 1)):
						y -= 1
					if not solid.has(Vector2i(x, y - 1)):
						solid[Vector2i(x, y - 1)] = int(UNDERGROUND[biome].rock)
					for yy in range(y, fy - 6):
						ropes[Vector2i(x, yy)] = "chain"
			"crate":
				loot_chest(Vector2i(c.x - 1, fy - 1), biome)
				_put("algae_clump", Vector2i(c.x + 2 if rng.randf() < 0.5 else c.x - 3, fy))
				_hang("moss_drape", Vector2i(c.x - 2, fy - 6))
				_hang("moss_drape", Vector2i(c.x + 1, fy - 6))
			"lair":
				var path: Dictionary = z.path
				var end: Vector2i = z.end
				loot_chest(Vector2i(end.x - 1, fy - 1), biome)
				var cells: Array = []
				for q in path:
					if solid.has(q):
						continue
					cells.append(q)
					if solid.has(q + Vector2i.DOWN) and absi(q.x - end.x) > 2 and rng.randf() < 0.3:
						_put("moss_mound", q + Vector2i.DOWN)
					if solid.has(q + Vector2i.UP) and rng.randf() < 0.3:
						_hang("moss_drape", q + Vector2i.UP)
				_cells["moss_lair"] = _cells.get("moss_lair", []) + cells
			"igloo":
				loot_chest(Vector2i(c.x + 2, fy - 1), biome)
				for it in [["ice_bed", c.x - 4], ["ice_table", c.x - 1], ["ice_lamp", c.x + 5]]:
					var list: Array = decor_defs.get("igloo_furn", []).filter(func(d): return d.name == it[0])
					if not list.is_empty() and not deco.has(Vector2i(it[1], fy)):
						_register(Vector2i(it[1], fy), _place(list[0], Vector2i(it[1], fy), true))
			"shrine":
				loot_chest(Vector2i(c.x - 1, fy - 2), biome)
				for x in [c.x - 12, c.x - 7, c.x + 6, c.x + 11]:
					_put("ice_pillar", Vector2i(x, fy))
				for x in range(c.x - rx + 1, c.x + rx):
					if rng.randf() < 0.15:
						_put("ice_debris", Vector2i(x, fy))
			"bone_cave":
				var cx: int = z.chest_x
				loot_chest(Vector2i(cx, fy - 1), biome)
				var big: Array = []
				for t in 12:                               # a few giant bones, spread out
					var x := c.x + rng.randi_range(-rx + 3, rx - 3)
					if big.size() >= 3 or absi(x - cx) <= 4 or big.any(func(b): return absi(b - x) < 9):
						continue
					if _put("bone_big", Vector2i(x, fy)):
						big.append(x)
				for x in range(c.x - rx, c.x + rx + 1):
					if absi(x - cx) <= 2 or big.any(func(b): return absi(b - x) < 4):
						continue
					var r := rng.randf()
					_put("bone_spike" if r < 0.25 else ("rib_arch" if r < 0.37 else ("bone_heap" if r < 0.47 else ("bones" if r < 0.65 else ""))), Vector2i(x, fy))
				var cells: Array = []
				for y in range(c.y - ry, fy, 2):
					for x in range(c.x - rx, c.x + rx + 1, 2):
						if not solid.has(Vector2i(x, y)):
							cells.append(Vector2i(x, y))
				_cells["bone_cave"] = _cells.get("bone_cave", []) + cells
			"treasure":
				loot_chest(Vector2i(c.x - 1, fy - 3), biome)     # on the gold, in the middle
				for x in range(c.x - 6, c.x + 7):
					if absi(x - c.x) >= 2 and rng.randf() < 0.6:
						_put("gold_pile" if rng.randf() < 0.6 else "treasure", Vector2i(x, fy - 2))
				for ch in [[-5, 3], [-2, 2], [2, 2], [5, 3]]:   # chains hanging from the top beam
					for k in int(ch[1]):
						ropes[Vector2i(c.x + int(ch[0]), fy - 10 + k)] = "chain"
				var l := PointLight2D.new()                   # a soft warm glow off the gold
				l.texture = _light_tex
				l.texture_scale = 0.55
				l.energy = 0.7
				l.color = Color(1.0, 0.8, 0.45)
				l.position = Vector2(c.x * TILE + 4, (fy - 4) * TILE)
				decor_back.add_child(l)
				_register(Vector2i(c.x, fy - 2), [l])
	if biome == "rocky":
		_rocky_extras()
	_stalactites()
	_resonant_crystals()
	_worm_nests()
	var seen := {}
	for q in objects:
		if objects[q].id in ["coral_chest", "wood_chest", "resonant_crystal"]:
			seen[objects[q].origin] = objects[q].id
	print("structures %s (%d trials, dropped %s): %s, %s, %d worm nests" % [biome, _struct_trials, _why, _zones.map(func(z): return z.kind), seen.values(), _cells.get("worm_nest", []).size()])
	icicles = icicles.filter(func(ic): return ic.nodes.all(func(n): return is_instance_valid(n) and not n.is_queued_for_deletion()))
	for k in ["under", "under_open", "burrow", "coral_spot", "veg", "infest", "ceil"]:
		if _cells.has(k):
			_cells[k] = _cells[k].filter(func(q): return not solid.has(q))


## Rocky has no structures: a few loot chests lie in its tunnels, and more litter.
func _rocky_extras() -> void:
	var under: Array = _cells.get("under", [])
	if under.is_empty():
		return
	var placed: Array = []
	for t in 600:
		if placed.size() >= 4:
			break
		var c: Vector2i = under[rng.randi() % under.size()]
		if placed.any(func(q): return absi(q.x - c.x) < 40) or not _chest_fits(c):
			continue
		_clear_decor(func(q): return q.y == c.y + 1 and (q.x == c.x or q.x == c.x + 1))
		if loot_chest(c, "rocky"):
			placed.append(c)
			_zones_extra.append({"kind": "rocky_chest", "c": c})
	for c in under:
		var f: Vector2i = c + Vector2i.DOWN
		if no_build.has(c) or deco.has(f) or rng.randf() > 0.1:
			continue
		_put(["ancient_bits", "rocky_floor", "rocky_floor"][rng.randi() % 3], f)


func _chest_fits(c: Vector2i) -> bool:
	for dx in 2:
		if not solid.has(c + Vector2i(dx, 1)):
			return false
		for dy in 3:
			var q := c + Vector2i(dx, -dy)
			if solid.has(q) or objects.has(q) or no_build.has(q) or protected.has(q):
				return false
	return true


func _stalactites() -> void:
	var kind := "stal_" + biome
	if not decor_defs.has(kind):
		return
	var k := 0.04 if biome == "arctic" else 0.08
	for x in range(3, W - 3):
		for y in range(surface[x] + CAVE_TOP - 6, H - 5):
			var c := Vector2i(x, y)
			if not solid.has(c) or solid.has(c + Vector2i.DOWN) or solid.has(c + Vector2i(0, 2)) \
					or solid.has(c + Vector2i(0, 3)) or solid.has(c + Vector2i(0, 4)) or protected.has(c) or no_build.has(c):
				continue
			if rng.randf() < k:
				_hang(kind, c)


## Sand worm nests: patches of tunnel floor that sand worms infest (habitat `worm_nest`).
## Nest centres sit at least WORM_NEST_GAP tiles apart; each centre keeps the floor cells
## around it so a spawn can spread its worms over the patch. Uses its own rng so the rest
## of generation (and saved worlds) is unchanged.
const WORM_NEST_GAP := 18
const WORM_NEST_MAX := 60


func _worm_nests() -> void:
	var under: Array = _cells.get("under", [])
	var nests: Array = []
	if under.is_empty():
		_cells["worm_nest"] = nests
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash([_seed0, biome, "worms"])
	for t in 600:
		if nests.size() >= WORM_NEST_MAX:
			break
		var c: Vector2i = under[r.randi() % under.size()]
		if not solid.has(c + Vector2i.DOWN) or solid.has(c) or protected.has(c + Vector2i.DOWN) or no_build.has(c):
			continue
		if nests.any(func(q): return absi(q.x - c.x) < WORM_NEST_GAP and absi(q.y - c.y) < WORM_NEST_GAP):
			continue
		var floor_n := 0                                          # needs a real stretch of floor
		for dx in range(-4, 5):
			for dy in range(-2, 3):
				var q := c + Vector2i(dx, dy)
				if not solid.has(q) and solid.has(q + Vector2i.DOWN):
					floor_n += 1
					break
		if floor_n >= 6:
			nests.append(c)
	_cells["worm_nest"] = nests


## Floor cells (open, solid below) around a nest centre for its worms.
func worm_spots(c: Vector2i) -> Array:
	var out: Array = []
	for dx in range(-7, 8):
		for dy in range(-3, 4):
			var q := c + Vector2i(dx, dy)
			if not solid.has(q) and solid.has(q + Vector2i.DOWN) and not protected.has(q + Vector2i.DOWN):
				out.append(q)
				break
	return out


## Resonant crystals: rare, one or two in each underground.
func _resonant_crystals() -> void:
	var under: Array = _cells.get("under", [])
	if under.is_empty() or not Game.items.has("resonant_crystal"):
		return
	var want := rng.randi_range(1, 2)
	for t in 400:
		if want <= 0:
			break
		var c: Vector2i = under[rng.randi() % under.size()]
		if not _chest_fits(c) or objects.has(c + Vector2i(0, -3)):
			continue
		_clear_decor(func(q): return q.y == c.y + 1 and (q.x == c.x or q.x == c.x + 1))
		if place_object(c, "resonant_crystal", true):
			want -= 1


# =================================================================== giant clams
## Giant clams (clam.gd, art/items/vital.py): once the Dark Goliath has been beaten for the first
## time in a world (`clams_on`, saved), CLAMS of them sit on cave floors underground (every biome's
## caves and the Dark Caverns; scaled by W/1600 in a test world). All of them appear at once on that
## first win; each one popped for its Vital Pearl is replaced after CLAM_REFILL s, somewhere out of
## view, so the count stays at CLAMS. Their 3x2 cells are no_build while they live.
const CLAMS := 40
const CLAM_REFILL := 30.0
const CLAM_GAP := 16.0                 # tiles between clams
var clams_on := false
var clams: Array = []                  # live clam.gd nodes
var _clam_t := 0.0


func _clam_want() -> int:
	return maxi(1, roundi(CLAMS * W / 1600.0))


func _tick_clams(delta: float) -> void:
	if not _built or not clams_on:
		return
	if clams.size() >= _clam_want():
		_clam_t = CLAM_REFILL
		return
	_clam_t -= delta
	if _clam_t <= 0.0:
		_clam_t = CLAM_REFILL
		_add_clam(_clam_spot(true))


func _fill_clams() -> void:
	for i in _clam_want() * 3:
		if clams.size() >= _clam_want():
			return
		_add_clam(_clam_spot(false))


func _add_clam(c: Vector2i, hp := -1.0, open := false) -> Node2D:
	if c.x < 0:
		return null
	var n := Node2D.new()
	n.set_script(preload("res://scripts/clam.gd"))
	decor_back.add_child(n)
	n.setup(self, c, hp, open)
	clams.append(n)
	for k in n.cells():
		no_build[k] = true
	return n


## The pearl was taken: its cells are free again (the node frees itself after the blood).
func clam_gone(n: Node2D) -> void:
	clams.erase(n)
	for k in n.cells():
		no_build.erase(k)
	_clam_t = CLAM_REFILL


## Its floor was dug away and it sank to `to`.
func clam_moved(n: Node2D, to: Vector2i) -> void:
	for k in n.cells():
		no_build.erase(k)
	for dy in 2:
		for dx in 3:
			no_build[to + Vector2i(dx, dy)] = true


## A random cave-floor spot for a clam (its top-left cell), or (-1, -1): 3 open cells x 2 rows
## over 3 whole floor blocks, underground (zone *.under or dark), nothing protected, built, placed
## or growing there, CLAM_GAP tiles from the others, and (`hidden`) out of view.
func _clam_spot(hidden: bool) -> Vector2i:
	for attempt in 40:
		var x := randi_range(3, W - 6)
		var top := clampi(surface[x] + CAVE_TOP - 10, 0, H - 4)
		var spots: Array = []
		for y in range(top, H - 3):
			if _clam_fits(Vector2i(x, y)):
				spots.append(Vector2i(x, y))
		if spots.is_empty():
			continue
		var c: Vector2i = spots[randi() % spots.size()]
		var ctr := Vector2(c.x * TILE + 12, c.y * TILE + 8)
		var z := zone_at(ctr)
		if not (z.ends_with(".under") or z == "dark"):
			continue
		if hidden and _in_view(ctr, 48.0):
			continue
		var clear := true
		for o in clams:
			if is_instance_valid(o) and Vector2(o.cell).distance_to(Vector2(c)) < CLAM_GAP:
				clear = false
				break
		if clear:
			return c
	return Vector2i(-1, -1)


func _clam_fits(c: Vector2i) -> bool:
	for dx in 3:
		var f := c + Vector2i(dx, 2)
		if not solid.has(f) or shape.has(f) or deco.has(f) or protected.has(f) or _nest_cells.has(f):
			return false
		for dy in 2:
			var k := c + Vector2i(dx, dy)
			if solid.has(k) or protected.has(k) or no_build.has(k) or objects.has(k) or ropes.has(k) \
					or _nest_cells.has(k) or deco.has(k):
				return false
	return true


func _clams_reset() -> void:
	for n in clams:
		if is_instance_valid(n):
			n.queue_free()
	clams.clear()
	clams_on = false
	_clam_t = CLAM_REFILL


## Manta rush: the first Dark Goliath win sets manta_rush = MANTA_RUSH; until that many mantas have
## spawned, manta lines roll MANTA_RUSH_K x their chance with 3x their max; after that they are back
## to the usual (rarer) rate. Saved with the clams ("manta").
const MANTA_RUSH := 16
const MANTA_RUSH_K := 4.0
var manta_rush := 0


func _clam_save() -> Dictionary:
	var out: Array = []
	for n in clams:
		if is_instance_valid(n):
			out.append(n.save())
	return {"on": clams_on, "list": out, "manta": manta_rush}


func _clam_load(d: Dictionary) -> void:
	clams_on = bool(d.get("on", false))
	manta_rush = int(d.get("manta", 0))
	for e in d.get("list", []):
		var c := Vector2i(int(e[0]), int(e[1]))
		if _clam_fits(c):                                  # (the ground may have changed: else it regrows elsewhere)
			_add_clam(c, float(e[2]), bool(e[3]))


## --start=clam (clam_test.bat): clams on in this world, and you start beside the nearest one,
## with the test kit's weapons to break it open.
func _start_at_clam() -> void:
	if not Saves.active():
		Game.add_item("vital_pearl", 10)
	clams_on = true
	_fill_clams()
	var best: Node2D = null
	for n in clams:
		if best == null or n.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position):
			best = n
	if best == null:
		print("no spot for a clam in this world")
		return
	player.position = best.global_position + Vector2(-26, -4)
	player.velocity = Vector2.ZERO
	_follow_camera()
	print("start at clam %s" % best.cell)


## --start=showcase (showcase_test.bat, Beginner Reef test world, nothing saved): the post-Goliath
## batch. 9 AM; Sea Leather set worn and a Grouper Egg minion out; Vital Pearls, the juices and their
## ingredients, a Loom / Kiln / Blender to craft with, two training dummies to watch the minion; two
## manta rays swimming by; clams on (underground) plus one on the seabed beside spawn to break open.
## --start=julium (julium_test.bat, test worlds only): full Julium armour worn, the Soul Resonance
## selected, 10 Vital Pearls used (200 life, full), a full tide bar, 10 PM; the Goliath counts as beaten so
## the post-Goliath spawns (mantas, day sharks, swordfish) are on.
func _julium_kit() -> void:
	if Saves.active():
		return
	for i in Game.INV_SIZE:
		Game.inv[i] = null
	Game.inv[0] = {"id": "soul_resonance", "n": 1}
	Game.inv[1] = {"id": "julium_pickaxe", "n": 1}
	for pair in [["julium_helmet", "head"], ["julium_chestplate", "body"], ["julium_tail", "legs"]]:
		Game.equip[pair[1]] = {"id": pair[0], "n": 1}
	Game.vital = Game.VITAL_MAX
	Game._apply_curse()                              # max life 200
	Game.life = Game.max_life
	Game.life_changed.emit()
	Game.world_minutes = 22.0 * 60.0                 # 10 PM: night
	Game.tide_max = Game.TIDE_CAP
	Game.tide = float(Game.tide_max)
	clams_on = true
	Game.select(0)
	Game.inventory_changed.emit()
	Game.stats_changed.emit()


func _showcase() -> void:
	if Saves.active():
		return
	Game.world_minutes = 9.0 * 60.0
	var bar := [["gold_trident", 1], ["soul_resonance", 1], ["gold_pickaxe", 1], ["vital_pearl", 10], ["super_fish_juice", 5],
			["green_juice", 5], ["fish_juice", 5], ["dummy", 2], ["home_pearl", 1], ["kelp_cushion", 5]]
	var bag := [["sea_leather", 40], ["tasty_egg", 8], ["grouper_egg", 1], ["glass_block", 20], ["glass_bottle", 9],
			["kelp_fiber", 60], ["sharkfin", 5], ["fish_guts", 60], ["coral", 20], ["loom", 1], ["kiln", 1], ["blender", 1],
			["ghost_charmer", 1], ["crabulet", 1], ["sea_leather_helmet", 1], ["sea_leather_chestplate", 1],
			["sea_leather_tail", 1], ["reefrock", 200]]
	var all := bar + bag
	for i in Game.INV_SIZE:
		Game.inv[i] = null
		if i < all.size() and Game.items.has(all[i][0]):
			Game.inv[i] = {"id": all[i][0], "n": mini(int(all[i][1]), int(Game.items[all[i][0]].get("stack", 999)))}
	for pair in [["sea_leather_helmet", "head"], ["sea_leather_chestplate", "body"], ["sea_leather_tail", "legs"]]:
		Game.equip[pair[1]] = {"id": pair[0], "n": 1}
	Game.equip["acc1"] = {"id": "grouper_egg", "n": 1}
	Game.equip["potion"] = {"id": "super_fish_juice", "n": 10}
	Game.select(0)
	Game.inventory_changed.emit()
	Game.stats_changed.emit()
	var pp := player.global_position
	var md: Dictionary = Game.creatures.get("manta_ray", {})
	if not md.is_empty():
		for dx in [-90.0, 110.0]:
			spawn_creature(md, pp + Vector2(dx, -40.0))
	clams_on = true
	var px := int(pp.x / TILE)
	for dx in [5, -8, 9, -12, 13, -16, 17]:                 # one clam on the seabed beside spawn
		var x: int = px + int(dx)
		for y in range(maxi(0, int(pp.y / TILE) - 8), mini(H - 3, int(pp.y / TILE) + 30)):
			if _clam_fits(Vector2i(x, y)):
				_add_clam(Vector2i(x, y))
				break
		if clams.size() > 0:
			break
	_fill_clams()
	print("showcase: %d clams" % clams.size())
