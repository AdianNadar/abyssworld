extends Node2D
## The Dead Swarm: boss #2 (art/creatures/dead_swarm.py -> dead_swarm.json). Summoned by holding
## an Empty Ghost Pearl up for 5 s at night above The Wrecks (interact.gd -> world.summon_boss).
##
## One node runs the whole swarm: the pulsing pearl core (this node's position) and every ghost
## round it (`units`, plain dictionaries, drawn here with their glow maps on an additive layer).
## It lives under fish_root, so every weapon's hit_segment reaches the ghosts (each dies in one
## hit, and the core sends out another of that kind RESPAWN s later), and in the "creatures" group
## so hits on the core (hit_test / hurt) damage the boss. Only the core can be hurt, at any time.
##
##   rise    the pearl floats up out of your hand and the ghosts pour out of it
##   swarm   the core drifts round you at ~8 blocks; the ghosts school round the core, and every
##           few seconds a coordinated strike goes in, two patterns at once:
##             pack   2-3 damned fish spread round you, eyes flaring, then ram through together
##             snap   1-2 vengeful snappers close in, jaws open, and lunge
##             cloud  a cloud of wrecked minis rushes in and swirls round you (minis always sting)
##           after CALM s of this, attack 1 and attack 2 take turns:
##   volley  (attack 1) 70% of the swarm fades into the core, which stops still; 3 times a side
##           of the screen fills with ghost-light and a wave of fused ghost masses (amalgams)
##           crosses the screen at you. Then the faded ghosts come back out.
##   blob    (attack 2) every ghost streams into one living blob with its own health that
##           follows you, wobbling and shedding fish that rejoin it. Hitting it (`_proxy`, a
##           dead_swarm_part.gd node) knocks fish loose; break it and they all fly back to the
##           core. The core sits still the whole time. Lasts until the blob is broken.
##   merge   at half health: every ghost fuses round the core into the shark
##   shark   a ghost shark twice a bull shark's size. Tell, charge, bite; after every hit (yours
##           or its) it bursts away and reappears on another side, its nose BLINK px from you.
##           It shrinks with its health until only the core is left:
##   bare    the core alone, pulsing hard; one more hit:
##   pop     it cracks and shatters, the shards are pulled back together into the Vengeful
##           Ghost Pearl (the drop), and the fight is won (world.swarm_defeated).

const CALM := 8.0
const RESPAWN := Vector2(1.6, 3.2)
const VOLLEY_FADE := 0.7               # share of the swarm that fades out for attack 1
const VOLLEYS := 3
const WAVE := 2.0                      # s per volley wave (warning + flight)
const WARN := 0.85
const BLINK := 56.0                    # 7 blocks
const CORE_R := 8.0
const SHARK_PITCH := 0.6               # the shark's body tilts at most this far (rad) off level
const GHOST := Color(0.75, 0.86, 0.92)
const KIND := {                        # orbit radius, orbit speed, hit radius, fps
	"damned_fish": {"r": Vector2(28, 56), "w": 1.0, "rad": 5.0, "fps": 8.0},
	"wrecked_mini": {"r": Vector2(14, 36), "w": 1.7, "rad": 3.5, "fps": 10.0},
	"vengeful_snapper": {"r": Vector2(42, 68), "w": 0.65, "rad": 8.0, "fps": 6.0},
}

var def: Dictionary
var world: Node2D
var player: Node2D
var hp := 3600.0
var max_hp := 3600.0
var phase := "rise"
var units: Array = []                  # {k, pos, vel, mode, alpha, dead, rt, a, r, w, ph, t, timer, dir, hit, off}
var shots: Array = []                  # amalgams {pos, vel, t, dead}
var blob := {}
var volley := {}
var shark := {}
var _pt := 0.0                         # time in the phase
var _t := 0.0
var _calm := CALM
var _next := "volley"
var _strike := 3.0
var _rng := RandomNumberGenerator.new()
var _tex := {}                         # kind -> {tex, glow, n, fw, fh}
var _udef := {}
var _flash := 0.0
var _home := Vector2.ZERO              # where the core is heading
var _orbit := 0.0
var _motes: Array = []                 # {pos, vel, t, life, col}
var _shards: Array = []                # pop: {pos, vel, home}
var _proxy: Node2D = null
var _seen := {}
var _fish: Array = []                  # (fish_root scans read this of schools; the swarm has none)
var glow: Node2D
var light: PointLight2D


## Its ghosts drift through rock, so world.hurt_player lets their hits through walls.
func is_swarm() -> bool:
	return true


func setup(w: Node2D, d: Dictionary, pos: Vector2, seed_: int) -> void:
	world = w
	player = w.player
	def = d
	_rng.seed = seed_
	max_hp = float(d.hp)
	hp = max_hp
	position = pos
	_home = pos + Vector2(0, -30)
	add_to_group("creatures")
	z_index = 3
	for k in d.units:
		var ud: Dictionary = Game.creatures[k]
		_udef[k] = ud
		_tex[k] = _sheet("res://" + str(ud.file), int(ud.frames))
	_tex["core"] = _sheet("res://%score.png" % d.parts, 2)
	_tex["amalgam"] = _sheet("res://%samalgam.png" % d.parts, 4)
	_tex["shark"] = _sheet("res://%sshark.png" % d.parts, 7)
	glow = Node2D.new()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = add
	glow.z_index = 1
	glow.draw.connect(_draw_glow)
	add_child(glow)
	light = PointLight2D.new()
	light.texture = world._light_tex
	light.color = Color(0.78, 0.7, 1.0)
	light.energy = 0.0
	light.texture_scale = 2.2
	add_child(light)
	for k in d.units:
		for i in int(d.units[k]):
			var u := _unit(k)
			u.dead = true                                      # they pour out of the pearl during "rise"
			u.rt = 0.4 + i * 0.05 + _rng.randf() * 1.4
			units.append(u)
	Game.encounter(def)


