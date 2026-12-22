extends Node2D
## Octopus (ai "octopus", assets/creatures/wrecks.json). The mantle is a sprite; its eight arms
## are drawn here, each with its own anchor, curl and wave, so they move independently.
##   lurk    clings to wreck timber / rock, arms gripping the surface, skin blending toward
##           the colour of what it sits on. Now and then crawls arm over arm to a new spot.
##   threat  you came too close: it flushes dark red, raises its papillae and draws two arms
##           back (the tell), then
##   strike  lashes them at you. A hit grabs you: you're held and squeezed every so often
##           until you struggle free (tap the swim keys / dash), it lets go, or you hurt it.
##   flee    jets away mantle-first in pulses behind a cloud of ink, back into the wreckage.
##   swim    no surface in reach: pulsing jet swim to the nearest one.

const N_ARMS := 8
const SEG := 9

var def: Dictionary
var world: Node2D
var player: Node2D
var sprite: Sprite2D
var hp := 10.0
var pack: Array = []
var state := "lurk"
var vel := Vector2.ZERO
var normal := Vector2.UP          # away from the surface it clings to
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _timer := 0.0
var _atk_cd := 0.0
var _hurt_flash := 0.0
var _hp_show := 0.0
var _anchor: Array = []           # per arm: world point it grips, or Vector2.INF if free
var _tip: Array = []              # per arm: current tip (world)
var _phase: Array = []
var _curl: Array = []             # per arm: how far the tip is curled (0..1)
var _camo := 0.0                  # 0 = own colours, 1 = blended into the surface
var _blend := Color(0.4, 0.4, 0.45)
var _flush := 0.0                 # angry darkening
var _target := Vector2.ZERO
var _strike_dir := Vector2.ZERO
var _squeeze := 0.0
var _ink: Array = []              # [pos, age, size]
var _jet := 0.0
var _rot := 0.0
var _base_col: Color
var _dark_col: Color
var _sucker: Color


func setup(w: Node2D, d: Dictionary, pos: Vector2, seed_: int) -> void:
	world = w
	player = w.player
	def = d
	_rng.seed = seed_
	hp = float(d.hp)
	position = pos
	_base_col = Color(str(d.get("arm_col", "#a4483a")))
	_dark_col = Color(str(d.get("arm_dark", "#5c2224")))
	_sucker = Color(str(d.get("sucker", "#e8b0a0")))
	sprite = Sprite2D.new()
	sprite.texture = d.tex
	sprite.hframes = int(d.frames)
	sprite.offset = Vector2(0, -_f("skirt_y", 10.0))     # node origin = the skirt line the arms grow from
	add_child(sprite)
	add_to_group("creatures")
	for i in N_ARMS:
		_anchor.append(Vector2.INF)
		_tip.append(pos)
		_phase.append(_rng.randf() * TAU)
		_curl.append(0.5)
	_settle()
	_camo = 1.0
	_timer = _rng.randf_range(4.0, 10.0)


func _f(k: String, dflt: float) -> float:
	return float(def.get(k, dflt))


# ------------------------------------------------------------------ surface
## Which way is open water? (Away from nearby solid cells.) ZERO if none is near.
func _surface_normal(p: Vector2, r: float) -> Vector2:
	var n := Vector2.ZERO
	for k in 16:
		var d := Vector2.from_angle(k * TAU / 16.0)
		for s in [r * 0.5, r]:
			if world.solid.has(Vector2i(((p + d * s) / world.TILE).floor())):
				n -= d / s
				break
	return n.normalized() if n.length() > 0.001 else Vector2.ZERO


## Grip the surface: find a spot for each arm along its fan direction.
func _settle() -> void:
	var n := _surface_normal(position, 14.0)
	if n != Vector2.ZERO:
		normal = n
	var L := _f("arm_len", 24.0)
	var side_ax := Vector2.RIGHT.rotated(normal.angle() + PI / 2.0)
	for i in N_ARMS:                                     # each arm splays out along the surface and grips it
		var rx := _root_x(i)
		var k := rx / 10.5
		var d := (side_ax * signf(k) * maxf(absf(k), 0.35) - normal * 0.45).normalized()
		var base := position + side_ax * rx
		var e := base + d * L * _rng.randf_range(0.65, 0.95)
		var drop_to := e - normal * 16.0
		var hit: Vector2 = world.clip_to_solid(e + normal * 3.0, drop_to)
		if hit != drop_to and world.ray_first_solid(base, e) == null:
			_anchor[i] = hit + normal * 0.8
		else:
			var h2: Vector2 = world.clip_to_solid(base, e)
			_anchor[i] = h2 - d * 0.8 if h2 != e else Vector2.INF
	var c: int = world.solid.get(Vector2i(((position - normal * 6.0) / world.TILE).floor()), -1)
	if c in [world.Mat.HULL, world.Mat.DECK, world.Mat.BEAM]:
		_blend = Color(0.42, 0.34, 0.28)
	elif c == world.Mat.GRAVEROCK:
		_blend = Color(0.34, 0.36, 0.4)
	elif c == world.Mat.WRECKSAND:
		_blend = Color(0.58, 0.54, 0.46)
	else:
		_blend = Color(0.36, 0.38, 0.42)


