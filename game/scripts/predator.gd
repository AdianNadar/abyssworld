extends "res://scripts/swimmer.gd"
## The Wrecks' fish (assets/creatures/wrecks.json). Same heavy-animal locomotion as the Arctic
## swimmers (nose-first, `climb` pitch limit, quick flips, look-ahead, unwedging); new ai:
##   hunter    bull shark: patrols open water and above the hulls. Spots you from far off and
##             pursues for a long time (chase_time), leading its target; bites, carries on
##             past, swings round and comes again. Can't reach you? It circles, waiting.
##   ambusher  barracuda: hangs nearly still, turning to watch you. With a clear line it
##             tenses (a short tell), then dashes in a locked straight line, bites once and
##             shoots on past; then swims off to a new spot and hovers again. Never chases.
##   ghost     ghostfish: translucent, glowing; hovers, twitches, then bursts. Small groups take
##             turns ramming you: dart in (with sideways jinks), hit, dart back, hover, again.
##   cruiser   whitetip reef shark (reef underground): the hunter's moves, but passive: it only
##             turns on you when hit, or now and then (snap_chance per second) when you swim
##             within `close` px of it.
##   eel       ghost eel (wrecks underground): winds through the caves; sees you -> slides in and
##             bites, and the bite stings (def.sting buff), then backs off and comes again.
##   bonefish  bonefish (wrecks underground): drifts; sees you -> shudders (tell), then zooms in
##             a locked straight line and bursts into bones on whatever it hits (world.bone_burst).
##   grouper   grouper (wrecks underground): a slow, heavy, camouflaged fish that ignores you
##             unless you come within `close` px - then it lumbers after you and bites.
##   squid     strawberry squid (Dark Caverns): drifts, keeping its distance; come within
##             `ink_range` px and it squirts an ink cloud (world.ink_cloud: hurts and leaves you
##             Inked) toward you and jets away for `flee_time` s (again after `ink_cd`); hit,
##             it inks and flees too. Touching it hurts (contact_damage).
##   marlin    billfish (sailfish, blue / black marlin in the blue water, swordfish in the Wrecks):
##             arrives off one side and zips straight across the screen at burst speed (a slight drift
##             toward your height), skewering every school fish and smaller creature on the way
##             (world.eco_kill) and hitting you hard once if you're in the path; past the far side it
##             leaves (world.leave). No hunting, no turning back.
##   shoal     red snapper: schools around the wrecks. Hit one and every snapper in
##             alert_range turns on you, biting in staggered runs until anger_time runs out,
##             then they regroup round their leader.
## Attack runs ask world.take_attack() first (at most a few attackers at once).

var glow: Sprite2D
var _trail: Array = []            # ghost: recent positions for the fading trail
var _trail_t := 0.0
var _lock := Vector2.ZERO         # barracuda: locked dash direction
var _dash_left := 0.0
var _bit := false                 # this run has already bitten
var _chase := 0.0                 # shark: seconds spent pursuing this time
var _unseen := 0.0
var _orbit := 1.0
var _jink := 0.0
var _hover_y := 0.0


func setup(w: Node2D, d: Dictionary, pos: Vector2, seed_: int) -> void:
	super.setup(w, d, pos, seed_)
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
		l.texture_scale = _f("light_k", 0.3)            # deep angler: a big light (light_k / light_energy / light_col)
		l.energy = _f("light_energy", 0.6)
		l.color = Color(str(d.get("light_col", "8cffd9")))
		add_child(l)
	_orbit = 1.0 if _rng.randf() < 0.5 else -1.0
	_hover_y = pos.y
	if ai == "ambusher" or ai == "ghost":
		speed = 0.0
	_slot = Vector2(_rng.randf_range(-22, -6), _rng.randf_range(-12, 12))


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		player = world.player                           # what it chased was freed
	_t += delta
	_timer -= delta
	_atk_cd -= delta
	anger = maxf(0.0, anger - delta)
	_hurt_flash = maxf(0.0, _hurt_flash - delta)
	_hp_show = maxf(0.0, _hp_show - delta)
	_frame_over = -1
	turn_k = 1.0
	accel_k = 1.0
	var to_p := player.global_position - global_position
	match ai:
		"hunter", "cruiser", "grouper", "frilled": _hunter(delta, to_p)
		"eel": _eel(delta, to_p)
		"bonefish":
			if _bonefish(delta, to_p):
				return
		"ambusher": _ambusher(delta, to_p)
		"ghost": _ghost(delta, to_p)
		"shoal": _shoal(delta, to_p)
		"squid": _squid(delta, to_p)
		"marlin": _marlin(delta, to_p)
	if def.has("puff"):
		_tick_puff(delta, to_p.length())
	if def.get("band_lock", false):
		_band_lock()
	if not ai in ["ghost", "marlin", "bonefish"]:
		_nav_chase()
	if not ((ai == "ambusher" and state == "dash") or ai == "marlin"):
		_avoid(delta)
	_locomote(delta)
	_animate(delta)
	if ai == "ghost":
		_trail_t -= delta
		if _trail_t <= 0.0:
			_trail_t = 0.05
			_trail.push_front(global_position)
			if _trail.size() > 9:
				_trail.pop_back()
	queue_redraw()


