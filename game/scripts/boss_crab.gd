extends Node2D
## King Crabnaut: the Rocky Reef arena boss (art/creatures/crab_boss.py -> crab_boss.json).
##
## A rig of sprites (carapace, 2 arms of merus + carpus + wrist + claw + moving finger, 8 legs of
## thigh + shin, 2 eyes on stalks) in `rig`, which turns upside down when he hangs from the
## ceiling (gdir -1): his feet always grip the surface he walks on. Legs are 2-bone IK to feet
## planted on that surface, stepping in an alternating gait; arms are 3 springy joints chasing
## a posed wrist (`_pose_arms`); the eyes' slit pupils follow the player. Before every leap,
## hop or drop he crouches with his eyes pulled in (`_crouch`); they pop back out on landing.
## He paces sideways back and forth past you (`_goal_x`) and never hangs on the roof for long.
##
## Fight:
##   dig     he claws his way out of the arena roof (only shown below the rock - nothing is
##           broken), shaking down debris, then drops, flips upright and lands with a roar.
##   modes   "scuttle" and "jump" alternate every MODE_TIME s. Scuttle: walks on his surface
##           toward you. Jump: leaps between floor and ceiling (flipping over, aimed to hit you
##           on the way if you're above/below him) and hops sideways.
##   attacks (on floor or ceiling, every `cooldown` s)
##     pincer  4 swings alternating arms (L R L R or R L R L): a 0.5 s rush toward you, then an
##             instant swing of that claw your way (pincer_damage).
##     slam    one claw raised and slammed down: a bubble shockwave rings out slam_radius px
##             (slam_damage if it catches you), with dust and falling debris.
##   shell   at half health: back to the floor, legs, eyes and claws tucked into his shell; 3
##           Crab Knights dig out of the floor and he can't be hurt until they're dead. Then
##           his eyes pop back out (1 s) and phase 2 starts: 25% faster, attacks come quicker.
##   death   shudders and flashes, then bursts apart into pieces.
## Contact with him hurts (contact_damage).

const R := 26.0                    # ride height: body centre above the surface he grips
const MODE_TIME := 10.0
const G := 640.0                   # leap pull toward the surface he's heading for
const SH := 24.0                   # shoulder x
const ARM1 := 18.0                 # arm: merus, carpus, propodus (wrist) -> claw
const ARM2 := 16.0
const ARM3 := 12.0
const CROUCH := 0.5                # the warning squat (eyes pulled in) before every leap, hop or drop
const SHELL_MAX := 60.0            # knights still alive this long: they crumble (never stuck in the shell)
const LEG1 := 19.0
const LEG2 := 22.0

var def: Dictionary
var world: Node2D
var player: Node2D
var col := "purple"
var hp := 2500.0
var max_hp := 2500.0
var gdir := -1.0                   # 1 standing on the floor, -1 hanging from the ceiling
var rot := PI
var vel := Vector2.ZERO
var acc := 0.0                     # pull while in the air (toward gdir)
var rot_from := 0.0
var rot_to := 0.0
var air_t := 0.0
var air_len := 1.0
var state := "dig"
var mode := "scuttle"
var mode_t := MODE_TIME
var phase := 1
var speed_k := 1.0
var cd_k := 1.0
var atk_cd := 2.5
var jump_t := 1.5
var invuln := true
var bounds := Rect2()
var knights: Array = []
var _t := 0.0
var _st := 0.0                     # time in the current state
var _rng := RandomNumberGenerator.new()
var _combo := 0
var _arm := 1.0                    # the arm (rig-local side) attacking now
var _hit_done := false
var _gait := 0.0
var _bob := 0.0
var _tuck := 0.0                   # 0 out, 1 tucked into the shell
var _eye := 0.0                    # stalk extension 0..1 (overshoots popping out)
var _eye_v := 0.0
var _flash := 0.0
var _roar := 0.0
var _ceil_y := 0.0
var _waves: Array = []             # shockwaves: {pos, r, hit}
var _dig_clip := true
var _next := Callable()            # what the crouch leads into
var _goal_x := 0.0                 # where he's scuttling to (he paces back and forth past you)
var _goal_t := 0.0
var _goal_side := 1.0
var _surf_t := 0.0                 # time on the current surface
var home := Vector2()              # the statue he woke from: where he is put back if he ever gets out
var _stuck_t := 0.0                # time spent with his body inside rock (or out of the arena)

var clip: Node2D
var rig: Node2D
var fx: Node2D
var body: Sprite2D
var stalks: Node2D
var over: Node2D
var eyes: Array = []
var arms := {}                     # side -> {a, b, claw, finger, w (wrist target), ca, open}
var legs: Array = []               # {side, i, hip, plant, from, to, swing, a, b}
var _tex := {}


