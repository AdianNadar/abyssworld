extends Node2D
## Plant mush farming: `world.farm`, made fresh by every world build, the first child of
## decor_back so plants stand in front of what it draws.
##  - Algae crust: every plant mush block with an open top wears a thin crust of algae (drawn
##    here from assets/items/farm/algae_crust.png). It doesn't change the block; plants grow on
##    and through it. Breaking the block drops one algae with it (world.break_tile / explode).
##    A newly opened or placed mush top grows its crust after CRUST_TIME s.
##  - Plots (`plots`, keyed by the floor cell): a kelp seed planted on any sand or on plant mush
##    shows a seedling and grows into kelp in SEED_TIME s, MUSH_K x faster on mush. Cut grown
##    kelp drops kelp (1 in 10 also a seed) and goes back to a seedling that grows again; a cut
##    seedling gives its seed back; losing the floor ends the plot.
##    A plot's kind `k` is the seed's `seed` (kelp / glow_kelp); SEED_ITEM gives the seed back.
##    Wild glowing kelp always drops a Glowing Kelp Seed (world._place drop2); grown ones don't.
##  - Bare mush: an open mush top with nothing on it sprouts a random plant (VEG) at the same
##    mush speed (a plot of stage "veg"; cut, the mush is bare again). Generated decor that
##    regrows on mush also runs MUSH_K x faster (world._tick_regrow).
##  - Algae Vats (item `vat`, drawn by vat.gd): right-click holding kelp to fill (FILL); full,
##    they brew for BREW s into YIELD algae; right-click when done to empty (vat_click).

const MUSH_K := 4.0
const SEED_TIME := [120.0, 300.0]            # = world.REGROW_KELP
const CRUST_TIME := [60.0, 150.0]
const VEG := ["leafy", "leafy_glow", "algae_clump", "kelp"]
const SEED_CHANCE := 0.1                     # kelp seed per piece of kelp broken
## Wild kelp: now and then a kelp (mostly green, some brown, rarely glowing) sprouts by itself on
## bare open sand on the Reef / Kelp Forest surface, out of view, kept apart and capped (plot stage "wild").
const WILD_EVERY := 30.0                     # s between sprouting rounds
const WILD_TRIES := 6                        # spots tried per round (x W / 1600)
const WILD_MAX := 40                         # wild sprouts alive at once (x W / 1600)
const WILD_GAP := 3                          # tiles kept clear of other plants
const WILD_BIOMES := ["reef", "kelp"]
const WILD_GLOW := 0.03                      # = world.KELP_GLOW_K
const WILD_BROWN := 0.3                      # = world.KELP_BROWN_K
const SEED_ITEM := {"kelp": "kelp_seed", "glow_kelp": "glow_kelp_seed"}   # plot kind -> its seed item
const FILL := 30                             # kelp to fill a vat
const BREW := 360.0                          # 6 minutes
const YIELD := 10                            # algae per brew

var world: Node2D
var mush: int                                # Mat.PLANTMUSH
var soils: Array = []                        # floors a seed takes on: any sand + plant mush
var crust := {}                              # mush cell -> true
var wait := {}                               # mush cell -> s until its crust grows
var bare := {}                               # open, empty mush cell -> s until something sprouts
var plots := {}                              # floor cell -> {s: seed/kelp/veg, t, k, i, nodes}
var vats: Array = []                         # vat object dicts
var _tex_crust: Texture2D = preload("res://assets/items/farm/algae_crust.png")
var _tex_seed: Texture2D = preload("res://assets/items/farm/kelp_seedling.png")
var _t := 0.0
var _wild_t := WILD_EVERY
var _on := false


