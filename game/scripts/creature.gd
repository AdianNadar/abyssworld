extends Node2D
## Data-driven sea creature (stats from assets/creatures/creatures.json).
##
## disposition:
##   friendly  never attacks; flees from the player when hurt
##   passive   ignores the player until attacked, then turns aggressive for a while
##   hostile   aggressive whenever the player is inside aggro_range
## Aggressive creatures chase, and lunge when inside attack_range. They give up when the
## player gets beyond leash range (aggro_range * 2.5) or the anger timer runs out.
##
## ai (fauna.json) adds special behaviours on top:
##   traverse     dolphins: cross the world in one direction with their pod, then leave
##   cruise       sunfish / sea bass: slow drifting in a depth band, rarely turning
##   bottom       dogfish: hugs the seabed stirring sand, buries itself, bursts out in a cloud
##   crawler      crabs: walk the floor, pause by rubble, scuttle away from the player
##   nester       lumpsuckers: lay eggs on a kelp frond, roam off and keep coming back
##   territorial  rockfish: guard a rock, sting on contact, defend when hit but never roam far
##   ambush       stonefish: motionless rock-camouflage, savage sting on contact, darts once if hit
##   perch        blennies: sit on rock tops, hop in short bursts, hide in crevices and peek out
##   drift        big sea stars: drift through open water, slowly turning, arms rippling
##   cling        starfish: cling to rock (any side), let go and drift off now and then to find a new
##                spot, and let go the moment you come within `shy` px
##   anchor       sea anemones: rooted to the floor, tentacles waving through the frames
##   hide         leafy seadragon: drifts among the kelp; comes too close and it slips off to hide
##                deeper in the kelp, dimmed like a drifting frond
##   latch        cookie cutter: darts at you and latches on (immune while stuck) for latch_time s,
##                giving you Sucked (-20% damage), then dies and falls off
## cruise + anger (bat ray): cruises like a sunfish, but once hit it chases like any passive fish.
## relentless (midnight snapper): never gives up a chase until you're far, far away.
## true_form (sunfish): at noon (Game.is_noon) it turns into a true sunfish: the true_form sheet,
## glowing, immune to everything; touching it sends out a fast wave (true_damage).
##   crawler + temper (crabs):  skittish (default)  patrol  aggressive  still  hider  hermit  territorial
## Anything with contact_damage hurts on touch. Fleeing picks a clear escape heading (never
## into the seabed); `tilt` pitches big swimmers along their velocity.

enum State { WANDER, CHASE, LUNGE, FLEE }

var def: Dictionary
var world: Node2D
var player: Node2D
var hp := 10.0
var state := State.WANDER
var vel := Vector2.ZERO
var home := Vector2.ZERO
var anger := 0.0            # seconds of aggression left (passive creatures)
var _wander_to := Vector2.ZERO
var _t := 0.0
var _atk_cd := 0.0
var _lunge_t := 0.0
var _shell_on := false              # sea turtle: hiding in its shell
var _play := ""                      # dolphins (Living Ocean part 15): "" / curious / bat / circle
var _play_t := 0.0
var _play_cd := 4.0
var _play_k := 0.0                   # orbit angle
var _play_r := 40.0
var _play_spin := 1.0
var _play_tgt: Node2D = null
var _bat_cool := 0.0
var _shy := 0.0                      # hit: no more play for a while
var _hurt_flash := 0.0
var _hp_show := 0.0
var _rng := RandomNumberGenerator.new()
var sprite: Sprite2D
var glow: Sprite2D
var ai := ""
var travel_dir := 0.0        # traverse: +1 east / -1 west
var _buried := false
var _bury_t := 0.0
var _pause := 0.0
var _guard_t := 0.0                 # guard (garibaldi): dart / cooldown timer
var _guard_tgt: Node2D = null       # what it is darting at
var _nest: Node2D           # nester: the egg clutch (child of a kelp segment)
var _returning := false
var _stuck_t := 0.0
var _anim := 0.0
var _stuck_from := Vector2.ZERO
var temper := ""
var _trav_t := 0.0              # dolphins: stuck check
var _trav_x := 0.0
var _leaving := false
var _float := 0.0               # ghost lice: seconds left drifting off the ground
var _pose := -1             # forced frame (claws raised, in shell, perched)
var _dim := 1.0             # <1 while hiding in a crevice
var _mode := 0              # perch: 0 perched, 1 hopping, 2 hidden.  crab: rush / hide phases
var _timer := 0.0
var _to_hide := false
var _surge := 0.0
var _spin := 0.0
var _cling := false          # cling (starfish): stuck to a rock
var _cling_at := Vector2.ZERO  # the rock point it holds
var _seek := Vector2.INF     # cling: the rock spot it is drifting to
var _want_dir := 0.0   # sea star: surface normal it's stuck to
var _latch_off := Vector2.ZERO  # cookie cutter: where it hangs on the player
var _snap_t := 0.0              # giant sea bass: showing its snap
var mother: Node2D = null       # calves (dolphins, belugas): the adult they stay tucked in beside
var _fade := 1.0                # fading out: cookie cutter falling off, dolphins leaving
var _true := false              # sunfish: in its true (noon) form
var _true_tex: Texture2D
var _true_glow: Texture2D
var _sun_light: PointLight2D
var _base_tex: Texture2D        # its own look (def `looks`: size + bites); the true form swaps it out
var _body_k := 1.0              # size of its look (def `looks` k): scales `body`
var _corona_tex: Texture2D      # true sunfish: the rotating sun rays drawn behind / over it
var _corona: Sprite2D
var _wave := -1.0               # true sunfish: radius of its expanding wave (px), -1 = none
var _wave_hit := false
var _wave_cd := 0.0


func setup(w: Node2D, d: Dictionary, pos: Vector2, seed_: int) -> void:
	world = w
	player = w.player
	def = d
	_rng.seed = seed_
	hp = float(d.hp)
	position = pos
	home = pos
	_wander_to = pos
	sprite = Sprite2D.new()
	sprite.texture = d.tex
	if d.has("skins"):                                    # look variants: one per animal
		var sk: Array = d.skins
		var path := "res://" + str(sk[_rng.randi() % sk.size()])
		if ResourceLoader.exists(path):
			sprite.texture = load(path)
	var look := {}
	if d.has("looks"):                                    # weighted looks (sunfish: size x bites), one per animal
		var tot := 0.0
		for l in d.looks:
			tot += float(l.w)
		var roll := _rng.randf() * tot
		for l in d.looks:
			roll -= float(l.w)
			if roll <= 0.0:
				look = l
				break
		if look.is_empty():
			look = d.looks[0]
		if ResourceLoader.exists("res://" + str(look.file)):
			sprite.texture = load("res://" + str(look.file))
		_body_k = float(look.get("k", 1.0))
	_base_tex = sprite.texture
	sprite.hframes = int(d.frames)
	add_child(sprite)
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
		l.texture_scale = 0.4
		l.energy = 0.9
		l.color = Color(str(d.glow_light)) if d.has("glow_light") else Color(0.5, 1.0, 0.9)
		add_child(l)
	add_to_group("creatures")
	ai = str(d.get("ai", ""))
	temper = str(d.get("temper", ""))
	if d.get("ground", false) and ai != "star":
		var fy := _floor_y(position.x, position.y - 4.0)
		if fy - position.y < 40.0:
			position.y = fy - _half().y
			home = position
	match ai:
		"drift":
			_spin = _rng.randf_range(-0.35, 0.35)
			sprite.rotation = _rng.randf() * TAU
		"cling":
			_spin = _rng.randf_range(-0.35, 0.35)
			sprite.rotation = _rng.randf() * TAU
			var spot := _rock_spot(20.0)
			if spot != Vector2.INF:
				position = spot
				_grab()
		"perch":
			_timer = _rng.randf_range(1.0, 4.0)
		"traverse":
			travel_dir = 1.0 if _rng.randf() < 0.5 else -1.0
		"cruise":
			vel = Vector2((1.0 if _rng.randf() < 0.5 else -1.0) * float(d.speed), 0)
		"bottom":
			_bury_t = _rng.randf_range(8.0, 16.0)
		"nester":
			_make_nest()
	if d.has("true_form"):
		var tf := str(look.get("true", d.true_form))
		_true_tex = load("res://" + tf)
		var cp := "res://" + str(look.get("corona", d.get("corona", "")))
		if d.has("corona") and ResourceLoader.exists(cp):
			_corona_tex = load(cp)
		var gp := "res://" + tf.replace(".png", "_glow.png")
		if ResourceLoader.exists(gp):
			_true_glow = load(gp)


