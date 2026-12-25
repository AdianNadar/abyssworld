extends Node2D
## Big Arctic swimmers (assets/creatures/arctic.json): penguins, Greenland sharks, walruses,
## narwhals. Unlike creature.gd's direct velocity steering these move like heavy animals:
##   * a heading that can only turn at `turn` rad/s, and a speed that eases with `accel`
##     (momentum: they overshoot, swing wide and coast),
##   * quick turns: when the swim direction reverses it surges and the sprite flips at once,
##   * nose-first swimming: pitch is limited to `climb`, so to rise or dive it angles its body
##     and keeps travelling sideways; swim cycles play faster with
##     effort; species-specific action frames (bite, charge, glide),
##   * long-body collision: the whole body axis is kept out of the ice / rock, and a look-ahead
##     steers around terrain before they hit it.
## ai:
##   flock    penguins: loose pack formation, stroke-and-glide rhythm, strays and regroups,
##            curious about the player, bolts when too close. Never hurts anyone.
##   stalker  Greenland shark: straight slow cruise with wide turns, sometimes sinks into the
##            dark; notices you up close -> slow turn -> accelerates -> bite -> passes, swings
##            round and tries again a few times, then loses interest. Never chases far.
##   charger  walrus: territorial. Turns on you, winds up (draws back, head down), charges
##            tusks-first with locked heading, overshoots, repositions, charges again; gives up
##            after chase_time or when you leave its territory.
##   pod      narwhals: pods cruise together with spacing, split and regroup. Hurt one and the
##            pod in alert_range charges you, tusks first, until anger_time runs out.
## Every tuning number is in the manifest; defaults below only cover missing keys.

var def: Dictionary
var world: Node2D
var player: Node2D
var sprite: Sprite2D
var hp := 10.0
var pack: Array = []              # shared by every member of a penguin pack / narwhal pod
var mother: Node2D = null         # walrus calf: the adult it tags along behind
var calves: Array = []            # walrus: its calves
var ai := ""
var heading := Vector2.RIGHT
var speed := 0.0
var want_dir := Vector2.RIGHT
var want_speed := 0.0
var turn_k := 1.0                 # multiplier on def.turn for the current state
var face := 1.0                   # +1 / -1 horizontal facing (instant flip)
var state := "cruise"
var anger := 0.0
var home := Vector2.ZERO
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _timer := 0.0
var _anim := 0.0
var _hurt_flash := 0.0
var _hp_show := 0.0
var _atk_cd := 0.0
var _avoid_t := 0.0
var _clear_dir := Vector2.RIGHT
var _blocked_t := 0.0
var _dark := 0.0                  # stalker: 1 = sunk into the dark background
var _dark_t := 0.0
var _approaches := 0
var _interest_from := Vector2.ZERO
var _frame_over := -1             # action frame override
var _stroke := 0.0                # penguin: >0 stroking, <0 gliding
var _stray := 0.0
var _stray_to := Vector2.ZERO
var _curious := 0.0
var _slot := Vector2.ZERO
var _target := Vector2.ZERO
var _pitch := 0.0
var _p := 0.0                     # swim pitch (radians, + = down), limited to `climb`
var _sinking := false
var accel_k := 1.0
var _knock := Vector2.ZERO         # knockback velocity: moves only through open water
var _free_to := Vector2.INF       # wedged in a block: open spot it is easing out to
var _behind_t := 0.0              # how long the goal has been behind it (commits a turn)
var _flip_cd := 0.0               # big animals can't turn round again straight away


func setup(w: Node2D, d: Dictionary, pos: Vector2, seed_: int) -> void:
	world = w
	player = w.player
	def = d
	ai = str(d.ai)
	_rng.seed = seed_
	hp = float(d.hp)
	position = pos
	home = pos
	sprite = Sprite2D.new()
	sprite.texture = d.tex
	if d.has("skins"):                                    # look variants (bull shark scars): one per creature
		var sk: Array = d.skins
		var path := "res://" + str(sk[_rng.randi() % sk.size()])
		if ResourceLoader.exists(path):
			sprite.texture = load(path)
	sprite.hframes = int(d.frames)
	add_child(sprite)
	add_to_group("creatures")
	_set_heading(Vector2(1.0 if _rng.randf() < 0.5 else -1.0, _rng.randf_range(-0.15, 0.15)))
	want_dir = heading
	speed = _f("speed", 10.0)
	want_speed = speed
	_clear_dir = heading
	_target = pos
	_dark_t = _rng.randf_range(10.0, 25.0)
	_slot = Vector2(_rng.randf_range(-26, -10), _rng.randf_range(-14, 14))
	_anim = _rng.randf() * 8.0