func _sheet(path: String, n: int) -> Dictionary:
	var t: Texture2D = load(path)
	var gp := path.replace(".png", "_glow.png")
	return {"tex": t, "glow": load(gp) if ResourceLoader.exists(gp) else null, "n": n,
			"fw": t.get_width() / n, "fh": t.get_height()}


func _unit(k: String) -> Dictionary:
	var kd: Dictionary = KIND[k]
	var rr: Vector2 = kd.r
	return {"k": k, "pos": position, "vel": Vector2.ZERO, "mode": "school", "alpha": 0.0, "dead": false, "rt": 0.0,
			"a": _rng.randf() * TAU, "r": _rng.randf_range(rr.x, rr.y), "w": float(kd.w) * _rng.randf_range(0.8, 1.2),
			"ph": _rng.randf() * TAU, "t": _rng.randf() * 3.0, "timer": 0.0, "dir": Vector2.RIGHT, "hit": false,
			"off": Vector2.ZERO, "face": 1.0}


func _go(p: String) -> void:
	phase = p
	_pt = 0.0


# ================================================================== tick
func _process(delta: float) -> void:
	_t += delta
	_pt += delta
	_flash = maxf(0.0, _flash - delta)
	match phase:
		"rise": _tick_rise(delta)
		"swarm": _tick_swarm(delta)
		"volley": _tick_volley(delta)
		"blob": _tick_blob(delta)
		"merge": _tick_merge(delta)
		"shark": _tick_shark(delta)
		"bare": _tick_bare(delta)
		"pop": _tick_pop(delta)
	if phase in ["rise", "swarm", "volley", "blob", "merge"]:
		_tick_units(delta)
	_tick_shots(delta)
	_tick_motes(delta)
	var beat := 0.5 + 0.5 * sin(_t * TAU * (1.1 if phase != "bare" else 2.6))
	light.energy = minf(1.0, _pt / 1.5 if phase == "rise" else 1.0) * (0.7 + 0.5 * beat) + _flash * 4.0
	queue_redraw()
	glow.queue_redraw()


func _tick_rise(delta: float) -> void:
	position = position.move_toward(_home, 30.0 * delta)
	_respawn(delta)                                          # the ghosts pour out of the pearl
	if _pt >= 3.2:
		_go("swarm")
		_calm = CALM
		_strike = 1.5


## The core keeps about 8 blocks from you, circling slowly.
func _drift(delta: float) -> void:
	_orbit += delta * 0.35
	var pp: Vector2 = player.global_position
	var want := pp + Vector2(cos(_orbit) * 64.0, -18.0 + sin(_orbit * 0.7) * 26.0)
	position = position.move_toward(want, 52.0 * delta * clampf(position.distance_to(want) / 30.0, 0.2, 1.4))


func _tick_swarm(delta: float) -> void:
	_drift(delta)
	_respawn(delta)
	_strike -= delta
	if _strike <= 0.0:
		_strike = _rng.randf_range(2.0, 3.0)
		_coordinate()
	_calm -= delta
	if _calm <= 0.0:
		if _next == "volley":
			_start_volley()
		else:
			_start_blob()


func _respawn(delta: float) -> void:
	for u in units:
		if u.dead:
			u.rt -= delta
			if u.rt <= 0.0:
				_emerge(u)


func _emerge(u: Dictionary) -> void:
	u.dead = false
	u.mode = "emerge"
	u.pos = position
	u.alpha = 0.0
	u.timer = 0.6
	u.hit = false
	u.vel = Vector2.from_angle(_rng.randf() * TAU) * 70.0


# ------------------------------------------------------------------ coordinated strikes
func _coordinate() -> void:
	var plans := [["pack", "cloud"], ["snap", "cloud"], ["pack", "snap"]]
	var plan: Array = plans[_rng.randi() % plans.size()]
	var base := _rng.randf() * TAU
	for p in plan:
		match p:
			"pack":                                        # damned fish spread round you, then ram together
				var pick := _free("damned_fish", _rng.randi_range(2, 3))
				for i in pick.size():
					var u: Dictionary = pick[i]
					u.mode = "tell"
					u.dir = Vector2.from_angle(base + i * TAU / pick.size())
					u.timer = 0.8
					u.off = Vector2(60.0, 0)
			"snap":
				var pick := _free("vengeful_snapper", _rng.randi_range(1, 2))
				for i in pick.size():
					var u: Dictionary = pick[i]
					u.mode = "tell"
					u.dir = Vector2.from_angle(base + PI * 0.5 + i * PI)
					u.timer = 0.6
					u.off = Vector2(40.0, 0)
			"cloud":
				for u in _free("wrecked_mini", _rng.randi_range(6, 10)):
					u.mode = "swirl"
					u.timer = 1.8
					u.hit = false


func _free(k: String, n: int) -> Array:
	var out := []
	var pool := units.filter(func(u): return u.k == k and not u.dead and u.mode == "school")
	pool.shuffle()
	for i in mini(n, pool.size()):
		out.append(pool[i])
	return out


