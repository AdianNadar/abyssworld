extends Node2D
## The Dark Goliath (boss #3): a giant grouper that guards its eggs in the grouper nests of the
## Dark Caverns (grouper_nest.gd). Woken by world.wake_goliath when a clutch is broken (or a baby
## hurt); Game.start_boss shows its bar and puts Evil Bind on (no mining or building).
##
## It is always drawn full size. It appears face-on (def.front: dark_goliath_front.png, 2 frames),
## fading in out of the dark and staring at you, then turns side-on and fights. It never gets
## stuck in the tight caves: when its body can't fit where it is going it melts into the dark
## (fades out, can't be hit) and fades back in, face-on again, somewhere it fits near you.
##
## Attacks (every hit also leaves you Inked for def.inked_time s):
##   gulp    the jaw slowly gapes (the warning), then a fast lunge; gulp_damage
##   suck    it opens wide and sucks you in (def.suction; a vortex of streaming water shows the pull);
##           reach its mouth and it chomps (chomp_damage)
##   vanish  melts into the dark, then fades in face-on beside you, eyes flaring, and lunges
##   ram     charges the nearest wall: the roof shakes and darkstone stalactites fall (rock_damage)
##   belch   belches a spread of ink clouds (ink_cloud.gd)
## If you hide where it can't reach (no room for it near you), it only uses suction, ink and the
## falling roof. Below def.phase2 of its health it is faster, chains suck -> gulp and vanish ->
## ram, and coughs up loosejaws. Leaves (world.end_goliath) if you die or swim GOLIATH_LEASH tiles
## off; dies via world.goliath_defeated (which drops def.drops).

const SUCK_RANGE := 170.0
const MOUTH_BITE := 18.0
const ROCK_WARN := 0.8
const STUCK_VANISH := 0.6
const FIT_STEP := 8.0
const FADE_OUT := 0.7
const FRONT_R := 24.0           # hit radius while it stares face-on

var def: Dictionary
var world: Node2D
var player: Node2D
var nest: Node2D
var hp := 6500.0
var max_hp := 6500.0
var mode := "intro"             # intro / front / vanish / dying / leave
var state := ""
var alpha := 0.0                # 0 gone .. 1 fully there
var staring := true             # the face-on view is showing
var vel := Vector2.ZERO
var face := 1.0
var p2 := false
var minions: Array = []
var rocks: Array = []           # {pos, vel, warn, tex}
var streaks: Array = []         # suction: water streaming into the mouth {p, v}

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
var _frames := 7
var _anim := 0.0
var _half := Vector2(40, 17)
var _mouth := 44.0

var sprite: Sprite2D
var glow: Sprite2D
var front: Sprite2D
var front_glow: Sprite2D
var light: PointLight2D
var fx: Node2D                  # falling rocks (world space)
var vortex: Node2D              # suction streaks (world space, additive)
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
	sprite = _sheet_sprite(d.tex, _frames, false)
	add_child(sprite)
	if d.has("glow_tex"):
		glow = _sheet_sprite(d.glow_tex, _frames, true)
		add_child(glow)
	var fp := "res://" + str(d.get("front", "assets/creatures/dark_goliath_front.png"))
	front = _sheet_sprite(load(fp), 2, false)
	add_child(front)
	var fg := fp.replace(".png", "_glow.png")
	if ResourceLoader.exists(fg):
		front_glow = _sheet_sprite(load(fg), 2, true)
		add_child(front_glow)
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
	vortex = Node2D.new()
	vortex.top_level = true
	vortex.z_index = 4
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	vortex.material = m
	vortex.draw.connect(_draw_vortex)
	add_child(vortex)
	for i in [1, 2, 3, 4]:
		var p := "res://assets/decor/dark/stal_dark_%d.png" % i
		if ResourceLoader.exists(p):
			_rock_tex.append(load(p))
	_set_mode("intro")
	Game.encounter(def)


func _sheet_sprite(t: Texture2D, n: int, additive: bool) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = t
	s.hframes = maxi(1, n)
	if additive:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		s.material = m
	return s


func _exit_tree() -> void:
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
		"intro": _tick_intro(delta)
		"front": _tick_front(delta)
		"vanish": _tick_vanish(delta)
		"dying": _tick_dying(delta)
		"leave": _tick_leave(delta)
	_tick_rocks(delta)
	_tick_streaks(delta)
	minions = minions.filter(func(c): return is_instance_valid(c))
	_sync(delta)


