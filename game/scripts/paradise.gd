extends RefCounted
## Ocean Paradise (menu > Preset Worlds; presets.gd PARADISE, world `_start` "paradise"): the
## Beginner Reef test world (no hot vent or lab: world._gen_biome skips them) with its seabed
## levelled into a finished, polished base, as if a player had spent a day building it. Never
## saved: rebuilt fresh on every entry. Left to right along the flattened seabed (ground row G =
## the natural seabed under the Tide Beacon):
##   Training Grounds  a sandstone pavilion: training dummies (small, large, the Ultra), a chest
##                     of weapons to try, chandeliers.
##   Storage Hall      two floors of chests, every item in the game sorted by class (named
##                     chests, glass Accessory chests), the Iron Vault; a block statue of a crab
##                     on the roof; under it the Block Museum (one pillar of every block, its wall
##                     behind).
##   Workshop          every crafting station in a wooden hall.
##   Statue Garden     a golden fish of blocks, coral and a planted kelp bed.
##   Plaza             the Tide Beacon under a marble arch with a frost narwhal on it, the
##                     Sundial, the Gold Throne and the Burst Statue.
##   Trophy Hall       a gold temple: the Shiny Gold Relic and every boss trophy on plinths.
##   Village           five two-storey houses, one furniture set per floor, each furnished and
##                     with a chest of its set.

var w                                   # the world (untyped: we reach into its internals)
var M: Dictionary                       # world.gd's Mat enum
var G := 0                              # ground row (top solid row of the levelled seabed)
var NAT := 40
const X0 := 3                           # the levelled strip
const X1 := 316

# set -> [shell Mat, wall Mat]  (walls are placed walls: Mat + NAT)
var SETS := {}


func build(world) -> void:
	w = world
	M = w.get_script().get_script_constant_map()["Mat"]
	NAT = int(w.NAT)
	SETS = {
		"coral": [M.CORALBRICK, M.CORALBRICK], "sandstone": [M.SANDSTONE, M.SANDSTONE],
		"wood": [M.DECK, M.HULL], "mossy": [M.MOSSBRICK, M.MOSSBRICK],
		"frost": [M.FROSTBRICK, M.FROSTBRICK], "glacial": [M.BLUEICE, M.BLUEICE],
		"grave": [M.GRAVEBRICK, M.GRAVEBRICK], "glass": [M.GLASS, M.GLASS],
		"gold": [M.GOLDPLATE, M.GOLDPLATE], "titanium": [M.TIPLATE, M.TIPLATE],
	}
	G = int(w.surface[w.W / 2 - 6])
	_level()
	_training(5)
	_storage(40)
	_workshop(89)
	_garden(122)
	_plaza(147)
	_trophies(164)
	var houses := [["coral", "sandstone"], ["wood", "mossy"], ["frost", "glacial"], ["grave", "glass"], ["gold", "titanium"]]
	for i in houses.size():
		_house(193 + i * 25, houses[i][0], houses[i][1])
	_paths()
	for sp in [["training", 21, -7], ["storage", 63, -9], ["museum", 63, 5], ["workshop", 104, -5], ["garden", 133, -7],
			["plaza", 154, -9], ["trophies", 177, -6], ["houses1", 214, -7], ["houses2", 264, -7], ["houses3", 304, -7]]:
		w._furn_rooms.append({"kind": sp[0], "c": Vector2i(int(sp[1]), G + int(sp[2]))})   # --structs photos
	w._paint()
	var bx: int = w.W / 2 - 6
	w.player.position = Vector2((bx + 3) * w.TILE + 4, (G - 1) * w.TILE)
	w.player.velocity = Vector2.ZERO
	w._follow_camera()
	Game.popup.emit(w.player.global_position + Vector2(0, -24), "Welcome to Ocean Paradise", Color(1.0, 0.9, 0.6))


# ------------------------------------------------------------------ helpers
func _c(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)


