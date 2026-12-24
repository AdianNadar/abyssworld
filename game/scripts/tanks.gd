extends Node2D
## Fish tanks and nets (world.tanks, made per build like the farm; art/items/midgame.py).
##
## Nets (item type "net": Kelp Net, Reinforced Net): interact._use_net throws a net (net_throw.gd)
## that catches the first creature it touches if `can_catch` allows (not bosses, schools, swarms,
## worms, the multi-part bodies in NO_NET; frame no bigger than the net's `max_size` px). A caught
## creature stays in the world but is hidden, paused and taken out of its groups, and is dragged
## along with you; the bag (`bag`, drawn here) shows a copy of its sprite in the net at your hand.
## While you hold a catch you can't attack, mine or use anything (interact) and the hook won't
## fire; using a net again lets it go in front of you. The merfolk boy can be netted too.
##
## Tanks (furniture with `tank` = [w, h, hatch]): placing one stamps a box of protected glass
## (Mat.GLASS in `solid`, so creatures and point_solid see it) - floor, walls and a lid with a hatch
## in the middle (`hatch` cells, proportional to the tank). Rounded fishbowl corners are slopes.
## The ring cells are listed in `cells` and never painted as tiles (world._paint_tile); each tank
## draws itself from art/items/aquarium_art.py instead: `<kind>_glass` (one seamless bevelled
## shell, in front), `<kind>_scene` (water, sand, rocks, swaying plants; in world.decor_back,
## behind the creatures), `tank_hatch_<n>` (dark metal lid that slides open), and the player
## collides with a StaticBody2D of per-cell shapes (hatch shapes disabled while open).
## Placing (`try_place` from interact, `anchor` centres it on the cursor and snaps down to the
## floor): needs flat full blocks under every column and nothing in the box (`why_not` says what's
## in the way); a ghost of the shell (`_draw`, green / red + the reason) follows the cursor.
## Residents are kept inside by their drawn pixels (`_clamp_in`, opaque box of the current frame). Enter (or a click on the
## hatch) opens / closes the hatch when you are on top of the tank or inside it; inside, a HUD
## button "Leave Tank" opens it too. Creatures let go inside become residents (meta "tank"): they
## never despawn, can't be hit from outside the tank (world.hit_body) and their attacks can't reach
## through the glass (line_open); with the hatch open they can swim out (then they're free again).
## A hammer on an empty tank picks it back up. Saved as world save "tanks" (residents by name; the
## boy as "npc").

const NO_NET := ["jellyfish.gd", "frilled_shark.gd", "octopus.gd", "sea_spider.gd", "sand_worm.gd", "plankton.gd",
	"fish_school.gd", "dead_swarm.gd", "boss_crab.gd", "crab_knight.gd"]
const HATCH_TIME := 0.45
const ON_TOP := 3                        # tiles above the lid you can be to work the hatch
const SCENE_FPS := 3.0
const NPC_NET_FAR := 800.0                 # px (100 blocks): carry the boy further from his home in a net and he dies
const REEL := 0.3                         # a catch travels from where it was netted to your hand
const BAG_SIZES := [12, 20, 28, 40]       # aquarium_art.py net_bag_<kind>_<n>
const TEX := "res://assets/items/%s.png"

var world: Node2D
var tanks: Array = []                    # {id, o (origin cell), w, h, hatch: [cells], open, anim, kind, residents}
var catch: Node2D = null                 # the creature in your net
var _catch_groups: Array = []
var _catch_home = null
var _catch_size := 0.0
var _bag_spr: Sprite2D
var _next_id := 1
var _enter_was := false
var _leave_btn: Button
var _label: Label
var GLASS := 0
var cells := {}                          # ring cell -> tank id (not painted as tiles)
var net_out: Node = null                 # the net in the water (net_throw.gd), one at a time
var _bag_net: Sprite2D
var _bag_def: Dictionary = {}
var _reel_t := 0.0
var _reel_from := Vector2.ZERO
var _anim_t := 0.0
var _boxes := {}                         # [texture rid, frame, region] -> opaque Rect2 of that frame
var _ghost := {}                         # {o, w, h, kind, why} while placing a tank
var _ghost_label: Label


func setup(w: Node2D) -> void:
	world = w
	GLASS = int(w.get_script().get_script_constant_map()["Mat"]["GLASS"])
	z_index = 4
	_bag_spr = Sprite2D.new()
	_bag_spr.z_index = 3
	_bag_spr.visible = false
	add_child(_bag_spr)
	_bag_net = Sprite2D.new()
	_bag_net.z_index = 4
	_bag_net.visible = false
	add_child(_bag_net)


