extends "res://scripts/paradise.gd"
## Creature gallery (`--gallery`, zoo_test.bat): every creature in the game (bosses, NPCs and boss
## parts aside), one per tank. The Beginner Reef test world is cleared into open water and filled
## with floating tanks one block apart, rows of fishbowls at the top down to giant tanks at the
## bottom; each creature gets the smallest tank it fits. Schools are 4 fish, plankton a small
## swarm; morays get a rock block to hide in; floor dwellers start on the tank floor. It runs as
## the creature tank (world `_tank`: no director, you can't be hurt, creatures calm). Nothing saved.
## The whole world is emptied (only a one-cell border is kept so you can't swim out of it) and
## the tanks float with GAP blocks between them.

const SKIP_AI := ["boss_crab", "voltwing", "narwhal_king", "reef_colossus", "seap", "seap_probe", "dead_swarm",
		"dark_goliath", "dead_swarm_unit", "crab_knight", "npc"]
const FLOOR_AI := ["crawler", "urchin", "anchor", "sand_worm", "bottom", "giant_hermit", "nester", "sailor", "cling"]
## [tank kind, w, h] smallest first; inner room = (w - 2, h - 2) blocks
const SIZES := [["fishbowl", 5, 5], ["tank_small", 6, 4], ["tank_medium", 10, 6], ["tank_large", 16, 8],
		["tank_giant", 32, 18]]
const GX0 := 4                     # first column of tanks
const TOP := 8                     # first row of tanks
const GAP := 2                     # empty blocks between tanks, every way


func build(world) -> void:
	w = world
	M = w.get_script().get_script_constant_map()["Mat"]
	NAT = int(w.NAT)
	var gx1: int = w.W - 4
	var rows := {}                                       # tank kind -> [creature names]
	for s in SIZES:
		rows[s[0]] = []
	var names: Array = []
	for n in Game.creatures:
		var d: Dictionary = Game.creatures[n]
		if str(d.get("ai", "")) in SKIP_AI or d.get("boss", false) or d.get("npc", false) or not d.has("tex"):
			continue
		names.append(n)
	names.shuffle()
	for n in names:
		rows[_fit(n)].append(n)
	# lay the tanks out first (rows top to bottom, a 1-block gap all round), then clear and build
	var plan: Array = []                                 # [kind, w, h, origin cell, name]
	var y := TOP
	for s in SIZES:
		var list: Array = rows[s[0]]
		if list.is_empty():
			continue
		var tw: int = s[1]
		var th: int = s[2]
		var x := GX0
		for n in list:
			if x + tw > gx1:
				x = GX0
				y += th + GAP
			plan.append([s[0], tw, th, Vector2i(x, y), n])
			x += tw + GAP
		y += th + GAP
	_clear(1, w.W - 2, 0, w.H - 2)                      # an empty world: no terrain at all
	_sweep()
	w._paint()
	var made := 0
	for i in plan.size():
		var pl: Array = plan[i]
		var t := _tank(str(pl[0]), int(pl[1]), int(pl[2]), pl[3])
		if t.is_empty():
			continue
		_stock(t, str(pl[4]), 700 + i)
		made += 1
	w.player.position = Vector2((GX0 + 4) * w.TILE, (TOP - 3) * w.TILE)
	w.player.velocity = Vector2.ZERO
	w._follow_camera()
	Game.message("Creature gallery: %d tanks. T calm/hunt, \\ time of day" % made, Color(0.7, 0.95, 1.0))


## The smallest tank whose inside fits the creature's frame (jellies: bell + tentacles).
func _fit(n: String) -> String:
	var d: Dictionary = Game.creatures[n]
	var ai := str(d.get("ai", ""))
	var tex: Texture2D = d.tex
	var fw := float(tex.get_width()) / maxf(1.0, float(d.get("frames", 1)))
	var fh := float(tex.get_height())
	var k := 1.0
	for l in d.get("looks", []):
		k = maxf(k, float(l.get("k", 1.0)))
	fw *= k
	fh *= k
	if ai == "jelly":
		fh += float(d.get("tentacle_len", 0)) * 0.8
		fw = maxf(fw, float(d.get("root_w", 4)) * 2.0 + 6.0)
	if ai == "school":
		fw *= 3.0
		fh *= 2.0
	if ai == "swarm" or ai == "school":
		fw = maxf(fw, 30.0)
	if ai == "spider" or ai == "frilled":
		return "tank_giant"
	if ai == "octopus" or ai == "moray":
		fw = maxf(fw, 60.0)
	for s in SIZES:
		if fw + 4.0 <= (int(s[1]) - 2) * 8.0 and fh + 2.0 <= (int(s[2]) - 2) * 8.0:
			return s[0]
	return "tank_giant"


