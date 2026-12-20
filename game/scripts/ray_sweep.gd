extends Node2D
## Ray Sweeper: a small glowing ray that sweeps in a straight line from `ray_reach` blocks before
## the creature struck to `ray_reach` blocks past it (along the swing: you -> it), in RAY_TIME s.
## Every creature its path crosses takes ray_damage once (each one the moment the ray reaches it);
## rock stops it. Drawn with the manta ray's own frames, small and lit.

const RAY_TIME := 0.28
const PAD := 5.0

var world: Node2D
var a := Vector2.ZERO
var b := Vector2.ZERO
var dmg := 0.0
var knock := 0.0
var _t := 0.0
var _hit := {}
var _spr: Sprite2D
var _last := Vector2.ZERO


func setup(w: Node2D, def: Dictionary, from: Vector2, at: Vector2) -> void:
	world = w
	var dir := (at - from).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	var reach: float = float(def.get("ray_reach", 5)) * w.TILE
	a = at - dir * reach
	b = w.clip_to_solid(at, at + dir * reach)          # rock ends the sweep early
	dmg = float(def.ray_damage) * Game.damage_mult()
	knock = float(def.get("ray_knockback", 20))
	global_position = a
	_last = a
	_spr = Sprite2D.new()
	var md: Dictionary = Game.creatures.get("manta_ray", {})
	if md.has("tex"):
		_spr.texture = md.tex
		_spr.hframes = int(md.get("frames", 1))
	_spr.scale = Vector2.ONE * 0.35
	_spr.rotation = dir.angle()
	_spr.flip_v = dir.x < 0.0
	_spr.modulate = Color(0.75, 1.0, 1.0, 0.95)
	add_child(_spr)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	var glow := Sprite2D.new()
	glow.texture = _spr.texture
	glow.hframes = _spr.hframes
	glow.scale = _spr.scale * 1.25
	glow.rotation = _spr.rotation
	glow.flip_v = _spr.flip_v
	glow.modulate = Color(0.3, 0.8, 1.0, 0.6)
	glow.material = m
	add_child(glow)
	z_index = 6


func _process(delta: float) -> void:
	_t += delta
	var k := minf(1.0, _t / RAY_TIME)
	var p := a.lerp(b, k)
	for c in world.targets():
		if not is_instance_valid(c) or _hit.has(c) or c.is_in_group("npcs"):
			continue
		if world.hit_body(c, _last, p, PAD) and world.hits_open(_last, c):
			_hit[c] = true
			c.hurt(dmg * randf_range(0.9, 1.1), _last, knock)
	_last = p
	global_position = p
	for ch in get_children():
		if ch is Sprite2D and ch.hframes > 1:
			ch.frame = int(_t * 18.0) % ch.hframes
	if randf() < 0.6:
		world.dust.puff(p, Vector2.ZERO, Color(0.6, 0.95, 1.0), 1)
	modulate.a = 1.0 if k < 0.85 else (1.0 - k) / 0.15
	if k >= 1.0:
		queue_free()