## Out of the dark behind the nest: its face fades in, full size, staring at you; it opens its
## mouth, the cave rumbles, and it turns on you.
func _tick_intro(_delta: float) -> void:
	staring = true
	alpha = clampf(_mt / 1.8, 0.0, 1.0)
	_eyes = 1.0 if _mt > 0.4 else 0.0
	if _mt > 2.6:
		world._shake = maxf(world._shake, 0.4)
	if _mt > 3.6:
		_turn()
		_set_mode("front")
		_go("cruise")


## Face-on -> side-on, facing you.
func _turn() -> void:
	staring = false
	alpha = 1.0
	face = signf(player.global_position.x - position.x) if absf(player.global_position.x - position.x) > 2.0 else face


func _tick_front(delta: float) -> void:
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
				_hit(float(def.get("gulp_damage", 55)), _mouth_pt())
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
	if _stuck > STUCK_VANISH:                # wedged: melts into the dark, back where it fits
		_stuck = 0.0
		_vanish()


func _pick() -> void:
	var d: float = position.distance_to(player.global_position)
	var opts := {}
	if _spot_near(player.global_position, 70.0).x == INF:
		opts = {"belch": 40.0, "ram": 30.0}          # you're hiding where it can't get at you
		if d < SUCK_RANGE:
			opts["suck"] = 30.0
	else:
		opts = {"gulp": 34.0, "vanish": 18.0, "belch": 12.0}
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
	_start("belch")


func _start(k: String) -> void:
	match k:
		"gulp": _go("gulp_tell")
		"suck": _go("suck")
		"vanish": _vanish()
		"ram":
			var dir := _wall_dir()
			if dir == 0.0:
				_ram_roof()
				return
			face = dir
			_go("ram_tell")
		"belch": _go("belch_tell")
		"cough": _go("cough_tell")
		_: _go("cruise")


# ================================================================== into the dark and back
func _vanish() -> void:
	_set_mode("vanish")
	_go("fade_out")


func _tick_vanish(delta: float) -> void:
	match state:
		"fade_out":                                   # melts into the dark, full size
			alpha = move_toward(alpha, 0.0, delta / FADE_OUT)
			vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-3.0 * delta))
			if _move(delta) == false:
				vel = Vector2.ZERO
			if _rng.randf() < delta * 25.0:
				world.dust.puff(position + Vector2(_rng.randf_range(-_half.x, _half.x), _rng.randf_range(-_half.y, _half.y)),
						Vector2(_rng.randf_range(-10, 10), _rng.randf_range(-12, 4)), Color(0.12, 0.08, 0.14), 2)
			if alpha <= 0.0:
				_go("hidden")
		"hidden":                                     # gone: where will it come back?
			if _t > (0.5 if p2 else 0.9):
				var spot := _spot_near(player.global_position, 110.0)
				if spot.x == INF and _t > 4.0:
					spot = _spot_near(nest.centre, 110.0)
					if spot.x == INF:
						spot = nest.centre
				if spot.x < INF:
					position = spot
					staring = true
					_go("stare")
		"stare":                                      # fades in face-on beside you, eyes flaring...
			alpha = move_toward(alpha, 1.0, delta / (0.8 * _quick()))
			_eyes = 2.0
			if alpha >= 1.0 and _t > 0.9 * _quick():  # ...then turns and lunges
				_turn()
				_set_mode("front")
				_aim = (player.global_position - position).normalized()
				face = signf(_aim.x) if absf(_aim.x) > 0.05 else face
				vel = _aim * float(def.get("lunge", 250))
				_go("gulp")
				world._shake = maxf(world._shake, 0.4)
				_next_after = "ram" if p2 else ""


## A spot round `at` (up to `reach` px out) where the whole body fits in open water and can see you.
func _spot_near(at: Vector2, reach: float) -> Vector2:
	for i in 40:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(minf(50.0, reach * 0.6), reach)
		var p := at + Vector2(cos(a) * r, sin(a) * r * 0.6)
		if _fits(p) and world.line_open(p, player.global_position):
			return p
	return Vector2(INF, INF)


# ================================================================== movement
func _fits(p: Vector2) -> bool:
	if world.boss_point_solid(p):
		return false
	for i in 12:
		var a := i * TAU / 12.0
		if world.boss_point_solid(p + Vector2(cos(a) * _half.x, sin(a) * _half.y) * 0.92):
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
	if staring:
		return position + Vector2(0, 9)
	return position + Vector2(face * _mouth * 0.95, 6.0)


