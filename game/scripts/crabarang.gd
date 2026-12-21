extends Sprite2D
## Crabarang (weapon style "boomerang"): thrown toward the cursor, it spins out up to `range` px
## (slowing near the end) or until it strikes a wall or an enemy, then whirls back to the player's
## hand, speeding up, and is caught. No piercing: it hits one target on the way out and turns back
## there; the return trip deals no damage. One in the air at a time; interact.gd waits CATCH_WAIT
## (0.5 s) after the catch before the next throw. Looks: a coral whoosh ring (art/items/sword_fx.py
## `rang_whirl`, additive, its own unrotated node) spins round it; a strike bursts (interact.thrust_fx).

var world: Node2D
var player: Node2D
var dmg := 30.0
var knock := 90.0
var speed := 300.0
var reach := 150.0
var state := "out"
var vel := Vector2.ZERO
var _from := Vector2.ZERO
var _hits := {}
var _t := 0.0
const SPIN := 22.0                  # radians a second
const CATCH := 10.0                 # px: back in the hand
const MAX_LIFE := 6.0
const WHIRL_FRAMES := 4
const WHIRL_FPS := 28.0
const WHIRL_COL := Color(1.0, 0.62, 0.45)

var _def: Dictionary
var _whirl: Sprite2D


func setup(w: Node2D, def: Dictionary, from: Vector2, to: Vector2) -> void:
	world = w
	player = w.player
	texture = def.world_tex
	position = from
	_from = from
	z_index = 4
	dmg = float(def.damage) * Game.damage_mult()
	knock = float(def.get("knockback", 90))
	speed = float(def.get("speed", 300))
	reach = float(def.get("range", 150))
	var dir := (to - from).normalized() if to != from else Vector2(player.facing, 0)
	vel = dir * speed
	_def = def
	_whirl = Sprite2D.new()
	_whirl.texture = load("res://assets/items/rang_whirl.png")
	_whirl.hframes = WHIRL_FRAMES
	_whirl.top_level = true
	_whirl.z_index = 3
	_whirl.modulate = WHIRL_COL
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_whirl.material = m
	_whirl.flip_h = vel.x < 0.0                  # spins the way it is thrown
	_whirl.global_position = from
	add_child(_whirl)


func _physics_process(delta: float) -> void:
	_t += delta
	rotation += SPIN * delta * (1.0 if vel.x >= 0.0 else -1.0)
	var nxt := position + vel * delta
	if state == "out":
		var gone := _from.distance_to(nxt)
		if gone > reach * 0.7:                               # eases off toward the end of the throw
			vel *= exp(-3.0 * delta)
		var stop: Vector2 = world.clip_to_solid(position, nxt)
		if stop.distance_to(nxt) > 0.5:                      # struck a wall: back it comes
			world.dust.puff(stop, Vector2.ZERO, Color(0.8, 0.7, 0.6), 3)
			nxt = stop
			_turn()
		elif gone >= reach or vel.length() < speed * 0.35:
			_turn()
	else:
		var to: Vector2 = player.global_position - position
		var sp := minf(speed * 1.3, vel.length() + speed * 2.5 * delta)
		vel = to.normalized() * sp                           # homes on the hand (passes through rock)
		if to.length() < CATCH or _t > MAX_LIFE:
			queue_free()
			return
	if state == "out":
		_strike(position, nxt)
	position = nxt
	_whirl.global_position = position.round()
	_whirl.frame = int(_t * WHIRL_FPS) % WHIRL_FRAMES
	_whirl.modulate.a = 0.9 if state == "out" else 0.55
	if randf() < 0.4:
		world.dust.puff(position, -vel * 0.05, Color(0.95, 0.55, 0.45), 1)


func _turn() -> void:
	state = "back"
	vel = vel.normalized() * speed * 0.3


func _strike(a: Vector2, b: Vector2) -> void:
	for c in world.targets():
		if not is_instance_valid(c) or _hits.has(c):
			continue
		if world.hit_body(c, a, b, 5.0) and world.hits_open(b, c):
			_hits[c] = true
			c.hurt(dmg * randf_range(0.9, 1.1), b - vel.normalized() * 8.0, knock)
			world.dust.puff(b, Vector2.ZERO, Color(0.9, 0.3, 0.3), 4)
			world.interact.thrust_fx(_def, b, vel.normalized())
			_turn()                                          # one hit, then home it comes
			return
	for sc in world.fish_root.get_children():
		if sc.has_method("hit_segment"):
			sc.hit_segment(a, b, dmg)
