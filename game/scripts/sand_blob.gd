extends Sprite2D
## Sand Launcher shot: a big blob of sand (14 px) fired toward the cursor. It sags a little as it
## flies and bursts on the first creature or block it touches (or after 1.6 s): `damage` to
## every creature within `blast` px (never the player), with a spray of sand.

var world: Node2D
var vel := Vector2.ZERO
var dmg := 15.0
var blast := 20.0
var life := 1.6
var spin := 0.0


func setup(w: Node2D, def: Dictionary, from: Vector2, to: Vector2) -> void:
	world = w
	texture = load("res://assets/fx/sand_blob.png")
	position = from
	z_index = 3
	dmg = float(def.damage) * Game.damage_mult()
	blast = float(def.get("blast", 20))
	var dir := (to - from).normalized() if to != from else Vector2.RIGHT
	vel = dir * float(def.get("speed", 240))
	spin = randf_range(-8.0, 8.0)


func _physics_process(delta: float) -> void:
	life -= delta
	vel.y += 140.0 * delta
	vel *= exp(-0.4 * delta)
	position += vel * delta
	rotation += spin * delta
	if randf() < 0.8:                                          # a trail of sand
		world.dust.puff(position + Vector2(randf_range(-4, 4), randf_range(-4, 4)), -vel * 0.08, Color(0.85, 0.74, 0.5), 1)
	var hit: bool = life <= 0.0 or world.solid.has(Vector2i((position / world.TILE).floor()))
	if not hit:
		for c in get_tree().get_nodes_in_group("creatures"):
			var r := 7.0
			if c.has_method("hit_radius"):
				r = c.hit_radius()
			if c.has_method("hit_test"):
				if c.hit_test(position - vel * delta, position):
					hit = true
					break
			elif (c as Node2D).global_position.distance_to(position) < r + 7.0:
				hit = true
				break
	if hit:
		_burst()


func _burst() -> void:
	for c in get_tree().get_nodes_in_group("creatures"):
		var r := 7.0
		if c.has_method("hit_radius"):
			r = c.hit_radius()
		if (c as Node2D).global_position.distance_to(position) < blast + r * 0.5:
			c.hurt(dmg * randf_range(0.9, 1.1), position, 90.0)
	for sc in world.fish_root.get_children():
		if sc.has_method("hit_segment"):
			sc.hit_segment(position - Vector2(blast, 0), position + Vector2(blast, 0), dmg)
	for k in 22:
		world.dust.puff(position, Vector2.from_angle(randf() * TAU) * randf_range(10, 60), Color(0.88, 0.76, 0.5), 2)
	world.dust.puff(position, Vector2(0, -6), Color(0.95, 0.86, 0.62), 8)
	queue_free()