## Sunfish <-> true sunfish (noon): a full reskin at once, glowing like a little sun.
func _set_true(on: bool) -> void:
	_true = on
	sprite.texture = _true_tex if on else _base_tex       # bitten sunfish are whole while they shine
	if on:
		if _corona_tex and _corona == null:
			_corona = Sprite2D.new()
			_corona.texture = _corona_tex
			_corona.hframes = int(def.get("corona_frames", 8))
			var cm := CanvasItemMaterial.new()
			cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			cm.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
			_corona.material = cm
			add_child(_corona)
			move_child(_corona, 0)
			if world.get("amb"):
				world.amb.ring(global_position, 30.0 * _body_k)
		if _true_glow and glow == null:
			glow = Sprite2D.new()
			glow.texture = _true_glow
			glow.hframes = int(def.frames)
			var m := CanvasItemMaterial.new()
			m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
			glow.material = m
			add_child(glow)
		_sun_light = PointLight2D.new()
		_sun_light.texture = world._light_tex
		_sun_light.texture_scale = 1.4 * _body_k + 0.6
		_sun_light.energy = 1.6
		_sun_light.color = Color(1.0, 0.82, 0.4)
		add_child(_sun_light)
		world.dust.puff(global_position, Vector2(0, -6), Color(1.0, 0.9, 0.5), 14)
	else:
		if glow and not def.has("glow_tex"):
			glow.queue_free()
			glow = null
		if _sun_light:
			_sun_light.queue_free()
			_sun_light = null
		if _corona:
			_corona.queue_free()
			_corona = null


## True sunfish: touched -> a fast wave rings out in every direction; it hits you once.
func _tick_true(delta: float, dist: float) -> void:
	_wave_cd -= delta
	if _wave < 0.0 and _wave_cd <= 0.0 and dist < _half().x + 6.0:
		_wave = 0.0
		_wave_hit = false
		_wave_cd = 2.5
	if _wave >= 0.0:
		_wave += 320.0 * delta
		if not _wave_hit and _wave >= dist:
			_wave_hit = true
			world.hurt_player(float(def.get("true_damage", 600)), global_position, self)
		if _wave > float(def.get("true_wave", 150)):
			_wave = -1.0
	if _sun_light:
		_sun_light.energy = 1.4 + 0.4 * sin(_t * 4.0) + (1.5 if _wave >= 0.0 else 0.0)
	if _corona:                                              # the rays turn and breathe
		_corona.frame = int(_t * 6.0) % _corona.hframes
		_corona.modulate.a = (0.8 + 0.2 * sin(_t * 3.0) + (0.25 if _wave >= 0.0 else 0.0)) * _fade


func _make_nest() -> void:
	var best: Node2D = null
	var bd := 1e9
	for k in world.kelps:
		if is_instance_valid(k):
			var dd: float = (k.global_position - position).length()
			if dd < bd:
				bd = dd
				best = k
	if best == null:
		return
	var seg: Node2D = best.anchor(_rng.randf_range(0.2, 0.45))
	if seg == null:
		return
	_nest = Sprite2D.new()
	_nest.texture = load("res://assets/creatures/lump_eggs.png")
	_nest.position = Vector2(_rng.randf_range(-2, 2), -2)
	seg.add_child(_nest)
	home = _nest.global_position + Vector2(6, 0)
	position = home


func aggressive() -> bool:
	return def.disposition == "hostile" or anger > 0.0 or _lured() or has_meta("hunting")


## Hunting (eco_hunt.gd points `player` at a mark on the prey): chase it with the usual chase / lunge.
func hunt_start() -> void:
	if not ai in ["cruise", "traverse", "crawler", "ambush"]:   # ambushers keep still until it's in lunge range
		state = State.CHASE


func hunt_end() -> void:
	if state in [State.CHASE, State.LUNGE]:
		state = State.WANDER
		home = position


## Hunted (eco_hunt.gd made the predator its `player`): bolt now, from it.
func eco_flee() -> void:
	if not ai in ["crawler", "cling", "anchor", "traverse", "cruise", "hover", "moray", "nester", "hide", "ambush", "territorial", "bottom"]:
		state = State.FLEE
		_t = 0.0
		var cv: Vector2 = world.cover_near(position, 10) if int(def.get("eco_size", 9)) <= 3 else Vector2.INF
		if cv != Vector2.INF:
			set_meta("cover_to", cv)                       # darts for cover and hides there


## Evil Pearl held: even passive / friendly creatures come for you (ambient travellers excepted).
func _lured() -> bool:
	return Game.lured() and not ai in ["traverse", "school"]


func _process(delta: float) -> void:
	_t += delta
	_atk_cd -= delta
	anger = maxf(0.0, anger - delta)
	_hurt_flash = maxf(0.0, _hurt_flash - delta)
	_hp_show = maxf(0.0, _hp_show - delta)
	if not is_instance_valid(player):
		player = world.player                           # what it chased / fled from was freed
	var to_p := player.global_position - global_position
	var dist := to_p.length()
	var speed: float = float(def.speed)
	var aggro: float = float(def.get("aggro_range", 0.0))
	if _lured():
		aggro = maxf(aggro, 56.0)
	aggro *= Game.lure_k() * float(world.decoy_k(self))
	if has_meta("hunting"):                                  # after prey: its own search radius, whatever you wear
		aggro = maxf(float(def.get("aggro_range", 80.0)), float(def.get("eats", {}).get("r", 140.0)))
	if _true_tex != null:
		if Game.is_noon() != _true:
			_set_true(Game.is_noon())
		if _true or _wave >= 0.0:
			_tick_true(delta, dist)
	_check_stuck(delta)
	if def.has("contact_damage") and not ai in ["crawler", "territorial", "ambush"] \
			and dist < _half().x + 5.0 and _atk_cd <= 0.0:
		world.hurt_player(float(def.contact_damage), global_position, self)        # venom / spines on touch
		_atk_cd = 0.9
	_snap_t -= delta
	if def.has("snap_damage") and dist < _half().x + float(def.get("snap_range", 4.0)) and _atk_cd <= 0.0:
		world.hurt_player(float(def.snap_damage), global_position, self)   # snaps when you're right up against it (no chase)
		_atk_cd = float(def.get("snap_cd", 1.5))
		_snap_t = 0.3
	if ai == "anchor":                                       # rooted (sea anemones): only sways
		vel = Vector2.ZERO
		_animate()
		return
	var lure_chase := _lured() and (dist < aggro or state in [State.CHASE, State.LUNGE])
	if ai != "" and ai != "school" and not lure_chase and _special(delta, to_p, dist, speed):
		_move(delta)
		_animate()
		return

	match state:
		State.WANDER:
			if aggressive() and dist < aggro and (def.disposition != "friendly" or _lured()):
				state = State.CHASE
			elif _pause > 0.0:                               # hovering a moment (small fish at a stop)
				_pause -= delta
				_steer(Vector2(sin(_t * 1.3) * 2.0, cos(_t * 0.9) * 1.5), delta, 30.0)
			elif position.distance_to(_wander_to) < 6.0 or _rng.randf() < delta * 0.2:
				var arrived := position.distance_to(_wander_to) < 6.0
				_wander_to = _wander_pick()
				if arrived and _small_fish() and _rng.randf() < 0.45:
					_pause = _rng.randf_range(0.8, 2.6)
			else:                                            # cruising speed drifts gently
				var k := 0.35 * (0.8 + 0.35 * sin(_t * 0.6 + home.x * 0.07))
				_steer(_way(_wander_to) * speed * k + _spread(0.6), delta, 60.0)
		State.CHASE:
			if not aggressive() or dist > aggro * (6.0 if def.get("relentless", false) else 2.5):
				state = State.WANDER
				home = position
			elif dist < float(def.get("attack_range", 8)) + 10.0 and _atk_cd <= 0.0:
				state = State.LUNGE
				_lunge_t = 0.35
				vel = to_p.normalized() * speed * 2.4
			else:
				_steer(_way(player.global_position) * speed + _spread(1.0), delta, 140.0)
		State.LUNGE:
			_lunge_t -= delta
			vel = vel.move_toward(Vector2.ZERO, 120.0 * delta)
			if dist < float(def.get("attack_range", 8)) and world.ray_first_solid(global_position, player.global_position) == null:
				world.hurt_player(float(def.get("damage", 4)), global_position, self)
				_atk_cd = float(def.get("attack_cooldown", 1.2))
				vel = -to_p.normalized() * speed * 0.8
				state = State.CHASE
			elif _lunge_t <= 0.0:
				_atk_cd = float(def.get("attack_cooldown", 1.2)) * 0.5
				state = State.CHASE
		State.FLEE:
			if has_meta("cover_to"):                         # hunted: straight for the nook / coral / grass
				var cv: Vector2 = get_meta("cover_to")
				if position.distance_to(cv) < 7.0:
					world.hide_in_cover(self)
				elif _t > 6.0:
					remove_meta("cover_to")
				else:
					_steer(_way(cv) * speed * 1.7, delta, 260.0)
			else:
				if dist > 110.0 or _t > 4.0:
					state = State.WANDER
					home = position
				_steer(_flee_dir(-to_p) * speed * 1.3, delta, 200.0)
	_move(delta)
	_animate()


