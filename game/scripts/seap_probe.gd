extends Node2D
## A S.E.A.P. mini probe (sent out by seap.gd for every 1/20 of its health lost). Darts round the
## player at ORBIT px, now and then rams straight in (RAM_SPEED), and fires a small zap every
## zap_every s (zap_speed, zap_damage). Swims through rock; hits ignore walls. Corrupted (red) when
## its mother is. die() = a little burst, no drops.

var world: Node2D
var player: Node2D
var def: Dictionary
var mother: Node2D
var sprite: Sprite2D
var hp := 110.0
var dead := false
var _t := 0.0
var _flash := 0.0
var _vel := Vector2.ZERO
var _ang := 0.0
var _zap_t := 0.0
var _ram := 0.0
var _ram_dir := Vector2.ZERO
var _hit_cd := 0.0
var _zaps: Array = []                  # {p, v, t}
var _fx: Node2D
const ORBIT := 60.0
const RAM_SPEED := 230.0


func setup(w: Node2D, d: Dictionary, at: Vector2, m: Node2D) -> void:
	world = w
	player = w.player
	def = d
	mother = m
	hp = float(d.get("hp", 110))
	global_position = at
	add_to_group("creatures")
	sprite = Sprite2D.new()
	sprite.texture = d.tex
	sprite.hframes = int(d.get("frames", 2))
	sprite.vframes = int(d.get("rows", 2))
	add_child(sprite)
	_fx = Node2D.new()
	_fx.top_level = true
	_fx.z_index = 8
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	_ang = randf() * TAU
	_zap_t = randf_range(0.8, float(d.get("zap_every", 2.4)))
	_vel = Vector2.from_angle(randf() * TAU) * 120.0


func hit_radius() -> float:
	return 7.0


func _bad() -> bool:
	return is_instance_valid(mother) and mother.get("p2") == true


func hurt(amount: float, from: Vector2, knock: float) -> bool:
	if dead:
		return false
	hp -= amount
	_flash = 0.08
	Game.dealt(amount)
	Game.popup.emit(global_position + Vector2(0, -10), str(int(amount)), Color(1, 0.95, 0.4))
	_vel += (global_position - from).normalized() * minf(knock, 200.0)
	if hp <= 0.0:
		die()
		return true
	return false


func die() -> void:
	if dead:
		return
	dead = true
	for i in 8:
		world.dust.puff(global_position, Vector2.from_angle(randf() * TAU) * randf_range(30, 80),
				Color(1.0, 0.7, 0.3) if i % 2 else Color(0.6, 0.9, 1.0), 1)
	queue_free()


func _process(delta: float) -> void:
	if dead:
		return
	_t += delta
	_flash = maxf(0.0, _flash - delta)
	_hit_cd = maxf(0.0, _hit_cd - delta)
	var pp: Vector2 = player.global_position
	sprite.frame = (2 if _bad() else 0) + int(_t * 8.0) % 2
	sprite.modulate = Color(2.2, 2.2, 2.2) if _flash > 0.0 else Color.WHITE
	if _ram > 0.0:
		_ram -= delta
		_vel = _vel.lerp(_ram_dir * RAM_SPEED, 1.0 - exp(-8.0 * delta))
	else:
		_ang += delta * (1.6 if _bad() else 1.1)
		var goal := pp + Vector2.from_angle(_ang) * ORBIT + Vector2(sin(_t * 3.1), cos(_t * 2.3)) * 14.0
		var sp := float(def.get("speed", 95)) * (1.25 if _bad() else 1.0)
		_vel = _vel.lerp((goal - global_position).limit_length(1.0) * sp * 1.6, 1.0 - exp(-3.0 * delta))
		if randf() < delta * 0.25:
			_ram = 0.7
			_ram_dir = (pp - global_position).normalized()
	global_position += _vel * delta
	sprite.flip_h = _vel.x < 0.0
	_zap_t -= delta
	if _zap_t <= 0.0:
		_zap_t = float(def.get("zap_every", 2.4)) * (0.7 if _bad() else 1.0)
		var v := (pp - global_position).normalized() * float(def.get("zap_speed", 170))
		_zaps.append({"p": global_position, "v": v, "t": 0.0})
	for z in _zaps:
		z.t += delta
		z.p += z.v * delta
		if (z.p as Vector2).distance_to(pp) < 6.0:
			world.hurt_player(float(def.get("zap_damage", 18)), z.p, self, false)
			z.t = 99.0
	_zaps = _zaps.filter(func(z): return z.t < 2.5)
	if _hit_cd <= 0.0 and global_position.distance_to(pp) < 9.0:
		_hit_cd = 0.6
		world.hurt_player(float(def.get("contact_damage", 22)), global_position, self, false)
	if not is_instance_valid(mother) or global_position.distance_to(pp) > 700.0:
		die()
	_fx.queue_redraw()


func _draw_fx() -> void:
	var col := Color(1.0, 0.35, 0.4) if _bad() else Color(0.5, 0.92, 1.0)
	for z in _zaps:
		var p: Vector2 = z.p
		var d: Vector2 = (z.v as Vector2).normalized()
		_fx.draw_line(p - d * 7.0, p, col * Color(1, 1, 1, 0.5), 3.0)
		_fx.draw_circle(p, 2.5, col)
		_fx.draw_circle(p, 1.2, Color(1, 1, 1))
