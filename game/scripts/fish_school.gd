extends Node2D
## A small school of ambient fish. A leader wanders inside `area`; followers keep loose
## formation around it and scatter away from the player. School fish are "friendly":
## they never attack, can be speared (hit_segment) and drop their table on death.

var area := Rect2()
var player: Node2D
var _fish: Array = []
var _leader := Vector2.ZERO
var _leader_vel := Vector2.ZERO
var _target := Vector2.ZERO
var _rng := RandomNumberGenerator.new()
var def := {}
var world: Node2D
var _panic := 0.0
var _speed := 16.0          # cruise speed (fauna.json school.speed)
var _jitter := 0.0          # how often the school darts to a new heading (wrasse ~1.6/s)
# Living Ocean cycle: a school stays STAY s while you're near it, then swims off and fades; one that
# loses SHATTER of its fish scatters every way and fades. Either way it comes back full later,
# somewhere else out of sight (world._eco_cycle -> reseat).
const STAY := [120.0, 180.0]
const SHATTER := 0.7
const AWAY := [25.0, 45.0]   # seconds gone before it can come back
var _count0 := 0
var _stay := 150.0
var _seen_t := 0.0
var _gone := ""             # "" here / "leave" swimming off / "scatter" breaking up / "away" gone for now
var _ga := 1.0              # the leave / return fade
var _shift_a := 1.0         # the day / night fade
var back_at := 0.0          # world._eco_clock when it may come back
var under := false          # lives in the caves (else: h_up tiles over the seabed)
var h_up := 0.0
var home_x := 0.0
# Living Ocean part 9: a strike throws the nearby fish outward (they regroup over SCATTER_T s, the
# formation loose meanwhile); a school short of fish grows one back every REGROW s while calm, fading
# in at its edge, up to its full count (not after it starts to leave or shatter).
const SCATTER_T := 1.4
const SCATTER_R := 44.0
const REGROW := [18.0, 30.0]
var _scatter_t := 0.0
var _regrow_t := 0.0
var _regrow_at := 24.0


func setup(d: Dictionary, count: int, rect: Rect2, p: Node2D, seed_: int, w: Node2D) -> void:
	def = d
	world = w
	var tex: Texture2D = d.tex
	_rng.seed = seed_
	area = rect
	player = p
	_leader = w.unstick(rect.get_center(), Vector2(6, 4))
	var sp: Dictionary = d.get("school", {})
	_speed = float(sp.get("speed", 16.0))
	_jitter = float(sp.get("jitter", 0.0))
	_target = _random_point()
	_shift_a = 1.0 if on_shift() else 0.0
	modulate.a = _shift_a
	_count0 = count
	_stay = _rng.randf_range(STAY[0], STAY[1])
	var c := rect.get_center()
	home_x = c.x
	var sb: float = w.surface[clampi(int(c.x / w.TILE), 0, w.W - 1)] * w.TILE
	under = c.y > sb + w.TILE
	h_up = (sb - c.y) / w.TILE
	_add_fish(count)


func _add_fish(count: int) -> void:
	for i in count:
		var s := Sprite2D.new()
		s.texture = def.tex
		s.hframes = int(def.get("frames", 2))
		var off := Vector2(_rng.randf_range(-14, 14), _rng.randf_range(-7, 7))
		s.position = _leader + off
		add_child(s)
		_fish.append({"node": s, "off": off, "vel": Vector2.ZERO, "t": _rng.randf() * 2.0, "hp": float(def.hp)})


## A predator is after one of us (eco_hunt.gd): the school scatters from it like it does from you.
var _danger := Vector2.INF
var _danger_t := 0.0


func danger(from: Vector2) -> void:
	_danger = from
	_danger_t = 0.6


## A fish taken by a predator: a puff of blood, no drops, no remains.
func eaten(f: Dictionary, from: Vector2) -> void:
	var n: Sprite2D = f.node
	world.bleed(n.global_position, 3.0, (n.global_position - from).normalized() * 10.0)
	n.queue_free()
	_fish.erase(f)
	_panic = 3.0
	_burst(n.global_position - global_position)


## A strike at local point at: the fish round it burst outward; the school regroups.
func _burst(at: Vector2) -> void:
	_scatter_t = SCATTER_T
	_regrow_t = 0.0
	for o in _fish:
		var away: Vector2 = (o.node as Node2D).position - at
		var d := away.length()
		if d < SCATTER_R and d > 0.01:
			o.vel = (o.vel as Vector2) + away / d * 110.0 * (1.0 - d / (SCATTER_R * 1.4))


## One new fish fades in at the school's edge.
func _grow_one() -> void:
	var s := Sprite2D.new()
	s.texture = def.tex
	s.hframes = int(def.get("frames", 2))
	var off := Vector2(_rng.randf_range(-14, 14), _rng.randf_range(-7, 7))
	var edge := Vector2.from_angle(_rng.randf() * TAU) * 34.0
	s.position = world.unstick(_leader + edge, Vector2(3, 2))
	s.modulate.a = 0.0
	add_child(s)
	_fish.append({"node": s, "off": off, "vel": Vector2.ZERO, "t": _rng.randf() * 2.0, "hp": float(def.hp), "fade": true})
	world.eco_stats["school_grew"] = int(world.eco_stats.get("school_grew", 0)) + 1


