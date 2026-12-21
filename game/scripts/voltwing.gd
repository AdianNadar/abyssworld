extends Node2D
## Voltwing (boss #4): a colossal electric manta ray, drawn flat from above and turned to its
## heading (sprite faces right). Summoned with the Ray Whistle (world.summon_boss "voltwing").
## Nothing it does is stopped by rock (hurt_player walls = false), and it swims through rock.
## Attacks, in turn (phase 2 drops the ball lightning):
##   beam   first a dash straight at you (rush: a 0.3 s tell, then it closes to rush_stop px), then
##          it spins a full turn until it faces you, holds 0.5 s (a crackling tell), then a voltage
##          beam (beam_width px wide, beam_len long) shoots from its head and sweeps a full circle
##          round it at beam_spin deg/s (beam_spin2 in phase 2): swim round ahead of it.
##   ball   it stays still and calls ball lightning that hunts you for ball_time s, exploding when
##          it reaches you (or when its time runs out).
##   glide  it locks onto the angle to you and glides straight through, back and forth (3 runs),
##          never steering once a run has begun.
## Bolts, on their own timer all fight long (bolt_every s, bolt_every2 in phase 2): a lightning
## bolt strikes straight down where you were bolt_lag s ago, if you're within bolt_range px:
## the bolt line hurts most, its blast less. Phase 2 below def.phase2 of its health: faster.
## Far from you (past far_from px) it swims faster, up to far_k x at twice that distance.
## Touching it hurts (contact_damage). Dies -> world.voltwing_defeated (def.drops).

var world: Node2D
var player: Node2D
var def: Dictionary
var hp := 6500.0
var max_hp := 6500.0
var p2 := false
var dead := false
var sprite: Sprite2D                    # the one showing (hit tests use it)
var top: Sprite2D                       # flat from above: the beam (spin, aim, beam)
var side: Sprite2D                      # side-on: everything else
var _k := 2.0                           # body size against the old 112 px art: beam origin, hit radius
var fx: Node2D                          # beam, ball lightning and bolts, drawn in world space
var mode := "intro"
var _mt := 0.0                          # time in the current mode
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _order := 0                         # next attack in the cycle
var _flash := 0.0
var vel := Vector2.ZERO
# beam
var _spin_from := 0.0
var _spin_to := 0.0
var _beam_a := 0.0
var _beam_dir := 1.0
var _beam_turned := 0.0
# ball lightning: [pos, vel, life]
var _balls: Array = []
var _booms: Array = []                  # [pos, t] explosion flashes
# glide
var _runs := 0
var _glide_dir := Vector2.RIGHT
var _glide_from := Vector2.ZERO
# bolts
var _bolt_t := 3.0
var _trail: Array = []                  # [msec, pos] of the player, for the lag
var _bolts: Array = []                  # [pos, t, seed]
const INTRO := 1.6
const DRIFT := 1.6
const RUNS := 3
const MOUTH := 70.0                     # px ahead of the centre: the mouth (the beam comes out of it)


func setup(w: Node2D, d: Dictionary, at: Vector2, seed_v: int) -> void:
	world = w
	player = w.player
	def = d
	_rng.seed = seed_v
	max_hp = float(d.get("hp", 6500))
	hp = max_hp
	global_position = at
	add_to_group("creatures")
	var sk := float(d.get("scale", 1.0))           # the art is drawn full size: normally 1
	top = Sprite2D.new()
	top.texture = d.tex
	top.hframes = int(d.get("frames", 6))
	top.scale = Vector2(sk, sk)
	add_child(top)
	side = Sprite2D.new()
	side.texture = load("res://" + str(d.get("side", "assets/creatures/voltwing_side.png")))
	side.hframes = int(d.get("side_frames", 8))
	side.scale = Vector2(sk, sk)
	add_child(side)
	_view(false)
	fx = Node2D.new()
	fx.top_level = true
	fx.z_index = 8
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fx.material = m
	fx.draw.connect(_draw_fx)
	add_child(fx)
	var light := PointLight2D.new()
	light.texture = world._light_tex
	light.color = Color(0.6, 0.9, 1.0)
	light.energy = 1.2
	light.texture_scale = 3.0
	add_child(light)
	modulate.a = 0.0
	rotation = (player.global_position - at).angle()