# ------------------------------------------------------------------ units
func _tick_units(delta: float) -> void:
	var pp: Vector2 = player.global_position
	for u in units:
		if u.dead:
			continue
		u.t += delta
		u.timer -= delta
		var kd: Dictionary = KIND[u.k]
		var ud: Dictionary = _udef[u.k]
		var spd := float(ud.speed)
		var burst := float(ud.burst)
		var want := Vector2.ZERO
		var acc := 300.0
		match u.mode:
			"school":
				u.alpha = minf(1.0, u.alpha + delta * 2.0)
				var tg: Vector2 = position + Vector2.from_angle(u.a + _t * u.w) * u.r * (1.0 + 0.14 * sin(_t * 1.3 + u.ph))
				want = ((tg - u.pos) * 3.0).limit_length(spd * 1.7)
			"emerge":
				u.alpha = minf(1.0, u.alpha + delta * 2.5)
				want = u.vel
				if u.timer <= 0.0:
					u.mode = "school" if phase != "blob" else "gather"
			"tell":                                         # get in place beside you, eyes flaring
				var tg: Vector2 = pp + u.dir * u.off.x
				want = ((tg - u.pos) * 4.0).limit_length(burst * 0.9)
				acc = 500.0
				if u.timer <= 0.0:
					u.mode = "strike"
					u.hit = false
					u.timer = 0.75 if u.k == "damned_fish" else 0.5
					u.vel = (pp - u.pos).normalized() * burst
			"strike":                                       # straight through you (snappers home a little)
				want = u.vel
				if u.k == "vengeful_snapper" and u.timer > 0.25:
					want = (pp - u.pos).normalized() * burst
					acc = 700.0
				_touch(u, float(ud.damage), float(kd.rad) + 4.0)
				if u.timer <= 0.0:
					u.mode = "school"
			"swirl":                                        # the mini cloud: round and round you
				var tg: Vector2 = pp + Vector2.from_angle(u.a + _t * 5.0) * (10.0 + 6.0 * sin(u.ph + _t * 3.0))
				want = ((tg - u.pos) * 5.0).limit_length(burst)
				acc = 600.0
				if u.timer <= 0.0:
					u.mode = "school"
			"fade":                                         # attack 1: drawn back into the core
				u.alpha = maxf(0.0, u.alpha - delta * 1.6)
				want = ((position - u.pos) * 2.0).limit_length(burst)
				if u.alpha <= 0.0:
					u.mode = "hidden"
			"hidden":
				u.pos = position
				u.vel = Vector2.ZERO
				continue
			"gather", "fling":                              # attack 2: into the blob (flung bits come back)
				u.alpha = minf(1.0, u.alpha + delta * 2.0)
				if u.mode == "fling" and u.timer > 0.0:
					want = u.vel
					acc = 120.0
				elif not blob.is_empty():
					want = ((blob.pos - u.pos) * 4.0).limit_length(200.0)
					acc = 700.0
					if u.pos.distance_to(blob.pos) < _blob_r() * 0.6:
						u.mode = "blob"
						u.off = (u.pos - blob.pos).limit_length(_blob_r() * 0.6)
			"blob":
				var r := _blob_r()
				u.off = u.off.rotated(delta * u.w * 0.9)
				u.off = u.off.limit_length(r * 0.7)
				u.pos = blob.pos + u.off + Vector2(sin(_t * 3.0 + u.ph), cos(_t * 2.3 + u.ph)) * 2.0
				u.vel = blob.vel + u.off.orthogonal().normalized() * 20.0
				continue
			"scatter", "merge":
				if u.mode == "scatter" and u.timer > 0.0:
					want = u.vel
					acc = 100.0
				else:
					want = ((position - u.pos) * 3.0).limit_length(220.0)
					acc = 600.0
					if u.mode == "scatter":
						u.mode = "school"
					elif u.pos.distance_to(position) < 6.0:
						u.mode = "hidden"
		u.vel = u.vel.move_toward(want, acc * delta)
		u.pos += u.vel * delta
		if absf(u.vel.x) > 6.0:
			u.face = signf(u.vel.x)
		if u.k == "wrecked_mini" and u.mode in ["school", "swirl"]:
			_touch(u, float(ud.damage), float(kd.rad) + 3.0)      # minis sting on any touch
		if not _seen.has(u.k) and u.pos.distance_to(pp) < 40.0:
			_seen[u.k] = true
			Game.encounter(ud)


func _touch(u: Dictionary, dmg: float, r: float) -> void:
	if u.alpha < 0.5 or u.hit:
		return
	if u.pos.distance_to(player.global_position) < r + 4.0:
		u.hit = u.mode == "strike"
		world.hurt_player(dmg, u.pos, self)


## A weapon swing / shot along a-b: every ghost it touches dies (one hit each); amalgams burst.
func hit_segment(a: Vector2, b: Vector2, _dmg: float) -> void:
	for u in units:
		if u.dead or u.alpha < 0.4 or u.mode in ["hidden", "blob", "merge"]:
			continue
		var rad := float(KIND[u.k].rad) + 2.0
		if Geometry2D.get_closest_point_to_segment(u.pos, a, b).distance_to(u.pos) < rad:
			_kill(u)
	for s in shots:
		if not s.dead and Geometry2D.get_closest_point_to_segment(s.pos, a, b).distance_to(s.pos) < 9.0:
			s.dead = true
			_burst(s.pos, 10, Color(0.8, 0.95, 1.0))