## Special behaviours. Return true when handled (skips the generic state machine).
func _special(delta: float, to_p: Vector2, dist: float, speed: float) -> bool:
	if mother != null and not _shell_on and _follow_mother(delta, speed):   # shut in its shell: it sinks like any turtle
		return true
	match ai:
		"traverse":
			# dolphins: porpoising path with changing depth, speed surges, a quick spooked dash
			var boost := 1.0
			if state == State.FLEE:
				boost = 1.9
				if _t > 2.5:
					state = State.WANDER
			_surge -= delta
			if _surge < -_rng.randf_range(2.5, 5.0):
				_surge = _rng.randf_range(0.8, 1.4)
			if _surge > 0.0:
				boost *= 1.5
			# the lane: the nearest open band of water in the columns ahead (over or under
			# rocks, masts and wrecks), so the pod flows round tall things instead of ramming them
			if state != State.FLEE and not _leaving and not has_meta("hunting"):
				_shy -= delta
				_play_cd -= delta
				if _play == "" and _play_cd <= 0.0:
					_play_cd = _rng.randf_range(3.0, 7.0)
					_pick_play()
				if _play != "" and _dolphin_play(delta, speed):
					return true
			elif _play != "":
				_end_play()
			var lane: float = world.dolphin_lane(position.x + travel_dir * 48.0, home.y)
			home.y = move_toward(home.y, lane, 90.0 * delta)
			var bob := sin(_t * 1.7 + home.x * 0.1) * (6.0 + 4.0 * sin(_t * 0.37 + home.x))
			var want := Vector2(travel_dir * speed * boost, clampf((home.y + bob - position.y) * 2.2, -55.0, 55.0))
			if has_meta("hunting"):                       # a dolphin peels off through a school after a fish
				want = _way(player.global_position) * speed * 1.7
				if dist < _half().x + 5.0:
					world.hurt_player(0.0, global_position, self)
			_steer(want, delta, 110.0)
			_trav_t += delta                              # truly stuck for 2.5 s: the pod gives up and leaves
			if _trav_t > 2.5:
				if absf(position.x - _trav_x) < 12.0:
					_leaving = true
				_trav_t = 0.0
				_trav_x = position.x
			var rng_x: Vector2 = world.dolphin_range()
			if not has_meta("pelagic") and (position.x < rng_x.x - 8.0 or position.x > rng_x.y + 8.0 or world.zone_at(position).begins_with("wrecks")):
				_leaving = true                           # out of the open waters they roam (never the Wrecks): they move on
			if _leaving:                                  # (through _fade: the sprite's colour is set each frame)
				_fade -= delta * 1.2
				if _fade <= 0.05:
					queue_free()
			return true
		"latch":
			return _latch(delta, to_p, dist, speed)
		"guard":
			return _guard(delta, speed)
		"hide":
			return _hide(delta, to_p, dist, speed)
		"cruise":
			if has_meta("hunting") and not _shell_on:   # sunfish: drifts up to a jelly and gulps it
				_steer(_way(player.global_position) * speed * 1.5, delta, maxf(8.0, speed))
				if dist < _half().x * 0.8 + 4.0:
					world.hurt_player(0.0, global_position, self)
				return true
			if anger > 0.0 and def.disposition != "friendly":
				return false                            # bat ray: hit it and it hunts you like any fish
			if _shell_on:                               # sea turtle: shut in its shell, sinking
				_pose = int(def.get("shell_frame", 0))
				vel.x = move_toward(vel.x, 0.0, 30.0 * delta)
				vel.y = minf(vel.y + 60.0 * delta, 40.0)
				if dist > float(def.get("shell_until", 80.0)):
					_shell_on = false                   # you've gone: out it comes
					_pose = -1
					state = State.WANDER
					home.y = position.y - 24.0
					vel = Vector2((1.0 if to_p.x < 0.0 else -1.0) * speed, -6.0)
				return true
			if state == State.FLEE:
				var bolt := float(def.get("flee", 2.5))
				_steer(_flee_dir(-to_p) * speed * bolt, delta, speed * bolt * 2.0)
				home.y = position.y
				if _t > 5.0:
					state = State.WANDER
				return true
			var dir := signf(vel.x) if absf(vel.x) > 0.5 else 1.0
			if _rng.randf() < delta * 0.02:
				dir = -dir
			var band: Vector2 = world.layer_band(def, position.x, position.y) if mother == null else Vector2.INF
			if band != Vector2.INF:
				home.y = clampf(home.y, band.x, band.y)   # cruise inside its height layer
			var big := int(def.get("eco_size", 2)) >= 4      # turtles / giants: long slow arcs, easing speed
			var want_y := home.y + (sin(_t * 0.17 + home.x * 0.01) * 22.0 if big else sin(_t * 0.3) * 10.0)
			var sp := speed * ((0.85 + 0.2 * sin(_t * 0.23 + home.x * 0.03)) if big else 1.0)
			_steer(Vector2(dir * sp, clampf(want_y - position.y, -6.0, 6.0) if big else clampf(want_y - position.y, -4.0, 4.0)), delta, maxf(6.0, speed * 0.5))
			return true
		"bottom":
			return _bottom(delta, to_p, dist, speed)
		"crawler":
			return _crawl(delta, to_p, dist, speed)
		"ambush":
			vel.x = move_toward(vel.x, 0.0, 80.0 * delta)
			vel.y = minf(vel.y + 120.0 * delta, 80.0)          # rests on the bottom like a rock
			if dist < _half().x + 6.0 and _atk_cd <= 0.0:
				world.hurt_player(float(def.contact_damage), global_position, self)
				if def.has("venom"):
					Game.add_buff("venom", float(def.venom))
				_atk_cd = 1.0
			elif def.has("lunge") and _atk_cd <= 0.0 and dist < float(def.lunge) * (1.0 if has_meta("hunting") else Game.lure_k() * float(world.decoy_k(self))) and to_p.y < 12.0:
				vel = to_p.normalized() * float(def.get("lunge_speed", 150.0))   # bursts off the bottom at you
				_atk_cd = float(def.get("lunge_cd", 2.4))
				_lunge_t = 0.35
				world.dust.puff(global_position + Vector2(0, 3), Vector2(0, -6), Color(0.75, 0.7, 0.6), 4)
			if _lunge_t > 0.0:
				_lunge_t -= delta
				vel.y -= 120.0 * delta                           # carried off the bottom while it lunges
				if dist < _half().x + 8.0:
					world.hurt_player(float(def.get("lunge_damage", def.contact_damage)), global_position, self)
					if def.has("venom"):
						Game.add_buff("venom", float(def.venom))
					_lunge_t = 0.0
			if state == State.CHASE:                            # hit: one quick dart, then settle again
				state = State.WANDER
				anger = 0.0
				vel = _flee_dir(-to_p) * speed * 2.2
			return true
		"perch":
			return _perch_ai(delta, to_p, dist, speed)
		"cling":
			return _cling_ai(delta, to_p, dist, speed)
		"drift":
			if position.distance_to(_wander_to) < 6.0 or _rng.randf() < delta * 0.12:
				_wander_to = _free_target(position, 70.0, 40.0)
			var want := (_wander_to - position).limit_length(1.0) * speed
			want.y += sin(_t * 0.4 + home.x) * 3.0           # gentle rise and sink
			_steer(want, delta, 8.0)
			sprite.rotation += _spin * delta * (1.0 + vel.length() * 0.05)
			return true
		"hover":
			# seahorses: upright, bobbing in place near their coral, drifting a little now and then
			# (def roam [x, y] widens the patch: Dark Goliath babies circle their nest's eggs)
			if state == State.FLEE:
				return false
			if position.distance_to(_wander_to) < 3.0 or _rng.randf() < delta * 0.15:
				var roam: Array = def.get("roam", [16.0, 10.0])     # dark grouper babies roam round their eggs
				_wander_to = _free_target(home, float(roam[0]), float(roam[1]))
			var want := (_wander_to - position).limit_length(1.0) * speed
			want.y += sin(_t * 1.6 + home.x) * 2.5
			_steer(want, delta, 10.0)
			return true
		"nester":
			if state == State.FLEE:
				return false
			if not is_instance_valid(_nest):
				ai = ""
				return false
			home = _nest.global_position + Vector2(6, 0)
			if _returning:
				_steer((home - position).limit_length(1.0) * speed, delta, 50.0)
				if position.distance_to(home) < 5.0:
					_pause = _rng.randf_range(1.5, 3.5)      # guard the eggs a while
					_returning = false
			elif _pause > 0.0:
				_pause -= delta
				_steer((home - position) * 2.0, delta, 40.0)
				if _pause <= 0.0:
					_wander_to = _free_target(home, 70.0, 30.0)
			else:
				_steer(_way(_wander_to) * speed * 0.5, delta, 40.0)
				if position.distance_to(_wander_to) < 6.0 or _rng.randf() < delta * 0.1:
					_returning = true
			return true
		"territorial":
			var half := _half()
			if dist < half.x + 6.0 and _atk_cd <= 0.0:
				world.hurt_player(float(def.get("contact_damage", 6)), global_position, self)   # spines
				_atk_cd = 0.8
			var away := position.distance_to(home)
			if aggressive() and (away > 72.0 or dist > 90.0):
				anger = 0.0               # never chases far from its rock
			if aggressive():
				return false              # generic chase / lunge while defending
			state = State.WANDER
			if position.distance_to(_wander_to) < 3.0 or _rng.randf() < delta * 0.3:
				_wander_to = home + Vector2(_rng.randf_range(-14, 14), _rng.randf_range(-6, 3))
			_steer((_wander_to - position).normalized() * speed * 0.2, delta, 40.0)
			return true
	return false