func blk(x: int, y: int, m: int, sh := 0) -> void:
	var c := _c(x, y)
	w._free_deco(c)
	w.solid[c] = m
	if sh == 0:
		w.shape.erase(c)
	else:
		w.shape[c] = sh


func air(x: int, y: int) -> void:
	var c := _c(x, y)
	w._free_deco(c)
	w.solid.erase(c)
	w.shape.erase(c)


func bg(x: int, y: int, m: int) -> void:
	w.wall[_c(x, y)] = m + NAT


func obj(x: int, y: int, id: String) -> Variant:
	if not Game.items.has(id):
		return null
	if w.place_object(_c(x, y), id, true):
		return w.objects[_c(x, y)]
	return null


func label(text: String, x: int, y: int, col := Color(1.0, 0.92, 0.6), size := 8) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Game.font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.1))
	l.add_theme_constant_override("outline_size", 2)
	l.position = Vector2(x * w.TILE, y * w.TILE)
	l.z_index = 20
	w.decor_back.add_child(l)


func fill(o, stock: Array) -> void:
	if o == null or not o.has("storage"):
		return
	var st: Array = o.storage
	for i in mini(stock.size(), st.size()):
		st[i] = {"id": stock[i][0], "n": int(stock[i][1])}


## A block picture from rows of characters: key maps a char to a Mat ('.' = leave alone).
func picture(x: int, y: int, rows: Array, key: Dictionary) -> void:
	for j in rows.size():
		var row: String = rows[j]
		for i in row.length():
			var ch := row[i]
			if key.has(ch):
				blk(x + i, y + j, int(key[ch]))


## A box: shell blocks on the edges (x0..x1, y0..y1), back wall inside.
func shell(x0: int, y0: int, x1: int, y1: int, m: int, back: int) -> void:
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			if x == x0 or x == x1 or y == y0 or y == y1:
				blk(x, y, m)
			else:
				air(x, y)
				bg(x, y, back)


## A mansard roof: `rows` rows above y, each one block narrower on both sides, slopes at the ends.
func roof(x0: int, x1: int, y: int, rows: int, m: int) -> void:
	var slopes: bool = m in [M.HULL, M.DECK, M.BEAM, M.GLASS, M.GOLDPLATE, M.MARBLE, M.FROSTBRICK, M.MOSSBRICK,
			M.CORALBRICK, M.GRAVEBRICK, M.SANDSTONE, M.BLUEICE, M.ICE]
	for k in rows:
		var a := x0 + k
		var b := x1 - k
		if b - a < 2:
			break
		for x in range(a, b + 1):
			var sh := 0
			if slopes and x == a:
				sh = w.SHAPE_BR
			elif slopes and x == b:
				sh = w.SHAPE_BL
			blk(x, y - k, m, sh)


func door_gap(x: int, yb: int) -> void:
	for dy in 3:
		air(x, yb - dy)


func lantern_post(x: int, h: int, lantern := "glow_lantern") -> void:
	for dy in h:
		obj(x, G - 1 - dy, "wood_pole")
	obj(x, G - 1 - h, lantern)


# ------------------------------------------------------------------ the ground
func _level() -> void:
	for x in range(X0, X1 + 1):
		for y in range(G - 45, G):
			var c := _c(x, y)
			air(x, y)
			w.wall.erase(c)
			w.ropes.erase(c)
			if w.rubble.has(c):
				if is_instance_valid(w.rubble[c]):
					w.rubble[c].queue_free()
				w.rubble.erase(c)
		for y in range(G, G + 4):
			blk(x, y, M.SAND)
		var y2 := G + 4
		while y2 < G + 40 and not w.solid.has(_c(x, y2)):
			blk(x, y2, M.SAND)
			y2 += 1
		w.surface[x] = G
	for c in w.objects.keys():                         # surface chests in the way
		if c.x >= X0 and c.x <= X1 and c.y >= G - 45 and c.y < G:
			w.remove_object(c)
	for k in w.kelps.duplicate():                      # giant kelp
		var kx: float = k.position.x / w.TILE
		if kx >= X0 - 1 and kx <= X1 + 1:
			w.kelps.erase(k)
			k.queue_free()
	for c in w.deco.keys():                            # anything left standing on the old seabed
		if c.x >= X0 and c.x <= X1 and c.y < G:
			w._free_deco(c)