func _f(k: String, dflt: float) -> float:
	return float(def.get(k, dflt))


func body() -> Vector2:
	return Vector2(def.body[0], def.body[1])


## Unit vector along the body, nose-ward, as currently drawn.
func axis() -> Vector2:
	return Vector2(signf(face) if face != 0.0 else 1.0, 0).rotated(sprite.rotation)


func centre() -> Vector2:
	return global_position + axis() * _f("body_off", 0.0) * absf(face)


func mouth() -> Vector2:
	var reach := _f("tusk", _f("mouth", 10.0)) if state == "charge" else _f("mouth", 10.0)
	return global_position + axis() * reach * maxf(0.4, absf(face))


func is_leader() -> bool:
	for m in pack:
		if is_instance_valid(m) and m.is_inside_tree() and m.is_in_group("creatures"):
			return m == self
	return true


func leader() -> Node2D:
	for m in pack:
		if is_instance_valid(m) and m.is_in_group("creatures"):
			return m
	return self


# ------------------------------------------------------------------ main loop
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
		"flock": _flock(delta, to_p)
		"stalker": _stalker(delta, to_p)
		"charger": _charger(delta, to_p)
		"pod":
			if has_meta("hunting"):
				_hunt_mark(to_p, _f("burst", _f("speed", 30.0) * 2.2))
			else:
				_pod(delta, to_p)
	_nav_chase()
	_avoid(delta)
	_locomote(delta)
	_animate(delta)
	queue_redraw()


# ------------------------------------------------------------------ penguins
func _flock(delta: float, to_p: Vector2) -> void:
	var dist := to_p.length()
	var cruise := _f("speed", 34.0)
	var lead := leader()
	if has_meta("hunting") and state != "flee":          # eco hunt: darts after a krill / little fish
		_stroke = 1.0
		_hunt_mark(to_p, _f("dash", 95.0))
		return
	if state == "flee":                                  # the whole pack bursts away
		want_dir = _away(-to_p)
		want_speed = _f("dash", 95.0)
		_stroke = 1.0
		if _timer <= 0.0 and dist > 90.0:
			state = "cruise"
	else:
		if dist < _f("shy", 30.0):
			_scare_pack(to_p)
			return
		_stroke -= delta
		if _stroke < -_rng.randf_range(0.7, 1.4):        # stroke burst, then a long glide
			_stroke = _rng.randf_range(0.45, 0.7)
		if lead == self:
			if position.distance_to(_target) < 18.0 or _timer <= 0.0:
				_pick_flock_target()
			var go := (_target - position)
			if state == "gather":                        # loiter in a slow circle before moving on
				go = go.rotated(1.3)
			want_dir = go.normalized()
		else:
			_stray -= delta
			if _stray <= 0.0 and _rng.randf() < delta * 0.05:
				_stray = _rng.randf_range(2.0, 4.0)       # wander off a little, then rejoin
				_stray_to = position + Vector2(_rng.randf_range(-60, 60), _rng.randf_range(-30, 30))
			var goal: Vector2 = _stray_to if _stray > 0.0 else lead.position + Vector2(_slot.x * signf(lead.face), _slot.y)
			var d := goal - position
			want_dir = d.normalized() if d.length() > 4.0 else lead.heading
			if d.length() > 40.0:
				_stroke = maxf(_stroke, 0.2)              # catch up
			for m in pack:                               # keep a little personal space
				if m != self and is_instance_valid(m) and m.position.distance_to(position) < 10.0:
					want_dir = (want_dir + (position - m.position).normalized()).normalized()
		_curious -= delta
		if dist < _f("curious", 70.0) and _curious < -6.0 and _rng.randf() < delta * 0.5:
			_curious = _rng.randf_range(1.5, 3.0)
		if _curious > 0.0 and dist > _f("shy", 30.0) + 8.0:
			want_dir = (to_p.normalized() * 0.8 + want_dir * 0.4).normalized()   # come and have a look
		want_speed = cruise * (1.6 if _stroke > 0.0 else 0.55)
	if _stroke <= 0.0 and state != "flee":
		_frame_over = int(def.get("glide_frame", 6))