func _kill(u: Dictionary) -> void:
	u.dead = true
	u.rt = _rng.randf_range(RESPAWN.x, RESPAWN.y)
	_burst(u.pos, 7 if u.k != "wrecked_mini" else 3, Color(0.75, 1.0, 0.9) if u.k == "wrecked_mini" else Color(0.9, 0.85, 1.0))
	if not _seen.has(u.k):
		_seen[u.k] = true
		Game.encounter(_udef[u.k])


func _burst(p: Vector2, n: int, c: Color) -> void:
	for i in n:
		_motes.append({"pos": p, "vel": Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(15, 55),
				"t": 0.0, "life": _rng.randf_range(0.4, 0.9), "col": c})


func _tick_motes(delta: float) -> void:
	for m in _motes:
		m.t += delta
		m.vel *= 1.0 - 2.5 * delta
		m.pos += m.vel * delta
	_motes = _motes.filter(func(m): return m.t < m.life)


# ================================================================== attack 1: volley
func _start_volley() -> void:
	_go("volley")
	_next = "blob"
	var live := units.filter(func(u): return not u.dead)
	live.shuffle()
	for i in int(live.size() * VOLLEY_FADE):
		live[i].mode = "fade"
	for u in units:
		if u.mode in ["tell", "strike", "swirl"]:
			u.mode = "school"
	volley = {"n": 0, "t": -1.0, "side": -1, "fired": false, "dir": Vector2.ZERO}


func _tick_volley(delta: float) -> void:
	volley.t += delta
	if volley.t < 0.0:
		return
	if volley.n >= VOLLEYS:
		if volley.t > 1.0:                                     # the faded ghosts come back out
			for u in units:
				if u.mode in ["hidden", "fade"] and not u.dead:
					_emerge(u)
			_go("swarm")
			_calm = CALM
			_strike = 2.0
		return
	if volley.side < 0:                                       # pick a side of the screen (never the same twice)
		var s := _rng.randi() % 4
		if s == int(volley.get("last", -1)):
			s = (s + 1 + _rng.randi() % 3) % 4
		volley.side = s
		volley.last = s
		volley.dir = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP][s]
		volley.fired = false
	if volley.t >= WARN and not volley.fired:
		volley.fired = true
		_fire_wave(volley.dir)
	if volley.t >= WAVE:
		volley.n += 1
		volley.t = 0.0
		volley.side = -1


func _half_view() -> Vector2:
	return get_viewport_rect().size / 2.0 / world.cam.zoom


func _fire_wave(side: Vector2) -> void:
	var pp: Vector2 = player.global_position
	var hv := _half_view()
	var perp := side.orthogonal()
	var reach := (hv.x if side.x != 0.0 else hv.y) + 18.0
	var span := (hv.y if side.x != 0.0 else hv.x) * 0.8
	var n := 5
	for i in n:
		var k := (i - (n - 1) / 2.0) / ((n - 1) / 2.0)
		var from := pp + side * reach + perp * k * span + perp * _rng.randf_range(-6, 6)
		var aim := pp + perp * k * span * 0.35                      # they close in on you as they cross
		shots.append({"pos": from, "vel": (aim - from).normalized() * 190.0, "t": -0.08 * absf(k), "dead": false,
				"ph": _rng.randf() * TAU})
	world._shake = maxf(world._shake, 0.25)


func _tick_shots(delta: float) -> void:
	var pp: Vector2 = player.global_position
	for s in shots:
		s.t += delta
		if s.t < 0.0:
			continue
		s.pos += s.vel * delta
		if s.pos.distance_to(pp) < 11.0:
			world.hurt_player(float(def.volley_damage), s.pos, self)
			s.dead = true
			_burst(s.pos, 8, Color(0.8, 0.95, 1.0))
		if s.t > 3.5:
			s.dead = true
	shots = shots.filter(func(s): return not s.dead)


# ================================================================== attack 2: blob
func _start_blob() -> void:
	_go("blob")
	_next = "volley"
	var pp: Vector2 = player.global_position
	blob = {"pos": position + (pp - position).normalized() * 24.0, "vel": Vector2.ZERO, "hp": float(def.blob_hp),
			"max": float(def.blob_hp), "lobes": [], "shed": 0.6, "hit_t": 0.0}
	for i in 9:
		var a := i * TAU / 9.0
		blob.lobes.append({"rest": Vector2.from_angle(a), "p": blob.pos, "v": Vector2.ZERO, "ph": _rng.randf() * TAU})
	for u in units:                                          # every ghost becomes part of it
		if u.dead:
			_emerge(u)
		u.mode = "gather"
	_proxy = Node2D.new()
	_proxy.set_script(preload("res://scripts/dead_swarm_part.gd"))
	add_child(_proxy)
	_proxy.setup(self)


func _blob_r() -> float:
	if blob.is_empty():
		return 0.0
	return 26.0 * (0.6 + 0.4 * blob.hp / blob.max)