## Glow patches and lantern posts along the open seabed between the buildings, coral on the sand.
func _paths() -> void:
	for x in [3, 38, 87, 120, 191, 216, 241, 266, 291, 316]:
		lantern_post(x, 2)
	for x in range(X0, X1 + 1):
		var f := _c(x, G)
		if w.solid.get(f, -1) == M.SAND and not w.solid.has(f + Vector2i.UP) and not w.objects.has(f + Vector2i.UP) \
				and not w.deco.has(f) and w.rng.randf() < 0.18:
			w._put(["coral", "coral", "whip", "glow", "sand"][w.rng.randi() % 5], f)


# ------------------------------------------------------------------ districts
func _training(x0: int) -> void:
	var x1 := x0 + 32
	for x in range(x0, x1 + 1):
		blk(x, G, M.SANDSTONE)
		blk(x, G - 13, M.MARBLE)
		blk(x, G - 14, M.GOLDPLATE)
		for y in range(G - 12, G):
			if x == x0 or x == x1:
				blk(x, y, M.SANDSTONE)
			else:
				bg(x, y, M.SANDSTONE if (x + y) % 6 != 0 else M.CORALBRICK)
	for x in range(x0 + 1, x1):
		bg(x, G - 12, M.GOLDPLATE)
	door_gap(x0, G - 1)
	door_gap(x1, G - 1)
	obj(x0, G - 1, "sandstone_door")
	obj(x1, G - 1, "sandstone_door")
	obj(x0 + 2, G - 1, "large_dummy")
	obj(x0 + 6, G - 1, "large_dummy")
	obj(x0 + 10, G - 1, "dummy")
	obj(x0 + 13, G - 1, "dummy")
	var ch = obj(x0 + 16, G - 1, "titanium_chest")
	obj(x0 + 18, G - 1, "sandstone_lamp")
	obj(x0 + 20, G - 1, "ultra_dummy")
	obj(x0 + 31, G - 1, "sandstone_lamp")
	obj(x0 + 4, G - 12, "sandstone_chandelier")
	obj(x0 + 14, G - 12, "sandstone_chandelier")
	if ch:
		ch["name"] = "Training Weapons"
		var stock: Array = []
		for id in _sorted_ids(func(it): return it.get("class", "") == "Weapon"):
			stock.append([id, 1 if Game.items[id].get("stack", 1) <= 1 else mini(int(Game.items[id].stack), 99)])
		fill(ch, stock)
	label("Training Grounds", x0 + 9, G - 17)


