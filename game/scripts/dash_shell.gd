extends Node2D
## Colossus's Helm: while you dash, a holographic turtle shell wraps round you (the helm's
## dash_guard takes that share off every hit during a dash, in Game.damage).

var player: Node2D
var _a := 0.0
var _t := 0.0


func setup(p: Node2D) -> void:
	player = p
	z_index = 7


func _process(delta: float) -> void:
	_t += delta
	_a = move_toward(_a, 1.0 if Game.dashing else 0.0, delta * 8.0)
	queue_redraw()


func _draw() -> void:
	if _a <= 0.0:
		return
	var c: Vector2 = player.global_position - global_position
	var a := _a * (0.8 + 0.2 * sin(_t * 25.0))
	draw_circle(c, 11.0, Color(0.3, 1.0, 0.6, 0.18 * a))
	draw_arc(c, 11.0, 0.0, TAU, 24, Color(0.6, 1.0, 0.8, 0.8 * a), 1.0)
	for i in 6:                                      # hexagonal scute pattern
		var ang := TAU * i / 6.0 + _t * 0.5
		draw_line(c + Vector2.from_angle(ang) * 4.0, c + Vector2.from_angle(ang) * 10.0, Color(0.6, 1.0, 0.8, 0.5 * a), 1.0)
	draw_arc(c, 4.0, 0.0, TAU, 6, Color(0.7, 1.0, 0.85, 0.6 * a), 1.0)
