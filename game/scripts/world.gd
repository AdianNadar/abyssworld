extends Node2D
## Sunken Gardens world. Each biome generates as its own test world (F1 Beginner Reef,
## F2 Kelp Forest); see BIOMES for per-biome atmosphere, background and wildlife.
## Terrain is generated, then hand-placed landmarks are stamped in (clearing, coral arch,
## home alcove, cave entrances). Tiles auto-tile from their 4 neighbours and get
## Terraria-style blocky darkening by distance from open water.

const TILE := 8
const W := 320
const H := 180
const S0 := 70                    # seabed row at spawn
const NV := 3                     # texture variants per material (atlas rows per material)
const LIGHT := [1.0, 0.8, 0.62, 0.47, 0.35, 0.25, 0.17, 0.1]   # brightness by depth into solid ground
const DIRS4: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

enum Mat { SAND, CORAL, REEF, CAVE, COPPER, HARDSAND, GOLDSAND, MOSSROCK, SEDIMENT, PEBBLES, ICE, BLUEICE, SILT, FROSTROCK }   # == atlas row groups (art/tiles/sunken_terrain.py)
const MAT_DUST := [Color8(214, 200, 160), Color8(128, 108, 160), Color8(66, 92, 120), Color8(44, 52, 80),
	Color8(200, 128, 70), Color8(160, 120, 76), Color8(226, 170, 70), Color8(70, 92, 66), Color8(170, 96, 56), Color8(176, 132, 96),
	Color8(214, 234, 248), Color8(120, 162, 214), Color8(160, 176, 192), Color8(96, 110, 128)]
# mining: seconds with a power-1 tool, tool tier needed, item dropped
const HARDNESS := [0.5, 1.5, 2.0, 3.0, 2.5, 1.2, 0.5, 2.0, 2.2, 0.9, 1.4, 2.4, 0.5, 2.2]
const TIER := [1, 1, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]
const DROP := ["sand", "coralstone", "reefrock", "caverock", "copper_ore", "hardsand", "golden_sand", "mossy_rock", "sediment_rock", "pebbles",
	"ice", "blue_ice", "silt", "frost_rock"]
const WALL_DROP := ["sand_wall", "coral_wall", "reef_wall", "cave_wall", "reef_wall", "hardsand_wall", "hardsand_wall", "reef_wall", "reef_wall", "hardsand_wall",
	"ice_wall", "ice_wall", "sand_wall", "reef_wall"]
const SOFT := [Mat.SAND, Mat.HARDSAND, Mat.GOLDSAND, Mat.SILT]
const ICY := [Mat.ICE, Mat.BLUEICE]      # translucent: never darkens fully however deep inside