func setup(save: Dictionary) -> void:
	var fd: Dictionary = save.get("farm", {})
	for e in fd.get("plots", []):                    # [x, y, stage, t, kind, index]
		var p := Vector2i(int(e[0]), int(e[1]))
		if not world.solid.has(p) or world.deco.has(p) or world.solid.has(p + Vector2i.UP):
			continue
		var pl := {"s": str(e[2]), "t": float(e[3]), "k": str(e[4]), "i": int(e[5]), "nodes": []}
		plots[p] = pl
		_show(p, pl)
	for c in world.solid:                            # crust on every open mush top
		if world.solid[c] == mush and _open(c) and not world.bare_mush.has(c):
			crust[c] = true
			if _bare(c):
				bare[c] = _sprout_time()
	var w: Array = fd.get("wait", [])
	for i in range(0, w.size() - 2, 3):
		var c := Vector2i(int(w[i]), int(w[i + 1]))
		if crust.erase(c):
			wait[c] = float(w[i + 2])
	_on = true
	queue_redraw()


func save() -> Dictionary:
	var ps: Array = []
	for p in plots:
		var pl: Dictionary = plots[p]
		ps.append([p.x, p.y, pl.s, snappedf(float(pl.t), 0.1), pl.k, pl.i])
	var w: Array = []
	for c in wait:
		w.append_array([c.x, c.y, snappedf(float(wait[c]), 1.0)])
	return {"plots": ps, "wait": w}


func _open(c: Vector2i) -> bool:
	return not world.solid.has(c + Vector2i.UP)


func _bare(c: Vector2i) -> bool:
	return not world.deco.has(c) and not plots.has(c) and not world._regrow.has(c) and not world.bare_mush.has(c) \
			and not world.objects.has(c + Vector2i.UP)


func _sprout_time() -> float:
	return randf_range(SEED_TIME[0], SEED_TIME[1]) / MUSH_K


func _grow_time(f: Vector2i) -> float:
	return randf_range(SEED_TIME[0], SEED_TIME[1]) / (MUSH_K if world.solid.get(f, -1) == mush else 1.0)


## A block changed near c (world._refresh): crusts, bare mush and plots in the box catch up.
func touch(c0: Vector2i) -> void:
	if not _on:
		return
	var changed := false
	for y in range(c0.y - 10, c0.y + 11):
		for x in range(c0.x - 10, c0.x + 11):
			var q := Vector2i(x, y)
			var top: bool = world.solid.get(q, -1) == mush and _open(q) and not world.bare_mush.has(q)
			if top:
				if not crust.has(q) and not wait.has(q):
					wait[q] = randf_range(CRUST_TIME[0], CRUST_TIME[1])
				if not bare.has(q) and _bare(q):
					bare[q] = _sprout_time()
			else:
				if crust.erase(q):
					changed = true                       # covered over: the crust is gone
				wait.erase(q)
				bare.erase(q)
	if changed:
		queue_redraw()


## Called before a block is removed: its algae crust comes off with it.
func take_crust(p: Vector2i) -> bool:
	if crust.erase(p):
		queue_redraw()
		return true
	return false


# ------------------------------------------------------------------ planting
func plant(cell: Vector2i, kind := "kelp") -> bool:
	var f := cell + Vector2i.DOWN
	if not world.in_world(cell) or world.solid.has(cell) or world.objects.has(cell) \
			or not int(world.solid.get(f, -1)) in soils or world.shape.has(f) or world.deco.has(f) \
			or plots.has(f) or world._regrow.has(f):
		return false
	var pl := {"s": "seed", "t": _grow_time(f), "k": kind, "i": -1, "nodes": []}
	plots[f] = pl
	bare.erase(f)
	_show(f, pl)
	world.dust.puff(Vector2(f) * 8.0 + Vector2(4, 0), Vector2(0, -4), Color(0.45, 0.8, 0.35), 3)
	return true


func owns(p: Vector2i) -> bool:
	return plots.has(p)