# ------------------------------------------------------------------ helpers
## Top of whatever is below (seabed or wreck timber), in px.
func _floor_y(x: float) -> float:
	var cx := clampi(int(x / world.TILE), 0, world.W - 1)
	var y: int = world.surface[cx]
	if not world._wood_top.is_empty():
		y = mini(y, world._wood_top[cx])
	return y * world.TILE


## Keep between `lo` px below the sea top and `hi` px above the floor.
func _keep_alt(lo: float, hi: float) -> void:
	if position.y > world.surface[clampi(int(position.x / world.TILE), 0, world.W - 1)] * world.TILE + 8.0:
		return                                          # underground: the caves set the bounds
	var band: Vector2 = world.layer_band(def, position.x, position.y)
	if band != Vector2.INF:                             # its own height layer (niches.py) instead
		if position.y < band.x:
			want_dir = Vector2(want_dir.x, absf(want_dir.y) + 0.3).normalized()
		elif position.y > band.y:
			want_dir = Vector2(want_dir.x, -absf(want_dir.y) - 0.3).normalized()
		return
	if position.y < lo:
		want_dir = Vector2(want_dir.x, absf(want_dir.y) + 0.3).normalized()
	elif position.y > _floor_y(position.x) - hi:
		want_dir = Vector2(want_dir.x, -absf(want_dir.y) - 0.3).normalized()


func _bite_if_close(range_: float) -> bool:
	if _bit:
		return false
	var mp := mouth()
	if (mp.distance_to(player.global_position) < range_ + 6.0 \
			or global_position.distance_to(player.global_position) < body().y + 7.0) \
			and world.line_open(mp, player.global_position):        # no biting (or stinging) through rock
		world.hurt_player(_f("damage", 10.0), mp, self)
		_bit = true
		return true
	return false


## Hunting (eco_hunt.gd points `player` at a mark on the prey): straight into the usual pursuit.
func hunt_start() -> void:
	if ai in ["hunter", "cruiser", "grouper", "frilled"]:
		state = "hunt"
		_chase = 0.0
		_bit = false
		_unseen = 0.0


func hunt_end() -> void:
	if state in ["hunt", "bite", "pass"]:
		state = "cruise"
		_timer = 0.0
		_release()


## Swell shark: crowded while calm, it gulps water and puffs up round (def puff frame) a while,
## barely moving.
var _puff_t := 0.0
func _tick_puff(delta: float, dist: float) -> void:
	_puff_t -= delta
	if state == "cruise" and dist < _f("puff_r", 34.0) and not has_meta("hunting"):
		_puff_t = 2.5
	if _puff_t > 0.0 and state == "cruise":
		_frame_over = int(def.puff)
		want_speed = 0.0


func _release() -> void:
	world.drop_attack(self)