## Garibaldi: keeps to its crevice (home); anything that comes within guard_r of it - you or
## another creature - gets a dart and a shove (no damage), then it swims straight back.
func _guard(delta: float, speed: float) -> bool:
	_guard_t -= delta
	var gr := float(def.get("guard_r", 40.0))
	if _guard_tgt != null and not is_instance_valid(_guard_tgt):
		_guard_tgt = null
	if _guard_tgt != null:                                   # darting
		var tp: Vector2 = _guard_tgt.global_position
		_steer(_way(tp) * float(def.get("dart", 120.0)), delta, 600.0)
		var reach := _half().x + 6.0 + (float(_guard_tgt.hit_radius()) * 0.5 if _guard_tgt.has_method("hit_radius") else 4.0)
		if global_position.distance_to(tp) < reach or _guard_t <= 0.0 or tp.distance_to(home) > gr * 2.2:
			if global_position.distance_to(tp) < reach:     # the shove
				var d := (tp - global_position).normalized()
				if _guard_tgt == world.player:
					world.player.velocity += d * 110.0
				elif "vel" in _guard_tgt:
					_guard_tgt.vel += d * 80.0
				world.dust.puff(tp, Vector2.ZERO, Color(1.0, 0.6, 0.2), 3)
			_guard_tgt = null
			_guard_t = _rng.randf_range(1.0, 1.8)             # back home before the next one
		return true
	if _guard_t <= 0.0:                                      # anyone too close to its crevice?
		_guard_t = 0.3
		var best: Node2D = null
		var bd := gr
		if global_position.distance_to(world.player.global_position) < gr and world.line_open(global_position, world.player.global_position):
			best = world.player
			bd = global_position.distance_to(world.player.global_position)
		for o in Game.live_creatures():
			if o == self or not is_instance_valid(o) or o.has_meta("pelagic") or o.has_meta("leaving"):
				continue
			var od: float = global_position.distance_to(o.global_position)
			if od < bd and o.global_position.distance_to(home) < gr:
				bd = od
				best = o
		if best != null:
			_guard_tgt = best
			_guard_t = 0.7
			return true
	if position.distance_to(_wander_to) < 3.0 or _rng.randf() < delta * 0.4:
		_wander_to = home + Vector2(_rng.randf_range(-10, 10), _rng.randf_range(-6, 4))
	_steer(_way(_wander_to) * speed * 0.35, delta, 50.0)
	return true


## Cookie cutter: chase, latch on, hang there for latch_time s (Sucked), then die and drop off.
## _mode 0 hunting, 1 latched (immune, out of the creatures group), 2 dead and falling.
func _latch(delta: float, to_p: Vector2, dist: float, speed: float) -> bool:
	match _mode:
		1:
			_timer -= delta
			_pose = int(def.get("latch_frame", 2))
			position = player.global_position + _latch_off
			vel = Vector2.ZERO
			sprite.flip_h = _latch_off.x > 0.0
			sprite.rotation = (-_latch_off).angle() + (PI if sprite.flip_h else 0.0)
			if not Game.buffs.has("sucked") or float(Game.buffs.sucked.t) < _timer:
				Game.add_buff("sucked", _timer)
			if _timer <= 0.0:
				_mode = 2
				_timer = 1.6
				vel = Vector2(-signf(_latch_off.x) * 10.0, 4.0)
				world.dust.puff(global_position, Vector2(0, 4), Color(0.6, 0.5, 0.45), 4)
			return true
		2:
			_timer -= delta
			_pose = int(def.get("latch_frame", 2))
			vel.y = minf(vel.y + 30.0 * delta, 24.0)
			sprite.rotation += delta * 2.0
			_fade = clampf(_timer / 1.6, 0.0, 1.0)
			position += vel * delta
			if _timer <= 0.0:
				world._release(self)
			return true
	_pose = -1
	sprite.rotation = 0.0
	var aggro := float(def.get("aggro_range", 100.0)) * Game.lure_k() * float(world.decoy_k(self))
	if dist < aggro:
		_steer(_way(player.global_position) * speed * 1.4, delta, 220.0)
		if dist < _half().x + 7.0:
			_mode = 1
			_timer = float(def.get("latch_time", 10.0))
			_latch_off = (-to_p).limit_length(1.0) * Vector2(5.0, 8.0)
			remove_from_group("creatures")
			Game.add_buff("sucked", _timer)
			Game.popup.emit(player.global_position + Vector2(0, -16), "Latched on!", Color(1.0, 0.5, 0.5))
			world.dust.puff(global_position, Vector2(0, -4), Color(0.7, 0.3, 0.3), 5)
	else:
		if position.distance_to(_wander_to) < 6.0 or _rng.randf() < delta * 0.3:
			_wander_to = _free_target(home, 70.0, 30.0)
		_steer(_way(_wander_to) * speed * 0.4, delta, 80.0)
	return true


## Leafy seadragon: drifts and bobs by the kelp; you come within 60 px and it slips away to the
## kelp furthest from you nearby and hides there, dimmed like a frond.
func _hide(delta: float, to_p: Vector2, dist: float, speed: float) -> bool:
	_timer -= delta
	if dist < 60.0 and _mode != 1:
		_mode = 1
		_timer = 4.0
		var best := home
		var bd := -1.0
		for k in world.kelps:
			if not is_instance_valid(k):
				continue
			var kp: Vector2 = k.global_position + Vector2(0, -_rng.randf_range(16, 60))
			var dd: float = kp.distance_to(position)
			if dd > 160.0 or not world.box_free(kp, _half()):
				continue
			var score: float = kp.distance_to(player.global_position)
			if score > bd:
				bd = score
				best = kp
		home = best
		_wander_to = best
	if _mode == 1:
		_steer((_wander_to - position).limit_length(1.0) * speed * 3.0, delta, 60.0)
		_dim = move_toward(_dim, 0.7, delta)
		if position.distance_to(_wander_to) < 6.0 and _timer <= 0.0 and dist > 70.0:
			_mode = 0
	else:
		_dim = move_toward(_dim, 1.0, delta * 0.5)
		if position.distance_to(_wander_to) < 4.0 or _rng.randf() < delta * 0.12:
			_wander_to = _free_target(home, 18.0, 14.0)
		var want := (_wander_to - position).limit_length(1.0) * speed * 0.5
		want.y += sin(_t * 1.3 + home.x) * 2.0
		_steer(want, delta, 10.0)
	return true


## Every 1.5 s: if it meant to move but barely did, it's wedged against terrain.
## Pick a fresh reachable target (or turn around) and give it a kick out of the corner.
func _check_stuck(delta: float) -> void:
	_stuck_t += delta
	if _stuck_t < 1.5:
		return
	var moved := position.distance_to(_stuck_from)
	_stuck_t = 0.0
	_stuck_from = position
	if _buried or _pause > 0.0 or moved > 4.0:
		return
	if ai in ["ambush", "perch"] or (ai == "territorial" and not aggressive()) or (ai == "cling" and _cling):
		return
	if ai == "crawler" and (temper == "still" or _mode == 2 or _pose >= 0):
		return
	if ai == "nester" and position.distance_to(home) < 8.0:
		return
	match ai:
		"cruise":
			vel = Vector2(-signf(vel.x if vel.x != 0.0 else 1.0) * float(def.speed), -4.0)
			home.y = position.y - 8.0
		"crawler":
			_wander_to.x = position.x + (40.0 if _rng.randf() < 0.5 else -40.0)
			vel.x = signf(_wander_to.x - position.x) * float(def.speed)
		"traverse":
			vel.y = -30.0
		_:
			_wander_to = _free_target(home, 60.0, 30.0)
			vel = (_wander_to - position).normalized() * float(def.speed) * 0.6
			_returning = false