func _tick_blob(delta: float) -> void:
	var pp: Vector2 = player.global_position
	blob.hit_t = maxf(0.0, blob.hit_t - delta)
	var want: Vector2 = (pp - blob.pos).normalized() * (46.0 if _pt > 1.2 else 10.0)
	blob.vel = blob.vel.move_toward(want, 90.0 * delta)
	blob.pos += blob.vel * delta
	_proxy.global_position = blob.pos
	var r := _blob_r()
	for l in blob.lobes:                                     # springy lobes lag behind and wobble: fluid
		var tg: Vector2 = blob.pos + (l.rest as Vector2).rotated(_t * 0.6) * r * (0.55 + 0.18 * sin(_t * 2.2 + l.ph))
		l.v += (tg - l.p) * 40.0 * delta
		l.v *= 1.0 - 4.0 * delta
		l.p += l.v * delta
	blob.shed -= delta                                       # a bit breaks off now and then, and swims back
	if blob.shed <= 0.0:
		blob.shed = _rng.randf_range(0.4, 0.9)
		_fling(1, Vector2.from_angle(_rng.randf() * TAU))
	if _pt > 1.2 and pp.distance_to(blob.pos) < r * 0.85 + 6.0:
		world.hurt_player(float(def.blob_damage), blob.pos, self)


func _fling(n: int, dir: Vector2) -> void:
	var inside := units.filter(func(u): return u.mode == "blob")
	inside.shuffle()
	for i in mini(n, inside.size()):
		var u: Dictionary = inside[i]
		u.mode = "fling"
		u.timer = _rng.randf_range(0.35, 0.6)
		u.vel = dir.rotated(_rng.randf_range(-0.8, 0.8)) * _rng.randf_range(80, 130)


## The blob was hit (via the proxy). Fish come loose; at 0 it breaks apart.
func blob_hurt(amount: float, from: Vector2, knock: float) -> void:
	if blob.is_empty() or _pt < 1.2:
		return
	blob.hp -= amount
	blob.hit_t = 0.1
	blob.vel += (blob.pos - from).normalized() * (30.0 + knock * 0.5)
	Game.dealt(amount)                         # DPS Meter
	Game.popup.emit(blob.pos + Vector2(0, -_blob_r() - 4), str(int(amount)), Color(0.85, 0.85, 1.0))
	_fling(3, (blob.pos - from).normalized())
	if blob.hp <= 0.0:
		_break_blob()


func _break_blob() -> void:
	for u in units:
		if not u.dead:
			u.mode = "scatter"
			u.timer = _rng.randf_range(0.5, 0.9)
			u.vel = (u.pos - blob.pos).normalized().rotated(_rng.randf_range(-0.4, 0.4)) * _rng.randf_range(120, 190)
	_burst(blob.pos, 24, Color(0.85, 0.9, 1.0))
	world._shake = maxf(world._shake, 0.4)
	_end_blob()
	_go("swarm")
	_calm = CALM
	_strike = 2.5


func _end_blob() -> void:
	blob = {}
	if is_instance_valid(_proxy):
		_proxy.queue_free()
	_proxy = null


# ================================================================== half health: the shark
func _start_merge() -> void:
	_go("merge")
	shots.clear()
	if not blob.is_empty():
		_end_blob()
	for u in units:
		if u.dead:
			_emerge(u)
		u.mode = "merge"
	world._shake = maxf(world._shake, 0.6)


func _tick_merge(_delta: float) -> void:
	position = position.move_toward(player.global_position + Vector2(0, -50), 20.0 * _delta)
	if _pt >= 2.4:
		for u in units:
			u.dead = true
			u.mode = "hidden"
			u.rt = 9999.0
		var to: Vector2 = player.global_position - position
		shark = {"state": "form", "t": 0.0, "dir": to.normalized() if to != Vector2.ZERO else Vector2.RIGHT,
				"vel": Vector2.ZERO, "alpha": 1.0, "grow": 0.0, "misses": 0, "ang": (position - player.global_position).angle(),
				"bit": false, "frame": 0.0}
		_burst(position, 40, Color(0.9, 0.9, 1.0))
		world._shake = 1.0
		_go("shark")


func _shark_s() -> float:
	var k := clampf((hp - 1.0) / (max_hp * 0.5 - 1.0), 0.0, 1.0)
	return lerpf(0.3, 1.0, k) * minf(1.0, 0.25 + shark.get("grow", 1.0) * 0.75)


func _mouth() -> Vector2:
	return position + Vector2.from_angle(_shark_ang()) * 80.0 * _shark_s()


