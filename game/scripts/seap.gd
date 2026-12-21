extends Node2D
## S.E.A.P. (boss #7): a huge titanium probe, summoned when an Ocean's Bolt powers the broken beacon in
## the titanium lab on the Reef surface (world.tap_lab_beacon -> world.summon_big("seap")).
## The body is one side-on sprite sheet (art/creatures/seap.py: 4 eye frames, row 1 = corrupted),
## mirrored when it faces left, never rotated. Six spider legs (two per belly socket, the far one
## darker) are drawn here: each a 2-bone IK limb, knee up; `_spread` folds them (0) or spreads them (1).
## The two front legs end in claws.
## Attacks, in turn:
##   jet    legs fold away, the stern nozzles flare (JET_TELL s), then it zooms through where you
##          were at jet_speed; JETS runs (one more corrupted).
##   claw   it scuttles up to you, the front legs reach out and the claws snap (CLAW_SNAPS times,
##          one more when corrupted, every CLAW_CYCLE s, claw_damage / claw_damage2 within
##          CLAW_REACH px of a claw). A snap that lands ends the attack: it lets go and backs off.
##   laser  it stops, its eye charges (LASER_TELL s, a thin aim line), then a beam sweeps `sweep`
##          radians across you, laser_damage every laser_tick while it touches you (through rock).
## Every 1/20 of its health lost it sends out `probes` mini probes (seap_probe.gd, at most probe_cap).
## Below def.phase2 (1/3) it is corrupted: red eye, hotter wider laser that wobbles, faster jets,
## shorter pauses, jittery movement. Swims through rock; every hit ignores walls.
## Dies -> world.big_boss_defeated.

var world: Node2D
var player: Node2D
var def: Dictionary
var hp := 16000.0
var max_hp := 16000.0
var p2 := false
var dead := false
var sprite: Sprite2D
var glow: Sprite2D
var legs: Node2D
var fx: Node2D
var mode := "intro"
var _mt := 0.0
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _order := 0
var _flash := 0.0
var _face := 1.0                       # +1 faces right
var _flip_cd := 0.0
var _vel := Vector2.ZERO
var _lock := Vector2.RIGHT
var _runs := 0
var _spread := 1.0                     # legs: 0 folded, 1 spread
var _feet: Array = []                  # current foot positions (6)
var _claw_open := 0.0                  # 0 shut .. 1 open
var _snaps := 0
var _beam_a := 0.0                     # laser angle
var _beam_from := 0.0
var _beam_to := 0.0
var _beam_cd := 0.0
var _body_cd := 0.0
var _claw_cd := 0.0
var _next_probe := 0.0                 # hp at which the next pair comes out
var _probes: Array = []
var _lost := 0.0
var _home := Vector2.ZERO              # the beacon (intro beam)
var _sparks: Array = []                # [pos, vel, t]
const INTRO := 2.2
const DRIFT := 1.4
const JET_TELL := 0.6
const JETS := 2
const CLAW_SNAPS := 2
const CLAW_CYCLE := 1.0                # s per open-and-snap: the claws gape wide first (the tell)
const CLAW_REACH := 13.0
const LASER_TELL := 0.8
const LASER_SWEEP_T := 2.0
const LOST_PX := 560.0
const HOME_R := 220.0                  # past this from the beacon it starts leaning back toward it
const HOME_PULL := 0.75                # at most this share of its drift goes toward home
const BW := 112.0
const BH := 72.0