## Calves: swim tucked in just behind and below their mother (her slipstream), matching her
## pace; once she is gone they carry on with their own ai (traverse calves keep going).
func _follow_mother(delta: float, speed: float) -> bool:
	if not is_instance_valid(mother) or mother.is_queued_for_deletion():
		mother = null
		return false
	if state == State.FLEE:
		return false
	var mv: Vector2 = mother.get("vel") if mother.get("vel") != null else Vector2.ZERO
	var side := signf(mv.x) if absf(mv.x) > 1.0 else (-1.0 if mother.sprite.flip_h else 1.0)
	var fo: Array = def.get("follow_off", [10, 7])           # turtle babies: tucked in by the flippers
	var spot := mother.position + Vector2(-side * float(fo[0]), float(fo[1]) + sin(_t * 1.3) * 1.5)
	var off := spot - position
	var want := mv + off * 2.5
	if want.length() > speed * 2.2:
		want = want.normalized() * speed * 2.2
	_steer(want, delta, maxf(60.0, speed * 3.0))
	if ai == "traverse" and mother.get("_leaving"):
		_leaving = true
	if _leaving:
		_fade -= delta * 1.2
		if _fade <= 0.05:
			queue_free()
	return true


## Starfish: hold a rock; let go when you come close (shy) or when it feels like moving; drift a
## while (spinning slowly, away from you), then pick a rock spot nearby and drift onto it.
func _cling_ai(delta: float, to_p: Vector2, dist: float, speed: float) -> bool:
	var shy := float(def.get("shy", 52.0)) * Game.lure_k()
	_timer -= delta
	if _cling:
		vel = Vector2.ZERO
		if not world.point_solid(_cling_at):
			_let_go(Vector2(0, -1))                   # its rock is gone
		elif dist < shy or state == State.FLEE:
			_let_go(-to_p)
		elif _timer <= 0.0:
			_let_go(position - _cling_at)            # off to somewhere new
		return true
	if state == State.FLEE and _t > 4.0:
		state = State.WANDER
	var away := dist < shy * 1.4
	if away:
		_seek = Vector2.INF
		_steer(_flee_dir(-to_p) * speed * 1.4, delta, 30.0)
	elif _timer <= 0.0 and _seek == Vector2.INF and _rng.randf() < delta * 2.0:
		_seek = _rock_spot(56.0)
		if _seek == Vector2.INF:
			_timer = 1.0
	if not away and _seek != Vector2.INF:
		var to_s := _seek - position
		if to_s.length() < 2.0:
			position = _seek
			_grab()
			return true
		_steer(to_s.limit_length(1.0) * speed, delta, 12.0)
		if _rng.randf() < delta * 0.2 and not world.box_free(_seek, _half()):
			_seek = Vector2.INF                       # somebody built there
	elif not away:
		if position.distance_to(_wander_to) < 6.0 or _rng.randf() < delta * 0.12:
			_wander_to = _free_target(position, 60.0, 30.0)
		var want := (_wander_to - position).limit_length(1.0) * speed
		want.y += sin(_t * 0.4 + home.x) * 3.0
		_steer(want, delta, 8.0)
	sprite.rotation += _spin * delta * (1.0 + vel.length() * 0.05)
	return true


func _grab() -> void:
	_cling = true
	_seek = Vector2.INF
	vel = Vector2.ZERO
	_timer = _rng.randf_range(15.0, 45.0)
	var best := Vector2.INF
	for i in 12:
		var d := Vector2.RIGHT.rotated(i * TAU / 12.0)
		var p := position + d * (_half().x + 2.0)
		if world.point_solid(p) and (best == Vector2.INF or p.distance_to(position) < best.distance_to(position)):
			best = p
	_cling_at = best if best != Vector2.INF else position + Vector2(0, _half().y + 2.0)


func _let_go(push: Vector2) -> void:
	_cling = false
	_seek = Vector2.INF
	_timer = _rng.randf_range(5.0, 12.0)
	vel = push.normalized() * float(def.speed) * 2.0 if push.length() > 0.1 else Vector2(0, -float(def.speed))
	_wander_to = _free_target(position, 60.0, 30.0)


## The nearest open spot within `reach` px that touches rock (a rock face on any side), or INF.
func _rock_spot(reach: float) -> Vector2:
	var half := _half()
	var best := Vector2.INF
	var bd := INF
	for i in 16:
		var d := Vector2.RIGHT.rotated(i * TAU / 16.0 + _rng.randf() * 0.3)
		var k := 3.0
		while k <= reach:
			if world.point_solid(position + d * k):
				var spot := position + d * maxf(0.0, k - half.x - 1.5)
				if k < bd and world.box_free(spot, half) and world.ray_first_solid(position, spot) == null:
					for j in 4:                          # snug up against the face
						if not world.box_free(spot + d, half):
							break
						spot += d
					bd = k
					best = spot
				break
			k += 3.0
	return best


## A target near `c` that is open water and in line of sight (falls back to `c`).
func _free_target(c: Vector2, rx: float, ry: float) -> Vector2:
	var half := _half()
	var band: Vector2 = world.layer_band(def, position.x, position.y) if mother == null else Vector2.INF
	for i in 10:
		var t := c + Vector2(_rng.randf_range(-rx, rx), _rng.randf_range(-ry, ry))
		if band != Vector2.INF:
			t.y = clampf(t.y, band.x, band.y)       # its height layer (rays high, puffers low ...)
		if world.box_free(t, half) and world.ray_first_solid(position, t) == null:
			return t
	return position + Vector2(_rng.randf_range(-20, 20), -10)


## Escape heading: away from the threat, biased upward, rotated until the path ahead is
## clear (and, for swimmers, not skimming the seabed). Never straight into terrain.
func _flee_dir(away: Vector2, look := 40.0) -> Vector2:
	var base := (away.normalized() + Vector2(0, -0.35)).normalized()
	var half := _half()
	for pass_ in 2:
		for a in [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1, 1.6, -1.6, 2.2, -2.2]:
			var d := base.rotated(a)
			var t := position + d * look
			if not world.box_free(t, half) or world.ray_first_solid(position, t) != null:
				continue
			if pass_ == 0 and _floor_y(t.x, t.y) - t.y < half.y + 12.0:
				continue
			return d
	return Vector2(0, -1)


## Blenny: perched -> short hopping bursts -> hide in a crevice when the player comes close.
func _perch_ai(delta: float, to_p: Vector2, dist: float, speed: float) -> bool:
	_timer -= delta
	var half := _half()
	match _mode:
		0, 2:                                            # perched / hidden
			vel.x = move_toward(vel.x, 0.0, 60.0 * delta)
			vel.y = minf(vel.y + 60.0 * delta, 40.0)
			_pose = int(def.get("perch_frame", 0))
			if _mode == 2:
				_dim = 0.55
				if dist > 64.0 and _timer <= 0.0:
					_mode = 0                            # coast clear: come out
					_dim = 1.0
					_timer = _rng.randf_range(1.0, 3.0)
				elif _timer <= 0.0:
					sprite.flip_h = not sprite.flip_h   # peeks out, looks around
					_timer = _rng.randf_range(0.6, 1.4)
			else:
				_dim = 1.0
				if dist < 44.0 or state == State.FLEE:
					_choose_perch(true, to_p)
				elif _timer <= 0.0:
					if _rng.randf() < 0.5:
						sprite.flip_h = not sprite.flip_h
						_timer = _rng.randf_range(0.8, 2.0)
					else:
						_choose_perch(false, to_p)
		1:                                               # hopping in short bursts
			_pose = -1
			_dim = 1.0
			var d := _wander_to - position
			if fmod(_t, 0.4) < delta * 1.5:
				vel = d.limit_length(1.0) * speed * (1.8 if _to_hide else 1.2)
			vel *= 1.0 - 3.0 * delta
			if d.length() < 3.0 or _timer <= 0.0:
				position = position.lerp(_wander_to, 0.8) if world.box_free(_wander_to, half) else position
				_mode = 2 if _to_hide else 0
				state = State.WANDER
				_timer = _rng.randf_range(2.0, 4.0) if _to_hide else _rng.randf_range(1.5, 4.5)
	return true


func _choose_perch(hide: bool, to_p: Vector2) -> void:
	var cells: Dictionary = world._cells
	var best := Vector2.INF
	var bd := 1e9
	var lists: Array = [cells.get("crevice", [])] if hide else [cells.get("rocktop", []), cells.get("crevice", [])]
	for list in lists:
		for i in mini(60, list.size()):
			var c: Vector2i = list[_rng.randi() % list.size()]
			var p := Vector2(c.x * world.TILE + 4, (c.y + 1) * world.TILE - _half().y - 0.5)
			var dd := p.distance_to(position)
			if dd < 12.0 or dd > (110.0 if hide else 56.0):
				continue
			if hide and (p - position).dot(to_p) > 0.0 and dd > 30.0:
				continue                                  # don't hide past the player
			var score := dd + (0.0 if hide else _rng.randf() * 40.0)
			if score < bd:
				bd = score
				best = p
	if best == Vector2.INF:
		if hide:                                         # nowhere to hide: hop away
			best = position + _flee_dir(-to_p) * 36.0
		else:
			_timer = 1.5
			return
	_wander_to = best
	_to_hide = hide
	_mode = 1
	_timer = 2.5