## Per-biome look and life. bg = [texture, scroll x, scroll y, ridge y, colour below].
## spawns = [creature, max alive, habitat, spawn chance per refill]
const BIOMES := {
	"reef": {"title": "Beginner Reef",
		"shallow": Color(0.72, 0.82, 1.0), "tone": Color(0.6, 0.7, 0.92), "abyss": Color(0.03, 0.045, 0.09),
		"ocean": [Color(0.11, 0.36, 0.55), Color(0.04, 0.16, 0.32), Color(0.01, 0.04, 0.11)],
		"rays": Color(0.55, 0.85, 1.0), "snow": Color(0.85, 0.95, 1.0, 0.45),
		"bg": [["bg_far", 0.1, 0.2, -78.0, Color8(14, 44, 76)], ["bg_mid", 0.25, 0.35, -76.0, Color8(9, 30, 56)],
			["bg_near", 0.45, 0.55, -96.0, Color8(7, 21, 40)]],
		"spawns": [["puffer", 4, "reef", 1.0], ["spikefin", 2, "open", 1.0], ["sunfish", 1, "upper", 0.25],
			["lanternjaw", 3, "cave", 1.0]]},
	"rocky": {"title": "Rocky Reef",
		"shallow": Color(0.86, 0.94, 1.0), "tone": Color(0.8, 0.86, 0.94), "abyss": Color(0.04, 0.05, 0.08),
		"ocean": [Color(0.08, 0.4, 0.52), Color(0.03, 0.19, 0.32), Color(0.01, 0.05, 0.12)],
		"rays": Color(0.6, 0.95, 1.0), "snow": Color(0.9, 0.95, 1.0, 0.45),
		"bg": [["rocky_far", 0.1, 0.2, -78.0, Color8(86, 72, 66)], ["rocky_mid", 0.25, 0.35, -76.0, Color8(78, 52, 38)],
			["rocky_near", 0.45, 0.55, -96.0, Color8(42, 26, 18)]],
		"spawns": [["rock_crab", 9, "rock", 1.0], ["rock_crab_red", 5, "floor", 1.0], ["rock_crab_pebble", 6, "pebble", 1.0],
			["rock_crab_purple", 4, "crevice", 1.0], ["rock_crab_hermit", 4, "sand", 1.0], ["rock_crab_large", 3, "boulder", 1.0],
			["stonefish", 3, "stonebed", 1.0], ["blenny", 9, "rocktop", 1.0], ["seastar", 10, "drift", 1.0],
			["urchin", 12, "boulder", 1.0], ["urchin_float", 8, "drift", 1.0], ["lionfish", 3, "open", 1.0],
			["lanternjaw", 2, "cave", 1.0]]},
	"kelp": {"title": "Kelp Forest",
		"shallow": Color(0.86, 0.96, 0.7), "tone": Color(0.64, 0.8, 0.56), "abyss": Color(0.03, 0.06, 0.035),
		"ocean": [Color(0.32, 0.52, 0.3), Color(0.13, 0.28, 0.17), Color(0.02, 0.06, 0.04)],
		"rays": Color(0.95, 1.0, 0.55), "snow": Color(0.85, 1.0, 0.7, 0.4),
		"bg": [["kelp_far", 0.1, 0.2, -78.0, Color8(24, 60, 48)], ["kelp_mid", 0.25, 0.35, -76.0, Color8(16, 42, 32)],
			["kelp_near", 0.45, 0.55, -96.0, Color8(8, 24, 18)]],
		"spawns": [["lumpsucker", 6, "kelp", 1.0], ["dogfish", 4, "seabed", 1.0], ["rockfish", 5, "rock", 1.0],
			["seabass", 5, "open", 1.0], ["crab", 8, "seabed", 1.0], ["lanternjaw", 2, "cave", 1.0]]},
	"arctic": {"title": "Arctic Waters",
		"shallow": Color(0.74, 0.86, 1.0), "tone": Color(0.5, 0.62, 0.86), "abyss": Color(0.02, 0.03, 0.075),
		"ocean": [Color(0.1, 0.27, 0.46), Color(0.03, 0.09, 0.21), Color(0.005, 0.02, 0.06)],
		"rays": Color(0.5, 0.78, 1.0), "rays_k": 0.45, "snow": Color(0.88, 0.95, 1.0, 0.55), "cold": 1.0,
		# bg layers here also hang from the top: 6th value = colour filled above the texture
		"bg": [["arctic_far", 0.1, 0.2, -138.0, Color8(58, 96, 138), Color8(146, 177, 206)],
			["arctic_mid", 0.25, 0.35, -136.0, Color8(40, 64, 96), Color8(202, 216, 228)],
			["arctic_near", 0.45, 0.55, -156.0, Color8(12, 20, 32), Color8(77, 88, 103)]],
		# few animals, big encounters. Packs (penguins, narwhals) spawn together via "pack";
		# walruses bring their calves ("calves" in the manifest).
		"spawns": [["penguin", 8, "under_ice", 0.8], ["lions_mane", 5, "water", 1.0], ["sea_spider", 3, "floor", 1.0],
			["sea_spider_young", 5, "floor", 1.0], ["narwhal", 3, "open_mid", 0.45], ["greenland_shark", 1, "deep_open", 0.35],
			["walrus", 1, "mid", 0.5]]},
}
const BIG_AI := ["stalker", "charger", "pod", "spider"]   # big encounters keep their distance from each other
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
var wall := {}                    # Vector2i -> wall row (== Mat)
var deco := {}                    # floor cell -> Array[Node] standing on it (removed when dug)
var rubble := {}                  # cell the rubble occupies -> Sprite2D
var rubble_defs := {}             # mat ("sand"/"stone"/"coral"/"cave") -> Array[Dictionary]
const RUBBLE_MAT := ["sand", "coral", "stone", "cave", "stone", "sand", "sand", "stone", "stone", "stone", "ice", "ice", "ice", "ice"]   # by Mat
var biome := "reef"
var kelps: Array = []             # giant kelp formations (giant_kelp.gd)
var _kelp_bits: CPUParticles2D
var _pod_t := 12.0                # reef: seconds until the next dolphin pod
var objects := {}                 # cell -> {"id", "nodes"} placed objects (lanterns)
var spawn_point := Vector2.ZERO
var cam: Camera2D
var _n_cluster: FastNoiseLite     # coral clumps
var _n_kelp: FastNoiseLite        # kelp forests (sand only)
var surface := PackedInt32Array()
var rng := RandomNumberGenerator.new()
var decor_defs := {}              # kind -> Array[Dictionary]
var _sway_mats := {}
var _light_tex: GradientTexture2D
var _layers: Array = []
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
var _shot := ""
var _frame := 0


func _ready() -> void:
	Game.world = self
	cam = player.get_node("Camera2D")
	tiles.tile_set = _terrain_tileset()
	walls.tile_set = _walls_tileset()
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
	_make_marine_snow()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_shot = a.substr(7)
		elif a.begins_with("--biome="):
			biome = a.substr(8)
	_build_world(1337)          # fixed seed = the same world every launch (R = random)


## Switch to another biome's test world (F1 reef, F2 kelp, or the start menu).
func load_biome(b: String, seed_ := 1337) -> void:
	biome = b
	_build_world(seed_)


func _build_world(seed_: int) -> void:
	rng.seed = seed_
	var B: Dictionary = BIOMES[biome]
	var g := (ocean.texture as GradientTexture2D).gradient
	for i in 3:
		g.set_color(i, B.ocean[i])
	(rays.material as ShaderMaterial).set_shader_parameter("tint", Vector3(B.rays.r, B.rays.g, B.rays.b))
	kelps.clear()
	ceil_y.resize(0)
	_ice_walls.clear()
	_beams.clear()
	_whale = null
	_whale_t = rng.randf_range(20.0, 40.0)
	Game.cold_exposure = float(B.get("cold", 0.0))
	if _plankton:
		_plankton.color = B.snow
	for n in [decor_back, decor_front, glow_layer, fish_root]:
		for c in n.get_children():
			c.queue_free()
	for n in creature_root.get_children():
		n.queue_free()
	for n in get_children():
		if n is StaticBody2D or n.get_script() == preload("res://scripts/pickup.gd"):
			n.queue_free()
	deco.clear()
	rubble.clear()
	objects.clear()
	_alive.clear()
	if biome == "kelp":
		_generate_kelp(seed_)
	elif biome == "rocky":
		_generate_rocky(seed_)
	elif biome == "arctic":
		_generate_arctic(seed_)
	else:
		_generate(seed_)
	_paint()
	_lights = 0
	_cells.clear()
	if biome == "kelp":
		_decorate_kelp()
		_place_kelp_forest()
	elif biome == "rocky":
		_index_rocky()
		_decorate_rocky()
	elif biome == "arctic":
		_decorate_arctic()
	else:
		_decorate()
		_place_giant_kelp()
		_place_vents()
	_place_beacon(W / 2 - 6)
	_make_bits("res://assets/fx/kelp_bit.png" if biome == "kelp" else ("res://assets/fx/ice_bit.png" if biome == "arctic" else ""))
	_spawn_fish()
	_make_plankton()
	respawn()
	_setup_parallax()
	explore.setup(self)
	_spawn_creatures(true)
	_pod_t = 10.0
	Game.biome_loaded.emit.call_deferred(B.title)


