extends Node2D
## The Narwhal King (boss, after the Dark Goliath; easier than the Voltwing). Summoned by killing
## a crowned Royal Narwhal Calf (world.creature_killed -> world.summon_big("narwhal_king")).
## One side-on sprite (faces right, 16 swim frames x 7 bend rows) eased round to its heading, mirrored when
## heading left; its tail trails on a spring through the bend rows.
## Attacks, in turn:
##   joust   it lowers its tusk and draws back (JOUST_TELL s, the tusk glints), then charges in a
##           straight line through where you were at charge_speed, JOUSTS runs.
##   zigzag  it rushes in weaving left and right across its line to you (zig_speed), then
##           carries on past.
##   icicles it hangs back and raises `icicles` (3) ice crystals around you, crystal_dist px off;
##           one after another they lock onto you and shoot across the screen on that slant.
## The tusk (a segment along its heading) hits for tusk_damage, the body for contact_damage.
## Swims through rock; every hit ignores walls. Far from you it swims faster (like the Voltwing).
## Below def.phase2 of its health: faster charges, crystals form and fly faster. Dies -> world.big_boss_defeated.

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
var _icicles: Array = []               # ice crystals {p, d, t, fire, v}
var _thrown := 0
var _tusk_cd := 0.0
var _body_cd := 0.0
var _lost := 0.0
var _crystal: Texture2D                # narwhal_king_crystal.png (32 angles)
var _trail: Array = []                 # ice glints left behind a charge: [pos, t]
const INTRO := 1.4
const DRIFT := 1.3
const JOUST_TELL := 0.55
const JOUSTS := 2
const TUSK_FROM := 27.0                # px from the centre along the heading
const TUSK_TO := 114.0
const TUSK_SHIFT := 7.0                # narwhal_king.py TUSK_EXTRA / 2: the frame is wider for the long tusk
const TURN_EASE := 12.0                # how fast the drawn body swings round to its heading
const TURN_ROWS := 3                   # narwhal_king.py TURN_ROWS: bend rows each way of the straight row
const TAIL_K := 38.0                   # tail spring stiffness (how hard it is pulled in line behind the head)
const TAIL_D := 8.0                    # tail damping (a little under critical: it whips past straight once)
const TAIL_FULL := 0.55                # radians of head-tail lag drawn as the strongest bend
var _ang := 0.0                        # drawn heading (eased toward _dir)
var _tail := 0.0                       # the tail's heading, lagging _ang on a spring
var _tail_v := 0.0
var _ph := 0.0                         # swim cycle (frames), faster the faster it swims
var _vel := Vector2.ZERO
var _last := Vector2.ZERO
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
	sprite.vframes = int(d.get("vframes", 1))
	sprite.offset = Vector2(TUSK_SHIFT, 0)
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
	_ang = _dir.angle()
	_tail = _ang
	_last = at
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
	pass                                            # the drawn pose is set in _animate


## Lively motion: the body swings round to its heading (mirrored at once when it heads left) and
## its tail trails behind on a spring: the lag between head and tail picks a pre-drawn bend row
## (narwhal_king.py curve: TURN_ROWS each way), so it arcs through turns, whips a little past
## straight and settles. Flukes beat faster the faster it swims; it bobs gently when slow.
func _animate(delta: float) -> void:
	if delta > 0.0:
		_vel = _vel.lerp((global_position - _last) / delta, 1.0 - exp(-10.0 * delta))
	_last = global_position
	var spd := _vel.length()
	if mode != "dying":
		_ang = lerp_angle(_ang, _dir.angle(), 1.0 - exp(-TURN_EASE * delta))
	rotation = _ang
	var left := cos(_ang) < 0.0
	sprite.flip_v = left                                          # heading left: mirrored, not upside down
	_tail_v += (angle_difference(_tail, _ang) * TAIL_K - _tail_v * TAIL_D) * delta
	_tail += _tail_v * delta
	var lag := angle_difference(_tail, _ang)                      # head turned past the tail: + = tail swung down
	if absf(lag) > 1.2:                                           # never more than the strongest bend can show
		_tail = _ang - signf(lag) * 1.2
	var c := clampf(lag / TAIL_FULL, -1.0, 1.0) * TURN_ROWS
	if left:
		c = -c
	var rows := int(def.get("vframes", 1))
	sprite.position = Vector2(0, sin(_t * 2.3) * 1.5 * (1.0 - clampf(spd / 250.0, 0.0, 1.0)))
	var fps := float(def.get("fps", 10))
	_ph += delta * fps * clampf(0.55 + spd / 140.0, 0.55, 2.6)
	var row := clampi(roundi(c) + TURN_ROWS, 0, rows - 1) if rows > 1 else 0
	sprite.frame = row * sprite.hframes + int(_ph) % sprite.hframes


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
	_animate(delta)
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


