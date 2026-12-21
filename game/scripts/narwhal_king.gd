extends Node2D
## The Narwhal King (boss, after the Dark Goliath; easier than the Voltwing). Summoned by killing
## a crowned Royal Narwhal Calf (world.creature_killed -> world.summon_big("narwhal_king")).
## One side-on sprite (faces right) turned to its heading, mirrored when heading left.
## Attacks, in turn:
##   joust   it lowers its tusk and draws back (JOUST_TELL s, the tusk glints), then charges in a
##           straight line through where you were at charge_speed, JOUSTS runs.
##   zigzag  it rushes in weaving left and right across its line to you (zig_speed), then
##           carries on past.
##   icicles it holds still, points its tusk at you and flicks off `icicles` ice shards from the
##           tip: they home in on you for icicle_home s, then fly straight.
## The tusk (a segment along its heading) hits for tusk_damage, the body for contact_damage.
## Swims through rock; every hit ignores walls. Far from you it swims faster (like the Voltwing).
## Below def.phase2 of its health: faster charges, more icicles. Dies -> world.big_boss_defeated.

var world: Node2D
var player: Node2D
var def: Dictionary
var hp := 6000.0
var max_hp := 6000.0
var p2 := false
var dead := false
var sprite: Sprite2D
var fx: Node2D
var mode := "intro"
var _mt := 0.0
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _order := 0
var _flash := 0.0
var _dir := Vector2.RIGHT              # heading
var _lock := Vector2.RIGHT             # a charge's locked line
var _runs := 0
var _zig_side := 1.0
var _icicles: Array = []               # {p, v, t, home}
var _thrown := 0
var _tusk_cd := 0.0
var _body_cd := 0.0
var _lost := 0.0
var _trail: Array = []                 # ice glints left behind a charge: [pos, t]
const INTRO := 1.4
const DRIFT := 1.3
const JOUST_TELL := 0.55
const JOUSTS := 2
const TUSK_FROM := 27.0                # px from the centre along the heading
const TUSK_TO := 100.0
const LOST_PX := 520.0


func setup(w: Node2D, d: Dictionary, at: Vector2, seed_v: int) -> void:
	world = w
	player = w.player
	def = d
	_rng.seed = seed_v
	max_hp = float(d.get("hp", 6000))
	hp = max_hp
	global_position = at
	add_to_group("creatures")
	sprite = Sprite2D.new()
	sprite.texture = d.tex
	sprite.hframes = int(d.get("frames", 8))
	add_child(sprite)
	fx = Node2D.new()
	fx.top_level = true
	fx.z_index = 8
	fx.draw.connect(_draw_fx)
	add_child(fx)
	var light := PointLight2D.new()
	light.texture = world._light_tex
	light.color = Color(0.75, 0.92, 1.0)
	light.energy = 0.8
	light.texture_scale = 2.5
	add_child(light)
	modulate.a = 0.0
	_dir = (player.global_position - at).normalized()
	_face()


func is_boss() -> bool:
	return true


func hit_radius() -> float:
	return 40.0


func hurt(amount: float, from: Vector2, _knock: float) -> bool:
	if dead or mode == "intro":
		return false
	hp -= amount
	_flash = 0.08
	Game.dealt(amount)
	Game.popup.emit(global_position + Vector2(_rng.randf_range(-14, 14), -24), str(int(amount)), Color(1, 0.95, 0.4))
	world.dust.puff(from.lerp(global_position, 0.7), Vector2(0, -10), Color(0.85, 0.95, 1.0), 3)
	if hp <= 0.0:
		hp = 0.0
		dead = true
		Game.boss_hp(0.0)
		_set_mode("dying")
		world._shake = 0.9
		return true
	if not p2 and hp <= max_hp * float(def.get("phase2", 0.4)):
		p2 = true
		world._shake = maxf(world._shake, 0.7)
		Game.message("The Narwhal King's tusk freezes over!", Color(0.7, 0.92, 1.0))
	Game.boss_hp(hp)
	return false


func leave() -> void:
	queue_free()


func _set_mode(m: String) -> void:
	mode = m
	_mt = 0.0


func _face() -> void:
	rotation = _dir.angle()
	sprite.flip_v = _dir.x < 0.0                    # heading left: mirrored, not upside down


func _far() -> float:
	var d := global_position.distance_to(player.global_position)
	return 1.0 + clampf((d - 180.0) / 180.0, 0.0, 1.0) * 1.5