func _tick_shark(delta: float) -> void:
	var pp: Vector2 = player.global_position
	shark.t += delta
	var to: Vector2 = pp - position
	var s := _shark_s()
	shark.frame += delta * (6.0 + shark.vel.length() / 25.0)
	match shark.state:
		"form":
			shark.grow = minf(1.0, shark.t / 0.9)
			shark.dir = shark.dir.slerp(to.normalized(), minf(1.0, 3.0 * delta))
			if shark.t >= 1.0:
				_shark_state("tell")
		"appear":
			shark.alpha = minf(1.0, shark.t / 0.35)
			shark.dir = to.normalized()
			if shark.t >= 0.35:
				_shark_state("tell")
		"tell":                                              # eyes flare, it draws back a little
			shark.dir = shark.dir.slerp(to.normalized(), minf(1.0, 6.0 * delta))
			shark.vel = shark.vel.move_toward(-shark.dir * 25.0, 200.0 * delta)
			if shark.t >= 0.45:
				_shark_state("charge")
				shark.bit = false
				shark.vel = shark.dir * 90.0
		"charge":
			var turn := 1.3 * delta
			shark.dir = shark.dir.rotated(clampf(shark.dir.angle_to(to), -turn, turn))
			shark.dir = Vector2.from_angle(_shark_ang())          # never steeper than it can be drawn
			shark.vel = shark.vel.move_toward(shark.dir * 230.0, 420.0 * delta)
			if not shark.bit and _mouth().distance_to(pp) < 12.0 * s + 6.0:
				shark.bit = true
				world.hurt_player(float(def.shark_damage), _mouth(), self)
				_shark_state("bite")
			elif _in_body(pp, 4.0):
				world.hurt_player(float(def.shark_contact), position, self)
			if shark.state == "charge" and (shark.t > 1.6 or (to.dot(shark.dir) < -60.0 and shark.t > 0.4)):
				shark.misses += 1
				_shark_state("vanish" if shark.misses >= 2 else "turn")
		"bite":                                              # jaws shut on you, then it's gone
			shark.vel = shark.vel.move_toward(Vector2.ZERO, 300.0 * delta)
			if shark.t >= 0.25:
				_shark_state("vanish")
		"turn":
			shark.vel = shark.vel.move_toward(Vector2.ZERO, 300.0 * delta)
			var tr := 3.0 * delta
			shark.dir = shark.dir.rotated(clampf(shark.dir.angle_to(to), -tr, tr))
			if shark.t >= 0.6:
				_shark_state("charge")
				shark.vel = shark.dir * 60.0
				shark.bit = false
		"struck":                                            # you hit it: a flinch, then it bursts away
			shark.vel = shark.vel.move_toward(Vector2.ZERO, 400.0 * delta)
			if shark.t >= 0.15:
				_shark_state("vanish")
		"vanish":
			shark.alpha = maxf(0.0, 1.0 - shark.t / 0.3)
			shark.vel *= 1.0 - 4.0 * delta
			if shark.t >= 0.3:                               # another side, another angle: nose BLINK px from you
				var side := 1.0 if cos(shark.ang) < 0.0 else -1.0   # usually the other side; else a new height
				if _rng.randf() < 0.25:
					side = -side
				var a: float = (0.0 if side > 0.0 else PI) + _rng.randf_range(-SHARK_PITCH, SHARK_PITCH)
				if absf(angle_difference(a, shark.ang)) < 0.35:
					a += 0.5 if a < shark.ang else -0.5      # same spot as last time: shift it
				shark.ang = a
				shark.dir = -Vector2.from_angle(a)
				position = pp + Vector2.from_angle(a) * (BLINK + 80.0 * s)
				shark.vel = Vector2.ZERO
				shark.misses = 0
				_burst(position, 14, Color(0.85, 0.9, 1.0))
				_shark_state("appear")
	position += shark.vel * delta


func _shark_state(st: String) -> void:
	if shark.state != "vanish" and st == "vanish":
		_burst(position, 26, Color(0.85, 0.9, 1.0))
	shark.state = st
	shark.t = 0.0


## Is p inside the shark's body (an ellipse along its heading), grown by `pad`?
func _in_body(p: Vector2, pad: float) -> bool:
	var s := _shark_s()
	var l: Vector2 = (p - position).rotated(-_shark_ang())
	return pow(l.x / (78.0 * s + pad), 2) + pow(l.y / (18.0 * s + pad), 2) < 1.0


## The drawn heading of the shark (pitch limited like the sprite).
func _shark_ang() -> float:
	var d: Vector2 = shark.dir
	var pitch := clampf(atan2(d.y, maxf(absf(d.x), 0.01)), -SHARK_PITCH, SHARK_PITCH)
	return pitch if d.x >= 0.0 else PI - pitch


func _tick_bare(delta: float) -> void:
	position = position.move_toward(player.global_position + Vector2(0, -30), 12.0 * delta)


func _start_bare() -> void:
	hp = 1.0
	Game.boss_hp(hp)
	_burst(position, 50, Color(0.85, 0.9, 1.0))
	for i in 18:                                             # the last of the shark peels away
		_motes.append({"pos": position + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(4, 40),
				"vel": Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(30, 80), "t": 0.0,
				"life": _rng.randf_range(0.8, 1.4), "col": Color(0.75, 0.86, 0.92)})
	shark = {}
	world._shake = maxf(world._shake, 0.8)
	_go("bare")


# ================================================================== the end
func _start_pop() -> void:
	hp = 0.0
	Game.boss_hp(0.0)
	_go("pop")
	_flash = 0.2


func _tick_pop(_delta: float) -> void:
	if _pt < 0.7:                                            # cracked, shuddering
		world._shake = maxf(world._shake, 0.3)
		return
	if _shards.is_empty() and _pt < 1.0:
		var b := Node2D.new()
		b.set_script(preload("res://scripts/blast.gd"))
		b.position = global_position
		world.add_child(b)
		b.setup(50.0, false, Color(0.8, 0.7, 1.0))
		world._shake = 1.2
		for i in 14:
			_shards.append({"pos": position, "vel": Vector2.from_angle(i * TAU / 14.0 + _rng.randf() * 0.3) * _rng.randf_range(60, 110)})
		_burst(position, 30, Color(0.9, 0.85, 1.0))
	for s in _shards:
		if _pt < 1.4:
			s.vel *= 1.0 - 4.0 * _delta
		else:                                                # pulled back together
			s.vel = s.vel.move_toward((position - s.pos) * 6.0, 900.0 * _delta)
		s.pos += s.vel * _delta
	if _pt >= 2.4:
		_flash = 0.3
		_burst(position, 30, Color(1.0, 0.75, 0.9))
		world.creature_killed(self)                          # the Vengeful Ghost Pearl drops here
		if world.blood:
			world.blood.shine(global_position, 40.0, world.GHOST_GLOW)
		world.swarm_defeated()
		queue_free()