## Flat from above for the beam, side-on otherwise.
func _view(flat: bool) -> void:
	top.visible = flat
	side.visible = not flat
	sprite = top if flat else side


func is_boss() -> bool:
	return true


# ------------------------------------------------------------------ damage taken
func hit_radius() -> float:
	return 40.0 * _k


func hurt(amount: float, from: Vector2, _knock: float) -> bool:
	if dead or mode == "intro":
		return false
	hp -= amount
	_flash = 0.08
	Game.dealt(amount)
	Game.popup.emit(global_position + Vector2(_rng.randf_range(-14, 14), -30), str(int(amount)), Color(1, 0.95, 0.4))
	world.dust.puff(from.lerp(global_position, 0.7), Vector2(0, -10), Color(0.7, 0.95, 1.0), 3)
	if hp <= 0.0:
		hp = 0.0
		dead = true
		Game.boss_hp(0.0)
		_set_mode("dying")
		world._shake = 1.0
		return true
	if not p2 and hp <= max_hp * float(def.get("phase2", 1.0 / 3.0)):
		p2 = true
		world._shake = maxf(world._shake, 0.8)
		Game.message("Voltwing surges with power!", Color(1.0, 0.95, 0.4))
		_balls.clear()                                   # no more ball lightning
	Game.boss_hp(hp)
	return false


# ------------------------------------------------------------------ main loop
func _set_mode(m: String) -> void:
	mode = m
	_mt = 0.0


func _process(delta: float) -> void:
	_t += delta
	_mt += delta
	_flash = maxf(0.0, _flash - delta)
	sprite.frame = int(_t * float(def.get("fps", 4)) * (1.6 if mode in ["glide", "rush"] else 1.0)) % sprite.hframes
	sprite.modulate = Color(2.0, 2.0, 2.0) if _flash > 0.0 else Color.WHITE
	_view(mode in ["spin", "aim", "beam"])
	side.flip_v = cos(rotation) < 0.0                       # side-on, facing left: mirrored, not upside down
	_trail.append([Time.get_ticks_msec(), player.global_position])
	while _trail.size() > 2 and Time.get_ticks_msec() - int(_trail[1][0]) > 1500:
		_trail.pop_front()
	match mode:
		"intro": _tick_intro(delta)
		"drift": _tick_drift(delta)
		"spin": _tick_spin(delta)
		"aim": _tick_aim(delta)
		"beam": _tick_beam(delta)
		"ball": _tick_ball_mode(delta)
		"glide": _tick_glide(delta)
		"rush": _tick_rush(delta)
		"dying": _tick_dying(delta)
	if mode != "intro" and mode != "dying":
		_keep_in(delta)
		_tick_bolts(delta)
		_contact()
	_tick_balls(delta)
	_tick_fx(delta)
	fx.queue_redraw()


## Never leaves the world (it used to glide out of the top and the bar stayed with nothing
## there): held inside the edges, and if it stays LOST_PX away for LOST_T s it reappears
## just off screen above you and drifts back into its attack cycle.
const TOP_PAD := 24.0
const LOST_PX := 520.0
const LOST_T := 3.0
var _lost := 0.0

func _keep_in(delta: float) -> void:
	var T: float = world.TILE
	var lo := Vector2(T * 2.0, TOP_PAD)
	var hi := Vector2(float(world.W) * T - T * 2.0, float(world.H) * T - T * 2.0)
	global_position = global_position.clamp(lo, hi)
	if global_position.distance_to(player.global_position) > LOST_PX:
		_lost += delta
		if _lost > LOST_T:
			_lost = 0.0
			var at: Vector2 = player.global_position + Vector2(_rng.randf_range(-120, 120), -140)
			global_position = at.clamp(lo, hi)
			world.dust.puff(global_position, Vector2(0, 10), Color(0.7, 0.95, 1.0), 12)
			_set_mode("drift")
	else:
		_lost = 0.0


func _speed() -> float:
	return float(def.get("speed", 60)) * (1.5 if p2 else 1.0) * _far()


## Swimming off doesn't work: past far_from px it closes in faster, up to far_k x at twice that.
func _far() -> float:
	var f := float(def.get("far_from", 160))
	var d := global_position.distance_to(player.global_position)
	return 1.0 + clampf((d - f) / f, 0.0, 1.0) * (float(def.get("far_k", 2.5)) - 1.0)


