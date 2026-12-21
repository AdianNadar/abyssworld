extends Node2D
## An icicle fired from the Icebreaker's tip: flies straight, passes through `pierce` creatures
## (each hit once), stops at rock or after `reach` px.

var world: Node2D
var dir := Vector2.RIGHT
var dmg := 70.0
var pierce := 5
var speed := 260.0
var reach := 320.0
var _went := 0.0
var _hit := {}


func setup(w: Node2D, at: Vector2, d: Vector2, damage: float, n: int, sp: float, rng_px: float) -> void:
	world = w
	global_position = at
	dir = d.normalized()
	dmg = damage
	pierce = n
	speed = sp
	reach = rng_px
	z_index = 7
	var idx := posmod(roundi(dir.angle() / (TAU / 32.0)), 32)
	for g in 2:                                   # the pixel-art icicle + its additive glow
		var spr := Sprite2D.new()
		spr.texture = load("res://assets/items/icebreaker_shard%s.png" % ("" if g == 0 else "_glow"))
		spr.hframes = 32
		spr.frame = idx
		if g == 1:
			var m := CanvasItemMaterial.new()
			m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			spr.material = m
		add_child(spr)


func _process(delta: float) -> void:
	var step := dir * speed * delta
	var a := global_position
	global_position += step
	_went += step.length()
	if randf() < delta * 30.0:
		world.dust.puff(global_position - dir * 10.0, -dir * 20.0, Color(0.85, 0.97, 1.0), 1)
	if world.point_solid(global_position) or _went > reach:
		for i in 4:
			world.dust.puff(global_position, Vector2.from_angle(randf() * TAU) * 30.0, Color(0.85, 0.97, 1.0), 1)
		queue_free()
		return
	world.hit_schools(a, global_position, dmg)
	for c in world.targets():
		if not is_instance_valid(c) or _hit.has(c):
			continue
		if world.hit_body(c, a, global_position, 4.0):
			_hit[c] = true
			c.hurt(dmg * randf_range(0.95, 1.05), global_position, 40.0)
			pierce -= 1
			if pierce <= 0:
				queue_free()
				return