func _pick_flock_target() -> void:
	_timer = _rng.randf_range(5.0, 10.0)
	state = "cruise"
	var r := _rng.randf()
	if r < 0.18:
		state = "gather"
		_timer = _rng.randf_range(2.0, 3.5)
		_target = position + Vector2(0, -6)
		return
	var x := clampf(position.x + _rng.randf_range(-220, 220), 40.0, world.W * world.TILE - 40.0)
	var cx := int(x / world.TILE)
	var top: float = world.ceil_y[cx] * world.TILE if not world.ceil_y.is_empty() else 40.0
	var bot: float = world.surface[cx] * world.TILE
	var y := top + _rng.randf_range(14.0, 90.0)
	if r < 0.32:
		y = top + 10.0                                  # a quick vertical dash up to the ice
		x = position.x + _rng.randf_range(-30, 30)
	_target = Vector2(x, clampf(y, top + 10.0, bot - 30.0))


func _scare_pack(to_p: Vector2) -> void:
	for m in (pack if not pack.is_empty() else [self]):
		if is_instance_valid(m) and m.has_method("_flee_now"):
			m._flee_now(to_p if m == self else player.global_position - m.global_position)


func _flee_now(to_p: Vector2) -> void:
	state = "flee"
	_timer = _rng.randf_range(2.0, 3.0)
	_set_heading(heading.slerp(_away(-to_p), 0.3))


# ------------------------------------------------------------------ Greenland shark
func _stalker(delta: float, to_p: Vector2) -> void:
	var dist := to_p.length()
	var cruise := _f("speed", 11.0)
	_dark_t -= delta
	if _dark_t <= 0.0:                                  # slips into the dark for a while, then returns
		_sinking = not _sinking and bool(def.get("sink_dark", false))
		_dark_t = _rng.randf_range(7.0, 13.0) if _sinking else _rng.randf_range(16.0, 32.0)
	_dark = move_toward(_dark, 1.0 if _sinking and state == "cruise" else 0.0, delta * 0.3)
	match state:
		"cruise":
			want_speed = cruise
			turn_k = 1.0
			if _timer <= 0.0:                            # long straight runs, then a wide turn
				_timer = _rng.randf_range(9.0, 20.0)
				var d := heading.rotated(_rng.randf_range(-0.9, 0.9))
				if _rng.randf() < 0.3:
					d = -heading
				want_dir = Vector2(d.x, d.y * 0.4).normalized()
			_keep_band(0.4, 0.85)
			var notice := (_f("notice", 78.0) * Game.lure_k() * float(world.decoy_k(self))) * (0.5 if _dark > 0.5 else 1.0)
			if (dist < notice or anger > 0.0) and _atk_cd <= 0.0 and _sees_player():
				_interest()
		"interest":                                     # a slow, deliberate turn toward you
			want_dir = to_p.normalized()
			want_speed = cruise * 1.3
			turn_k = 1.4
			if _aimed(to_p) and _timer <= 0.0:
				state = "attack"
				_timer = 4.0
			elif dist > _f("give_up", 190.0) or position.distance_to(_interest_from) > 280.0:
				_lose_interest()
		"attack":                                       # accelerate, home in, bite
			var mp := mouth()
			want_dir = (player.global_position - mp + (mp - global_position) * 0.2).normalized()
			want_speed = _f("burst", 46.0)
			accel_k = 1.6
			turn_k = _f("attack_turn", 1.1) / _f("turn", 0.45)
			if mp.distance_to(player.global_position) < _f("attack_range", 14.0) + 6.0:
				world.hurt_player(_f("damage", 34.0), mp, self)
				_atk_cd = _f("attack_cooldown", 2.6)
				_approaches += 1
				state = "bite"
				_timer = 0.55
			elif def.has("jaws"):                       # jaws part as it closes in, gape wide just before contact
				var md := mp.distance_to(player.global_position)
				if md < _f("attack_range", 14.0) + 18.0:
					_frame_over = int(def.jaws.wide)
				elif md < float(def.jaws.get("open_at", 40.0)):
					_frame_over = int(def.jaws.open)
			elif _timer <= 0.0:
				_approaches += 1
				state = "pass"
				_timer = 2.5
		"bite":
			if def.has("jaws"):                         # the snap, then the jaws close
				_frame_over = int(def.jaws.snap) if _timer > 0.32 else -1
			else:
				_frame_over = int(def.bite_frame) + (0 if _timer > 0.3 else 1)
			want_speed = _f("burst", 46.0) * 0.7
			if _timer <= 0.0:
				state = "pass"
				_timer = _rng.randf_range(2.0, 3.0)
		"pass":                                         # carry on past, then swing round
			want_speed = cruise * 1.6
			if _timer <= 0.0:
				if _approaches < int(_f("approaches", 3)) and dist < _f("give_up", 190.0):
					_interest(false)
				else:
					_lose_interest()