# ------------------------------------------------------------------ bull shark
func _hunter(delta: float, to_p: Vector2) -> void:
	var dist := to_p.length()
	var cruise := _f("speed", 26.0)
	var sees := _sees_player()
	_unseen = 0.0 if sees else _unseen + delta
	match state:
		"cruise":
			want_speed = cruise
			if _timer <= 0.0:
				_timer = _rng.randf_range(6.0, 12.0)
				var d := heading.rotated(_rng.randf_range(-0.8, 0.8))
				var roam := 120.0 if has_meta("pelagic") else 400.0      # blue water hunters stay round the bait
				if has_meta("pelagic"):
					_timer = _rng.randf_range(2.5, 5.0)
				if _rng.randf() < 0.3 or absf(position.x - home.x) > roam:
					d = Vector2(signf(home.x - position.x), signf(home.y - position.y) * 0.6)
				want_dir = Vector2(d.x, d.y * 0.4).normalized()
				if _f("bottom", 0.0) > 0.0 and _rng.randf() < 0.35:
					_timer = _rng.randf_range(3.0, 6.0)  # nurse shark: rests on the seabed a while
					want_dir = Vector2(signf(want_dir.x) * 0.2, 1.0).normalized()
			if _f("bottom", 0.0) > 0.0:                 # hugs the seabed
				_keep_alt(_floor_y(position.x) - 34.0, 8.0)
				if want_dir.y > 0.9:
					want_speed = cruise * 0.25
			else:
				_keep_alt(30.0, 26.0)
			var spotted := dist < _f("notice", 170.0) * Game.lure_k() * float(world.decoy_k(self)) and sees
			if ai == "grouper":                         # only when you come close
				spotted = sees and dist < _f("close", 40.0) * Game.lure_k() * float(world.decoy_k(self))
			if ai == "cruiser":                         # passive unless hit, or you crowd it
				spotted = sees and dist < _f("close", 34.0) * Game.lure_k() * float(world.decoy_k(self)) \
						and _rng.randf() < delta * _f("snap_chance", 0.25) * (3.0 if Game.lured() else 1.0)
				if spotted and _below_band():
					spotted = false                     # you're under its layer: not worth coming down for
				if spotted:
					anger = 12.0
			if (spotted or anger > 0.0) and _atk_cd <= 0.0:
				state = "hunt"
				_chase = 0.0
				_bit = false
		"hunt":                                         # long pursuit, leading the target
			_chase += delta
			var lead: Vector2 = player.global_position + player.velocity * clampf(dist / 120.0, 0.0, 0.7)
			var mp := mouth()
			if world.take_attack(self):
				want_dir = (lead - mp + (mp - global_position) * 0.2).normalized()
				want_speed = _f("burst", 96.0)
				accel_k = 1.4
				turn_k = _f("attack_turn", 2.8) / _f("turn", 2.2)
				if _bite_if_close(_f("attack_range", 12.0)):
					state = "bite"
					_timer = 0.45
					player.velocity += heading * 90.0
				elif def.has("jaws"):                   # jaws part as it closes in, gape wide just before contact
					var md := mp.distance_to(player.global_position)
					if md < _f("attack_range", 12.0) + 16.0:
						_frame_over = int(def.jaws.wide)
					elif md < float(def.jaws.get("open_at", 40.0)):
						_frame_over = int(def.jaws.open)
			else:                                       # others are on you: circle, menacing
				var side := Vector2(-to_p.y, to_p.x).normalized() * _orbit
				want_dir = (side + to_p.normalized() * clampf((dist - 90.0) / 60.0, -1.0, 1.0)).normalized()
				want_speed = cruise * 1.5
			if _unseen > 3.0:                           # you're inside a hull: prowl round it
				var side := Vector2(-to_p.y, to_p.x).normalized() * _orbit
				want_dir = (side * 0.8 + to_p.normalized() * 0.3).normalized()
				want_speed = cruise * 1.3
				_keep_alt(30.0, 18.0)
			if _chase > _f("chase_time", 22.0) or dist > _f("give_up", 420.0) or _unseen > 9.0:
				_give_up()
		"bite":
			if def.has("jaws"):                         # the snap, then the jaws close
				_frame_over = int(def.jaws.snap) if _timer > 0.27 else -1
			else:
				_frame_over = int(def.bite_frame) + (0 if _timer > 0.25 else 1)
			want_speed = _f("burst", 96.0) * 0.8
			turn_k = 0.3
			if _timer <= 0.0:
				state = "pass"
				_timer = _rng.randf_range(1.0, 1.6)
		"pass":                                         # carries on past, then swings round
			want_speed = _f("burst", 96.0) * 0.6
			turn_k = 0.4
			_release()
			if _timer <= 0.0:
				state = "hunt"
				_bit = false
				_atk_cd = 0.0


func _below_band() -> bool:
	if not def.get("band_lock", false):
		return false
	var band: Vector2 = world.layer_band(def, player.global_position.x)
	return band != Vector2.INF and player.global_position.y > band.y + 26.0


