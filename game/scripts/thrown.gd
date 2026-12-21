extends Sprite2D
## A thrown Sulphur Screen: arcs toward where it was aimed (slowed by the water), bursts
## into a black cloud after its fuse, or as soon as it touches a creature or the ground.

var world: Node2D
var vel := Vector2.ZERO
var fuse := 1.0
var dmg := 20.0
var spear := false             # Iron Spear: fast shallow arc, hits one creature, sticks in walls
var _stuck := -1.0
var radius := 28.0             # the cloud (item `radius`; Inkscreen 56)
var linger := 1.0              # how long the cloud hangs, x (item `linger`; Inkscreen 2)
var ink := false               # Inkscreen: a cloud of octopus ink, not sulphur smoke
var chum := false              # Fish Food: bursts into a chum cloud (world.chum_cloud), no damage


func setup(w: Node2D, def: Dictionary, from: Vector2, to: Vector2) -> void:
	world = w
	texture = def.world_tex
	position = from
	fuse = float(def.get("fuse", 1.0))
	dmg = float(def.get("damage", 20))
	radius = float(def.get("radius", 28.0))
	linger = float(def.get("linger", 1.0))
	ink = def.get("id", "") == "inkscreen"
	chum = def.get("kind", "") == "chum"
	var d := (to - from)
	vel = d.normalized() * clampf(d.length() * 2.2, 90.0, 190.0) + Vector2(0, -20)
	z_index = 2
	spear = def.get("kind", "") == "spear"
	if spear:
		vel = d.normalized() * float(def.get("speed", 330))
		rotation = vel.angle() + PI / 4.0


func _physics_process(delta: float) -> void:
	if spear:
		_spear(delta)
		return
	fuse -= delta
	vel.y += 110.0 * delta                      # sinks as it goes
	vel = vel.move_toward(Vector2.ZERO, 40.0 * delta)
	var nxt := position + vel * delta
	rotation += vel.x * delta * 0.05
	var hit: bool = world.solid.has(Vector2i((nxt / 8.0).floor()))
	if not hit and not chum:
		for c in world.targets():
			if world.hit_body(c, position, nxt, 2.0) and world.hits_open(position, c):
				hit = true
				break
	if hit or fuse <= 0.0:
		if chum:
			world.chum_cloud(position)
			queue_free()
			return
		world.explode(position, radius, dmg, true, 0.0, linger, ink)
		queue_free()
		return
	position = nxt


func _spear(delta: float) -> void:
	if _stuck >= 0.0:                            # stuck in a wall: fades away
		_stuck += delta
		modulate.a = 1.0 - _stuck
		if _stuck >= 1.0:
			queue_free()
		return
	vel.y += 70.0 * delta
	var nxt := position + vel * delta
	rotation = vel.angle() + PI / 4.0
	if world.solid.has(Vector2i((nxt / 8.0).floor())):
		_stuck = 0.0
		return
	for c in world.targets():
		if world.hit_body(c, position, nxt, 2.0) and world.hits_open(position, c):
			c.hurt(dmg * Game.damage_mult() * randf_range(0.9, 1.1), position, 110.0)
			world.dust.puff(nxt, Vector2.ZERO, Color(0.9, 0.3, 0.3), 4)
			queue_free()
			return
	for sc in world.fish_root.get_children():
		if sc.has_method("hit_segment"):
			sc.hit_segment(position, nxt, dmg)
	position = nxt
	if position.distance_to(world.player.global_position) > 600.0:
		queue_free()