func _face(to_angle: float, rate: float, delta: float) -> void:
	rotation = rotate_toward(rotation, to_angle, rate * delta)


func _tick_intro(delta: float) -> void:
	modulate.a = minf(1.0, _mt / INTRO)
	global_position += Vector2(0, 30) * delta                # glides down out of the water above
	_face((player.global_position - global_position).angle(), 2.0, delta)
	if _mt >= INTRO:
		_set_mode("drift")


## Between attacks: circles in toward a spot beside you, facing you.
func _tick_drift(delta: float) -> void:
	var to := player.global_position - global_position
	var want := player.global_position - to.normalized() * 110.0 + Vector2(0, -10)
	vel = vel.lerp((want - global_position).limit_length(_speed() * 1.6), 1.0 - exp(-2.0 * delta))
	global_position += vel * delta
	_face(to.angle(), 2.5, delta)
	if _mt >= DRIFT * (0.7 if p2 else 1.0):
		_next_attack()


func _next_attack() -> void:
	var cycle := ["beam", "glide"] if p2 else ["beam", "ball", "glide"]
	var a: String = cycle[_order % cycle.size()]
	_order += 1
	vel = Vector2.ZERO
	match a:
		"beam":                                          # always a dash at you first, then the spin
			_glide_dir = (player.global_position - global_position).normalized()
			_glide_from = global_position
			rotation = _glide_dir.angle()
			_set_mode("rush")
		"ball":
			_balls.append([global_position + Vector2.from_angle(rotation) * 34.0 * _k, Vector2.ZERO, float(def.get("ball_time", 5.0))])
			world._shake = maxf(world._shake, 0.3)
			_set_mode("ball")
		"glide":
			_runs = 0
			_start_run()
			_set_mode("glide")


# ------------------------------------------------------------------ beam
## The dash before the beam: a short tell, then straight at you (steering a little), stopping
## rush_stop px from you (or after rush_time s); then the spin and the beam right on top of you.
func _tick_rush(delta: float) -> void:
	var to := player.global_position - global_position
	if _mt < 0.3:
		global_position += _glide_dir * -14.0 * delta     # the tell: it draws back
		return
	_glide_dir = _glide_dir.slerp(to.normalized(), 1.0 - exp(-2.5 * delta))
	rotation = _glide_dir.angle()
	var sp := float(def.get("glide_speed2" if p2 else "glide_speed", 230)) * maxf(1.0, _far() * 0.8)
	global_position += _glide_dir * sp * delta
	if to.length() < float(def.get("rush_stop", 90)) or _mt > float(def.get("rush_time", 2.0)):
		_start_spin()


func _start_spin() -> void:
	_spin_from = rotation                            # a full spin, ending face-on to you
	var face := (player.global_position - global_position).angle()
	var d := wrapf(face - rotation, -PI, PI)
	_spin_to = rotation + d + TAU * (1.0 if d >= 0.0 else -1.0)
	_set_mode("spin")


func _tick_spin(delta: float) -> void:
	var k := clampf(_mt / 1.0, 0.0, 1.0)
	rotation = lerpf(_spin_from, _spin_to, k * k * (3.0 - 2.0 * k))
	if k >= 1.0:
		rotation = wrapf(_spin_to, -PI, PI)
		_set_mode("aim")


func _tick_aim(_delta: float) -> void:
	if _mt >= 0.5:                                     # 0.5 s after it faces you: the beam
		_beam_a = rotation
		_beam_dir = 1.0 if _rng.randf() < 0.5 else -1.0
		_beam_turned = 0.0
		world._shake = maxf(world._shake, 0.4)
		_set_mode("beam")


func _tick_beam(delta: float) -> void:
	var spin := deg_to_rad(float(def.get("beam_spin2" if p2 else "beam_spin", 90)))
	var step := spin * delta
	_beam_a += step * _beam_dir
	_beam_turned += step
	rotation = _beam_a
	var a := global_position + Vector2.from_angle(_beam_a) * MOUTH
	var b := global_position + Vector2.from_angle(_beam_a) * float(def.get("beam_len", 320))
	var pp := player.global_position
	var q := Geometry2D.get_closest_point_to_segment(pp, a, b)
	var u := a.distance_to(q) / maxf(1.0, a.distance_to(b))
	if q.distance_to(pp) < float(def.get("beam_width", 16)) / 2.0 * _taper(u) + 5.0:   # the tip tapers: so does its reach
		world.hurt_player(float(def.get("beam_damage", 45)), global_position, self, false)
	if _beam_turned >= TAU:
		_set_mode("drift")