func _floor_y(x: float, from_y: float) -> float:
	var cx := int(floor(x / world.TILE))
	var cy := int(floor(from_y / world.TILE))
	for y in range(cy, cy + 24):
		if world.solid.has(Vector2i(cx, y)):
			return float(y * world.TILE)
	return from_y + 200.0


func _sand_col() -> Color:
	var c := Vector2i(int(position.x / world.TILE), int(_floor_y(position.x, position.y) / world.TILE))
	return world.mat_color(int(world.solid.get(c, 0)))


func _bottom(delta: float, to_p: Vector2, dist: float, speed: float) -> bool:
	var fy := _floor_y(position.x, position.y)
	if has_meta("hunting"):                                 # dogfish: up off the sand after a fish or crab
		if _buried:
			_buried = false
			world.dust.puff(position + Vector2(0, 3), Vector2(0, -8), _sand_col(), 10)
		_steer(_way(player.global_position) * speed * 1.8, delta, 160.0)
		if dist < _half().x + 5.0:
			world.hurt_player(0.0, global_position, self)
		return true
	if _buried:
		vel = Vector2.ZERO
		_bury_t -= delta
		if _bury_t <= 0.0:
			_buried = false                     # gets up on its own after a while
			_bury_t = _rng.randf_range(8.0, 16.0)
			world.dust.puff(position + Vector2(0, 3), Vector2(0, -4), _sand_col(), 6)
			return true
		if dist < 26.0 or state == State.FLEE:
			_buried = false                     # disturbed: burst out in a sand cloud
			state = State.FLEE
			_t = 0.0
			world.dust.puff(position + Vector2(0, 3), Vector2(0, -10), _sand_col(), 22)
			vel = (-to_p.normalized() + Vector2(0, -0.6)) * speed * 2.5
		return true
	if state == State.FLEE:
		_steer(-to_p.normalized() * speed * 2.0, delta, 160.0)
		if _rng.randf() < delta * 6.0:
			world.dust.puff(position + Vector2(0, 3), Vector2(0, -4), _sand_col(), 2)
		if dist > 120.0 or _t > 4.0:
			state = State.WANDER
			home = position
			_bury_t = _rng.randf_range(3.0, 8.0)
		return true
	if dist < 40.0 and _rng.randf() < delta * 2.0:
		state = State.FLEE
		_t = 0.0
		world.dust.puff(position + Vector2(0, 3), Vector2(0, -8), _sand_col(), 14)
		return true
	_bury_t -= delta
	var want_y := fy - _half().y - 1.5
	if position.distance_to(_wander_to) < 6.0 or _rng.randf() < delta * 0.25:
		_wander_to = Vector2(home.x + _rng.randf_range(-80, 80), want_y)
	_steer(Vector2(signf(_wander_to.x - position.x) * speed * 0.6, clampf(want_y - position.y, -12, 12)), delta, 40.0)
	if _rng.randf() < delta * 1.2:                     # nosing through the sand
		world.dust.puff(position + Vector2(signf(vel.x) * 5.0, 3), Vector2(0, -3), _sand_col(), 2)
	if _bury_t <= 0.0 and absf(fy - position.y) < 10.0:
		_buried = true
		_bury_t = _rng.randf_range(5.0, 9.0)
		world.dust.puff(position + Vector2(0, 3), Vector2(0, -3), _sand_col(), 6)
	return true


func _crawl(delta: float, to_p: Vector2, dist: float, speed: float) -> bool:
	var want := 0.0
	var touching := dist < _half().x + 6.0
	var shelled := temper == "hermit" and _pose == int(def.get("shell_frame", 2))
	if touching and _atk_cd <= 0.0 and def.has("contact_damage") and not shelled:
		world.hurt_player(float(def.contact_damage), global_position, self)   # pinch!
		_atk_cd = 1.2
		if temper in ["", "patrol", "still", "hider"]:
			state = State.FLEE
			_t = 0.0
	_timer -= delta
	_pose = -1
	_dim = 1.0
	match temper:
		"mantis":                                   # mantis shrimp: creeps along the floor, winds up, then a savage strike
			var reach := float(def.get("strike_range", 22.0))
			if _mode == 1:                          # wind-up: club raised (the tell)
				_pose = int(def.get("wind_frame", 2))
				if _timer <= 0.0:
					_mode = 2
					_timer = 0.18
					if dist < reach + 6.0:
						world.hurt_player(float(def.get("strike_damage", 40.0)), global_position, self)
						world._shake = maxf(world._shake, 0.6)
						if def.has("venom"):
							Game.add_buff("venom", float(def.venom))   # blue-ringed octopus: venomous bite
			elif _mode == 2:                        # the strike
				_pose = int(def.get("strike_frame", 3))
				if _timer <= 0.0:
					_mode = 0
					_atk_cd = float(def.get("attack_cooldown", 1.6))
			elif dist < reach and absf(to_p.y) < 18.0 and _atk_cd <= 0.0:
				_mode = 1
				_timer = float(def.get("wind_up", 0.35))
				sprite.flip_h = to_p.x < 0.0
			elif dist < float(def.get("notice", 80.0)) * (1.0 if has_meta("hunting") else Game.lure_k()) and absf(to_p.y) < 30.0:
				want = signf(to_p.x) * speed           # creeps after you (or its prey), slowly
				if def.has("angry_frames"):            # blue-ringed octopus: the rings flash (the warning)
					var af: Array = def.angry_frames
					_pose = int(af[int(_t * 6.0) % af.size()])
			else:
				want = _wander_x(delta, speed)
		"louse":                                    # ghost lice: walk the ground, scuttle at you, now and then float
			if _float > 0.0:
				_float -= delta
				_pose = int(def.get("float_frame", 2))
				want = signf(to_p.x) * speed * 0.7 if dist < 90.0 else _wander_x(delta, speed) * 0.6
				vel.x = move_toward(vel.x, want, 60.0 * delta)
				vel.y = move_toward(vel.y, -6.0 + sin(_t * 2.0) * 8.0 if _float > 0.6 else 30.0, 50.0 * delta)
				_want_dir = signf(want)
				return true
			if _rng.randf() < delta * float(def.get("float_chance", 0.0)) and world.box_free(position + Vector2(0, -12), _half()):
				_float = _rng.randf_range(1.6, 3.2)           # kicks off and drifts a little way
				vel.y = -34.0
			elif dist < 80.0 and absf(to_p.y) < 30.0:
				want = signf(to_p.x) * speed * 1.8
			else:
				want = _wander_x(delta, speed)
		"aggressive":                               # raise claws, then rush you; cools off after
			if _mode == 0 and dist < 56.0 and absf(to_p.y) < 24.0:
				_mode = 1
				_timer = 0.35
			if _mode == 1:
				_pose = 2
				if _timer <= 0.0:
					_mode = 2
					_timer = 2.5
			elif _mode == 2:
				want = signf(to_p.x) * speed * 2.2
				if _timer <= 0.0 or dist > 110.0:
					_mode = 3
					_timer = 3.0
			elif _mode == 3:
				want = -signf(to_p.x) * speed * 0.6
				if _timer <= 0.0:
					_mode = 0
			else:
				want = _wander_x(delta, speed)
		"territorial":                              # threat display, chases you off its patch
			var leash := absf(position.x - home.x)
			if dist < 64.0 and absf(to_p.y) < 30.0:
				_pose = 2 if dist > 24.0 or fmod(_t, 0.6) < 0.3 else -1
				if dist < 48.0 and leash < 72.0:
					want = signf(to_p.x) * speed * 1.6
			elif leash > 24.0:
				want = signf(home.x - position.x) * speed
			else:
				want = _wander_x(delta, speed) * 0.5
		"still":                                    # camouflaged; bolts only when you're on it
			if state == State.FLEE or dist < 30.0:
				state = State.FLEE
				want = -signf(to_p.x) * speed * 2.5
				if dist > 64.0:
					state = State.WANDER
		"hider":                                    # runs for the nearest crevice and hides in it
			if _mode == 0 and (dist < 56.0 or state == State.FLEE):
				_mode = 1
				_timer = 3.0
				_wander_to = _nearest_crevice(to_p)
			if _mode == 1:
				want = signf(_wander_to.x - position.x) * speed * 2.5
				if absf(_wander_to.x - position.x) < 3.0 or _timer <= 0.0:
					_mode = 2
					_timer = 2.0
			elif _mode == 2:
				_dim = 0.5
				_pose = 2 if fmod(_t, 2.0) < 0.2 else -1   # a claw pokes out now and then
				if dist > 80.0 and _timer <= 0.0:
					_mode = 0
					state = State.WANDER
					home = position
				elif dist <= 80.0:
					_timer = 2.0
			else:
				want = _wander_x(delta, speed)
		"hermit":                                   # withdraws into its shell
			if dist < 34.0:
				_mode = 1
				_timer = 1.5
			if _mode == 1:
				_pose = int(def.get("shell_frame", 2))
				if _timer <= 0.0:
					_mode = 0
			else:
				want = _wander_x(delta, speed)
		"patrol":
			if state == State.FLEE:
				want = -signf(to_p.x) * speed * 2.0
				if _t > 1.2:
					state = State.WANDER
			else:
				want = _wander_x(delta, speed)
		_:                                          # skittish (Kelp Forest crabs)
			if dist < 36.0 or state == State.FLEE:
				want = -signf(to_p.x) * speed * 3.0
				if dist > 70.0:
					state = State.WANDER
			else:
				want = _wander_x(delta, speed)
	if want == 0.0 and _pause <= 0.0 and temper != "still":
		_wander_to.x = position.x
	_want_dir = signf(want)
	vel.x = move_toward(vel.x, want, 200.0 * delta)
	vel.y = minf(vel.y + 160.0 * delta, 60.0)             # walks, doesn't swim
	if absf(vel.x) > 6.0 and _rng.randf() < delta * 3.0:  # kicks up sand / grit as it goes
		world.dust.puff(position + Vector2(0, _half().y), Vector2(0, -3), _sand_col(), 2)
	return true