func setup(w: Node2D, d: Dictionary, at: Vector2, seed_v: int) -> void:
	world = w
	player = w.player
	def = d
	_rng.seed = seed_v
	max_hp = float(d.get("hp", 16000))
	hp = max_hp
	_next_probe = max_hp * 0.95
	_home = at
	global_position = at + Vector2(0, -230)
	add_to_group("creatures")
	legs = Node2D.new()
	legs.z_index = -1
	legs.draw.connect(_draw_legs)
	add_child(legs)
	sprite = Sprite2D.new()
	sprite.texture = d.tex
	sprite.hframes = int(d.get("frames", 4))
	sprite.vframes = int(d.get("rows", 2))
	add_child(sprite)
	var gp := str(d.get("file", "")).replace(".png", "_glow.png")
	if ResourceLoader.exists("res://" + gp):
		glow = Sprite2D.new()
		glow.texture = load("res://" + gp)
		glow.hframes = sprite.hframes
		glow.vframes = sprite.vframes
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = m
		add_child(glow)
	fx = Node2D.new()
	fx.top_level = true
	fx.z_index = 8
	fx.draw.connect(_draw_fx)
	add_child(fx)
	var light := PointLight2D.new()
	light.texture = world._light_tex
	light.color = Color(0.45, 0.85, 1.0)
	light.energy = 0.9
	light.texture_scale = 3.0
	light.name = "Light"
	add_child(light)
	modulate.a = 0.0
	for i in 6:
		_feet.append(global_position + Vector2(0, 30))


func is_boss() -> bool:
	return true


func hit_radius() -> float:
	return 44.0


func hurt(amount: float, from: Vector2, _knock: float) -> bool:
	if dead or mode == "intro":
		return false
	hp -= amount
	_flash = 0.08
	Game.dealt(amount)
	Game.popup.emit(global_position + Vector2(_rng.randf_range(-20, 20), -34), str(int(amount)), Color(1, 0.95, 0.4))
	for i in 2:
		_sparks.append([from.lerp(global_position, 0.6), Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(40, 110), 0.0])
	if hp <= 0.0:
		hp = 0.0
		dead = true
		Game.boss_hp(0.0)
		_kill_probes()
		_set_mode("dying")
		world._shake = 1.0
		return true
	while hp <= _next_probe and _next_probe > 0.0:
		_next_probe -= max_hp / 20.0
		_send_probes()
	if not p2 and hp <= max_hp * float(def.get("phase2", 1.0 / 3.0)):
		p2 = true
		world._shake = maxf(world._shake, 0.8)
		var l := get_node_or_null("Light") as PointLight2D
		if l:
			l.color = Color(1.0, 0.35, 0.35)
		Game.message("S.E.A.P. is CORRUPTED! Its eye burns red...", Color(1.0, 0.45, 0.45))
	Game.boss_hp(hp)
	return false


func leave() -> void:
	_kill_probes()
	queue_free()


func _set_mode(m: String) -> void:
	mode = m
	_mt = 0.0


## Local sprite px (frame coords) -> world position, mirrored when facing left.
func _px(p: Vector2) -> Vector2:
	var l := Vector2(p.x - BW * 0.5, p.y - BH * 0.5)
	l.x *= _face
	return global_position + l


func _eye() -> Vector2:
	var e: Array = def.get("eye", [88, 34])
	return _px(Vector2(e[0], e[1]))


func _turn_to(x: float) -> void:
	if _flip_cd > 0.0 or mode in ["jet", "laser"]:
		return
	var want := 1.0 if x > global_position.x else -1.0
	if want != _face and absf(x - global_position.x) > 50.0:
		_face = want
		_flip_cd = 0.9