func _clear(x0: int, x1: int, y0: int, y1: int) -> void:
	var cells: Array = []
	for x in range(x0, x1 + 1):
		for yy in range(maxi(1, y0), y1 + 1):
			var c := _c(x, yy)
			cells.append(c)
			air(x, yy)
			w.wall.erase(c)
			w.ropes.erase(c)
			w.protected.erase(c)
			w.no_build.erase(c)
			if w.rubble.has(c):
				if is_instance_valid(w.rubble[c]):
					w.rubble[c].queue_free()
				w.rubble.erase(c)
			if w.grass.has(c):
				if is_instance_valid(w.grass[c]):
					w.grass[c].queue_free()
				w.grass.erase(c)
	if w.coral:
		w.coral.clear_cells(cells)
	for c in w.objects.keys():
		if c.x >= x0 and c.x <= x1 and c.y >= y0 and c.y <= y1:
			w.remove_object(c)
	for k in w.kelps.duplicate():
		var kc := Vector2i((k.position / w.TILE).floor())
		if kc.x >= x0 - 1 and kc.x <= x1 + 1 and kc.y >= y0 and kc.y <= y1 + 1:
			w.kelps.erase(k)
			k.queue_free()
	for c in w.deco.keys():
		if c.x >= x0 and c.x <= x1 and c.y >= y0 and c.y <= y1:
			w._free_deco(c)
	if w.farm:                                           # wild kelp plots on the cleared seabed
		for c in w.farm.plots.keys():
			if c.x >= x0 and c.x <= x1 and c.y >= y0 and c.y <= y1 + 1:
				w.farm.cut(c)
	for x in range(x0, x1 + 1):
		w.surface[x] = y1 + 1


## Whatever decoration nodes are left (props, landmark pieces, the grouper nest) go too.
func _sweep() -> void:
	for nd in w.nests:
		if is_instance_valid(nd):
			nd.queue_free()
	w.nests.clear()
	var keep: Array = [w.tanks, w.farm]
	if w.coral:                                          # the coral layer's own nodes stay (just emptied)
		for k in ["back", "small", "mid", "big", "front"]:
			keep.append(w.coral.get(k))
	for root in [w.decor_back, w.decor_front]:
		for ch in root.get_children():
			if ch in keep or ch.is_queued_for_deletion() or ch.get_script() != null:
				continue                                 # scripted pieces are tracked by world lists: leave them
			ch.queue_free()                              # loose props, banners, lights, landmark sprites


## A tank floating at origin cell o (no floor needed: tanks.place is skipped).
func _tank(kind: String, tw: int, th: int, o: Vector2i) -> Dictionary:
	var tk = w.tanks
	var hn: int = {"fishbowl": 1, "tank_small": 2, "tank_medium": 3, "tank_large": 4, "tank_giant": 6}[kind]
	var t := {"id": tk._next_id, "o": o, "w": tw, "h": th, "kind": kind, "open": false, "anim": 0.0,
			"hatch": [], "residents": [], "bowl": kind == "fishbowl"}
	tk._next_id += 1
	var h0 := (tw - hn) / 2
	for i in hn:
		t.hatch.append(o + Vector2i(h0 + i, 0))
	tk._stamp(t)
	tk.tanks.append(t)
	return t


func _stock(t: Dictionary, n: String, seed_: int) -> void:
	var d: Dictionary = Game.creatures[n]
	var ai := str(d.get("ai", ""))
	var T: float = w.TILE
	var o: Vector2i = t.o
	var inner := Rect2((Vector2(o) + Vector2(1.5, 1.5)) * T, (Vector2(int(t.w), int(t.h)) - Vector2(3, 3)) * T)
	if ai == "school" or ai == "swarm":
		var sc := Node2D.new()
		sc.set_script(load("res://scripts/fish_school.gd" if ai == "school" else "res://scripts/plankton.gd"))
		w.fish_root.add_child(sc)
		sc.setup(d, 4 if ai == "school" else 14, inner, w.player, seed_, w)
		return
	var p := inner.get_center()
	if ai == "moray":                                    # a rock to hide in, against the left glass
		var rc := o + Vector2i(1, int(t.h) / 2)
		for dy in [-1, 0, 1]:
			blk(rc.x, rc.y + dy, M.REEF)
			w._refresh(rc + Vector2i(0, dy))
		p = Vector2(rc + Vector2i.RIGHT) * T + Vector2(4, 4)
	elif ai in FLOOR_AI or n in w.FLOOR_WALKERS or d.get("ground", false) or d.has("temper") or ai == "spider":
		p = Vector2(o.x + int(t.w) / 2, o.y + int(t.h) - 2) * T + Vector2(4, 5)
	var c: Node2D = w.spawn_creature(d, p)
	if c:
		w.tanks._tank_in(t, c, true)
