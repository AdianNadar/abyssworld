extends Node2D
## The Dark Goliath (boss #3): a giant grouper that guards its eggs in the grouper nests of the
## Dark Caverns (grouper_nest.gd). Woken by world.wake_goliath when a clutch is broken (or a baby
## hurt); Game.start_boss shows its bar and puts Evil Bind on (no mining or building).
##
## Two depths: in front (solid: it swims, bites and can be hit) and in the background (drawn
## small and dark behind the rock, between the Walls and Tiles layers: only its glowing eyes and
## spots show; it passes behind any rock and can't be hit). It never gets stuck in the tight
## caves: whenever its body can't fit where it is going, it sinks into the background and comes
## out somewhere it fits.
##
## Attacks (every hit also leaves you Inked for def.inked_time s):
##   gulp    the jaw slowly gapes (the warning), then a fast lunge; gulp_damage
##   suck    it opens wide and sucks you in (def.suction); reach its mouth and it chomps (chomp_damage)
##   ambush  sinks into the dark, drifts behind the rock after you, its eyes flare, then it bursts out
##   ram     charges the nearest wall: the roof shakes and darkstone stalactites fall (rock_damage)
##   belch   belches a spread of ink clouds (ink_cloud.gd)
## Below def.phase2 of its health it is faster, chains suck -> gulp and ambush -> ram, and coughs
## up loosejaws. Leaves (world.end_goliath) if you die or swim GOLIATH_LEASH tiles off; dies via
## world.goliath_defeated.

const BACK_SCALE := 0.5
const BACK_TINT := Color(0.34, 0.3, 0.44)
const SUCK_RANGE := 170.0
const MOUTH_BITE := 18.0
const ROCK_WARN := 0.8
const STUCK_SINK := 0.6
const FIT_STEP := 8.0

var def: Dictionary
var world: Node2D
var player: Node2D
var nest: Node2D
var hp := 6500.0
var max_hp := 6500.0
var mode := "emerge"            # emerge / front / back / dying / leave
var state := ""
var depth := 1.0                # 0 front .. 1 background
var vel := Vector2.ZERO
var face := 1.0
var p2 := false
var minions: Array = []
var rocks: Array = []           # {pos, vel, warn, tex}

var _t := 0.0                   # time in the state
var _mt := 0.0                  # time in the mode
var _aim := Vector2.RIGHT
var _bit := false
var _goal := Vector2.ZERO
var _stuck := 0.0
var _touch_cd := 0.0
var _flash := 0.0
var _eyes := 0.0                # extra eye glow (flare)
var _next_after := ""           # phase 2 combos: the attack that follows
var _rng := RandomNumberGenerator.new()
var _fw := 0.0
var _fh := 0.0
var _frames := 7
var _anim := 0.0
var _half := Vector2(40, 17)
var _mouth := 44.0

var sprite: Sprite2D
var glow: Sprite2D
var back: Node2D                # the background double, under world.walls
var back_body: Sprite2D
var back_glow: Sprite2D
var light: PointLight2D
var fx: Node2D
var _rock_tex: Array = []


func is_boss() -> bool:
	return true


func setup(w: Node2D, d: Dictionary, n: Node2D, seed_: int) -> void:
	world = w
	player = w.player
	def = d
	nest = n
	_rng.seed = seed_
	max_hp = float(d.hp)
	hp = max_hp
	_frames = int(d.frames)
	_half = Vector2(float(d.body[0]), float(d.body[1]))
	_mouth = float(d.get("mouth", 44))
	position = n.centre
	face = 1.0 if player.global_position.x > position.x else -1.0
	add_to_group("creatures")
	z_index = 2
	sprite = _body_sprite(d.tex)
	add_child(sprite)
	if d.has("glow_tex"):
		glow = _glow_sprite(d.glow_tex)
		add_child(glow)
	back = Node2D.new()
	world.walls.add_child(back)                     # drawn after the walls, before the rock in front
	back_body = _body_sprite(d.tex)
	back.add_child(back_body)
	if d.has("glow_tex"):
		back_glow = _glow_sprite(d.glow_tex)
		back.add_child(back_glow)
	light = PointLight2D.new()
	light.texture = w._light_tex
	light.color = Color(0.55, 0.8, 1.0)
	light.energy = 0.0
	light.texture_scale = 2.4
	add_child(light)
	fx = Node2D.new()
	fx.top_level = true
	fx.z_index = 4
	fx.draw.connect(_draw_fx)
	add_child(fx)
	for i in [1, 2, 3, 4]:
		var p := "res://assets/decor/dark/stal_dark_%d.png" % i
		if ResourceLoader.exists(p):
			_rock_tex.append(load(p))
	_fw = d.tex.get_width() / float(_frames)
	_fh = d.tex.get_height()
	_set_mode("emerge")
	Game.encounter(def)