func _interest(fresh := true) -> void:
	state = "interest"
	_timer = _rng.randf_range(1.2, 2.2)
	_dark = minf(_dark, 0.5)
	if fresh:
		_approaches = 0
		_interest_from = position


func _lose_interest() -> void:
	state = "cruise"
	anger = 0.0
	_atk_cd = _f("rest", 14.0)
	_timer = _rng.randf_range(10.0, 18.0)
	want_dir = Vector2(signf(heading.x) if heading.x != 0.0 else 1.0, 0)


# ------------------------------------------------------------------ walrus
func _charger(delta: float, to_p: Vector2) -> void:
	var dist := to_p.length()
	var cruise := _f("speed", 20.0)
	var mom := mother if mother != null and is_instance_valid(mother) and mother.is_in_group("creatures") else null
	if mom:
		home = mom.position
		if mom.state in ["turn", "windup", "charge", "recover", "reposition"] and state in ["cruise", "return"]:
			_rally_one(self)                              # mum's charging: so does the calf
	match state:
		"cruise":                                       # heavy patrol of its territory
			if mom:                                     # calf: tags along just behind its mother
				_target = mom.position + Vector2(-30.0 * mom.face + _slot.x * 0.3, 12.0 + _slot.y * 0.4)
				var gap := position.distance_to(_target)
				want_speed = cruise * clampf(gap / 30.0, 0.2, 1.7)
			else:
				want_speed = cruise * (0.4 if _timer > 3.0 else 1.0)
				if position.distance_to(_target) < 20.0 or _timer <= 0.0:
					_timer = _rng.randf_range(4.0, 8.0)
					_target = home + Vector2(_rng.randf_range(-120, 120), _rng.randf_range(-40, 40))
			want_dir = (_target - position).normalized()
			if dist < (_f("aggro_range", 84.0) * Game.lure_k() * float(world.decoy_k(self))) and _atk_cd <= 0.0 and _sees_player():
				state = "turn"
				anger = _f("chase_time", 9.0)
				_timer = 3.0
		"return":
			want_dir = (home - position).normalized()
			want_speed = cruise
			if position.distance_to(home) < 30.0 or _timer <= 0.0:
				state = "cruise"
		"turn":                                         # swing the head round to face you
			want_dir = to_p.normalized()
			want_speed = cruise * 0.3                    # nearly stops to swing its bulk round
			turn_k = 1.8
			if _aimed(to_p) or _timer <= 0.0:
				state = "windup"
				_timer = _f("windup", 0.75)
		"windup":                                       # draws back, lowers its head: the tell
			want_dir = to_p.normalized()
			want_speed = -cruise * 0.35
			turn_k = 0.8
			_frame_over = int(def.charge_frame)
			if _timer <= 0.0:
				state = "charge"
				_timer = 1.5
				speed = maxf(speed, 0.0)
		"charge":                                       # tusks first, heading nearly locked
			want_dir = to_p.normalized()
			turn_k = 0.22
			accel_k = 4.0
			want_speed = _f("charge", 118.0)
			_frame_over = int(def.charge_frame) + (int(_t * 8.0) % 2)
			var tp := mouth()
			if tp.distance_to(player.global_position) < _f("attack_range", 16.0) + 4.0 \
					or global_position.distance_to(player.global_position) < body().y + 6.0:
				world.hurt_player(_f("damage", 42.0), tp, self)
				player.velocity += heading * 160.0
				_end_charge()
			elif _timer <= 0.0 or (heading.dot(to_p) < -20.0):  # missed: thundered past you
				_end_charge()
			elif _blocked_t > 0.05:                      # rammed the ice / rock
				world.dust.puff(tp, -heading * 10.0, Color(0.85, 0.92, 1.0), 10)
				speed = 0.0
				_end_charge()
				_timer = 1.2
		"recover":                                      # momentum carries it on, then it settles
			want_speed = cruise * 0.3
			if _timer <= 0.0:
				state = "reposition"
				_timer = _rng.randf_range(1.4, 2.4)
				var side := Vector2(-to_p.y, to_p.x).normalized() * (1.0 if _rng.randf() < 0.5 else -1.0)
				_target = player.global_position - to_p.normalized() * 90.0 + side * 40.0
		"reposition":
			want_dir = (_target - position).normalized()
			want_speed = cruise * 1.4
			if _timer <= 0.0 or position.distance_to(_target) < 16.0:
				state = "turn"
				_timer = 3.0
	if state in ["turn", "windup", "charge", "recover", "reposition"]:
		if anger <= 0.0 or position.distance_to(home) > _f("leash", 260.0) or dist > 260.0:
			state = "return"                            # gives up: back to its patch, cools off
			_timer = 8.0
			_atk_cd = 6.0
			anger = 0.0