# ------------------------------------------------------------------ ball lightning
func _tick_ball_mode(_delta: float) -> void:
	vel = Vector2.ZERO                                 # stays still while its lightning hunts
	_face((player.global_position - global_position).angle(), 1.5, _delta)
	if _balls.is_empty() or _mt > float(def.get("ball_time", 5.0)) + 0.6:
		_set_mode("drift")


func _tick_balls(delta: float) -> void:
	var sp := float(def.get("ball_speed", 70))
	for bl in _balls:
		var to: Vector2 = player.global_position - bl[0]
		bl[1] = (bl[1] as Vector2).lerp(to.normalized() * sp * (1.0 + 0.4 * (1.0 - bl[2] / 5.0)), 1.0 - exp(-2.5 * delta))
		bl[0] += bl[1] * delta
		bl[2] -= delta
		if to.length() < 14.0 or bl[2] <= 0.0:
			_explode(bl[0], 34.0, float(def.get("ball_damage", 55)))
			bl[2] = -99.0
	_balls = _balls.filter(func(b): return b[2] > -99.0)


func _explode(at: Vector2, r: float, dmg: float) -> void:
	_booms.append(_new_boom(at, r))
	_flash_light(at, 2.0, 0.4)
	world._shake = maxf(world._shake, 0.35)
	if at.distance_to(player.global_position) < r:
		world.hurt_player(dmg, at, self, false)
	for i in 10:
		world.dust.puff(at, Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(30, 90), Color(0.8, 1.0, 1.0), 1)


# ------------------------------------------------------------------ glide
func _start_run() -> void:
	_glide_dir = (player.global_position - global_position).normalized()   # locked: no steering after this
	_glide_from = global_position
	rotation = _glide_dir.angle()


func _tick_glide(delta: float) -> void:
	var sp := float(def.get("glide_speed2" if p2 else "glide_speed", 230))
	if _mt < 0.35:                                     # a beat to line up (the tell): it shivers
		global_position += _glide_dir * -12.0 * delta
		return
	global_position += _glide_dir * sp * delta
	var past := (global_position - player.global_position).dot(_glide_dir)
	if past > 200.0 or global_position.distance_to(_glide_from) > 640.0:
		_runs += 1
		if _runs >= RUNS:
			_set_mode("drift")
		else:
			_start_run()
			_mt = 0.0


# ------------------------------------------------------------------ bolts
func _tick_bolts(delta: float) -> void:
	_bolt_t -= delta
	if _bolt_t > 0.0:
		return
	_bolt_t = float(def.get("bolt_every2" if p2 else "bolt_every", 5.0))
	if player.global_position.distance_to(global_position) > float(def.get("bolt_range", 320)):
		return
	var lag := int(float(def.get("bolt_lag", 0.5)) * 1000.0)
	var at: Vector2 = player.global_position
	for s in _trail:                                   # where you were bolt_lag s ago
		if Time.get_ticks_msec() - int(s[0]) <= lag:
			at = s[1]
			break
	_bolts.append(_new_bolt(at))
	var pp := player.global_position
	if absf(pp.x - at.x) < 6.0 and pp.y <= at.y + 6.0:   # in the bolt's line
		world.hurt_player(float(def.get("bolt_damage", 60)), at, self, false)
	elif pp.distance_to(at) < 26.0:                      # caught in its blast
		world.hurt_player(float(def.get("bolt_blast", 30)), at, self, false)
	_booms.append(_new_boom(at, 26.0))
	_flash_light(at, 2.4, 0.45)
	world._shake = maxf(world._shake, 0.3)


# ------------------------------------------------------------------ contact, death
func _contact() -> void:
	if world._hit_mask(sprite, player.global_position, player.global_position, 5.0):
		world.hurt_player(float(def.get("contact_damage", 40)), global_position, self, false)