func respawn() -> void:
	player.position = Vector2(W / 2 * TILE + 4, (surface[W / 2] - 3) * TILE)
	player.velocity = Vector2.ZERO
	_follow_camera()


## The camera sits exactly on the player's whole-pixel position (no smoothing), so the
## world scrolls in clean 1px steps and the player never wobbles against it.
func _follow_camera() -> void:
	var c := player.position.round() + Vector2(0, -4)
	if cam.zoom == Vector2.ONE:
		c.x = clampf(c.x, 160.0, W * TILE - 160.0)
		c.y = clampf(c.y, 90.0, H * TILE - 90.0)
	cam.position = c


func _process(delta: float) -> void:
	_follow_camera()
	_iframes -= delta
	_spawn_t += delta
	if _spawn_t > 8.0:
		_spawn_t = 0.0
		_spawn_creatures(false)
	if biome == "arctic":
		_arctic_tick(delta)
	if biome == "reef":
		_pod_t -= delta
		if _pod_t <= 0.0:
			_pod_t = rng.randf_range(45.0, 90.0)
			_spawn_dolphin_pod()
	var B: Dictionary = BIOMES[biome]
	var rows := player.position.y / TILE - S0          # + = below the reef floor
	var depth := pow(clampf((rows - 2.0) / 38.0, 0.0, 1.0), 0.75)
	var up := clampf(-rows / 50.0, 0.0, 1.0)            # swimming up toward the light
	var col: Color = (B.tone as Color).lerp(B.shallow, up).lerp(B.abyss, depth)
	if biome == "kelp":                                 # dense kelp cuts the light
		col = col.darkened(0.3 * _kelp_density(player.global_position))
	canvas_mod.color = col
	ocean.modulate = Color(1, 1, 1).lerp(Color(1.3, 1.25, 1.2), up).lerp(Color(0.05, 0.07, 0.12), depth)
	var rm := rays.material as ShaderMaterial
	rm.set_shader_parameter("fade", clampf(1.0 - depth * 1.6, 0.0, 1.0) * (1.0 + up * 0.6) * float(B.get("rays_k", 1.0)))
	rm.set_shader_parameter("cam_x", cam.position.x)
	if _plankton:
		_plankton.position = cam.position
	if _kelp_bits:
		_kelp_bits.position = cam.position
	Game.cold_warmth = clampf(1.6 - player.global_position.distance_to(spawn_point + Vector2(0, -14)) / 40.0, 0.0, 1.0)
	var held = Game.selected_def()
	if held != null and held.type == "light":
		_player_light.texture_scale = 0.85 * (1.0 + (float(held.light) - 1.0) * 0.5)
		_player_light.energy = 0.35 + depth * 1.2
		_player_light.color = Color(0.7, 1.0, 0.95)
	else:
		_player_light.texture_scale = 0.85
		_player_light.energy = 0.12 + depth * 1.0
		_player_light.color = Color(0.75, 0.95, 1.0)
	if Game.life <= 0.0:
		Game.life = Game.max_life
		Game.life_changed.emit()
		respawn()
	_update_doors()
	_update_parallax()
	if _shot != "":
		_autoplay()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("regen"):
		_build_world(randi())
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F1:
		load_biome("reef")
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F2:
		load_biome("kelp")
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F3:
		load_biome("rocky")
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F4:
		load_biome("arctic")
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_tree().quit()


# =================================================================== tilesets
func _terrain_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	ts.add_physics_layer()
	var src := TileSetAtlasSource.new()
	src.texture = load("res://assets/tiles/terrain_atlas.png")
	src.texture_region_size = Vector2i(TILE, TILE)
	ts.add_source(src, 0)
	var h := TILE / 2.0
	var sq := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	for y in src.texture.get_height() / TILE:
		for x in src.texture.get_width() / TILE:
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
	return ts


