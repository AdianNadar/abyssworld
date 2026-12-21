extends Node2D
## Ray Sweeper: a manta of living voltage (art/items/sword_fx.py `ray_bolt`: 16 angles x 3 wing
## frames, never rotated at runtime). It gathers `ray_from` blocks back along the swing (you ->
## the creature struck) for WIND s - fading in, sparks crackling - then sweeps straight through
## the creature to `ray_past` blocks beyond it in RAY_TIME s, leaving fading afterimages. Every
## creature its path crosses takes ray_damage once (the moment the ray reaches it); rock stops it.

const WIND := 0.18
const RAY_TIME := 0.3
const PAD := 7.0
const SHOT_N := 16
const FLAPS := 3
const GHOST_EVERY := 0.025

var world: Node2D
var a := Vector2.ZERO
var b := Vector2.ZERO
var dmg := 0.0
var knock := 0.0
var _t := 0.0
var _hit := {}
var _spr: Sprite2D
var _glow: Sprite2D
var _last := Vector2.ZERO
var _ang := 0
var _ghost_t := 0.0
var _tex: Texture2D
var _add: CanvasItemMaterial


func setup(w: Node2D, def: Dictionary, from: Vector2, at: Vector2) -> void:
	world = w
	var dir := (at - from).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	var back: float = float(def.get("ray_from", def.get("ray_reach", 5))) * w.TILE
	var past: float = float(def.get("ray_past", def.get("ray_reach", 5))) * w.TILE
	a = at - dir * back
	b = w.clip_to_solid(at, at + dir * past)          # rock ends the sweep early
	dmg = float(def.ray_damage) * Game.damage_mult()
	knock = float(def.get("ray_knockback", 30))
	global_position = a
	_last = a
	_ang = int(round(fposmod(dir.angle(), TAU) / TAU * SHOT_N)) % SHOT_N
	_tex = load("res://assets/items/ray_bolt.png")
	_add = CanvasItemMaterial.new()
	_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_glow = _sheet_sprite(Color(0.25, 0.7, 1.0, 0.0))     # a soft additive halo under it
	_glow.scale = Vector2.ONE                             # (same frames, additive, drawn first)
	_spr = _sheet_sprite(Color(1, 1, 1, 0.0))
	_spr.material = null
	z_index = 6


func _sheet_sprite(col: Color) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex
	s.hframes = SHOT_N * FLAPS
	s.frame = _ang * FLAPS
	s.modulate = col
	s.material = _add
	add_child(s)
	return s


func _process(delta: float) -> void:
	_t += delta
	var flap := int(_t * 20.0) % FLAPS
	_spr.frame = _ang * FLAPS + flap
	_glow.frame = _spr.frame
	if _t < WIND:                                        # gathering: fade in, crackle
		var k := _t / WIND
		_spr.modulate.a = k
		_glow.modulate.a = 0.6 * k
		if randf() < 0.7:
			world.dust.puff(a + Vector2(randf_range(-10, 10), randf_range(-10, 10)), Vector2.ZERO, Color(0.6, 0.95, 1.0), 1)
		return
	_spr.modulate.a = 1.0
	_glow.modulate.a = 0.7 + 0.3 * sin(_t * 40.0)
	var k2 := minf(1.0, (_t - WIND) / RAY_TIME)
	var p := a.lerp(b, k2 * k2 * (3.0 - 2.0 * k2))
	world.hit_schools(_last, p, dmg)
	for c in world.targets():
		if not is_instance_valid(c) or _hit.has(c):
			continue
		if world.hit_body(c, _last, p, PAD) and world.hits_open(_last, c):
			_hit[c] = true
			c.hurt(dmg * randf_range(0.9, 1.1), _last, knock)
			for i in 6:
				world.dust.puff(c.global_position, Vector2.from_angle(randf() * TAU) * randf_range(20, 60), Color(0.7, 1.0, 1.0), 1)
	_ghost_t -= delta
	if _ghost_t <= 0.0 and k2 < 1.0:                     # afterimages along the path
		_ghost_t = GHOST_EVERY
		var g := Sprite2D.new()
		g.texture = _tex
		g.hframes = SHOT_N * FLAPS
		g.frame = _spr.frame
		g.material = _add
		g.modulate = Color(0.35, 0.8, 1.0, 0.55)
		g.global_position = p
		g.z_index = 5
		world.add_child(g)
		var tw := g.create_tween()
		tw.tween_property(g, "modulate:a", 0.0, 0.22)
		tw.tween_callback(g.queue_free)
	_last = p
	global_position = p
	if randf() < 0.8:
		world.dust.puff(p, Vector2.ZERO, Color(0.6, 0.95, 1.0), 1)
	if k2 >= 1.0:
		var tw2 := create_tween()
		tw2.tween_property(self, "modulate:a", 0.0, 0.12)
		tw2.tween_callback(queue_free)
		set_process(false)