func _tick_dying(delta: float) -> void:
	rotation += delta * (2.0 + _mt * 4.0)
	global_position += Vector2(0, 20) * delta
	_flash = 0.05 if fmod(_mt, 0.2) < 0.08 else 0.0
	if _rng.randf() < delta * 25.0:
		world.dust.puff(global_position + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0, 40),
				Vector2(0, -20), Color(1.0, 0.95, 0.4) if _rng.randf() < 0.5 else Color(0.6, 1.0, 1.0), 2)
	modulate.a = clampf(1.0 - (_mt - 1.8) / 0.8, 0.0, 1.0)
	if _mt > 2.6:
		world.voltwing_defeated(self)
		queue_free()


## The fight was abandoned (you died / swam off): it rises away and is gone.
func leave() -> void:
	queue_free()


# ------------------------------------------------------------------ effects
const BOLT_LIFE := 0.5
const BOOM_LIFE := 0.45
const FLICKER := 0.045
const SKY := 240.0

func _tick_fx(delta: float) -> void:
	for b in _bolts:
		b.t += delta
		b.flick -= delta
		if b.flick <= 0.0 and b.t < BOLT_LIFE * 0.75:    # re-forks while it lasts: it flickers
			b.flick = FLICKER
			b.paths = _fork(b.at)
		_tick_sparks(b.sparks, delta)
	_bolts = _bolts.filter(func(b): return b.t < BOLT_LIFE)
	for b in _booms:
		b.t += delta
		_tick_sparks(b.sparks, delta)
		if b.t < BOOM_LIFE * 0.5 and randf() < 0.5:        # radial arcs crackle while it's fresh
			b.arcs = _radial(b.at, b.r, 5)
	_booms = _booms.filter(func(b): return b.t < BOOM_LIFE)
	for bl in _balls:                                     # ball lightning leaves a crackling wake
		var tail: Array = bl[3] if bl.size() > 3 else []
		if bl.size() <= 3:
			bl.append(tail)
		tail.push_front(bl[0])
		if tail.size() > 10:
			tail.pop_back()


func _tick_sparks(sp: Array, delta: float) -> void:
	for s in sp:
		s[0] += s[1] * delta
		s[1] = (s[1] as Vector2) * exp(-4.0 * delta) + Vector2(0, 50.0 * delta)
		s[2] -= delta
	var keep := sp.filter(func(x): return x[2] > 0.0)
	sp.clear()
	sp.append_array(keep)


## A jagged path a -> b wandering `wild` px sideways (widest mid-way), landing exactly on b.
func _path(a: Vector2, b: Vector2, wild: float, step := 12.0) -> PackedVector2Array:
	var out := PackedVector2Array([a])
	var n := maxi(2, int(a.distance_to(b) / step))
	var side := (b - a).normalized().orthogonal()
	for i in range(1, n):
		var k := float(i) / n
		var sway := sin(k * PI) * wild
		out.append(a.lerp(b, k) + side * randf_range(-sway, sway))
	out.append(b)
	return out


## The bolt from the sky onto `at`: main path + 2-4 forks off its upper part.
func _fork(at: Vector2) -> Array:
	var main := _path(at + Vector2(randf_range(-20, 20), -SKY), at, 18.0)
	var out: Array = [main]
	for i in randi_range(2, 4):
		var j := randi_range(1, maxi(1, int(main.size() * 0.7)))
		var from: Vector2 = main[j]
		var dir := Vector2(randf_range(-1.0, 1.0), randf_range(0.3, 1.0)).normalized()
		out.append(_path(from, from + dir * randf_range(24, 60), 7.0, 8.0))
	return out


func _radial(at: Vector2, r: float, n: int) -> Array:
	var out: Array = []
	for i in n:
		var a := randf() * TAU
		out.append(_path(at, at + Vector2.from_angle(a) * r * randf_range(0.7, 1.3), 4.0, 5.0))
	return out


func _sparks_at(at: Vector2, n: int, up_only: bool) -> Array:
	var out: Array = []
	for i in n:
		var a := randf_range(-PI, 0.0) if up_only else randf() * TAU
		out.append([at, Vector2.from_angle(a) * randf_range(40, 140), randf_range(0.2, 0.5)])
	return out