func _storage(x0: int) -> void:
	var x1 := x0 + 46
	shell(x0, G - 16, x1, G, M.CORALBRICK, M.CORALBRICK)
	for x in range(x0, x1 + 1):                        # the floor between the storeys, trims
		blk(x, G - 8, M.SANDSTONE)
		blk(x, G, M.SANDSTONE)
		blk(x, G - 16, M.GOLDPLATE)
	for x in range(x0 + 21, x0 + 24):                  # a way up through the floor, with chains
		air(x, G - 8)
		for y in range(G - 15, G - 7):
			if x == x0 + 22:
				w.ropes[_c(x, y)] = "chain"
	for wx in range(x0 + 4, x1 - 2, 6):                # windows in the back wall
		for y in [G - 6, G - 5, G - 4, G - 14, G - 13, G - 12]:
			bg(wx, y, M.GLASS)
			bg(wx + 1, y, M.GLASS)
	door_gap(x0, G - 1)
	door_gap(x1, G - 1)
	door_gap(x0, G - 9)
	door_gap(x1, G - 9)
	obj(x0, G - 1, "coral_door")
	obj(x1, G - 1, "coral_door")
	obj(x0, G - 9, "coral_door")
	obj(x1, G - 9, "coral_door")
	roof(x0 - 1, x1 + 1, G - 17, 4, M.CORALBRICK)
	for x in range(x0 + 3, x1 - 2):
		blk(x, G - 20, M.CORALBRICK)
	# every item, sorted by class then name, into named chests
	var groups := [
		["Weapons", "titanium_chest", func(it): return it.get("class", "") == "Weapon"],
		["Armour", "gold_chest", func(it): return it.get("class", "") == "Armour"],
		["Accessories", "glass_chest", func(it): return it.get("class", "") == "Accessory"],
		["Tools", "wood_chest", func(it): return it.get("class", "") == "Tool"],
		["Potions & Food", "coral_chest", func(it): return it.get("class", "") == "Consumable"],
		["Mounts, Hooks & Pets", "gold_chest", func(it): return it.get("class", "") in ["Mount", "Hook", "Pet"]],
		["Blocks", "sandstone_chest", func(it): return it.get("class", "") == "Block"],
		["Walls", "grave_chest", func(it): return it.get("class", "") == "Wall"],
		["Materials", "mossy_chest", func(it): return it.get("class", "") == "Material"],
		["Stations & Monuments", "wood_chest", func(it): return it.get("class", "") in ["Station", "Monument"]],
		["Furniture & Lights", "frost_chest", func(it): return it.get("class", "") == "Decor"],
	]
	var spots: Array = []
	for yb in [G - 1, G - 9]:
		for x in range(x0 + 2, x1 - 2, 3):
			if yb == G - 9 and x + 1 >= x0 + 21 and x <= x0 + 23:
				continue                               # the way up
			spots.append(_c(x, yb))
	var si := 0
	for gdef in groups:
		var ids := _sorted_ids(gdef[2])
		var part := 0
		while not ids.is_empty() and si < spots.size():
			var take := ids.slice(0, 30)
			ids = ids.slice(30)
			part += 1
			var sp: Vector2i = spots[si]
			si += 1
			var o = obj(sp.x, sp.y, str(gdef[1]))
			if o:
				o["name"] = str(gdef[0]) + ("" if part == 1 and ids.is_empty() else " %d" % part)
				var stock: Array = []
				for id in take:
					stock.append([id, mini(int(Game.items[id].get("stack", 1)), 999)])
				fill(o, stock)
	if si < spots.size():                              # the shared Iron Vault: building stock
		var sp: Vector2i = spots[si]
		var v = obj(sp.x, sp.y, "iron_vault")
		if v:
			fill(v, [["coralstone", 999], ["coral_brick", 999], ["sandstone", 999], ["glass_block", 999],
					["gold_plated", 999], ["titanium_brick", 999], ["frost_brick", 999], ["mossy_brick", 999],
					["grave_brick", 999], ["blue_ice", 999], ["wood", 999], ["chain", 999], ["kelp_rope", 999],
					["glow_patch", 99], ["glow_juice", 30], ["fish_juice", 30]])
	for x in [x0 + 9, x0 + 33]:
		obj(x, G - 7, "gold_chandelier")
		obj(x, G - 15, "gold_chandelier")
	# the Block Museum under the hall, and a crab statue on the roof
	_museum(x0, x1)
	picture(x0 + 17, G - 27, [
		"C...........C",
		"CC.........CC",
		".CC.......CC.",
		"..CCCCCCCCC..",
		".CCDCCCCCDCC.",
		"CCCCCCCCCCCCC",
		"C.C.C...C.C.C",
	], {"C": M.CORALBRICK, "D": M.DARKSTONE})
	label("Storage Hall", x0 + 18, G - 30)