# ------------------------------------------------------------------ nets
func holding() -> bool:
	return catch != null and is_instance_valid(catch)


func _size_of(c) -> float:
	var spr: Sprite2D = world._hit_sprite(c)
	if spr == null:
		return float(c.hit_radius()) * 2.0 if c.has_method("hit_radius") else 99.0
	var sz: Vector2 = world._frame_size(spr) * spr.scale.abs()
	return maxf(sz.x, sz.y)


## "" if the net can take c, else why not (shown as a popup).
func can_catch(c, def: Dictionary) -> String:
	if not is_instance_valid(c) or c.get("dead") == true or c.has_meta("netted"):
		return "x"
	if c.has_method("is_boss") or c.get("def") == null or c.def.get("boss", false):
		return "Too strong for a net!"
	var sc: Script = c.get_script()
	if sc != null and sc.resource_path.get_file() in NO_NET:
		return "It slips through the net!"
	if str(c.def.get("ai", "")) in ["school", "swarm", "traverse", "anchor", "dead_swarm_unit"]:
		return "It slips through the net!"
	if _size_of(c) > float(def.get("max_size", 16)):
		return "Too big for this net!"
	return ""


func take(c, def: Dictionary, from := Vector2.INF) -> void:
	if holding():
		return
	catch = c
	_catch_size = _size_of(c)
	_bag_def = def
	_reel_from = c.global_position if from == Vector2.INF else from
	_reel_t = REEL
	var n: int = BAG_SIZES[-1]
	for b in BAG_SIZES:
		if float(b) >= _catch_size * 0.8:
			n = b
			break
	_bag_net.texture = load(TEX % ("net_bag_%s_%d" % [str(def.get("bag", "kelp")), n]))
	_catch_groups = c.get_groups().filter(func(g): return not str(g).begins_with("_"))
	for g in _catch_groups:
		c.remove_from_group(g)
	if c == world.npc and "home" in c:
		_catch_home = c.home
	c.set_meta("netted", true)
	c.visible = false
	c.process_mode = Node.PROCESS_MODE_DISABLED
	world._slow.erase(c)
	world._chill.erase(c)
	_untank(c)
	var src: Sprite2D = world._hit_sprite(c)                 # the bag shows a copy of how it looks
	_bag_spr.texture = src.texture if src else null
	if src:
		_bag_spr.hframes = src.hframes
		_bag_spr.vframes = src.vframes
		_bag_spr.frame = src.frame
		_bag_spr.region_enabled = src.region_enabled
		_bag_spr.region_rect = src.region_rect
		_bag_spr.flip_h = src.flip_h
		_bag_spr.scale = src.scale.abs()
		_bag_spr.modulate = src.modulate
	_bag_spr.visible = true
	Game.message("Caught a %s! Use a net to let it go." % str(c.def.get("name", "fish")).replace("_", " "),
			Color(0.7, 1.0, 0.85))
	Game.inventory_changed.emit()


## Lets the catch go at `at` (in front of you). Inside a tank it becomes a resident.
func release(at: Vector2) -> void:
	if not holding():
		catch = null
		return
	var c := catch
	catch = null
	_bag_spr.visible = false
	_bag_net.visible = false
	if world.point_solid(at):
		at = world.player.global_position
	c.global_position = at
	for g in _catch_groups:
		c.add_to_group(g)
	c.remove_meta("netted")
	c.visible = true
	c.process_mode = Node.PROCESS_MODE_INHERIT
	if "vel" in c and c.get("vel") is Vector2:
		c.set("vel", Vector2.ZERO)
	var t = tank_at_point(at)
	if t != null and _inside(t, at):
		_tank_in(t, c)
	elif _catch_home != null and c == world.npc:
		c.home = _catch_home                                  # the boy let go outside: back to his beacon
	_catch_home = null
	world.dust.puff(at, Vector2.ZERO, Color(0.8, 0.95, 1.0), 6)
	Game.inventory_changed.emit()


func _tick_bag(delta: float) -> void:
	if not holding():
		if catch != null:
			catch = null
		_bag_spr.visible = false
		_bag_net.visible = false
		return
	var p: Node2D = world.player
	var hand: Vector2 = p.global_position + Vector2(p.facing * (6.0 + _catch_size * 0.35), 4.0 + _catch_size * 0.2)
	var at := hand
	if _reel_t > 0.0:                                         # still being hauled in on the line
		_reel_t = maxf(0.0, _reel_t - delta)
		var k := 1.0 - _reel_t / REEL
		at = _reel_from.lerp(hand, k * k * (3.0 - 2.0 * k))
	_bag_spr.global_position = at.round()
	_bag_spr.flip_h = p.facing < 0.0
	_bag_net.visible = true
	_bag_net.global_position = at.round()
	catch.global_position = at                                # it travels with you (hidden)
	if catch == world.npc and _catch_home != null and at.distance_to(_catch_home) > NPC_NET_FAR:
		_npc_lost()
		return
	if catch.get("dead") == true:
		catch = null
		_bag_spr.visible = false
		_bag_net.visible = false