## Walrus family: hurt a calf and its mother comes for you (and vice versa).
func _rally() -> void:
	var fam: Array = calves.duplicate()
	if mother != null and is_instance_valid(mother):
		fam.append(mother)
		fam.append_array(mother.calves)
	for m in fam:
		if is_instance_valid(m) and m != self and m.is_in_group("creatures"):
			_rally_one(m)


func _rally_one(m: Node2D) -> void:
	m.anger = maxf(m.anger, m._f("chase_time", 9.0))
	m._atk_cd = 0.0
	if m.state in ["cruise", "return"]:
		m.state = "turn"
		m._timer = 2.0


func _end_charge() -> void:
	state = "recover"
	_timer = 0.9


# ------------------------------------------------------------------ narwhals
func _pod(delta: float, to_p: Vector2) -> void:
	var dist := to_p.length()
	var cruise := _f("speed", 17.0)
	if Game.lured() and dist < 70.0 * Game.lure_k() * float(world.decoy_k(self)):         # Evil Pearl: the passive turn on you
		anger = maxf(anger, 1.0)
	if anger > 0.0:
		if state not in ["charge", "swing"]:
			state = "charge"
		match state:
			"charge":
				var tp := mouth()
				want_dir = (player.global_position - tp + (tp - global_position) * 0.15).normalized()
				want_speed = _f("charge", 92.0)
				turn_k = 1.3
				accel_k = 2.0
				if tp.distance_to(player.global_position) < _f("attack_range", 12.0) + 5.0 and _atk_cd <= 0.0:
					world.hurt_player(_f("damage", 26.0), tp, self)
					_atk_cd = _f("attack_cooldown", 1.8)
					state = "swing"
					_timer = _rng.randf_range(1.2, 2.0)
				elif heading.dot(to_p) < -30.0:
					state = "swing"
					_timer = _rng.randf_range(0.8, 1.4)
			"swing":                                    # overshoot, then a wide turn back
				want_speed = cruise * 1.8
				if _timer <= 0.0:
					state = "charge"
		if dist > 300.0:
			anger = 0.0
		return
	if state in ["charge", "swing"]:
		state = "cruise"
		_timer = 0.0
	var lead := leader()
	want_speed = cruise
	if lead == self:
		if _timer <= 0.0:                                # long legs, wide turns, the odd dive / rise
			_timer = _rng.randf_range(7.0, 15.0)
			var d := heading.rotated(_rng.randf_range(-0.7, 0.7))
			if _rng.randf() < 0.25:
				d = -heading
			d.y = _rng.randf_range(-0.6, 0.6) if _rng.randf() < 0.3 else d.y * 0.3
			want_dir = d.normalized()
		_keep_band(0.25, 0.75)
	else:
		_stray -= delta
		if _stray <= 0.0 and _rng.randf() < delta * 0.03:
			_stray = _rng.randf_range(5.0, 9.0)          # split off for a while
			want_dir = lead.heading.rotated(_rng.randf_range(-0.8, 0.8))
		if _stray <= 0.0:
			var i := pack.find(self)
			var goal: Vector2 = lead.position + Vector2(-38.0 * signf(lead.face) * i, (16.0 if i % 2 else -16.0))
			var d := goal - position
			want_dir = (d * 0.02 + lead.heading).normalized()
			want_speed = cruise * clampf(0.7 + d.length() / 60.0, 0.6, 1.8)