# ------------------------------------------------------------------ main loop
func _process(delta: float) -> void:
	_t += delta
	_mt += delta
	_flash = maxf(0.0, _flash - delta)
	_flip_cd = maxf(0.0, _flip_cd - delta)
	_body_cd = maxf(0.0, _body_cd - delta)
	_claw_cd = maxf(0.0, _claw_cd - delta)
	_beam_cd = maxf(0.0, _beam_cd - delta)
	var f := int(_t * float(def.get("fps", 4)) * (2.0 if p2 else 1.0)) % 4
	sprite.frame = (4 if p2 else 0) + f
	sprite.flip_h = _face < 0.0
	sprite.modulate = Color(2.2, 2.2, 2.2) if _flash > 0.0 else Color.WHITE
	if glow:
		glow.frame = sprite.frame
		glow.flip_h = sprite.flip_h
	match mode:
		"intro": _tick_intro(delta)
		"drift": _tick_drift(delta)
		"jet": _tick_jet(delta)
		"claw": _tick_claw(delta)
		"laser": _tick_laser(delta)
		"dying": _tick_dying(delta)
	if mode != "intro" and mode != "dying":
		if p2:                                    # corrupted: twitchy
			global_position += Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * 40.0 * delta
		_keep_in(delta)
		_contact()
	_tick_legs(delta)
	_probes = _probes.filter(func(p): return is_instance_valid(p))
	for s in _sparks:
		s[2] += delta
		s[0] += s[1] * delta
		s[1] *= 0.92
	_sparks = _sparks.filter(func(s): return s[2] < 0.5)
	legs.queue_redraw()
	fx.queue_redraw()


func _tick_intro(delta: float) -> void:
	modulate.a = clampf(_mt / 0.8, 0.0, 1.0)
	var goal := _home + Vector2(0, -70)
	global_position = global_position.lerp(goal, 1.0 - exp(-2.2 * delta))
	_spread = clampf((_mt - 0.6) / 1.0, 0.0, 1.0)
	_turn_to(player.global_position.x)
	if _mt >= INTRO:
		modulate.a = 1.0
		_set_mode("drift")


## Walks the water at a distance from you, legs spread, between attacks.
func _tick_drift(delta: float) -> void:
	_spread = move_toward(_spread, 1.0, delta * 3.0)
	_turn_to(player.global_position.x)
	var to := player.global_position - global_position
	var want := to - to.normalized() * 150.0 + Vector2(0, -30)
	var hd := _home + Vector2(0, -60) - global_position  # it keeps to its lab: fights you, but drifts home
	var away := hd.length() - HOME_R
	if away > 0.0:
		want = want.lerp(hd, clampf(away / HOME_R, 0.0, HOME_PULL))
	var sp := float(def.get("speed", 65)) * _far()
	_vel = _vel.lerp(want.limit_length(1.0) * sp * clampf(want.length() / 30.0, 0.15, 1.6), 1.0 - exp(-3.0 * delta))
	global_position += _vel * delta
	if _mt >= DRIFT * (0.6 if p2 else 1.0):
		_next_attack()


func _far() -> float:
	var d := global_position.distance_to(player.global_position)
	return 1.0 + clampf((d - 200.0) / 200.0, 0.0, 1.0) * 1.5


func _next_attack() -> void:
	var order := ["jet", "laser", "claw", "jet", "claw", "laser"]
	var m: String = order[_order % order.size()]
	_order += 1
	_runs = 0
	_snaps = 0
	_lock = (player.global_position - global_position).normalized()
	_set_mode(m)


# ------------------------------------------------------------------ jet
func _tick_jet(delta: float) -> void:
	_spread = move_toward(_spread, 0.0, delta * 4.0)
	if _mt < JET_TELL:                               # nozzles flare, it backs off, aiming
		_lock = _lock.slerp((player.global_position - global_position).normalized(), 1.0 - exp(-8.0 * delta))
		_face = 1.0 if _lock.x >= 0.0 else -1.0
		global_position -= _lock * 25.0 * delta
		if _rng.randf() < delta * 30.0:
			_jet_puff(0.4)
		return
	var sp := float(def.get("jet_speed2" if p2 else "jet_speed", 360)) * maxf(1.0, _far() * 0.8)
	global_position += _lock * sp * delta
	_jet_puff(1.0)
	var past := (global_position - player.global_position).dot(_lock)
	if past > 170.0 or _mt > JET_TELL + 1.5:
		_runs += 1
		if _runs >= JETS + (1 if p2 else 0):
			_vel = _lock * 80.0
			_set_mode("drift")
		else:
			_lock = (player.global_position - global_position).normalized()
			_mt = JET_TELL * 0.4                     # a shorter tell between runs
			world._shake = maxf(world._shake, 0.3)