## Which way the nearest wall is (within 26 tiles, level with the body), 0 for none.
func _wall_dir() -> float:
	var best := INF
	var dir := 0.0
	for s in [-1.0, 1.0]:
		for i in range(int(_half.x / 8.0) + 1, 27):
			if world.boss_point_solid(position + Vector2(s * i * 8.0, 0)):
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
	if staring:
		return p.distance_to(position) < FRONT_R + pad
	var l := p - position
	l.x *= face
	return (l.x * l.x) / pow(_half.x + pad, 2.0) + (l.y * l.y) / pow(_half.y + pad, 2.0) < 1.0


func _touch() -> void:
	if _touch_cd <= 0.0 and alpha > 0.6 and _in_body(player.global_position, 3.0):
		_touch_cd = 1.0
		_hit(float(def.get("contact_damage", 30)), position)


func _suck(delta: float) -> void:
	var m := _mouth_pt()
	var to_m: Vector2 = m - player.global_position
	var d := to_m.length()
	if d < SUCK_RANGE and signf(-to_m.x) == face and world.line_open(m, player.global_position):
		var k := 1.0 - d / SUCK_RANGE
		player.velocity += to_m.normalized() * float(def.get("suction", 300)) * (0.35 + 0.65 * k) * delta * (1.2 if p2 else 1.0)
	for i in 2:                                       # the water streaming in (drawn by the vortex)
		if _rng.randf() < delta * 40.0:
			var a := _rng.randf_range(-0.85, 0.85)
			var from := m + Vector2(face * cos(a), sin(a)) * _rng.randf_range(50.0, SUCK_RANGE)
			streaks.append({"p": from, "v": Vector2.ZERO, "life": 1.2})
	if _rng.randf() < delta * 6.0:
		world.dust.puff(m + Vector2(face * _rng.randf_range(30, 90), _rng.randf_range(-30, 30)), Vector2(-face * 60.0, 0),
				Color(0.55, 0.6, 0.75), 1)
	if not _bit and d < MOUTH_BITE:
		_bit = true
		_hit(float(def.get("chomp_damage", 75)), m)
		player.velocity += Vector2(face * 160.0, -40.0)
		_next_after = ""
		_go("recover")


func _tick_streaks(delta: float) -> void:
	var m := _mouth_pt()
	for s in streaks:
		var to_m: Vector2 = m - s.p
		var dd := to_m.length()
		s.v = s.v.lerp(to_m.normalized() * (90.0 + 260.0 * (1.0 - clampf(dd / SUCK_RANGE, 0.0, 1.0))), 1.0 - exp(-6.0 * delta))
		s.p += s.v * delta
		s.life -= delta
		if dd < 8.0 or state != "suck":
			s.life = minf(s.life, 0.1)
	streaks = streaks.filter(func(s): return s.life > 0.0)
	vortex.queue_redraw()


func _impact() -> void:
	vel = Vector2(-face * 40.0, 0)
	world._shake = maxf(world._shake, 0.9)
	_flash = 0.1
	for i in 10:
		world.dust.puff(position + Vector2(face * _half.x, _rng.randf_range(-_half.y, _half.y)),
				Vector2(-face * _rng.randf_range(10, 40), _rng.randf_range(-30, 10)), Color(0.3, 0.26, 0.36), 2)
	_drop_rocks()
	_next_after = "stunned"                           # dazed a moment: hit it now
	_go("recover")


## No wall to ram: it slams its tail and the roof comes down anyway (used when you hide).
func _ram_roof() -> void:
	world._shake = maxf(world._shake, 0.7)
	_drop_rocks()
	_go("recover")


func _drop_rocks() -> void:
	var n := 9 if p2 else 6
	var px: float = player.global_position.x
	for i in n:                                       # the roof comes down round you
		var x := px + _rng.randf_range(-130.0, 130.0) if i > 0 else px
		var top := _ceiling(Vector2(x, player.global_position.y))
		if top.x < INF:
			rocks.append({"pos": top, "vel": Vector2.ZERO, "warn": ROCK_WARN + _rng.randf() * 0.5,
					"tex": _rock_tex[_rng.randi() % _rock_tex.size()] if not _rock_tex.is_empty() else null})


## The roof straight above p (the bottom of the first solid cell up), INF if none close.
func _ceiling(p: Vector2) -> Vector2:
	var c := Vector2i((p / 8.0).floor())
	for i in 30:
		if world.boss_solid(c + Vector2i(0, -i)):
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
			_hit(float(def.get("rock_damage", 32)), r.pos - Vector2(0, 6))
		if hit_p or world.boss_point_solid(r.pos + Vector2(0, 2)):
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
func _hittable() -> bool:
	return mode in ["front", "vanish"] and alpha > 0.6


func hit_test(a: Vector2, b: Vector2) -> bool:
	if not _hittable():
		return false
	return _in_body(Geometry2D.get_closest_point_to_segment(position, a, b), 3.0)


