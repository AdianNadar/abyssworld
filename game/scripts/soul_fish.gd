extends Sprite2D
## Book of Souls projectile: a ghost fish that fades in from nothing beside the player, then
## hunts the closest living thing with strong homing and bursts in pale light when it hits.
## With nothing to hunt it shoots off in a random direction and curves away.

var world: Node2D
var dmg := 50.0
var vel := Vector2.ZERO
var t := 0.0
var target: Node2D = null
var curve := 0.0
var frames := 1
const FADE := 0.25
const SPEED := 210.0
const SEEK := 280.0          # how far it looks for prey
const LIFE := 3.0


func setup(w: Node2D, pos: Vector2, damage: float) -> void:
	world = w
	dmg = damage
	position = pos
	var d: Dictionary = Game.creatures.get("ghostfish", {})
	if d.has("tex"):
		texture = d.tex
		frames = int(d.get("frames", 1))
		hframes = frames
	vel = Vector2.RIGHT.rotated(randf() * TAU) * 25.0
	curve = randf_range(-2.6, 2.6)
	modulate = Color(0.85, 1.0, 1.0, 0.0)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m
	z_index = 3


func _closest() -> Node2D:
	var best: Node2D = null
	var bd := SEEK
	for c in get_tree().get_nodes_in_group("creatures"):
		if c.is_in_group("npcs"):
			continue                                     # never homes in on the merfolk boy
		var d: float = c.global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = c
	return best


func _physics_process(delta: float) -> void:
	t += delta
	modulate.a = clampf(t / FADE, 0.0, 1.0) * 0.9 * clampf((LIFE - t) / 0.4, 0.0, 1.0)
	frame = int(t * 10.0) % maxi(1, frames)
	if t < FADE:                                     # materialising beside you
		position += vel * delta
		return
	if target == null or not is_instance_valid(target) or not target.is_in_group("creatures"):
		target = _closest()
	if target:
		var want := (target.global_position - global_position).normalized() * SPEED
		vel = vel.lerp(want, 1.0 - exp(-9.0 * delta))         # strong homing
	else:
		if vel.length() < 60.0:
			vel = vel.normalized() * 60.0
		vel = vel.rotated(curve * delta) * (1.0 + delta * 1.5)
		vel = vel.limit_length(SPEED)
	position += vel * delta
	flip_h = vel.x < 0.0
	rotation = atan2(vel.y, absf(vel.x)) * (-1.0 if flip_h else 1.0) * 0.6
	if world.solid.has(Vector2i((position / 8.0).floor())):
		_burst(false)
		return
	for c in get_tree().get_nodes_in_group("creatures"):
		var rr := 7.0
		if c.has_method("hit_radius"):
			rr = c.hit_radius()
		if c.global_position.distance_to(global_position) < rr + 3.0:
			c.hurt(dmg * Game.damage_mult(), global_position, 60.0)
			_burst(true)
			return
	if t >= LIFE:
		queue_free()


func _burst(big: bool) -> void:
	var fx := Node2D.new()
	fx.set_script(preload("res://scripts/blast.gd"))
	fx.position = global_position
	world.add_child(fx)
	fx.setup(12.0 if big else 6.0, false, Color(0.85, 1.0, 1.0))
	world.dust.puff(global_position, Vector2(0, -6), Color(0.9, 1.0, 1.0), 8 if big else 3)
	queue_free()
