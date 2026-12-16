extends Node2D
## Explosion visual. Fire: a white-orange flash ring that grows and fades. Smoke (Sulphur
## Screen): a big black cloud of puffs that swells, drifts up and thins out.

var radius := 20.0
var smoke := false
var t := 0.0
var life := 0.5
var _puffs: Array = []          # [offset, r, drift]
var col := Color(1.0, 0.55, 0.15)


var ink := false                # Inkscreen: a plum-black ink cloud instead of sulphur smoke


## linger: how much longer the smoke hangs (Inkscreen 2x).
func setup(r: float, is_smoke: bool, c := Color(1.0, 0.55, 0.15), linger := 1.0, is_ink := false) -> void:
	radius = r
	col = c
	smoke = is_smoke
	ink = is_ink
	z_index = 3
	life = 2.6 * linger if smoke else 0.45
	if not smoke:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m
	if smoke:
		for i in (28 if r > 40.0 else 16):
			var a := randf() * TAU
			var d := sqrt(randf()) * r * 0.75
			_puffs.append([Vector2(cos(a), sin(a)) * d, randf_range(r * 0.3, r * 0.55), Vector2(randf_range(-6, 6), randf_range(-10, -3))])


func _process(delta: float) -> void:
	t += delta
	if t >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := t / life
	if smoke:
		var grow := 0.6 + 0.5 * ease(k, 0.3)
		var a := 0.85 * (1.0 - k) if k > 0.35 else 0.85
		for p in _puffs:
			var c: Vector2 = p[0] * grow + p[2] * t
			draw_circle(c, p[1] * grow, Color(0.09, 0.03, 0.08, a) if ink else Color(0.05, 0.05, 0.07, a))
			draw_circle(c + Vector2(-1, -1), p[1] * grow * 0.6, Color(0.24, 0.08, 0.18, a * 0.6) if ink else Color(0.14, 0.13, 0.16, a * 0.6))
		return
	var r := radius * (0.35 + 0.65 * ease(k, 0.4))
	draw_circle(Vector2.ZERO, r, Color(col, 0.55 * (1.0 - k)))
	draw_circle(Vector2.ZERO, r * 0.6, Color(col.lerp(Color.WHITE, 0.6), 0.7 * (1.0 - k)))
	draw_arc(Vector2.ZERO, r, 0, TAU, 24, Color(1, 0.95, 0.8, 0.9 * (1.0 - k)), 1.0)