## Where fish f is / is it still there (bait_ball.gd keeps no node per fish: it overrides these).
func fish_pos(f: Dictionary) -> Vector2:
	return (f.node as Node2D).global_position


func fish_vel(f: Dictionary) -> Vector2:
	return f.vel


func fish_ok(f: Dictionary) -> bool:
	return is_instance_valid(f.get("node"))


func is_away() -> bool:
	return _gone == "away"


## A new school arrives in this one's place (world._eco_cycle found a spot out of sight and picked a
## species from the area's school pool, often a different one): full count, fading in.
func reseat(rect: Rect2, d: Dictionary) -> void:
	def = d
	var sp: Dictionary = d.get("school", {"count": [4, 7]})
	_speed = float(sp.get("speed", 16.0))
	_jitter = float(sp.get("jitter", 0.0))
	_count0 = _rng.randi_range(int(sp.count[0]), int(sp.count[1]))
	_panic = 0.0
	area = rect
	_leader = world.unstick(rect.get_center(), Vector2(6, 4))
	_leader_vel = Vector2.ZERO
	_target = _random_point()
	_add_fish(_count0)
	_gone = ""
	_ga = 0.0
	_seen_t = 0.0
	_stay = _rng.randf_range(STAY[0], STAY[1])
	visible = true


func _go_away() -> void:
	for f in _fish:
		if is_instance_valid(f.node):
			f.node.queue_free()
	_fish.clear()
	_gone = "away"
	visible = false
	world.eco_stats.school_left += 1
	back_at = world._eco_clock + _rng.randf_range(AWAY[0], AWAY[1])


## Day / night schools (def `when`): out of their hours they fade away (world._cull hides them).
## Every school fades during a boss fight.
func on_shift() -> bool:
	if not Game.boss.is_empty():
		return false                              # a boss fight: every school scatters out of sight
	var w := str(def.get("when", "any"))
	return w == "any" or (w == "night") == Game.is_night()


func hit_segment(a: Vector2, b: Vector2, dmg: float) -> void:
	if modulate.a < 0.5:
		return                                    # faded out for the night (or the day)
	for f in _fish.duplicate():
		var n: Sprite2D = f.node
		if Geometry2D.get_closest_point_to_segment(n.global_position, a, b).distance_to(n.global_position) < 6.0:
			_hit_fish(f, a, dmg)


## Is any fish of the school within r px of p? (Shots that burst on contact, e.g. sand blobs.)
func touches(p: Vector2, r: float) -> bool:
	if modulate.a < 0.5:
		return false
	for f in _fish:
		if is_instance_valid(f.node) and (f.node as Sprite2D).global_position.distance_to(p) < r + 4.0:
			return true
	return false


## A round blast: every fish within r px of p is hit once.
func hit_circle(p: Vector2, r: float, dmg: float) -> void:
	if modulate.a < 0.5:
		return
	for f in _fish.duplicate():
		if is_instance_valid(f.node) and (f.node as Sprite2D).global_position.distance_to(p) < r + 4.0:
			_hit_fish(f, p, dmg)


func _hit_fish(f: Dictionary, from: Vector2, dmg: float) -> void:
	var n: Sprite2D = f.node
	f.hp -= dmg
	_panic = 3.0
	f.vel = (n.global_position - from).normalized() * 120.0
	Game.dealt(dmg)                         # DPS Meter
	Game.popup.emit(n.global_position + Vector2(0, -6), str(int(dmg)), Color(1, 0.85, 0.3))
	if f.hp <= 0.0:
		_burst(n.position)
		world.dust.puff(n.global_position, Vector2(0, -6), Color(0.95, 0.9, 1.0), 6)
		var fr := Vector2(n.texture.get_size()) / Vector2(maxi(1, n.hframes), maxi(1, n.vframes)) if n.texture else Vector2(8, 8)
		if "ghost" in str(def.get("name", "")):
			world.blood.shine(n.global_position, maxf(fr.x, fr.y) * 0.4, world.GHOST_GLOW)
		else:
			world.bleed(n.global_position, maxf(fr.x, fr.y) * 0.4, f.vel * 0.2)
		world.roll_drops(def.get("drops", []), n.global_position)
		world.spawn_remains(n.global_position, n, false)
		n.queue_free()
		_fish.erase(f)


## A wander target in open water (retries a few times to avoid points inside terrain).
func _random_point() -> Vector2:
	var p := Vector2.ZERO
	for i in 12:
		p = Vector2(_rng.randf_range(area.position.x, area.end.x), _rng.randf_range(area.position.y, area.end.y))
		if world == null or world.box_free(p, Vector2(6, 4)):
			return p
	return _leader


const ANIM_MAX := 8.0     # swim frames per second at most
var _tick := 0


