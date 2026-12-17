extends Node2D
## Burst Statue resonance (world.tap_burst): for `wind` s the crystal hums - pink rings pulse
## out of it faster and faster, its light swells and sparks are drawn in - then a white flash
## and `done` is called (world._burst_launch flings the diver).

const COL := Color(0.95, 0.55, 0.85)

var world: Node2D
var wind := 0.5
var done: Callable
var _t := 0.0
var _fired := false
var _light: PointLight2D


func setup(w: Node2D, at: Vector2, wind_s: float, cb: Callable) -> void:
	world = w
	global_position = at
	wind = wind_s
	done = cb
	z_index = 4
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m
	_light = PointLight2D.new()
	_light.texture = w._light_tex
	_light.color = COL
	_light.texture_scale = 0.5
	_light.energy = 0.3
	add_child(_light)


func _process(delta: float) -> void:
	_t += delta
	if not _fired:
		var k := clampf(_t / wind, 0.0, 1.0)
		_light.energy = 0.3 + 1.6 * k
		if randf() < delta * 30.0:
			var a := randf() * TAU
			world.dust.puff(global_position + Vector2(cos(a), sin(a)) * 18.0, -Vector2(cos(a), sin(a)) * 40.0, COL, 1)
		if _t >= wind:
			_fired = true
			_t = 0.0
			done.call()
	else:
		_light.energy = 2.0 * (1.0 - _t / 0.4)
		if _t >= 0.4:
			queue_free()
	queue_redraw()


func _draw() -> void:
	if not _fired:
		var k := clampf(_t / wind, 0.0, 1.0)
		for i in 3:                                   # rings pulsing out, quicker as it charges
			var ph := fmod(_t * (3.0 + 6.0 * k) + i / 3.0, 1.0)
			draw_arc(Vector2.ZERO, 3.0 + ph * 16.0, 0.0, TAU, 20, Color(COL.r, COL.g, COL.b, (1.0 - ph) * (0.4 + 0.5 * k)), 1.0)
		draw_circle(Vector2.ZERO, 2.0 + 3.0 * k, Color(1, 0.9, 1, 0.3 + 0.4 * k))
	else:
		var k := clampf(_t / 0.4, 0.0, 1.0)
		draw_arc(Vector2.ZERO, 6.0 + 40.0 * k, 0.0, TAU, 32, Color(COL.r, COL.g, COL.b, 1.0 - k), 2.0)
		if k < 0.3:
			draw_circle(Vector2.ZERO, 12.0 * (1.0 - k / 0.3), Color(1, 1, 1, 0.7))