func setup(w: Node2D, d: Dictionary, pos: Vector2, seed_: int) -> void:
	world = w
	player = w.player
	def = d
	_rng.seed = seed_
	var cols: Array = d.get("colours", ["purple", "brown", "grey"])
	col = cols[_rng.randi() % cols.size()]
	max_hp = float(d.hp)
	hp = max_hp
	add_to_group("creatures")
	z_index = 2
	for k in ["body", "arm_a", "arm_b", "arm_c", "claw", "finger", "thigh", "shin", "eye"]:
		_tex[k] = load("res://%s%s_%s.png" % [d.parts, col, k])
	var eye_glow := "res://%s%s_eye_glow.png" % [d.parts, col]
	clip = Node2D.new()
	clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	clip.draw.connect(_draw_clip)
	add_child(clip)
	rig = Node2D.new()
	clip.add_child(rig)
	for pass_ in 2:                                            # far legs (dark) behind, near legs in front of them
		for side in [-1.0, 1.0]:
			for i in 4:
				if i % 2 != pass_:
					continue
				var a := _part("thigh")
				var b := _part("shin")
				if pass_ == 0:
					a.modulate = Color(0.7, 0.7, 0.75)
					b.modulate = Color(0.7, 0.7, 0.75)
				legs.append({"side": side, "i": i, "hip": Vector2(side * (12.0 + i * 4.0), 8.0), "plant": Vector2.ZERO,
						"from": Vector2.ZERO, "to": Vector2.ZERO, "swing": -1.0, "a": a, "b": b,
						"off": (0.0 if (i + (1 if side > 0 else 0)) % 2 == 0 else 0.5) + i * 0.07})
	stalks = Node2D.new()
	stalks.draw.connect(_draw_stalks)
	rig.add_child(stalks)
	body = Sprite2D.new()
	body.texture = _tex.body
	body.hframes = 2
	rig.add_child(body)
	for side in [-1.0, 1.0]:
		var e := Sprite2D.new()
		e.texture = _tex.eye
		rig.add_child(e)
		if ResourceLoader.exists(eye_glow):
			var gl := Sprite2D.new()
			gl.texture = load(eye_glow)
			var m := CanvasItemMaterial.new()
			m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			gl.material = m
			e.add_child(gl)
		eyes.append({"side": side, "spr": e, "pos": Vector2.ZERO})
	over = Node2D.new()
	over.draw.connect(_draw_pupils)
	rig.add_child(over)
	for side in [-1.0, 1.0]:
		var a0 := Vector2(side, -0.6).angle()
		arms[side] = {"a": _part("arm_a"), "b": _part("arm_b"), "c": _part("arm_c"), "claw": _part("claw"),
				"finger": _part("finger"), "w": Vector2(side * 42.0, -8.0), "ca": a0, "ca_v": 0.0, "open": 0.1,
				"j": [a0, a0, a0], "jv": [0.0, 0.0, 0.0]}
	var lt := PointLight2D.new()                                # his own dim amber glow (the eyes)
	lt.texture = world._light_tex
	lt.color = Color(1.0, 0.7, 0.45)
	lt.energy = 0.55
	lt.texture_scale = 1.6
	add_child(lt)
	fx = Node2D.new()
	fx.top_level = true
	fx.z_index = 4
	fx.draw.connect(_draw_fx)
	add_child(fx)
	# start buried in the roof above `pos`
	home = pos
	position = Vector2(pos.x, 0)
	_ceil_y = _surface(pos.x, pos.y - 40.0, -1.0)
	position.y = _ceil_y - 36.0
	gdir = -1.0
	rot = PI
	rig.rotation = rot
	for leg in legs:
		_plant_now(leg)
	Game.encounter(def)