## The boy, netted and carried more than NPC_NET_FAR from his home: he dies (no drops), falls out of
## the net and respawns by his beacon as usual.
func _npc_lost() -> void:
	var c := catch
	catch = null
	_bag_spr.visible = false
	_bag_net.visible = false
	for g in _catch_groups:
		c.add_to_group(g)
	c.remove_meta("netted")
	c.visible = true
	c.process_mode = Node.PROCESS_MODE_INHERIT
	c.home = _catch_home
	_catch_home = null
	c._die(null, false, "%s couldn't survive so far from home...")
	Game.inventory_changed.emit()


# ------------------------------------------------------------------ tanks
## Why a tank can't go with its bottom-left cell at p ("" = it can).
func why_not(p: Vector2i, def: Dictionary) -> String:
	var spec: Array = def.tank
	var w := int(spec[0])
	var h := int(spec[1])
	var o := Vector2i(p.x, p.y - h + 1)
	for x in w:
		var f := Vector2i(p.x + x, p.y + 1)
		if not world.solid.has(f) or world.shape.has(f) or cells.has(f):
			return "Needs flat ground"
		if world.deco.has(f) and not (world.deco[f] as Array).is_empty():
			return _deco_word(world.deco[f]) + " in the way"
		if world.farm and world.farm.owns(f):
			return "Plants in the way"
	for x in w:
		for y in h:
			var c := o + Vector2i(x, y)
			if not world.in_world(c) or world.protected.has(c) or world.no_build.has(c) or world.on_statue(c):
				return "Can't build here"
			if world.solid.has(c):
				return "Blocks in the way"
			if world.objects.has(c):
				return "Something's in the way"
			if world.rubble.has(c):
				return "Rubble in the way"
			if world.ropes.has(c):
				return "Rope in the way"
			if world.deco.has(c) and not (world.deco[c] as Array).is_empty():
				return _deco_word(world.deco[c]) + " in the way"
	var T: float = world.TILE
	for k in world.kelps:
		if not is_instance_valid(k):
			continue
		var kc := Vector2i((k.position / T).floor())
		if kc.x >= o.x - 1 and kc.x <= o.x + w and kc.y >= o.y - 2 and kc.y <= p.y + 2:
			return "Kelp in the way"
	return ""


func _deco_word(list) -> String:
	for n in list:
		if is_instance_valid(n) and n is Sprite2D and n.texture:
			var path := (n.texture as Texture2D).resource_path.to_lower()
			if "kelp" in path or "algae" in path or "leafy" in path or "grass" in path or "weed" in path:
				return "Kelp"
			if "coral" in path or "sponge" in path:
				return "Coral"
	return "Decor"


## Where a tank goes for a cursor cell: centred on it, the cursor row as its bottom row, dropped up
## to 3 rows to sit on the floor if that fits better.
func anchor(cur: Vector2i, def: Dictionary) -> Vector2i:
	var w := int(def.tank[0])
	var p := Vector2i(cur.x - w / 2, cur.y)
	for dy in range(0, 4):
		if why_not(p + Vector2i(0, dy), def) == "":
			return p + Vector2i(0, dy)
	for dy in range(0, 4):                                    # else the row just above the floor below
		var f := p + Vector2i(w / 2, dy + 1)
		if world.solid.has(f):
			return p + Vector2i(0, dy)
	return p


## From interact: place at the cursor or say why not. Returns true if placed.
func try_place(cur: Vector2i, def: Dictionary) -> bool:
	var p := anchor(cur, def)
	var why := why_not(p, def)
	if why != "":
		Game.popup.emit(Vector2(cur) * world.TILE + Vector2(4, -6), why, Color(1.0, 0.6, 0.5))
		return false
	return place(p, def)