func _jet_puff(k: float) -> void:
	var col := Color(1.0, 0.4, 0.4) if p2 else Color(0.5, 0.9, 1.0)
	for ny in [26.0, 40.0]:
		var n := _px(Vector2(0, ny))
		world.dust.puff(n, Vector2(-_face * 120.0 * k, _rng.randf_range(-15, 15)), col, 1)


# ------------------------------------------------------------------ claw
func _claw_tips() -> Array:
	return [_feet[0], _feet[1]]


func _tick_claw(delta: float) -> void:
	_spread = move_toward(_spread, 1.0, delta * 4.0)
	_turn_to(player.global_position.x)
	var to := player.global_position - global_position
	var goal := player.global_position - Vector2(_face * 70.0, 10.0)
	var sp := float(def.get("speed", 65)) * 2.2 * (1.2 if p2 else 1.0)
	global_position = global_position.move_toward(goal, sp * delta)
	var near := to.length() < 120.0
	var cyc := fmod(_mt, CLAW_CYCLE) / CLAW_CYCLE
	_claw_open = clampf(sin(cyc * PI) * 1.4, 0.0, 1.0) if near else move_toward(_claw_open, 0.4, delta * 2.0)
	if near and cyc > 0.82 and _claw_cd <= 0.0:          # SNAP
		_claw_cd = CLAW_CYCLE * 0.6
		_snaps += 1
		world._shake = maxf(world._shake, 0.25)
		for tip in _claw_tips():
			world.dust.puff(tip, Vector2(0, -10), Color(0.85, 0.9, 1.0), 2)
			if (tip as Vector2).distance_to(player.global_position) < CLAW_REACH:
				world.hurt_player(float(def.get("claw_damage2" if p2 else "claw_damage", 50)), tip, self, false)
				_body_cd = maxf(_body_cd, 0.8)              # no body hit stacked on the snap
				_snaps = 99                                 # it got you: let go and back off
				break
	if _snaps >= CLAW_SNAPS + (1 if p2 else 0) or _mt > 5.0:
		_claw_open = 0.0
		_set_mode("drift")


# ------------------------------------------------------------------ laser
func _tick_laser(delta: float) -> void:
	_spread = move_toward(_spread, 1.0, delta * 3.0)
	var to := player.global_position - _eye()
	if _mt < LASER_TELL:
		_turn_to(player.global_position.x)
		if to.length() < 120.0:
			global_position -= to.normalized() * 60.0 * delta
		var sw := float(def.get("sweep2" if p2 else "sweep", 1.4))
		var side := 1.0 if _rng.randf() < 0.5 else -1.0
		_beam_from = to.angle() - sw * 0.5 * side
		_beam_to = to.angle() + sw * 0.5 * side
		_beam_a = _beam_from
		return
	var k := clampf((_mt - LASER_TELL) / LASER_SWEEP_T, 0.0, 1.0)
	_beam_a = lerp_angle(_beam_from, _beam_to, k * k * (3.0 - 2.0 * k))
	if p2:                                           # corrupted: the beam shudders and wanders
		_beam_a += sin(_t * 23.0) * 0.07 + sin(_t * 7.0) * 0.12
	var a := _eye()
	var b := a + Vector2.from_angle(_beam_a) * float(def.get("laser_range", 420))
	var pp: Vector2 = player.global_position
	if _beam_cd <= 0.0 and Geometry2D.get_closest_point_to_segment(pp, a, b).distance_to(pp) < (8.0 if p2 else 6.0):
		_beam_cd = float(def.get("laser_tick", 0.2))
		world.hurt_player(float(def.get("laser_damage2" if p2 else "laser_damage", 30)), a, self, false)
	if _rng.randf() < delta * 25.0:                  # where it scorches
		var hit := a.lerp(b, _rng.randf())
		world.dust.puff(hit, Vector2(0, -12), Color(1.0, 0.5, 0.5) if p2 else Color(0.6, 0.95, 1.0), 1)
	if k >= 1.0 and _mt > LASER_TELL + LASER_SWEEP_T + 0.25:
		_set_mode("drift")