## Called when this narwhal is hurt: it and every podmate in range turn on the player.
func _alert_pod() -> void:
	for m in (pack if not pack.is_empty() else [self]):
		if is_instance_valid(m) and m.global_position.distance_to(global_position) < _f("alert_range", 220.0):
			m.anger = _f("anger_time", 16.0) * (1.0 if m == self else _rng.randf_range(0.8, 1.0))
			m._atk_cd = 0.0 if m == self else _rng.randf_range(0.4, 1.4)   # stagger the charges


# ------------------------------------------------------------------ shared helpers
func _sees_player() -> bool:
	return world.ray_first_solid(global_position, player.global_position) == null


## Escape direction: away and a little upward.
func _away(away: Vector2) -> Vector2:
	return (away.normalized() + Vector2(0, -0.3)).normalized()


## Stay within a band of the water column (fractions from the ice ceiling to the seabed).
func _keep_band(lo: float, hi: float) -> void:
	var band: Vector2 = world.layer_band(def, position.x, position.y)
	if band != Vector2.INF:                             # its own height layer (niches.py) instead
		if position.y < band.x:
			want_dir = Vector2(want_dir.x, absf(want_dir.y) + 0.25).normalized()
		elif position.y > band.y:
			want_dir = Vector2(want_dir.x, -absf(want_dir.y) - 0.25).normalized()
		return
	if world.ceil_y.is_empty():
		return
	var cx := clampi(int(position.x / world.TILE), 0, world.W - 1)
	var top: float = world.ceil_y[cx] * world.TILE
	var bot: float = world.surface[cx] * world.TILE
	var f := (position.y - top) / maxf(1.0, bot - top)
	if f < lo:
		want_dir = Vector2(want_dir.x, absf(want_dir.y) + 0.25).normalized()
	elif f > hi:
		want_dir = Vector2(want_dir.x, -absf(want_dir.y) - 0.25).normalized()


## Look-ahead: if the way ahead is blocked, pick the nearest clear pitch it is allowed to swim
## at on its current side; if every one is blocked, want to go back the other way (turn round).
## Chasing something rock is in the way of: follow world.nav's way round instead of
## pushing straight at it; and ease away from other creatures crowding this one.
const NAV_STATES := ["hunt", "attack", "interest"]
func _nav_chase() -> void:
	if not state in NAV_STATES or not is_instance_valid(player):
		return
	var b := body()
	var h := Vector2(b.y, b.y)
	var way: Vector2 = world.nav.route(self, global_position, player.global_position, h)
	if way != Vector2.ZERO:
		want_dir = way
	var push: Vector2 = world.nav.crowd(self, maxf(10.0, b.y * 2.0 + 6.0))
	if push != Vector2.ZERO:
		want_dir = (want_dir + push * 0.04).normalized()


func _avoid(delta: float) -> void:
	_avoid_t -= delta
	if _avoid_t <= 0.0:
		_avoid_t = 0.2
		var b := body()
		var look := b.x * 0.6 + 26.0 + speed * 0.4
		var climb := _f("climb", _f("tilt", 0.5))
		var side := face if want_dir.x * face >= 0.0 else -face
		var wp := clampf(atan2(want_dir.y, absf(want_dir.x)), -climb, climb)
		_clear_dir = Vector2(-side, 0)
		for k in [0.0, 0.25, -0.25, 0.5, -0.5, 0.8, -0.8, 1.2, -1.2]:
			var pa := wp + float(k) * climb
			if absf(pa) > climb + 0.01:
				continue
			var d := Vector2(cos(pa) * side, sin(pa))
			var tip := global_position + d * look
			if world.ray_first_solid(global_position, tip) == null \
					and world.box_free(tip, Vector2(6, minf(b.y + 4.0, 8.0))) \
					and world.box_free(tip + Vector2(0, b.y + 4.0), Vector2(4, 3)) \
					and world.box_free(tip - Vector2(0, b.y + 4.0), Vector2(4, 3)):
				_clear_dir = d
				break
	if want_dir.normalized().dot(_clear_dir) < 0.999:
		want_dir = _clear_dir