func place(p: Vector2i, def: Dictionary, force := false) -> bool:
	var spec: Array = def.tank
	var w := int(spec[0])
	var h := int(spec[1])
	var hn := int(spec[2])
	var o := Vector2i(p.x, p.y - h + 1)                       # p = the bottom-left cell (on the floor)
	if force:                                                 # set pieces (aquarium.gd): clear the spot
		for x in w:
			world._free_deco(Vector2i(p.x + x, p.y + 1))
			for y in h:
				world._free_deco(o + Vector2i(x, y))
				if world.rubble.has(o + Vector2i(x, y)):
					if is_instance_valid(world.rubble[o + Vector2i(x, y)]):
						world.rubble[o + Vector2i(x, y)].queue_free()
					world.rubble.erase(o + Vector2i(x, y))
	if why_not(p, def) != "":
		return false
	var t := {"id": _next_id, "o": o, "w": w, "h": h, "kind": str(def.id), "open": false, "anim": 0.0,
			"hatch": [], "residents": [], "bowl": def.get("bowl", false)}
	_next_id += 1
	var h0 := (w - hn) / 2
	for i in hn:
		t.hatch.append(o + Vector2i(h0 + i, 0))
	_stamp(t)
	tanks.append(t)
	_shift_player(o, w, h)
	return true


## You were standing where the tank went: up onto its lid, else beside it on the floor, else
## further up (you are never left inside the glass).
func _shift_player(o: Vector2i, w: int, h: int) -> void:
	var T: float = world.TILE
	var pl: Node2D = world.player
	var half := Vector2(4.0, 13.0)
	var box := Rect2(Vector2(o) * T, Vector2(w, h) * T)
	if not box.intersects(Rect2(pl.global_position - half, half * 2.0)):
		return
	var px := clampf(pl.global_position.x, box.position.x + 6.0, box.end.x - 6.0)
	var floor_y := box.end.y - half.y - 1.0
	var cands: Array = [Vector2(px, box.position.y - half.y - 1.0),
			Vector2(box.position.x - half.x - 2.0, floor_y), Vector2(box.end.x + half.x + 2.0, floor_y)]
	for k in range(1, 8):
		cands.append(Vector2(px, box.position.y - half.y - 1.0 - k * T))
	for c in cands:
		if world.box_free(c, half):
			pl.global_position = c
			pl.velocity = Vector2.ZERO
			return
	pl.global_position = cands[0]
	pl.velocity = Vector2.ZERO


func _player_in_box(o: Vector2i, w: int, h: int) -> bool:
	var pc: Vector2i = Vector2i((world.player.global_position / world.TILE).floor())
	return pc.x >= o.x and pc.x < o.x + w and pc.y >= o.y - 1 and pc.y < o.y + h


func _ring(t: Dictionary) -> Array:
	var cells: Array = []
	var o: Vector2i = t.o
	for x in int(t.w):
		cells.append(o + Vector2i(x, 0))
		cells.append(o + Vector2i(x, int(t.h) - 1))
	for y in range(1, int(t.h) - 1):
		cells.append(o + Vector2i(0, y))
		cells.append(o + Vector2i(int(t.w) - 1, y))
	return cells


func _stamp(t: Dictionary) -> void:
	var G: int = GLASS
	for c in _ring(t):
		cells[c] = int(t.id)
		world._free_deco(c)
		world.protected[c] = true
		world.no_build[c] = true
		if c in t.hatch and t.open:
			world.solid.erase(c)
		else:
			world.solid[c] = G
		world.shape.erase(c)
		world.explore.cell_changed(c)
	for y in range(1, int(t.h) - 1):                           # the inside: no building in it
		for x in range(1, int(t.w) - 1):
			world.no_build[Vector2i(t.o) + Vector2i(x, y)] = true
	if t.bowl:                                                # a round fishbowl: sloped corners
		var o: Vector2i = t.o
		var r := Vector2i(int(t.w) - 1, int(t.h) - 1)
		world.shape[o] = world.SHAPE_BR
		world.shape[o + Vector2i(r.x, 0)] = world.SHAPE_BL
		world.shape[o + Vector2i(0, r.y)] = world.SHAPE_TR
		world.shape[o + r] = world.SHAPE_TL
	for c in _ring(t):
		world._refresh(c)
	_make_nodes(t)