## Blue-water tuna / mahi-mahi / threshers never leave the top layer: they turn back up at the bottom of
## their band, and give up on you once you're below it (makos have no lock: they follow you down).
func _band_lock() -> void:
	var band: Vector2 = world.layer_band(def, position.x)
	if band == Vector2.INF:
		return
	var low := band.y + 10.0
	if position.y > low:
		want_dir = Vector2(want_dir.x if absf(want_dir.x) > 0.2 else float(face), minf(want_dir.y, -0.6)).normalized()
	elif position.y > low - 12.0 and want_dir.y > 0.0:
		want_dir = Vector2(want_dir.x if absf(want_dir.x) > 0.2 else float(face), 0.0).normalized()
	if state in ["hunt", "bite"] and player == world.player and _below_band():
		_give_up()


func _give_up() -> void:
	_release()
	state = "cruise"
	anger = 0.0
	_atk_cd = _f("rest", 5.0)
	_timer = _rng.randf_range(4.0, 8.0)
	want_dir = Vector2(-signf(player.global_position.x - position.x), 0)
	if want_dir.x == 0.0:
		want_dir = Vector2.RIGHT


# ------------------------------------------------------------------ ghost eel
func _eel(delta: float, to_p: Vector2) -> void:
	var dist := to_p.length()
	var cruise := _f("speed", 20.0)
	match state:
		"cruise":                                       # winding slowly through the caves
			want_speed = cruise
			if _timer <= 0.0:
				_timer = _rng.randf_range(2.0, 5.0)
				var d := heading.rotated(_rng.randf_range(-1.0, 1.0))
				if position.distance_to(home) > 220.0:
					d = (home - position).normalized()
				want_dir = d
			want_dir = want_dir.rotated(sin(_t * 1.7) * 0.9 * delta)
			if _atk_cd <= 0.0 and dist < _f("notice", 110.0) * Game.lure_k() * float(world.decoy_k(self)) and _sees_player():
				state = "hunt"
				_chase = 0.0
				_bit = false
		"hunt":
			_chase += delta
			if world.take_attack(self):
				want_dir = (player.global_position - mouth() + (mouth() - global_position) * 0.2).normalized()
				want_speed = _f("burst", 70.0)
				accel_k = 1.5
				turn_k = _f("attack_turn", 4.0) / _f("turn", 3.0)
				if _bite_if_close(_f("attack_range", 8.0)):
					if def.has("sting"):
						Game.add_buff(str(def.sting), _f("sting_time", 6.0))
					state = "retreat"
					_timer = _rng.randf_range(0.8, 1.4)
			else:
				want_dir = Vector2(-to_p.y, to_p.x).normalized() * _orbit
				want_speed = cruise
			if _chase > 14.0 or dist > 280.0:
				_release()
				state = "cruise"
				_atk_cd = 3.0
		"retreat":                                      # backs off, then comes again
			_frame_over = int(def.bite_frame) if _timer > 0.6 else -1
			_release()
			want_dir = -to_p.normalized()
			want_speed = _f("burst", 70.0) * 0.6
			if _timer <= 0.0:
				state = "cruise"
				_timer = 0.0
				_atk_cd = _f("attack_cooldown", 1.6)


# ------------------------------------------------------------------ bonefish
## Returns true while zooming (it moves itself in a locked straight line, no steering).
func _bonefish(delta: float, to_p: Vector2) -> bool:
	var dist := to_p.length()
	sprite.offset = Vector2.ZERO
	match state:
		"cruise", "hunt":                               # drifting in the dark
			want_speed = _f("speed", 6.0)
			if _timer <= 0.0:
				_timer = _rng.randf_range(3.0, 6.0)
				var d := Vector2.from_angle(_rng.randf() * TAU) * Vector2(1.0, 0.4)
				if position.distance_to(home) > 80.0:
					d = home - position
				want_dir = d.normalized()
			if dist < _f("notice", 130.0) * Game.lure_k() * float(world.decoy_k(self)) and _sees_player():
				state = "tell"
				_timer = _f("tell", 0.45)
		"tell":                                         # shudders, eyes flaring
			want_speed = 0.0
			speed = move_toward(speed, 0.0, 60.0 * delta)
			want_dir = to_p.normalized()
			turn_k = 4.0
			_frame_over = int(def.get("tell_frame", 2))
			sprite.offset = Vector2(_rng.randi_range(-1, 1), _rng.randi_range(-1, 1))
			if _timer <= 0.0:
				_lock = to_p.normalized()
				state = "zoom"
				_dash_left = 3.0
				face = 1.0 if _lock.x >= 0.0 else -1.0
				_p = atan2(_lock.y, absf(_lock.x))
				_pitch = _p
		"zoom":                                         # locked: it can't turn now
			_frame_over = int(def.get("zoom_frame", 3))
			_dash_left -= delta
			var step := _lock * _f("zoom", 230.0) * delta
			var n := maxi(1, int(ceil(step.length() / 3.0)))
			for i in n:
				var np := global_position + step / n
				var nose := np + _lock * _f("mouth", 10.0) * 0.6
				var hit: bool = world.solid.has(Vector2i((nose / world.TILE).floor())) \
						or nose.distance_to(player.global_position) < 9.0 or _dash_left <= 0.0
				if not hit:
					for c in Game.live_creatures():
						if c != self and c.global_position.distance_to(nose) < 7.0:
							hit = true
							break
				if hit:
					world.bone_burst(self, nose, _f("blast", 26.0), _f("damage", 22.0))
					return true
				global_position = np
			_animate(delta)
			queue_redraw()
			return true
	return false