func _walls_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	var src := TileSetAtlasSource.new()
	src.texture = load("res://assets/tiles/walls_atlas.png")
	src.texture_region_size = Vector2i(TILE, TILE)
	ts.add_source(src, 0)
	for y in src.texture.get_height() / TILE:
		for x in src.texture.get_width() / TILE:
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
	var n_hill := _noise(seed_, 0.012)
	var n_bump := _noise(seed_ + 1, 0.09)
	var n_cave := _noise(seed_ + 2, 0.055)
	n_cave.fractal_octaves = 2
	var n_mat := _noise(seed_ + 3, 0.035)
	var n_ore := _noise(seed_ + 4, 0.14)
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
			if m == Mat.REEF and n_ore.get_noise_2d(x, y) > 0.42:
				m = Mat.COPPER
			if absf(x - alcove_x) < 13 and depth < 10 and m != Mat.COPPER:
				m = Mat.REEF
			solid[Vector2i(x, y)] = m

	# --- caves (keep the spawn area solid)
	for p in solid.keys():
		var depth: int = p.y - surface[p.x]
		if depth > 9 and absf(p.x - cx) > 14 and n_cave.get_noise_2d(p.x, p.y) > 0.3 - depth * 0.0015:
			solid.erase(p)

	# --- landmarks
	_stamp_alcove(alcove_x)
	_stamp_arch(cx + 24)
	_worm(Vector2(cx + 52, surface[cx + 52] - 1), 1.1, 80, 2.6)      # cave entrance east
	_worm(Vector2(cx - 62, surface[cx - 62] - 1), 1.9, 70, 2.3)      # cave entrance west
	_ore_near(Vector2i(cx + 52, surface[cx + 52] + 6), 10)           # starter copper by the east cave

	# --- background walls (behind everything below the seabed)
	wall.clear()
	for x in W:
		for y in range(surface[x] + 3, H):
			var depth := y - surface[x]
			wall[Vector2i(x, y)] = Mat.SAND if depth < 6 else (Mat.HARDSAND if depth < 16 else (Mat.REEF if depth < 38 else Mat.CAVE))

	# --- invisible-ish world border
	for y in range(-1, H + 1):
		solid[Vector2i(-1, y)] = Mat.CAVE
		solid[Vector2i(W, y)] = Mat.CAVE
	for x in range(-1, W + 1):
		solid[Vector2i(x, H)] = Mat.CAVE
		solid[Vector2i(x, -1)] = Mat.CAVE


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
	for x in W:                                     # surface = topmost block per column
		for y in range(0, H):
			if solid.has(Vector2i(x, y)):
				surface[x] = y
				break
	for p in solid.keys():
		var depth: int = p.y - surface[p.x]
		if depth > 16 and n_cave.get_noise_2d(p.x, p.y) > 0.42 - depth * 0.002:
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
	# --- pillar groups: the signature feature
	var gx := 14
	while gx < W - 14:
		gx += rng.randi_range(10, 24)
		if keep_clear.call(gx) or keep_clear.call(gx + 10):
			continue
		var n := rng.randi_range(1, 4)
		var px := gx
		for i in n:
			if px >= W - 6:
				break
			_pillar(px, rng.randi_range(3, 8), rng.randi_range(20, 58), rng.randf() < 0.5, rng.randf() < 0.45)
			px += rng.randi_range(7, 14)
		if n >= 2 and rng.randf() < 0.4:             # a fallen slab bridging two pillars
			var by := surface[gx] - rng.randi_range(8, 14)
			for xx in range(gx, mini(px - 6, W - 2) + 1):
				for yy in range(by, by + 2):
					solid[Vector2i(xx, yy)] = Mat.SEDIMENT
		gx = px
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
		if depth > 14 and n_cave.get_noise_2d(p.x, p.y) > 0.42 - depth * 0.002:
			solid.erase(p)
	wall.clear()
	for x in W:
		var g := S0 + int(n_hill.get_noise_1d(x) * 6.0)
		for y in range(maxi(g, surface[x]) + 3, H):
			var depth := y - g
			wall[Vector2i(x, y)] = Mat.PEBBLES if depth < 6 else (Mat.SEDIMENT if depth < 44 else Mat.CAVE)
	for y in range(-1, H + 1):
		solid[Vector2i(-1, y)] = Mat.CAVE
		solid[Vector2i(W, y)] = Mat.CAVE
	for x in range(-1, W + 1):
		solid[Vector2i(x, H)] = Mat.CAVE
		solid[Vector2i(x, -1)] = Mat.CAVE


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
	for k in ["rocktop", "pebble", "sand", "crevice", "wall", "boulder", "floor"]:
		_cells[k] = []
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
			var d: Dictionary = list[rng.randi() % list.size()]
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


func _stamp_arch(ax: int) -> void:
	var base := surface[ax]
	for x in range(ax - 10, ax + 11):
		for y in range(base - 16, base + 1):
			var dx := float(x - ax)
			var dy := float(base - y)
			var outer := pow(dx / 9.0, 2) + pow(dy / 15.0, 2) <= 1.0
			var inner := pow(dx / 5.0, 2) + pow(dy / 10.5, 2) <= 1.0
			if outer and not inner:
				solid[Vector2i(x, y)] = Mat.CORAL
			elif inner and y < base:
				solid.erase(Vector2i(x, y))
	for x in range(ax - 10, ax + 11):      # make sure pillars stand on ground
		for y in range(base, base + 4):
			if not solid.has(Vector2i(x, y)):
				solid[Vector2i(x, y)] = Mat.SAND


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


func _ore_near(c: Vector2i, n: int) -> void:
	for i in n:
		var p := c + Vector2i(rng.randi_range(-7, 7), rng.randi_range(-5, 5))
		for d in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN]:
			if solid.has(p + d):
				solid[p + d] = Mat.COPPER


# =================================================================== painting
func _hash(p: Vector2i) -> int:
	return absi((p.x * 73856093) ^ (p.y * 19349663))


func _mask(p: Vector2i) -> int:
	var m := 0
	if solid.has(p + Vector2i.UP): m |= 1
	if solid.has(p + Vector2i.RIGHT): m |= 2
	if solid.has(p + Vector2i.DOWN): m |= 4
	if solid.has(p + Vector2i.LEFT): m |= 8
	return m


func _air_distance() -> Dictionary:
	var dist := {}
	var q: Array[Vector2i] = []
	for p in solid:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if not solid.has(p + Vector2i(dx, dy)) and not dist.has(p):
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
			if solid.has(n) and not dist.has(n):
				dist[n] = dp + 1
				q.append(n)
	return dist


func _paint() -> void:
	tiles.clear()
	walls.clear()
	var dist := _air_distance()
	for p in solid:
		_paint_tile(p, int(dist.get(p, LIGHT.size())))
	for p in wall:
		_paint_wall(p)


func _paint_tile(p: Vector2i, d: int) -> void:
	if not solid.has(p):
		tiles.erase_cell(p)
		return
	var lvl := mini(d - 1, LIGHT.size() - 1)
	if solid[p] in ICY:
		lvl = mini(lvl, 3)              # ice is translucent: even deep inside a berg it keeps a cold glow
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
	var B := R + LIGHT.size() + 1
	var dist := {}
	var q: Array[Vector2i] = []
	for y in range(c.y - B, c.y + B + 1):
		for x in range(c.x - B, c.x + B + 1):
			var p := Vector2i(x, y)
			if not solid.has(p):
				continue
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if not dist.has(p) and not solid.has(p + Vector2i(dx, dy)):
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
			if solid.has(n) and not dist.has(n) and absi(n.x - c.x) <= B and absi(n.y - c.y) <= B:
				dist[n] = dp + 1
				q.append(n)
	for y in range(c.y - R, c.y + R + 1):
		for x in range(c.x - R, c.x + R + 1):
			var p := Vector2i(x, y)
			_paint_tile(p, int(dist.get(p, LIGHT.size())))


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
	if deco.has(p):
		for n in deco[p]:
			if is_instance_valid(n) and not n.is_queued_for_deletion():
				if n.has_method("shatter"):
					n.shatter()           # giant kelp breaks apart and rains kelp
					continue
				if n is Sprite2D and n.get_parent() != glow_layer:
					shatter_sprite(n)
				if n.has_meta("rubble_cells"):
					for c in n.get_meta("rubble_cells"):
						rubble.erase(c)
				if n.has_meta("drop"):
					spawn_drop(Vector2(p) * TILE + Vector2(4, -4), n.get_meta("drop"), int(n.get_meta("drop_n", 1)))
				n.queue_free()
		deco.erase(p)