func _new_bolt(at: Vector2) -> Dictionary:
	return {"at": at, "t": 0.0, "flick": FLICKER, "paths": _fork(at),
			"arcs": _radial(at, 22.0, 5), "sparks": _sparks_at(at, 16, true)}


func _new_boom(at: Vector2, r: float) -> Dictionary:
	return {"at": at, "t": 0.0, "r": r, "arcs": _radial(at, r, 6), "sparks": _sparks_at(at, 18, false)}


## A short light burst (goes through the lightmap like any PointLight2D).
func _flash_light(at: Vector2, energy: float, time: float) -> void:
	var l := PointLight2D.new()
	l.texture = world._light_tex
	l.color = Color(0.6, 0.92, 1.0)
	l.energy = energy
	l.texture_scale = 1.8
	world.add_child(l)
	l.global_position = at
	var tw := l.create_tween()
	tw.tween_property(l, "energy", 0.0, time)
	tw.tween_callback(l.queue_free)


func _line(p: PackedVector2Array, col: Color, w: float) -> void:
	for i in p.size() - 1:
		fx.draw_line(p[i], p[i + 1], col, w)


## The voltage beam from `a` along `dir`, `len` px: full width for most of its length, then
## tapering to a point over its last third (glow, body and white core each taper), with
## crackling arcs that thin out toward the tip.
func _draw_beam(a: Vector2, dir: Vector2, len: float, w: float) -> void:
	var nrm := dir.orthogonal()
	var layers := [[1.8, Color(0.25, 0.55, 1.0, 0.35)], [1.0, Color(0.55, 0.95, 1.0, 0.75)], [0.35, Color(1.0, 1.0, 0.85, 0.95)]]
	for ly in layers:
		var hw: float = w * float(ly[0]) / 2.0
		var pts := PackedVector2Array()
		var n := 12
		for i in n + 1:                                  # one side out to the tip...
			var u := float(i) / n
			pts.append(a + dir * len * u + nrm * hw * _taper(u))
		for i in range(n, -1, -1):                       # ...and back down the other
			var u := float(i) / n
			pts.append(a + dir * len * u - nrm * hw * _taper(u))
		fx.draw_colored_polygon(pts, ly[1])
	for i in 3:
		var pts := PackedVector2Array([a])
		for s in range(1, 25):
			var u := s / 24.0
			pts.append(a + dir * len * u + nrm * randf_range(-1.0, 1.0) * w * 0.6 * _taper(u))
		fx.draw_polyline(pts, Color(1.0, 0.95, 0.4, 0.8), 1.0)
	fx.draw_circle(a, w * 0.9, Color(1.0, 1.0, 0.8, 0.9))


## Beam width along its length: full to two thirds, then easing to nothing at the tip.
func _taper(u: float) -> float:
	if u < 0.66:
		return 1.0
	var t := (u - 0.66) / 0.34
	return maxf(0.0, cos(t * PI * 0.5))


## A jagged lightning line from a to b (n kinks, jittered every frame).
func _zap(a: Vector2, b: Vector2, n: int, jit: float, col: Color, w: float) -> void:
	var pts := PackedVector2Array([a])
	var nrm := (b - a).normalized().orthogonal()
	for i in range(1, n):
		pts.append(a.lerp(b, float(i) / n) + nrm * randf_range(-jit, jit))
	pts.append(b)
	fx.draw_polyline(pts, col, w)


