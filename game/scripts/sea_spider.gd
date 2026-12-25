extends Node2D
## Giant sea spider (spider crab), Arctic Waters seabed hazard.
##
## Only the carapace is a sprite. The 8 walking legs and 2 claws are drawn and animated here:
##   * each leg = femur + tibia + dactyl, solved with 2-bone IK from its hip on the body to a
##     foot planted on the actual seabed (knee bends up and out, like a crab's);
##   * gait: legs belong to two alternating groups and each has its own small phase offset, so
##     they step independently but stay coordinated. A foot stays planted (world-fixed) during
##     stance and swings in a lifted arc to a new spot ahead when its phase comes round; when
##     the spider stops, stray feet settle one at a time. The body rises and falls with the
##     steps and leans into the walk.
##   * claws hang low and pick at the silt while it wanders. Attack (readable!): it rears up
##     (ride height rises), raises both claws high and opens them (windup), then sweeps them
##     outward in a wide arc; only the claws' sweep hurts.
## Patrols the seabed with pauses; pursues a little when angry; never leaves its patch for long.

var def: Dictionary
var world: Node2D
var player: Node2D
var sprite: Sprite2D
var front: Node2D                 # claws are drawn over the body
var hp := 10.0
var home := Vector2.ZERO
var vel_x := 0.0
var state := "walk"
var anger := 0.0
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _timer := 0.0
var _pause := 0.0
var _goal_x := 0.0
var _gait := 0.0
var _legs: Array = []             # {side, i, hip (local), l1, l2, plant, from, to, swing, off}
var _ride := 18.0
var _ride_now := 18.0
var _bob := 0.0
var _lean := 0.0
var _claw := 0.0                  # 0 resting, 1 raised (windup), 2 fully swept out
var _claw_side := 1.0             # the side that sweeps hardest (toward the player)
var _pick := 0.0
var _atk_cd := 0.0
var _hit_done := false
var _hurt_flash := 0.0
var _hp_show := 0.0
var _dying := false
var _death_t := 0.0
var _col: Dictionary
var k := 1.0                      # size: 1 adult, ~0.45 for the young (manifest "scale")


func setup(w: Node2D, d: Dictionary, pos: Vector2, seed_: int) -> void:
	world = w
	player = w.player
	def = d
	_rng.seed = seed_
	hp = float(d.hp)
	k = float(d.get("scale", 1.0))
	_ride = 18.0 * k
	_ride_now = _ride
	position = pos
	sprite = Sprite2D.new()
	sprite.texture = d.tex
	sprite.hframes = int(d.frames)
	add_child(sprite)
	front = Node2D.new()
	front.draw.connect(_draw_front)
	add_child(front)
	add_to_group("creatures")
	_col = {"leg": Color(d.leg_col), "dark": Color(d.leg_dark), "band": Color(d.leg_band),
			"claw": Color(d.claw_col), "tip": Color(d.claw_tip)}
	var fy := _floor_y(position.x, position.y - 8.0)
	position.y = fy - _ride
	home = position
	_goal_x = position.x
	var span := float(d.leg_span)
	for side in [-1.0, 1.0]:
		for i in 4:
			var reach := span * (0.34 + 0.22 * i)
			var leg := {"side": side, "i": i, "hip": Vector2(side * (7.0 + i * 2.2), 3.0 + i * 1.2) * k,
					"l1": float(d.leg_len[0]) * (0.75 + 0.12 * i), "l2": float(d.leg_len[1]) * (0.75 + 0.12 * i),
					"reach": reach, "off": (0.0 if (i + (1 if side > 0 else 0)) % 2 == 0 else 0.5) + i * 0.06,
					"swing": -1.0}
			var f := _ground(position.x + side * reach)
			leg["plant"] = f
			leg["from"] = f
			leg["to"] = f
			_legs.append(leg)


func _floor_y(x: float, from_y: float) -> float:
	var cx := int(floor(x / world.TILE))
	var cy := int(floor(from_y / world.TILE))
	for y in range(cy, cy + 10):
		if world.solid.has(Vector2i(cx, y)):
			return float(y * world.TILE)
	return from_y + 80.0