func _clinging() -> bool:
	return _surface_normal(position, 12.0) != Vector2.ZERO


# ------------------------------------------------------------------ main loop
func _process(delta: float) -> void:
	_t += delta
	_timer -= delta
	_atk_cd -= delta
	_hurt_flash = maxf(0.0, _hurt_flash - delta)
	_hp_show = maxf(0.0, _hp_show - delta)
	var to_p := player.global_position - global_position
	var dist := to_p.length()
	var frame := 0 if fmod(_t, 3.0) < 1.6 else 1
	match state:
		"lurk":
			_camo = move_toward(_camo, 1.0, delta * 0.5)
			_flush = move_toward(_flush, 0.0, delta)
			vel = Vector2.ZERO
			if _timer <= 0.0:
				_pick_crawl()
			if dist < (_f("notice", 70.0) * Game.lure_k()) and _atk_cd <= 0.0 \
					and world.ray_first_solid(global_position, player.global_position) == null \
					and world.take_attack(self):
				state = "threat"
				_timer = 0.55
		"crawl":                                        # arm over arm, hugging the surface
			var d := _target - position
			vel = d.normalized() * minf(_f("speed", 22.0) * 0.45, d.length() * 3.0)
			_move(delta)
			if d.length() < 2.0 or _timer <= 0.0:
				_settle()
				state = "lurk"
				_timer = _rng.randf_range(6.0, 14.0)
			elif fmod(_t, 0.4) < delta:
				_settle()
			if dist < (_f("notice", 70.0) * Game.lure_k()) * 0.8 and _atk_cd <= 0.0 and world.take_attack(self):
				_settle()
				state = "threat"
				_timer = 0.55
		"threat":                                       # flushes, papillae up, two arms drawn back
			frame = 3
			_camo = move_toward(_camo, 0.0, delta * 4.0)
			_flush = move_toward(_flush, 1.0, delta * 4.0)
			_strike_dir = to_p.normalized()
			if _timer <= 0.0:
				if dist < _f("reach", 34.0) + 6.0:
					state = "strike"
					_timer = 0.22
				else:
					state = "lurk"
					_timer = _rng.randf_range(2.0, 4.0)
					_atk_cd = 1.0
					world.drop_attack(self)
		"strike":
			frame = 3
			if _timer <= 0.0:
				var reach_p: Vector2 = global_position + _strike_dir * _f("reach", 34.0)
				var q := Geometry2D.get_closest_point_to_segment(player.global_position, global_position, reach_p)
				var hit: bool = q.distance_to(player.global_position) < 9.0 and world.line_open(global_position, player.global_position)
				if hit:
					world.hurt_player(_f("damage", 9.0), global_position)
				if hit and player == world.player:      # a decoy (merfolk boy, chum) is bitten, never held
					state = "grab"
					_timer = _f("grab_time", 1.6)
					_squeeze = 0.8
					player.hold_at = player.global_position      # held where it caught you (no stale point to fly to)
					player.held_by = self
					player.struggle = 0.0
				else:
					state = "recoil"
					_timer = 0.6
		"recoil":
			frame = 3
			if _timer <= 0.0:
				world.drop_attack(self)
				state = "lurk"
				_atk_cd = _f("attack_cooldown", 2.2)
				_timer = _rng.randf_range(4.0, 8.0)
		"grab":                                         # holds on and squeezes
			frame = 2 if fmod(_t, 0.5) < 0.25 else 3
			var want: Vector2 = global_position + normal * 14.0 + to_p.normalized() * 2.0
			if not world.box_free(want, Vector2(4, 4)):
				want = global_position                  # its hold point is in rock: pull to its body instead
			world.player.hold_at = want
			_squeeze -= delta
			if _squeeze <= 0.0:
				_squeeze = 0.8
				world._iframes = 0.0
				world.hurt_player(_f("grab_damage", 5.0), global_position)
			if world.player.struggle >= 1.0 or _timer <= 0.0 or world.player.held_by != self:
				_let_go()
		"flee", "swim":
			_camo = move_toward(_camo, 0.0, delta * 2.0)
			_jet -= delta
			if _jet <= 0.0:                             # jet pulse
				_jet = 0.55
				var d := (_target - position).normalized()
				vel = d * _f("jet", 120.0) * (1.0 if state == "flee" else 0.6)
			vel = vel.move_toward(Vector2.ZERO, 150.0 * delta)
			frame = 2 if _jet > 0.35 else 1
			_move(delta)
			if position.distance_to(_target) < 6.0 or _timer <= 0.0:
				if _clinging():
					_settle()
					state = "lurk"
					_timer = _rng.randf_range(5.0, 10.0)
				else:
					_find_shelter(position + Vector2(_rng.randf_range(-60, 60), _rng.randf_range(-20, 40)))
					state = "swim"
	if state == "lurk" and not _clinging():           # knocked loose: swim back to a surface
		_find_shelter(position)
		state = "swim"
	_flush = move_toward(_flush, 0.0, delta * 0.3) if state in ["flee", "swim"] else _flush
	for i in range(_ink.size() - 1, -1, -1):
		_ink[i][1] += delta
		if _ink[i][1] > 3.0:
			_ink.remove_at(i)
	sprite.frame = frame
	var want_rot: float = (vel.angle() + PI / 2.0) if state in ["flee", "swim"] and vel.length() > 5.0 \
			else (normal.angle() + PI / 2.0)
	_rot = lerp_angle(_rot, want_rot, 1.0 - exp(-8.0 * delta))
	sprite.rotation = _rot
	var tint := Color(1, 1, 1).lerp(_blend * 1.7, _camo * 0.8).lerp(Color(0.72, 0.5, 0.5), _flush * 0.5)
	sprite.modulate = Color(3, 3, 3) if _hurt_flash > 0.0 else tint
	_update_arms(delta, to_p)
	queue_redraw()