# ------------------------------------------------------------------ ice crystals
## It hangs back and raises `icicles` great ice crystals out of the water around you (crystal_dist
## px away, spread round you); each forms for crystal_form s, turning to aim at you, then one after
## another they lock onto where you are and shoot across the screen on that slant.
func _tick_throw(delta: float) -> void:
	var to := player.global_position - global_position
	_dir = _dir.slerp(to.normalized(), 1.0 - exp(-4.0 * delta))
	if to.length() < 150.0:
		global_position -= to.normalized() * 50.0 * delta
	var n := int(def.get("icicles", 3))
	if _thrown == 0 and _mt > 0.3:
		_thrown = n
		var base := _rng.randf() * TAU
		var form := float(def.get("crystal_form", 0.85)) * (0.75 if p2 else 1.0)
		var dist := float(def.get("crystal_dist", 150))
		for i in n:
			var a := base + TAU * float(i) / float(n) + _rng.randf_range(-0.35, 0.35)
			var p: Vector2 = player.global_position + Vector2.from_angle(a) * dist * _rng.randf_range(0.9, 1.15)
			var d := (player.global_position - p).normalized()
			_icicles.append({"p": p, "d": d, "t": 0.0, "fire": form + float(i) * (0.22 if p2 else 0.3), "v": Vector2.ZERO})
			world.dust.puff(p, Vector2(0, -12), Color(0.8, 0.95, 1.0), 3)
	if _thrown > 0 and _icicles.is_empty() or _mt > 6.0:
		_set_mode("drift")


func _tick_icicles(delta: float) -> void:
	var pp: Vector2 = player.global_position
	var sp := float(def.get("icicle_speed", 280)) * (1.2 if p2 else 1.0)
	for ic in _icicles:
		ic.t += delta
		if ic.t < ic.fire:                          # forming: turns to aim at you
			ic.d = (ic.d as Vector2).slerp((pp - ic.p).normalized(), 1.0 - exp(-6.0 * delta))
			continue
		if ic.v == Vector2.ZERO:                    # launch: locked on where you are now
			ic.d = (pp - ic.p).normalized()
			ic.v = ic.d * sp
			world.dust.puff(ic.p, -(ic.v as Vector2) * 0.15, Color(0.85, 0.97, 1.0), 3)
		ic.p += ic.v * delta
		if ic.t - ic.fire < 0.05 or _rng.randf() < delta * 25.0:
			_trail.append([ic.p - (ic.d as Vector2) * 14.0, 0.0])
		var d: Vector2 = ic.d
		var c := Geometry2D.get_closest_point_to_segment(pp, ic.p - d * 12.0, ic.p + d * 16.0)
		if c.distance_to(pp) < 8.0:
			world.hurt_player(float(def.get("icicle_damage", 38)), ic.p, self, false)
			ic.t = 99.0
			for i in 8:
				world.dust.puff(ic.p, Vector2.from_angle(_rng.randf() * TAU) * 50.0, Color(0.85, 0.97, 1.0), 1)
	_icicles = _icicles.filter(func(ic): return ic.t < ic.fire + 2.4)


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
	_ang += delta * (0.5 + _mt)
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
	if _crystal == null:
		_crystal = load("res://assets/creatures/narwhal_king_crystal.png")
	var cs := float(_crystal.get_height())
	for ic in _icicles:                           # ice crystals: a 32-angle sheet, never rotated
		var p: Vector2 = ic.p
		var d: Vector2 = ic.d
		var k := clampf(ic.t / 0.35, 0.0, 1.0)      # fades in as it forms
		if ic.v == Vector2.ZERO and ic.fire - ic.t < 0.35:   # about to fly: its path glints
			fx.draw_line(p, p + d * 320.0, Color(0.75, 0.93, 1.0, 0.22 * (1.0 - (ic.fire - ic.t) / 0.35)), 2.0)
		if ic.v == Vector2.ZERO:
			fx.draw_circle(p, 9.0 + sin(ic.t * 18.0) * 1.5, Color(0.6, 0.9, 1.0, 0.18 * k))
		var idx := posmod(roundi(d.angle() / (TAU / 32.0)), 32)
		var at := Vector2(roundf(p.x - cs / 2.0), roundf(p.y - cs / 2.0))
		fx.draw_texture_rect_region(_crystal, Rect2(at, Vector2(cs, cs)), Rect2(idx * cs, 0, cs, cs), Color(1, 1, 1, k))
