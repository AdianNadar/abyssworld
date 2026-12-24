extends Node2D
## Drowned sailors (ai "sailor", weapon "cutlass" / "musket"; assets/creatures/wrecks.json).
## Body frames (swim kick / hover / lunge / brace / recoil) + a separate weapon-arm sprite
## rotated at the shoulder, + Verlet cloth / hair streamers, so limbs, weapon and clothing
## all move on their own. Weightless: floaty acceleration, slow bob, no gravity.
##   dormant   faded almost to nothing, drifting where it drowned (deep inside the hulls).
##             You come near -> it materialises (eyes flare, motes) and wakes.
##   patrol    drifts between points in its wreck.
##   cutlass   hunts you through the wreck along a tile path, then: windup (blade raised
##             back - the tell), swing (a wide slashing arc, lunging), recover (open to hits).
##   musket    keeps keep[0]..keep[1] px away: aims (the barrel tracks you, a glint grows at
##             the muzzle, it locks just before firing so you can dodge), fires a spectral
##             ball, then repositions sideways or slips behind wreckage. Backs off if you close.
## Attacks need world.take_attack(). Hitting one interrupts a windup / aim.

const PATH_R := 34                # BFS radius in tiles
const CLEAR := Vector2(4, 10)     # body half-size for movement / pathing

var def: Dictionary
var world: Node2D
var player: Node2D
var sprite: Sprite2D
var glow: Sprite2D
var arm: Sprite2D
var hp := 10.0
var pack: Array = []
var state := "dormant"
var vel := Vector2.ZERO
var face := 1.0
var home := Vector2.ZERO
var musket := false
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _timer := 0.0
var _atk_cd := 0.0
var _hurt_flash := 0.0
var _hp_show := 0.0
var _fade := 0.12                 # 0 invisible .. 1 fully materialised
var _anim := 0.0
var _arm_ang := 0.5               # weapon arm angle relative to facing (+ = down)
var _aim := Vector2.RIGHT         # world-space aim (musket) / swing direction
var _swing_from := 0.0
var _hit_done := false
var _path: Array = []
var _path_t := 0.0
var _goal := Vector2.ZERO
var _cloth: Array = []            # streamers: [anchor offset (facing right), points, prev points, colour, len]
var _ghosts: Array = []           # afterimage trail
var _ghost_t := 0.0
var _arc: Array = []              # cutlass swing trail: [angle, age]
var _seen_t := 0.0


func setup(w: Node2D, d: Dictionary, pos: Vector2, seed_: int) -> void:
	world = w
	player = w.player
	def = d
	_rng.seed = seed_
	hp = float(d.hp)
	position = pos
	home = pos
	musket = str(d.get("weapon", "cutlass")) == "musket"
	face = 1.0 if _rng.randf() < 0.5 else -1.0
	sprite = Sprite2D.new()
	sprite.texture = d.tex
	sprite.hframes = int(d.frames)
	add_child(sprite)
	arm = Sprite2D.new()
	arm.texture = load("res://" + str(d.arm))
	arm.offset = Vector2(arm.texture.get_width() / 2.0 - 2.0, 0)
	add_child(arm)
	if d.has("glow_tex"):
		glow = Sprite2D.new()
		glow.texture = d.glow_tex
		glow.hframes = int(d.frames)
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		glow.material = m
		add_child(glow)
	var l := PointLight2D.new()
	l.texture = w._light_tex
	l.texture_scale = 0.35
	l.energy = 0.5
	l.color = Color(0.5, 1.0, 0.85)
	add_child(l)
	add_to_group("creatures")
	var shirt := Color(0.24, 0.29, 0.37) if musket else Color(0.55, 0.53, 0.46)
	var band := Color(0.17, 0.18, 0.21) if musket else Color(0.48, 0.24, 0.23)
	_cloth = [
		[Vector2(-4, 8), [], [], shirt.darkened(0.2), 4.0],      # coat / shirt tails
		[Vector2(-2, 10), [], [], shirt.darkened(0.35), 3.5],
		[Vector2(-3, -12), [], [], Color(0.24, 0.25, 0.24), 3.0],  # hair
		[Vector2(-4, -13), [], [], band, 3.0],                     # bandana knot / hat ribbon
	]
	for c in _cloth:
		for i in 5:
			var p: Vector2 = pos + Vector2(c[0].x * face - i * c[4] * face, c[0].y)
			c[1].append(p)
			c[2].append(p)
	_anim = _rng.randf() * 8.0
	_timer = _rng.randf_range(1.0, 4.0)