# ------------------------------------------------------------------ legs
## Foot targets: spread = stepping out and down from each socket (front legs reach toward you when
## clawing); folded = tucked up under the hull.
func _tick_legs(delta: float) -> void:
	var socks: Array = def.get("sockets", [[34, 52], [54, 55], [74, 52]])
	var reach := float(def.get("leg_reach", 46))
	for i in 6:
		var si: int = 2 - int(i / 2)                     # legs 0,1 = socket 2 (front, claws), then middle, rear
		var far: bool = i % 2 == 1
		var hip := _px(Vector2(socks[si][0], socks[si][1]))
		var out := Vector2(_face * (si - 1) * 0.8, 1.0).normalized()
		var step := sin(_t * 4.0 + i * 1.7) * 6.0 * _spread
		var spread_p := hip + out * reach + Vector2(_face * step, -absf(step) * 0.5)
		if far:
			spread_p += Vector2(-_face * 6.0, -4.0)
		var fold_p := hip + Vector2(-_face * 6.0, 8.0)
		var goal := fold_p.lerp(spread_p, _spread)
		if si == 2 and mode == "claw":
			var to := player.global_position - hip
			goal = hip + to.limit_length(reach * 1.35) + Vector2(0, -6.0 if far else 4.0)
		if mode == "jet" and _mt >= JET_TELL:
			goal = fold_p
		_feet[i] = (_feet[i] as Vector2).lerp(goal, 1.0 - exp(-14.0 * delta))


func _knee(hip: Vector2, foot: Vector2, l1: float, l2: float, up: float) -> Vector2:
	var d := hip.distance_to(foot)
	d = clampf(d, 1.0, l1 + l2 - 0.5)
	var a := (l1 * l1 + d * d - l2 * l2) / (2.0 * d)
	var h := sqrt(maxf(0.0, l1 * l1 - a * a))
	var dir := (foot - hip).normalized()
	var mid := hip + dir * a
	var n := dir.orthogonal()
	if n.y > 0.0:
		n = -n                                       # knee up, like a spider
	return mid + n * h * up


func _draw_legs() -> void:
	var socks: Array = def.get("sockets", [[34, 52], [54, 55], [74, 52]])
	var reach := float(def.get("leg_reach", 46))
	var order := [1, 3, 5, 0, 2, 4]                   # far legs first (behind)
	for i in order:
		var si: int = 2 - int(i / 2)
		var far: bool = i % 2 == 1
		var hip := _px(Vector2(socks[si][0], socks[si][1]))
		var foot: Vector2 = _feet[i]
		var knee := _knee(hip, foot, reach * 0.62, reach * 0.62, 1.0)
		var dk := 0.55 if far else 1.0
		var base := Color(0.53, 0.59, 0.66) * dk
		var hi := Color(0.78, 0.84, 0.9) * dk
		var line := Color(0.12, 0.14, 0.18)
		base.a = 1.0
		hi.a = 1.0
		var A := to_local(hip).round()
		var K := to_local(knee).round()
		var F := to_local(foot).round()
		legs.draw_line(A, K, line, 6.0)
		legs.draw_line(K, F, line, 5.0)
		legs.draw_line(A, K, base, 4.0)
		legs.draw_line(K, F, base, 3.0)
		legs.draw_line(A + Vector2(0, -1), K + Vector2(0, -1), hi, 1.0)
		legs.draw_circle(K, 3.5, line)
		legs.draw_circle(K, 2.5, base)
		legs.draw_circle(K + Vector2(-0.5, -0.5), 1.0, hi)
		var gl := Color(1.0, 0.35, 0.35) if p2 else Color(0.45, 0.9, 1.0)
		legs.draw_circle(K, 1.0, gl * Color(1, 1, 1, 0.9 * dk))
		if si == 2:                                  # claws: two pincer blades round the foot
			var d := (foot - knee).normalized()
			var n := d.orthogonal()
			var o := 0.25 + _claw_open * 0.6
			for s in [-1.0, 1.0]:
				var tip: Vector2 = F + (d.rotated(s * o)) * 11.0
				var mid: Vector2 = F + d * 5.0 + n * s * (3.0 + _claw_open * 2.0)
				legs.draw_colored_polygon(PackedVector2Array([F + n * s * 1.5, mid, tip, F + d * 3.0]), line)
				legs.draw_line(F + n * s * 1.0, mid, base, 2.0)
				legs.draw_line(mid, tip, hi, 1.0)
		else:                                        # a pointed foot
			var d2 := (foot - knee).normalized()
			legs.draw_line(F, F + d2 * 4.0, line, 3.0)
			legs.draw_line(F, F + d2 * 3.0, base, 1.0)


