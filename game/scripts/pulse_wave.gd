extends Node2D
## A Crystal Pulser wave: a slow ripple of crystal light that travels `range` px (10 blocks)
## along its direction, hitting each creature it passes once, through up to `pierce` of them.
## A block stops it. Drawn as three glowing arcs that widen as it goes (additive, in the glow
## layer's light so it shows in the dark). Def `wave` "soul" (Soul Resonance) draws it intense:
## five thick ghost-green arcs, a brighter light and a trail of soul sparks.

var world: Node2D
var dir := Vector2.RIGHT
var speed := 70.0
var reach := 80.0
var pierce := 5
var dmg := 40.0
var knock := 60.0
var _gone := 0.0               # px travelled
var _hits := {}
var _fade := -1.0              # >= 0: fading out (stopped)
var intense := false
var col := Color(1.0, 0.82, 0.95)
var _sparks: Array = []        # intense: {p, v, life} in local space
const HALF := 7.0              # half the wave's width (px), across its direction


func setup(w: Node2D, def: Dictionary, from: Vector2, to: Vector2) -> void:
	world = w
	position = from
	dir = (to - from).normalized() if to != from else Vector2(w.player.facing, 0)
	speed = float(def.get("speed", 70.0))
	reach = float(def.get("range", 80.0))
	pierce = int(def.get("pierce", 5))
	dmg = float(def.damage) * Game.damage_mult()
	knock = float(def.get("knockback", 60.0))
	intense = str(def.get("wave", "")) == "soul"
	if intense:
		col = Color(0.55, 1.0, 0.88)
	z_index = 3
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m
	var l := PointLight2D.new()
	l.texture = w._light_tex
	l.texture_scale = 0.55 if intense else 0.3
	l.energy = 1.1 if intense else 0.7
	l.color = col
	add_child(l)


func _physics_process(delta: float) -> void:
	if _fade >= 0.0:
		_fade += delta * 4.0
		modulate.a = 1.0 - _fade
		if _fade >= 1.0:
			queue_free()
		return
	var step := speed * delta
	var nxt := position + dir * step
	if world.point_solid(nxt):
		_fade = 0.0                                  # a block soaks it up
		return
	position = nxt
	_gone += step
	var perp := Vector2(-dir.y, dir.x) * (HALF + _gone * 0.05)
	var a := position - perp
	var b := position + perp
	for c in world.targets():
		if not is_instance_valid(c) or _hits.has(c):
			continue
		var rr := 7.0
		if c.has_method("hit_radius"):
			rr = c.hit_radius()
		var q := Geometry2D.get_closest_point_to_segment(c.global_position, a, b)
		if q.distance_to(c.global_position) < rr + 2.0 and world.hits_open(position, c):
			_hits[c] = true
			c.hurt(dmg * randf_range(0.9, 1.1), position - dir * 8.0, knock)
			if _hits.size() >= pierce:
				_fade = 0.0
				break
	for sc in world.fish_root.get_children():
		if sc.has_method("hit_segment"):
			sc.hit_segment(a, b, dmg)
	if _gone >= reach:
		_fade = 0.0
	if intense:                                      # soul sparks shed behind the wave
		for sp in _sparks:
			sp.p += (sp.v - dir * speed) * delta
			sp.life -= delta
		_sparks = _sparks.filter(func(sp): return sp.life > 0.0)
		for i in 2:
			var side := randf_range(-1.0, 1.0) * (HALF + _gone * 0.06)
			_sparks.append({"p": Vector2(-dir.y, dir.x) * side, "v": Vector2(-dir.y, dir.x) * side * 0.8, "life": 0.4})
	queue_redraw()


func _draw() -> void:
	var ang := dir.angle()
	var k := clampf(_gone / maxf(reach, 1.0), 0.0, 1.0)
	var w := HALF + _gone * 0.05
	var n := 5 if intense else 3
	for i in n:                                      # arcs, the front one brightest
		var off := -float(i) * 3.0
		var r := w * 1.4
		var c := Color(col.r, col.g, col.b, (0.9 - i * (0.16 if intense else 0.28)) * (1.0 - k * 0.5))
		var th := 2.0 if intense and i < 2 else 1.0
		var spread := 1.1 if intense else 0.9
		draw_arc(Vector2(off, 0).rotated(ang) - dir * r * 0.55, r, ang - spread, ang + spread, 12, c, th)
	if intense:
		var r0 := w * 1.4                            # a white-hot leading edge
		draw_arc(Vector2(1, 0).rotated(ang) - dir * r0 * 0.55, r0, ang - 0.6, ang + 0.6, 10, Color(1, 1, 1, 0.8 * (1.0 - k)), 1.0)
		for sp in _sparks:
			draw_rect(Rect2(sp.p - Vector2.ONE * 0.5, Vector2.ONE), Color(col.r, col.g, col.b, sp.life * 2.0))
	draw_circle(Vector2.ZERO, 2.5 if intense else 1.5, Color(1.0, 0.95, 1.0, 0.8 * (1.0 - k)))
