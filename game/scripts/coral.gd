extends Node2D
## Coral layer (the coral redo): placed pieces from assets/decor/coral/coral.json, an overlay like
## sea grass, so a cell can hold rubble / kelp / grass and coral together.
## Three depth layers: back (dimmed, behind everything, overlaps freely), mid (the main pieces) and
## front (only 1-block pieces, drawn over the diver, fade while the diver is behind them).
## Placement (populate): anchors (floor / wall faces / ceilings) inside a rect; cellular noise splits
## them into patches, each with its own community of 3-5 types and 2-3 colours from the biome's
## colour families (game/data/coral_rules.json); big pieces first, then mid, then small fill the gaps.
## The glowing variant (one per type) rolls glow_surface / glow_under and carries a light.

const MANIFEST := "res://assets/decor/coral/coral.json"
const RULES := "res://data/coral_rules.json"
const TILE := 8
const BACK_TINT := Color(0.5, 0.58, 0.72)
const FRONT_FADE := 0.45

static var _types := {}          # type -> {desc, soft, tex, by: {"mount/size/col": [sprite dicts]}}

var world
var rules := {}
var back := Node2D.new()
var small := Node2D.new()       # tiers drawn in this order: small carpet, mid on top, big on top of that
var mid := Node2D.new()
var big := Node2D.new()
var front := Node2D.new()
var pieces: Array = []           # {node, layer, rect (px), type, glow}
var _occ := {"back": {}, "small": {}, "mid": {}, "big": {}, "front": {}}
var _kind := {}                  # mid cell -> coral type (colonies: neighbours copy it)
var _lush: FastNoiseLite
var keep_clear := {}             # cells no piece may cover (set by the world before populate)
var _filter := Callable()
var _ground_mats: Array = []     # ground this populate grows on (empty = world.CORAL_GROUND)
var _B := {}                     # the biome rules of the current populate
var no_root := {}                # floor cells with sea grass / kelp / plants on them: coral can't root there
var _last_t := ""                # the type / colour of the piece _spawn just placed (colonies)
var _last_col := -1        # world anchor test (real worlds: no structures, dark, protected cells)
var _at := {}                    # cell -> [piece index] (breakable layers)
var _sup := {}                   # support cell -> [piece index]
var _fronts := {}                # x bucket (16 tiles) -> [piece index] of front pieces
var _broken := {}                # piece index -> true: broken by the diver (never grows back; saved)
const BREAKABLE := ["front", "big", "mid", "small", "back"]   # topmost first
static var _imgs := {}           # type -> sheet Image (pixel hit tests)
const BUCKET := 16


func setup(w) -> void:
	world = w
	_load_manifest()
	w.add_child(back)                                      # back: between the walls and the blocks, so
	w.move_child(back, w.tiles.get_index())                # back pieces sink in behind the ground
	w.decor_back.add_child(small)
	w.decor_back.add_child(mid)
	w.decor_back.add_child(big)
	w.decor_front.add_child(front)