## Removes a block; returns its material (or -1). Plants standing on it go too.
## Cut a plant standing in cell p (it is registered on the floor cell below).
func cut_plant(p: Vector2i) -> bool:
	var f := p + Vector2i.DOWN
	if solid.has(p) or not deco.has(f):
		return false
	_clear_deco(f)
	return true


func break_tile(p: Vector2i) -> int:
	if not solid.has(p) or not in_world(p):
		return -1
	var m: int = solid[p]
	solid.erase(p)
	_clear_deco(p)
	_refresh(p)
	explore.cell_changed(p)
	return m


func can_place(p: Vector2i) -> bool:
	if not in_world(p) or solid.has(p) or objects.has(p) or not _support(p):
		return false
	var cell := Rect2(Vector2(p) * TILE, Vector2(TILE, TILE))
	return not cell.intersects(Rect2(player.position - Vector2(4, 13), Vector2(8, 26)))


func place_tile(p: Vector2i, m: int) -> bool:
	if not can_place(p):
		return false
	solid[p] = m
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
	return r


func place_wall(p: Vector2i, row: int) -> bool:
	if not in_world(p) or wall.has(p) or solid.has(p):
		return false
	var ok := false
	for d in DIRS4:
		if wall.has(p + d) or solid.has(p + d):
			ok = true
	if not ok:
		return false
	wall[p] = row
	_paint_wall(p)
	explore.cell_changed(p)
	return true


## Placeable objects. Lights (glow lanterns) take one cell on any surface or wall.
## Furniture (def.w x def.h cells, anchored bottom-left at the cursor) needs floor under
## every column; doors are 1x3 and block the way while closed.
func _object_cells(p: Vector2i, def: Dictionary) -> Array:
	var cells := []
	for dy in int(def.get("h", 1)):
		for dx in int(def.get("w", 1)):
			cells.append(p + Vector2i(dx, -dy))
	return cells


func place_object(p: Vector2i, id: String) -> bool:
	var def: Dictionary = Game.items[id]
	var cells := _object_cells(p, def)
	var prect := Rect2(player.position - Vector2(4, 13), Vector2(8, 26))
	for c in cells:
		if not in_world(c) or solid.has(c) or objects.has(c):
			return false
		if def.type == "furniture" and Rect2(Vector2(c) * TILE, Vector2(TILE, TILE)).intersects(prect):
			return false
	if def.type == "furniture":
		for dx in int(def.w):
			if not solid.has(p + Vector2i(dx, 1)):
				return false
	elif not _support(p):
		return false
	var o := {"id": id, "nodes": [], "cells": cells, "origin": p, "open": false}
	var s := Sprite2D.new()
	s.texture = def.tex if not def.has("sprite") else load("res://" + def.sprite)
	if def.type == "furniture":
		s.centered = false
		# sink the 1px outline into the floor so legs touch the ground
		s.position = Vector2(p.x * TILE - 1, (p.y + 1) * TILE - s.texture.get_height() + 2)
	else:
		var th := float(s.texture.get_height())
		s.position = Vector2(p) * TILE + Vector2(TILE / 2, TILE / 2)
		if solid.has(p + Vector2i.DOWN):
			s.position.y = (p.y + 1) * TILE - th / 2.0 + 1.0       # stands on the floor
		elif solid.has(p + Vector2i.UP):
			s.position.y = p.y * TILE + th / 2.0 - 1.0             # hangs from the ceiling
	decor_back.add_child(s)
	o.nodes.append(s)
	o["sprite"] = s
	var gp := "res://assets/items/%s_glow.png" % id
	if def.type == "light":
		if ResourceLoader.exists(gp):
			var g := Sprite2D.new()
			g.texture = load(gp)
			g.position = s.position
			g.material = _sway_mat(0.0, true)
			glow_layer.add_child(g)
			o.nodes.append(g)
		var l := PointLight2D.new()
		l.texture = _light_tex
		l.texture_scale = 0.5 * float(def.get("light", 1.0))
		l.energy = 1.1
		l.color = Color(0.65, 1.0, 0.9)
		l.position = s.position
		decor_back.add_child(l)
		o.nodes.append(l)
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
		objects[c] = o
		explore.cell_changed(c)
	return true


func remove_object(p: Vector2i) -> String:
	if not objects.has(p):
		return ""
	var o: Dictionary = objects[p]
	for n in o.nodes:
		n.queue_free()
	for c in o.cells:
		objects.erase(c)
		explore.cell_changed(c)
	return o.id


## Click a door to toggle it. Clicked open = stays open; otherwise doors also open by
## themselves when you swim up to them and close once you are clear.
func toggle_door(p: Vector2i) -> bool:
	if not objects.has(p) or not Game.items[objects[p].id].get("door", false):
		return false
	var o: Dictionary = objects[p]
	_set_door(o, not o.open)
	o["held"] = o.open
	return true


func _set_door(o: Dictionary, open_: bool) -> void:
	if o.open == open_:
		return
	var def: Dictionary = Game.items[o.id]
	o.open = open_
	o.body.set_deferred("disabled", open_)
	o.sprite.texture = load("res://" + (def.sprite_open if open_ else def.sprite))
	dust.puff(o.sprite.position + Vector2(4, 20), Vector2(0, -4), Color(0.7, 0.5, 0.8), 3)