func _process(delta: float) -> void:
	if _gone == "away":
		return
	_shift_a = move_toward(_shift_a, 1.0 if on_shift() else 0.0, delta * (1.5 if not Game.boss.is_empty() else 0.4))
	var seen0: bool = world._in_view(_leader, 64.0)
	if _gone == "":
		_ga = move_toward(_ga, 1.0, delta * 1.25)
		if seen0 and _shift_a > 0.5:
			_seen_t += delta
		if _count0 >= 3 and _fish.size() <= int(floor(_count0 * (1.0 - SHATTER))):
			_gone = "scatter"                           # most of the school is dead: the rest flee every way
			for f in _fish:
				f.vel = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(60.0, 90.0)
		elif _seen_t > _stay or _fish.is_empty():
			_gone = "leave"                             # its visit is over: off it goes, away from you
		elif _fish.size() < _count0 and _panic <= 0.0 and _danger_t <= 0.0:
			_regrow_t += delta
			if _regrow_t > _regrow_at:
				_regrow_t = 0.0
				_regrow_at = _rng.randf_range(REGROW[0], REGROW[1])
				_grow_one()
	else:
		_ga -= delta / (3.0 if _gone == "leave" else 2.0)
		if _ga <= 0.0:
			_go_away()
			return
	modulate.a = _shift_a * _ga
	if _gone == "scatter":
		for f in _fish:
			var n: Sprite2D = f.node
			var r: Array = world.slide_move(n.position, f.vel, Vector2(2, 1), delta)
			n.position = r[0]
			f.vel = (r[1] as Vector2) * (1.0 + 0.3 * delta)
			if absf(f.vel.x) > 2.0:
				n.flip_h = f.vel.x < 0.0
			f.t += delta * ANIM_MAX
			n.frame = int(f.t) % n.hframes
		return
	_panic -= delta
	_danger_t -= delta
	_scatter_t -= delta
	var th: Vector2 = player.global_position          # what it flees: you, or a hunting predator nearer still
	if _danger_t > 0.0 and _danger.distance_to(_leader) < th.distance_to(_leader):
		th = _danger
		_panic = maxf(_panic, 0.5)
	var threat := th.distance_to(_leader) < (110.0 if _panic > 0.0 else 48.0)
	if _gone == "leave":
		threat = true
		_target = _leader + (_leader - player.global_position).normalized() * 200.0
	elif threat:
		_target = _leader + (_leader - th).normalized() * 60.0
		_target = _target.clamp(area.position, area.end)
	elif _leader.distance_to(_target) < 8.0 or _rng.randf() < delta * _jitter:
		_target = _random_point()
	var want := (_target - _leader).normalized() * (maxf(45.0, _speed * 1.6) if threat else _speed)
	_leader_vel = _leader_vel.move_toward(want, (40.0 + _jitter * 40.0) * delta)
	var lr: Array = world.slide_move(_leader, _leader_vel, Vector2(3, 2), delta)
	_leader = lr[0]
	_leader_vel = lr[1]
	if lr[2]:
		_target = _random_point()       # leader hit the reef: pick somewhere else

	# Big schools and off-screen schools move each fish only every `step` frames (with step x delta),
	# staggered so the work spreads evenly; the swim animation is capped at ANIM_MAX frames a second.
	_tick += 1
	var seen: bool = world._in_view(_leader, 64.0)
	var step := (1 if _fish.size() <= 6 else 2) if seen else 4
	var fd := delta * step
	for fi in _fish.size():
		if (fi + _tick) % step != 0:
			continue
		var f = _fish[fi]
		var n: Sprite2D = f.node
		var loose := 1.0 + 1.6 * clampf(_scatter_t / SCATTER_T, 0.0, 1.0)    # loose while it regroups
		var desired: Vector2 = ((_leader + f.off * loose) - n.position).limit_length(1.0) * maxf(28.0, _speed * 1.4)
		if f.get("fade", false):
			n.modulate.a = move_toward(n.modulate.a, 1.0, fd)
			if n.modulate.a >= 1.0:
				f.erase("fade")
		var away := n.position - th
		if away.length() < 36.0:
			desired += away.normalized() * 90.0
		f.vel = (f.vel as Vector2).move_toward(desired, 90.0 * fd)
		var half := Vector2(maxf(1.5, n.texture.get_width() / (2.0 * n.hframes) - 2.0), maxf(1.0, n.texture.get_height() / 2.0 - 2.0))
		if seen:
			n.position = world.unstick(n.position, half)
		var r: Array = world.slide_move(n.position, f.vel, half, fd)
		n.position = r[0]
		f.vel = r[1]
		if r[2]:                                    # wedged on terrain: slip up and over it
			f.vel += Vector2(0, -24.0) if n.position.y > _leader.y - 4.0 else Vector2(0, 24.0)
			if n.position.distance_to(_leader) > 60.0:
				n.position = world.unstick(_leader + (f.off as Vector2), half)   # lost the school: rejoin
		if absf(f.vel.x) > 2.0:
			n.flip_h = f.vel.x < 0.0
		f.t += fd * minf(ANIM_MAX, 5.0 + (f.vel as Vector2).length() * 0.15)
		if seen:
			n.frame = int(f.t) % n.hframes