# ------------------------------------------------------------------ main loop
func _process(delta: float) -> void:
	_t += delta
	_mt += delta
	_flash = maxf(0.0, _flash - delta)
	_tusk_cd = maxf(0.0, _tusk_cd - delta)
	_body_cd = maxf(0.0, _body_cd - delta)
	var fast := mode in ["joust", "zigzag"] and _mt > JOUST_TELL
	sprite.frame = int(_t * float(def.get("fps", 5)) * (2.0 if fast else 1.0)) % sprite.hframes
	sprite.modulate = Color(2.0, 2.0, 2.0) if _flash > 0.0 else Color.WHITE
	match mode:
		"intro": _tick_intro(delta)
		"drift": _tick_drift(delta)
		"joust": _tick_joust(delta)
		"zigzag": _tick_zigzag(delta)
		"icicles": _tick_throw(delta)
		"dying": _tick_dying(delta)
	if mode != "intro" and mode != "dying":
		_keep_in(delta)
		_contact()
	_tick_icicles(delta)
	for g in _trail:
		g[1] += delta
	_trail = _trail.filter(func(g): return g[1] < 0.6)
	fx.queue_redraw()


func _tick_intro(delta: float) -> void:
	modulate.a = clampf(_mt / INTRO, 0.0, 1.0)
	var to := player.global_position - global_position
	_dir = _dir.slerp(to.normalized(), 1.0 - exp(-2.0 * delta))
	_face()
	global_position += _dir * 60.0 * delta
	if _mt >= INTRO:
		modulate.a = 1.0
		_set_mode("drift")


## Circles at a distance, facing you, between attacks.
func _tick_drift(delta: float) -> void:
	var to := player.global_position - global_position
	var want := to - to.normalized() * 150.0 + to.normalized().orthogonal() * 40.0
	_dir = _dir.slerp(to.normalized(), 1.0 - exp(-3.0 * delta))
	_face()
	global_position += want.limit_length(1.0) * float(def.get("speed", 70)) * _far() * delta * clampf(want.length() / 40.0, 0.2, 1.0) * 1.6
	if _mt >= DRIFT * (0.7 if p2 else 1.0):
		_next_attack()


func _next_attack() -> void:
	var order := ["joust", "icicles", "zigzag", "joust", "icicles"]
	var m: String = order[_order % order.size()]
	_order += 1
	_runs = 0
	_thrown = 0
	_zig_side = 1.0 if _rng.randf() < 0.5 else -1.0
	_lock = (player.global_position - global_position).normalized()
	_set_mode(m)


# ------------------------------------------------------------------ joust
func _tick_joust(delta: float) -> void:
	if _mt < JOUST_TELL:                          # the tell: aims, draws back, the tusk glints
		_lock = _lock.slerp((player.global_position - global_position).normalized(), 1.0 - exp(-8.0 * delta))
		_dir = _lock
		_face()
		global_position -= _lock * 30.0 * delta
		return
	_dir = _lock
	_face()
	var sp := float(def.get("charge_speed2" if p2 else "charge_speed", 330)) * maxf(1.0, _far() * 0.8)
	global_position += _lock * sp * delta
	if _rng.randf() < delta * 30.0:
		_trail.append([_tip() - _lock * _rng.randf_range(0, 60), 0.0])
	var past := (global_position - player.global_position).dot(_lock)
	if past > 160.0 or _mt > JOUST_TELL + 1.6:
		_runs += 1
		if _runs >= JOUSTS + (1 if p2 else 0):
			_set_mode("drift")
		else:
			_lock = (player.global_position - global_position).normalized()
			_mt = 0.0


# ------------------------------------------------------------------ zig-zag
func _tick_zigzag(delta: float) -> void:
	if _mt < 0.35:
		_lock = (player.global_position - global_position).normalized()
		_dir = _lock
		_face()
		return
	var to := player.global_position - global_position
	var along := to.dot(_lock)
	if along > 0.0:                               # still closing in: keep the line pointed at you
		_lock = _lock.slerp(to.normalized(), 1.0 - exp(-1.5 * delta))
	var weave := sin((_mt - 0.35) * 5.5) * _zig_side
	var v := (_lock + _lock.orthogonal() * weave * 0.9).normalized()
	_dir = _dir.slerp(v, 1.0 - exp(-10.0 * delta))
	_face()
	global_position += _dir * float(def.get("zig_speed", 190)) * (1.25 if p2 else 1.0) * maxf(1.0, _far() * 0.8) * delta
	if along < -120.0 or _mt > 3.2:
		_set_mode("drift")


# ------------------------------------------------------------------ icicles
func _tick_throw(delta: float) -> void:
	var to := player.global_position - global_position
	_dir = _dir.slerp(to.normalized(), 1.0 - exp(-4.0 * delta))
	_face()
	if to.length() < 110.0:
		global_position -= to.normalized() * 50.0 * delta
	var n := int(def.get("icicles2" if p2 else "icicles", 4))
	var every := 0.22
	while _thrown < n and _mt > 0.5 + _thrown * every:
		_thrown += 1
		var spread := (_rng.randf() - 0.5) * 1.6
		var v := _dir.rotated(spread) * float(def.get("icicle_speed", 150))
		_icicles.append({"p": _tip(), "v": v, "t": 0.0, "home": float(def.get("icicle_home", 1.5))})
		world.dust.puff(_tip(), v * 0.2, Color(0.8, 0.95, 1.0), 2)
	if _thrown >= n and _mt > 0.5 + n * every + 0.4:
		_set_mode("drift")


