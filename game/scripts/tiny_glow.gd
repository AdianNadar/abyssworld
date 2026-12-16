extends Node2D
## Tiny Glow (accessory, item `pet`): a little purple fae-light that keeps you company. It
## drifts to curious spots round you (a rock face, a plant, a creature, just ahead of you),
## hovers there bobbing, then flits off to the next; it never strays far and catches up fast.
## A soft purple PointLight2D lights the water wherever it is. Made and freed by
## world._tick_pet; it ignores terrain (it's a light, not a fish).

var world: Node2D
var player: Node2D
var light: PointLight2D
var vel := Vector2.ZERO
var _goal := Vector2.ZERO
var _wait := 0.0
var _t := 0.0
var _trail: Array = []
var _rng := RandomNumberGenerator.new()
const LEASH := 70.0


func setup(w: Node2D) -> void:
	world = w
	player = w.player
	_rng.randomize()
	position = player.global_position + Vector2(-10, -12)
	_goal = position
	z_index = 4
	light = PointLight2D.new()
	light.texture = w._light_tex
	light.color = Color(0.72, 0.5, 1.0)
	light.energy = 0.9
	light.texture_scale = 1.4                       # lights ~11 tiles round it
	add_child(light)


## Somewhere interesting near the player: a creature, a solid edge, or just ahead.
func _pick() -> Vector2:
	var pp: Vector2 = player.global_position
	var r := _rng.randf()
	if r < 0.3:
		for c in Game.live_creatures():
			if c.visible and c.global_position.distance_to(pp) < 60.0:
				return c.global_position + Vector2(_rng.randf_range(-8, 8), -10)
	if r < 0.65:
		for i in 10:                                     # a rock face: hover just off it
			var a := _rng.randf() * TAU
			var hit: Vector2 = world.clip_to_solid(pp, pp + Vector2.from_angle(a) * 56.0)
			if hit.distance_to(pp) < 54.0:
				return hit - Vector2.from_angle(a) * 6.0
	return pp + Vector2(player.facing * _rng.randf_range(10, 30), _rng.randf_range(-24, 4))


func _process(delta: float) -> void:
	_t += delta
	_wait -= delta
	var pp: Vector2 = player.global_position
	if _wait <= 0.0 or _goal.distance_to(pp) > LEASH:
		_goal = _pick()
		_wait = _rng.randf_range(1.2, 3.2)
	var far := position.distance_to(pp) > LEASH
	var want := (_goal - position) * 3.0
	want += Vector2(sin(_t * 2.3), cos(_t * 3.1)) * 10.0     # flitting, never still
	vel = vel.move_toward(want.limit_length(160.0 if far else 70.0), 260.0 * delta)
	position += vel * delta
	_trail.push_front(position)
	if _trail.size() > 7:
		_trail.pop_back()
	light.energy = 0.8 + 0.2 * sin(_t * 4.0)
	queue_redraw()


func _draw() -> void:
	for i in range(1, _trail.size()):                         # a fading sparkle trail
		var p: Vector2 = (_trail[i] - global_position).round()
		draw_rect(Rect2(p, Vector2.ONE), Color(0.8, 0.6, 1.0, 0.5 * (1.0 - float(i) / _trail.size())))
	var flap := 1.0 if fmod(_t * 8.0, 2.0) < 1.0 else 0.0     # tiny wings
	for s in [-1.0, 1.0]:
		draw_rect(Rect2(Vector2(s * (2.0 + flap) - (1.0 if s < 0.0 else 0.0), -2.0 - flap), Vector2(1, 2)), Color(0.9, 0.85, 1.0, 0.7))
	draw_circle(Vector2.ZERO, 2.4, Color(0.55, 0.3, 0.9, 0.7))
	draw_rect(Rect2(-1, -1, 2, 2), Color(0.85, 0.7, 1.0))
	draw_rect(Rect2(-1, -1, 1, 1), Color(1, 1, 1))