## The tank's sprites (glass shell, scene behind the fish, hatch lid) and its collision body.
func _make_nodes(t: Dictionary) -> void:
	var T: float = world.TILE
	var o := Vector2(t.o) * T
	var g := Sprite2D.new()
	g.centered = false
	g.texture = load(TEX % (str(t.kind) + "_glass"))
	g.position = o
	g.z_index = 1
	add_child(g)
	var sc := Sprite2D.new()
	sc.centered = false
	sc.texture = load(TEX % (str(t.kind) + "_scene"))
	sc.hframes = 4
	sc.position = o + Vector2(T, T)
	world.decor_back.add_child(sc)
	var hs := Sprite2D.new()
	hs.centered = false
	hs.texture = load(TEX % ("tank_hatch_%d" % t.hatch.size()))
	hs.z_index = 2
	add_child(hs)
	var body := StaticBody2D.new()
	add_child(body)
	var hatch_shapes: Array = []
	for c in _ring(t):
		var cs := CollisionShape2D.new()
		var sh = world.shape.get(c, 0)
		if sh == 0:
			var rs := RectangleShape2D.new()
			rs.size = Vector2(T, T)
			cs.shape = rs
			cs.position = (Vector2(c) + Vector2(0.5, 0.5)) * T
		else:
			var tri := {world.SHAPE_BR: [Vector2(T, 0), Vector2(T, T), Vector2(0, T)],
					world.SHAPE_BL: [Vector2(0, 0), Vector2(0, T), Vector2(T, T)],
					world.SHAPE_TR: [Vector2(0, 0), Vector2(T, 0), Vector2(T, T)],
					world.SHAPE_TL: [Vector2(0, 0), Vector2(T, 0), Vector2(0, T)]}
			var cp := ConvexPolygonShape2D.new()
			cp.points = PackedVector2Array(tri.get(sh, [Vector2(0, 0), Vector2(T, 0), Vector2(T, T), Vector2(0, T)]))
			cs.shape = cp
			cs.position = Vector2(c) * T
		if c in t.hatch:
			cs.disabled = t.open
			hatch_shapes.append(cs)
		body.add_child(cs)
	t["nodes"] = {"glass": g, "scene": sc, "hatch": hs, "body": body, "hatch_shapes": hatch_shapes}
	_place_hatch(t)


func _place_hatch(t: Dictionary) -> void:
	var n: Dictionary = t.get("nodes", {})
	if n.is_empty():
		return
	var T: float = world.TILE
	var hc: Vector2i = t.hatch[0]
	var hw: float = t.hatch.size() * T
	var hk := float(t.anim) / HATCH_TIME
	var slide := (1.0 - hk) if t.open else hk                 # 0 shut .. 1 slid fully aside
	n.hatch.position = Vector2(hc.x * T + hw * slide, hc.y * T - 1.0 * slide).round()


func _free_nodes(t: Dictionary) -> void:
	var n: Dictionary = t.get("nodes", {})
	for k in ["glass", "scene", "hatch", "body"]:
		if n.has(k) and is_instance_valid(n[k]):
			n[k].queue_free()
	t.erase("nodes")


func _unstamp(t: Dictionary) -> void:
	_free_nodes(t)
	for c in _ring(t):
		cells.erase(c)
		world.protected.erase(c)
		world.no_build.erase(c)
		world.solid.erase(c)
		world.shape.erase(c)
		world.explore.cell_changed(c)
	for y in range(1, int(t.h) - 1):
		for x in range(1, int(t.w) - 1):
			world.no_build.erase(Vector2i(t.o) + Vector2i(x, y))
	for c in _ring(t):
		world._refresh(c)


func tank_of_cell(c: Vector2i):
	for t in tanks:
		var o: Vector2i = t.o
		if c.x >= o.x and c.x < o.x + int(t.w) and c.y >= o.y and c.y < o.y + int(t.h):
			return t
	return null


func tank_at_point(p: Vector2):
	return tank_of_cell(Vector2i((p / world.TILE).floor()))


func by_id(id: int):
	for t in tanks:
		if int(t.id) == id:
			return t
	return null


## Strictly inside the glass (the water a resident lives in).
func _inside(t: Dictionary, p: Vector2) -> bool:
	var T: float = world.TILE
	var o: Vector2i = t.o
	return p.x > (o.x + 1) * T and p.x < (o.x + int(t.w) - 1) * T and p.y > (o.y + 1) * T and p.y < (o.y + int(t.h) - 1) * T


func player_in(t) -> bool:
	return t != null and _inside(t, world.player.global_position)


func player_tank():
	for t in tanks:
		if player_in(t):
			return t
	return null


## The tank whose hatch you are working: you are inside it, or on top of it (within ON_TOP tiles
## above the lid, over its width).
func _near_tank():
	var pt = player_tank()
	if pt != null:
		return pt
	var pc: Vector2i = Vector2i((world.player.global_position / world.TILE).floor())
	for t in tanks:
		var o: Vector2i = t.o
		if pc.x >= o.x and pc.x < o.x + int(t.w) and pc.y < o.y and pc.y >= o.y - ON_TOP:
			return t
	return null


## Hammered: an empty tank comes back as its item. Returns true if p was a tank cell.
func pick_up(p: Vector2i) -> bool:
	var t = tank_of_cell(p)
	if t == null:
		return false
	_prune(t)
	if not t.residents.is_empty():
		Game.popup.emit(Vector2(p) * world.TILE, "Empty the tank first", Color(1.0, 0.6, 0.5))
		return true
	if player_in(t):
		return true
	_unstamp(t)
	tanks.erase(t)
	world.spawn_drop(Vector2(t.o) * world.TILE + Vector2(int(t.w) * 4.0, int(t.h) * 4.0), str(t.kind), 1)
	return true