func _f(k: String, dflt: float) -> float:
	return float(def.get(k, dflt))


func _shoulder() -> Vector2:
	var s: Array = def.get("shoulder", [20, 14])
	return global_position + Vector2((float(s[0]) - 18.0) * face, float(s[1]) - 20.0)


func _sees() -> bool:
	return world.ray_first_solid(_shoulder(), player.global_position) == null


# ------------------------------------------------------------------ main loop
func _process(delta: float) -> void:
	_t += delta
	_timer -= delta
	_atk_cd -= delta
	_path_t -= delta
	_hurt_flash = maxf(0.0, _hurt_flash - delta)
	_hp_show = maxf(0.0, _hp_show - delta)
	var to_p := player.global_position - global_position
	var dist := to_p.length()
	var sees := _sees()
	_seen_t = 0.0 if sees else _seen_t + delta
	var want := Vector2.ZERO          # desired velocity
	var frame := -1
	var arm_want := 0.6 + sin(_t * 1.3) * 0.15
	match state:
		"dormant", "patrol":
			_fade = move_toward(_fade, 0.12 if state == "dormant" else 0.55, delta * 0.5)
			if state == "dormant":
				want = Vector2(sin(_t * 0.4), sin(_t * 0.7)) * 3.0
				if _timer <= 0.0 and _rng.randf() < 0.3:
					state = "patrol"
					_pick_patrol()
				elif _timer <= 0.0:
					_timer = _rng.randf_range(4.0, 8.0)
			else:
				want = _steer_to(_goal, _f("speed", 30.0) * 0.5)
				if global_position.distance_to(_goal) < 8.0 or _timer <= 0.0:
					state = "dormant"
					_timer = _rng.randf_range(3.0, 7.0)
			if (dist < (_f("notice", 120.0) * Game.lure_k() * float(world.decoy_k(self))) and sees) or dist < 46.0:
				state = "wake"
				_timer = 0.7
				world.dust.puff(global_position, Vector2(0, -6), Color(0.55, 1.0, 0.85), 10)
		"wake":                                         # materialises: rises, eyes flare
			_fade = move_toward(_fade, 1.0, delta * 1.6)
			want = Vector2(0, -8)
			_face_to(to_p.x)
			frame = int(def.brace_frame)
			if _timer <= 0.0:
				state = "hunt"
		"hunt":
			_fade = move_toward(_fade, 1.0, delta)
			if musket:
				want = _musket_move(to_p, dist, sees)
				if sees and dist > float(def.get("keep", [70, 120])[0]) * 0.8 and dist < (_f("notice", 170.0) * Game.lure_k() * float(world.decoy_k(self))) and _atk_cd <= 0.0 \
						and world.take_attack(self):
					state = "aim"
					_timer = _f("aim", 0.85)
			else:
				want = _steer_to(player.global_position, _f("chase", 46.0))
				if sees and dist < _f("reach", 24.0) + 4.0 and _atk_cd <= 0.0 and world.take_attack(self):
					state = "windup"
					_timer = _f("windup", 0.5)
					_aim = to_p.normalized()
			if _seen_t > 12.0 and dist > 200.0:          # lost you: drifts back into its wreck
				state = "patrol"
				_goal = home
				_timer = 10.0
		"windup":                                       # blade raised back: the tell
			_face_to(to_p.x)
			_aim = _aim.slerp(to_p.normalized(), 1.0 - exp(-6.0 * delta))
			want = -_aim * 10.0
			frame = int(def.brace_frame)
			arm_want = _rel(_aim) - 2.3
			if _timer <= 0.0:
				state = "swing"
				_timer = _f("swing", 0.16)
				_swing_from = _arm_ang
				_hit_done = false
				vel += _aim * 70.0                      # lunges into the slash
		"swing":
			frame = int(def.lunge_frame)
			var k := 1.0 - _timer / _f("swing", 0.16)
			arm_want = lerpf(_swing_from, _rel(_aim) + 1.3, clampf(k * 1.2, 0.0, 1.0))
			_arc.append([_arm_ang, 0.0])
			if not _hit_done and k > 0.35:
				_hit_done = true
				var tip := _shoulder() + _aim * _f("reach", 24.0)
				var q := Geometry2D.get_closest_point_to_segment(player.global_position, _shoulder(), tip)
				if q.distance_to(player.global_position) < 11.0:
					world.hurt_player(_f("damage", 20.0), _shoulder())
			if _timer <= 0.0:
				state = "recover"
				_timer = _f("recover", 0.55)
		"recover":                                      # blade low, drifting: open to hits
			frame = int(def.recoil_frame)
			arm_want = 1.4
			want = Vector2.ZERO
			if _timer <= 0.0:
				world.drop_attack(self)
				state = "hunt"
				_atk_cd = _f("attack_cooldown", 1.0)
		"aim":                                          # tracks you, then locks and fires
			frame = int(def.brace_frame)
			_face_to(to_p.x)
			var lock := _timer < 0.22
			if not lock:
				_aim = _aim.slerp((player.global_position - _shoulder()).normalized(), 1.0 - exp(-7.0 * delta))
			arm_want = _rel(_aim)
			want = Vector2(0, sin(_t * 2.0) * 3.0)
			if not sees and not lock:
				state = "hunt"
				world.drop_attack(self)
				_atk_cd = 0.6
			elif _timer <= 0.0:
				_fire()
		"fired":
			frame = int(def.recoil_frame)
			arm_want = _rel(_aim) - 0.5
			if _timer <= 0.0:
				world.drop_attack(self)
				_atk_cd = _f("reload", 1.8)
				state = "hide" if _rng.randf() < 0.45 else "reposition"
				_goal = _hide_spot() if state == "hide" else _strafe_spot(to_p)
				_timer = 2.2
		"hide", "reposition":                           # slips behind cover / sidesteps
			want = _steer_to(_goal, _f("chase", 34.0) * 1.2)
			if global_position.distance_to(_goal) < 8.0 or _timer <= 0.0:
				state = "hunt"
	# --- weightless movement
	vel = vel.lerp(want, 1.0 - exp(-2.6 * delta))
	vel.y += sin(_t * 1.8 + float(get_instance_id() % 7)) * 6.0 * delta
	var r: Array = world.slide_move(position, vel, CLEAR, delta)
	position = r[0]
	vel = r[1]
	if not world.box_free(position, CLEAR):
		position = world.unstick(position, CLEAR)
	position.x = clampf(position.x, 12.0, world.W * world.TILE - 12.0)
	if state in ["hunt", "patrol", "hide", "reposition", "dormant"]:
		if musket and state == "hunt" and dist < 200.0:
			_face_to(to_p.x)
		elif absf(vel.x) > 4.0:
			_face_to(vel.x)
	_arm_ang = lerp_angle(_arm_ang, arm_want, 1.0 - exp(-(40.0 if state == "swing" else 10.0) * delta))
	_animate(delta, frame)
	_cloth_step(delta)
	_ghost_t -= delta
	if _ghost_t <= 0.0 and vel.length() > 12.0 and _fade > 0.5:
		_ghost_t = 0.12
		_ghosts.append([global_position, sprite.frame, face, 0.0])
	for g in _ghosts:
		g[3] += delta
	while not _ghosts.is_empty() and _ghosts[0][3] > 0.5:
		_ghosts.pop_front()
	for a in _arc:
		a[1] += delta
	while not _arc.is_empty() and _arc[0][1] > 0.18:
		_arc.pop_front()
	queue_redraw()