## Seabed point under x, searched from just above the body.
func _ground(x: float) -> Vector2:
	return Vector2(x, _floor_y(x, position.y - 12.0))


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_t += delta
	_timer -= delta
	_atk_cd -= delta
	anger = maxf(0.0, anger - delta)
	_hurt_flash = maxf(0.0, _hurt_flash - delta)
	_hp_show = maxf(0.0, _hp_show - delta)
	if _dying:
		_die_tick(delta)
	else:
		_think(delta)
		_walk(delta)
	_step_legs(delta)
	sprite.frame = 2 if state in ["rear", "swipe"] else int(_t * 3.0) % 2
	sprite.position = Vector2(_lean * 2.0, _bob).round()
	sprite.modulate = Color(3, 3, 3) if _hurt_flash > 0.0 else Color(1, 1, 1, 1.0 - clampf((_death_t - 3.0) / 2.0, 0.0, 1.0))
	queue_redraw()
	front.queue_redraw()


func _think(delta: float) -> void:
	var to_p := player.global_position - global_position
	var dist := to_p.length()
	var aggro := float(def.aggro_range) * Game.lure_k() * float(world.decoy_k(self))
	var speed := float(def.speed)
	match state:
		"walk":
			_ride = 18.0 * k
			_claw = move_toward(_claw, 0.0, delta * 2.0)
			var want := 0.0
			if has_meta("hunting") and anger <= 0.0:          # eco: walks over to an anemone and sips at it
				want = signf(to_p.x) * speed if absf(to_p.x) > 6.0 * k else 0.0
				if absf(to_p.x) < 14.0 * k and absf(to_p.y) < 40.0 * k:
					world.hurt_player(0.0, global_position, self)
				vel_x = move_toward(vel_x, want, 40.0 * delta)
				return
			if anger > 0.0 and dist < 220.0:
				want = signf(to_p.x) * float(def.rush)          # pursue a short way
				if absf(global_position.x - home.x) > float(def.leash):
					anger = 0.0
			elif _pause > 0.0:
				_pause -= delta                                # stands stock-still for a bit
			else:
				if absf(position.x - _goal_x) < 4.0:
					_pause = _rng.randf_range(1.5, 5.0) if _rng.randf() < 0.6 else _rng.randf_range(0.3, 1.0)
					_goal_x = clampf(position.x + _rng.randf_range(30, 110) * (1.0 if _rng.randf() < 0.5 else -1.0),
							home.x - 150.0, home.x + 150.0)
				want = signf(_goal_x - position.x) * speed
			vel_x = move_toward(vel_x, want, 40.0 * delta)
			if dist < aggro and absf(to_p.y) < 70.0 and _atk_cd <= 0.0 \
					and world.ray_first_solid(global_position, player.global_position) == null:
				state = "rear"
				_timer = float(def.windup)
				_claw_side = signf(to_p.x) if to_p.x != 0.0 else 1.0
				anger = float(def.chase_time)
		"rear":                                                # the tell: rises up, claws high and open
			vel_x = move_toward(vel_x, 0.0, 80.0 * delta)
			_ride = 26.0 * k
			_claw = move_toward(_claw, 1.0, delta / float(def.windup) * 1.3)
			_claw_side = signf(to_p.x) if absf(to_p.x) > 4.0 else _claw_side
			if _timer <= 0.0:
				state = "swipe"
				_timer = float(def.swipe_time)
				_hit_done = false
		"swipe":                                               # wide outward sweep of both claws
			_claw = move_toward(_claw, 2.0, delta / float(def.swipe_time))
			vel_x = move_toward(vel_x, _claw_side * float(def.rush) * 0.6, 120.0 * delta)
			if not _hit_done and _claw > 1.15 and _claw_hits_player():
				world.hurt_player(float(def.damage), global_position + Vector2(_claw_side * 20.0 * k, 0), self)
				_hit_done = true
			if _timer <= 0.0:
				state = "recover"
				_timer = 0.6
		"recover":
			_claw = move_toward(_claw, 0.0, delta * 2.2)
			_ride = 18.0 * k
			vel_x = move_toward(vel_x, 0.0, 60.0 * delta)
			if _timer <= 0.0:
				state = "walk"
				_atk_cd = float(def.attack_cooldown)
	_ride_now = move_toward(_ride_now, _ride, delta * 18.0)


