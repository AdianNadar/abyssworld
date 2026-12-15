extends Node2D
## An Algae Vat's insides (farm.add_vat): a child of its frame sprite drawn behind it, so the
## liquid shows through the glass. Sprite pixel space = logical + 1 (the outline); the chamber
## is logical x 2..13, y 7..18. Filling: murky water rises with the kelp in it (kelp / FILL).
## Brewing: bright green rises from the bottom as the 6 minutes pass, with more and more green
## motes drifting up. The three lid lights are drawn by a second child in front of the frame:
## one per 2 minutes; when done all three pulse.

const FARM := preload("res://scripts/farm.gd")
const X0 := 3.0
const X1 := 15.0                     # chamber, sprite px (exclusive)
const Y0 := 8.0
const Y1 := 20.0
const WATER := Color(0.16, 0.36, 0.34)
const KELP := Color(0.18, 0.42, 0.16)
const GREEN := Color(0.3, 0.86, 0.26)
const MOTE := Color(0.72, 1.0, 0.55)
const LAMP_OFF := Color8(40, 70, 46)
const LAMP_ON := Color8(150, 255, 120)

var o: Dictionary
var _t := randf() * 10.0
var _motes: Array = []               # [x, y, speed, phase]
var _lamps: Node2D


func _ready() -> void:
	for i in 14:
		_motes.append([randf_range(X0, X1 - 1), randf_range(Y0, Y1), randf_range(1.5, 4.0), randf() * TAU])
	_lamps = Node2D.new()
	get_parent().add_child.call_deferred(_lamps)
	_lamps.draw.connect(_draw_lamps)


func _exit_tree() -> void:
	if is_instance_valid(_lamps):
		_lamps.queue_free()


func _process(delta: float) -> void:
	_t += delta
	var k := float(o.get("vat_k", 0)) / FARM.FILL
	var level := Y1 - (Y1 - Y0) * clampf(k, 0.0, 1.0)
	for m in _motes:
		m[1] -= m[2] * delta
		if m[1] < level:
			m[1] = Y1 - 0.5
			m[0] = randf_range(X0, X1 - 1)
	queue_redraw()
	if is_instance_valid(_lamps):
		_lamps.queue_redraw()


func _progress() -> float:
	return float(o.get("vat_t", 0.0)) / FARM.BREW if int(o.get("vat_k", 0)) >= FARM.FILL else 0.0


func _draw() -> void:
	var k := clampf(float(o.get("vat_k", 0)) / FARM.FILL, 0.0, 1.0)
	if k <= 0.0:
		return
	var level := roundf(Y1 - (Y1 - Y0) * k)
	draw_rect(Rect2(X0, level, X1 - X0, Y1 - level), WATER)
	var pr := _progress()
	var g := roundf((Y1 - Y0) * pr)                   # the green rises from the bottom
	if g > 0.0:
		draw_rect(Rect2(X0, Y1 - g, X1 - X0, g), GREEN.darkened(0.25 * (1.0 - pr)))
		draw_rect(Rect2(X0, Y1 - g, X1 - X0, 1), GREEN.lightened(0.3))
	for i in 4:                                       # kelp strands swaying in the water
		var x := X0 + 1.5 + i * 3.0
		var top := maxf(level + 1.0, Y1 - 3.0 - (i % 3) * 2.0 - k * 4.0)
		for y in range(int(top), int(Y1)):
			var sx := roundf(x + sin(_t * 1.3 + y * 0.6 + i) * 0.8)
			draw_rect(Rect2(sx, y, 1, 1), KELP.lerp(GREEN, pr * 0.6))
	draw_rect(Rect2(X0, level, X1 - X0, 1), WATER.lightened(0.35).lerp(GREEN.lightened(0.4), pr))   # surface
	var n := int(3 + 11 * pr) if pr > 0.0 else 3
	for i in n:                                       # motes drift up through the liquid
		var m: Array = _motes[i]
		var y := roundf(float(m[1]))
		if y < level + 1.0:
			continue
		var x := roundf(float(m[0]) + sin(_t * 2.0 + float(m[3])) * 0.7)
		draw_rect(Rect2(x, y, 1, 1), MOTE if pr > 0.0 else WATER.lightened(0.5))


func _draw_lamps() -> void:
	var t := float(o.get("vat_t", 0.0)) if int(o.get("vat_k", 0)) >= FARM.FILL else 0.0
	var done := t >= FARM.BREW
	var lit := mini(3, int(t / (FARM.BREW / 3.0)))
	for i in 3:
		var at := Vector2(3 + i * 5, 1)
		if i >= lit:
			continue                                      # the frame already shows it dark
		var c := LAMP_ON
		if done:
			c = LAMP_ON.lerp(Color(1, 1, 1), 0.35 * (0.5 + 0.5 * sin(_t * 5.0)))
			c.a = 0.65 + 0.35 * (0.5 + 0.5 * sin(_t * 5.0))
		_lamps.draw_rect(Rect2(at, Vector2(2, 2)), c)
		_lamps.draw_rect(Rect2(at, Vector2(1, 1)), Color(0.9, 1.0, 0.85, c.a))
		if done:                                          # a soft halo when it's ready
			_lamps.draw_rect(Rect2(at - Vector2(1, 1), Vector2(4, 4)), Color(0.6, 1.0, 0.5, 0.18 * c.a))