func _face_to(x: float) -> void:
	if absf(x) > 2.0:
		face = signf(x)


## World direction -> arm angle relative to facing.
func _rel(d: Vector2) -> float:
	return atan2(d.y, d.x * face)


func _arm_world() -> float:
	return _arm_ang if face > 0.0 else PI - _arm_ang


# ------------------------------------------------------------------ musket tactics
func _musket_move(to_p: Vector2, dist: float, sees: bool) -> Vector2:
	var keep: Array = def.get("keep", [70, 120])
	var spd := _f("chase", 34.0)
	if dist < float(keep[0]):                          # too close: back off
		var away := (-to_p).normalized()
		var p := global_position + away * 40.0
		if not world.box_free(p, CLEAR) or world.ray_first_solid(global_position, p) != null:
			away = Vector2(-to_p.y, to_p.x).normalized() * (1.0 if _rng.randf() < 0.5 else -1.0)
		return away * spd * 1.3
	if dist > float(keep[1]) or not sees:
		return _steer_to(player.global_position, spd)
	return Vector2(sin(_t * 0.7) * 6.0, sin(_t * 1.1) * 4.0)


func _fire() -> void:
	var muzzle := _shoulder() + Vector2.from_angle(_arm_world()) * 30.0
	if world.ray_first_solid(_shoulder(), muzzle) != null:
		muzzle = _shoulder() + _aim * 6.0
	var p := Node2D.new()
	p.set_script(load("res://scripts/projectile.gd"))
	world.creature_root.add_child(p)
	p.setup(world, muzzle, _aim * _f("shot_speed", 125.0), _f("damage", 16.0))
	world.dust.puff(muzzle, _aim * 10.0, Color(0.6, 0.7, 0.72), 8)
	vel -= _aim * 40.0
	state = "fired"
	_timer = 0.45