# ------------------------------------------------------------------ barracuda
func _ambusher(delta: float, to_p: Vector2) -> void:
	var dist := to_p.length()
	var cruise := _f("speed", 14.0)
	match state:
		"cruise":                                       # hangs nearly still, watching
			var drift := Vector2(sin(_t * 0.3) * 0.6, (_hover_y - position.y) * 0.05)
			want_dir = drift.normalized() if drift.length() > 0.05 else Vector2(face, 0)
			want_speed = cruise * clampf(drift.length(), 0.0, 1.0)
			if dist < (_f("sight", 150.0) * (1.0 if has_meta("hunting") else Game.lure_k() * float(world.decoy_k(self)))) and dist > 28.0:
				want_dir = Vector2(to_p.x, to_p.y * 0.5).normalized()   # turns to keep you in view
				want_speed = 3.0
				if _atk_cd <= 0.0 and _sees_player() and _aimed(to_p) and world.take_attack(self):
					state = "tense"
					_timer = 0.38
		"tense":                                        # the tell: draws back a touch, body rigid
			want_dir = to_p.normalized()
			want_speed = -10.0
			accel_k = 3.0
			turn_k = 2.0
			_frame_over = int(def.dash_frame)
			if _timer <= 0.0:
				var aim: Vector2 = player.global_position + player.velocity * clampf(dist / 260.0, 0.0, 0.4)
				_lock = (aim - global_position).normalized()
				var climb := _f("climb", 0.9)
				if absf(atan2(_lock.y, absf(_lock.x))) > climb or _lock.x * face < 0.0:
					state = "cruise"                    # lost the angle: wait for another chance
					_atk_cd = 0.6
					_release()
				else:
					state = "dash"
					_bit = false
					_dash_left = dist + 70.0
					_set_heading(_lock)
					speed = _f("burst", 210.0) * 0.6
		"dash":                                         # locked straight line, through and past
			want_dir = _lock
			want_speed = _f("burst", 210.0)
			accel_k = 4.0
			turn_k = 0.05
			_frame_over = int(def.dash_frame)
			_dash_left -= speed * delta
			if _bite_if_close(_f("attack_range", 10.0)):
				_frame_over = int(def.bite_frame)
			if _dash_left <= 0.0 or _blocked_t > 0.0:
				state = "glide"
				_timer = 0.7
				_release()
		"glide":
			want_speed = cruise
			turn_k = 0.3
			if _bit:
				_frame_over = int(def.bite_frame) if _timer > 0.5 else -1
			if _timer <= 0.0:
				state = "reposition"
				_timer = _rng.randf_range(2.0, 3.5)
				var away := -to_p.normalized()
				var side := Vector2(-to_p.y, to_p.x).normalized() * (1.0 if _rng.randf() < 0.5 else -1.0)
				_target = player.global_position + (away * 0.4 + side).normalized() * _rng.randf_range(100.0, 140.0)
				_target.y = minf(_target.y, _floor_y(_target.x) - 20.0)
		"reposition":                                   # swims off to a new vantage point
			want_dir = (_target - position).normalized()
			want_speed = cruise * 4.0
			if _timer <= 0.0 or position.distance_to(_target) < 12.0:
				state = "cruise"
				_hover_y = position.y
				_atk_cd = _f("attack_cooldown", 2.4)


# ------------------------------------------------------------------ marlin
var _zoom_from := Vector2.ZERO
var _hit_you := false
var _on_you := false
var _look_t := 0.0