# ================================================================== combat (the core / the shark)
func hit_test(a: Vector2, b: Vector2) -> bool:
	if phase == "shark":
		if shark.alpha < 0.5 or shark.state in ["vanish", "form"]:
			return false
		var q := Geometry2D.get_closest_point_to_segment(position, a, b)
		return _in_body(q, 3.0) or q.distance_to(position) < CORE_R + 2.0
	if phase in ["pop"]:
		return false
	return Geometry2D.get_closest_point_to_segment(position, a, b).distance_to(position) < CORE_R + 2.0


func hit_radius() -> float:
	if phase == "shark" and not shark.is_empty():
		return 30.0 * _shark_s()
	return CORE_R


func hurt(amount: float, from: Vector2, _knock: float) -> bool:
	amount *= Game.undead_k(self)          # Bone armour vs the undead
	if phase in ["rise", "merge", "pop"] or (phase == "bare" and _pt < 0.8):
		if phase != "pop":
			Game.popup.emit(global_position + Vector2(0, -12), "Blocked", Color(0.7, 0.72, 0.78))
		return false
	if phase == "shark" and (shark.alpha < 0.5 or shark.state in ["vanish", "form", "struck"]):
		return false
	if phase == "bare":
		_start_pop()
		return false
	hp -= amount
	_flash = 0.08
	Game.dealt(amount)                         # DPS Meter
	Game.popup.emit(global_position + Vector2(_rng.randf_range(-8, 8), -14), str(int(amount)), Color(1, 0.85, 0.3))
	_burst(from.lerp(global_position, 0.8), 4, Color(0.95, 0.85, 1.0))
	if phase == "shark":
		if hp <= 1.0:
			_start_bare()
			return false
		_shark_state("struck")
	elif hp <= max_hp * 0.5:
		hp = max_hp * 0.5
		_start_merge()
	Game.boss_hp(hp)
	return false


# ================================================================== drawing
func _frame(k: String, i: int) -> Rect2:
	var t: Dictionary = _tex[k]
	return Rect2((i % int(t.n)) * float(t.fw), 0, t.fw, t.fh)


## A sprite pointed along `v`, kept upright (flipped when heading left), pitch limited.
func _put(ci: CanvasItem, tex: Texture2D, k: String, frame: int, at: Vector2, v: Vector2, face: float, sc: float, col: Color, lim := 0.9) -> void:
	var t: Dictionary = _tex[k]
	var pitch := clampf(atan2(v.y, maxf(absf(v.x), 0.01)), -lim, lim) if v.length() > 4.0 else 0.0
	var ang := pitch if face > 0.0 else PI - pitch
	ci.draw_set_transform((at - global_position).round(), ang, Vector2(sc, sc * (1.0 if face > 0.0 else -1.0)))
	var sz := Vector2(t.fw, t.fh)
	ci.draw_texture_rect_region(tex, Rect2(-sz / 2.0, sz), _frame(k, frame), col)


func _unit_frame(u: Dictionary) -> int:
	var n := int(_tex[u.k].n)
	if u.k == "vengeful_snapper":
		if u.mode in ["tell", "strike"] and u.timer < 0.35:
			return n - 1                                       # jaws open
		n -= 1
	return int(u.t * float(KIND[u.k].fps)) % n


func _draw() -> void:
	if phase == "blob" and not blob.is_empty():
		_draw_blob()
	for u in units:
		if u.dead or u.mode == "hidden" or u.alpha <= 0.02:
			continue
		var a: float = float(_udef[u.k].get("alpha", 0.8)) * u.alpha * (0.75 if u.mode == "blob" else 1.0)
		_put(self, _tex[u.k].tex, u.k, _unit_frame(u), u.pos, u.vel, u.face, 1.0, Color(1, 1, 1, a))
	for s in shots:
		if s.t >= 0.0:
			for i in 3:                                       # trailing minis peeling off the mass
				var back: Vector2 = s.pos - s.vel.normalized() * (12.0 + i * 7.0) + s.vel.normalized().orthogonal() * sin(_t * 9.0 + i * 2.0 + s.ph) * 4.0
				_put(self, _tex.wrecked_mini.tex, "wrecked_mini", int(_t * 10.0 + i) % 4, back, s.vel, signf(s.vel.x) if s.vel.x != 0.0 else 1.0, 1.0, Color(1, 1, 1, 0.5 - i * 0.12))
			_put(self, _tex.amalgam.tex, "amalgam", int(_t * 10.0) % 4, s.pos, s.vel, signf(s.vel.x) if s.vel.x != 0.0 else 1.0, 1.0, Color(1, 1, 1, 0.9))
	if phase == "shark" and not shark.is_empty():
		var sf: int = 6 if shark.state == "bite" or (shark.state == "charge" and _mouth().distance_to(player.global_position) < 40.0) else int(shark.frame) % 6
		var fc: float = 1.0 if shark.dir.x >= 0.0 else -1.0
		var col: Color = Color(0.85, 0.88, 0.95, 0.68 * shark.alpha)
		if shark.state == "struck":
			col = Color(1.6, 1.4, 1.8, shark.alpha)
		_put(self, _tex.shark.tex, "shark", sf, position, shark.dir * 50.0, fc, _shark_s(), col, SHARK_PITCH)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if volley.size() > 0 and phase == "volley" and volley.side >= 0 and not volley.fired:
		_draw_warning()
	if phase != "pop" or _pt < 0.7:                          # the core
		var jit := Vector2.ZERO
		if phase == "pop" or (phase == "bare" and _pt > 0.8):
			jit = Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).round()
		var c := Color(1, 1, 1) if _flash <= 0.0 else Color(1.8, 1.8, 2.0)
		var at := Vector2(-8, -8) + jit
		if phase == "shark" and not shark.is_empty():
			c.a = shark.alpha
		draw_texture_rect_region(_tex.core.tex, Rect2(at, Vector2(16, 16)), _frame("core", 1 if phase == "pop" else 0), c)
	for s in _shards:
		draw_rect(Rect2((s.pos - global_position).round() - Vector2(1, 1), Vector2(3, 2)), Color(0.85, 0.78, 1.0))
	for m in _motes:
		var c: Color = m.col
		c.a = 1.0 - m.t / m.life
		draw_rect(Rect2((m.pos - global_position).round(), Vector2(1, 1)), c)