## Build a plot's nodes: the seedling, or the grown plant (world._place, so it looks and
## breaks like any plant of its kind).
func _show(p: Vector2i, pl: Dictionary) -> void:
	for n in pl.nodes:
		if is_instance_valid(n):
			n.queue_free()
	pl.nodes = []
	if pl.s == "seed":
		var s := Sprite2D.new()
		s.texture = _tex_seed
		s.centered = false
		s.position = Vector2(p.x * 8, p.y * 8 - _tex_seed.get_height() + 1)
		world.decor_back.add_child(s)
		pl.nodes = [s]
	else:
		var defs: Array = world.decor_defs.get(pl.k, [])
		if defs.is_empty():
			return
		pl.nodes = world._place(defs[clampi(int(pl.i), 0, defs.size() - 1)], p, true)
		for n in (pl.nodes if pl.s == "kelp" else []):   # seed-grown glowing kelp: no sure seed (wild ones keep it)
			if n.has_meta("drop2") and str(n.get_meta("drop2")) == "glow_kelp_seed":
				n.remove_meta("drop2")
	world.deco[p] = pl.nodes.duplicate()


## A plant def that fits the open water above p (-1: none fits).
func _fit(kind: String, p: Vector2i) -> int:
	var defs: Array = world.decor_defs.get(kind, [])
	var room := 0
	while room < 8 and not world.solid.has(p + Vector2i(0, -1 - room)) and not world.objects.has(p + Vector2i(0, -1 - room)):
		room += 1
	var ok: Array = []
	for i in defs.size():
		if ceili(float(defs[i].h) / 8.0) <= room:
			ok.append(i)
	return -1 if ok.is_empty() else ok[randi() % ok.size()]


## The tallest plant def that fits the open water above p (-1: none fits).
func _tallest(kind: String, p: Vector2i) -> int:
	var defs: Array = world.decor_defs.get(kind, [])
	var room := 0
	while room < 8 and not world.solid.has(p + Vector2i(0, -1 - room)) and not world.objects.has(p + Vector2i(0, -1 - room)):
		room += 1
	var best := -1
	for i in defs.size():
		if ceili(float(defs[i].h) / 8.0) <= room and (best < 0 or float(defs[i].h) > float(defs[best].h)):
			best = i
	return best


## Bonemeal on a growing kelp seedling (clicked on its water cell or its floor): it grows at
## once into the tallest kelp that fits under whatever is above it. "" = done, else why not.
func bonemeal(cell: Vector2i) -> String:
	var f := cell + Vector2i.DOWN
	if not plots.has(f) and plots.has(cell):
		f = cell
	if not plots.has(f) or plots[f].s != "seed":
		return "Use it on a growing kelp seedling"
	var i := _tallest(str(plots[f].k), f)
	if i < 0:
		return "No room above it to grow"
	var pl: Dictionary = plots[f]
	pl.s = "kelp"
	pl.i = i
	_show(f, pl)
	_puff(f)
	world.dust.puff(Vector2(f) * 8.0 + Vector2(4, -6), Vector2(0, -10), Color(0.95, 0.92, 0.82), 8)
	return ""


## A plot's plant was cut (world._clear_deco) or its floor / space is gone.
func cut(p: Vector2i) -> void:
	var pl: Dictionary = plots[p]
	var alive: bool = world.solid.has(p) and _open(p)
	var at := Vector2(p) * 8.0 + Vector2(4, -4)
	for n in pl.nodes:
		if not is_instance_valid(n):
			continue
		if n.has_meta("drop"):
			world.spawn_drop(at, str(n.get_meta("drop")), int(n.get_meta("drop_n", 1)))
			if str(n.get_meta("drop")) == "kelp_fiber" and randf() < SEED_CHANCE:
				world.spawn_drop(at + Vector2(0, -2), SEED_ITEM.get(str(pl.k), "kelp_seed"), 1)
		if n.has_meta("drop2"):
			world.spawn_drop(at + Vector2(0, -2), str(n.get_meta("drop2")), 1)
		if n is Sprite2D and n.get_parent() != world.glow_layer:
			world.shatter_sprite(n)
		n.queue_free()
	pl.nodes = []
	world.deco.erase(p)
	if pl.s == "seed":
		world.spawn_drop(at, SEED_ITEM.get(str(pl.k), "kelp_seed"), 1)   # pulled up: the seed comes back
	elif pl.s == "kelp" and alive:
		pl.s = "seed"                                # harvested: it grows again from the root
		pl.t = _grow_time(p)
		_show(p, pl)
		return
	plots.erase(p)
	if alive and world.solid.get(p, -1) == mush:
		bare[p] = _sprout_time()