func _tick_icicles(delta: float) -> void:
	var pp: Vector2 = player.global_position
	var sp := float(def.get("icicle_speed", 150))
	for ic in _icicles:
		ic.t += delta
		if ic.t < ic.home:                          # homing, then committed
			var want: Vector2 = (pp - ic.p).normalized() * sp * 1.1
			ic.v = (ic.v as Vector2).lerp(want, 1.0 - exp(-3.0 * delta))
		ic.p += ic.v * delta
		if (ic.p as Vector2).distance_to(pp) < 7.0:
			world.hurt_player(float(def.get("icicle_damage", 38)), ic.p, self, false)
			ic.t = 99.0
			for i in 6:
				world.dust.puff(ic.p, Vector2.from_angle(_rng.randf() * TAU) * 40.0, Color(0.85, 0.97, 1.0), 1)
	_icicles = _icicles.filter(func(ic): return ic.t < 4.0)


# ------------------------------------------------------------------ contact
func _tip() -> Vector2:
	return global_position + _dir * TUSK_TO


func _contact() -> void:
	var pp: Vector2 = player.global_position
	var a := global_position + _dir * TUSK_FROM
	var b := _tip()
	var c := Geometry2D.get_closest_point_to_segment(pp, a, b)
	if _tusk_cd <= 0.0 and c.distance_to(pp) < 7.0:
		_tusk_cd = 0.6
		world.hurt_player(float(def.get("tusk_damage", 65)), c, self, false)
		return
	if _body_cd <= 0.0 and world._hit_mask(sprite, pp, pp, 4.0):
		_body_cd = 0.5
		world.hurt_player(float(def.get("contact_damage", 40)), global_position, self, false)


## Never lost: kept inside the world, and if it stays far away it comes back round.
func _keep_in(delta: float) -> void:
	var T: float = world.TILE
	var lo := Vector2(T * 2.0, 24.0)
	var hi := Vector2(float(world.W) * T - T * 2.0, float(world.H) * T - T * 2.0)
	global_position = global_position.clamp(lo, hi)
	if global_position.distance_to(player.global_position) > LOST_PX:
		_lost += delta
		if _lost > 3.0:
			_lost = 0.0
			global_position = (player.global_position + Vector2(220.0 * (1.0 if _rng.randf() < 0.5 else -1.0), -60)).clamp(lo, hi)
			_set_mode("drift")
	else:
		_lost = 0.0


func _tick_dying(delta: float) -> void:
	rotation += delta * (0.5 + _mt)
	global_position += Vector2(0, 25) * delta
	_flash = 0.05 if fmod(_mt, 0.2) < 0.08 else 0.0
	if _rng.randf() < delta * 20.0:
		world.dust.puff(global_position + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0, 40),
				Vector2(0, -20), Color(0.9, 0.97, 1.0) if _rng.randf() < 0.6 else Color(1.0, 0.85, 0.3), 2)
	modulate.a = clampf(1.0 - (_mt - 1.6) / 0.8, 0.0, 1.0)
	if _mt > 2.4:
		_icicles.clear()
		world.big_boss_defeated(self)
		queue_free()


# ------------------------------------------------------------------ drawing
func _draw_fx() -> void:
	if mode == "joust" and _mt < JOUST_TELL:      # the tell: a glint running up the tusk + a faint line
		var k := _mt / JOUST_TELL
		var g := global_position + _dir * lerpf(TUSK_FROM, TUSK_TO, k)
		fx.draw_circle(g, 3.0, Color(1, 1, 1, 0.9))
		fx.draw_line(_tip(), _tip() + _lock * 260.0, Color(0.7, 0.92, 1.0, 0.18 * k), 3.0)
	for g in _trail:                              # frost glitter left by a charge
		var a := 1.0 - float(g[1]) / 0.6
		fx.draw_circle(g[0], 1.5, Color(0.85, 0.97, 1.0, 0.8 * a))
	for ic in _icicles:                           # ice shards: a pointed sliver with a pale trail
		var p: Vector2 = ic.p
		var d: Vector2 = (ic.v as Vector2).normalized()
		var n := d.orthogonal()
		fx.draw_line(p - d * 18.0, p, Color(0.7, 0.92, 1.0, 0.3), 3.0)
		fx.draw_colored_polygon(PackedVector2Array([p + d * 7.0, p + n * 2.2, p - d * 6.0, p - n * 2.2]), Color(0.75, 0.93, 1.0))
		fx.draw_line(p - d * 4.0, p + d * 6.0, Color(1, 1, 1, 0.95), 1.0)
		if ic.t < ic.home:
			fx.draw_circle(p, 4.5, Color(0.6, 0.9, 1.0, 0.25))