## Ordinary walking: pause, pick a spot along the floor, walk to it.
func _wander_x(delta: float, speed: float) -> float:
	if _pause > 0.0:
		_pause -= delta
		return 0.0
	if absf(position.x - _wander_to.x) < 3.0:
		_pause = _rng.randf_range(0.4, 1.8) if _rng.randf() < 0.8 else _rng.randf_range(2.0, 4.0)
		_wander_to = Vector2(position.x + _rng.randf_range(24, 90) * (1.0 if _rng.randf() < 0.5 else -1.0), position.y)
		if absf(_wander_to.x - home.x) > 140.0:
			_wander_to.x = home.x                     # stay in its patch of seabed
	return signf(_wander_to.x - position.x) * speed


func _nearest_crevice(to_p: Vector2) -> Vector2:
	var best := position - Vector2(signf(to_p.x) * 40.0, 0)
	var bd := 140.0
	for c in world._cells.get("crevice", []):
		var p := Vector2(c.x * world.TILE + 4, c.y * world.TILE + 4)
		var d := p.distance_to(position)
		if d < bd and absf(p.y - position.y) < 40.0:
			bd = d
			best = p
	return best


## The way toward `to` round rock (world.nav: straight when the body-wide line is clear).
func _way(to: Vector2) -> Vector2:
	return world.nav.dir(self, global_position, to, _half())


## A push away from creatures pressing on this one (px/s), so chasers don't pile into one spot.
func _spread(k: float) -> Vector2:
	var r := maxf(10.0, _half().x * 2.0 + 4.0)
	return (world.nav.crowd(self, r) * 2.5 * k).limit_length(float(def.speed) * 0.8)


func _steer(want: Vector2, delta: float, accel: float) -> void:
	vel = vel.move_toward(want, accel * delta)


func _move(delta: float) -> void:
	var half := _half()
	position = world.unstick(position, half)
	var r: Array = world.slide_move(position, vel, half, delta)
	position = r[0]
	vel = r[1]
	if ai == "crawler":
		var dir := _want_dir
		if dir != 0.0 and not world.box_free(position + Vector2(dir * 2.0, 0), half):
			var up := position + Vector2(dir * 2.0, -float(world.TILE) - 1.0)
			if world.box_free(up, half) and world.box_free(position + Vector2(0, -float(world.TILE) - 1.0), half):
				position = up                          # climb a one-block step
			else:
				_wander_to.x = position.x - dir * 40.0  # too tall: turn back
	elif r[2] and ai == "cruise" and not _shell_on:
		var dir := signf(vel.x) if vel.x != 0.0 else (-1.0 if sprite.flip_h else 1.0)
		if not world.box_free(position + Vector2(dir * 2.0, 0), half):
			vel.x = -dir * float(def.speed)          # nose against a wall: turn around
		else:
			home.y += -2.0 if vel.y >= 0.0 else 2.0  # grazed floor/ceiling: drift away from it
	elif r[2] and state == State.WANDER:
		_wander_to = _free_target(home, 40.0, 24.0)
	position.y = maxf(position.y, 8.0)


## Collision half-size from the sprite frame (a little smaller than the art).
func hit_radius() -> float:              # generous: the whole drawn creature, fins included
	var w := float(sprite.texture.get_width()) / float(maxi(1, sprite.hframes)) * absf(sprite.scale.x)
	var h := float(sprite.texture.get_height()) / float(maxi(1, sprite.vframes)) * absf(sprite.scale.y)
	return maxf(8.0, maxf(w, h) * 0.5)


func _half() -> Vector2:
	if def.has("body"):                 # big fins aren't solid: use the body only
		return Vector2(float(def.body[0]), float(def.body[1])) * _body_k
	var w := float(sprite.texture.get_width()) / float(sprite.hframes)
	var h := float(sprite.texture.get_height())
	return Vector2(maxf(2.0, w / 2.0 - 3.0), maxf(2.0, h / 2.0 - 3.0))


func _animate() -> void:
	if absf(vel.x) > 2.0 and ai != "crawler" and ai != "drift" and ai != "cling":
		sprite.flip_h = vel.x < 0.0
	var loop := int(def.get("swim_frames", 2))
	var fps := float(def.get("fps", 4.0)) + vel.length() * (0.12 if loop == 2 else 0.25)
	_anim += fps * get_process_delta_time()
	var fr := int(_anim) % loop
	if ai == "crawler" and def.has("walk_frames"):         # many-frame walkers (the octopus's arms never stop)
		fr = int(_t * (8.0 if absf(vel.x) > 1.0 else 3.0)) % int(def.walk_frames)
		if absf(vel.x) > 1.0:
			sprite.flip_h = vel.x < -1.0
	elif ai == "crawler" or ai == "perch":
		fr = int(_t * (6.0 if def.get("side_view", false) else 10.0)) % 2 if absf(vel.x) > 1.0 else 0
		if ai == "crawler" and not def.has("walk_frames"):
			sprite.flip_h = vel.x < -1.0 if def.get("side_view", false) and absf(vel.x) > 1.0 else (sprite.flip_h if def.get("side_view", false) else false)
	if ai == "ambush" and def.get("buried_rest", false):
		var out := _lunge_t > 0.0 or _atk_cd > float(def.get("lunge_cd", 2.4)) - 0.6 or has_meta("hunting")
		if def.has("buried_frame"):                       # bobtail: a swim cycle out, its own buried frame
			fr = (int(_t * float(def.get("fps", 8.0))) % int(def.get("swim_frames", 8))) if out else int(def.buried_frame)
		else:
			fr = 1 if out else 0                          # out of the sand only while it strikes
	elif ai == "ambush":
		fr = 1 if fmod(_t + home.x, 3.2) < 0.25 else 0
	elif ai == "anchor":                                    # tentacles wave through the frames, each at its own phase
		fr = int(_t * float(def.get("fps", 4.0)) + home.x * 0.37) % loop
		sprite.flip_h = int(home.x) % 2 == 0      # the gills flare: the only sign it's alive
	if _snap_t > 0.0 and def.has("snap_frame"):
		fr = int(def.snap_frame)
	if _pose >= 0:
		fr = _pose
	if def.has("tilt"):                                     # pitch along the swim direction
		var tl := float(def.tilt)
		var target := clampf(atan2(vel.y, maxf(absf(vel.x), 1.0)), -tl, tl) * (-1.0 if sprite.flip_h else 1.0)
		sprite.rotation = lerp_angle(sprite.rotation, snappedf(target, 0.08), 0.15)
	if _buried:
		fr = int(def.get("buried_frame", 0))
	if def.has("inflate_frame") and aggressive():
		fr = int(def.inflate_frame)
	sprite.frame = fr
	if glow:
		glow.frame = fr
		glow.flip_h = sprite.flip_h
		glow.rotation = sprite.rotation
		glow.modulate.a = (0.7 + 0.3 * sin(_t * 3.0)) * _fade
	sprite.modulate = Color(3, 3, 3) if _hurt_flash > 0.0 else Color(_dim, _dim, _dim, float(def.get("alpha", 1.0)) * _fade)
	sprite.position.y = 2.0 if _dim < 1.0 and ai != "hide" else 0.0   # tucked down into a crevice
	queue_redraw()


func _draw() -> void:
	if _wave >= 0.0:                                         # the true sunfish's wave
		var k := _wave / float(def.get("true_wave", 150))
		draw_arc(Vector2.ZERO, _wave, 0.0, TAU, 72, Color(1.0, 0.95, 0.6, 0.9 * (1.0 - k)), 3.0)
		draw_arc(Vector2.ZERO, _wave * 0.85, 0.0, TAU, 64, Color(1.0, 0.7, 0.25, 0.6 * (1.0 - k)), 2.0)
	if _hp_show > 0.0 and hp < float(def.hp):
		var w := 12.0
		var y := -float(sprite.texture.get_height()) * 0.5 - 4.0
		draw_rect(Rect2(-w / 2, y, w, 2), Color(0.1, 0.05, 0.1, 0.8))
		draw_rect(Rect2(-w / 2, y, w * hp / float(def.hp), 2), Color(0.9, 0.25, 0.3))