func _body_sprite(t: Texture2D) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = t
	s.hframes = _frames if _frames > 0 else int(def.frames)
	return s


func _glow_sprite(t: Texture2D) -> Sprite2D:
	var g := _body_sprite(t)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	g.material = m
	return g


func _exit_tree() -> void:
	if is_instance_valid(back):
		back.queue_free()
	for m in minions:
		if is_instance_valid(m):
			m.queue_free()


# ================================================================== state machine
func _set_mode(m: String) -> void:
	mode = m
	_mt = 0.0
	state = ""
	_t = 0.0


func _go(s: String) -> void:
	state = s
	_t = 0.0
	_bit = false


func _speed() -> float:
	return float(def.get("speed", 20)) * (1.35 if p2 else 1.0)


func _quick() -> float:                     # wind-ups shorten in phase 2
	return 0.7 if p2 else 1.0


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	_t += delta
	_mt += delta
	_anim += delta
	_flash = maxf(0.0, _flash - delta)
	_eyes = maxf(0.0, _eyes - delta * 1.5)
	_touch_cd = maxf(0.0, _touch_cd - delta)
	match mode:
		"emerge": _tick_emerge(delta)
		"front": _tick_front(delta)
		"back": _tick_back(delta)
		"dying": _tick_dying(delta)
		"leave": _tick_leave(delta)
	_tick_rocks(delta)
	minions = minions.filter(func(c): return is_instance_valid(c))
	_sync(delta)


## Out of the dark behind the nest: the eyes open first, the silhouette gathers round them, then
## it swims forward out of the wall.
func _tick_emerge(_delta: float) -> void:
	depth = 1.0
	if _mt > 3.2:
		depth = clampf(1.0 - (_mt - 3.2) / 1.0, 0.0, 1.0)
		world._shake = maxf(world._shake, 0.35)
		if _rng.randf() < 0.5:
			world.dust.puff(position + Vector2(_rng.randf_range(-_half.x, _half.x), _rng.randf_range(-_half.y, _half.y)),
					Vector2(_rng.randf_range(-20, 20), _rng.randf_range(-20, 5)), Color(0.3, 0.26, 0.36), 2)
	face = signf(player.global_position.x - position.x) if absf(player.global_position.x - position.x) > 4.0 else face
	if _mt > 4.2:
		depth = 0.0
		_set_mode("front")
		_go("cruise")


func _tick_front(delta: float) -> void:
	depth = move_toward(depth, 0.0, delta * 3.0)
	var to_p: Vector2 = player.global_position - position
	match state:
		"cruise":
			var side := -signf(to_p.x) if absf(to_p.x) > 2.0 else -face
			_goal = player.global_position + Vector2(side * 70.0, -10.0)
			_swim_to(_goal, _speed(), delta)
			_look(to_p)
			if _t > _rng.randf_range(1.2, 2.2) * _quick():
				_pick()
		"gulp_tell":
			vel = vel.lerp(-to_p.normalized() * 10.0, 1.0 - exp(-4.0 * delta))   # draws back, jaw gaping
			_look(to_p)
			_aim = to_p.normalized()
			_eyes = 1.0
			_move(delta)
			if _t > 0.9 * _quick():
				_go("gulp")
				vel = _aim * float(def.get("lunge", 250)) * (1.15 if p2 else 1.0)
		"gulp":
			vel = vel.move_toward(Vector2.ZERO, 220.0 * delta)
			if not _move(delta):
				vel = Vector2.ZERO
			if not _bit and _mouth_pt().distance_to(player.global_position) < MOUTH_BITE:
				_bit = true
				_hit(float(def.get("gulp_damage", 80)), _mouth_pt())
			if _t > 0.55:
				_go("recover")
		"recover":
			vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-3.0 * delta))
			_move(delta)
			if _t > (1.4 if _next_after == "stunned" else 0.8 * _quick()):
				_next_after = "" if _next_after == "stunned" else _next_after
				if _next_after != "":
					var n := _next_after
					_next_after = ""
					_start(n)
				else:
					_go("cruise")
		"suck":
			vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-4.0 * delta))
			_move(delta)
			_look(to_p)
			_suck(delta)
			if _t > 2.6:
				_next_after = "gulp" if p2 else ""
				_go("recover")
		"ram_tell":
			vel = vel.lerp(Vector2(-face * 30.0, 0), 1.0 - exp(-5.0 * delta))
			_move(delta)
			_eyes = 1.0
			if _t > 0.7 * _quick():
				_go("ram")
				vel = Vector2(face * float(def.get("lunge", 250)) * 1.1, 0)
		"ram":
			if not _move(delta) or _t > 2.5:
				_impact()
		"belch_tell":
			vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-4.0 * delta))
			_move(delta)
			_look(to_p)
			if _t > 0.55 * _quick():
				_belch(to_p.normalized())
				_go("recover")
		"cough_tell":
			vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-4.0 * delta))
			_move(delta)
			_look(to_p)
			if _t > 0.6:
				_cough()
				_go("recover")
	_touch()
	if _stuck > STUCK_SINK:                  # wedged: into the dark, out again where it fits
		_stuck = 0.0
		_sink("ambush")


