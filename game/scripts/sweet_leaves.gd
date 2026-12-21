extends Node2D
## Sweet Leaves (pet, item `pet` "sweet_leaves"; 50% from the Reef Colossus): a reddish baby sea
## turtle in a black cap and little round glasses. It paddles along behind you (frames 0-3);
## when you stop near the seabed it settles on the floor beside you and sits there (frames 4-5)
## until you swim off. Made and freed by world._tick_pet.

var world: Node2D
var player: Node2D
var spr: Sprite2D
var vel := Vector2.ZERO
var _t := 0.0
var _still := 0.0
var _sit := false
const LEASH := 60.0


func setup(w: Node2D) -> void:
	world = w
	player = w.player
	position = player.global_position + Vector2(-14, -6)
	z_index = 4
	spr = Sprite2D.new()
	spr.texture = load("res://assets/creatures/sweet_leaves_pet.png")
	spr.hframes = 6
	spr.offset = Vector2(0, -6)
	add_child(spr)


func _floor_below(p: Vector2) -> float:
	for k in 4:
		var c := Vector2i(floori(p.x / 8.0), floori(p.y / 8.0) + k)
		if world.solid.has(c):
			return c.y * 8.0
	return -1.0


func _process(delta: float) -> void:
	_t += delta
	var pp: Vector2 = player.global_position
	var f := float(player.facing)
	var moving: bool = player.velocity.length() > 20.0
	_still = 0.0 if moving else _still + delta
	var fy := _floor_below(pp + Vector2(-f * 14.0, 0))
	if _sit and (moving or position.distance_to(pp) > LEASH):
		_sit = false
	if not _sit and _still > 1.0 and fy > 0.0:
		_sit = true
	var goal := pp + Vector2(-f * 14.0, -6.0 + sin(_t * 2.0) * 2.0)
	if _sit:
		goal = Vector2(pp.x - f * 14.0, fy)
	var to := goal - position
	vel = vel.lerp(to * (4.0 if _sit else 3.0), 1.0 - exp(-5.0 * delta))
	if to.length() > LEASH * 2.0:
		position = goal
		vel = Vector2.ZERO
	position += vel * delta
	if absf(vel.x) > 4.0:
		spr.flip_h = vel.x < 0.0
	if _sit and to.length() < 2.0:
		spr.frame = 4 + int(_t * 1.5) % 2
		spr.flip_h = (pp.x - position.x) < 0.0
	else:
		spr.frame = int(_t * (6.0 if vel.length() > 30.0 else 3.0)) % 4
