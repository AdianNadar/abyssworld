extends Sprite2D
## Floating wreck debris (planks, barrels, crates, rope, bones): bobs, drifts on a slow
## current, turns over and over, and gets shoved aside when the player swims through it.

var world: Node2D
var vel := Vector2.ZERO
var spin := 0.0
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _home_y := 0.0
var _half := Vector2(3, 3)


func setup(w: Node2D, p: Vector2, seed_: int, front: bool) -> void:
	world = w
	add_to_group("drifters")
	_rng.seed = seed_
	position = p
	_home_y = p.y
	_t = _rng.randf() * 20.0
	rotation = _rng.randf() * TAU
	spin = _rng.randf_range(-0.35, 0.35)
	vel = Vector2(_rng.randf_range(-3.0, 3.0), 0)
	if texture:
		_half = Vector2(minf(texture.get_width(), 10.0), minf(texture.get_height(), 10.0)) * 0.3
	if front:
		modulate = Color(0.55, 0.6, 0.66)                 # nearer the camera: darker, silhouetted
		z_index = 2
	else:
		modulate = Color(0.85, 0.88, 0.9)


func _process(delta: float) -> void:
	_t += delta
	if not world._in_view(position, 64.0):              # off screen: just bob in place (perf)
		return
	var p: Node2D = world.player
	var d := position - p.global_position
	if d.length() < 14.0:                                # nudged by the swimmer
		vel += d.normalized() * p.velocity.length() * 0.9 * delta + d.normalized() * 6.0 * delta
		spin += (p.velocity.x * 0.004) * delta * 10.0
	var current := Vector2(sin(_t * 0.07 + _home_y) * 3.0, sin(_t * 0.6) * 1.2 + (_home_y - position.y) * 0.03)
	vel = vel.move_toward(current, 4.0 * delta)
	spin = move_toward(spin, signf(spin) * 0.15, 0.2 * delta)
	var r: Array = world.slide_move(position, vel, _half, delta)
	position = r[0]
	vel = r[1]
	rotation += spin * delta
	position.x = clampf(position.x, 8.0, world.W * world.TILE - 8.0)


var _hit_cd := 0.0


## Hit by a weapon or tool: knocked spinning, and half the time a bit of wood breaks off.
func hit(dir: Vector2) -> void:
	if Time.get_ticks_msec() / 1000.0 < _hit_cd:
		return
	_hit_cd = Time.get_ticks_msec() / 1000.0 + 0.3
	vel += dir.normalized() * 40.0
	spin += randf_range(-2.0, 2.0)
	world.dust.puff(position, Vector2(0, -4), Color(0.55, 0.42, 0.3), 3)
	if randf() < 0.5:
		world.spawn_drop(position, "wood", 1)