func _pick() -> void:
	var d: float = position.distance_to(player.global_position)
	var opts := {"gulp": 34.0, "ambush": 18.0, "belch": 12.0}
	if d < SUCK_RANGE:
		opts["suck"] = 22.0
	if _wall_dir() != 0.0:
		opts["ram"] = 16.0
	if p2 and minions.size() < 3:
		opts["cough"] = 10.0
	var total := 0.0
	for k in opts:
		total += float(opts[k])
	var r := _rng.randf() * total
	for k in opts:
		r -= float(opts[k])
		if r <= 0.0:
			_start(k)
			return
	_start("gulp")


func _start(k: String) -> void:
	match k:
		"gulp": _go("gulp_tell")
		"suck": _go("suck")
		"ambush": _sink("ambush")
		"ram":
			var dir := _wall_dir()
			if dir == 0.0:
				_go("gulp_tell")
				return
			face = dir
			_go("ram_tell")
		"belch": _go("belch_tell")
		"cough": _go("cough_tell")
		_: _go("cruise")


# ================================================================== background
func _sink(why: String) -> void:
	_set_mode("back")
	_go("sink")
	_next_after = why


func _tick_back(delta: float) -> void:
	match state:
		"sink":
			depth = move_toward(depth, 1.0, delta / 0.7)
			vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-3.0 * delta))
			position += vel * delta
			if depth >= 1.0:
				_go("lurk")
		"lurk":                                       # drifting behind the rock after you, eyes showing
			var to_p: Vector2 = player.global_position - position
			vel = vel.lerp(to_p.limit_length(1.0) * 75.0 * (1.3 if p2 else 1.0), 1.0 - exp(-2.0 * delta))
			position += vel * delta
			_look(to_p)
			if _t > (1.4 if p2 else 2.0) and to_p.length() < 140.0:
				var spot := _spot_near(player.global_position)
				if spot.x < INF:
					_goal = spot
					_go("flare")
			if _t > 6.0:                              # nowhere to come out near you: by the nest
				_goal = _spot_near(nest.centre)
				if _goal.x == INF:
					_goal = nest.centre
				_go("flare")
		"flare":                                      # the eyes flare: it's about to burst out here
			position = position.lerp(_goal, 1.0 - exp(-6.0 * delta))
			_eyes = 2.0
			_look(player.global_position - position)
			if _t > 0.75 * _quick():
				position = _goal
				_go("burst")
		"burst":
			depth = move_toward(depth, 0.0, delta / 0.25)
			if depth <= 0.0:
				_set_mode("front")
				_aim = (player.global_position - position).normalized()
				face = signf(_aim.x) if absf(_aim.x) > 0.05 else face
				vel = _aim * float(def.get("lunge", 250))
				_go("gulp")
				world._shake = maxf(world._shake, 0.4)
				_next_after = "ram" if p2 else ""


## A spot round `at` where the whole body fits in open water and can see you.
func _spot_near(at: Vector2) -> Vector2:
	for i in 40:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(50.0, 110.0)
		var p := at + Vector2(cos(a) * r, sin(a) * r * 0.6)
		if _fits(p) and world.line_open(p, player.global_position):
			return p
	return Vector2(INF, INF)


# ================================================================== movement
func _fits(p: Vector2) -> bool:
	if world.point_solid(p):
		return false
	for i in 12:
		var a := i * TAU / 12.0
		if world.point_solid(p + Vector2(cos(a) * _half.x, sin(a) * _half.y) * 0.92):
			return false
	return true


