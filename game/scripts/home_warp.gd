extends Node2D
## Home Pearl warp (world.go_home): for CHARGE s motes of sea-glass light spiral in round the
## diver and a glow swells, then a flash, and the diver is at the Tide Beacon inside an expanding
## ring of light and bubbles.

const CHARGE := 0.5
const ARRIVE := 0.6
const COL := Color(0.7, 1.0, 0.95)

var world: Node2D
var _t := 0.0
var _done := false
var _motes: Array = []          # {a, r, s}
var _light: PointLight2D


func setup(w: Node2D) -> void:
	world = w
	z_index = 5
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m
	for i in 18:
		_motes.append({"a": randf() * TAU, "r": randf_range(18.0, 34.0), "s": randf_range(4.0, 7.0)})
	_light = PointLight2D.new()
	_light.texture = w._light_tex
	_light.color = COL
	_light.energy = 0.0
	_light.texture_scale = 0.6
	add_child(_light)
	global_position = w.player.global_position


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(world.player):
		queue_free()
		return
	global_position = world.player.global_position
	if not _done:
		var k := clampf(_t / CHARGE, 0.0, 1.0)
		_light.energy = 0.4 + 1.4 * k
		for m in _motes:
			m.a += m.s * delta * (1.0 + 2.0 * k)
			m.r = lerpf(m.r, 3.0, delta * 3.5 * (0.5 + k))
		if _t >= CHARGE:
			_done = true
			_t = 0.0
			world.warp_home()
			global_position = world.player.global_position
			world.dust.puff(global_position, Vector2(0, -16), COL, 22)
	else:
		_light.energy = 1.8 * (1.0 - _t / ARRIVE)
		if _t >= ARRIVE:
			queue_free()
	queue_redraw()


func _draw() -> void:
	if not _done:
		var k := clampf(_t / CHARGE, 0.0, 1.0)
		draw_circle(Vector2.ZERO, 4.0 + 6.0 * k, Color(COL.r, COL.g, COL.b, 0.15 + 0.25 * k))
		for m in _motes:
			var p: Vector2 = Vector2(cos(m.a), sin(m.a)) * m.r
			var tail: Vector2 = Vector2(cos(m.a - 0.35), sin(m.a - 0.35)) * (m.r + 2.0)
			draw_line(tail, p, Color(COL.r, COL.g, COL.b, 0.7), 1.0)
			draw_rect(Rect2(p - Vector2.ONE * 0.5, Vector2.ONE), Color(1, 1, 1, 0.9))
	else:
		var k := clampf(_t / ARRIVE, 0.0, 1.0)
		var a := 1.0 - k
		draw_arc(Vector2.ZERO, 6.0 + 40.0 * k, 0.0, TAU, 32, Color(COL.r, COL.g, COL.b, a * 0.9), 2.0)
		draw_arc(Vector2.ZERO, 3.0 + 24.0 * k, 0.0, TAU, 24, Color(1, 1, 1, a * 0.6), 1.0)
		if k < 0.25:
			draw_circle(Vector2.ZERO, 10.0 * (1.0 - k * 4.0), Color(1, 1, 1, 0.6))
