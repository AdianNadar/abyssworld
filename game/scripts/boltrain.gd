extends Node2D
## Ocean's Boltshot: one lightning bolt at the spot you aimed.
##   tell   (TELL s) charged bubbles spiral into a crackling orb SKY px above the spot, and a
##          reticle spins in on it
##   strike a thick forked bolt falls dead onto the spot: def.damage to every creature within
##          def.radius (rock between the spot and a creature shields it); it flickers and re-forks
##          every FLICKER s while it lasts
##   after  impact flash, shockwave ring, ground crackle arcs and sparks, a light that fades
## Gameplay is only the one hit at the strike; everything else is looks.

const TELL := 0.22
const SKY := 200.0
const LIFE := 0.5
const FLICKER := 0.045

var world: Node2D
var at := Vector2.ZERO
var dmg := 0.0
var radius := 12.0
var knock := 30.0
var _t := 0.0
var _struck := false
var _bolt: Array = []          # PackedVector2Array paths: [0] the main bolt, then its forks
var _arcs: Array = []          # ground crackle paths
var _sparks: Array = []        # [pos, vel, life]
var _flick := 0.0
var _light: PointLight2D
var _cloud: Array = []         # [angle, dist, size] charged bubbles spiralling into the orb


func setup(w: Node2D, def: Dictionary, target: Vector2) -> void:
	world = w
	at = target
	dmg = float(def.damage) * Game.damage_mult()
	radius = float(def.get("radius", 12))
	knock = float(def.get("knockback", 30))
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m
	z_index = 8
	for i in 14:
		_cloud.append([randf() * TAU, randf_range(16, 34), randf_range(1.0, 2.2)])
	_light = PointLight2D.new()
	_light.texture = w._light_tex
	_light.color = Color(0.55, 0.9, 1.0)
	_light.energy = 0.0
	_light.texture_scale = 1.6
	_light.global_position = at
	add_child(_light)


## A jagged path from a to b, wandering `wild` px sideways, landing exactly on b.
func _path(a: Vector2, b: Vector2, wild: float, step := 12.0) -> PackedVector2Array:
	var out := PackedVector2Array([a])
	var n := maxi(2, int(a.distance_to(b) / step))
	var side := (b - a).normalized().orthogonal()
	for i in range(1, n):
		var k := float(i) / n
		var sway := sin(k * PI) * wild                        # widest mid-way, pinned at both ends
		out.append(a.lerp(b, k) + side * randf_range(-sway, sway))
	out.append(b)
	return out


func _fork() -> void:
	_bolt.clear()
	var top := at + Vector2(0, -SKY)                         # from the orb
	var main := _path(top, at, 14.0)
	_bolt.append(main)
	for i in randi_range(2, 3):                              # branches peel off the upper two thirds
		var j := randi_range(1, maxi(1, int(main.size() * 0.65)))
		var from: Vector2 = main[j]
		var dir := Vector2(randf_range(-1.0, 1.0), randf_range(0.4, 1.0)).normalized()
		_bolt.append(_path(from, from + dir * randf_range(22, 48), 6.0, 8.0))


func _process(delta: float) -> void:
	_t += delta
	if not _struck and _t >= TELL:
		_struck = true
		_strike()
	if _struck:
		_flick -= delta
		var f := 1.0 - (_t - TELL) / LIFE
		if _flick <= 0.0 and f > 0.25:
			_flick = FLICKER
			_fork()
		_light.energy = 2.2 * maxf(0.0, f) * (0.75 + 0.25 * randf())
		for sp in _sparks:
			sp[0] += sp[1] * delta
			sp[1] = (sp[1] as Vector2) * exp(-4.0 * delta) + Vector2(0, 60.0 * delta)
			sp[2] -= delta
		_sparks = _sparks.filter(func(s): return s[2] > 0.0)
	else:
		_light.energy = 0.4 * (_t / TELL)
		_light.global_position = at + Vector2(0, -SKY)
	queue_redraw()
	if _t >= TELL + LIFE:
		queue_free()


