extends Sprite2D
## Ghost Charmer ally: a translucent ghost fish that circles you and darts at hostile
## creatures near you, biting them (once a second each).

var world: Node2D
var dmg := 10.0
var vel := Vector2.ZERO
var t := 0.0
var frames := 1
var target: Node2D = null
var _bite := 0.0
const GUARD := 90.0          # attacks enemies this close to the player
const SPEED := 150.0


func setup(w: Node2D, damage: float) -> void:
	world = w
	dmg = damage
	var d: Dictionary = Game.creatures.get("ghostfish", {})
	if d.has("tex"):
		texture = d.tex
		frames = int(d.get("frames", 1))
		hframes = frames
	position = w.player.global_position + Vector2(-12, -10)
	modulate = Color(0.8, 1.0, 1.0, 0.7)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m
	z_index = 2


func _hostile(c: Node) -> bool:
	if not c.is_in_group("creatures") or not "def" in c:
		return false
	return str(c.def.get("disposition", "")) == "hostile" or (c.has_method("aggressive") and c.aggressive())


func _physics_process(delta: float) -> void:
	t += delta
	_bite -= delta
	frame = int(t * 8.0) % maxi(1, frames)
	var p: Vector2 = world.player.global_position
	if target == null or not is_instance_valid(target) or not target.is_in_group("creatures") \
			or target.global_position.distance_to(p) > GUARD * 1.6:
		target = null
		var bd := GUARD
		for c in get_tree().get_nodes_in_group("creatures"):
			if _hostile(c) and c.global_position.distance_to(p) < bd:
				bd = c.global_position.distance_to(p)
				target = c
		if target == null:                                   # nothing hostile: practise on a Training Dummy
			for c in get_tree().get_nodes_in_group("props"):
				if c.has_method("is_dummy") and c.global_position.distance_to(p) < bd:
					bd = c.global_position.distance_to(p)
					target = c
	var goal := p + Vector2(cos(t * 1.4) * 16.0, -10.0 + sin(t * 2.1) * 6.0)
	if target:
		goal = target.global_position
	var want := (goal - position).limit_length(SPEED)
	vel = vel.lerp(want * (3.0 if target else 2.0), 1.0 - exp(-4.0 * delta)).limit_length(SPEED)
	position += vel * delta
	if absf(vel.x) > 4.0:
		flip_h = vel.x < 0.0
	if target and _bite <= 0.0 and target.global_position.distance_to(position) < 9.0:
		_bite = 1.0
		target.hurt(dmg, position, 50.0)
		world.dust.puff(position, Vector2.ZERO, Color(0.85, 1.0, 1.0), 4)