func _part(k: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex[k]
	s.centered = false
	rig.add_child(s)
	return s


# ------------------------------------------------------------------ surfaces
## The y of the nearest surface from (x, from_y) going in dir (1 down to a floor top, -1 up to
## a ceiling's underside). NAN if none within 70 tiles.
func _surface(x: float, from_y: float, dir: float) -> float:
	var cx := int(floor(x / world.TILE))
	var cy := int(floor(from_y / world.TILE))
	for k in 70:
		var c := Vector2i(cx, cy + int(dir) * k)
		if world.boss_solid(c):
			return float(c.y * world.TILE) if dir > 0.0 else float((c.y + 1) * world.TILE)
	return NAN


func _surf_avg(x: float) -> float:
	var s := 0.0
	var n := 0
	for o in [-14.0, 0.0, 14.0]:
		var y := _surface(x + o, position.y, gdir)
		if not is_nan(y):
			s += y
			n += 1
	return s / n if n > 0 else NAN


func grounded() -> bool:
	return state in ["walk", "crouch", "pincer", "slam", "tuck", "shell", "untuck"]


# ------------------------------------------------------------------ main loop
func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_t += delta
	_st += delta
	_flash = maxf(0.0, _flash - delta)
	_roar = maxf(0.0, _roar - delta)
	match state:
		"dig": _tick_dig(delta)
		"drop", "leap", "hop": _tick_air(delta)
		"walk": _tick_walk(delta)
		"crouch": _tick_crouch(delta)
		"pincer": _tick_pincer(delta)
		"slam": _tick_slam(delta)
		"tuck", "shell", "untuck": _tick_shell(delta)
		"dying": _tick_die(delta)
	_tick_waves(delta)
	_keep_in(delta)
	if state != "dying" and state != "dig" and state != "drop":
		_contact()
	_pose(delta)
	queue_redraw()
	clip.queue_redraw()
	stalks.queue_redraw()
	over.queue_redraw()
	fx.queue_redraw()


## Safeguard: he can never leave the arena. Out of its box, or with his body stuck in rock for a
## moment, he is put back on the floor by the statue (the world ends the fight if he's ever far away).
func _keep_in(delta: float) -> void:
	if state in ["dig", "drop", "dying"] or bounds.size.y <= 0.0:
		_stuck_t = 0.0
		return
	var out := not bounds.grow(24.0).has_point(position)
	var inside: bool = world.boss_point_solid(position)
	if out or inside:
		_stuck_t += delta
	else:
		_stuck_t = 0.0
	if out or _stuck_t > 1.0:
		_stuck_t = 0.0
		var f := _surface(home.x, home.y - 8.0, 1.0)
		if is_nan(f):
			return
		world.dust.puff(position, Vector2(0, -10), Color(0.62, 0.5, 0.42), 10)
		position = Vector2(clampf(home.x, bounds.position.x, bounds.end.x), f - R)
		vel = Vector2.ZERO
		gdir = 1.0
		rot = 0.0
		rot_to = 0.0
		_surf_t = 0.0
		_go("walk")


func _go(s: String) -> void:
	state = s
	_st = 0.0


## Squat with the eyes pulled into the head for CROUCH s, then do `then` (a leap, hop or drop):
## the warning that he's about to jump.
func _crouch(then: Callable) -> void:
	_next = then
	_go("crouch")


func _tick_crouch(delta: float) -> void:
	_walk_x(0.0, delta)
	rig.position = Vector2(_rng.randf_range(-0.6, 0.6), 0).round() if _st > CROUCH * 0.6 else Vector2.ZERO
	if _st >= CROUCH:
		rig.position = Vector2.ZERO
		var f := _next
		_next = Callable()
		if f.is_valid():
			f.call()
		else:
			_go("walk")


# ------------------------------------------------------------------ entrance
func _tick_dig(delta: float) -> void:
	var k := clampf(_st / 2.4, 0.0, 1.0)
	position.y = lerpf(_ceil_y - 36.0, _ceil_y + R, smoothstep(0.0, 1.0, k))
	rig.position = Vector2(_rng.randf_range(-1.5, 1.5), _rng.randf_range(-1.0, 1.0)).round()
	if _rng.randf() < 0.6:                                     # debris and dust raining from the roof
		var x := position.x + _rng.randf_range(-50, 50)
		world.dust.puff(Vector2(x, _ceil_y + 2), Vector2(_rng.randf_range(-6, 6), _rng.randf_range(10, 30)),
				Color(0.62, 0.5, 0.42) if _rng.randf() < 0.5 else Color(0.85, 0.84, 0.8), 2)
	world._shake = maxf(world._shake, 0.25)
	if _st > 2.8:
		rig.position = Vector2.ZERO
		_dig_clip = false
		_leap_to(position.x, 1.0, 0.0)
		state = "drop"


## Leap toward the other surface (to_g = the new gdir), landing near x. vy0: starting speed.
func _leap_to(x: float, to_g: float, vy0: float) -> void:
	var here := position.y
	var there := _surface(x, position.y, to_g)
	if is_nan(there):
		there = here + to_g * 120.0
	var D := absf(there - to_g * R - here)
	var t := (-vy0 + sqrt(vy0 * vy0 + 2.0 * G * D)) / G         # D = vy0 t + G t^2 / 2
	t = maxf(t, 0.25)
	gdir = to_g
	acc = G
	vel = Vector2((x - position.x) / t, to_g * vy0)
	rot_from = rot
	rot_to = 0.0 if to_g > 0.0 else PI
	air_t = 0.0
	air_len = t
	_go("leap")


func _hop(dir: float) -> void:
	vel = Vector2(dir * 130.0 * speed_k, -gdir * 160.0)
	acc = 760.0
	rot_from = rot
	rot_to = rot
	air_t = 0.0
	air_len = 0.4
	_go("hop")


func _tick_air(delta: float) -> void:
	air_t += delta
	vel.y += gdir * acc * delta
	var nx := position.x + vel.x * delta
	if nx < bounds.position.x or nx > bounds.end.x:
		vel.x = 0.0
		nx = clampf(nx, bounds.position.x, bounds.end.x)
	position.x = nx
	var y0 := position.y                                       # where he was: a fast leap can't skip past the rock
	position.y += vel.y * delta
	rot = lerpf(rot_from, rot_to, clampf(air_t / maxf(air_len * 0.85, 0.01), 0.0, 1.0))
	if air_t > air_len * 3.0 + 1.5:                            # failsafe: never left floating
		var f := _surface(clampf(position.x, bounds.position.x, bounds.end.x), _ceil_y + 4.0, 1.0)
		if not is_nan(f):
			gdir = 1.0
			rot_to = 0.0
			position.y = f - R
			_land()
			return
	var s := _surface(position.x, y0, gdir)
	if not is_nan(s) and (position.y - (s - gdir * R)) * gdir >= 0.0 and signf(vel.y) == gdir:
		position.y = s - gdir * R
		rot = rot_to
		_land()


func _land() -> void:
	var big := state == "drop" or state == "leap"
	world._shake = maxf(world._shake, 0.7 if big else 0.3)
	if world.amb:
		world.amb.ring(position + Vector2(0, gdir * R), 90.0 if big else 50.0)
	for side in [-1.0, 1.0]:
		world.dust.puff(position + Vector2(side * 30.0, gdir * R), Vector2(side * 20.0, -gdir * 6.0), Color(0.75, 0.72, 0.68), 10 if big else 5)
	for leg in legs:
		_plant_now(leg)
	vel = Vector2.ZERO
	_surf_t = 0.0
	_goal_t = 0.0
	if state == "drop":                                        # the arrival: a roar
		_roar = 1.2
		world._shake = 1.0
		invuln = false
		atk_cd = 2.0
	_go("walk")


# ------------------------------------------------------------------ walking / deciding
func _tick_walk(delta: float) -> void:
	mode_t -= delta
	atk_cd -= delta
	jump_t -= delta
	_goal_t -= delta
	_surf_t += delta
	if mode_t <= 0.0:
		mode = "jump" if mode == "scuttle" else "scuttle"
		mode_t = MODE_TIME
		jump_t = 0.6
	if phase == 1 and hp <= max_hp * 0.5:                     # half health: hide in the shell
		if gdir < 0.0:
			_crouch(func(): _leap_to(position.x, 1.0, 20.0))
		else:
			_go("tuck")
		return
	var pp: Vector2 = player.global_position
	var dx := pp.x - position.x
	# scuttle sideways back and forth past you: a goal on one side of you, then the other
	if _goal_t <= 0.0 or absf(_goal_x - position.x) < 10.0:
		_goal_side = -_goal_side if _rng.randf() < 0.8 else _goal_side
		_goal_x = clampf(pp.x + _goal_side * _rng.randf_range(50.0, 120.0), bounds.position.x + 20.0, bounds.end.x - 20.0)
		_goal_t = _rng.randf_range(1.6, 3.0)
	var gx := _goal_x - position.x
	var pace := float(def.speed) * speed_k * (1.6 if mode == "scuttle" else 1.2)
	_walk_x(signf(gx) * pace if absf(gx) > 6.0 else 0.0, delta)
	if _roar > 0.0:
		return
	var reach := absf(dx) < 110.0 and (pp.y - position.y) * gdir < 40.0 and (pp.y - position.y) * gdir > -110.0
	if atk_cd <= 0.0 and reach:
		if _rng.randf() < 0.55:
			_start_pincer()
		else:
			_start_slam()
		return
	if atk_cd <= 0.0 and absf(dx) < 150.0 and _rng.randf() < 0.02:
		_start_slam()
		return
	if gdir < 0.0 and _surf_t > (5.0 if mode == "scuttle" else 3.0) and _rng.randf() < 0.02:
		_crouch(func(): _leap_to(clampf(pp.x + _rng.randf_range(-40, 40), bounds.position.x, bounds.end.x), 1.0, 20.0))
		return                                                # never hangs over you for long
	if mode == "jump" and jump_t <= 0.0:
		jump_t = _rng.randf_range(1.2, 2.2) / speed_k
		var between := absf(dx) < 56.0 and (pp.y - position.y) * gdir < 0.0
		if between or _rng.randf() < 0.55:                    # flip to the other surface, aimed at you
			var tx := clampf(pp.x + _rng.randf_range(-16, 16), bounds.position.x, bounds.end.x)
			var tg := -gdir
			_crouch(func(): _leap_to(tx, tg, 30.0))
		else:
			var hd := signf(dx) if dx != 0.0 else 1.0
			_crouch(func(): _hop(hd))


func _walk_x(want: float, delta: float) -> void:
	var vx := move_toward(vel.x, want, 300.0 * delta)
	var nx := clampf(position.x + vx * delta, bounds.position.x, bounds.end.x)
	if nx == position.x:
		vx = 0.0
	vel.x = vx
	position.x = nx
	var s := _surf_avg(position.x)
	if not is_nan(s):
		position.y = move_toward(position.y, s - gdir * R, 60.0 * delta)
	_gait += absf(vx) * delta / 34.0


# ------------------------------------------------------------------ attacks
## The rig-local side whose arm is nearer the player.
func _near_side() -> float:
	var lp := rig.to_local(player.global_position)
	return 1.0 if lp.x >= 0.0 else -1.0


func _start_pincer() -> void:
	_combo = 0
	_arm = 1.0 if _rng.randf() < 0.5 else -1.0
	_hit_done = false
	_go("pincer")


func _tick_pincer(delta: float) -> void:
	var dash := 0.5
	var swing := 0.3
	var rest := 0.22
	var pp: Vector2 = player.global_position
	if _st < dash:                                            # rush toward you
		var dx := pp.x - position.x
		_walk_x(signf(dx) * float(def.dash) * speed_k if absf(dx) > 30.0 else 0.0, delta)
	elif _st < dash + swing:
		_walk_x(0.0, delta)
		if not _hit_done and _claw_hits(_arm, 15.0):
			_hit_done = true
			world.hurt_player(float(def.pincer_damage), arms[_arm].claw.global_position, self)
	elif _st < dash + swing + rest:
		_walk_x(0.0, delta)
	else:
		_combo += 1
		if _combo >= 4:
			atk_cd = 4.0 * cd_k
			_go("walk")
			return
		_arm = -_arm                                          # alternate arms
		_hit_done = false
		_st = 0.0


func _start_slam() -> void:
	_arm = _near_side()
	_hit_done = false
	_go("slam")


func _tick_slam(delta: float) -> void:
	_walk_x(0.0, delta)
	if _st >= 0.67 and not _hit_done:                          # impact
		_hit_done = true
		var a: Dictionary = arms[_arm]
		var tip: Vector2 = (a.claw as Sprite2D).global_transform * Vector2(30, 0)
		var s := _surface(tip.x, position.y, gdir)
		if not is_nan(s):
			tip.y = s
		_waves.append({"pos": tip, "r": 2.0, "hit": false})
		world._shake = maxf(world._shake, 0.6)
		var dc := Color(0.7, 0.66, 0.6)
		for k in 3:
			world.dust.puff(tip, Vector2(_rng.randf_range(-40, 40), -gdir * _rng.randf_range(8, 30)), dc, 6)
		for k in 10:                                          # debris shaken loose from the far surface
			var x := tip.x + _rng.randf_range(-120, 120)
			var far := _surface(x, position.y, -gdir)
			if not is_nan(far):
				world.dust.puff(Vector2(x, far), Vector2(_rng.randf_range(-4, 4), gdir * _rng.randf_range(16, 40)),
						Color(0.85, 0.84, 0.8) if _rng.randf() < 0.4 else Color(0.55, 0.42, 0.34), 2)
	if _st > 1.2:
		atk_cd = 4.0 * cd_k
		_go("walk")


func _tick_waves(delta: float) -> void:
	var rmax := float(def.slam_radius)
	for w in _waves:
		w.r += delta * rmax / 0.45
		var d: float = (player.global_position as Vector2).distance_to(w.pos)
		if not w.hit and d <= w.r + 6.0 and d >= w.r - 12.0 and d <= rmax + 4.0:
			w.hit = true
			world.hurt_player(float(def.slam_damage), w.pos, self)
		if _rng.randf() < 0.5:
			var a := _rng.randf() * PI
			world.dust.puff(w.pos + Vector2(cos(a) * w.r, -gdir * sin(a) * w.r * 0.5), Vector2(0, -gdir * 6.0), Color(0.75, 0.9, 1.0, 0.8), 1)
	_waves = _waves.filter(func(w): return w.r < rmax + 6.0)


func _claw_hits(side: float, r: float) -> bool:
	var a: Dictionary = arms[side]
	var pp: Vector2 = player.global_position
	var c: Sprite2D = a.claw
	for t in [0.3, 0.6, 0.9]:
		var p: Vector2 = c.global_transform * Vector2(38.0 * t, 0)
		if p.distance_to(pp) < r:
			return true
	return false


# ------------------------------------------------------------------ the shell
func _tick_shell(delta: float) -> void:
	_walk_x(0.0, delta)
	if state == "tuck":
		_tuck = clampf(_st / 0.6, 0.0, 1.0)
		if _st >= 0.7:
			invuln = true
			_summon_knights()
			_go("shell")
	elif state == "shell":
		_tuck = 1.0
		knights = knights.filter(func(k): return is_instance_valid(k) and k.is_in_group("creatures"))
		if _st > SHELL_MAX:                                   # failsafe: the guard crumbles
			for k in knights:
				k.crumble()
			knights.clear()
		if knights.is_empty() and _st > 1.0:
			_go("untuck")
	elif state == "untuck":
		_tuck = 1.0 - clampf(_st / 0.5, 0.0, 1.0)
		if _st >= 1.0:                                        # eyes back out: phase two
			phase = 2
			speed_k = 1.25
			cd_k = 0.65
			invuln = false
			atk_cd = 1.0
			_roar = 0.8
			_go("walk")


func _summon_knights() -> void:
	var kd: Dictionary = Game.creatures.get("crab_knight", {})
	if kd.is_empty():
		return
	var xs: Array = [-130.0, -75.0, 75.0, 130.0]                # well apart, and clear of the king
	xs.shuffle()
	var styles: Array = ["scuttler", "hopper", "charger"]
	styles.shuffle()
	for i in 3:
		var x := clampf(position.x + xs[i] + _rng.randf_range(-6, 6), bounds.position.x + 10.0, bounds.end.x - 10.0)
		var fy := _surface(x, position.y - 10.0, 1.0)
		if is_nan(fy):
			fy = position.y + R
		var k := Node2D.new()
		k.set_script(load("res://scripts/crab_knight.gd"))
		k.set("colour", col)
		k.set("style", styles[i])
		k.set("king", self)
		world.creature_root.add_child(k)
		k.setup(world, kd, Vector2(x, fy), _rng.randi())
		k.bounds = bounds
		knights.append(k)


# ------------------------------------------------------------------ posing
func _pose(delta: float) -> void:
	rig.rotation = rot
	rig.modulate = Color(2.2, 2.2, 2.2) if _flash > 0.0 else Color(1, 1, 1)
	if state == "dying":
		rig.modulate = Color(2.5, 0.8, 0.8) if int(_t * 14.0) % 2 == 0 else Color(1, 1, 1)
	var air := state in ["leap", "hop", "drop"]
	var walking := absf(vel.x) > 2.0 and not air
	_bob = (-absf(sin(_gait * TAU)) * 1.5 if walking else sin(_t * 1.6) * 0.8) + _tuck * 9.0
	if state == "crouch":                                      # the squat before a jump
		_bob += 6.0 * smoothstep(0.0, 0.25, _st)
	body.position = Vector2(0, _bob).round()
	body.frame = 1 if (_roar > 0.0 or state == "dying" or (state == "slam" and _st < 0.67)) else 0
	# eyes: tucked away in the shell, or out on their stalks (popping out with an overshoot)
	var target_eye := 0.0 if (_tuck > 0.3 or state in ["dig", "crouch", "leap", "hop", "drop"] or (state == "untuck" and _st < 0.5)) else 1.0
	_eye_v += (target_eye - _eye) * 260.0 * delta                # a spring: the eyes pop out with a wobble
	_eye_v *= exp(-9.0 * delta)
	_eye = clampf(_eye + _eye_v * delta, 0.0, 1.4)
	var lp := rig.to_local(player.global_position)
	for e in eyes:
		var base := Vector2(e.side * 8.0, -10.0 + _bob)
		var look := (lp - base).normalized()
		var len_ := 13.0 * _eye
		e.pos = (base + Vector2(e.side * 3.0 + look.x * 1.5, -len_ + look.y * 1.0)).round()
		if state == "dying":
			e.pos += Vector2(_rng.randf_range(-2, 2), _rng.randf_range(-2, 2))
		var spr: Sprite2D = e.spr
		spr.position = e.pos
		spr.visible = _eye > 0.15
		spr.rotation = -rot                                    # eyes stay upright... mostly
	_pose_arms(delta)
	_pose_legs(delta, air)


## Arms: a wrist target per state (idle sway, swinging along with the gait, wind-ups and wide
## arcing swings), solved to three joint angles, which then chase those angles on springs - the
## outer joints softer than the shoulder, so every swing whips through and overshoots.
func _pose_arms(delta: float) -> void:
	var lp := rig.to_local(player.global_position)
	var reach := ARM1 + ARM2 + ARM3
	for side in [-1.0, 1.0]:
		var a: Dictionary = arms[side]
		var sh := Vector2(side * SH, 4.0 + _bob)
		var sway := sin(_t * 1.7 + side * 1.3)
		var w := sh + Vector2(side * (24.0 + 5.0 * sway), -14.0 + 6.0 * sin(_t * 1.1 + side) + _bob * 0.5)
		if absf(vel.x) > 2.0 and state == "walk":              # swinging along as he scuttles
			var g := sin(_gait * TAU + (0.0 if side > 0.0 else PI))
			w += Vector2(side * 6.0 * g, -5.0 * absf(g))
		var ca := Vector2(side, -0.8 + 0.25 * sway).angle()
		var op := 0.12 + 0.1 * sin(_t * 3.0 + side)
		var stiff := 120.0
		if state in ["leap", "hop", "drop"]:                   # flung up and out
			w = sh + Vector2(side * 30.0, -30.0)
			ca = Vector2(side, -1.4).angle()
			op = 0.6
			stiff = 160.0
		elif state == "crouch":                                # drawn in, ready to spring
			w = sh + Vector2(side * 18.0, -4.0)
			ca = Vector2(side, -1.6).angle()
			op = 0.0
		elif state == "pincer" and side == _arm:
			var aim := (lp - sh).angle()
			var back := Vector2(-side * 0.5, -1.0).angle()      # cocked up and back over the shell
			if _st < 0.5:
				var k := smoothstep(0.0, 0.35, _st)
				w = sh + Vector2.from_angle(back) * lerpf(28.0, reach - 6.0, k)
				ca = back + side * 0.4
				op = 0.8
				stiff = 220.0
			elif _st < 0.8:                                    # a wide arc over and down through you
				var u := clampf((_st - 0.5) / 0.3, 0.0, 1.0)
				var ang := lerp_angle(back, aim + side * 0.7, ease(u, 0.5))
				w = sh + Vector2.from_angle(ang) * (reach - 1.0)
				ca = ang
				op = 0.8 if u < 0.5 else 0.0
				stiff = 900.0
			else:                                              # follow-through, then recover
				var ang2: float = aim + side * 0.9
				w = sh + Vector2.from_angle(ang2) * (reach - 8.0)
				ca = ang2 + side * 0.3
				op = 0.05
				stiff = 300.0
		elif state == "pincer":                                # the other claw held back, guarding
			w = sh + Vector2(side * 16.0, -22.0)
			ca = Vector2(side * 0.2, -1.0).angle()
			op = 0.3
		elif state == "slam" and side == _arm:
			var up := sh + Vector2(side * 4.0, -(reach - 4.0))
			if _st < 0.55:                                     # hoisted high overhead, open
				var k := smoothstep(0.0, 0.4, _st)
				w = w.lerp(up, k)
				ca = lerp_angle(ca, Vector2(-side * 0.3, -1.0).angle(), k)
				op = 0.9
				stiff = 200.0
			elif _st < 0.67:                                   # brought down in a big arc
				var k2 := clampf((_st - 0.55) / 0.12, 0.0, 1.0)
				var ang := lerp_angle(Vector2(side * 0.1, -1.0).angle(), Vector2(side, 0.9).angle(), k2)
				w = sh + Vector2.from_angle(ang) * (reach - 2.0)
				ca = ang
				op = 0.0
				stiff = 1100.0
			else:
				w = Vector2(side * (SH + 30.0), R - 6.0)
				ca = Vector2(side * 0.5, 1.0).angle()
				op = 0.0
				stiff = 260.0
		if _tuck > 0.0:                                        # folded in front of the shell
			w = w.lerp(Vector2(side * 12.0, 8.0 + _bob), _tuck)
			ca = lerp_angle(ca, Vector2(-side, 0.25).angle(), _tuck)
			op = lerpf(op, 0.0, _tuck)
		if state == "dying":
			w += Vector2(_rng.randf_range(-4, 4), _rng.randf_range(-4, 4))
			op = 0.4 + 0.4 * sin(_t * 30.0)
		a.w = w
		var goal := _arm_angles(sh, w, side)
		var j: Array = a.j
		var jv: Array = a.jv
		for i in 3:                                            # springs: shoulder stiff, wrist loose
			var k: float = stiff * [1.0, 0.75, 0.55][i]
			jv[i] += wrapf(goal[i] - j[i], -PI, PI) * k * delta
			jv[i] *= exp(-sqrt(k) * 1.15 * delta)
			j[i] += jv[i] * delta
		var kc := stiff * 0.5
		a.ca_v = float(a.ca_v) + wrapf(ca - float(a.ca), -PI, PI) * kc * delta
		a.ca_v = float(a.ca_v) * exp(-sqrt(kc) * 1.1 * delta)
		a.ca = float(a.ca) + float(a.ca_v) * delta
		a.open = lerpf(float(a.open), op, minf(1.0, delta * 20.0))
		var p1 := sh + Vector2.from_angle(j[0]) * ARM1
		var p2 := p1 + Vector2.from_angle(j[1]) * ARM2
		var p3 := p2 + Vector2.from_angle(j[2]) * ARM3
		_seg(a.a, sh, p1, Vector2(2, 5))
		_seg(a.b, p1, p2, Vector2(2, 5))
		_seg(a.c, p2, p3, Vector2(2, 6))
		var cl: Sprite2D = a.claw
		var cf := cos(float(a.ca)) < 0.0
		cl.flip_v = cf
		cl.position = p3
		cl.rotation = float(a.ca)
		cl.offset = -Vector2(2, 12 if cf else 11)
		var fg: Sprite2D = a.finger
		fg.flip_v = cf
		var hinge := Vector2(18.0, -2.0 if cf else 2.0)
		fg.position = p3 + hinge.rotated(float(a.ca))
		fg.rotation = float(a.ca) + float(a.open) * (-1.0 if cf else 1.0)
		fg.offset = -Vector2(2, 6 if cf else 3)


## Absolute angles of the three arm segments reaching from sh toward w: the merus lifts up
## and out (more the closer the target), the rest is 2-bone IK with the elbow bent down.
func _arm_angles(sh: Vector2, w: Vector2, side: float) -> Array:
	var d := w - sh
	var reach := ARM1 + ARM2 + ARM3
	var k := clampf(d.length() / reach, 0.0, 1.0)
	var a1 := d.angle() - side * lerpf(1.0, 0.05, k)
	var p1 := sh + Vector2.from_angle(a1) * ARM1
	var ik := _ik(p1, w, ARM2, ARM3, side, true)
	return [a1, (ik[0] - p1).angle(), (ik[1] - ik[0]).angle()]


func _seg(s: Sprite2D, from: Vector2, to: Vector2, pivot: Vector2) -> void:
	var ang := (to - from).angle()
	var f := cos(ang) < 0.0
	s.flip_v = f
	s.position = from.round()
	s.rotation = ang
	s.offset = -Vector2(pivot.x, s.texture.get_height() - 1 - pivot.y if f else pivot.y)


## 2-bone IK from a to target. elbow: bends down (arms) or up (legs). Returns [joint, end].
func _ik(a: Vector2, target: Vector2, l1: float, l2: float, side: float, elbow: bool) -> Array:
	var d := target - a
	var L := clampf(d.length(), 2.0, l1 + l2 - 0.5)
	var dirn := d.normalized() if d.length() > 0.01 else Vector2(side, 0)
	var ang := acos(clampf((l1 * l1 + L * L - l2 * l2) / (2.0 * l1 * L), -1.0, 1.0))
	var j := a + dirn.rotated((ang if elbow else -ang) * side) * l1
	return [j, a + dirn * L]


# ------------------------------------------------------------------ legs
func _rest_foot(leg: Dictionary) -> Vector2:
	var sw: float = leg.side * (1.0 if cos(rot) >= 0.0 else -1.0)  # rig-local side -> world side
	var x: float = position.x + sw * (26.0 + leg.i * 7.0)
	var s := _surface(x, position.y, gdir)
	return Vector2(x, s if not is_nan(s) else position.y + gdir * R)


func _plant_now(leg: Dictionary) -> void:
	var f := _rest_foot(leg)
	leg.plant = f
	leg.from = f
	leg.to = f
	leg.swing = -1.0


func _pose_legs(delta: float, air: bool) -> void:
	var moving := absf(vel.x) > 2.0
	var wdir := signf(vel.x)
	for leg in legs:
		var foot: Vector2
		var hip: Vector2 = leg.hip + Vector2(0, _bob * 0.7)
		if air or state == "dig":                              # legs splayed / scrabbling
			var k := sin(_t * (18.0 if state == "dig" else 6.0) + leg.i * 1.3) * (4.0 if state == "dig" else 2.0)
			foot = hip + Vector2(leg.side * (16.0 + leg.i * 4.0), 12.0 - leg.i * 2.0 + k)
		else:
			if leg.swing >= 0.0:
				leg.swing += delta / (0.16 / speed_k)
				if leg.swing >= 1.0:
					leg.swing = -1.0
					leg.plant = leg.to
			else:
				var rest := _rest_foot(leg)
				var off: float = ((leg.plant as Vector2) - rest).x
				var ph := fposmod(_gait + leg.off, 1.0)
				if (moving and ph < 0.25 and absf(off) > 4.0 and signf(off) != wdir) or absf(off) > 18.0 \
						or absf((leg.plant as Vector2).y - rest.y) > 10.0:
					leg.from = leg.plant
					leg.to = _rest_foot(leg) + Vector2(wdir * 8.0, 0)
					var s := _surface(leg.to.x, position.y, gdir)
					if not is_nan(s):
						leg.to = Vector2(leg.to.x, s)
					leg.swing = 0.0
			var wf: Vector2
			if leg.swing >= 0.0:
				var sw: float = leg.swing
				wf = (leg.from as Vector2).lerp(leg.to, smoothstep(0.0, 1.0, sw)) - Vector2(0, gdir * sin(sw * PI) * 8.0)
			else:
				wf = leg.plant
			foot = rig.to_local(wf)
		if _tuck > 0.0:
			foot = foot.lerp(Vector2(leg.side * (10.0 + leg.i * 3.0), 12.0), _tuck)
		if state == "dying":
			foot += Vector2(_rng.randf_range(-3, 3), _rng.randf_range(-3, 3))
		var ik := _ik(hip, foot, LEG1, LEG2, leg.side, false)
		_seg(leg.a, hip, ik[0], Vector2(2, 4))
		_seg(leg.b, ik[0], ik[1], Vector2(2, 4))


# ------------------------------------------------------------------ drawing
func _draw_clip() -> void:
	if not _dig_clip:
		clip.draw_rect(Rect2(-400, -400, 800, 800), Color.WHITE)
		return
	for cx in range(-9, 10):                                   # only below the roof while digging out
		var x := position.x + cx * 8.0
		var cy := _surface(x, position.y + 60.0, -1.0)
		if is_nan(cy):
			cy = _ceil_y
		clip.draw_rect(Rect2(cx * 8.0 - 4.0, cy - position.y, 8.0, 400.0), Color.WHITE)


func _draw_stalks() -> void:
	if _eye <= 0.05:
		return
	var dk := Color(0.1, 0.06, 0.1)
	for e in eyes:
		var base := Vector2(e.side * 8.0, -10.0 + _bob)
		var tip: Vector2 = e.pos + Vector2(0, 3)
		stalks.draw_line(base, tip, dk, 4.0)
		stalks.draw_line(base, tip, _stalk_col(), 2.0)


func _stalk_col() -> Color:
	return {"purple": Color(0.32, 0.2, 0.4), "brown": Color(0.4, 0.26, 0.16), "grey": Color(0.3, 0.31, 0.35)}.get(col, Color(0.3, 0.3, 0.3))


func _draw_pupils() -> void:
	if _eye <= 0.15:
		return
	var lp := rig.to_local(player.global_position)
	for e in eyes:
		var d: Vector2 = (lp - e.pos).normalized()
		if state == "dying":
			d = Vector2.from_angle(_t * 20.0 + e.side)
		var p: Vector2 = (e.pos + d * 2.0).round()
		over.draw_rect(Rect2(p + Vector2(-0.5, -2), Vector2(1, 4)).abs(), Color(0.08, 0.0, 0.02))
		over.draw_rect(Rect2(p + Vector2(-1, -1), Vector2(3, 2)), Color(0.08, 0.0, 0.02))


func _draw_fx() -> void:
	var rmax := float(def.slam_radius)
	for w in _waves:
		var a: float = 1.0 - w.r / (rmax + 6.0)
		var c := Color(0.7, 0.9, 1.0, 0.75 * a)
		fx.draw_arc(w.pos, w.r, 0.0, TAU, 40, c, 2.0)
		fx.draw_arc(w.pos, w.r * 0.8, 0.0, TAU, 32, Color(0.5, 0.75, 1.0, 0.35 * a), 1.0)
		for k in 10:                                          # bubbles riding the wave
			var ang: float = k * TAU / 10.0 + w.r * 0.05
			fx.draw_rect(Rect2((w.pos + Vector2.from_angle(ang) * w.r).round(), Vector2(2, 2)), Color(0.85, 0.97, 1.0, 0.8 * a))


# ------------------------------------------------------------------ combat
func _contact() -> void:
	var pp: Vector2 = player.global_position
	var lp := rig.to_local(pp)
	if pow(lp.x / 30.0, 2) + pow((lp.y - _bob) / 17.0, 2) < 1.0:
		world.hurt_player(float(def.contact_damage), global_position, self)
		return
	for side in [-1.0, 1.0]:
		var cc: Vector2 = (arms[side].claw as Sprite2D).global_transform * Vector2(12, 0)
		if cc.distance_to(pp) < 10.0:
			world.hurt_player(float(def.contact_damage), global_position, self)
			return


func hit_test(a: Vector2, b: Vector2) -> bool:
	if state in ["dig", "dying"]:
		return false
	var la := rig.to_local(a) - Vector2(0, _bob)
	var lb := rig.to_local(b) - Vector2(0, _bob)
	var k := Vector2(1.0 / 32.0, 1.0 / 19.0)
	var q := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, la * k, lb * k)
	if q.length() < 1.0:
		return true
	for side in [-1.0, 1.0]:
		var c: Vector2 = (arms[side].claw as Sprite2D).global_transform * Vector2(12, 0)
		if Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) < 10.0:
			return true
	return false