func _marlin(delta: float, to_p: Vector2) -> void:
	if str(world.get("_tank")) != "" or has_meta("tank"):  # the creature tank / gallery / an aquarium: just cruises
		want_dir = Vector2(face, sin(_t * 0.5) * 0.15).normalized()
		want_speed = _f("speed", 40.0) * 0.6
		return
	match state:
		"cruise":                                       # just arrived: pick a side and go
			var dir := signf(to_p.x) if absf(to_p.x) > 8.0 else (1.0 if _rng.randf() < 0.5 else -1.0)
			var slope := clampf(to_p.y / maxf(120.0, absf(to_p.x)), -0.12, 0.12)   # drifts a little toward your height
			_lock = Vector2(dir, slope).normalized()
			_set_heading(_lock)
			speed = _f("burst", 330.0) * 0.8
			state = "zip"
			_hit_you = false
			_zoom_from = mouth()
			_dash_left = 0.0
		"zip":                                          # straight across the screen, everything in the way dies
			want_dir = _lock
			want_speed = _f("burst", 330.0)
			accel_k = 4.0
			turn_k = 0.03
			_frame_over = int(def.get("dash_frame", -1))
			var m := mouth()
			_skewer(_zoom_from, m)
			_zoom_from = m
			_dash_left += speed * delta
			var past := (global_position.x - player.global_position.x) * _lock.x
			var vr: Rect2 = world.view_rect().grow(48.0)
			if (past > 300.0 and not vr.has_point(global_position)) or _dash_left > 2400.0 or _blocked_t > 0.6:
				state = "gone"
				world.leave(self)                       # off the far side: gone (fades if still in view)


func _skewer(a: Vector2, b: Vector2) -> void:
	var pel = world.get("pelagic")
	if pel != null and is_instance_valid(pel):
		for ball in pel.balls:
			if is_instance_valid(ball) and (ball.area as Rect2).grow(8.0).intersects(Rect2(a, Vector2.ZERO).expand(b)):
				ball.pierce(a, b, global_position)
	for c in Game.live_creatures():
		if c == self or not is_instance_valid(c) or c.get("def") == null or c.is_in_group("npcs"):
			continue
		if c.has_method("is_boss") or c.def.get("boss", false) or c.has_meta("tank") or c.has_meta("netted") or c.has_meta("leaving"):
			continue
		if int(c.def.get("eco_size", 9)) > 3:
			continue
		var cp: Vector2 = c.global_position
		var r: float = (c.hit_radius() if c.has_method("hit_radius") else 6.0) + 3.0
		if Geometry2D.get_closest_point_to_segment(cp, a, b).distance_to(cp) < r:
			world.eco_kill(c)
	if not _hit_you and not Game.tank:
		var pp: Vector2 = player.global_position
		if Geometry2D.get_closest_point_to_segment(pp, a, b).distance_to(pp) < 6.0 + body().y and player == world.player:
			_hit_you = true
			world.hurt_player(_f("damage", 60.0), b, self)
			player.velocity += _lock * 240.0


# ------------------------------------------------------------------ ghostfish
func _ghost(delta: float, to_p: Vector2) -> void:
	var dist := to_p.length()
	var burst := _f("burst", 125.0)
	match state:
		"cruise":                                       # eerie hover, then a sudden dart
			want_speed = move_toward(want_speed, 0.0, 60.0 * delta)
			want_dir = Vector2(face, sin(_t * 1.7) * 0.4).normalized()
			if _timer <= 0.0:
				_timer = _rng.randf_range(1.2, 3.0)
				want_dir = Vector2.from_angle(_rng.randf() * TAU)
				if position.distance_to(home) > 120.0:
					want_dir = (home - position).normalized()
				_set_heading(want_dir)
				speed = burst * 0.7
				want_speed = burst * 0.2
			_keep_alt(20.0, 10.0)
			if dist < (_f("notice", 120.0) * Game.lure_k() * float(world.decoy_k(self))) and _atk_cd <= 0.0 and _sees_player() and world.take_attack(self):
				state = "hover"
				_timer = _rng.randf_range(0.3, 0.7)
		"hover":                                        # freezes, facing you: the tell
			want_dir = to_p.normalized()
			want_speed = 0.0
			accel_k = 6.0
			turn_k = 3.0
			if _timer <= 0.0:
				state = "ram"
				_bit = false
				_timer = 1.4
				_jink = 0.0
				speed = burst * 0.5
		"ram":                                          # darts in, jinking sideways
			_jink -= delta
			var d := to_p.normalized()
			if _jink <= 0.0:
				_jink = _rng.randf_range(0.18, 0.35)
				_orbit = -_orbit
			want_dir = (d + Vector2(-d.y, d.x) * _orbit * 0.35).normalized()
			want_speed = burst
			accel_k = 3.0
			if _bite_if_close(_f("attack_range", 8.0)) or _timer <= 0.0:
				state = "retreat"
				_timer = _rng.randf_range(0.5, 0.9)
				_set_heading(-d.rotated(_rng.randf_range(-0.6, 0.6)))
				speed = burst * 0.8
		"retreat":
			want_dir = -to_p.normalized()
			want_speed = burst * 0.7
			if _timer <= 0.0:
				_release()
				state = "cruise"
				_timer = _rng.randf_range(0.4, 1.0)
				_atk_cd = _f("attack_cooldown", 1.3) * _rng.randf_range(0.8, 1.6)
				if dist > 260.0:
					_atk_cd = 3.0


