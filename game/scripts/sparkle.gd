extends Node2D
## Subtle glints on treasure (world.sparkle, child of the world): ore blocks with an open side (iron,
## gold, sulphur), julium clusters, resonant crystals and chests now and then flash a tiny four-point
## star that swells and fades. Additive and unshaded, so glints show in the dark too. The view is
## rescanned every SCAN_EVERY s; each source rolls RATE glints a second, at most MAX_GLINTS live.

const SCAN_EVERY := 0.5
const RATE := 0.22             # glints per second per ore cell
const SPRITE_RATE := 0.5       # per chest / crystal / julium cluster
const LIFE := 0.55
const MAX_GLINTS := 40
var ORE := {}
var world
var _scan_t := 0.0
var cells: Array = []          # [cell, colour]
var sprites: Array = []        # [Sprite2D, colour]
var glints: Array = []         # [pos, colour, age, size]
var _rng := RandomNumberGenerator.new()
var _drawn := false

const CHEST_COL := Color(1.0, 0.92, 0.6)
const CRYSTAL_COL := Color(0.75, 0.9, 1.0)
const JULIUM_COL := Color(0.8, 0.6, 1.0)


func setup(w) -> void:
	world = w
	ORE = {w.Mat.IRON: Color(1.0, 0.85, 0.75), w.Mat.GOLD: Color(1.0, 0.92, 0.45), w.Mat.SULPHUR: Color(1.0, 1.0, 0.6)}
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED      # lifted above the darkness: glints show in the dark
	material = m
	_rng.randomize()


func _process(delta: float) -> void:
	_scan_t -= delta
	if _scan_t <= 0.0:
		_scan_t = SCAN_EVERY
		_scan()
	for i in range(glints.size() - 1, -1, -1):
		glints[i][2] += delta
		if glints[i][2] >= LIFE:
			glints.remove_at(i)
	if glints.size() < MAX_GLINTS:
		var T: float = world.TILE
		for e in cells:
			if _rng.randf() < RATE * delta:
				var p := Vector2(e[0]) * T + Vector2(_rng.randf_range(1, T - 1), _rng.randf_range(1, T - 1))
				glints.append([p, e[1], 0.0, _rng.randf_range(1.5, 2.5)])
		for e in sprites:
			var s = e[0]
			if is_instance_valid(s) and s.is_visible_in_tree() and _rng.randf() < SPRITE_RATE * delta:
				var r := _rect(s)
				if r.size.x > 0:
					var p := r.position + Vector2(_rng.randf() * r.size.x, _rng.randf() * r.size.y * 0.8)
					glints.append([p, e[1], 0.0, _rng.randf_range(2.0, 3.0)])
	if not glints.is_empty() or _drawn:
		queue_redraw()
	_drawn = not glints.is_empty()


## A sprite's drawn box in world space.
func _rect(s: Sprite2D) -> Rect2:
	if s.texture == null:
		return Rect2()
	var fw := float(s.texture.get_width()) / maxi(1, s.hframes)
	var fh := float(s.texture.get_height()) / maxi(1, s.vframes)
	var pos := s.offset - (Vector2(fw, fh) * 0.5 if s.centered else Vector2.ZERO)
	var gt := s.get_global_transform()
	return Rect2(gt * pos, Vector2(fw, fh) * gt.get_scale().abs())


func _scan() -> void:
	cells.clear()
	sprites.clear()
	var v: Rect2 = world.view_rect().grow(8.0)
	var T: int = world.TILE
	var x0 := int(floor(v.position.x / T))
	var y0 := int(floor(v.position.y / T))
	var x1 := int(ceil(v.end.x / T))
	var y1 := int(ceil(v.end.y / T))
	var seen := {}
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var c := Vector2i(x, y)
			var m = world.solid.get(c)
			if m != null and ORE.has(int(m)) and _open_side(c):
				cells.append([c, ORE[int(m)]])
			if world.objects.has(c):
				var o: Dictionary = world.objects[c]
				var sp = o.get("sprite")
				if sp is Sprite2D and not seen.has(sp):
					if o.has("storage"):
						seen[sp] = true
						sprites.append([sp, CHEST_COL])
					elif o.get("resonant", false) or o.get("id", "") == "resonant_crystal":
						seen[sp] = true
						sprites.append([sp, CRYSTAL_COL])
			if world.deco.has(c):
				for n in world.deco[c]:
					if is_instance_valid(n) and n is Sprite2D and str(n.get_meta("dkind", "")) == "julium" and not seen.has(n):
						seen[n] = true
						sprites.append([n, JULIUM_COL])


func _open_side(c: Vector2i) -> bool:
	for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if not world.solid.has(c + d):
			return true
	return false


func _draw() -> void:
	for g in glints:
		var t: float = g[2] / LIFE
		var k := sin(t * PI)                       # swell then fade
		var p: Vector2 = g[0].floor() + Vector2(0.5, 0.5)
		var col: Color = g[1]
		var r: float = g[3] * k
		draw_rect(Rect2(p - Vector2(0.5, 0.5), Vector2.ONE), Color(col, 0.9 * k))
		if r >= 1.0:
			draw_line(p - Vector2(r, 0), p + Vector2(r, 0), Color(col, 0.45 * k), 1.0)
			draw_line(p - Vector2(0, r), p + Vector2(0, r), Color(col, 0.45 * k), 1.0)
