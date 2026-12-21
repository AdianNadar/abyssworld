extends Node2D
## A ring of sound / water spreading out and fading (world.ripple): the Sunken Bell's ring.

var r0 := 4.0
var r1 := 40.0
var life := 0.9
var col := Color(1, 0.92, 0.6, 0.5)
var delay := 0.0
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	if _t >= delay + life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if _t < delay:
		return
	var k := (_t - delay) / life
	draw_arc(Vector2.ZERO, lerpf(r0, r1, k), 0.0, TAU, 40, Color(col.r, col.g, col.b, col.a * (1.0 - k)), 2.0)