# ------------------------------------------------------------------ red snapper
func _shoal(delta: float, to_p: Vector2) -> void:
	var dist := to_p.length()
	var cruise := _f("speed", 16.0)
	if has_meta("hunting") and anger <= 0.0:              # Living Ocean: one of the school peels off after a little fish
		_hunt_mark(to_p, _f("burst", 78.0))
		return
	if Game.lured() and dist < 70.0 * Game.lure_k() * float(world.decoy_k(self)):         # Evil Pearl: the passive turn on you
		anger = maxf(anger, 1.0)
	if anger > 0.0:
		match state:
			"charge":
				var mp := mouth()
				want_dir = (player.global_position - mp + (mp - global_position) * 0.2).normalized()
				want_speed = _f("burst", 78.0)
				accel_k = 2.0
				turn_k = 1.4
				if _atk_cd <= 0.0 and _bite_if_close(_f("attack_range", 7.0)):
					_frame_over = int(def.bite_frame)
					_atk_cd = _f("attack_cooldown", 1.1)
					state = "swing"
					_timer = _rng.randf_range(0.5, 1.0)
				elif to_p.dot(heading) < -12.0:
					state = "swing"
					_timer = _rng.randf_range(0.3, 0.6)
			_:
				want_speed = cruise * 2.0
				if _timer <= 0.0:
					state = "charge"
					_bit = false
		if dist > 260.0:
			anger = 0.0
		return
	if state in ["charge", "swing"]:                    # calm again: regroup round the leader
		state = "regroup"
		_timer = 4.0
	var lead := leader()
	want_speed = cruise
	if lead == self:
		if _timer <= 0.0:
			_timer = _rng.randf_range(4.0, 9.0)
			var d := heading.rotated(_rng.randf_range(-0.9, 0.9))
			if _rng.randf() < 0.3 or position.distance_to(home) > 160.0:
				d = (home - position).normalized()
			want_dir = Vector2(d.x, d.y * 0.6).normalized()
		_keep_alt(30.0, 6.0)
		want_speed = cruise * (0.6 if state == "regroup" else 1.0)
		if state == "regroup" and _timer <= 0.0:
			state = "cruise"
	else:
		var goal: Vector2 = lead.position + Vector2(_slot.x * signf(lead.face), _slot.y)
		var d := goal - position
		want_dir = (d * 0.05 + lead.heading).normalized() if d.length() < 30.0 else d.normalized()
		want_speed = cruise * clampf(0.7 + d.length() / 40.0, 0.5, 2.6)
		for m in pack:                                  # personal space inside the school
			if m != self and is_instance_valid(m) and m.position.distance_to(position) < 7.0:
				want_dir = (want_dir + (position - m.position).normalized() * 0.6).normalized()
	if dist < 26.0 and anger <= 0.0:                     # shy: veer away when you swim right in
		want_dir = (want_dir - to_p.normalized() * 0.8).normalized()
		want_speed = cruise * 2.0


func _alert_shoal() -> void:
	for m in (pack if not pack.is_empty() else [self]):
		if is_instance_valid(m) and m.is_in_group("creatures") \
				and m.global_position.distance_to(global_position) < _f("alert_range", 130.0):
			m.anger = _f("anger_time", 11.0) * (1.0 if m == self else _rng.randf_range(0.7, 1.0))
			m._atk_cd = 0.0 if m == self else _rng.randf_range(0.2, 1.5)   # staggered, not all at once
			m.state = "swing"
			m._timer = 0.0 if m == self else _rng.randf_range(0.1, 0.9)