# ------------------------------------------------------------------ probes
func _send_probes() -> void:
	var n := int(def.get("probes", 2))
	for k in n:
		if _probes.size() >= int(def.get("probe_cap", 8)):
			return
		var pd: Dictionary = Game.creatures.get("seap_probe", {})
		if pd.is_empty():
			return
		var p := Node2D.new()
		p.set_script(load("res://scripts/seap_probe.gd"))
		world.creature_root.add_child(p)
		p.setup(world, pd, _px(Vector2(_rng.randf_range(30, 80), 52)), self)
		_probes.append(p)
	for i in 6:
		world.dust.puff(global_position + Vector2(0, 20), Vector2.from_angle(_rng.randf() * TAU) * 60.0, Color(0.7, 0.85, 1.0), 1)


func _kill_probes() -> void:
	for p in _probes:
		if is_instance_valid(p):
			p.call("die")
	_probes.clear()


# ------------------------------------------------------------------ contact / bounds
func _contact() -> void:
	var pp: Vector2 = player.global_position
	if _body_cd <= 0.0 and world._hit_mask(sprite, pp, pp, 3.0):
		_body_cd = 0.5
		var dmg := float(def.get("contact_damage", 55))
		if mode == "jet" and _mt >= JET_TELL:
			dmg *= 1.4
		world.hurt_player(dmg, global_position, self, false)


func _keep_in(delta: float) -> void:
	var T: float = world.TILE
	var lo := Vector2(T * 2.0, 40.0)
	var hi := Vector2(float(world.W) * T - T * 2.0, float(world.H) * T - T * 2.0)
	global_position = global_position.clamp(lo, hi)
	if global_position.distance_to(player.global_position) > LOST_PX:
		_lost += delta
		if _lost > 3.0:
			_lost = 0.0                              # back in, on the lab's side of you
			var side := signf(_home.x - player.global_position.x)
			if side == 0.0:
				side = 1.0
			global_position = (player.global_position + Vector2(240.0 * side, -80)).clamp(lo, hi)
			_set_mode("drift")
	else:
		_lost = 0.0


func _tick_dying(delta: float) -> void:
	_spread = move_toward(_spread, 0.0, delta * 1.5)
	global_position += Vector2(_rng.randf_range(-1, 1) * 30.0, 22.0) * delta
	_flash = 0.05 if fmod(_mt, 0.18) < 0.07 else 0.0
	if _rng.randf() < delta * 14.0:
		var at := global_position + Vector2(_rng.randf_range(-48, 48), _rng.randf_range(-24, 24))
		for i in 5:
			world.dust.puff(at, Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(30, 90),
					Color(1.0, 0.7, 0.3) if _rng.randf() < 0.5 else Color(0.6, 0.9, 1.0), 1)
		world._shake = maxf(world._shake, 0.3)
	modulate.a = clampf(1.0 - (_mt - 2.0) / 0.8, 0.0, 1.0)
	if _mt > 2.8:
		world.big_boss_defeated(self)
		queue_free()


