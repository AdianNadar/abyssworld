extends Node2D
## Steam jets (Sea Jetpack thrust + Pressure Jet blasts): made by player.gd, top_level, drawn above
## the world. `stream(from, dir, k)` each frame while thrusting: twin nozzle cones with a white-hot
## core plus billowing steam puffs that drift, grow and fade; `burst(from, dir)` throws one big blast.
## Puffs are drawn as stacked pixel discs (rounded positions / radii) so they stay crisp.

var _puffs: Array = []                 # {p, v, t, life, r}
var _cones: Array = []                 # [from, dir, k] this frame
var _t := 0.0
const MAX := 140


func _ready() -> void:
	top_level = true
	z_index = 9


func stream(from: Vector2, dir: Vector2, k: float) -> void:
	_cones.append([from, dir, k])
	var n := 1 + int(k * 2.0)
	for i in n:
		_add(from + dir * randf_range(2, 6), dir.rotated(randf_range(-0.25, 0.25)) * randf_range(70, 130) * (0.5 + k),
				randf_range(0.35, 0.7), randf_range(1.0, 2.0))


func burst(from: Vector2, dir: Vector2) -> void:
	for i in 26:
		_add(from + dir * randf_range(2, 10), dir.rotated(randf_range(-0.45, 0.45)) * randf_range(90, 260),
				randf_range(0.4, 0.9), randf_range(1.5, 3.0))
	_cones.append([from, dir, 1.6])


func _add(p: Vector2, v: Vector2, life: float, r: float) -> void:
	if _puffs.size() >= MAX:
		_puffs.pop_front()
	_puffs.append({"p": p, "v": v, "t": 0.0, "life": life, "r": r})


func _process(delta: float) -> void:
	_t += delta
	for q in _puffs:
		q.t += delta
		q.p += q.v * delta
		q.v *= exp(-4.0 * delta)                    # water drag
		q.v.y -= 25.0 * delta                       # steam rises
	_puffs = _puffs.filter(func(q): return q.t < q.life)
	queue_redraw()


func _draw() -> void:
	for q in _puffs:                                # billows: a pale rim disc under a white body
		var k: float = q.t / q.life
		var r := roundf(q.r * (1.0 + k * 2.2))
		var a := (1.0 - k) * 0.85
		var p: Vector2 = (q.p as Vector2).round()
		draw_circle(p, r + 1.0, Color(0.55, 0.8, 0.95, a * 0.5))
		draw_circle(p, r, Color(0.92, 0.97, 1.0, a))
		if r >= 2.0:
			draw_circle(p + Vector2(-1, -1), roundf(r * 0.5), Color(1, 1, 1, a))
	for c in _cones:                                # the nozzle cones: blue sheath, white-hot core, flicker
		var from: Vector2 = c[0]
		var d: Vector2 = c[1]
		var k: float = c[2]
		var n := d.orthogonal()
		var L := (8.0 + 6.0 * sin(_t * 47.0)) * k + 4.0
		for s in [-1.5, 1.5]:
			var o: Vector2 = (from + n * s).round()
			draw_colored_polygon(PackedVector2Array([o + n * 1.8, o + d * L, o - n * 1.8]), Color(0.5, 0.85, 1.0, 0.75))
			draw_colored_polygon(PackedVector2Array([o + n * 0.9, o + d * L * 0.6, o - n * 0.9]), Color(1, 1, 1, 0.95))
	_cones.clear()