func _walk(delta: float) -> void:
	var dir := signf(vel_x)
	var ahead := position + Vector2(dir * 16.0 * k, 0)
	if dir != 0.0 and not world.box_free(ahead, Vector2(6, 6) * maxf(k, 0.5)):
		vel_x = 0.0                                             # a rock or ice block in the way
		_goal_x = position.x - dir * 50.0
		if state == "walk" and anger > 0.0:
			anger = 0.0
	position.x += vel_x * delta
	var g := (_floor_y(position.x - 10.0 * k, position.y - 4.0) + _floor_y(position.x, position.y - 4.0)
			+ _floor_y(position.x + 10.0 * k, position.y - 4.0)) / 3.0
	var target_y := g - _ride_now
	position.y = move_toward(position.y, target_y, delta * 40.0)
	_gait += absf(vel_x) * delta / (26.0 * k)                        # one full gait cycle per ~26 px walked
	_bob = (-absf(sin(_gait * TAU)) * 1.6 + (sin(_t * 1.1) * 0.5 if absf(vel_x) < 1.0 else 0.0)) * k
	_lean = lerpf(_lean, clampf(vel_x / 30.0, -1.0, 1.0), delta * 4.0)


## Gait: each leg swings when its phase window comes round; idle legs settle one by one.
func _step_legs(delta: float) -> void:
	var dir := signf(vel_x)
	var moving := absf(vel_x) > 1.0
	for leg in _legs:
		var rest := global_position + Vector2(leg.side * leg.reach, 0)
		if _dying:
			continue
		if leg.swing >= 0.0:
			leg.swing += delta / (0.22 if state == "walk" else 0.14)
			if leg.swing >= 1.0:
				leg.swing = -1.0
				leg.plant = leg.to
				if absf(vel_x) > 20.0 and _rng.randf() < 0.3:
					world.dust.puff(leg.plant, Vector2(0, -3), world.mat_color(Mat_at(leg.plant)), 1)
			continue
		var ph := fposmod(_gait + leg.off, 1.0)
		var off: float = (leg.plant - rest).x
		var need := false
		if moving and ph < 0.25 and signf(off) != dir and absf(off) > 4.0 * k:
			need = true                                         # its turn in the gait: step ahead
		elif absf(off) > 16.0 * k or absf((leg.plant as Vector2).y - _ground(rest.x).y) > 10.0 * k:
			need = true                                         # stretched too far: catch up
		elif not moving and absf(off) > 5.0 * k and _settle_ok(leg):
			need = true                                         # standing: settle feet one at a time
		if need:
			leg.from = leg.plant
			leg.to = _ground(rest.x + (dir * 8.0 + _rng.randf_range(-2.0, 2.0)) * k)
			leg.swing = 0.0


func Mat_at(p: Vector2) -> int:
	return int(world.solid.get(Vector2i((p / world.TILE).floor()), 0))


func _settle_ok(leg: Dictionary) -> bool:
	for o in _legs:
		if o.swing >= 0.0:
			return false
	return _rng.randf() < 0.05


func _foot(leg: Dictionary) -> Vector2:
	if leg.swing < 0.0:
		return leg.plant
	var s: float = leg.swing
	var p: Vector2 = (leg.from as Vector2).lerp(leg.to, smoothstep(0.0, 1.0, s))
	return p + Vector2(0, -sin(s * PI) * (7.0 + leg.i) * k)         # lift in an arc