## Real-animal steering: the body always swims nose-first along a heading made of a facing
## (left / right) and a pitch that can never exceed `climb`. To reach something above or below
## it angles up / down while still travelling sideways; it only turns round (a quick flip, a
## loss of speed) once the goal has been behind it for `behind` seconds, and big animals then
## can't turn again for `flip_cd` seconds - so attacks come as passes and wide loops.
func _locomote(delta: float) -> void:
	if _free_to != Vector2.INF or not _body_clear(position):
		_unwedge(delta)
		return
	var climb := _f("climb", _f("tilt", 0.5))
	var tr := _f("turn", 1.0) * turn_k * delta
	_flip_cd -= delta
	if want_dir.x * face < -0.2 * want_dir.length():      # goal is behind
		_behind_t += delta
	else:
		_behind_t = 0.0
	if _behind_t > _f("behind", 0.4) and _flip_cd <= 0.0:
		_turn_round()
	var want_p := clampf(atan2(want_dir.y, absf(want_dir.x)), -climb, climb)
	if want_dir.x * face < 0.0:                          # behind but not committed yet: level out
		want_p *= 0.3
	_p = move_toward(_p, want_p, tr)
	heading = Vector2(cos(_p) * face, sin(_p))
	speed = move_toward(speed, want_speed, _f("accel", 20.0) * accel_k * delta)
	var v := heading * speed * delta + _knock * delta
	_knock = _knock.move_toward(Vector2.ZERO, 160.0 * delta)
	if v.length() < 0.001:
		return
	var np := position + v
	if _body_clear(np):
		position = np
		_blocked_t = 0.0
	else:
		_knock = Vector2.ZERO
		var nx := position + Vector2(v.x, 0)
		var ny := position + Vector2(0, v.y)
		if _body_clear(nx):
			position = nx
		elif _body_clear(ny):
			position = ny
		else:
			speed *= 0.5
		_blocked_t += delta
		if _blocked_t > 0.6:                             # wedged nose-first: turn round
			_turn_round(true)
			_avoid_t = 0.0
			_blocked_t = 0.0
	position.x = clampf(position.x, 16.0, world.W * world.TILE - 16.0)


## Quick flip to the other side, shedding some speed (heavier animals shed more).
func _turn_round(force := false) -> void:
	face = -face
	if not force and not _body_clear(position):
		face = -face                                     # no room to swing round here yet
		return
	_behind_t = 0.0
	_flip_cd = _f("flip_cd", 0.8)
	_p *= 0.5
	speed *= _f("turn_keep", 0.7)
	heading = Vector2(cos(_p) * face, sin(_p))


func _set_heading(d: Vector2) -> void:
	if absf(d.x) > 0.05:
		face = signf(d.x)
	var climb := _f("climb", _f("tilt", 0.5))
	_p = clampf(atan2(d.y, absf(d.x)), -climb, climb)
	heading = Vector2(cos(_p) * face, sin(_p))


## Lined up for an attack: facing the player and pitched as close as it can get.
func _aimed(to_p: Vector2) -> bool:
	if to_p.x * face <= 0.0:
		return false
	var climb := _f("climb", _f("tilt", 0.5))
	return absf(_p - clampf(atan2(to_p.y, absf(to_p.x)), -climb, climb)) < 0.12


## Inside a block (a hit, a flip next to a wall or a placed block): find the nearest place the
## whole body fits and glide there, ignoring terrain, then carry on.
func _unwedge(delta: float) -> void:
	if _free_to == Vector2.INF:
		_free_to = position
		var found := false
		for r in range(4, 120, 4):
			for k in 16:
				var p := position + Vector2.from_angle(k * TAU / 16.0) * r
				if _body_clear(p):
					_free_to = p
					found = true
					break
			if found:
				break
		if not found:
			face = -face                                     # last resort: try the other way round
			heading = Vector2(cos(_p) * face, sin(_p))
	position = position.move_toward(_free_to, maxf(40.0, speed) * delta)
	_knock = Vector2.ZERO
	if position.distance_to(_free_to) < 0.5:
		_free_to = Vector2.INF
		_p = clampf(_p - 0.2, -_f("climb", 0.5), _f("climb", 0.5))