func toggle(t: Dictionary) -> void:
	if float(t.anim) > 0.0:
		return
	if t.open:                                                # closing: not on anything in the gap
		for c in t.hatch:
			var r := Rect2(Vector2(c) * world.TILE, Vector2.ONE * world.TILE)
			if r.has_point(world.player.global_position):
				Game.popup.emit(world.player.global_position + Vector2(0, -14), "Move out of the hatch", Color(1, 0.7, 0.6))
				return
			for k in Game.live_creatures():
				if r.grow(2.0).has_point(k.global_position):
					return
	t.anim = HATCH_TIME
	if not t.open:                                            # opening: the gap clears as the panel slides
		t.open = true
		for c in t.hatch:                                     # (hatch cells stay protected: no building in the gap)
			world.solid.erase(c)
			world.explore.cell_changed(c)
			world._refresh(c)
		for cs in t.get("nodes", {}).get("hatch_shapes", []):
			cs.set_deferred("disabled", true)
	else:
		t.open = false
		for c in t.hatch:
			world.solid[c] = GLASS
			world.explore.cell_changed(c)
			world._refresh(c)
		for cs in t.get("nodes", {}).get("hatch_shapes", []):
			cs.set_deferred("disabled", false)


## A click on a hatch cell works it (touch players have no Enter key).
func tap(c: Vector2i) -> bool:
	var t = tank_of_cell(c)
	if t == null or not c in t.hatch:
		return false
	if _near_tank() != t:
		Game.popup.emit(Vector2(c) * world.TILE, "Get on top of the tank", Color(1, 0.8, 0.6))
		return true
	toggle(t)
	return true


func _tank_in(t: Dictionary, c: Node, quiet := false) -> void:
	c.set_meta("tank", int(t.id))
	if c.has_meta("dir"):
		c.remove_meta("dir")                                  # residents never despawn
	if not c in t.residents:
		t.residents.append(c)
	if c == world.npc and "home" in c:
		var T: float = world.TILE
		c.home = (Vector2(t.o) + Vector2(int(t.w), int(t.h)) * 0.5) * T     # he lives in the tank now
	if not quiet:
		Game.message("It's in the tank.", Color(0.7, 0.95, 1.0))


func _untank(c: Node) -> void:
	if not c.has_meta("tank"):
		return
	var t = by_id(int(c.get_meta("tank")))
	if t != null:
		t.residents.erase(c)
	c.remove_meta("tank")


func _prune(t: Dictionary) -> void:
	t.residents = t.residents.filter(func(c): return is_instance_valid(c) and not c.is_queued_for_deletion() and c.get("dead") != true)


## True if a player attack may hit c (a resident only from inside its own tank).
func hittable(c) -> bool:
	if not c.has_meta("tank"):
		return true
	return player_in(by_id(int(c.get_meta("tank"))))


func _process(delta: float) -> void:
	_tick_bag(delta)
	_anim_t += delta
	var pt = player_tank()
	var near = _near_tank()
	var fr := int(_anim_t * SCENE_FPS) % 4
	for t in tanks:
		if float(t.anim) > 0.0:
			t.anim = maxf(0.0, float(t.anim) - delta)
		_place_hatch(t)
		var nd: Dictionary = t.get("nodes", {})
		if nd.has("scene") and is_instance_valid(nd.scene):
			nd.scene.frame = fr
		_prune(t)
		for c in t.residents.duplicate():                    # swam out through the open hatch: free again
			if c.has_meta("netted"):
				continue
			if not _inside(t, c.global_position):
				_untank(c)
			else:
				_clamp_in(t, c)
	_tick_ghost()
	var enter := Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER)
	if enter and not _enter_was and near != null and not Game.input_locked:
		toggle(near)
	_enter_was = enter
	_tick_ui(pt, near)
	queue_redraw()