func _hide_spot() -> Vector2:
	var best := _strafe_spot(player.global_position - global_position)
	for k in 30:
		var p := global_position + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(24, 80)
		if world.box_free(p, CLEAR) and world.ray_first_solid(global_position, p) == null \
				and world.ray_first_solid(p, player.global_position) != null:
			return p
	return best


func _strafe_spot(to_p: Vector2) -> Vector2:
	var side := Vector2(-to_p.y, to_p.x).normalized() * (1.0 if _rng.randf() < 0.5 else -1.0)
	for k in 6:
		var p := global_position + side * _rng.randf_range(30, 60) - to_p.normalized() * _rng.randf_range(-10, 20)
		if world.box_free(p, CLEAR) and world.ray_first_solid(global_position, p) == null:
			return p
		side = -side
	return global_position


func _pick_patrol() -> void:
	_timer = 10.0
	for k in 20:
		var p := home + Vector2(_rng.randf_range(-90, 90), _rng.randf_range(-30, 30))
		if world.box_free(p, CLEAR):
			_goal = p
			return
	_goal = home


# ------------------------------------------------------------------ pathing
## Desired velocity toward a goal: straight if the way is clear, else along a BFS tile path
## (cells where the body fits) round the wreckage.
func _steer_to(goal: Vector2, spd: float) -> Vector2:
	if world.ray_first_solid(global_position, goal) == null \
			and world.ray_first_solid(global_position + Vector2(0, -8), goal + Vector2(0, -8)) == null \
			and world.ray_first_solid(global_position + Vector2(0, 8), goal + Vector2(0, 8)) == null:
		_path.clear()
		var d := goal - global_position
		return d.normalized() * minf(spd, d.length() * 2.0)
	if _path_t <= 0.0 or _path.is_empty():
		_path_t = 0.6
		_path = _bfs(goal)
	while _path.size() > 1 and world.ray_first_solid(global_position, _path[1]) == null:
		_path.pop_front()                               # cut corners when the line is clear
	if _path.is_empty():
		return Vector2.ZERO
	if global_position.distance_to(_path[0]) < 5.0:
		_path.pop_front()
		if _path.is_empty():
			return Vector2.ZERO
	return (_path[0] - global_position).normalized() * spd


func _fits(c: Vector2i) -> bool:
	var p: Vector2 = Vector2(c) * world.TILE + Vector2(4, 4)
	return world.box_free(p, Vector2(3.5, 9.0))