## Moves by vel; slides along rock. False when it couldn't move at all.
func _move(delta: float) -> bool:
	var step := vel * delta
	if step.length() < 0.01:
		return true
	var n := int(ceil(step.length() / FIT_STEP))
	var moved := false
	for i in n:
		var s := step / n
		if _fits(position + s):
			position += s
			moved = true
		elif absf(s.x) > 0.01 and _fits(position + Vector2(s.x, 0)):
			position.x += s.x
			vel.y *= 0.5
			moved = true
		elif absf(s.y) > 0.01 and _fits(position + Vector2(0, s.y)):
			position.y += s.y
			vel.x *= 0.5
			moved = true
		else:
			break
	if not _fits(position):
		_stuck += 1.0                             # inside rock (an edit under it): out at once
	elif moved:
		_stuck = maxf(0.0, _stuck - delta)
	else:
		_stuck += delta
	return moved


func _swim_to(p: Vector2, spd: float, delta: float) -> void:
	var want := (p - position).limit_length(1.0) * spd
	vel = vel.lerp(want, 1.0 - exp(-1.5 * delta))
	_move(delta)


func _look(to_p: Vector2) -> void:
	if absf(to_p.x) > 12.0:
		face = signf(to_p.x)


func _mouth_pt() -> Vector2:
	return position + Vector2(face * _mouth * 0.95, 6.0) * _scale()


## Which way the nearest wall is (within 26 tiles, level with the body), 0 for none.
func _wall_dir() -> float:
	var best := INF
	var dir := 0.0
	for s in [-1.0, 1.0]:
		for i in range(int(_half.x / 8.0) + 1, 27):
			if world.point_solid(position + Vector2(s * i * 8.0, 0)):
				if i < best:
					best = i
					dir = s
				break
	return dir


# ================================================================== attacks
func _hit(amount: float, from: Vector2) -> void:
	var before: float = Game.life
	world.hurt_player(amount, from, self)
	if Game.life < before:
		Game.add_buff("inked", float(def.get("inked_time", 1.0)))


func _in_body(p: Vector2, pad: float) -> bool:
	var l := (p - position) / _scale()
	l.x *= face
	return (l.x * l.x) / pow(_half.x + pad, 2.0) + (l.y * l.y) / pow(_half.y + pad, 2.0) < 1.0


func _touch() -> void:
	if _touch_cd <= 0.0 and depth < 0.5 and _in_body(player.global_position, 3.0):
		_touch_cd = 1.0
		_hit(float(def.get("contact_damage", 35)), position)


func _suck(delta: float) -> void:
	var m := _mouth_pt()
	var to_m: Vector2 = m - player.global_position
	var d := to_m.length()
	if d < SUCK_RANGE and signf(-to_m.x) == face and world.line_open(m, player.global_position):
		var k := 1.0 - d / SUCK_RANGE
		player.velocity += to_m.normalized() * float(def.get("suction", 300)) * (0.35 + 0.65 * k) * delta * (1.2 if p2 else 1.0)
	if _rng.randf() < delta * 30.0:                   # the water streaming in
		var a := _rng.randf_range(-0.9, 0.9)
		var from := m + Vector2(face * cos(a), sin(a)) * _rng.randf_range(40.0, SUCK_RANGE * 0.8)
		world.dust.puff(from, (m - from) * 1.8, Color(0.55, 0.6, 0.75), 1)
	if not _bit and d < MOUTH_BITE:
		_bit = true
		_hit(float(def.get("chomp_damage", 110)), m)
		player.velocity += Vector2(face * 160.0, -40.0)
		_next_after = ""
		_go("recover")


func _impact() -> void:
	vel = Vector2(-face * 40.0, 0)
	world._shake = maxf(world._shake, 0.9)
	_flash = 0.1
	for i in 10:
		world.dust.puff(position + Vector2(face * _half.x, _rng.randf_range(-_half.y, _half.y)),
				Vector2(-face * _rng.randf_range(10, 40), _rng.randf_range(-30, 10)), Color(0.3, 0.26, 0.36), 2)
	var n := 9 if p2 else 6
	var px: float = player.global_position.x
	for i in n:                                       # the roof comes down round you
		var x := px + _rng.randf_range(-130.0, 130.0) if i > 0 else px
		var top := _ceiling(Vector2(x, player.global_position.y))
		if top.x < INF:
			rocks.append({"pos": top, "vel": Vector2.ZERO, "warn": ROCK_WARN + _rng.randf() * 0.5,
					"tex": _rock_tex[_rng.randi() % _rock_tex.size()] if not _rock_tex.is_empty() else null})
	_next_after = "stunned"                           # dazed a moment: hit it now
	_go("recover")