# ------------------------------------------------------------------ drawing
func _animate(delta: float) -> void:
	super._animate(delta)
	if def.has("alpha"):
		var a := _f("alpha", 0.72) * (0.85 + 0.15 * sin(_t * 2.3))
		sprite.modulate.a = a if _hurt_flash <= 0.0 else 1.0
	if glow:
		glow.frame = sprite.frame
		glow.scale = sprite.scale
		glow.rotation = sprite.rotation
		glow.modulate.a = 0.75 + 0.25 * sin(_t * 3.0) + (0.4 if state in ["hover", "ram"] else 0.0)


func _draw() -> void:
	super._draw()
	if ai == "ghost" and _trail.size() > 1:
		var col := Color(0.6, 1.0, 0.88)
		for i in range(1, _trail.size()):
			var a: Vector2 = _trail[i - 1] - global_position
			var b: Vector2 = _trail[i] - global_position
			col.a = 0.22 * (1.0 - float(i) / _trail.size())
			draw_line(a.round(), b.round(), col, 1.0)


# ------------------------------------------------------------------ strawberry squid
var _ink_cd := 0.0
var _touch_cd := 0.0


func _squid(delta: float, to_p: Vector2) -> void:
	_ink_cd -= delta
	_touch_cd -= delta
	var dist := to_p.length()
	if state == "flee":                                  # jetting away, mantle first
		want_dir = _away(-to_p)
		want_speed = _f("burst", 130.0)
		_frame_over = int(_f("jet_frame", 4.0))
		turn_k = 2.0
		accel_k = 2.0
		if _timer <= 0.0:
			state = "cruise"
	else:
		var keep := 70.0                                 # hangs about, a little way off
		if dist < _f("notice", 110.0) * Game.lure_k() * float(world.decoy_k(self)) and dist < keep:
			want_dir = _away(-to_p)
			want_speed = _f("speed", 16.0)
		else:
			want_dir = Vector2(sin(_t * 0.4 + home.x), sin(_t * 0.27) * 0.5).normalized()
			want_speed = _f("speed", 16.0) * 0.4
		if dist < _f("ink_range", 24.0) and _ink_cd <= 0.0:
			_squirt(to_p)
	if dist < body().x + 6.0 and _touch_cd <= 0.0:      # touching it hurts
		_touch_cd = 1.0
		world.hurt_player(_f("contact_damage", 12.0), global_position, self)


## Ink toward you, then jet off.
func _squirt(to_p: Vector2) -> void:
	_ink_cd = _f("ink_cd", 5.0)
	world.ink_cloud(global_position + to_p.normalized() * 10.0, def)
	state = "flee"
	_timer = _f("flee_time", 2.5)


# ------------------------------------------------------------------ combat
func hurt(amount: float, from: Vector2, knock: float) -> bool:
	amount *= Game.undead_k(self)          # Bone armour vs the undead
	hp -= amount
	_hurt_flash = 0.12
	_hp_show = 4.0
	var mass := clampf(body().x * body().y / 30.0, 1.0, 14.0)
	_knock += (global_position - from).normalized() * knock * 1.2 / mass
	Game.dealt(amount)                         # DPS Meter
	Game.popup.emit(global_position + Vector2(0, -body().y - 4), str(int(amount)), Color(1, 0.85, 0.3))
	world.dust.puff(global_position, Vector2(0, -6), Color(0.9, 0.95, 1.0), 4)
	match ai:
		"eel":
			if state == "cruise":
				state = "hunt"
				_atk_cd = 0.0
				_chase = 0.0
				_bit = false
		"marlin":
			pass                                        # never turns: it's already gone past
		"hunter", "cruiser", "grouper", "frilled":
			anger = 30.0
			_atk_cd = 0.0
			if state == "cruise":
				state = "hunt"
				_chase = 0.0
		"ambusher":
			if state == "cruise":
				_atk_cd = 0.0
		"squid":
			if state != "flee":
				if _ink_cd <= 0.0:
					_squirt(player.global_position - global_position)
				else:
					state = "flee"
					_timer = _f("flee_time", 2.5)
		"ghost":
			if state in ["cruise", "hover"]:            # struck: it vanishes back, then returns
				state = "retreat"
				_timer = 0.5
				_set_heading(-(from - global_position).normalized())
				speed = _f("burst", 125.0)
		"shoal":
			_alert_shoal()
	if hp <= 0.0:
		_release()
		world.creature_died(self)
		return true
	return false