func _update_doors() -> void:
	var seen := {}
	for c in objects:
		var o: Dictionary = objects[c]
		if seen.has(o.origin) or not o.has("body"):
			continue
		seen[o.origin] = true
		var centre := Vector2(o.origin.x * TILE + 4, (o.origin.y - 1) * TILE + 4)
		var d := (player.global_position - centre).abs()
		var near := d.x < 14.0 and d.y < 22.0
		var inside := d.x < 9.0 and d.y < 26.0
		if near:
			_set_door(o, true)
		elif o.open and not o.get("held", false) and not inside:
			_set_door(o, false)


## Is a box (centre, half-size in px) clear of solid blocks? Checks corners and edge
## midpoints, enough for boxes up to one tile (8px) per half-size.
func box_free(c: Vector2, half: Vector2) -> bool:
	for sx in [-1.0, 0.0, 1.0]:
		for sy in [-1.0, 0.0, 1.0]:
			if solid.has(Vector2i(((c + Vector2(sx * half.x, sy * half.y)) / TILE).floor())):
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


## Where a segment stops at the first solid block.
func clip_to_solid(a: Vector2, b: Vector2) -> Vector2:
	var n := int(ceil(a.distance_to(b))) + 1
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		if solid.has(Vector2i((p / TILE).floor())):
			return p
	return b


func near_station(id: String) -> bool:
	var c := Vector2i((player.global_position / TILE).floor())
	for y in range(c.y - 5, c.y + 6):
		for x in range(c.x - 6, c.x + 7):
			var p := Vector2i(x, y)
			if objects.has(p) and objects[p].id == id:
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
	var a := origin
	var b := clip_to_solid(origin, origin + dir * reach)      # no hitting through blocks
	for i in 9:
		break_rubble(Vector2i((a.lerp(b, i / 8.0) / TILE).floor()))
	for c in get_tree().get_nodes_in_group("creatures"):
		if c.has_method("brush"):
			c.brush(a, b)                  # e.g. jellyfish tentacles swing aside (no damage)
		if c.has_method("hit_test"):       # long bodies / weak points test the swing themselves
			if c.hit_test(a, b):
				c.hurt(dmg * randf_range(0.85, 1.15), origin, knock)
			continue
		var q := Geometry2D.get_closest_point_to_segment(c.global_position, a, b)
		var rr := 7.0
		if c.has_method("hit_radius"):
			rr = c.hit_radius()
		if q.distance_to(c.global_position) < rr:
			c.hurt(dmg * randf_range(0.85, 1.15), origin, knock)
	for sc in fish_root.get_children():
		if sc.has_method("hit_segment"):
			sc.hit_segment(a, b, dmg)
	for k in kelps.duplicate():
		if is_instance_valid(k) and absf(k.global_position.x - a.x) < 60.0:
			k.hit_test(a, b, dmg)


var _iframes := 0.0


func hurt_player(amount: float, from: Vector2) -> void:
	if _iframes > 0.0:
		return
	_iframes = 0.7
	var d := Game.damage(amount)
	Game.popup.emit(player.global_position + Vector2(0, -12), str(int(d)), Color(1, 0.35, 0.35))
	player.velocity += (player.global_position - from).normalized() * 120.0
	player.flash(0.7)


## Rolls a creature's drop table: [[item, chance, min, max], ...]
func roll_drops(drops: Array, pos: Vector2) -> void:
	for d in drops:
		if rng.randf() < float(d[1]):
			spawn_drop(pos, d[0], rng.randi_range(int(d[2]), int(d[3])))


func creature_died(c: Node2D) -> void:
	creature_killed(c)
	spawn_remains(c.global_position, c.sprite, true)
	c.queue_free()


## Bookkeeping for a kill (drops, spawn counts) without removing the node, for creatures
## that play their own death (jellyfish tentacles collapsing, a sea spider curling up).
func creature_killed(c: Node2D) -> void:
	dust.puff(c.global_position, Vector2(0, -8), Color(0.95, 0.9, 1.0), 12)
	roll_drops(c.def.get("drops", []), c.global_position)
	var key: String = c.get_meta("spawn_key", c.def.get("group", c.def.name))
	_alive[key] = maxi(0, int(_alive.get(key, 1)) - 1)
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
func _spawn_creatures(initial: bool) -> void:
	for sp in BIOMES[biome].spawns:
		var name_: String = sp[0]
		if rng.randf() > float(sp[3]):
			continue
		var tries := 0
		while int(_alive.get(name_, 0)) < int(sp[1]) and tries < 60:
			tries += 1
			var p := _habitat_point(sp[2])
			if p == Vector2.INF:
				continue
			if not initial and p.distance_to(player.global_position) < 200.0:
				continue
			if h_is_floor(sp[2]):
				p.y += 1.0
			if p.distance_to(spawn_point) < 22.0 * TILE:
				continue
			var d := _pick_species(name_)
			if _is_big(d) and _big_nearby(p, 150.0):
				continue                          # big encounters never stack on top of each other
			var n := 1
			var pack: Array = []
			if d.has("pack") and int(sp[1]) - int(_alive.get(name_, 0)) < int(d.pack[0]):
				break                             # no room for a whole pod / pack
			if d.has("pack"):
				n = mini(rng.randi_range(int(d.pack[0]), int(d.pack[1])), int(sp[1]) - int(_alive.get(name_, 0)))
				n = maxi(1, n)
			for i in n:
				var q := p if i == 0 else unstick(p + Vector2(rng.randf_range(-30, 30), rng.randf_range(-14, 14)), Vector2(6, 4))
				var c := spawn_creature(d, q, name_)
				if d.has("pack"):
					pack.append(c)
					c.pack = pack
				if d.has("calves") and Game.creatures.has(str(d.calf)):
					for k in rng.randi_range(int(d.calves[0]), int(d.calves[1])):
						var cq := unstick(q + Vector2(rng.randf_range(-40, -20), rng.randf_range(4, 16)), Vector2(6, 5))
						var calf := spawn_creature(Game.creatures[str(d.calf)], cq, str(d.calf))
						calf.mother = c
						c.calves.append(calf)
			if not initial:
				break