func _museum(x0: int, x1: int) -> void:
	var top := G + 2
	var bot := G + 8
	for x in range(x0, x1 + 1):
		for y in range(top - 1, bot + 1):
			if x == x0 or x == x1 or y == top - 1 or y == bot:
				blk(x, y, M.SANDSTONE)
			else:
				air(x, y)
				bg(x, y, M.SANDSTONE)
	for x in [x1 - 3, x1 - 2]:                         # the way down from the hall floor (past the last chest)
		for y in range(G, top):
			air(x, y)
		w.ropes[_c(x, G)] = "chain"
		w.ropes[_c(x, G + 1)] = "chain"
	var samples := [
		[M.SAND, M.SAND], [M.CORAL, M.CORAL], [M.REEF, M.REEF], [M.CAVE, M.CAVE], [M.HARDSAND, M.HARDSAND],
		[M.GOLDSAND, M.GOLDSAND], [M.MOSSROCK, M.MOSSROCK], [M.SEDIMENT, M.REEF], [M.PEBBLES, M.HARDSAND],
		[M.ICE, M.ICE], [M.BLUEICE, M.ICE], [M.SILT, M.SAND], [M.FROSTROCK, M.FROSTBRICK], [M.WRECKSAND, M.HULL],
		[M.GRAVEROCK, M.GRAVEBRICK], [M.DARKSTONE, M.DARKSTONE], [M.PLANTMUSH, M.MOSSBRICK], [M.GLASS, M.GLASS],
		[M.FROSTBRICK, M.FROSTBRICK], [M.MOSSBRICK, M.MOSSBRICK], [M.CORALBRICK, M.CORALBRICK],
		[M.GRAVEBRICK, M.GRAVEBRICK], [M.SANDSTONE, M.SANDSTONE], [M.GOLD, M.GOLDPLATE], [M.GOLDPLATE, M.GOLDPLATE],
		[M.TIPLATE, M.TIPLATE], [M.IRON, M.CAVE], [M.DECK, M.HULL]]
	for i in samples.size():                          # floor pillars and ceiling pillars, staggered
		var sm: Array = samples[i]
		var up := i % 2 == 1
		var x := x0 + 2 + (i / 2) * 3 + (1 if up else 0)
		if x > x1 - 4:
			break
		for y in range(top, bot):
			bg(x, y, int(sm[1]))
		if up:
			blk(x, top, int(sm[0]))
			blk(x, top + 1, int(sm[0]))
		else:
			blk(x, bot - 1, int(sm[0]))
			blk(x, bot - 2, int(sm[0]))
	for lx in range(x0 + 4, x1 - 4, 6):
		if not w.solid.has(_c(lx, top)):
			obj(lx, top, "glass_lantern")
	label("Block Museum", x0 + 6, top - 1)


func _workshop(x0: int) -> void:
	var x1 := x0 + 30
	shell(x0, G - 9, x1, G, M.DECK, M.HULL)
	door_gap(x0, G - 1)
	door_gap(x1, G - 1)
	obj(x0, G - 1, "wood_door")
	obj(x1, G - 1, "wood_door")
	roof(x0 - 1, x1 + 1, G - 10, 5, M.BEAM)
	var x := x0 + 2
	for st in ["workshop", "coral_shelf", "furnace", "anvil", "loom", "blender", "kiln", "crumpler", "algae_vat"]:
		if obj(x, G - 1, st) != null:
			x += int(Game.items[st].get("w", 2)) + 1
	for cx in [x0 + 5, x0 + 22]:
		obj(cx, G - 8, "wood_chandelier")
	for lx in [x0 + 13, x0 + 17]:
		obj(lx, G - 8, "glow_lantern")
	label("Workshop", x0 + 11, G - 17)