func _bfs(goal: Vector2) -> Array:
	var T: int = world.TILE
	var s := Vector2i((global_position / T).floor())
	var g := Vector2i((goal / T).floor())
	var prev := {s: s}
	var q: Array[Vector2i] = [s]
	var best := s
	var best_d := s.distance_squared_to(g)
	var head := 0
	while head < q.size() and q.size() < 3000:
		var c: Vector2i = q[head]
		head += 1
		if c == g:
			best = c
			break
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if prev.has(n) or absi(n.x - s.x) > PATH_R or absi(n.y - s.y) > PATH_R:
				continue
			if not _fits(n):
				continue
			prev[n] = c
			q.append(n)
			var dd := n.distance_squared_to(g)
			if dd < best_d:
				best_d = dd
				best = n
	var out: Array = []
	var c := best
	while c != s:
		out.push_front(Vector2(c) * T + Vector2(4, 4))
		c = prev[c]
	return out


# ------------------------------------------------------------------ drawing
func _animate(delta: float, frame: int) -> void:
	var swim := int(def.swim_frames)
	var idle := int(def.idle_frames)
	var moving := vel.length() > 10.0
	_anim += (5.0 if moving else 3.0) * delta
	var fr := int(_anim) % swim if moving else swim + int(_anim) % idle
	if frame >= 0:
		fr = frame
	sprite.frame = fr
	sprite.flip_h = face < 0.0
	var tilt := clampf(vel.x * 0.004, -0.15, 0.15) if moving else 0.0
	sprite.rotation = lerp_angle(sprite.rotation, tilt, 1.0 - exp(-5.0 * delta))
	var a := _fade * (0.82 + 0.1 * sin(_t * 2.0))
	var col := Color(0.86, 0.95, 0.94, a)
	sprite.modulate = Color(3, 3, 3, 1) if _hurt_flash > 0.0 else col
	var s: Array = def.get("shoulder", [20, 14])
	arm.position = Vector2((float(s[0]) - 18.0) * face, float(s[1]) - 20.0)
	arm.rotation = _arm_world()
	arm.scale = Vector2(1, -1 if face < 0.0 else 1)
	arm.modulate = sprite.modulate
	arm.z_index = 1 if state in ["aim", "fired", "windup", "swing"] else 0
	if glow:
		glow.frame = fr
		glow.flip_h = sprite.flip_h
		glow.rotation = sprite.rotation
		var flare := 1.0 if state in ["wake", "windup", "aim"] else 0.0
		glow.modulate.a = clampf(_fade * 1.4, 0.25, 1.0) * (0.7 + 0.3 * sin(_t * 3.0)) + flare * 0.5


func _cloth_step(delta: float) -> void:
	var dt := minf(delta, 0.05)
	for c in _cloth:
		var pts: Array = c[1]
		var old: Array = c[2]
		pts[0] = global_position + Vector2(c[0].x * face, c[0].y).rotated(sprite.rotation)
		for i in range(1, pts.size()):
			var p: Vector2 = pts[i]
			var v: Vector2 = (p - old[i]) * 0.9
			old[i] = p
			var drift := Vector2(-face * 6.0, -4.0 + sin(_t * 2.0 + i) * 6.0)   # ghostly: floats up and back
			pts[i] = p + v + drift * dt * dt * 10.0
		for it in 2:
			for i in range(1, pts.size()):
				var a: Vector2 = pts[i - 1]
				var b: Vector2 = pts[i]
				var d := b - a
				var L: float = c[4]
				if d.length() > 0.001:
					pts[i] = a + d.normalized() * L