func _move(delta: float) -> void:
	var r: Array = world.slide_move(position, vel, Vector2(4, 4), delta)
	position = r[0]
	vel = r[1]
	position.x = clampf(position.x, 12.0, world.W * world.TILE - 12.0)


func _pick_crawl() -> void:
	for k in 20:
		var p := position + Vector2(_rng.randf_range(-60, 60), _rng.randf_range(-30, 30))
		if world.box_free(p, Vector2(4, 4)) and _surface_normal(p, 12.0) != Vector2.ZERO \
				and world.ray_first_solid(position, p) == null:
			_target = p
			state = "crawl"
			_timer = 6.0
			return
	_timer = _rng.randf_range(4.0, 8.0)


## Somewhere to hide: an open spot against timber / rock, preferably behind a hull wall,
## away from the player.
func _find_shelter(from: Vector2) -> void:
	var best := from
	var best_s := -INF
	var away := (global_position - player.global_position).normalized()
	for k in 40:
		var p := from + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(20, 120)
		if not world.box_free(p, Vector2(4, 4)) or _surface_normal(p, 12.0) == Vector2.ZERO:
			continue
		var s := (p - global_position).normalized().dot(away) * 2.0 - p.distance_to(from) / 80.0
		if world.wall.has(Vector2i((p / world.TILE).floor())):
			s += 1.5
		if s > best_s:
			best_s = s
			best = p
	_target = best
	_timer = 4.0
	_jet = 0.0


func _let_go() -> void:
	var p: Node2D = world.player                       # (the real player, even if a decoy has its eye now)
	if p.held_by == self:
		p.held_by = null
		p.velocity += (p.global_position - global_position).normalized() * 90.0
	world.drop_attack(self)
	_atk_cd = _f("attack_cooldown", 2.2) + 2.0
	_flee()


func _flee() -> void:
	state = "flee"
	_find_shelter(global_position)
	for i in 6:                                         # ink cloud
		_ink.append([global_position + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-6, 6)), 0.0,
				_rng.randf_range(5.0, 10.0)])
	world.dust.puff(global_position, Vector2.ZERO, Color(0.06, 0.05, 0.08), 16)


func _skin() -> Color:
	var c := _base_col.lerp(_blend, _camo * 0.85)
	return c.lerp(_dark_col, _flush * 0.55)