func _draw_fx() -> void:
	var o := global_position
	if mode == "aim":                                  # the tell: crackles at the head, a faint line
		var h := o + Vector2.from_angle(rotation) * MOUTH
		fx.draw_circle(h, 4.0 + 3.0 * _mt / 0.5 + randf() * 2.0, Color(1.0, 0.95, 0.5, 0.7))
		_zap(h, h + Vector2.from_angle(rotation) * float(def.get("beam_len", 320)), 18, 3.0, Color(0.6, 0.9, 1.0, 0.25), 1.0)
	if mode == "beam":
		_draw_beam(o + Vector2.from_angle(_beam_a) * MOUTH, Vector2.from_angle(_beam_a),
				float(def.get("beam_len", 320)) - MOUTH, float(def.get("beam_width", 16)))
	for bl in _balls:                                  # ball lightning: wake, halo, orbiting sparks, core
		var p: Vector2 = bl[0]
		var tail: Array = bl[3] if bl.size() > 3 else []
		for i in range(tail.size() - 1, 0, -1):
			var k := 1.0 - float(i) / tail.size()
			fx.draw_circle(tail[i], 6.0 * k, Color(0.3, 0.6, 1.0, 0.25 * k))
		if tail.size() > 3 and randf() < 0.7:
			_line(_path(p, tail[tail.size() - 1], 5.0, 5.0), Color(0.6, 0.95, 1.0, 0.5), 1.0)
		var r := 7.0 + sin(_t * 30.0) * 1.5
		fx.draw_circle(p, r * 2.6, Color(0.25, 0.55, 1.0, 0.18))
		fx.draw_circle(p, r * 1.6, Color(0.4, 0.8, 1.0, 0.35))
		fx.draw_circle(p, r, Color(0.75, 0.95, 1.0, 0.9))
		fx.draw_circle(p, r * 0.45, Color(1, 1, 1, 1))
		for i in 3:                                    # sparks orbiting the core
			var oa := _t * (9.0 + i * 2.0) + i * TAU / 3.0
			fx.draw_circle(p + Vector2.from_angle(oa) * r * 1.5, 1.2, Color(1.0, 1.0, 0.8, 0.95))
		for i in 3:
			_line(_path(p, p + Vector2.from_angle(randf() * TAU) * randf_range(10, 20), 3.0, 4.0),
					Color(1.0, 0.95, 0.5, 0.85), 1.0)
		var to_p := player.global_position - p          # reaching arcs when it's close to you
		if to_p.length() < 60.0 and randf() < 0.6:
			_line(_path(p, p + to_p * randf_range(0.5, 0.9), 6.0, 5.0), Color(0.8, 1.0, 1.0, 0.8), 1.0)
	for bt in _bolts:                                  # forked, flickering bolts from the sky
		var at: Vector2 = bt.at
		var e: float = bt.t / BOLT_LIFE
		var f := 1.0 - e
		var sky := at + Vector2(0, -SKY)
		fx.draw_circle(sky, 10.0 * f, Color(0.5, 0.85, 1.0, 0.45 * f))
		if f > 0.2:
			for i in bt.paths.size():
				var main: bool = i == 0
				_line(bt.paths[i], Color(0.3, 0.65, 1.0, 0.25 * f), 9.0 if main else 3.5)
				_line(bt.paths[i], Color(0.5, 0.9, 1.0, 0.7 * f), 4.0 if main else 1.5)
				_line(bt.paths[i], Color(1.0, 1.0, 0.9, f), 1.5 if main else 1.0)
		for pth in bt.arcs:
			_line(pth, Color(0.6, 0.95, 1.0, 0.8 * f), 1.0)
		fx.draw_circle(at, 26.0 * (1.4 - 0.6 * f), Color(0.8, 0.97, 1.0, 0.5 * f * f))
		fx.draw_arc(at, 26.0 * (0.5 + 1.8 * e), 0.0, TAU, 28, Color(0.55, 0.9, 1.0, 0.8 * f), 1.5)
		for sp in bt.sparks:
			var v: Vector2 = sp[1]
			fx.draw_line(sp[0], sp[0] - v * 0.04, Color(0.9, 1.0, 1.0, minf(1.0, sp[2] * 4.0)), 1.0)
	for bm in _booms:                                  # blasts: flash, ring, radial arcs, sparks
		var e: float = bm.t / BOOM_LIFE
		var f := 1.0 - e
		var r: float = bm.r
		fx.draw_circle(bm.at, r * (0.4 + 0.8 * e), Color(0.6, 0.9, 1.0, 0.4 * f))
		fx.draw_circle(bm.at, r * 0.45 * f, Color(1, 1, 0.9, 0.9 * f))
		fx.draw_arc(bm.at, r * (0.3 + 1.2 * e), 0.0, TAU, 32, Color(0.7, 0.95, 1.0, 0.85 * f), 2.0)
		if e < 0.5:
			for pth in bm.arcs:
				_line(pth, Color(1.0, 0.97, 0.6, 0.9 * f), 1.0)
		for sp in bm.sparks:
			var v: Vector2 = sp[1]
			fx.draw_line(sp[0], sp[0] - v * 0.04, Color(0.9, 1.0, 1.0, minf(1.0, sp[2] * 4.0)), 1.0)
