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
	modulate.a = 1.0 if on_shift() else 0.0
	for i in count:
		var s := Sprite2D.new()
		s.texture = tex
		s.hframes = int(d.get("frames", 2))
		var off := Vector2(_rng.randf_range(-14, 14), _rng.randf_range(-7, 7))
		s.position = _leader + off
		add_child(s)
		_fish.append({"node": s, "off": off, "vel": Vector2.ZERO, "t": _rng.randf() * 2.0, "hp": float(d.hp)})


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
	modulate.a = move_toward(modulate.a, 1.0 if on_shift() else 0.0, delta * (1.5 if not Game.boss.is_empty() else 0.4))
	_panic -= delta
	var threat := player.global_position.distance_to(_leader) < (110.0 if _panic > 0.0 else 48.0)
	if threat:
		_target = _leader + (_leader - player.global_position).normalized() * 60.0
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
		var desired: Vector2 = ((_leader + f.off) - n.position).limit_length(1.0) * maxf(28.0, _speed * 1.4)
		var away := n.position - player.global_position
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
