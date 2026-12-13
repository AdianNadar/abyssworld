extends Sprite2D
## Death remains: a corpse, skeleton or bone/gore bit that drifts, slowly spins, sinks
## through the water, settles on the seabed and fades out.

var vel := Vector2.ZERO
var spin := 0.0
var life := 6.0
var sink := 10.0
var world: Node2D
var _t := 0.0
var _rest := false


func setup(w: Node2D, v: Vector2, s: float, l: float, sink_speed: float) -> void:
	world = w
	vel = v
	spin = s
	life = l
	sink = sink_speed


func _process(delta: float) -> void:
	_t += delta
	if not _rest:
		vel = vel.move_toward(Vector2(0, sink), 50.0 * delta)
		var next := position + vel * delta
		if world.solid_at(next + Vector2(0, 2)) >= 0:
			_rest = true
			spin = 0.0
		else:
			position = next
		rotation += spin * delta
		spin = move_toward(spin, 0.0, 1.5 * delta)
	modulate.a = clampf((life - _t) / 1.5, 0.0, 1.0)
	if _t >= life:
		queue_free()