## Make one creature with the right script for its ai. spawn_key = the spawn-table name it
## counts against (so deaths free up the right slot).
func spawn_creature(d: Dictionary, p: Vector2, spawn_key := "") -> Node2D:
	var c := Node2D.new()
	var path := "res://scripts/creature.gd"
	match str(d.get("ai", "")):
		"urchin": path = "res://scripts/urchin.gd"
		"flock", "stalker", "charger", "pod": path = "res://scripts/swimmer.gd"
		"jelly": path = "res://scripts/jellyfish.gd"
		"spider": path = "res://scripts/sea_spider.gd"
	c.set_script(load(path))
	creature_root.add_child(c)
	c.setup(self, d, p, rng.randi())
	var key := spawn_key if spawn_key != "" else str(d.get("group", d.name))
	c.set_meta("spawn_key", key)
	_alive[key] = int(_alive.get(key, 0)) + 1
	return c


func _is_big(d: Dictionary) -> bool:
	return str(d.get("ai", "")) in BIG_AI and not bool(d.get("young", false))


func _big_nearby(p: Vector2, r: float) -> bool:
	for c in get_tree().get_nodes_in_group("creatures"):
		if _is_big(c.def) and c.global_position.distance_to(p) < r:
			return true
	return false


## A spawn name is a species, or a group (e.g. "crab" = any crab_<colour>_<size>).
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
	var x := rng.randi_range(6, W - 7)
	var y: int
	match h:
		"open":
			y = surface[x] - rng.randi_range(8, 18)
			if biome == "kelp" and _kelp_density(Vector2(x * TILE, y * TILE)) > 0.5:
				return Vector2.INF                  # sea bass want the open gaps
		"reef": y = surface[x] - rng.randi_range(2, 5)
		"upper": y = maxi(8, surface[x] - rng.randi_range(22, 34))
		"cave": y = surface[x] + rng.randi_range(14, 60)
		"seabed": y = surface[x] - 1
		"rocktop", "pebble", "sand", "crevice", "boulder", "floor", "stonebed", "rock", "star":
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
		if not rubble_defs.has(d.mat):
			rubble_defs[d.mat] = []
		rubble_defs[d.mat].append(d)


## Rubble sits on floor cell p (1 or 2 tiles wide). Purely decorative.
func _place_rubble(p: Vector2i, used: Dictionary) -> void:
	var list: Array = rubble_defs.get(RUBBLE_MAT[int(solid[p])], [])
	if list.is_empty():
		return
	var d: Dictionary = list[rng.randi() % list.size()]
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
	if not rubble.has(cell):
		return false
	var s: Sprite2D = rubble[cell]
	if is_instance_valid(s):
		dust.puff(s.position + s.texture.get_size() / 2.0, Vector2(0, -8), mat_color(int(s.get_meta("rubble_mat"))), 6)
		shatter_sprite(s)
		for c in s.get_meta("rubble_cells"):
			rubble.erase(c)
		s.queue_free()
	else:
		rubble.erase(cell)
	return true


func _load_decor() -> void:
	var defs: Array = []
	for path in ["res://assets/decor/decor.json", "res://assets/decor/arctic/arctic_decor.json"]:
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
					kind = "coral_big" if r < 0.2 else ("coral" if r < 0.7 else ("whip" if r < 0.8 else ("glow" if r < 0.92 else "")))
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
			var d: Dictionary = list[rng.randi() % list.size()]
			var span := int(ceil(d.w / float(TILE)))
			if kind == "coral_big":
				var ok := true
				for i in span:
					if not _floor(p + Vector2i(i, 0)) or used.has(p + Vector2i(i, 0)):
						ok = false
				if not ok:
					d = decor_defs["coral"][rng.randi() % decor_defs["coral"].size()]
					span = int(ceil(d.w / float(TILE)))
			var nodes := _place(d, p + Vector2i(span / 2, 0) if kind == "coral_big" else p, cave)
			for i in span:
				used[p + Vector2i(i, 0)] = true
				_register(p + Vector2i(i, 0), nodes)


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
	_plankton.amount = 45
	_plankton.lifetime = 7.0
	_plankton.preprocess = 7.0
	_plankton.local_coords = false
	_plankton.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_plankton.emission_rect_extents = Vector2(190, 110)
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
	var nodes: Array = [s]
	if d.kind == "kelp":
		s.set_meta("drop", "kelp_fiber")
	if d.glow:
		var g := Sprite2D.new()
		g.texture = d.glow_tex
		g.centered = false
		g.position = s.position
		g.material = _sway_mat(d.sway, true)
		glow_layer.add_child(g)
		nodes.append(g)
		if (cave or p.y > surface[p.x] + 1 or rng.randf() < 0.15) and _lights < MAX_LIGHTS:
			_lights += 1
			var l := PointLight2D.new()
			l.texture = _light_tex
			l.texture_scale = 0.35 + d.h / 120.0
			l.energy = 0.8
			l.color = Color(0.5, 0.9, 1.0)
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
	if biome == "arctic":
		for i in 9:                                   # char schools under and around the ice
			var x := rng.randi_range(20, W - 20)
			if surface[x] - ceil_y[x] > 12:
				_school("arctic_char", x, ceil_y[x] + rng.randi_range(3, 10), 80 + i)
		for i in 8:                                   # cod: loners and small groups low down
			var x := rng.randi_range(12, W - 12)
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
		for i in 9:                                   # wrasse: busy groups mid/upper forest
			var x := rng.randi_range(20, W - 20)
			_school("wrasse", x, surface[x] - rng.randi_range(10, 24), i)
		for i in 7:                                   # kelp perch: bigger mid-water schools
			var x := 20 + i * (W - 40) / 7 + rng.randi_range(0, 20)
			_school("kelp_perch", x, surface[x] - rng.randi_range(12, 22), 30 + i)
		for i in 2:                                   # damselfish: rare loners / pairs
			var x := rng.randi_range(12, W - 12)
			_school("damselfish", x, surface[x] - rng.randi_range(3, 8), 50 + i)
		return
	var species := ["fish_yellow", "fish_orange", "fish_blue", "fish_pink"]
	for i in 11:                                      # reef schools, mostly in the upper water
		var x := W / 2 - 140 + i * 26 + rng.randi_range(-8, 8)
		var up := rng.randf() < 0.75
		_school(species[i % species.size()], x, surface[x] - (rng.randi_range(18, 30) if up else rng.randi_range(9, 14)), i)