# ------------------------------------------------------------------ growing
func _process(delta: float) -> void:
	if not _on:
		return
	for i in range(vats.size() - 1, -1, -1):
		var o: Dictionary = vats[i]
		if world.objects.get(o.origin) != o:
			vats.remove_at(i)                        # mined
			continue
		if int(o.vat_k) >= FILL and float(o.vat_t) < BREW:
			o.vat_t = minf(BREW, float(o.vat_t) + delta)
	_t -= delta
	if _t > 0.0:
		return
	var step := 1.0 - _t
	_t = 1.0
	var grew := false
	for c in wait.keys():
		wait[c] -= step
		if wait[c] <= 0.0:
			wait.erase(c)
			if world.solid.get(c, -1) == mush and _open(c):
				crust[c] = true
				grew = true
	if grew:
		queue_redraw()
	for p in plots.keys():
		var pl: Dictionary = plots[p]
		if pl.nodes.is_empty() or not is_instance_valid(pl.nodes[0]):
			plots.erase(p)                           # its nodes went with a rebuild of the spot
			continue
		if pl.s != "seed":
			continue
		pl.t = float(pl.t) - step
		if pl.t > 0.0:
			continue
		var i := _fit(str(pl.k), p)
		if i < 0:
			pl.t = 20.0                              # no room yet
			continue
		pl.s = "kelp"                               # grown (pl.k says which kelp)
		pl.i = i
		_show(p, pl)
		_puff(p)
	_tick_wild(step)
	for c in bare.keys():
		if world.solid.get(c, -1) != mush or not _open(c) or not _bare(c):
			bare.erase(c)
			continue
		bare[c] -= step
		if bare[c] > 0.0:
			continue
		bare.erase(c)
		var kind: String = VEG[randi() % VEG.size()]
		var i := _fit(kind, c)
		if i < 0:
			bare[c] = 30.0
			continue
		var pl := {"s": "veg", "t": 0.0, "k": kind, "i": i, "nodes": []}
		plots[c] = pl
		_show(c, pl)
		_puff(c)


func _tick_wild(step: float) -> void:
	_wild_t -= step
	if _wild_t > 0.0:
		return
	_wild_t = WILD_EVERY
	var k := float(world.W) / 1600.0
	var alive := 0
	for p in plots:
		if plots[p].s == "wild":
			alive += 1
	var pc := Vector2i((world.player.global_position / 8.0).floor())
	for i in ceili(WILD_TRIES * k):
		if alive >= ceili(WILD_MAX * k):
			return
		var x := randi_range(2, world.W - 3)
		if not str(world._biome_at(x)) in WILD_BIOMES:
			continue
		var f := _wild_floor(x)
		if f.x < 0 or (absi(f.x - pc.x) < world.REGROW_FAR.x and absi(f.y - pc.y) < world.REGROW_FAR.y):
			continue                                 # never pops up in view
		var r := randf()
		var kind := "glow_kelp" if r < WILD_GLOW else ("kelp_brown" if r < WILD_GLOW + WILD_BROWN else "kelp")
		var d := _fit(kind, f)
		if d < 0:
			continue
		var pl := {"s": "wild", "t": 0.0, "k": kind, "i": d, "nodes": []}
		plots[f] = pl
		_show(f, pl)
		alive += 1