func hit_radius() -> float:
	return (FRONT_R if staring else 34.0) if _hittable() else -1000.0


func hurt(amount: float, from: Vector2, _knock: float) -> bool:
	if not _hittable():
		return false
	hp -= amount
	_flash = 0.08
	Game.dealt(amount)
	Game.popup.emit(position + Vector2(_rng.randf_range(-12, 12), -_half.y - 4), str(int(amount)), Color(1, 0.85, 0.3))
	world.dust.puff(from.lerp(position, 0.7), Vector2(0, -10), Color(0.6, 0.55, 0.75), 3)
	if hp <= 0.0:
		hp = 0.0
		Game.boss_hp(0.0)
		staring = false
		alpha = 1.0
		_set_mode("dying")
		world._shake = 1.0
		return false
	if not p2 and hp <= max_hp * float(def.get("phase2", 0.5)):
		p2 = true                                    # enraged: into the dark, faster from now on
		world._shake = maxf(world._shake, 0.8)
		Game.message("The Dark Goliath is enraged!", Color(0.7, 0.6, 1.0))
		if mode == "front":
			_vanish()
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
		world.goliath_defeated(self)
		queue_free()


## The fight was abandoned: it melts back into the dark and is gone.
func leave() -> void:
	if mode in ["leave", "dying"]:
		return
	_set_mode("leave")


func _tick_leave(delta: float) -> void:
	alpha = move_toward(alpha, 0.0, delta / 1.0)
	vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-3.0 * delta))
	position += vel * delta
	if alpha <= 0.0:
		queue_free()


# ================================================================== drawing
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
	var tilt := clampf(vel.y / 200.0, -0.3, 0.3) * face if mode == "front" else 0.0
	var gaping := (mode == "intro" and _mt > 2.4) or (state == "stare" and _t > 0.6)
	for sp in [sprite, glow]:
		if sp:
			sp.visible = not staring
			sp.frame = _frame()
			sp.flip_h = face < 0.0
			sp.rotation = tilt
	for sp in [front, front_glow]:
		if sp:
			sp.visible = staring
			sp.frame = 1 if gaping else 0
	var body := Color(1.6, 1.6, 1.6) if _flash > 0.0 else Color.WHITE
	if mode == "dying":
		alpha = clampf(1.0 - (_mt - 1.6), 0.0, 1.0)
	body.a = alpha
	sprite.modulate = body
	front.modulate = body
	var eyes := clampf(maxf(alpha, (0.0 if mode == "dying" else _eyes * 0.5)) * (1.0 + 0.4 * _eyes), 0.0, 1.0)
	if mode == "intro":                              # the eyes show first, before the body
		eyes = clampf(_mt / 0.8, 0.0, 1.0)
	for g in [glow, front_glow]:
		if g:
			g.modulate = Color(1, 1, 1, eyes)
	light.energy = lerpf(light.energy, 0.9 * alpha + 0.3 * _eyes, 1.0 - exp(-4.0 * delta))


func _draw_fx() -> void:
	for r in rocks:
		var t: Texture2D = r.tex
		if r.warn > 0.0:                              # a crack shivers under the roof before it drops
			fx.draw_line(r.pos + Vector2(-3, 1), r.pos + Vector2(3, 1), Color(0.6, 0.5, 0.8, 0.5 + 0.5 * sin(r.warn * 30.0)), 1.0)
		if t:
			fx.draw_texture(t, r.pos - Vector2(t.get_width() / 2.0, 0))
		else:
			fx.draw_rect(Rect2(r.pos - Vector2(3, 0), Vector2(6, 8)), Color(0.25, 0.22, 0.3))


## Suction: streaks of water rushing into the mouth, and rings closing in on it.
func _draw_vortex() -> void:
	for s in streaks:
		var v: Vector2 = s.v
		var L := clampf(v.length() * 0.06, 2.0, 10.0)
		var a := clampf(s.life * 2.0, 0.0, 1.0) * 0.55
		vortex.draw_line(s.p - v.normalized() * L, s.p, Color(0.6, 0.85, 1.0, a), 1.0)
	if state == "suck":
		var m := _mouth_pt()
		var ang := Vector2(-face, 0).angle()
		for i in 3:
			var r := 28.0 - fmod(_t * 36.0 + i * 9.0, 27.0)
			var a := clampf(r / 28.0, 0.0, 1.0) * 0.6
			vortex.draw_arc(m, r, ang - 1.0, ang + 1.0, 12, Color(0.55, 0.8, 1.0, a), 1.0)