# ------------------------------------------------------------------ arms
## Arm root offset along the skirt (sprite x, px), from the manifest so it matches the art.
func _root_x(i: int) -> float:
	var r: Array = def.get("roots", [-10.5, -7.5, -4.5, -1.5, 1.5, 4.5, 7.5, 10.5])
	return float(r[i])


func _arm_root(i: int) -> Vector2:
	return global_position + Vector2(_root_x(i) * 0.85, -1.0).rotated(_rot)


func _update_arms(delta: float, to_p: Vector2) -> void:
	var L := _f("arm_len", 24.0)
	var down := Vector2.from_angle(_rot + PI / 2.0)       # from mantle toward the arms
	for i in N_ARMS:
		var root := _arm_root(i)
		var goal: Vector2
		var k := _root_x(i) / 10.5                         # -1 (left) .. 1 (right)
		var slow := sin(_t * 0.7 + _phase[i])
		var fan := down.rotated(-k * 1.25)                 # its natural direction, fanned out
		var want_curl := 0.55 + 0.35 * slow
		match state:
			"strike", "threat":
				if i == 3 or i == 4:
					var back := -_strike_dir * 5.0 + Vector2(-_strike_dir.y, _strike_dir.x) * (i - 3.5) * 10.0
					goal = global_position + (_strike_dir * _f("reach", 36.0) if state == "strike" else back + Vector2(0, -6))
					want_curl = 0.0 if state == "strike" else 0.9   # coiled back, then whipped straight
				else:
					goal = _anchor[i] if _anchor[i] != Vector2.INF else root + fan * L * 0.6
					want_curl = 0.2
			"grab":
				if i in [2, 3, 4, 5]:                          # wrapped round you
					goal = player.global_position + Vector2(sin(_t * 4.0 + i) * 3.0, (i - 3.5) * 4.0)
					want_curl = 1.0
				else:
					goal = _anchor[i] if _anchor[i] != Vector2.INF else root + fan * L * 0.6
					want_curl = 0.2
			"flee", "swim":                                 # trailing behind in a streamlined bundle
				var tr := -vel.normalized() if vel.length() > 5.0 else down
				var spread := 3.0 if _jet > 0.35 else 8.0       # snaps shut on each jet, then flares a little
				var side := Vector2(-tr.y, tr.x)
				goal = global_position + tr * L * (1.05 - absf(k) * 0.15) + side * k * spread \
						+ side * sin(_t * 3.0 + _phase[i]) * 1.5
				want_curl = 0.1 if _jet > 0.35 else 0.3
			_:
				if _anchor[i] != Vector2.INF:                  # gripping: tip pressed to the surface
					goal = _anchor[i] + Vector2(-normal.y, normal.x) * slow * 1.2
					want_curl = 0.25 + 0.15 * slow
				else:                                       # free arm: slowly curls and explores
					goal = root + fan.rotated(slow * 0.35) * L * (0.6 + 0.15 * slow)
		if goal.distance_to(root) > L * 1.8:
			goal = root + (goal - root).normalized() * L * 1.8
		var rate := 18.0 if state in ["strike", "grab"] else 6.0
		_tip[i] = (_tip[i] as Vector2).lerp(goal, 1.0 - exp(-rate * delta))
		_curl[i] = move_toward(_curl[i], want_curl, delta * (6.0 if state == "strike" else 1.5))


## One arm's centreline (local px) as [points, radii]: a smooth cubic from the root, leaving
## the body in its fan direction and bowing outward, ending in a curled tip.
func _arm_curve(i: int) -> Array:
	var root := _arm_root(i) - global_position
	var tip: Vector2 = _tip[i] - global_position
	var k := _root_x(i) / 10.5
	var side := 1.0 if k >= 0.0 else -1.0
	var down := Vector2.from_angle(_rot + PI / 2.0)
	var len_ := maxf(4.0, root.distance_to(tip))
	var d := (tip - root) / len_
	var perp := Vector2(-d.y, d.x)
	if perp.dot(down.rotated(-PI / 2.0) * side) < 0.0:
		perp = -perp                                      # bow away from the body's centre line
	var c1 := root + down.rotated(-k * 1.1) * len_ * 0.4
	var c2 := root.lerp(tip, 0.7) + perp * len_ * (0.12 + 0.05 * sin(_t * 0.9 + _phase[i]))
	var pts: Array[Vector2] = []
	var n := maxi(8, int(len_ / 1.4))
	for s in n + 1:
		var t := float(s) / n
		var u := 1.0 - t
		pts.append(root * u * u * u + c1 * 3.0 * u * u * t + c2 * 3.0 * u * t * t + tip * t * t * t)
	var steps := int(_curl[i] * 11.0)                     # the curled tip: a tightening spiral
	var head := (pts[-1] - pts[-2]).normalized() if pts.size() > 1 else d
	var turn := 0.42 * side * (1.0 if perp.dot(Vector2(-head.y, head.x)) > 0.0 else -1.0)
	var p: Vector2 = pts[-1]
	for s in steps:
		head = head.rotated(turn * (1.0 + s * 0.08))
		p += head * maxf(0.55, 1.3 - s * 0.07)
		pts.append(p)
	var rad: Array[float] = []
	for s in pts.size():
		var u := float(s) / maxf(1.0, pts.size() - 1)
		rad.append(lerpf(1.9, 0.55, pow(u, 0.8)))
	return [pts, rad, perp * side]