## The open sand floor under column x near the seabed with room round it, else (-1, -1).
func _wild_floor(x: int) -> Vector2i:
	var none := Vector2i(-1, -1)
	for y in range(world.surface[x] - 2, world.surface[x] + 3):
		var f := Vector2i(x, y)
		if not world.solid.has(f) or not _open(f):
			continue
		var m: int = int(world.solid[f])
		if m == mush or not m in soils or world.shape.has(f) or world.protected.has(f) or world.no_build.has(f + Vector2i.UP) \
				or world.objects.has(f + Vector2i.UP) or world._regrow.has(f):
			return none
		for dy in range(-1, 2):                     # kept apart from other plants
			for dx in range(-WILD_GAP, WILD_GAP + 1):
				var q := f + Vector2i(dx, dy)
				if world.deco.has(q) or plots.has(q) or world._regrow.has(q):
					return none
		return f
	return none


func _puff(p: Vector2i) -> void:
	world.dust.puff(Vector2(p) * 8.0 + Vector2(4, -2), Vector2(0, -6), Color(0.5, 0.9, 0.4), 4)


func _draw() -> void:
	for c in crust:
		var dy := 0.0
		if world.shape.has(c):
			if int(world.shape[c]) != world.SHAPE_HALF:
				continue                                 # no crust drawn on slopes
			dy = 4.0
		var v := int(abs(c.x * 7 + c.y * 13)) % 4
		draw_texture_rect_region(_tex_crust, Rect2(c.x * 8 - 1, c.y * 8 - 2 + dy, 10, 4), Rect2(v * 10, 0, 10, 4))


# ------------------------------------------------------------------ the Algae Vat
func add_vat(o: Dictionary) -> void:
	o["vat_k"] = int(o.get("vat_k", 0))
	o["vat_t"] = float(o.get("vat_t", 0.0))
	var v := Node2D.new()
	v.set_script(load("res://scripts/vat.gd"))
	v.o = o
	v.show_behind_parent = true                      # the liquid is seen through the glass
	o.sprite.add_child(v)
	vats.append(o)


func vat_done(o: Dictionary) -> bool:
	return int(o.get("vat_k", 0)) >= FILL and float(o.get("vat_t", 0.0)) >= BREW


func vat_click(cell: Vector2i) -> bool:
	if not world.objects.has(cell) or not Game.items[world.objects[cell].id].get("vat", false):
		return false
	var o: Dictionary = world.objects[cell]
	var top: Vector2 = o.sprite.position + Vector2(9, 0)
	if vat_done(o):
		world.spawn_drop(top + Vector2(0, 14), "algae", YIELD)
		o.vat_k = 0
		o.vat_t = 0.0
		world.dust.puff(top + Vector2(0, 6), Vector2(0, -8), Color(0.45, 0.95, 0.35), 10)
		return true
	if int(o.vat_k) >= FILL:
		var left := int(ceil(BREW - float(o.vat_t)))
		Game.popup.emit(top, "Brewing algae: %d:%02d left" % [left / 60, left % 60], Color(0.6, 1.0, 0.5))
		return true
	var d = Game.selected_def()
	if d != null and str(d.id) == "kelp_fiber":
		var n := mini(int(Game.inv[Game.selected].n), FILL - int(o.vat_k))
		Game.consume_selected(n)
		o.vat_k = int(o.vat_k) + n
		world.dust.puff(top + Vector2(0, 6), Vector2(0, -4), Color(0.35, 0.7, 0.3), 4)
		Game.popup.emit(top, "Full! Brewing for 6 min" if int(o.vat_k) >= FILL else "Kelp %d/%d" % [o.vat_k, FILL],
				Color(0.6, 1.0, 0.5))
	else:
		Game.popup.emit(top, "Right-click holding kelp to fill: %d/%d" % [o.vat_k, FILL], Color(0.8, 0.9, 0.8))
	return true