## The roof straight above p (the bottom of the first solid cell up), INF if none close.
func _ceiling(p: Vector2) -> Vector2:
	var c := Vector2i((p / 8.0).floor())
	for i in 30:
		if world.solid.has(c + Vector2i(0, -i)):
			return Vector2(p.x, (c.y - i + 1) * 8.0)
	return Vector2(INF, INF)


func _tick_rocks(delta: float) -> void:
	for r in rocks:
		if r.warn > 0.0:
			r.warn -= delta
			if _rng.randf() < delta * 10.0:
				world.dust.puff(r.pos + Vector2(_rng.randf_range(-3, 3), 2), Vector2(0, 20), Color(0.35, 0.3, 0.42), 1)
			continue
		r.vel.y = minf(r.vel.y + 420.0 * delta, 300.0)
		r.pos += r.vel * delta
		var hit_p: bool = r.pos.distance_to(player.global_position + Vector2(0, -2)) < 9.0
		if hit_p:
			_hit(float(def.get("rock_damage", 40)), r.pos - Vector2(0, 6))
		if hit_p or world.point_solid(r.pos + Vector2(0, 2)):
			r["dead"] = true
			for k in 4:
				world.dust.puff(r.pos, Vector2(_rng.randf_range(-30, 30), _rng.randf_range(-30, -5)), Color(0.3, 0.27, 0.38), 1)
	rocks = rocks.filter(func(r): return not r.has("dead"))
	fx.queue_redraw()


func _belch(dir: Vector2) -> void:
	var ink := {"ink_radius": 22.0, "ink_life": 3.5, "ink_dps": 10.0, "inked_time": float(def.get("inked_time", 1.0))}
	var spread := [-0.35, 0.0, 0.35] if not p2 else [-0.5, -0.17, 0.17, 0.5]
	for a in spread:
		for k in [1, 2]:
			world.ink_cloud(_mouth_pt() + dir.rotated(a) * (22.0 + k * 26.0), ink)
	world.dust.puff(_mouth_pt(), dir * 40.0, Color(0.15, 0.05, 0.1), 8)


func _cough() -> void:
	var d: Dictionary = Game.creatures.get("loosejaw", {})
	if d.is_empty():
		return
	for i in 2:
		var c: Node2D = world.spawn_creature(d, _mouth_pt() + Vector2(face * 8.0, _rng.randf_range(-6, 6)))
		minions.append(c)
	world.dust.puff(_mouth_pt(), Vector2(face * 30.0, 0), Color(0.4, 0.2, 0.3), 6)


# ================================================================== damage
func hit_test(a: Vector2, b: Vector2) -> bool:
	if depth > 0.5 or mode != "front":
		return false
	var q := Geometry2D.get_closest_point_to_segment(position, a, b)
	return _in_body(q, 3.0)


func hit_radius() -> float:
	return 34.0 if depth < 0.5 and mode == "front" else -1000.0


func hurt(amount: float, from: Vector2, _knock: float) -> bool:
	if mode != "front" or depth > 0.5:
		return false
	hp -= amount
	_flash = 0.08
	Game.dealt(amount)
	Game.popup.emit(position + Vector2(_rng.randf_range(-12, 12), -_half.y - 4), str(int(amount)), Color(1, 0.85, 0.3))
	world.dust.puff(from.lerp(position, 0.7), Vector2(0, -10), Color(0.6, 0.55, 0.75), 3)
	if hp <= 0.0:
		hp = 0.0
		Game.boss_hp(0.0)
		_set_mode("dying")
		world._shake = 1.0
		return false
	if not p2 and hp <= max_hp * float(def.get("phase2", 0.5)):
		p2 = true                                    # enraged: back into the dark, faster from now on
		world._shake = maxf(world._shake, 0.8)
		Game.message("The Dark Goliath is enraged!", Color(0.7, 0.6, 1.0))
		_sink("ambush")
	Game.boss_hp(hp)
	return false