func _garden(x0: int) -> void:
	for x in range(x0, x0 + 24):
		blk(x, G, M.SAND)
	for x in range(x0 + 1, x0 + 19):                   # a plinth for the golden fish
		blk(x, G - 1, M.SANDSTONE)
	blk(x0 + 1, G - 1, M.GOLDPLATE)
	blk(x0 + 18, G - 1, M.GOLDPLATE)
	picture(x0 + 1, G - 12, [
		"......CCC.........",
		".....CCCCC........",
		"...GGGGGGGGG...CC.",
		".GGGGGGGGGGGG.CCC.",
		"GGDGGGGGGGGGGGCC..",
		"GGGGGGGGGGGGGGC...",
		".GGGGGGGGGGGGGCC..",
		"..GGGGGGGGGGG.CCC.",
		"....GGGGGGG....CC.",
		"......CC..........",
		"........SS........",
	], {"G": M.GOLDPLATE, "C": M.CORALBRICK, "D": M.DARKSTONE, "S": M.SANDSTONE})
	for x in range(x0 + 19, x0 + 24):                  # a plant mush bed with kelp growing
		blk(x, G, M.PLANTMUSH)
		blk(x, G + 1, M.PLANTMUSH)
		w.farm.crust[_c(x, G)] = true
	for x in [x0 + 19, x0 + 21, x0 + 23]:
		if w.farm.plant(_c(x, G - 1)):
			w.farm.plots[_c(x, G)].t = 0.5
	w.farm.queue_redraw()
	obj(x0 + 2, G - 2, "sunken_bell")                # on the plinth: ring it to call the fish
	label("Statue Garden", x0 + 5, G - 14)


func _plaza(x0: int) -> void:
	var x1 := x0 + 14
	for x in range(x0 - 1, x1 + 2):
		blk(x, G, M.SANDSTONE if (x - x0) % 3 else M.GOLDPLATE)
	for y in range(G - 10, G):                         # a marble arch over the beacon: posts solid
		var post := y < G - 5                           # only up top, background below, so you can swim out
		for x in [x0, x1]:
			if post:
				blk(x, y, M.MARBLE)
			else:
				air(x, y)
				bg(x, y, M.MARBLE)
	for x in range(x0 - 1, x1 + 2):
		blk(x, G - 11, M.MARBLE)
		blk(x, G - 12, M.GOLDPLATE)
	picture(x0 - 5, G - 19, [
		"...................N",
		".....FFFFFF......NN.",
		"F..FFFFFFFFFF..NN...",
		"FFFFFFFFFFFFFNN.....",
		"FFFFFFFFFFFDFF......",
		"F..FFFFFFFFFF.......",
		".......FF...........",
	], {"F": M.FROSTBRICK, "D": M.DARKSTONE, "N": M.GOLDPLATE})
	obj(x0 + 1, G - 1, "sundial")
	obj(x1 - 4, G - 1, "gold_throne")
	obj(x1 - 2, G - 1, "burst_statue")
	obj(x0 + 4, G - 1, "gold_lamp")
	obj(x1 - 5, G - 1, "gold_lamp")
	label("Ocean Paradise", x0 - 2, G - 21, Color(0.7, 0.95, 1.0), 16)
	obj(x0 - 4, G - 1, "royal_flag")                 # flags either side of the plaza
	obj(x1 + 2, G - 1, "white_flag")


func _trophies(x0: int) -> void:
	var x1 := x0 + 26
	shell(x0, G - 11, x1, G, M.GOLDPLATE, M.GRAVEBRICK)
	for x in range(x0 + 1, x1):
		blk(x, G - 1, M.MARBLE)                         # the plinth row
	door_gap(x0, G - 2)
	door_gap(x1, G - 2)
	blk(x0, G - 1, M.MARBLE)
	blk(x1, G - 1, M.MARBLE)
	obj(x0, G - 2, "gold_door")
	obj(x1, G - 2, "gold_door")
	for wx in range(x0 + 3, x1 - 1, 5):                # gold columns in the back wall
		for y in range(G - 10, G - 1):
			bg(wx, y, M.GOLDPLATE)
	roof(x0 - 1, x1 + 1, G - 12, 4, M.GOLDPLATE)
	var x := x0 + 2
	for id in ["crab_relic", "goliath_trophy", "swarm_trophy", "colossus_trophy", "seap_trophy"]:
		obj(x, G - 2, id)
		x += 5
	for cx in [x0 + 5, x0 + 18]:
		obj(cx, G - 10, "gold_chandelier")
	var bx := x0 + 1
	for b in ["crab", "swarm", "goliath", "voltwing", "narwhal", "colossus", "seap"]:   # boss banners under the roof
		while bx < x1 - 1 and obj(bx, G - 10, "banner_" + b) == null:
			bx += 1
		bx += 3
	label("Trophy Hall", x0 + 8, G - 18)