## 2-bone IK, knee bending up and outward. Returns [hip, knee, foot] in local space.
func _leg_pose(leg: Dictionary) -> Array:
	var hip: Vector2 = leg.hip + Vector2(_lean * 2.0 * k, _bob)
	var foot := to_local(_foot(leg))
	if _dying:                                                  # curling up
		var kd := clampf(_death_t / 1.2, 0.0, 1.0)
		foot = foot.lerp(hip + Vector2(leg.side * (6.0 + leg.i * 2.0), -10.0 - leg.i * 3.0) * k, kd)
	var l1: float = leg.l1
	var l2: float = leg.l2
	var d := foot - hip
	var L := clampf(d.length(), 2.0, l1 + l2 - 0.5)
	var dirn := d.normalized()
	foot = hip + dirn * L
	var a := acos(clampf((l1 * l1 + L * L - l2 * l2) / (2.0 * l1 * L), -1.0, 1.0))
	var knee := hip + dirn.rotated(-a * leg.side) * l1          # bend toward "up"
	return [hip, knee, foot]


func _draw() -> void:
	for pass_ in 2:                                             # far legs (darker) first, then near
		for leg in _legs:
			if (leg.i % 2) != pass_:
				continue
			var pose := _leg_pose(leg)
			var hip: Vector2 = pose[0].round()
			var knee: Vector2 = pose[1].round()
			var foot: Vector2 = pose[2].round()
			var shade := 0.75 if pass_ == 0 else 1.0
			var lc: Color = (_col.leg as Color) * Color(shade, shade, shade)
			var dk: Color = _col.dark
			var a := 1.0 - clampf((_death_t - 3.0) / 2.0, 0.0, 1.0)
			lc.a = a
			dk.a = a
			var big := k > 0.7
			draw_line(hip, knee, dk, 4.0 if big else 3.0)       # outline
			draw_line(knee, foot, dk, 3.0 if big else 2.0)
			draw_line(hip, knee, lc, 2.0 if big else 1.0)       # femur
			if big:
				draw_line(knee, foot, lc, 1.0)                  # tibia
			var tipdir := (foot - knee).normalized()
			draw_line(foot, (foot + tipdir * 3.0 * k).round(), Color(_col.tip, a), 1.0)   # dactyl
			draw_rect(Rect2(knee - Vector2(1, 1), Vector2(2, 2) if big else Vector2.ONE), Color(_col.band, a))   # banded joint
			var mid := hip.lerp(knee, 0.5).round()
			if big:
				draw_rect(Rect2(mid + Vector2(0, -2), Vector2.ONE), Color(dk, a))        # spine
	if _hp_show > 0.0 and hp < float(def.hp) and not _dying:
		var w := 30.0 * maxf(k, 0.5)
		draw_rect(Rect2(-w / 2, -24 * k - 4 + _bob, w, 2), Color(0.1, 0.05, 0.1, 0.8))
		draw_rect(Rect2(-w / 2, -24 * k - 4 + _bob, w * hp / float(def.hp), 2), Color(0.9, 0.25, 0.3))


## Claw arm: shoulder -> elbow -> claw. _claw 0 rest (low, picking), 1 raised high, 2 swept out.
func _claw_pose(side: float) -> Array:
	var sh := Vector2(side * 9.0 + _lean * 2.0, 8.0) * k + Vector2(0, _bob)
	var strength := 1.0 if side == _claw_side else 0.7
	var rest_e := sh + Vector2(side * 9.0, 4.0) * k
	var rest_c := sh + Vector2(side * 13.0, 12.0 + (sin(_pick) * 3.0 if _claw < 0.1 else 0.0)) * k
	var up_e := sh + Vector2(side * 10.0, -14.0) * k
	var up_c := sh + Vector2(side * 6.0, -30.0) * k
	var out_e := sh + Vector2(side * 18.0 * strength, -6.0) * k
	var out_c := sh + Vector2(side * float(def.swipe_range) * strength, 2.0 * k)
	var e: Vector2
	var c: Vector2
	if _claw <= 1.0:
		e = rest_e.lerp(up_e, _claw)
		c = rest_c.lerp(up_c, _claw)
	else:
		var ks := _claw - 1.0
		var ang := lerpf(0.0, 1.0, ks)                           # swing through an arc, not a straight line
		e = up_e.lerp(out_e, ang)
		c = sh + (up_c - sh).rotated(side * ang * 1.7).normalized() * lerpf((up_c - sh).length(), (out_c - sh).length(), ang)
	return [sh, e, c]