func hit_radius() -> float:
	return 28.0


func hurt(amount: float, from: Vector2, _knock: float) -> bool:
	if state in ["dig", "drop", "dying"]:
		return false
	if invuln:
		Game.popup.emit(global_position + Vector2(0, -30), "Blocked", Color(0.7, 0.72, 0.78))
		world.dust.puff(from.lerp(global_position, 0.7), Vector2(0, -6), Color(0.9, 0.9, 0.95), 3)
		return false
	hp -= amount
	_flash = 0.07
	Game.boss_hp(hp)
	Game.dealt(amount)                         # DPS Meter
	Game.popup.emit(global_position + Vector2(_rng.randf_range(-12, 12), -30), str(int(amount)), Color(1, 0.85, 0.3))
	if hp <= 0.0:
		hp = 0.0
		_go("dying")
		vel = Vector2.ZERO
		_waves.clear()
		for k in knights:
			if is_instance_valid(k):
				k.queue_free()
		return true
	return false


# ------------------------------------------------------------------ death
func _tick_die(delta: float) -> void:
	rig.position = Vector2(_rng.randf_range(-3, 3), _rng.randf_range(-2, 2)).round()
	world._shake = maxf(world._shake, 0.35)
	if _rng.randf() < 0.5:
		world.dust.puff(global_position + Vector2(_rng.randf_range(-30, 30), _rng.randf_range(-16, 16)),
				Vector2(_rng.randf_range(-20, 20), _rng.randf_range(-20, 10)), Color(0.85, 0.9, 1.0), 2)
	if _st >= 1.8:
		_pop()