func _body_clear(p: Vector2) -> bool:
	var b := body()
	var sx := signf(face) if face != 0.0 else 1.0
	var ax := Vector2(sx, 0).rotated(_p * sx)
	var c := p + ax * _f("body_off", 0.0) * absf(face)
	var L := b.x * maxf(0.4, absf(face))
	var n := maxi(1, int(ceil(L / 7.0)))
	var hh := minf(b.y, 7.5)
	for i in range(-n, n + 1):
		if not world.box_free(c + ax * (L * i / n), Vector2(3.0, hh)):
			return false
	return true


# ------------------------------------------------------------------ drawing
func _animate(delta: float) -> void:
	sprite.scale.x = face                                 # facing only changes in _turn_round
	_pitch = lerp_angle(_pitch, _p, 1.0 - exp(-6.0 * delta))
	sprite.rotation = _pitch * face
	var loop := int(def.get("swim_frames", 4))
	var effort := clampf(speed / maxf(1.0, _f("speed", 10.0)), 0.25, 3.0)
	_anim += _f("fps", 4.0) * (0.35 + 0.65 * effort) * delta
	var fr := int(_anim) % loop
	if _frame_over >= 0:
		fr = _frame_over
	sprite.frame = clampi(fr, 0, sprite.hframes - 1)
	var col := Color(1, 1, 1)
	if _dark > 0.0:
		col = col.lerp(Color(0.22, 0.3, 0.42, 0.45), _dark)
	sprite.modulate = Color(3, 3, 3) if _hurt_flash > 0.0 else col


func _draw() -> void:
	if _hp_show > 0.0 and hp < float(def.hp):
		var w := clampf(body().x * 0.8, 12.0, 40.0)
		var y := -body().y - 8.0
		draw_rect(Rect2(-w / 2, y, w, 2), Color(0.1, 0.05, 0.1, 0.8))
		draw_rect(Rect2(-w / 2, y, w * hp / float(def.hp), 2), Color(0.9, 0.25, 0.3))


# ------------------------------------------------------------------ combat
## A weapon swing hits if it comes within reach of the body axis (a capsule nose to tail).
## Generous: the capsule covers the whole drawn creature (fins and tail included), not just
## its solid body.
func hit_test(a: Vector2, b: Vector2) -> bool:
	var ax := axis()
	var c := centre()
	var f := _full()
	var L := maxf(body().x, f.x * 0.9) * maxf(0.6, absf(face))
	var pts := Geometry2D.get_closest_points_between_segments(a, b, c - ax * L, c + ax * L)
	return pts[0].distance_to(pts[1]) < maxf(body().y, f.y * 0.85) + 5.0


## Half the drawn frame (one animation frame, at the sprite's scale).
func _full() -> Vector2:
	if sprite == null or sprite.texture == null:
		return body()
	var w := float(sprite.texture.get_width()) / float(maxi(1, sprite.hframes))
	var h := float(sprite.texture.get_height()) / float(maxi(1, sprite.vframes))
	return Vector2(w, h) * 0.5 * sprite.scale.abs()


func hit_radius() -> float:
	return maxf(body().y + 5.0, _full().x * 0.85)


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
	_dark = 0.0
	match ai:
		"flock":
			_scare_pack(player.global_position - global_position)
		"stalker":
			anger = 20.0
			if state in ["cruise", "pass"]:
				_interest()
				state = "attack"
				_timer = 3.5
		"charger":
			anger = _f("chase_time", 9.0)
			_atk_cd = 0.0
			if state in ["cruise", "return"]:
				state = "turn"
				_timer = 2.0
			_rally()
		"pod":
			_alert_pod()
	if hp <= 0.0:
		world.creature_died(self)
		return true
	return false


## Eco hunt (eco_hunt.gd pointed `player` at the prey's mark): straight at it; the bite at the mouth
## goes through world.hurt_player, which hands it to the hunt (the prey is taken).
func _hunt_mark(to_p: Vector2, spd: float) -> void:
	want_dir = world.nav.dir(self, global_position, player.global_position, Vector2(body().y, body().y))
	want_speed = spd
	if to_p.length() < maxf(8.0, body().x * 0.6):
		world.hurt_player(0.0, global_position, self)
