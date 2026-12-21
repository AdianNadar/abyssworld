extends Node2D
## The S.E.A.P. Laser (style laser, Tidal): while the use button is held (interact `_use_laser`,
## `active`), a red beam runs from the muzzle toward `aim` up to def.range px, stopping at the first
## rock. Every def.cooldown s everything along it takes def.damage; tide drains def.tide_drain a
## second (Game.spend_tide in small sips). Out of tide the beam cuts out.

var world: Node2D
var player: Node2D
var def: Dictionary
var active := true
var aim := Vector2.RIGHT
var _t := 0.0
var _tick := 0.0
var _sip := 0.0
var _end := Vector2.ZERO
var _on := false


func setup(w: Node2D, d: Dictionary) -> void:
	world = w
	player = w.player
	def = d
	top_level = true
	z_index = 7


func _muzzle() -> Vector2:
	return player.global_position + Vector2(0, 1) + aim * 10.0


func _process(delta: float) -> void:
	_t += delta
	global_position = Vector2.ZERO
	queue_redraw()
	if not active:
		queue_free()
		return
	_sip += float(def.get("tide_drain", 9)) * delta       # tide drains in small sips
	if _sip >= 1.0:
		var n := floorf(_sip)
		_sip -= n
		_on = Game.spend_tide(n)
	elif _t < 0.05:
		_on = Game.god() or Game.tide >= 1.0
	if not _on:
		return
	var a := _muzzle()
	var reach := float(def.get("range", 240))
	_end = a + aim * reach
	var i := 0.0
	while i < reach:                                  # the beam stops at rock
		if world.point_solid(a + aim * i):
			_end = a + aim * i
			break
		i += 3.0
	if randf() < delta * 40.0:
		world.dust.puff(_end, Vector2.from_angle(randf() * TAU) * 40.0, Color(1.0, 0.5, 0.4), 1)
	_tick -= delta * Game.attack_speed()
	if _tick > 0.0:
		return
	_tick = float(def.get("cooldown", 0.1))
	var dmg := float(def.damage) * Game.damage_mult()
	for c in world.targets():
		if not is_instance_valid(c) or c.is_in_group("npcs"):
			continue
		if world.hit_body(c, a, _end, 3.0):
			c.hurt(dmg * randf_range(0.92, 1.08), Geometry2D.get_closest_point_to_segment(c.global_position, a, _end), 10.0)
	for sc in world.fish_root.get_children():
		if sc.has_method("hit_segment"):
			sc.hit_segment(a, _end, dmg)


func _draw() -> void:
	if not active or not _on:
		return
	var a := _muzzle()
	var w := 1.0 + 0.5 * sin(_t * 50.0)
	draw_line(a, _end, Color(1.0, 0.15, 0.1, 0.35), 5.0 + w)     # the glow
	draw_line(a, _end, Color(1.0, 0.3, 0.25, 0.9), 3.0)
	draw_line(a, _end, Color(1.0, 0.92, 0.85), 1.0)              # the white-hot core
	draw_circle(a, 2.5 + w, Color(1.0, 0.5, 0.4, 0.8))
	draw_circle(_end, 3.0 + w, Color(1.0, 0.6, 0.5, 0.7))