func _school(species: String, x: int, top_row: int, seed_: int) -> void:
	var d: Dictionary = Game.creatures[species]
	var sp: Dictionary = d.get("school", {"count": [4, 7], "span": [140, 72]})
	var span := Vector2(sp.span[0], sp.span[1])
	var school := Node2D.new()
	school.set_script(load("res://scripts/fish_school.gd"))
	fish_root.add_child(school)
	var rect := Rect2(Vector2(x * TILE, maxi(2, top_row) * TILE) - span * Vector2(0.5, 0.3), span)
	school.setup(d, rng.randi_range(int(sp.count[0]), int(sp.count[1])), rect, player, seed_, self)


func h_is_floor(h: String) -> bool:
	return h in ["seabed", "rock"] and biome != "rocky"


## Dolphin pod: 2-3 swim across the map together in one direction, then leave.
func _spawn_dolphin_pod() -> void:
	var dir := 1.0 if rng.randf() < 0.5 else -1.0
	var x0: float = 3.0 * TILE if dir > 0 else float((W - 3) * TILE)
	var y0 := float(S0 - rng.randi_range(18, 28)) * TILE
	for i in rng.randi_range(2, 3):
		var c := Node2D.new()
		c.set_script(load("res://scripts/creature.gd"))
		creature_root.add_child(c)
		c.setup(self, Game.creatures["dolphin"], Vector2(x0 - dir * i * 22.0, y0 + (i % 2) * 9.0 - 4.0), rng.randi())
		c.travel_dir = dir


## How crowded with kelp the water around `p` is (0..1).
func _kelp_density(p: Vector2) -> float:
	var n := 0
	for k in kelps:
		if is_instance_valid(k) and absf(k.global_position.x - p.x) < 40.0 and p.y > k.global_position.y - k.height_px() and p.y < k.global_position.y + 8.0:
			n += 1
	return clampf(n / 6.0, 0.0, 1.0)


func kelp_broken(k: Node2D) -> void:
	kelps.erase(k)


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
			var d: Dictionary = list[rng.randi() % list.size()]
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
	p.amount = 26
	p.lifetime = 10.0
	p.preprocess = 10.0
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(190, 110)
	p.direction = Vector2(1, 0.4)
	p.spread = 70.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 6.0
	p.gravity = Vector2(0, 1.2)
	p.angular_velocity_min = -40.0
	p.angular_velocity_max = 40.0
	p.color = Color(0.9, 1.0, 0.8, 0.8)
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
		var img := tex.get_image()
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
	p.amount = 70
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(190, 110)
	p.direction = Vector2(1, 0.3)
	p.spread = 60.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 4.0
	p.gravity = Vector2(0, 1.5)
	p.color = Color(0.85, 0.95, 1.0, 0.45)
	player.get_node("Camera2D").add_child(p)


func _setup_parallax() -> void:
	for c in parallax_root.get_children():
		c.queue_free()
	_layers.clear()
	var cam0 := player.position
	# [texture, scroll factor x, factor y, ridge screen-y at spawn, colour below]
	for spec in BIOMES[biome].bg:
		var layer := Node2D.new()
		parallax_root.add_child(layer)
		var tex: Texture2D = load("res://assets/bg/%s.png" % spec[0])
		for k in 2:
			var s := Sprite2D.new()
			s.texture = tex
			s.centered = false
			s.position = Vector2(k * tex.get_width(), 0)
			layer.add_child(s)
		var below := ColorRect.new()
		below.color = spec[4]
		below.position = Vector2(0, tex.get_height())
		below.size = Vector2(tex.get_width() * 2, 4000)
		layer.add_child(below)
		if spec.size() > 5:                           # layers that hang from the top (arctic ice)
			var above := ColorRect.new()
			above.color = spec[5]
			above.position = Vector2(0, -4000)
			above.size = Vector2(tex.get_width() * 2, 4000)
			layer.add_child(above)
		var fy: float = spec[2]
		var base_y := cam0.y * fy - 90.0 + float(spec[3])
		_layers.append({"node": layer, "fx": spec[1], "fy": fy, "base": base_y, "w": tex.get_width()})


func _update_parallax() -> void:
	var c := cam.get_screen_center_position()
	for L in _layers:
		var n: Node2D = L.node
		n.position = Vector2(c.x - 160.0 - fposmod(c.x * L.fx, L.w), c.y * (1.0 - L.fy) + L.base).round()


# =================================================================== debug autoplay
## godot --path game -- --shot=C:/dir/prefix  -> prefix_0..3.png while swimming around
func _autoplay() -> void:
	_frame += 1
	var hud = get_node_or_null("/root/GameRoot/HUD/Root")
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
			for c in get_tree().get_nodes_in_group("creatures"):
				if c.global_position.distance_to(player.global_position) < 80.0:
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
			cam.zoom = Vector2(0.25, 0.25)
			player.position = Vector2(W / 2 * TILE, (S0 + 10) * TILE)
		335: _snap(4)
		336: get_tree().quit()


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
			if depth > 16 and n_cave.get_noise_2d(p.x, p.y) > 0.42 - depth * 0.002:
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
			var d: Dictionary = list[rng.randi() % list.size()]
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
		parallax_root.move_child(_whale, 1)               # between the far and mid layers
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
	var x := rng.randi_range(6, W - 7)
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