func _pop() -> void:
	world._shake = 1.2
	var b := Node2D.new()                                      # a violent flash
	b.set_script(preload("res://scripts/blast.gd"))
	b.position = global_position
	world.add_child(b)
	b.setup(70.0, false, Color(1.0, 0.75, 0.55))
	var temp := Sprite2D.new()                                 # the shell bursts into pieces
	var at := AtlasTexture.new()
	at.atlas = body.texture
	at.region = Rect2(0, 0, body.texture.get_width() / 2.0, body.texture.get_height())
	temp.texture = at
	world.creature_root.add_child(temp)
	temp.global_position = body.global_position
	temp.modulate = Color(1, 1, 1)
	world.shatter_sprite(temp, 70)
	temp.queue_free()
	for side in [-1.0, 1.0]:
		var a: Dictionary = arms[side]
		for k in ["claw", "finger", "a", "b"]:
			var s: Sprite2D = a[k]
			world.shatter_sprite(_flat(s), 18 if k == "claw" else 8)
	for leg in legs:
		world.shatter_sprite(_flat(leg.a), 4)
		world.shatter_sprite(_flat(leg.b), 4)
	for e in eyes:
		world.shatter_sprite(_flat(e.spr), 6)
	for k in 30:
		world.dust.puff(global_position, Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(20, 70), Color(0.9, 0.92, 1.0), 2)
	world.creature_killed(self)
	world.bleed(global_position, 34.0)
	world.boss_defeated()
	queue_free()


## An unrotated copy of a part at its current place (shatter_sprite works on plain sprites).
func _flat(s: Sprite2D) -> Sprite2D:
	var t := Sprite2D.new()
	t.texture = s.texture
	t.centered = s.centered
	world.creature_root.add_child(t)
	t.global_position = s.global_position + (s.offset if not s.centered else Vector2.ZERO).rotated(s.global_rotation)
	t.offset = Vector2.ZERO
	t.flip_h = false
	t.queue_free()
	return t