# ------------------------------------------------------------------ drawing
func _draw_fx() -> void:
	var gl := Color(1.0, 0.3, 0.35) if p2 else Color(0.45, 0.9, 1.0)
	if mode == "intro":                              # the beacon's beam holding it as it arrives
		var k := 1.0 - clampf((_mt - 1.4) / 0.8, 0.0, 1.0)
		fx.draw_line(_home, global_position, Color(0.5, 0.9, 1.0, 0.25 * k), 14.0)
		fx.draw_line(_home, global_position, Color(0.8, 1.0, 1.0, 0.7 * k), 4.0)
		fx.draw_line(_home, global_position, Color(1, 1, 1, 0.9 * k), 1.0)
	if mode == "jet":
		var k2 := clampf(_mt / JET_TELL, 0.0, 1.0)
		for ny in [26.0, 40.0]:
			var n := _px(Vector2(0, ny))
			var len := (10.0 + 8.0 * sin(_t * 40.0)) * k2 * (2.2 if _mt >= JET_TELL else 1.0)
			var back := Vector2(-_face, 0)
			fx.draw_colored_polygon(PackedVector2Array([n + Vector2(0, -4), n + back * len, n + Vector2(0, 4)]), gl * Color(1, 1, 1, 0.6))
			fx.draw_colored_polygon(PackedVector2Array([n + Vector2(0, -2), n + back * len * 0.6, n + Vector2(0, 2)]), Color(1, 1, 1, 0.85))
		if _mt < JET_TELL:
			fx.draw_line(global_position, global_position + _lock * 300.0, gl * Color(1, 1, 1, 0.15 * k2), 3.0)
	if mode == "laser":
		var e := _eye()
		if _mt < LASER_TELL:                         # charging: the eye swells, a thin aim line
			var k3 := _mt / LASER_TELL
			fx.draw_circle(e, 4.0 + 8.0 * k3, gl * Color(1, 1, 1, 0.35 * k3))
			fx.draw_circle(e, 2.0 + 3.0 * k3, Color(1, 1, 1, 0.8 * k3))
			var ta := (player.global_position - e).angle()
			fx.draw_line(e, e + Vector2.from_angle(ta) * 400.0, gl * Color(1, 1, 1, 0.25 * k3), 1.0)
		elif _mt < LASER_TELL + LASER_SWEEP_T + 0.25:
			var b := e + Vector2.from_angle(_beam_a) * float(def.get("laser_range", 420))
			var w := (1.4 if p2 else 1.0) * (0.85 + 0.15 * sin(_t * 50.0))
			fx.draw_line(e, b, gl * Color(1, 1, 1, 0.22), 18.0 * w)
			fx.draw_line(e, b, gl * Color(1, 1, 1, 0.55), 9.0 * w)
			fx.draw_line(e, b, gl.lightened(0.5), 5.0 * w)
			fx.draw_line(e, b, Color(1, 1, 1), 2.0 * w)
			fx.draw_circle(e, 9.0 * w, gl * Color(1, 1, 1, 0.5))
			fx.draw_circle(e, 5.0 * w, Color(1, 1, 1, 0.9))
			fx.draw_circle(b, 6.0 * w, gl * Color(1, 1, 1, 0.4))
	for s in _sparks:
		var a := 1.0 - float(s[2]) / 0.5
		fx.draw_line(s[0], s[0] - (s[1] as Vector2) * 0.03, Color(1.0, 0.9, 0.5, a), 1.0)