func _draw() -> void:
	for blob in _ink:                                    # ink cloud spreading and fading
		var a: float = 1.0 - blob[1] / 3.0
		draw_circle(blob[0] - global_position, blob[2] * (1.0 + blob[1] * 0.8), Color(0.03, 0.03, 0.05, 0.55 * a))
	var skin := _skin()
	if _hurt_flash > 0.0:
		skin = Color(1, 1, 1)
	var rim := _dark_col.lerp(skin, 0.15).darkened(0.35)
	var curves: Array = []
	for i in N_ARMS:
		curves.append(_arm_curve(i))
	var order := [0, 7, 1, 6, 2, 5, 3, 4]                # outer arms behind, inner in front
	for pass_ in 2:                                       # rims first, so arms merge cleanly at the body
		for i in order:
			var pts: Array = curves[i][0]
			var rad: Array = curves[i][1]
			var shade_k := 0.0 if i % 2 == 0 else 0.12
			for s in pts.size():
				var r: float = rad[s]
				if pass_ == 0:
					draw_circle((pts[s] as Vector2).round(), r + 1.0, rim)
				else:
					draw_circle((pts[s] as Vector2).round(), maxf(0.6, r), skin.darkened(shade_k))
	for i in order:                                        # suckers along the inner edge, a sheen on the outer
		var pts: Array = curves[i][0]
		var rad: Array = curves[i][1]
		var out: Vector2 = curves[i][2]
		var suck := skin.lerp(_sucker, 0.6)
		for s in range(3, pts.size() - 2, 3):
			var r: float = rad[s]
			if r < 1.0:
				break
			draw_rect(Rect2(((pts[s] as Vector2) - out * (r * 0.7)).round(), Vector2.ONE), suck)
			if s % 6 == 0:
				draw_rect(Rect2(((pts[s] as Vector2) + out * (r * 0.6)).round(), Vector2.ONE), skin.lightened(0.25))
	if _hp_show > 0.0 and hp < float(def.hp):
		draw_rect(Rect2(-8, -30, 16, 2), Color(0.1, 0.05, 0.1, 0.8))
		draw_rect(Rect2(-8, -30, 16 * hp / float(def.hp), 2), Color(0.9, 0.25, 0.3))


# ------------------------------------------------------------------ combat
func hit_test(a: Vector2, b: Vector2) -> bool:
	var q := Geometry2D.get_closest_point_to_segment(global_position + Vector2(0, -11).rotated(_rot), a, b)
	return q.distance_to(global_position + Vector2(0, -11).rotated(_rot)) < 16.0


func hit_radius() -> float:
	return 10.0


func hurt(amount: float, from: Vector2, knock: float) -> bool:
	hp -= amount
	_hurt_flash = 0.12
	_hp_show = 4.0
	_camo = 0.0
	Game.dealt(amount)                         # DPS Meter
	Game.popup.emit(global_position + Vector2(0, -28), str(int(amount)), Color(1, 0.85, 0.3))
	if hp <= 0.0:
		if world.player.held_by == self:
			world.player.held_by = null
		world.drop_attack(self)
		world.creature_died(self)
		return true
	if state == "grab":
		if _rng.randf() < 0.6:
			_let_go()
	elif state in ["lurk", "crawl", "recoil"] and hp < float(def.hp) * 0.5:
		world.drop_attack(self)
		_atk_cd = 4.0
		_flee()
	elif state in ["lurk", "crawl"]:
		vel = (global_position - from).normalized() * knock * 0.3
	return false