func _draw_blob() -> void:
	var r := _blob_r()
	var hit := 1.0 + (0.6 if blob.hit_t > 0.0 else 0.0)
	var edge := Color(0.32, 0.4, 0.5, 0.85)
	var fill := Color(0.62 * hit, 0.74 * hit, 0.84 * hit, 0.55)
	var c0: Vector2 = blob.pos - global_position
	for pass_ in 2:                                          # outline pass, then fill: the lobes merge into one mass
		var grow := 1.5 if pass_ == 0 else 0.0
		var col := edge if pass_ == 0 else fill
		draw_circle(c0.round(), r * 0.72 + grow, col)
		for l in blob.lobes:
			draw_circle((l.p - global_position).round(), r * 0.42 + grow + sin(_t * 3.0 + l.ph), col)
	for l in blob.lobes:                                      # glints and eyes on the surface
		var e: Vector2 = (l.p - global_position) + Vector2(sin(l.ph + _t), cos(l.ph * 2.0 + _t)) * 3.0
		draw_rect(Rect2(e.round(), Vector2(1, 1)), Color(1.0, 0.35, 0.3) if int(l.ph * 10.0) % 3 == 0 else Color(0.7, 1.0, 0.95))


func _draw_warning() -> void:
	var pp: Vector2 = player.global_position - global_position
	var hv := _half_view()
	var side: Vector2 = volley.dir
	var k := clampf(volley.t / WARN, 0.0, 1.0)
	var flick := 0.6 + 0.4 * sin(_t * 30.0)
	var span := (hv.y if side.x != 0.0 else hv.x)
	var edge := pp + side * ((hv.x if side.x != 0.0 else hv.y) - 4.0)
	var perp := side.orthogonal()
	for i in 14:                                             # ghost-light gathering along that edge
		var p := edge + perp * lerpf(-span, span, (i + 0.5) / 14.0) - side * (sin(_t * 6.0 + i) * 3.0 + 3.0)
		draw_rect(Rect2(p.round() - Vector2(1, 1), Vector2(3, 3)), Color(0.75, 1.0, 0.92, 0.5 * k * flick))
		draw_rect(Rect2((p - side * 6.0).round(), Vector2(1, 1)), Color(1.0, 0.4, 0.35, 0.8 * k))


func _draw_glow() -> void:
	var beat := 0.5 + 0.5 * sin(_t * TAU * (1.1 if phase != "bare" else 2.6))
	var ca := 1.0 if phase != "shark" or shark.is_empty() else float(shark.alpha)
	if phase != "pop" or _pt < 0.7:
		for i in 4:                                          # the pulsing halo
			glow.draw_circle(Vector2.ZERO, 6.0 + i * 4.0 + beat * 3.0, Color(0.55, 0.45, 0.95, (0.16 - i * 0.035) * (0.6 + 0.6 * beat) * ca))
		var t: Texture2D = _tex.core.glow
		if t:
			glow.draw_texture_rect_region(t, Rect2(Vector2(-8, -8), Vector2(16, 16)), _frame("core", 0), Color(1, 1, 1, 0.6 + 0.4 * beat))
	for u in units:
		if u.dead or u.mode == "hidden" or u.alpha <= 0.05:
			continue
		var gt: Texture2D = _tex[u.k].glow
		if gt:
			var flare := 1.6 if u.mode in ["tell", "strike"] else 1.0
			_put(glow, gt, u.k, _unit_frame(u), u.pos, u.vel, u.face, 1.0, Color(flare, flare, flare, u.alpha))
	for s in shots:
		if s.t >= 0.0 and _tex.amalgam.glow:
			_put(glow, _tex.amalgam.glow, "amalgam", int(_t * 10.0) % 4, s.pos, s.vel, signf(s.vel.x) if s.vel.x != 0.0 else 1.0, 1.0, Color(1, 1, 1, 1))
	if phase == "shark" and not shark.is_empty() and _tex.shark.glow:
		var fl := 1.3 if shark.state == "tell" else 0.6
		var fc: float = 1.0 if shark.dir.x >= 0.0 else -1.0
		_put(glow, _tex.shark.glow, "shark", int(shark.frame) % 6, position, shark.dir * 50.0, fc, _shark_s(), Color(fl, fl, fl, shark.alpha), SHARK_PITCH)
	glow.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for s in _shards:
		glow.draw_circle((s.pos - global_position).round(), 2.0, Color(0.6, 0.5, 1.0, 0.5))
