extends Node2D
## The Royal Lance (Giant Tusk + 3 Gold Bars): click to thrust it toward the cursor. It shoots
## out to its full length (def.range px), stays out pointing the same way for def.hold s (moving
## with you, so you can joust past things), then draws back in; only then can it be used again.
## While it is out, anything touching any part of it takes def.damage, each target at most once
## every REHIT s (so a long joust through a big creature hits it again and again); fish schools
## and plankton are speared too (hit_segment). Drawn from pre-rotated pixel-art frames
## (assets/items/royal_lance_fx.png, ANGLES per turn, grip at each frame's centre) plus their glow.

var world: Node2D
var player: Node2D
var def: Dictionary
var dir := Vector2.RIGHT
var _t := 0.0
var _next := {}                       # target -> time it can be hit again
var _school_t := 0.0
var spr: Sprite2D
var glow: Sprite2D
var _idx := 0
const OUT := 0.07
const BACK := 0.15
const REHIT := 0.4
const PAD := 6.0                      # px around the shaft that still counts as touching it
const ANGLES := 32


func setup(w: Node2D, d: Dictionary, aim: Vector2) -> void:
	world = w
	player = w.player
	def = d
	_idx = posmod(roundi(aim.angle() / (TAU / ANGLES)), ANGLES)
	dir = Vector2.from_angle(float(_idx) * TAU / ANGLES)     # the drawn angle is the hit angle
	z_index = 6
	spr = Sprite2D.new()
	spr.texture = load("res://assets/items/royal_lance_fx.png")
	spr.hframes = ANGLES
	spr.frame = _idx
	add_child(spr)
	glow = Sprite2D.new()
	glow.texture = load("res://assets/items/royal_lance_fx_glow.png")
	glow.hframes = ANGLES
	glow.frame = _idx
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = m
	add_child(glow)
	top_level = true


func _full() -> float:
	return float(def.get("range", 112))


func _len() -> float:
	var hold := float(def.get("hold", 0.8))
	if _t < OUT:
		return _full() * _t / OUT
	if _t < OUT + hold:
		return _full()
	return _full() * maxf(0.0, 1.0 - (_t - OUT - hold) / BACK)


func done() -> bool:
	return _t >= OUT + float(def.get("hold", 0.8)) + BACK


func _process(delta: float) -> void:
	_t += delta
	if _t >= OUT and _t - delta < OUT:              # full reach: the tip burst (interact.thrust_fx)
		world.interact.thrust_fx(def, player.global_position + Vector2(0, 1) + dir * _full(), dir)
	if done():
		queue_free()
		return
	var base: Vector2 = player.global_position + Vector2(0, 1)
	var L := _len()
	global_position = (base - dir * (_full() - L)).round()   # slides out of / back into the hand
	glow.modulate.a = 0.55 + 0.45 * sin(_t * 18.0)
	if _t > OUT + float(def.get("hold", 0.8)):
		return                                         # drawing back: no more hits
	var a := base + dir * 4.0
	var b := base + dir * L
	var dmg := float(def.damage) * Game.damage_mult()
	for c in world.targets():
		if not is_instance_valid(c) or float(_next.get(c, -1.0)) > _t:
			continue
		if world.hit_body(c, a, b, PAD) and world.hits_open(player.global_position, c):
			_next[c] = _t + REHIT
			var at: Vector2 = Geometry2D.get_closest_point_to_segment(c.global_position, a, b)
			c.hurt(dmg * randf_range(0.95, 1.05), at, float(def.get("knockback", 180)))
			for i in 5:
				world.dust.puff(at, Vector2.from_angle(randf() * TAU) * 50.0, Color(0.85, 0.95, 1.0), 1)
	_school_t -= delta
	if _school_t <= 0.0:
		_school_t = REHIT
		for sc in world.fish_root.get_children():
			if sc.has_method("hit_segment"):
				sc.hit_segment(a, b, dmg)
	if randf() < delta * 30.0:                         # frost glittering off the tusk
		world.dust.puff(a.lerp(b, randf()), Vector2(0, -12), Color(0.9, 0.97, 1.0), 1)