func _tick_ui(pt, near) -> void:
	var hud = get_node_or_null("/root/GameRoot/HUD/Root")
	if hud and _leave_btn == null:
		_leave_btn = Button.new()
		_leave_btn.text = "Leave Tank"
		_leave_btn.add_theme_font_override("font", Game.font)
		_leave_btn.add_theme_font_size_override("font_size", 8)
		_leave_btn.focus_mode = Control.FOCUS_NONE
		_leave_btn.size = Vector2(70, 16)
		_leave_btn.position = Vector2(285, 300)
		_leave_btn.pressed.connect(func():
			var t = player_tank()
			if t != null and not t.open:
				toggle(t))
		hud.add_child(_leave_btn)
	if _leave_btn:
		_leave_btn.visible = pt != null and not pt.open
	if _label == null:
		_label = Label.new()
		_label.add_theme_font_override("font", Game.font)
		_label.add_theme_font_size_override("font_size", 8)
		_label.add_theme_color_override("font_color", Color(0.7, 0.95, 1.0))
		_label.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.1))
		_label.add_theme_constant_override("outline_size", 2)
		_label.z_index = 20
		add_child(_label)
	_label.visible = near != null and pt == null
	if _label.visible:
		var key := "Tap the hatch" if Touch.active() else "Enter"
		_label.text = "%s: %s hatch" % [key, "close" if near.open else "open"]
		_label.reset_size()
		var T: float = world.TILE
		_label.position = ((Vector2(near.o) + Vector2(int(near.w) * 0.5, 0)) * T + Vector2(-_label.size.x / 2.0, -22)).round()


func _draw() -> void:
	var T: float = world.TILE
	if not _ghost.is_empty():                                                # the placement ghost
		var o: Vector2 = Vector2(_ghost.o) * T
		var ok: bool = _ghost.why == ""
		var tex: Texture2D = load(TEX % (str(_ghost.kind) + "_glass"))
		var col := Color(0.6, 1.0, 0.65, 0.75) if ok else Color(1.0, 0.45, 0.4, 0.7)
		draw_rect(Rect2(o, Vector2(int(_ghost.w), int(_ghost.h)) * T), Color(col.r, col.g, col.b, 0.12))
		if tex:
			draw_texture(tex, o, col)
		draw_rect(Rect2(o, Vector2(int(_ghost.w), int(_ghost.h)) * T), col, false, 1.0)
	if holding() and _bag_net.visible:                                       # the line from hand to the bag's neck
		var hand: Vector2 = world.player.global_position + Vector2(world.player.facing * 4.0, 1.0)
		var neck: Vector2 = _bag_net.global_position - Vector2(0, _bag_net.texture.get_height() / 2.0 if _bag_net.texture else 6.0)
		pixel_rope(self, hand, neck, Color(0.52, 0.4, 0.25) if str(_bag_def.get("bag", "kelp")) == "kelp" else Color(0.38, 0.41, 0.47), 3.0)


## A 1-px rope from a to b sagging by `sag` px, drawn pixel by pixel (no smoothing).
static func pixel_rope(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, sag: float) -> void:
	var n := int(maxf(2.0, a.distance_to(b)))
	var last := Vector2(INF, INF)
	for i in n + 1:
		var k := float(i) / n
		var p := a.lerp(b, k) + Vector2(0, sag * 4.0 * k * (1.0 - k))
		p = p.floor()
		if p != last:
			ci.draw_rect(Rect2(p, Vector2.ONE), col)
			last = p


## The placement ghost: follows the cursor while a tank is selected.
func _tick_ghost() -> void:
	_ghost = {}
	var def = Game.selected_def()
	var hud = get_node_or_null("/root/GameRoot/HUD/Root")
	if def == null or not def.has("tank") or holding() or (hud and hud.get("inv_open") == true) or Game.input_locked:
		if _ghost_label:
			_ghost_label.visible = false
		return
	var cur: Vector2i = world.interact.cursor
	var p := anchor(cur, def)
	var why := why_not(p, def)
	if why == "" and not world.interact.cursor_ok:
		why = "Too far away"
	var w := int(def.tank[0])
	var h := int(def.tank[1])
	_ghost = {"o": Vector2i(p.x, p.y - h + 1), "w": w, "h": h, "kind": str(def.id), "why": why}
	if _ghost_label == null:
		_ghost_label = Label.new()
		_ghost_label.add_theme_font_override("font", Game.font)
		_ghost_label.add_theme_font_size_override("font_size", 8)
		_ghost_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.5))
		_ghost_label.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.02))
		_ghost_label.add_theme_constant_override("outline_size", 2)
		_ghost_label.z_index = 20
		add_child(_ghost_label)
	_ghost_label.visible = why != ""
	if why != "":
		_ghost_label.text = why
		_ghost_label.reset_size()
		var T: float = world.TILE
		_ghost_label.position = ((Vector2(_ghost.o) + Vector2(w * 0.5, 0)) * T + Vector2(-_ghost_label.size.x / 2.0, -14)).round()


