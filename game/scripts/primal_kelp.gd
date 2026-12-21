extends Node2D
## Primal Kelp (world.grow_primal, after the Dark Goliath): a huge dark-red kelp on the Kelp
## Forest seabed with one glowing fruit. A prop: any attack (or a click with anything) breaks it
## and it drops one Primal Kelp Fruit. Position = its foot on the floor.

var world: Node2D
var spr: Sprite2D
var _t := 0.0
var _gone := false


func setup(w: Node2D, at: Vector2) -> void:
	world = w
	global_position = at
	add_to_group("props")
	spr = Sprite2D.new()
	spr.texture = load("res://assets/decor/primal_kelp.png")
	spr.hframes = 4
	spr.centered = false
	spr.offset = Vector2(-15, -112)
	add_child(spr)
	var l := PointLight2D.new()
	l.texture = world._light_tex
	l.color = Color(1.0, 0.35, 0.3)
	l.energy = 0.8
	l.texture_scale = 0.8
	l.position = Vector2(4, -90)
	add_child(l)


func hit_radius() -> float:
	return 10.0


func hit_test(a: Vector2, b: Vector2) -> bool:
	var r := Rect2(global_position + Vector2(-10, -110), Vector2(20, 110))
	for i in 9:
		if r.has_point(a.lerp(b, i / 8.0)):
			return true
	return false


func hurt(_amount: float, _from: Vector2, _knock := 0.0) -> bool:
	if _gone:
		return false
	_gone = true
	world.spawn_drop(global_position + Vector2(4, -90), "primal_kelp_fruit", 1)
	for i in 16:
		world.dust.puff(global_position + Vector2(randf_range(-8, 8), -randf_range(0, 110)), Vector2(randf_range(-20, 20), -10),
				Color(0.55, 0.12, 0.16) if i % 3 else Color(1.0, 0.4, 0.35), 1)
	queue_free()
	return true


func _process(delta: float) -> void:
	_t += delta
	spr.frame = int(_t * 3.0) % 4