func _tick_dying(delta: float) -> void:
	vel = vel.lerp(Vector2(0, 8), 1.0 - exp(-2.0 * delta))
	position += vel * delta
	_flash = 0.05 if fmod(_mt, 0.3) < 0.1 else 0.0
	if _rng.randf() < delta * 20.0:
		world.dust.puff(position + Vector2(_rng.randf_range(-_half.x, _half.x), _rng.randf_range(-_half.y, _half.y)),
				Vector2(_rng.randf_range(-20, 20), _rng.randf_range(-30, 0)), Color(0.55, 0.85, 1.0), 2)
	if _mt > 2.6:
		for i in 30:
			world.dust.puff(position + Vector2(_rng.randf_range(-_half.x, _half.x), _rng.randf_range(-_half.y, _half.y)),
					Vector2(_rng.randf_range(-40, 40), _rng.randf_range(-40, 10)), Color(0.3, 0.26, 0.4), 3)
		world.goliath_defeated()
		queue_free()


## The fight was abandoned: back into the dark and gone.
func leave() -> void:
	if mode in ["leave", "dying"]:
		return
	_set_mode("leave")


func _tick_leave(delta: float) -> void:
	depth = move_toward(depth, 1.0, delta / 0.8)
	vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-3.0 * delta))
	position += vel * delta
	if _mt > 1.6:
		queue_free()


# ================================================================== drawing
func _scale() -> float:
	return lerpf(1.0, BACK_SCALE, depth)


func _frame() -> int:
	var sw := int(def.get("swim_frames", 4))
	match state:
		"gulp_tell", "belch_tell", "cough_tell", "ram_tell":
			return sw
		"gulp":
			return sw + 1 if _t < 0.4 else sw + 2
		"suck":
			return sw + 1
		"recover":
			return sw + 2 if _t < 0.2 else int(_anim * float(def.get("fps", 2.5))) % sw
	return int(_anim * float(def.get("fps", 2.5)) * (1.5 if vel.length() > 60.0 else 1.0)) % sw


func _sync(delta: float) -> void:
	var f := _frame()
	var front := depth < 0.5 and mode != "emerge"
	var s := _scale()
	var tilt := clampf(vel.y / 200.0, -0.3, 0.3) * face if mode == "front" else 0.0
	var appear := 1.0
	var eyes := 1.0 + _eyes
	if mode == "emerge":                             # eyes first, then the body gathers round them
		appear = clampf((_mt - 1.2) / 1.6, 0.0, 1.0)
		eyes = clampf(_mt / 1.0, 0.0, 1.0) * 1.6
	if mode == "leave":
		appear = clampf(1.0 - _mt / 1.4, 0.0, 1.0)
		eyes = appear
	for sp in [sprite, glow]:
		if sp:
			sp.visible = front
			sp.frame = f
			sp.flip_h = face < 0.0
			sp.scale = Vector2.ONE * s
			sp.rotation = tilt
	for sp in [back_body, back_glow]:
		if sp:
			sp.visible = not front
			sp.frame = f
			sp.flip_h = face < 0.0
			sp.scale = Vector2.ONE * s
	back.position = position
	sprite.modulate = Color(1.6, 1.6, 1.6) if _flash > 0.0 else Color.WHITE
	if mode == "dying":
		sprite.modulate.a = clampf(1.0 - (_mt - 1.6), 0.0, 1.0)
	if glow:
		glow.modulate = Color(1, 1, 1, clampf(eyes, 0.0, 1.0))
	back_body.modulate = Color(BACK_TINT.r, BACK_TINT.g, BACK_TINT.b, 0.85 * appear)
	if back_glow:
		back_glow.modulate = Color(1, 1, 1, clampf(eyes, 0.0, 1.0) * (0.6 + 0.4 * appear))
		back_glow.scale = Vector2.ONE * s * (1.0 + 0.08 * _eyes)
	light.energy = lerpf(light.energy, (0.9 if front else 0.35 + 0.3 * _eyes) * (appear if mode in ["emerge", "leave"] else 1.0), 1.0 - exp(-4.0 * delta))
	if mode == "dying":
		light.energy *= clampf(1.0 - (_mt - 1.6), 0.0, 1.0)


func _draw_fx() -> void:
	for r in rocks:
		var t: Texture2D = r.tex
		if r.warn > 0.0:                              # a crack shivers under the roof before it drops
			fx.draw_line(r.pos + Vector2(-3, 1), r.pos + Vector2(3, 1), Color(0.6, 0.5, 0.8, 0.5 + 0.5 * sin(r.warn * 30.0)), 1.0)
		if t:
			fx.draw_texture(t, r.pos - Vector2(t.get_width() / 2.0, 0))
		else:
			fx.draw_rect(Rect2(r.pos - Vector2(3, 0), Vector2(6, 8)), Color(0.25, 0.22, 0.3))