## Keeps a resident's drawn pixels inside the glass (the hatch gap stays open while the hatch is).
func _clamp_in(t: Dictionary, c) -> void:
	var spr: Sprite2D = world._hit_sprite(c)
	if spr == null or spr.texture == null:
		return
	var box := _opaque_box(spr)
	if box.size == Vector2.ZERO:
		return
	var xf := spr.global_transform
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	for k in [box.position, box.position + Vector2(box.size.x, 0), box.position + Vector2(0, box.size.y), box.end]:
		var q: Vector2 = xf * k
		mn = mn.min(q)
		mx = mx.max(q)
	var T: float = world.TILE
	var inner := Rect2((Vector2(t.o) + Vector2.ONE) * T, (Vector2(int(t.w), int(t.h)) - Vector2(2, 2)) * T)
	var gp: Vector2 = c.global_position
	var lo := mn - gp
	var hi := mx - gp
	var np := gp
	var x0 := inner.position.x - lo.x
	var x1 := inner.end.x - hi.x
	np.x = (x0 + x1) * 0.5 if x0 > x1 else clampf(gp.x, x0, x1)
	var y0 := inner.position.y - lo.y
	var y1 := inner.end.y - hi.y
	var hc: Vector2i = t.hatch[0]
	var through: bool = t.open and gp.x >= hc.x * T and gp.x <= (hc.x + t.hatch.size()) * T
	if through:
		np.y = minf(gp.y, y1) if y0 <= y1 else gp.y
	else:
		np.y = (y0 + y1) * 0.5 if y0 > y1 else clampf(gp.y, y0, y1)
	if np != gp:
		c.global_position = np
		var v = c.get("vel")
		if v is Vector2:
			if np.x != gp.x:
				v.x = 0.0
			if np.y != gp.y:
				v.y = 0.0
			c.set("vel", v)


## The opaque pixels of the sprite's current frame, in its local (pre-transform) space.
func _opaque_box(spr: Sprite2D) -> Rect2:
	var fs: Vector2 = world._frame_size(spr)
	var base := spr.region_rect.position if spr.region_enabled else Vector2.ZERO
	var hf := maxi(1, spr.hframes)
	var fr := Vector2(spr.frame % hf, spr.frame / hf) * fs
	var key := [spr.texture.get_rid(), spr.frame, base]
	var u: Rect2
	if _boxes.has(key):
		u = _boxes[key]
	else:
		var im: Image = world._mask_of(spr.texture)
		if im == null:
			return Rect2()
		var src := Rect2i(Vector2i(base + fr), Vector2i(fs))
		src = src.intersection(Rect2i(Vector2i.ZERO, im.get_size()))
		u = Rect2(im.get_region(src).get_used_rect()) if src.size.x > 0 and src.size.y > 0 else Rect2()
		_boxes[key] = u
	var origin := (-fs / 2.0 if spr.centered else Vector2.ZERO) + spr.offset
	var x := u.position.x if not spr.flip_h else fs.x - u.end.x
	var y := u.position.y if not spr.flip_v else fs.y - u.end.y
	return Rect2(origin + Vector2(x, y), u.size)


# ------------------------------------------------------------------ save / load
func save() -> Array:
	var out: Array = []
	for t in tanks:
		_prune(t)
		var res: Array = []
		for c in t.residents:
			res.append(["npc" if c == world.npc else str(c.def.name), c.global_position.x, c.global_position.y])
		out.append({"id": int(t.id), "o": [t.o.x, t.o.y], "w": int(t.w), "h": int(t.h), "kind": t.kind, "open": t.open,
				"hatch": t.hatch.size(), "bowl": t.bowl, "res": res})
	return out


func load_save(arr: Array) -> void:
	for d in arr:
		var t := {"id": int(d.id), "o": Vector2i(int(d.o[0]), int(d.o[1])), "w": int(d.w), "h": int(d.h), "kind": str(d.kind),
				"open": bool(d.open), "anim": 0.0, "hatch": [], "residents": [], "bowl": bool(d.get("bowl", false))}
		var hn := int(d.hatch)
		for i in hn:
			t.hatch.append(t.o + Vector2i((int(t.w) - hn) / 2 + i, 0))
		_next_id = maxi(_next_id, int(t.id) + 1)
		_stamp(t)
		tanks.append(t)
		t["pending"] = d.get("res", [])


## After the world (and the boy) exist: put saved residents back in their tanks.
func respawn_residents() -> void:
	for t in tanks:
		for r in t.get("pending", []):
			var at := Vector2(float(r[1]), float(r[2]))
			if str(r[0]) == "npc":
				if world.npc_up():
					world.npc.global_position = at
					_tank_in(t, world.npc, true)
			elif Game.creatures.has(str(r[0])):
				var c: Node2D = world.spawn_creature(Game.creatures[str(r[0])], at)
				if c:
					_tank_in(t, c, true)
		t.erase("pending")
