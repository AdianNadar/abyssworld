extends RefCounted
## Coral lab (--start=coral_lab, coral_test.bat): a fixed hand-built test world for tuning coral
## placement. No terrain generator runs: `terrain()` lays the same three test zones every time
## (Rocky Reef | Arctic | spawn | Beginner Reef), each the same template so the biomes compare
## fairly: sandy flats with mounds, a cliff with ledges both sides, an arch with an overhang, a lone
## pillar and a cave below the seabed (two shafts, a hanging rock in the middle).
## `populate()` fills each zone with its biome's coral (scripts/coral.gd); F8 in the lab re-reads
## game/data/coral_rules.json and rerolls the coral only, with a new seed.

const S := 70                                     # seabed row (= world S0)
const ZW := 72                                    # zone width
const ZONES := [[14, "rocky", "ROCKY REEF"], [88, "arctic", "ARCTIC"], [170, "reef", "BEGINNER REEF"]]

static var seed_n := 1


## Builds solid / wall / surface for the whole lab world (replaces the biome generator).
static func terrain(w) -> void:
	var M = w.Mat
	w.solid.clear()
	w.wall.clear()
	w.surface.resize(w.W)
	for x in w.W:
		w.surface[x] = S
	var mats := {"rocky": [M.PEBBLES, M.SEDIMENT, M.MOSSROCK], "arctic": [M.SILT, M.FROSTROCK, M.FROSTROCK],
			"reef": [M.SAND, M.REEF, M.REEF]}
	for x in w.W:                                     # ground
		var zm: Array = mats.reef
		for z in ZONES:
			if x >= z[0] and x < z[0] + ZW:
				zm = mats[z[1]]
		for y in range(S, w.H):
			var d := y - S
			w.solid[Vector2i(x, y)] = zm[0] if d < 4 else (zm[1] if d < 40 else M.CAVE)
			if d > 2:
				w.wall[Vector2i(x, y)] = zm[1] if d < 40 else M.CAVE
	for z in ZONES:
		_zone(w, int(z[0]), mats[z[1]])
	for y in range(-1, w.H + 1):                      # world border
		w.solid[Vector2i(-1, y)] = M.CAVE
		w.solid[Vector2i(w.W, y)] = M.CAVE
	for x in range(-1, w.W + 1):
		w.solid[Vector2i(x, w.H)] = M.CAVE
		w.solid[Vector2i(x, -1)] = M.CAVE


static func _box(w, x0: int, y0: int, x1: int, y1: int, m: int) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			w.solid[Vector2i(x, y)] = m


static func _hole(w, x0: int, y0: int, x1: int, y1: int) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			w.solid.erase(Vector2i(x, y))


## One test zone at x0 (template coords dx from x0, rows from the seabed S).
static func _zone(w, x0: int, zm: Array) -> void:
	var top: int = zm[0]
	var rock: int = zm[2]
	_box(w, x0 + 4, S - 1, x0 + 11, S - 1, top)        # mounds on the flats
	_box(w, x0 + 6, S - 2, x0 + 9, S - 2, top)
	_box(w, x0 + 22, S - 14, x0 + 31, S - 1, rock)     # cliff
	_box(w, x0 + 18, S - 7, x0 + 21, S - 7, rock)      # ledge west
	_box(w, x0 + 32, S - 10, x0 + 35, S - 10, rock)    # ledge east
	_box(w, x0 + 44, S - 9, x0 + 45, S - 1, rock)      # arch pillar
	_box(w, x0 + 38, S - 10, x0 + 53, S - 10, rock)    # arch roof (overhangs both sides)
	_box(w, x0 + 60, S - 8, x0 + 61, S - 1, rock)      # lone pillar
	_hole(w, x0 + 8, S + 8, x0 + 40, S + 17)           # cave
	_hole(w, x0 + 12, S, x0 + 14, S + 7)               # shaft west
	_hole(w, x0 + 36, S, x0 + 38, S + 7)               # shaft east
	_box(w, x0 + 23, S + 8, x0 + 26, S + 12, rock)     # hanging rock in the cave
	_hole(w, x0 + 52, S + 4, x0 + 66, S + 9)           # small grotto (closed: walls + ceiling only)


static func populate(w) -> void:
	if w.coral == null:
		return
	w.coral.clear()
	w.coral.load_rules()
	for z in ZONES:
		w.coral.populate(Rect2i(int(z[0]) - 1, S - 22, ZW + 2, 42), str(z[1]), seed_n * 7919 + int(z[0]))
	_labels(w)
	var by := {}
	for p in w.coral.pieces:
		var k: String = "%s %s" % [p.layer, "wall" if str(p.mount).begins_with("wall") else p.mount]
		by[k] = by.get(k, 0) + 1
	print("coral lab: %d pieces (seed %d) %s" % [w.coral.pieces.size(), seed_n, by])


static func reroll(w) -> void:
	seed_n += 1
	populate(w)
	Game.message("Coral rerolled (seed %d, rules reloaded)" % seed_n, Color(0.7, 0.9, 1.0))


static func _labels(w) -> void:
	for n in w.decor_front.get_children():
		if n.has_meta("coral_lab"):
			n.queue_free()
	for z in ZONES:
		var l := Label.new()
		l.text = str(z[2])
		l.set_meta("coral_lab", true)
		l.add_theme_font_override("font", Game.font)
		l.add_theme_font_size_override("font_size", 8)
		l.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6))
		l.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.1))
		l.add_theme_constant_override("outline_size", 2)
		l.position = Vector2((int(z[0]) + 2) * 8, (S - 24) * 8)
		l.z_index = 20
		w.decor_front.add_child(l)