func _draw() -> void:
	for g in _ghosts:                                    # afterimage trail
		var k: float = 1.0 - g[3] / 0.5
		var tex: Texture2D = sprite.texture
		var fw := tex.get_width() / sprite.hframes
		var src := Rect2(fw * int(g[1]), 0, fw, tex.get_height())
		var off: Vector2 = g[0] - global_position
		var dst := Rect2(off.x - fw / 2.0, off.y - tex.get_height() / 2.0, fw, tex.get_height())
		if g[2] < 0.0:
			dst = Rect2(off.x + fw / 2.0, dst.position.y, -fw, tex.get_height())
		draw_texture_rect_region(tex, dst, src, Color(0.5, 1.0, 0.85, 0.16 * k * _fade))
	for c in _cloth:                                     # streamers
		var pts: Array = c[1]
		var col: Color = c[3]
		col.a = 0.8 * _fade
		for i in range(1, pts.size()):
			col.a = 0.8 * _fade * (1.0 - float(i) / pts.size() * 0.7)
			draw_line((pts[i - 1] - global_position).round(), (pts[i] - global_position).round(), col, 1.0)
	var sh := _shoulder() - global_position
	if _arc.size() > 1 and not musket:                   # slash arc
		for i in range(1, _arc.size()):
			var a0: float = _arc[i - 1][0]
			var a1: float = _arc[i][0]
			var w0 := a0 if face > 0.0 else PI - a0
			var w1 := a1 if face > 0.0 else PI - a1
			var k: float = 1.0 - float(_arc[i][1]) / 0.18
			draw_line(sh + Vector2.from_angle(w0) * 26.0, sh + Vector2.from_angle(w1) * 26.0, Color(0.7, 1.0, 0.92, 0.7 * k), 2.0)
			draw_line(sh + Vector2.from_angle(w0) * 20.0, sh + Vector2.from_angle(w1) * 20.0, Color(0.7, 1.0, 0.92, 0.35 * k), 1.0)
	if state == "windup":                                # blade glint at the top of the windup
		var tip := sh + Vector2.from_angle(_arm_world()) * 26.0
		var k := 1.0 - _timer / _f("windup", 0.5)
		draw_circle(tip, 1.0 + k * 1.5, Color(0.8, 1.0, 0.95, 0.4 + k * 0.5))
	if state == "aim":                                   # aim line + muzzle glint growing
		var k := 1.0 - _timer / _f("aim", 0.85)
		var mz := sh + Vector2.from_angle(_arm_world()) * 30.0
		var end: Vector2 = world.clip_to_solid(mz + global_position, mz + global_position + _aim * 220.0) - global_position
		draw_line(mz, end, Color(0.55, 1.0, 0.85, 0.08 + 0.2 * k), 1.0)
		draw_circle(mz, 1.0 + k * 2.5, Color(0.7, 1.0, 0.9, 0.3 + k * 0.6))
	if _hp_show > 0.0 and hp < float(def.hp):
		draw_rect(Rect2(-8, -26, 16, 2), Color(0.1, 0.05, 0.1, 0.8))
		draw_rect(Rect2(-8, -26, 16 * hp / float(def.hp), 2), Color(0.9, 0.25, 0.3))


# ------------------------------------------------------------------ combat
func hit_test(a: Vector2, b: Vector2) -> bool:
	if _fade < 0.3:
		return false                                     # barely there: blades pass through
	var pts := Geometry2D.get_closest_points_between_segments(a, b, global_position + Vector2(0, -14), global_position + Vector2(0, 14))
	return pts[0].distance_to(pts[1]) < 7.0


func hit_radius() -> float:
	return 13.0


func hurt(amount: float, from: Vector2, knock: float) -> bool:
	amount *= Game.undead_k(self)          # Bone armour vs the undead
	hp -= amount
	_hurt_flash = 0.12
	_hp_show = 4.0
	vel += (global_position - from).normalized() * knock * 0.6
	Game.dealt(amount)                         # DPS Meter
	Game.popup.emit(global_position + Vector2(0, -22), str(int(amount)), Color(1, 0.85, 0.3))
	world.dust.puff(global_position, Vector2(0, -6), Color(0.55, 1.0, 0.85), 6)
	if state in ["dormant", "patrol"]:
		state = "wake"
		_timer = 0.3
	elif state in ["windup", "aim"]:                     # staggered: the attack is broken off
		state = "hunt"
		world.drop_attack(self)
		_atk_cd = 0.8
	if hp <= 0.0:
		world.drop_attack(self)
		world.creature_killed(self)
		world.dust.puff(global_position, Vector2(0, -12), Color(0.55, 1.0, 0.85), 24)
		var tw := create_tween()                         # dissolves instead of leaving a corpse
		tw.tween_property(self, "modulate:a", 0.0, 0.6)
		tw.tween_callback(queue_free)
		set_process(false)
		return true
	return false
