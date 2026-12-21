extends Node2D
## The Piston Fist (style piston): click to punch. The titanium fist shoots out along its rod to
## def.range px toward the cursor in OUT s, then snaps back in BACK s like a boomerang. Every
## target the rod or fist touches on the way out takes def.damage once per punch, with
## def.knockback (huge). Stops short at rock. The fist head is a pre-rotated pixel-art sheet
## (assets/items/piston_fist_fx.png, ANGLES frames); the rod is two flat titanium lines.

var world: Node2D
var player: Node2D
var def: Dictionary
var dir := Vector2.RIGHT
var _t := 0.0
var _reach := 0.0
var _hit := {}
var fist: Sprite2D
const OUT := 0.09
const BACK := 0.13
const PAD := 5.0
const ANGLES := 32


func setup(w: Node2D, d: Dictionary, aim: Vector2) -> void:
	world = w
	player = w.player
	def = d
	var idx := posmod(roundi(aim.angle() / (TAU / ANGLES)), ANGLES)
	dir = Vector2.from_angle(float(idx) * TAU / ANGLES)
	top_level = true
	z_index = 6
	_reach = float(d.get("range", 80))
	var base := _base()
	for i in int(_reach / 2.0):                  # stop short of rock
		if world.point_solid(base + dir * float(i) * 2.0):
			_reach = maxf(8.0, float(i) * 2.0 - 2.0)
			break
	fist = Sprite2D.new()
	fist.texture = load("res://assets/items/piston_fist_fx.png")
	fist.hframes = ANGLES
	fist.frame = idx
	add_child(fist)


func _base() -> Vector2:
	return player.global_position + Vector2(0, 1)


func _len() -> float:
	if _t < OUT:
		return _reach * _t / OUT
	return _reach * maxf(0.0, 1.0 - (_t - OUT) / BACK)


func done() -> bool:
	return _t >= OUT + BACK


func _process(delta: float) -> void:
	_t += delta
	if _t >= OUT and _t - delta < OUT:              # full reach: the impact burst (interact.thrust_fx)
		world.interact.thrust_fx(def, _base() + dir * _reach, dir)
	if done():
		queue_free()
		return
	global_position = Vector2.ZERO
	var a := _base() + dir * 4.0
	var b := _base() + dir * maxf(4.0, _len())
	fist.position = b.round()
	queue_redraw()
	if _t > OUT:
		return                                      # snapping back: no more hits
	var dmg := float(def.damage) * Game.damage_mult()
	for c in world.targets():
		if not is_instance_valid(c) or _hit.has(c):
			continue
		if world.hit_body(c, a, b, PAD) and world.hits_open(player.global_position, c):
			_hit[c] = true
			c.hurt(dmg * randf_range(0.95, 1.05), b, float(def.get("knockback", 420)))
			world._shake = maxf(world._shake, 0.25)
			for i in 6:
				world.dust.puff(b, Vector2.from_angle(randf() * TAU) * 70.0, Color(0.9, 0.9, 1.0), 1)
	for sc in world.fish_root.get_children():
		if sc.has_method("hit_segment"):
			sc.hit_segment(a, b, dmg)


static var _rod: Texture2D = null


func _draw() -> void:
	var a := _base() + dir * 3.0
	var b := _base() + dir * maxf(4.0, _len() - 6.0)
	if a.distance_to(b) < 1.0:
		return
	if _rod == null:
		_rod = load("res://assets/items/piston_rod.png")
	var f := posmod(roundi(dir.angle() / (TAU / 32.0)), 32)
	var d := a.distance_to(b)
	var k := 0.0
	while k <= d:                                     # telescoping tube sections, one sprite every 6 px
		var at := a.move_toward(b, k)
		draw_texture_rect_region(_rod, Rect2((at - Vector2(6, 6)).round(), Vector2(12, 12)), Rect2(f * 12, 0, 12, 12))
		k += 6.0