## Called by the player's weapon. Returns true if it died.
func hurt(amount: float, from: Vector2, knock: float) -> bool:
	if _true:                                               # a true sunfish: nothing can hurt it
		Game.popup.emit(global_position + Vector2(0, -12), "Immune", Color(1.0, 0.85, 0.4))
		return false
	if ai == "latch" and _mode >= 1:
		return false                                        # stuck on (or dead): it can't be hit any more
	if temper == "hermit" and _pose == int(def.get("shell_frame", 2)):
		amount *= 0.3                                       # the shell takes most of it
	if def.get("shell", false):                             # sea turtle: hides in its shell and sinks
		if _shell_on:
			amount *= 0.3
		_shell_on = true
		knock *= 0.3
	hp -= amount
	_hurt_flash = 0.12
	_hp_show = 4.0
	if true:
		vel += (global_position - from).normalized() * knock
	Game.dealt(amount)                         # DPS Meter
	Game.popup.emit(global_position + Vector2(0, -8), str(int(amount)), Color(1, 0.85, 0.3))
	world.dust.puff(global_position, vel * 0.2, Color(0.9, 0.95, 1.0), 4)
	_buried = false
	if ai == "traverse":                                  # a dolphin you hit swims off, and its pod with it
		_play = ""
		for c in Game.live_creatures():
			if is_instance_valid(c) and c.get("ai") == "traverse" and c.global_position.distance_to(global_position) < 120.0:
				c._shy = 120.0
				c._play = ""
				c._leaving = true
	match def.disposition:
		"friendly":
			state = State.FLEE
			_t = 0.0
			_pause = 0.0
		_:
			anger = 20.0
			state = State.CHASE
	if hp <= 0.0:
		world.creature_died(self)
		return true
	return false


# ------------------------------------------------------------------ dolphins at play (Living Ocean part 15)
const PLAY_NEAR := 170.0             # px: you, a sunfish or a turtle this close may catch a dolphin's eye
const CURIOUS_K := 0.45


func _pick_play() -> void:
	var opts: Array = []                                  # [kind, target, weight]
	if _shy <= 0.0 and not Game.tank_calm and global_position.distance_to(world.player.global_position) < PLAY_NEAR:
		opts.append(["curious", world.player, 0.5])
	var sun: Node2D = null
	var turt: Node2D = null
	var ds := 160.0
	var dt := 150.0
	for c in Game.live_creatures():
		if c == self or not is_instance_valid(c) or c.get("def") == null or c.has_meta("leaving") or c.has_meta("tank"):
			continue
		var n := str(c.def.get("name", ""))
		var d: float = global_position.distance_to(c.global_position)
		if "sunfish" in n and not c.get("_true") and d < ds:
			ds = d
			sun = c
		elif (c.def.get("shell", false) or "turtle" in n) and c.get("mother") == null and d < dt:
			dt = d
			turt = c
	if sun:
		opts.append(["bat", sun, 0.35])
	if turt:
		opts.append(["circle", turt, 0.15])
	if opts.is_empty():
		return
	var tot := 0.0
	for o in opts:
		tot += float(o[2])
	var roll := _rng.randf() * tot
	for o in opts:
		roll -= float(o[2])
		if roll > 0.0:
			continue
		match str(o[0]):
			"curious":
				_start_play("curious", o[1], _rng.randf_range(10.0, 16.0), _rng.randf_range(34.0, 54.0))
			"bat":
				_start_play("bat", o[1], _rng.randf_range(10.0, 16.0), _rng.randf_range(36.0, 48.0))
			"circle":
				_start_play("circle", o[1], _rng.randf_range(6.0, 10.0), _rng.randf_range(24.0, 34.0))
				if _rng.randf() < 0.35 and world.get("hunt"):
					world.hunt.shell_from(o[1], self)    # the turtle doesn't care for it: in it goes
		return


func _start_play(kind: String, tgt: Node2D, t: float, r: float, join := true) -> void:
	if join:                                              # the pod comes along
		for o in Game.live_creatures():
			if o != self and is_instance_valid(o) and o.get("ai") == "traverse" and o._play == "" and not o._leaving \
					and o.get("mother") == null and o.global_position.distance_to(global_position) < 90.0:
				o._start_play(kind, tgt, t + _rng.randf_range(-1.5, 1.5), r + _rng.randf_range(-8.0, 14.0), false)
	_play = kind
	_play_tgt = tgt
	_play_t = t
	_play_r = r
	_play_spin = 1.0 if _rng.randf() < 0.5 else -1.0
	_play_k = (global_position - tgt.global_position).angle()
	_bat_cool = _rng.randf_range(0.3, 1.5)
	if world.get("eco_stats") != null:
		world.eco_stats["play_" + kind] = int(world.eco_stats.get("play_" + kind, 0)) + 1


func _end_play() -> void:
	_play = ""
	_play_cd = _rng.randf_range(1.0, 3.0)                 # may find something else before it's gone
	_play_tgt = null
	home.y = position.y
	_trav_t = 0.0
	_trav_x = position.x


## One frame of play. False = it's over (back to travelling).
func _dolphin_play(delta: float, speed: float) -> bool:
	_play_t -= delta
	var tgt_v = world.player if _play == "curious" else _play_tgt     # untyped: the target may be freed
	if not is_instance_valid(tgt_v):
		_end_play()
		return false
	var tgt: Node2D = tgt_v
	if _play_t <= 0.0 or tgt.has_meta("leaving") \
			or global_position.distance_to(tgt.global_position) > PLAY_NEAR * 1.6:
		_end_play()
		return false
	var c: Vector2 = tgt.global_position
	var want := Vector2.ZERO
	match _play:
		"curious":
			var pv: Vector2 = world.player.velocity
			if pv.length() > 70.0:                       # you're swimming fast: it rides alongside
				var side := Vector2(-pv.y, pv.x).normalized() * 16.0 * _play_spin
				var goal := c + pv.normalized() * 14.0 + side
				want = ((goal - position) * 3.0 + pv).limit_length(speed * 2.4)
			else:                                         # loops round you, swinging close and out
				want = _orbit(c, _play_r * (1.0 + 0.4 * sin(_t * 0.9)), speed * 1.5, delta)
		"circle":
			want = _orbit(c, _play_r, speed * 1.2, delta)
		"bat":                                            # takes turns nudging the sunfish about
			_bat_cool -= delta
			var reach: float = _half().x + (tgt._half().x if tgt.has_method("_half") else 8.0)
			if _bat_cool > 0.0:
				want = _orbit(c, _play_r, speed * 1.3, delta)
			else:
				want = (c - position).normalized() * speed * 2.2
				if position.distance_to(c) < reach:
					var to := Vector2(0, -1).rotated(_rng.randf_range(-0.9, 0.9))
					for o in Game.live_creatures():       # toward a podmate batting it too
						if o != self and is_instance_valid(o) and o.get("_play") == "bat" and o.get("_play_tgt") == tgt:
							to = (o.global_position - c).normalized()
							break
					if "vel" in tgt:
						tgt.vel += to * 60.0
					vel = -to * speed * 0.8               # bounces off
					_bat_cool = _rng.randf_range(1.4, 3.0)
					if world.get("amb"):
						world.amb.burst(c, 4)
					if world.get("eco_stats") != null:
						world.eco_stats["bats"] = int(world.eco_stats.get("bats", 0)) + 1
	_steer(want, delta, 160.0)
	return true


func _orbit(c: Vector2, r: float, spd: float, delta: float) -> Vector2:
	_play_k += delta * _play_spin * spd / maxf(12.0, r)
	var goal := c + Vector2(cos(_play_k), sin(_play_k) * 0.7) * r
	if world.point_solid(goal):
		_play_spin = -_play_spin                          # rock in the way: loop the other way
	return ((goal - position) * 3.0).limit_length(spd * 1.6)


# ------------------------------------------------------------------ movement realism (Living Ocean part 16)
func _small_fish() -> bool:
	return int(def.get("eco_size", 9)) <= 2 and str(def.get("niche", "")) in ["fish", "small", "shoal"]


## Next wander stop: small reef fish keep to coral, grass and nooks round their patch (just above them).
func _wander_pick() -> Vector2:
	if _small_fish() and _rng.randf() < 0.4:
		var cv: Vector2 = world.cover_near(home + Vector2(_rng.randf_range(-40, 40), 0), 6)
		if cv != Vector2.INF and cv.distance_to(home) < 80.0:
			var up := cv + Vector2(_rng.randf_range(-6, 6), -_rng.randf_range(4, 12))
			if not world.point_solid(up):
				return up
	return _free_target(home, 60.0, 24.0)