static func _load_manifest() -> void:
	if not _types.is_empty():
		return
	var f := FileAccess.open(MANIFEST, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	for t in data:
		var by := {}
		for s in t.sprites:
			var k := "%s/%d/%d" % [s.mount, int(s.size), int(s.col)]
			if not by.has(k):
				by[k] = []
			by[k].append(s)
		_types[t.type] = {"desc": t.desc, "soft": t.soft, "tex": load(t.sheet), "by": by, "cols": t.cols,
				"sprites": t.sprites}


func load_rules() -> void:
	var f := FileAccess.open(RULES, FileAccess.READ)
	rules = JSON.parse_string(f.get_as_text()) if f else {}


func clear() -> void:
	for p in pieces:
		if is_instance_valid(p.node):
			p.node.queue_free()
	pieces.clear()
	_occ = {"back": {}, "small": {}, "mid": {}, "big": {}, "front": {}}
	_kind.clear()
	_at.clear()
	_sup.clear()
	_fronts.clear()
	_broken.clear()


func _exit_tree() -> void:
	if is_instance_valid(back):
		back.queue_free()


# ---------------------------------------------------------------- placement

func populate(rect: Rect2i, biome: String, seed_: int, filter := Callable(), ground: Array = []) -> void:
	_filter = filter
	_ground_mats = ground
	if rules.is_empty():
		load_rules()
	var B: Dictionary = rules.biomes.get(biome, {})
	if B.is_empty() or _types.is_empty():
		return
	_B = B
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var cell_n := FastNoiseLite.new()                      # patches
	cell_n.noise_type = FastNoiseLite.TYPE_CELLULAR
	cell_n.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	cell_n.frequency = float(rules.get("patch_freq", 0.07))
	cell_n.seed = seed_
	_lush = FastNoiseLite.new()                            # lushness: thick cores, thin edges, bare sand
	_lush.frequency = float(rules.get("lush_freq", 0.09))
	_lush.fractal_octaves = 2
	_lush.seed = seed_ + 1
	var wx := FastNoiseLite.new()                          # warps the patch borders so they wiggle
	wx.frequency = 0.15
	wx.seed = seed_ + 2
	var wy := FastNoiseLite.new()
	wy.frequency = 0.15
	wy.seed = seed_ + 3
	var warp := float(rules.get("warp", 5.0))
	var lush_lo: float = rules.get("lush", [0.3, 0.75])[0]
	var lush_hi: float = rules.get("lush", [0.3, 0.75])[1]
	var anchors := _anchors(rect)
	var patches := {}
	var grot := _grottos(anchors, rect, B, rng)            # small enclosed caves: one type + colour each
	var by_cell := {}                                      # anchor lookup for colonies
	for a in anchors:
		if not by_cell.has(a.cell):
			by_cell[a.cell] = []
		by_cell[a.cell].append(a)
	var mounts: Dictionary = rules.get("mounts", {})
	var spread := float(rules.get("small_spread", 0.12))
	# small carpet first, mid pieces over it, big over those; each tier only avoids its own kind,
	# so a mid / big piece may stand on its own or rise out of the carpet
	# big first (standalone centrepieces); "roof" = an extra pass of 1-block pieces on ceilings, where
	# the bigger hanging ones rarely fit cleanly on jagged cave roofs
	for pass_name: String in ["big", "mid", "small", "roof", "back", "front"]:
		var only_ceil: bool = pass_name == "roof"
		var layer: String = "small" if only_ceil else pass_name
		var sizes: Array = {"big": [3, 4], "mid": [2], "small": [1], "back": [2, 3, 4], "front": [1]}[layer].filter(
				func(z): return z <= int(B.get("max_size", 9)))
		if sizes.is_empty():
			continue
		var chance := float(B.get("roof" if only_ceil else layer, 0.5)) * (float(B.get("density", 0.6)) if layer in ["small", "mid", "big"] else 1.0)
		_shuffle(anchors, rng)
		for a in anchors:
			if only_ceil and a.mount != "ceil":
				continue
			var c: Vector2i = a.cell
			var lush := lush_at(c)
			var lo := lush_lo - (spread if layer == "small" else 0.0)    # the carpet reaches further out
			var f := smoothstep(lo, lush_hi, lush)
			var k := chance * lerpf(0.0, 1.5, f)
			k *= float(mounts.get("wall" if str(a.mount).begins_with("wall") else str(a.mount), 1.0))
			if lush < lo:                                  # bare: only a stray small coral now and then
				k = chance * float(rules.get("outlier", 0.1)) if layer == "small" else 0.0
			if a.under:
				k *= float(B.get("under_k", rules.get("under_k", 1.0)))   # big cave systems: thinner
			else:
				k *= float(B.get("surface_k", 1.0))
			if layer == "big" and f < 0.45 or layer == "back" and f < 0.3:
				k = 0.0                                     # centrepieces and the back mass only in the cores
			var P: Dictionary
			if grot.has(c):                                 # a grotto: thick, one type, lushness ignored
				P = grot[c]
				k = chance * float(B.get("grotto_density", 1.5)) * float(mounts.get("wall" if str(a.mount).begins_with("wall") else str(a.mount), 1.0))
			else:
				var pc := Vector2(c) + Vector2(wx.get_noise_2d(c.x, c.y), wy.get_noise_2d(c.x, c.y)) * warp
				var pv := cell_n.get_noise_2d(pc.x, pc.y)
				var pk := int(floor((pv + 1.0) * 5000.0)) * 2 + (1 if a.under else 0)
				if not patches.has(pk):
					patches[pk] = _patch(B, rng, a.under, pv)
				P = patches[pk]
			if layer == "big":
				k *= float(P.get("big_k", 1.0)) * (float(B.get("under_big", 1.0)) if a.under else 1.0)
			elif layer == "mid" and a.under:
				k *= float(B.get("under_mid", 1.0))
			if _on_sand(a):
				k *= float(rules.get("sand_k", 0.3))         # bare sand: far fewer
			if rng.randf() > k:
				continue
			var colonies: bool = a.under or grot.has(c) or B.get("colony_surface", false)
			if _try_place(a, P, sizes, layer, rng, B):
				if layer == "big" and colonies:
					_colony(a, P, by_cell, rng, B, "colony_n")      # the big one gets its own little colony
				elif layer == "mid" and colonies:
					_colony(a, P, by_cell, rng, B, "mid_colony_n")
			elif layer == "big" and _try_place(a, P, [2], "mid", rng, B):
				if colonies:                                # too big to fit: a medium one (with a few small)
					_colony(a, P, by_cell, rng, B, "mid_colony_n")
			elif layer in ["big", "mid"]:
				_try_place(a, P, [1], "small", rng, B)      # still too big: a 1-block one instead


## A few smaller pieces of the same type and colour round a big one just placed (anchors within
## 3 cells), so no big coral stands out of nowhere: mid ones first, then small.
func _colony(a: Dictionary, P: Dictionary, by_cell: Dictionary, rng: RandomNumberGenerator, B: Dictionary,
		key: String) -> void:
	var t := _last_t
	var col := _last_col
	var cn: Array = B.get(key, [0, 0])
	var from_mid := key == "mid_colony_n"
	var n := rng.randi_range(int(cn[0]), int(cn[1]))
	if n <= 0 or t == "":
		return
	var near: Array = []
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			if dx != 0 or dy != 0:
				near.append_array(by_cell.get(a.cell + Vector2i(dx, dy), []))
	_shuffle(near, rng)
	var placed := 0
	for b in near:
		if placed >= n:
			break
		var lay := "mid" if placed == 0 and not from_mid and rng.randf() < 0.6 else "small"
		if _try_place(b, P, [2] if lay == "mid" else [1], lay, rng, B, t, col):
			placed += 1


## Small enclosed caves underground (flood-filled open pockets of grotto_cells cells, at most 26 x 16)
## become grottos: B.grottos of them grow a single type in a single colour, thick, glowing
## grotto_glow x as often. Returns cell -> the grotto's patch.
func _grottos(anchors: Array, rect: Rect2i, B: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var out := {}
	var share := float(B.get("grottos", 0.0))
	if share <= 0.0:
		return out
	var lim: Array = B.get("grotto_cells", [20, 220])
	var S: Dictionary = world.solid
	var seen := {}
	for a in anchors:
		if not a.under or seen.has(a.cell):
			continue
		var comp: Array = [a.cell]
		seen[a.cell] = true
		var i := 0
		var big := false
		while i < comp.size():
			var q: Vector2i = comp[i]
			i += 1
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var r: Vector2i = q + d
				if seen.has(r) or S.has(r) or not rect.has_point(r):
					continue
				seen[r] = true
				comp.append(r)
			if comp.size() > int(lim[1]):
				big = true                                # a real cavern: keep marking it, but no grotto
		if big or comp.size() < int(lim[0]):
			continue
		var lo := Vector2i(1 << 30, 1 << 30)
		var hi := -lo
		for q in comp:
			lo = Vector2i(mini(lo.x, q.x), mini(lo.y, q.y))
			hi = Vector2i(maxi(hi.x, q.x), maxi(hi.y, q.y))
		var box: Array = B.get("grotto_box", [26, 16])
		if hi.x - lo.x > int(box[0]) or hi.y - lo.y > int(box[1]) or rng.randf() > share:
			continue
		var pool: Dictionary = B.get("under", B.types)
		var w := {}
		for t in pool:                                       # types that also hang from roofs count double
			if _types.has(t):
				w[t] = float(pool[t]) * (2.0 if _has_mount(t, "ceil") else 1.0)
		var t: String = _pick_weighted(w, 1, rng)[0]
		var opts: Array = []
		for s in _types[t].sprites:
			if int(s.size) == 1 and int(s.v) == 0 and not s.glow and _col_ok(s) and not int(s.col) in opts:
				opts.append(int(s.col))
		opts.sort()
		var P := {"types": [t], "cols": {t: [opts[rng.randi() % opts.size()]] if not opts.is_empty() else []},
				"under": true, "fams": [], "borrow": {}, "grotto": true, "big_k": 1.6,
				"glow_k": float(B.get("grotto_glow", 1.5))}
		for q in comp:
			out[q] = P
	return out


func _on_sand(a: Dictionary) -> bool:
	var sup: Vector2i = a.cell + {"floor": Vector2i.DOWN, "ceil": Vector2i.UP, "wall_l": Vector2i.RIGHT}.get(str(a.mount), Vector2i.LEFT)
	return world.solid.has(sup) and int(world.solid[sup]) in world.CORAL_SAND


func lush_at(c: Vector2i) -> float:
	return 0.5 + 0.5 * _lush.get_noise_2d(c.x, c.y)


## A patch: its community (types), each type's colours, and whether it is a bare sand gap.
func _patch(B: Dictionary, rng: RandomNumberGenerator, under: bool, pv: float) -> Dictionary:
	var pool: Dictionary = B.get("under", B.types) if under else B.types
	var lo: int = rules.get("community", [3, 5])[0]
	var hi: int = rules.get("community", [3, 5])[1]
	var community := _pick_weighted(pool, rng.randi_range(lo, hi), rng)
	var fams := _pick_weighted(B.families, rng.randi_range(int(rules.colours[0]), int(rules.colours[1])), rng, true)
	var cols := {}
	for t in community:
		if not _types.has(t):
			continue
		var opts: Array = []
		for s in _types[t].sprites:
			if s.mount == "floor" and int(s.size) == 1 and int(s.v) == 0 and not s.glow and s.family in fams and _col_ok(s):
				opts.append(int(s.col))
		if opts.is_empty():
			for s in _types[t].sprites:
				if s.mount == "floor" and int(s.size) == 1 and int(s.v) == 0 and not s.glow and _col_ok(s):
					opts.append(int(s.col))
		_shuffle(opts, rng)
		cols[t] = opts.slice(0, mini(int(rules.get("type_cols", 1)), opts.size()))
	var P := {"types": community, "cols": cols, "under": under, "fams": fams, "borrow": {}}
	if under and rng.randf() < float(B.get("big_patch", 0.0)):
		P["big_k"] = float(B.get("big_patch_k", 2.5))       # a section that grows big pieces
	return P


## A biome may limit colours by body colour name (`col_body`: the label before " / ").
func _col_ok(s: Dictionary) -> bool:
	var allow: Array = _B.get("col_body", [])
	if allow.is_empty():
		return true
	var body := str(s.label).split("[")[0].split(" / ")[0].strip_edges()
	return body in allow


func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


func _pick_weighted(w: Dictionary, n: int, rng: RandomNumberGenerator, repeat := false) -> Array:
	var out: Array = []
	var keys: Array = w.keys()
	for i in n:
		var tot := 0.0
		for k in keys:
			if repeat or not k in out:
				tot += float(w[k])
		if tot <= 0.0:
			break
		var r := rng.randf() * tot
		for k in keys:
			if not repeat and k in out:
				continue
			r -= float(w[k])
			if r <= 0.0:
				out.append(k)
				break
	return out


## Every anchor in the rect: floor (solid below), wall_l (solid to the right: grows left),
## wall_r (solid to the left), ceil (solid above). `under` = below the local seabed.
func _anchors(rect: Rect2i) -> Array:
	var out: Array = []
	var S: Dictionary = world.solid
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var c := Vector2i(x, y)
			if S.has(c):
				continue
			if not (S.has(c + Vector2i.DOWN) or S.has(c + Vector2i.RIGHT) or S.has(c + Vector2i.LEFT) or S.has(c + Vector2i.UP)):
				continue
			if _filter.is_valid() and not _filter.call(c):
				continue
			var under: bool = x >= 0 and x < world.surface.size() and y > int(world.surface[x]) + 1
			if S.has(c + Vector2i.DOWN):
				if _ground(c + Vector2i.DOWN):
					out.append({"cell": c, "mount": "floor", "under": under})
				continue
			if S.has(c + Vector2i.RIGHT) and _ground(c + Vector2i.RIGHT):
				out.append({"cell": c, "mount": "wall_l", "under": under})
			if S.has(c + Vector2i.LEFT) and _ground(c + Vector2i.LEFT):
				out.append({"cell": c, "mount": "wall_r", "under": under})
			if S.has(c + Vector2i.UP) and _ground(c + Vector2i.UP):
				out.append({"cell": c, "mount": "ceil", "under": under})
	return out


## Natural ground coral grows on (not built blocks, ships, ice or the dark).
func _ground(c: Vector2i) -> bool:
	if world.shape.has(c) or no_root.has(c):
		return false                                       # slopes / half blocks: it would float; plants own it
	if not _filter.is_valid():
		return true
	return int(world.solid[c]) in (_ground_mats if not _ground_mats.is_empty() else world.CORAL_GROUND)


func _try_place(a: Dictionary, P: Dictionary, sizes: Array, layer: String, rng: RandomNumberGenerator,
		B: Dictionary, force_t := "", force_col := -1) -> bool:
	var mount: String = "wall" if str(a.mount).begins_with("wall") else str(a.mount)
	var types: Array = []
	for t in ([force_t] if force_t != "" else P.types):
		if _types.has(t) and _has_mount(t, mount):
			types.append(t)
	if types.is_empty() and (force_t != "" or P.get("grotto", false)):
		return false                                         # colonies / grottos never borrow
	if types.is_empty():
		# a wall / ceiling the patch's community can't grow on: the patch borrows ONE type from the
		# biome's pool for that mount (kept, so the wall stays one kind)
		if not P.borrow.has(mount):
			var pool: Dictionary = B.get("under", B.types) if a.under else B.types
			var can := {}
			for t in pool:
				if _types.has(t) and _has_mount(t, mount):
					can[t] = pool[t]
			var pick := _pick_weighted(can, 1, rng)
			P.borrow[mount] = pick[0] if not pick.is_empty() else ""
		if P.borrow[mount] == "":
			return false
		types = [P.borrow[mount]]
	_shuffle(types, rng)
	var near := _near_kind(a.cell, 4)                       # colonies: copy a neighbour's type
	if near in types and rng.randf() < float(rules.get("colony", 0.6)):
		types.erase(near)
		types.push_front(near)
	var gk := "glow_under" if a.under else "glow_surface"
	var glow_k := float(B.get(gk, rules.get(gk, 0.05))) * float(P.get("glow_k", 1.0))
	if force_t != "":
		glow_k = 0.0                                         # a colony matches its big one
	for t in types:
		if not _types.has(t):
			continue
		var T: Dictionary = _types[t]
		var sz: Array = sizes.duplicate()
		_shuffle(sz, rng)
		sz.sort_custom(func(p, q): return p > q)
		for s in sz:
			var col: int = force_col if force_col >= 0 else _col_for(t, P, rng)
			var glow := rng.randf() < glow_k
			var list: Array = []
			if glow:
				for k in T.by.keys():
					if k.begins_with("%s/%d/" % [mount, s]):
						for e in T.by[k]:
							if e.glow:
								list.append(e)
			if list.is_empty():
				list = T.by.get("%s/%d/%d" % [mount, s, col], [])
			if list.is_empty():
				continue
			var e: Dictionary = list[rng.randi() % list.size()]
			if _fits(a, e, t, layer):
				_spawn(a, e, t, layer)
				return true
	return false


func _has_mount(t: String, mount: String) -> bool:
	for k in _types[t].by.keys():
		if k.begins_with(mount + "/"):
			return true
	return false


## A type's colour in this patch; borrowed types take one matching the patch's colour families.
func _col_for(t: String, P: Dictionary, rng: RandomNumberGenerator) -> int:
	if not P.cols.get(t, []).is_empty():
		return P.cols[t][rng.randi() % P.cols[t].size()]
	var fams: Array = P.get("fams", [])
	var opts: Array = []
	for s in _types[t].sprites:
		if int(s.size) == 1 and int(s.v) == 0 and not s.glow and (fams.is_empty() or s.family in fams) and _col_ok(s):
			if not int(s.col) in opts:
				opts.append(int(s.col))
	if opts.is_empty():
		return 0
	opts.sort()
	P.cols[t] = [opts[rng.randi() % opts.size()]]          # keep it, so the patch stays consistent
	return P.cols[t][0]


## Pixel rect of sprite e at anchor a, and the cells it covers.
func _rect_for(a: Dictionary, e: Dictionary) -> Rect2:
	var w := float(e.rect[2])
	var h := float(e.rect[3])
	var c: Vector2i = a.cell
	var cx := c.x * TILE + TILE * 0.5
	match str(a.mount):
		"floor":
			return Rect2(round(cx - w * 0.5), (c.y + 1) * TILE - h + 1, w, h)
		"ceil":
			return Rect2(round(cx - w * 0.5), c.y * TILE - 1, w, h)
		"wall_l":
			return Rect2((c.x + 1) * TILE + 1 - w, round(c.y * TILE + TILE * 0.5 - h * 0.5), w, h)
		_:
			return Rect2(c.x * TILE - 1, round(c.y * TILE + TILE * 0.5 - h * 0.5), w, h)


func _near_kind(c: Vector2i, r: int) -> String:
	var best := ""
	var bd := 1e9
	for y in range(c.y - r, c.y + r + 1):
		for x in range(c.x - r, c.x + r + 1):
			var q := Vector2i(x, y)
			if _kind.has(q):
				var d := float((q - c).length_squared())
				if d < bd:
					bd = d
					best = _kind[q]
	return best


func _cells_of(r: Rect2, shrink: int) -> Array:
	var out: Array = []
	var x0 := int(floor((r.position.x + shrink) / TILE))
	var x1 := int(floor((r.end.x - 1 - shrink) / TILE))
	var y0 := int(floor((r.position.y + shrink) / TILE))
	var y1 := int(floor((r.end.y - 1 - shrink) / TILE))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			out.append(Vector2i(x, y))
	return out


## The rect a piece is drawn at: its anchor rect plus a small per-piece shift along the surface and
## a sink into it, so nothing lines up on the grid. _fits tests this exact rect.
func _final_rect(a: Dictionary, e: Dictionary, t: String, layer: String) -> Rect2:
	var r := _rect_for(a, e)
	var h := hash([a.cell, t, layer])
	var jx := float(h % 3 - 1)
	var sink := float((h / 7) % 2)
	match str(a.mount):
		"floor":
			r.position += Vector2(jx, sink + (3.0 + (h / 21) % 4 if layer == "back" else 0.0))
		"ceil":
			r.position += Vector2(jx, -sink)
		"wall_l":
			r.position += Vector2(sink, jx)
		_:
			r.position += Vector2(-sink, jx)
	return r


## A piece fits when no pixel of it (bar a 1 px outline) reaches into a block on its open side,
## it doesn't sit on another piece of its own tier, and the whole length of its base is held by
## solid, unshaped ground (no overhanging ledge ends, no wall pieces taller than their wall).
## Back pieces are drawn behind the blocks, so only their base matters.
func _fits(a: Dictionary, e: Dictionary, t: String, layer: String) -> bool:
	var S: Dictionary = world.solid
	var c: Vector2i = a.cell
	var r := _rect_for(a, e)
	var occ: Dictionary = _occ[layer]
	var shrink := 3 if layer in ["mid", "big"] else 1       # neighbours of a tier may overlap a few px
	var any := false
	for cell in _cells_of(r, shrink):
		any = true
		if occ.has(cell):
			return false
	if not any:
		return false
	for cell in _cells_of(_final_rect(a, e, t, layer), 0):  # its whole drawn box: chests, statues,
		if world.objects.has(cell) or keep_clear.has(cell):  # other decor, the beacon stay uncovered
			return false
	if true:                                                 # over a piece of another layer: rarely
		var over := false
		for o in ["small", "mid", "big", "back", "front"]:
			if o == layer:
				continue
			for cell in _cells_of(r, 3):
				if _occ[o].has(cell):
					over = true
					break
		if over and (hash([c, layer, "over"]) % 1000) / 1000.0 >= float(rules.get("overlap", 1.0)):
			return false
	if true:                                                 # no pixel into a block (back pieces too)
		for cell in _cells_of(_final_rect(a, e, t, layer), 0):
			var open_side: bool = {"floor": cell.y <= c.y, "ceil": cell.y >= c.y,
					"wall_l": cell.x <= c.x}.get(str(a.mount), cell.x >= c.x)
			if open_side and S.has(cell):
				return false
	match str(a.mount):
		"floor", "ceil":
			var dy := 1 if a.mount == "floor" else -1
			for x in range(int(floor((r.position.x + 2) / TILE)), int(floor((r.end.x - 3) / TILE)) + 1):
				var q := Vector2i(x, c.y + dy)
				if not S.has(q) or not _ground(q):
					return false
		_:
			var dx := 1 if a.mount == "wall_l" else -1
			for y in range(int(floor((r.position.y + 2) / TILE)), int(floor((r.end.y - 3) / TILE)) + 1):
				var q := Vector2i(c.x + dx, y)
				if not S.has(q) or not _ground(q):
					return false
	return true


func _spawn(a: Dictionary, e: Dictionary, t: String, layer: String) -> void:
	var T: Dictionary = _types[t]
	var cells := _cells_of(_rect_for(a, e), 1)               # before the shift: what it occupies
	var r := _final_rect(a, e, t, layer)
	var h := hash([a.cell, t, layer])
	var s := Sprite2D.new()
	s.texture = T.tex
	s.region_enabled = true
	s.region_rect = Rect2(e.rect[0], e.rect[1], e.rect[2], e.rect[3])
	s.centered = false
	s.position = r.position
	if a.mount == "wall_r":
		s.flip_h = true
	if _B.get("bleach", false):
		s.material = _bleach_mat()
	if layer == "back":
		s.modulate = BACK_TINT.lerp(Color(0.35, 0.42, 0.58), float((h / 3) % 3) / 3.0)
	({"back": back, "small": small, "mid": mid, "big": big, "front": front}[layer] as Node2D).add_child(s)
	if e.glow and layer != "back":
		var l := PointLight2D.new()
		l.texture = world._light_tex
		l.color = Color(str(e.light))
		l.energy = 0.55
		l.texture_scale = 0.35 + 0.18 * float(e.size)
		l.position = Vector2(r.size.x * 0.5, r.size.y * 0.5)
		s.add_child(l)
	for cell in _cells_of(r, 3 if layer in ["mid", "big"] else 1):
		_occ[layer][cell] = true
		if layer in ["small", "mid", "big"]:
			_kind[cell] = t
	var c: Vector2i = a.cell
	var sup: Vector2i = c + {"floor": Vector2i.DOWN, "ceil": Vector2i.UP, "wall_l": Vector2i.RIGHT}.get(str(a.mount), Vector2i.LEFT)
	_last_t = t
	_last_col = int(e.col)
	var i := pieces.size()
	pieces.append({"node": s, "layer": layer, "rect": r, "type": t, "glow": e.glow, "mount": str(a.mount),
			"bleached": _B.get("bleach", false),
			"size": int(e.size), "cells": cells, "sup": sup, "dead": false, "under": a.under})
	for cell in cells:
		if not _at.has(cell):
			_at[cell] = []
		_at[cell].append(i)
	if not _sup.has(sup):
		_sup[sup] = []
	_sup[sup].append(i)
	if layer == "front":
		var b := int(floor(r.get_center().x / (TILE * BUCKET)))
		if not _fronts.has(b):
			_fronts[b] = []
		_fronts[b].append(i)


# ---------------------------------------------------------------- in play

static var _bleach: ShaderMaterial


static func _bleach_mat() -> ShaderMaterial:
	if _bleach == null:
		_bleach = ShaderMaterial.new()
		_bleach.shader = load("res://shaders/bleach.gdshader")
	return _bleach


## How much of piece i is really drawn inside cell (opaque pixels, sampled every 2 px): a hit
## only takes a piece the cell actually shows, not one whose box merely reaches over it.
func _cover(i: int, cell: Vector2i) -> int:
	var p: Dictionary = pieces[i]
	var s: Sprite2D = p.node
	if not is_instance_valid(s):
		return 0
	var t: String = p.type
	if not _imgs.has(t):
		var img: Image = _types[t].tex.get_image()
		if img.is_compressed():
			img.decompress()
		_imgs[t] = img
	var img: Image = _imgs[t]
	var rr: Rect2 = s.region_rect
	var n := 0
	for yy in range(0, TILE, 2):
		for xx in range(0, TILE, 2):
			var lx := int(cell.x * TILE + xx - s.position.x)
			var ly := int(cell.y * TILE + yy - s.position.y)
			if lx < 0 or ly < 0 or lx >= int(rr.size.x) or ly >= int(rr.size.y):
				continue
			if s.flip_h:
				lx = int(rr.size.x) - 1 - lx
			if img.get_pixel(int(rr.position.x) + lx, int(rr.position.y) + ly).a > 0.3:
				n += 1
	return n


func _best(cell: Vector2i) -> int:
	var best := -1
	var score := 0.0
	for i in _at.get(cell, []):
		var p: Dictionary = pieces[i]
		if p.dead:
			continue
		var n := _cover(i, cell)
		if n <= 0:
			continue
		var sc := float(n) * (0.4 if p.layer == "back" else 1.0) + (4 - BREAKABLE.find(p.layer)) * 0.01
		if sc > score:
			score = sc
			best = i
	return best


## Is there a standing coral piece drawn in this cell (one the diver can break)?
func has(cell: Vector2i) -> bool:
	return _best(cell) >= 0


## Any hit on the cell snaps the piece that shows most there (back pieces too): it drops coral
## (and biog when it glows) and is gone for good (no regrowth for now; future items may add it).
func hit(cell: Vector2i) -> bool:
	var best := _best(cell)
	if best < 0:
		return false
	var p: Dictionary = pieces[best]
	var at: Vector2 = (p.rect as Rect2).get_center()
	if not p.get("bleached", false):                   # dead (bleached) coral drops nothing
		world.spawn_drop(at, "coral", 2 if int(p.size) >= 3 else 1)
	if p.glow and not p.get("bleached", false):
		world.spawn_drop(at + Vector2(0, -2), "biog", 1)
	_broken[best] = true                               # gone for good (no regrowth for now)
	_kill(best)
	return true


## Something was built over these cells (a chest, furniture): pieces in them go for good.
func clear_cells(cells: Array) -> void:
	for c in cells:
		for i in _at.get(c, []):
			_kill(i)


## A block changed at c: pieces now inside a block, or whose support went, are gone for good.
func check(c: Vector2i) -> void:
	var S: Dictionary = world.solid
	if S.has(c):
		for i in _at.get(c, []):
			_kill(i)
	else:
		for i in _sup.get(c, []):
			_kill(i)


func _kill(i: int) -> void:
	var p: Dictionary = pieces[i]
	if p.dead:
		return
	p.dead = true
	if is_instance_valid(p.node):
		if p.node.visible:
			world.shatter_sprite(p.node)
		p.node.queue_free()


## Saved: the indices of pieces the diver broke (pieces are rebuilt from the seed each load, so
## their indices are stable; ones on edited cells are removed again by after_load).
func save() -> Array:
	return _broken.keys()


func after_load(edited: Dictionary, broken: Array) -> void:
	for c in edited:
		check(c)
	for v in broken:
		var i := int(v)
		if i >= 0 and i < pieces.size():
			_broken[i] = true
			var p: Dictionary = pieces[i]
			if not p.dead:
				p.dead = true
				if is_instance_valid(p.node):
					p.node.queue_free()


func _process(delta: float) -> void:
	if world == null or not is_instance_valid(world.player):
		return
	var pp: Vector2 = world.player.position
	var b := int(floor(pp.x / (TILE * BUCKET)))
	for k in [b - 1, b, b + 1]:                         # front pieces fade while the diver is behind them
		for i in _fronts.get(k, []):
			var p: Dictionary = pieces[i]
			if p.dead or not is_instance_valid(p.node):
				continue
			var behind: bool = (p.rect as Rect2).grow(3).has_point(pp)
			p.node.modulate.a = move_toward(p.node.modulate.a, FRONT_FADE if behind else 1.0, 0.1)