func _strike() -> void:
	world._shake = maxf(world._shake, 0.35)
	_light.global_position = at
	_fork()
	for i in 5:                                              # crackle running along the ground
		var a := Vector2.from_angle(randf_range(-PI, 0.0) if i < 3 else randf() * TAU)
		_arcs.append(_path(at, at + a * randf_range(14, 28), 4.0, 5.0))
	for i in 14:
		_sparks.append([at, Vector2.from_angle(randf_range(-PI, 0.0)) * randf_range(40, 120), randf_range(0.2, 0.45)])
	world.hit_schools_circle(at, radius, dmg)
	for c in world.targets():
		if not is_instance_valid(c):
			continue
		if world.hit_body(c, at, at, radius) and world.hits_open(at, c):
			c.hurt(dmg * randf_range(0.95, 1.05), at + Vector2(0, -6), knock)
	for i in 8:
		world.dust.puff(at, Vector2.from_angle(randf() * TAU) * randf_range(20, 60), Color(0.75, 0.98, 1.0), 1)


func _line(p: PackedVector2Array, col: Color, w: float) -> void:
	for i in p.size() - 1:
		draw_line(p[i], p[i + 1], col, w)


func _draw() -> void:
	var sky := at + Vector2(0, -SKY)
	if not _struck:
		var k := _t / TELL
		for c in _cloud:                                     # charged bubbles spiralling in
			var a: float = c[0] + _t * 7.0
			var d: float = c[1] * (1.0 - k)
			var bp: Vector2 = sky + Vector2.from_angle(a) * d
			draw_arc(bp, c[2], 0.0, TAU, 8, Color(0.6, 0.95, 1.0, 0.7 * k), 1.0)
		var orb := 3.0 + 6.0 * k                             # the orb swelling, crackling
		draw_circle(sky, orb + 3.0, Color(0.3, 0.65, 1.0, 0.25 * k))
		draw_circle(sky, orb, Color(0.7, 0.95, 1.0, 0.6 * k))
		draw_circle(sky, orb * 0.45, Color(1, 1, 1, k))
		if randf() < 0.6:
			_line(_path(sky, sky + Vector2.from_angle(randf() * TAU) * (orb + randf_range(4, 10)), 2.0, 3.0),
					Color(0.8, 1.0, 1.0, k), 1.0)
		var rr := radius * (2.4 - 1.4 * k)                    # the reticle spinning in
		for q in 4:
			var a0 := _t * 6.0 + q * PI / 2.0
			draw_arc(at, rr, a0, a0 + 0.9, 6, Color(0.6, 0.95, 1.0, 0.4 + 0.6 * k), 1.0)
		draw_circle(at, 1.5, Color(0.9, 1.0, 1.0, k))
		return
	var e := (_t - TELL) / LIFE
	var f := 1.0 - e
	draw_circle(sky, 9.0 * f, Color(0.6, 0.95, 1.0, 0.5 * f))          # the orb spent into the bolt
	for c in _cloud:                                         # ... its bubbles scattering upward
		var bp: Vector2 = sky + Vector2.from_angle(c[0]) * (6.0 + 30.0 * e) + Vector2(0, -24.0 * e)
		draw_arc(bp, c[2], 0.0, TAU, 8, Color(0.6, 0.95, 1.0, 0.6 * f), 1.0)
	if f > 0.2:
		for i in _bolt.size():
			var main := i == 0
			_line(_bolt[i], Color(0.3, 0.65, 1.0, 0.25 * f), 7.0 if main else 3.0)    # outer halo
			_line(_bolt[i], Color(0.5, 0.9, 1.0, 0.7 * f), 3.0 if main else 1.5)      # glow
			_line(_bolt[i], Color(1.0, 1.0, 1.0, f), 1.0)                              # white core
	for p in _arcs:
		_line(p, Color(0.6, 0.95, 1.0, 0.8 * f), 1.0)
	draw_circle(at, radius * (1.4 - 0.6 * f), Color(0.8, 0.97, 1.0, 0.55 * f * f))   # the flash
	draw_arc(at, radius * (1.0 + 2.6 * e), 0.0, TAU, 28, Color(0.55, 0.9, 1.0, 0.8 * f), 1.5)   # shockwave
	for sp in _sparks:
		var v: Vector2 = sp[1]
		draw_line(sp[0], sp[0] - v * 0.04, Color(0.85, 1.0, 1.0, minf(1.0, sp[2] * 4.0)), 1.0)
