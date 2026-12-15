extends Node2D
## A drowned musketeer's spectral ball: a glowing shot that flies straight, leaves a fading
## trail, bursts on blocks and hurts the player through world.hurt_player (normal i-frames).

var world: Node2D
var vel := Vector2.ZERO
var dmg := 10.0
var life := 3.0
var _trail: Array = []
var _t := 0.0


func setup(w: Node2D, pos: Vector2, v: Vector2, damage: float) -> void:
	world = w
	position = pos
	vel = v
	dmg = damage
	z_index = 4
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	var s := Sprite2D.new()
	s.texture = load("res://assets/fx/ghost_shot.png")
	add_child(s)
	var g := Sprite2D.new()
	g.texture = load("res://assets/fx/ghost_shot_glow.png")
	g.material = add
	add_child(g)
	var l := PointLight2D.new()
	l.texture = w._light_tex
	l.texture_scale = 0.25
	l.energy = 0.9
	l.color = Color(0.55, 1.0, 0.85)
	add_child(l)
	material = add


func _process(delta: float) -> void:
	_t += delta
	life -= delta
	_trail.push_front(position)
	if _trail.size() > 7:
		_trail.pop_back()
	var np := position + vel * delta
	if world.ray_first_solid(position, np) != null:
		_burst()
		return
	position = np
	if world.npc_shot(position, dmg):                  # the merfolk boy got in the way
		_burst()
		return
	if position.distance_to(world.player.global_position + Vector2(0, 1)) < 8.0:
		world.hurt_player(dmg, position - vel.normalized() * 6.0)
		_burst()
		return
	if life <= 0.0:
		_burst()
		return
	queue_redraw()


func _burst() -> void:
	world.dust.puff(position, -vel * 0.05, Color(0.6, 1.0, 0.85), 8)
	queue_free()


func _draw() -> void:
	for i in range(1, _trail.size()):
		var a: Vector2 = _trail[i - 1] - position
		var b: Vector2 = _trail[i] - position
		draw_line(a, b, Color(0.5, 1.0, 0.85, 0.35 * (1.0 - float(i) / _trail.size())), 2.0 - i * 0.2)