func _draw_front() -> void:
	_pick += get_process_delta_time() * (2.5 if absf(vel_x) < 1.0 else 0.0)
	var a := 1.0 - clampf((_death_t - 3.0) / 2.0, 0.0, 1.0)
	for side in [-1.0, 1.0]:
		var pose := _claw_pose(side)
		if _dying:
			var kd := clampf(_death_t / 1.2, 0.0, 1.0)
			pose[1] = (pose[1] as Vector2).lerp(pose[0] + Vector2(side * 6, 2) * k, kd)
			pose[2] = (pose[2] as Vector2).lerp(pose[0] + Vector2(side * 4, 8) * k, kd)
		var sh: Vector2 = pose[0].round()
		var e: Vector2 = pose[1].round()
		var c: Vector2 = pose[2].round()
		var dk := Color(_col.dark, a)
		var cc := Color(_col.claw, a)
		var big := k > 0.7
		front.draw_line(sh, e, dk, 5.0 if big else 3.0)
		front.draw_line(e, c, dk, 4.0 if big else 3.0)
		front.draw_line(sh, e, cc, 3.0 if big else 1.0)
		front.draw_line(e, c, cc, 2.0 if big else 1.0)
		front.draw_rect(Rect2(e - Vector2(1, 1), Vector2(2, 2)), Color(_col.band, a))
		# pincer: two fingers, open while raised / swiping
		var dirn := (c - e).normalized()
		var open := clampf(_claw, 0.0, 1.0) * 0.6 + 0.12
		for s2 in [-1.0, 1.0]:
			var f := c + dirn.rotated(s2 * open) * 6.0 * maxf(k, 0.5)
			front.draw_line(c, f.round(), dk, 3.0 if big else 2.0)
			front.draw_line(c, f.round(), cc, 1.0)
			front.draw_rect(Rect2(f.round(), Vector2.ONE), Color(_col.tip, a))


func _claw_hits_player() -> bool:
	var pp := to_local(player.global_position)
	for side in [-1.0, 1.0]:
		var pose := _claw_pose(side)
		for seg in [[pose[0], pose[1]], [pose[1], pose[2]]]:
			if Geometry2D.get_closest_point_to_segment(pp, seg[0], seg[1]).distance_to(pp) < 6.0 + 4.0 * k:
				return true
	return false


# ------------------------------------------------------------------ combat
## The carapace is the target; the thin legs aren't.
func hit_test(a: Vector2, b: Vector2) -> bool:
	var c := global_position + Vector2(0, 2 * k + _bob)
	return Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) < float(def.body[0]) + 7.0


func hit_radius() -> float:
	return float(def.body[0]) + 7.0


func hurt(amount: float, from: Vector2, knock: float) -> bool:
	if _dying:
		return false
	hp -= amount
	_hurt_flash = 0.12
	_hp_show = 4.0
	anger = float(def.chase_time)
	_pause = 0.0
	Game.dealt(amount)                         # DPS Meter
	Game.popup.emit(global_position + Vector2(0, -22 * k - 4), str(int(amount)), Color(1, 0.85, 0.3))
	world.dust.puff(global_position, Vector2(0, -6), Color(0.9, 0.8, 0.7), 4)
	if state == "walk" and _atk_cd > 0.6:
		_atk_cd = 0.6
	if hp <= 0.0:
		_dying = true
		world.creature_killed(self)
		return true
	return false


## Death: legs and claws curl in, the body settles onto the silt, everything fades.
func _die_tick(delta: float) -> void:
	_death_t += delta
	vel_x = 0.0
	_bob = 0.0
	var g := _floor_y(position.x, position.y - 4.0)
	position.y = move_toward(position.y, g - 8.0 * k, delta * 14.0)
	if _death_t > 5.0:
		queue_free()