func _house(x0: int, low: String, up: String) -> void:
	var x1 := x0 + 21
	var lo: Array = SETS[low]
	var hi: Array = SETS[up]
	shell(x0, G - 6, x1, G, int(lo[0]), int(lo[1]))
	shell(x0, G - 12, x1, G - 6, int(hi[0]), int(hi[1]))
	for x in range(x0, x1 + 1):                        # a trim between the storeys
		blk(x, G - 6, M.SANDSTONE if low != "sandstone" else M.CORALBRICK)
	blk(x0 - 1, G - 6, M.SANDSTONE)                     # little balconies by the upper doors
	blk(x1 + 1, G - 6, M.SANDSTONE)
	roof(x0 - 1, x1 + 1, G - 13, 4, int(hi[0]) if int(hi[0]) != M.TIPLATE else M.GOLDPLATE)
	for wx in [x0 + 6, x0 + 15]:                       # windows
		for y in [G - 4, G - 3, G - 10, G - 9]:
			bg(wx, y, M.GLASS if low != "glass" else M.TIPLATE)
			bg(wx + 1, y, M.GLASS if low != "glass" else M.TIPLATE)
	_floor(x0, x1, G - 1, low)
	_floor(x0, x1, G - 7, up)
	label(_set_name(low) + " / " + _set_name(up), x0 + 2, G - 19, Color(0.85, 0.95, 1.0))


func _floor(x0: int, x1: int, yb: int, k: String) -> void:
	door_gap(x0, yb)
	door_gap(x1, yb)
	obj(x0, yb, k + "_door")
	obj(x1, yb, k + "_door")
	var lantern := "glow_lantern" if k == "wood" else k + "_lantern"
	obj(x0 + 2, yb, k + "_chair")
	obj(x0 + 3, yb, k + "_table")
	obj(x0 + 6, yb, k + "_chair")
	obj(x0 + 8, yb, k + "_lamp")
	obj(x0 + 9, yb, k + "_sofa")
	obj(x0 + 12, yb, lantern)
	var ch = obj(x0 + 14, yb, k + "_chest")
	obj(x0 + 17, yb, k + "_lamp")
	obj(x0 + 9, yb - 4, k + "_chandelier")
	obj(x0 + 15, yb - 4, lantern)
	obj(x0 + 4, yb - 4, lantern)
	if ch:
		ch["name"] = _set_name(k) + " Set"
		var stock: Array = []
		for piece in ["chair", "table", "door", "chest", "sofa", "lamp", "chandelier"]:
			stock.append([k + "_" + piece, 10])
		stock.append([lantern, 20])
		fill(ch, stock)


func _set_name(k: String) -> String:
	return {"coral": "Coral", "sandstone": "Sandstone", "wood": "Wooden", "mossy": "Mossy", "frost": "Frost",
			"glacial": "Glacial", "grave": "Grave", "glass": "Glass", "gold": "Gold", "titanium": "Titanium"}.get(k, k)


## Item ids passing `test`, sorted by name (god-only test weapons left out).
func _sorted_ids(test: Callable) -> Array:
	var out: Array = []
	for id in Game.items:
		var it: Dictionary = Game.items[id]
		if it.get("type", "") == "group" or str(it.get("source", "")).begins_with("God mode only"):
			continue
		if test.call(it):
			out.append(id)
	out.sort_custom(func(a, b): return str(Game.items[a].get("display", a)) < str(Game.items[b].get("display", b)))
	return out
