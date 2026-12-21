extends Node2D
## The Reef Colossus (boss, after the Dark Goliath; much harder than the Voltwing). Summoned with
## a Primal Kelp Fruit in the Kelp Forest (world.summon_big "reef_colossus"). A rig of parts from
## def.parts (reef_colossus.py), placed by def.rig (offsets from the shell's rim centre), facing
## right and mirrored with body.scale.x (an instant flip, never squashed). Nothing is rotated at
## run time: every limb angle, the jaw and the spinning shell are pre-drawn frames, so it stays
## crisp pixel art like the other bosses.
## Drawn at half its first size (reef_colossus.py SIZE). Every part of it can be hurt (hit_test:
## the shell hull, head and tail); tucked in its shell it takes SHELL_K of the damage.
## Neck bite: whenever you are close in front of it (out of its shell), the neck shoots out
## (extra neck sprites fill the gap, no stretching) and the jaws snap (neck_bite_damage).
## It is solid: the shell hull (_hull) never enters rock (world.point_solid) and never sinks
## below the seabed (world.surface) - it is a surface boss. _move slides along what it hits.
## Attacks, in turn:
##   spin    pulls into its shell, drops to the seabed and spins along it at you (spin_damage);
##           hitting a wall throws it back with a shockwave
##   bounce  in its shell, ricochets off the floor, walls and roof toward you (bounce_damage);
##           every impact sends out a shockwave (wave_damage, wave_radius)
##   slam    rears up, raises both front flippers (the tell), slams them down: a big
##           shockwave ring spreads to slam_radius px (slam_damage when it passes you)
##   boost   draws back, then charges straight at you (contact_damage); a wall stops it with a shockwave
##   plants  jaws open: plant_bursts bursts of `plants` barbed kelp blades (plant_damage each) that
##           fan out, then curve in on you
##   suck    jaws agape, it charges at you (suck_speed) while pulling you in hard (suck_pull);
##           reaching its mouth = bite_damage
## Below def.phase2: faster, more blades, a wider slam. Intro: its dark shape swims in and
## takes on colour. Dies -> world.big_boss_defeated.

var world: Node2D
var player: Node2D
var def: Dictionary
var hp := 14000.0
var max_hp := 14000.0
var p2 := false
var dead := false
var mode := "intro"
var _mt := 0.0
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _order := 0
var _flash := 0.0
var facing := 1.0
var vel := Vector2.ZERO
var _lock := Vector2.RIGHT
var _hit_cd := 0.0
var _lost := 0.0
var _rings: Array = []                # shockwaves: {at, r, max, speed, dmg, w, hit}
var _shots: Array = []                # barbed kelp: {p, v, t, spr}
var _bursts := 0
var _impacts := 0
var _impact_cd := 0.0
var _blk := Vector2.ZERO              # which way the last _move was blocked (x / y sign)
var _streaks: Array = []              # suck streaks: [pos, t, to]
var _hull := PackedVector2Array()
var _barb_tex: Texture2D
# rig
var body: Node2D
var parts := {}
var shells: Array = []
var spin_spr: Sprite2D
var fx: Node2D
var _spin_f := 0.0
var _flip_cd := 0.0
var _limb := {}                       # current angle per limb (eased toward the pose)
var _jaw := 0.0                       # 0 shut .. 1 agape
var _tuck := 0.0                      # 0 out .. 1 pulled into the shell
const INTRO := 3.5
const DRIFT := 1.5
const LOST_PX := 600.0
const HULL_RX := 48.0                 # the shell hull (from the rim centre): half length, height, belly
const HULL_TOP := 28.0
const HULL_LOW := 7.0
const SHELL_K := 0.1                  # damage taken while tucked in its shell
const BARB_LIFE := 7.0                # kelp barbs fly this long (through rock) unless they hit you
# neck bite: wind-up, strike, hold, pull back (s); cooldown; how close (px from the head) sets it off
const NB_WIND := 0.32
const NB_STRIKE := 0.12
const NB_HOLD := 0.18
const NB_BACK := 0.35
const NB_CD := 2.2
const NB_NEAR := 30.0
const NECK_SLAB := 8.0                # neck copies skip this many px of the neck's base end
var _nb := -1.0                       # neck bite time (< 0 = none)
var _nb_cd := 1.0
var _nb_ext := 0.0                    # 0 .. 1 neck out
var _nb_dir := Vector2.RIGHT          # body-local strike direction (x forward)
var _nb_hit := false
var _necks: Array = []                # extra neck sprites shown while it reaches
const GRAV := 700.0


func setup(w: Node2D, d: Dictionary, at: Vector2, seed_v: int) -> void:
	world = w
	player = w.player
	def = d
	_rng.seed = seed_v
	max_hp = float(d.get("hp", 14000))
	hp = max_hp
	add_to_group("creatures")
	var dir := "res://" + str(d.get("parts", "assets/creatures/reef_colossus/"))
	var rig: Dictionary = d.get("rig", {})
	var sc: Array = d.get("shell_centre", [150, 150])
	body = Node2D.new()
	add_child(body)
	var mk := func(file: String, pivot: Vector2, at_rig: String, frames: int) -> Sprite2D:
		var s := Sprite2D.new()
		s.texture = load(dir + file + ".png")
		s.hframes = maxi(1, frames)
		s.centered = false
		s.offset = -pivot
		if at_rig != "":
			var o: Array = rig.get(at_rig, [0, 0])
			s.position = Vector2(float(o[0]), float(o[1]))
		body.add_child(s)
		return s
	var sq := func(file: String, spec: Array, at_rig: String) -> Sprite2D:   # square angle frames, pivot centred
		var tex: Texture2D = load(dir + file + ".png")
		var S := float(tex.get_height())
		var s: Sprite2D = mk.call(file, Vector2(S / 2.0, S / 2.0), at_rig, int(spec[2]))
		s.set_meta("spec", spec)
		return s
	var scp := Vector2(float(sc[0]), float(sc[1]))
	parts.flipper_far = sq.call("flipper", d.get("flipper_frames", [-1.5, 0.1, 27]), "flipper_far")
	parts.rear_far = sq.call("rear", d.get("rear_frames", [0.3, 0.1, 13]), "rear_far")
	parts.flipper_far.modulate = Color(0.68, 0.68, 0.68)
	parts.rear_far.modulate = Color(0.68, 0.68, 0.68)
	var np_: Array = d.get("neck_pivot", [2, 26])
	parts.neck = mk.call("neck", Vector2(float(np_[0]), float(np_[1])), "neck", 1)
	for i in 4:
		var s: Sprite2D = mk.call("shell_%d" % i, scp, "", 1)
		s.visible = i == 0
		shells.append(s)
	spin_spr = mk.call("shell_spin", scp, "", int(d.get("spin_frames", 16)))
	spin_spr.visible = false
	parts.tail = sq.call("tail", d.get("tail_frames", [-0.2, 0.05, 9]), "tail")
	var hp_: Array = d.get("head_pivot", [6, 36])
	for i in 4:                               # neck segments that fill the gap while the neck shoots out
		var ns: Sprite2D = mk.call("neck", Vector2(float(np_[0]), float(np_[1])), "neck", 1)
		ns.region_enabled = true                # only the tube's middle (no end outlines): one smooth neck
		ns.region_rect = Rect2(NECK_SLAB, 0.0, float(ns.texture.get_width()) - NECK_SLAB - 2.0, float(ns.texture.get_height()))
		ns.offset.x += NECK_SLAB
		ns.visible = false
		_necks.append(ns)
	parts.head = mk.call("head", Vector2(float(hp_[0]), float(hp_[1])), "head", int(d.get("head_frames", 5)))
	parts.flipper = sq.call("flipper", d.get("flipper_frames", [-1.5, 0.1, 27]), "flipper")
	parts.rear = sq.call("rear", d.get("rear_frames", [0.3, 0.1, 13]), "rear")
	fx = Node2D.new()
	fx.top_level = true
	fx.z_index = 8
	fx.draw.connect(_draw_fx)
	add_child(fx)
	_barb_tex = load(dir + "barb.png")
	var light := PointLight2D.new()
	light.texture = world._light_tex
	light.color = Color(1.0, 0.7, 0.35)
	light.energy = 0.7
	light.texture_scale = 2.0
	light.position = Vector2(65, -7)
	body.add_child(light)
	for i in 14:                               # the hull: the dome's outline + its flat belly
		var a := PI * float(i) / 13.0
		_hull.append(Vector2(HULL_RX * cos(a), -HULL_TOP * sin(a)))
	for x in [-40.0, -20.0, 0.0, 20.0, 40.0]:
		_hull.append(Vector2(x, HULL_LOW))
	# the intro: its dark shape swims in from the side, high enough to clear the seabed
	var side := -1.0 if _rng.randf() < 0.5 else 1.0
	global_position = _free_near(player.global_position + Vector2(side * 220.0, -20.0))
	facing = -side
	body.scale.x = facing
	modulate = Color(0.05, 0.08, 0.06, 0.0)
	_pose(0.0)


func is_boss() -> bool:
	return true


func leave() -> void:
	_clear_shots()
	queue_free()


# ------------------------------------------------------------------ solid body
## Seabed top (px) under the shell: the highest floor of the columns it spans.
func _floor_at(x: float) -> float:
	var T: float = world.TILE
	var lo := 1e9
	for dx in [-HULL_RX, -HULL_RX * 0.5, 0.0, HULL_RX * 0.5, HULL_RX]:
		var c := clampi(int((x + dx) / T), 0, int(world.W) - 1)
		lo = minf(lo, float(world.surface[c]) * T)
	return lo


func _fits(p: Vector2) -> bool:
	if p.y + HULL_LOW > _floor_at(p.x) or p.y - HULL_TOP < 40.0:
		return false
	for h in _hull:
		if world.boss_point_solid(p + h):
			return false
	return true


## The nearest spot to `want` the shell fits in (searching upward first).
func _free_near(want: Vector2) -> Vector2:
	var T: float = world.TILE
	want.x = clampf(want.x, T * 20.0, float(world.W) * T - T * 20.0)
	want.y = minf(want.y, _floor_at(want.x) - HULL_LOW - 2.0)
	for i in 40:
		for dx in [0.0, 60.0, -60.0]:
			var p := want + Vector2(dx, -float(i) * 8.0)
			if _fits(p):
				return p
	return want


## Moves by d without entering rock or the seabed, sliding along whatever blocks it. _blk
## records the blocked axes (their signs) for bounces and impacts.
func _move(d: Vector2) -> void:
	_blk = Vector2.ZERO
	if d == Vector2.ZERO:
		return
	if not _fits(global_position):            # wedged (terrain changed under it): rise out
		global_position = _free_near(global_position)
		return
	var n := int(ceil(d.length() / 5.0))
	var st := d / float(n)
	for i in n:
		if _fits(global_position + st):
			global_position += st
			continue
		var moved := false
		if st.x != 0.0:
			if _fits(global_position + Vector2(st.x, 0)):
				global_position.x += st.x
				moved = true
			else:
				_blk.x = signf(st.x)
		if st.y != 0.0:
			if _fits(global_position + Vector2(0, st.y)):
				global_position.y += st.y
				moved = true
			else:
				_blk.y = signf(st.y)
		if not moved:
			break


# ------------------------------------------------------------------ damage: head and tail only
func _pt(key: String, dflt: Array) -> Vector2:
	var a: Array = def.get(key, dflt)
	return Vector2(float(a[0]), float(a[1]))


func _head_pt() -> Vector2:
	return parts.head.to_global(_pt("head_pt", [34, -4]))


func _tail_pt() -> Vector2:
	return parts.tail.to_global(_pt("tail_pt", [-22, 0]).rotated(_limb.get("tail", 0.0)))


func hit_radius() -> float:
	return HULL_RX * 0.6


## Anywhere on it: the shell hull (a dome + belly polygon), the head and the tail.
func hit_test(a: Vector2, b: Vector2) -> bool:
	if mode == "intro" or dead:
		return false
	var la := a - global_position - body.position
	var lb := b - global_position - body.position
	if Geometry2D.is_point_in_polygon(la, _hull) or Geometry2D.is_point_in_polygon(lb, _hull):
		return true
	for i in _hull.size():
		if Geometry2D.segment_intersects_segment(la, lb, _hull[i], _hull[(i + 1) % _hull.size()]) != null:
			return true
	if _tuck > 0.5:
		return false
	var hr := float(def.get("head_r", 12))
	if Geometry2D.get_closest_point_to_segment(_head_pt(), a, b).distance_to(_head_pt()) < hr:
		return true
	if Geometry2D.get_closest_point_to_segment(_tail_pt(), a, b).distance_to(_tail_pt()) < float(def.get("tail_r", 7)):
		return true
	return false


func hurt(amount: float, from: Vector2, _knock: float) -> bool:
	if dead or mode == "intro":
		return false
	var shelled := _tuck > 0.5
	if shelled:
		amount = maxf(1.0, roundf(amount * SHELL_K))     # the shell soaks up most of it
	hp -= amount
	_flash = 0.08
	Game.dealt(amount)
	var at := from.lerp(global_position + Vector2(0, -HULL_TOP * 0.5), 0.6)
	if not shelled:
		at = _head_pt() if from.distance_to(_head_pt()) < from.distance_to(_tail_pt()) else _tail_pt()
		if from.distance_to(global_position) < from.distance_to(at):
			at = from.lerp(global_position, 0.5)
	Game.popup.emit(at + Vector2(_rng.randf_range(-10, 10), -20), str(int(amount)),
			Color(0.7, 0.7, 0.65) if shelled else Color(1, 0.95, 0.4))
	world.dust.puff(at, Vector2(0, -10), Color(0.6, 0.8, 0.4), 3)
	if hp <= 0.0:
		hp = 0.0
		dead = true
		Game.boss_hp(0.0)
		_set_mode("dying")
		world._shake = 1.0
		return true
	if not p2 and hp <= max_hp * float(def.get("phase2", 0.35)):
		p2 = true
		world._shake = maxf(world._shake, 0.9)
		Game.message("The Reef Colossus roars, kelp tearing from its shell!", Color(0.7, 1.0, 0.5))
	Game.boss_hp(hp)
	return false


# ------------------------------------------------------------------ main loop
func _set_mode(m: String) -> void:
	mode = m
	_mt = 0.0


func _k() -> float:
	return 1.25 if p2 else 1.0


func _process(delta: float) -> void:
	_t += delta
	_mt += delta
	_flip_cd = maxf(0.0, _flip_cd - delta)
	_impact_cd = maxf(0.0, _impact_cd - delta)
	_flash = maxf(0.0, _flash - delta)
	_hit_cd = maxf(0.0, _hit_cd - delta)
	match mode:
		"intro": _tick_intro(delta)
		"drift": _tick_drift(delta)
		"spin": _tick_spin(delta)
		"bounce": _tick_bounce(delta)
		"slam": _tick_slam(delta)
		"boost": _tick_boost(delta)
		"plants": _tick_plants(delta)
		"suck": _tick_suck(delta)
		"dying": _tick_dying(delta)
	if mode != "intro" and mode != "dying":
		_keep_in(delta)
		_contact()
		_tick_neck_bite(delta)
	_tick_rings(delta)
	_tick_shots(delta)
	for s in _streaks:
		s[1] += delta
	_streaks = _streaks.filter(func(s): return s[1] < 0.5)
	_pose(delta)
	fx.queue_redraw()


## Turns to face you with an instant flip (no squash), at most once every 1.4 s and only once
## you are well past its middle, so it never flickers back and forth.
func _face_player() -> void:
	var dx: float = player.global_position.x - global_position.x
	var want := 1.0 if dx >= 0.0 else -1.0
	if want != facing and absf(dx) > 40.0 and _flip_cd <= 0.0 and _nb < 0.0:
		facing = want
		_flip_cd = 1.4
	body.scale.x = facing


func _tick_intro(delta: float) -> void:
	var k := clampf(_mt / INTRO, 0.0, 1.0)
	var to := player.global_position + Vector2(-110.0 * facing, -12) - global_position
	_move(to.limit_length(1.0) * 150.0 * delta * clampf(to.length() / 60.0, 0.0, 1.0))
	var c := lerpf(0.05, 1.0, k * k)
	modulate = Color(c, c, c, minf(1.0, k * 3.0))
	world._shake = maxf(world._shake, 0.15 * k)
	if _mt >= INTRO:
		modulate = Color.WHITE
		_face_player()
		_set_mode("drift")


func _tick_drift(delta: float) -> void:
	_face_player()
	var want := player.global_position + Vector2(-90.0 * facing, -6) - global_position
	vel = vel.lerp(want.limit_length(1.0) * float(def.get("speed", 55)) * 2.0 * _k() * _far(), 1.0 - exp(-2.0 * delta))
	_move(vel * delta)
	if _mt >= DRIFT / _k():
		var order := ["boost", "plants", "spin", "slam", "suck", "bounce", "plants", "boost", "slam"]
		var m: String = order[_order % order.size()]
		_order += 1
		_lock = (player.global_position - global_position).normalized()
		_bursts = 0
		_impacts = 0
		if m == "bounce":
			vel = Vector2(signf(player.global_position.x - global_position.x) * 300.0, -320.0)
		elif m == "spin":
			vel = Vector2.ZERO
		_set_mode(m)


func _far() -> float:
	var d := global_position.distance_to(player.global_position)
	return 1.0 + clampf((d - 200.0) / 200.0, 0.0, 1.0) * 1.5


## A shockwave ring (damage once when it passes you; through rock).
func _wave(at: Vector2, radius: float, dmg: float, w: float, speed: float) -> void:
	_rings.append({"at": at, "r": 0.0, "max": radius, "speed": speed, "dmg": dmg, "w": w, "hit": false})


## The shell crashing into terrain: a shockwave, a jolt and a burst of silt.
func _impact(at: Vector2) -> void:
	if _impact_cd > 0.0:
		return
	_impact_cd = 0.18
	_impacts += 1
	_wave(at, float(def.get("wave_radius", 110)) * (1.2 if p2 else 1.0), float(def.get("wave_damage", 50)), 4.0, 320.0)
	world._shake = maxf(world._shake, 0.6)
	for i in 12:
		world.dust.puff(at + Vector2(_rng.randf_range(-12, 12), _rng.randf_range(-5, 5)),
				Vector2(_rng.randf_range(-70, 70), _rng.randf_range(-60, 10)), Color(0.62, 0.6, 0.48), 2)


# ---- spin: drops to the seabed in its shell and spins along it at you
func _tick_spin(delta: float) -> void:
	if _mt < 0.4:
		return
	var fall := vel.y
	vel.y = minf(vel.y + GRAV * delta, 600.0)
	var dir := signf(player.global_position.x - global_position.x)
	var grounded := false
	vel.x = move_toward(vel.x, dir * float(def.get("spin_speed", 230)) * _k(), 420.0 * delta)
	_move(vel * delta)
	if _blk.y > 0.0:
		grounded = true
		if fall > 300.0:
			_impact(global_position + Vector2(0, HULL_LOW))
		vel.y = 0.0
	if _blk.x != 0.0:
		_impact(global_position + Vector2(_blk.x * HULL_RX, -5))
		vel.x = -_blk.x * 220.0
	_spin_f += delta * 22.0 * (signf(vel.x) if vel.x != 0.0 else 1.0)
	if grounded and _rng.randf() < delta * 40.0:        # silt thrown off the spinning rim
		var sd := -signf(vel.x)
		world.dust.puff(global_position + Vector2(sd * HULL_RX * 0.8, HULL_LOW), Vector2(sd * 80.0, -40), Color(0.62, 0.6, 0.48), 1)
	if _mt > 3.8:
		vel = Vector2(0, -80)
		_set_mode("drift")


# ---- bounce: ricochets off the floor, walls and roof toward you; every impact a shockwave
func _tick_bounce(delta: float) -> void:
	if _mt < 0.4:
		return
	vel.y = minf(vel.y + GRAV * 0.75 * delta, 600.0)
	_move(vel * delta)
	var dx := signf(player.global_position.x - global_position.x)
	if _blk.y > 0.0:                                   # floor: spring back up, steering at you
		_impact(global_position + Vector2(0, HULL_LOW))
		vel.y = -maxf(absf(vel.y) * 0.85, 360.0 * _k())
		vel.x = lerpf(vel.x, dx * 280.0 * _k(), 0.6)
	elif _blk.y < 0.0:                                 # roof
		_impact(global_position + Vector2(0, -HULL_TOP))
		vel.y = absf(vel.y) * 0.6
	if _blk.x != 0.0:                                  # wall: thrown back
		_impact(global_position + Vector2(_blk.x * HULL_RX, -5))
		vel.x = -_blk.x * maxf(absf(vel.x) * 0.9, 240.0)
	_spin_f += delta * 12.0 * signf(vel.x + 0.01)
	if _impacts >= 6 or _mt > 5.5:
		vel = Vector2(0, -60)
		_set_mode("drift")


# ---- slam: rears up, flippers raised (the tell), then slammed down -> a big shockwave
func _tick_slam(delta: float) -> void:
	if _mt < 0.2:
		_face_player()
	vel = vel.lerp(Vector2(0, -30) if _mt < 1.0 else Vector2(0, 160), 1.0 - exp(-4.0 * delta))
	_move(vel * delta)
	if _mt > 1.0 and _bursts == 0:
		_bursts = 1
		var at := global_position + Vector2(35.0 * facing, 13)
		var r := float(def.get("slam_radius", 300)) * (1.2 if p2 else 1.0)
		_wave(at, r, float(def.get("slam_damage", 90)), 7.0, 300.0)
		_wave(at, r * 0.8, 0.0, 3.0, 230.0)              # a second, trailing ring (looks only)
		world._shake = maxf(world._shake, 1.0)
		for i in 24:
			var a := _rng.randf() * TAU
			world.dust.puff(at + Vector2.from_angle(a) * 16.0, Vector2.from_angle(a) * 120.0, Color(0.75, 0.85, 0.65), 2)
	if _mt > 2.0:
		_set_mode("drift")


func _tick_rings(delta: float) -> void:
	var pp: Vector2 = player.global_position
	for g in _rings:
		var prev: float = g.r
		g.r += float(g.speed) * delta * (1.0 - 0.5 * float(g.r) / float(g.max))
		var d: float = pp.distance_to(g.at)
		if not g.hit and float(g.dmg) > 0.0 and d >= prev - float(g.w) - 6.0 and d <= float(g.r) + float(g.w) + 6.0:
			g.hit = true
			world.hurt_player(float(g.dmg), g.at, self, false)
			player.velocity += (pp - g.at).normalized() * 220.0
		if _rng.randf() < delta * 18.0 and float(g.dmg) > 0.0:      # silt kicked up along the front
			var a := _rng.randf() * TAU
			world.dust.puff(g.at + Vector2.from_angle(a) * float(g.r), Vector2.from_angle(a) * 40.0, Color(0.8, 0.9, 0.7), 1)
	_rings = _rings.filter(func(g): return float(g.r) < float(g.max))


# ---- boost: draws back, then charges; a wall stops it dead with a shockwave
func _tick_boost(delta: float) -> void:
	if _mt < 0.5:
		_face_player()
		_lock = (player.global_position - global_position).normalized()
		_move(-_lock * 40.0 * delta)
		return
	_move(_lock * float(def.get("boost_speed", 300)) * _k() * maxf(1.0, _far() * 0.7) * delta)
	if _blk != Vector2.ZERO:
		_impact(global_position + Vector2(_blk.x * HULL_RX, _blk.y * 10.0))
		_set_mode("drift")
		return
	if _mt > 1.7:
		_set_mode("drift")


# ---- plants: bursts of big barbed kelp blades that fan out, then curve in on you
func _mouth() -> Vector2:
	return parts.head.to_global(_pt("mouth_pt", [62, 8]))


func _tick_plants(delta: float) -> void:
	_face_player()
	vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-3.0 * delta))
	_move(vel * delta)
	var nb := int(def.get("plant_bursts", 2))
	if _bursts < nb and _mt > 0.6 + _bursts * 0.8:
		_bursts += 1
		var n := int(def.get("plants2" if p2 else "plants", 6))
		var base := (player.global_position - _mouth()).angle()
		for i in n:
			var a := base + lerpf(-0.75, 0.75, float(i) / maxf(1.0, float(n - 1))) + _rng.randf_range(-0.06, 0.06)
			var spr := Sprite2D.new()
			spr.texture = _barb_tex
			spr.hframes = int(def.get("barb_frames", 16))
			fx.add_child(spr)
			_shots.append({"p": _mouth(), "v": Vector2.from_angle(a) * _rng.randf_range(300, 360), "t": 0.0, "spr": spr})
		world._shake = maxf(world._shake, 0.35)
		for i in 10:
			world.dust.puff(_mouth(), Vector2.from_angle(base + _rng.randf_range(-0.8, 0.8)) * 90.0, Color(0.55, 0.8, 0.3), 2)
	if _mt > 0.6 + nb * 0.8 + 0.6:
		_set_mode("drift")


func _tick_shots(delta: float) -> void:
	var pp: Vector2 = player.global_position
	var keep: Array = []
	for s in _shots:
		s.t += delta
		var v: Vector2 = s.v
		if s.t < 0.35:
			v *= exp(-1.8 * delta)                       # fan out and slow...
		else:                                          # ...then curve in on you
			v = v.lerp((pp - (s.p as Vector2)).normalized() * 240.0 * _k(), 1.0 - exp(-1.5 * delta))
		s.v = v
		s.p += v * delta
		var spr: Sprite2D = s.spr
		spr.position = s.p
		spr.frame = posmod(roundi(v.angle() / (TAU / float(spr.hframes))), spr.hframes)
		var gone := false
		if (s.p as Vector2).distance_to(pp) < 10.0:
			world.hurt_player(float(def.get("plant_damage", 40)), s.p, self, false)
			gone = true
		elif s.t > BARB_LIFE:                            # through rock; only time (or you) ends them
			gone = true
		spr.modulate.a = clampf((BARB_LIFE - s.t) / 0.5, 0.0, 1.0)
		if gone:
			world.dust.puff(s.p, Vector2.ZERO, Color(0.5, 0.75, 0.3), 4)
			spr.queue_free()
		else:
			keep.append(s)
	_shots = keep


func _clear_shots() -> void:
	for s in _shots:
		if is_instance_valid(s.spr):
			(s.spr as Node).queue_free()
	_shots.clear()


# ---- suck: jaws agape, it charges at you, pulling you in; its mouth = a crushing bite
func _tick_suck(delta: float) -> void:
	_face_player()
	if _mt < 0.5:
		vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-4.0 * delta))
		_move(vel * delta)
		return
	var m := _mouth()
	var to := m - player.global_position
	if to.length() < 260.0:
		player.velocity += to.normalized() * float(def.get("suck_pull", 160)) * (1.0 - to.length() / 400.0) * delta * 4.0
	var chase := (player.global_position - m).normalized()
	vel = vel.lerp(chase * float(def.get("suck_speed", 170)) * _k() * _far(), 1.0 - exp(-3.0 * delta))
	_move(vel * delta)
	if _rng.randf() < delta * 40.0:
		var a := m + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(50, 170)
		_streaks.append([a, 0.0, m])
	if to.length() < 14.0:
		world.hurt_player(float(def.get("bite_damage", 110)), m, self, false)
		world._shake = maxf(world._shake, 0.7)
		player.velocity = -to.normalized() * 300.0
		_set_mode("drift")
		return
	if _mt > 3.4:
		_set_mode("drift")


# ------------------------------------------------------------------ contact
func _contact() -> void:
	if _hit_cd > 0.0:
		return
	var pp: Vector2 = player.global_position
	var local := body.to_local(pp)
	var e := pow(local.x / 50.0, 2.0) + pow((local.y + 9.0) / 36.0, 2.0)
	if e < 1.0 and local.y < 11.0:
		_hit_cd = 0.7
		var dmg := float(def.get("contact_damage", 60))
		if mode == "spin":
			dmg = float(def.get("spin_damage", 80))
		elif mode == "bounce":
			dmg = float(def.get("bounce_damage", 85))
		world.hurt_player(dmg, global_position, self, false)


func _keep_in(delta: float) -> void:
	if global_position.distance_to(player.global_position) > LOST_PX:
		_lost += delta
		if _lost > 3.0:
			_lost = 0.0
			global_position = _free_near(player.global_position + Vector2(-160.0 * facing, -12))
			vel = Vector2.ZERO
			_set_mode("drift")
	else:
		_lost = 0.0


func _tick_dying(delta: float) -> void:
	_move(Vector2(0, 30) * delta)
	_flash = 0.05 if fmod(_mt, 0.25) < 0.1 else 0.0
	if _rng.randf() < delta * 25.0:
		world.dust.puff(global_position + Vector2(_rng.randf_range(-48, 48), _rng.randf_range(-30, 10)), Vector2(0, -20),
				Color(0.6, 0.8, 0.4) if _rng.randf() < 0.6 else Color(0.8, 0.7, 0.5), 2)
	modulate.a = clampf(1.0 - (_mt - 2.4) / 1.0, 0.0, 1.0)
	if _mt > 3.4:
		_clear_shots()
		world.big_boss_defeated(self)
		queue_free()


# ------------------------------------------------------------------ neck bite
## Close in front of it (and out of its shell): the head draws back with its jaws wide, the
## neck shoots out at you and the jaws snap shut (neck_bite_damage), then it pulls back.
func _tick_neck_bite(delta: float) -> void:
	_nb_cd -= delta
	if _nb < 0.0:
		_nb_ext = move_toward(_nb_ext, 0.0, delta * 4.0)
		if _nb_cd > 0.0 or _tuck > 0.1 or mode in ["spin", "bounce", "slam", "suck"]:
			return
		var local := body.to_local(player.global_position)      # x forward whichever way it faces
		var head_l := body.to_local(_head_pt())
		if local.x > head_l.x - 10.0 and local.distance_to(head_l) < NB_NEAR + float(def.get("neck_reach", 34)):
			_nb = 0.0
			_nb_hit = false
			_nb_dir = (local - head_l).normalized()
			_nb_dir = Vector2(maxf(_nb_dir.x, 0.5), clampf(_nb_dir.y, -0.6, 0.6)).normalized()
		return
	_nb += delta
	if _nb < NB_WIND:                                            # draw back, jaws open
		_nb_ext = -0.25 * _nb / NB_WIND
		var local := body.to_local(player.global_position) - body.to_local(_head_pt())
		if local.length() > 1.0:                                 # keeps aiming during the wind-up
			_nb_dir = _nb_dir.lerp(Vector2(maxf(local.normalized().x, 0.5), clampf(local.normalized().y, -0.6, 0.6)).normalized(), 1.0 - exp(-8.0 * delta))
	elif _nb < NB_WIND + NB_STRIKE:                              # shoot out
		_nb_ext = lerpf(-0.25, 1.0, (_nb - NB_WIND) / NB_STRIKE)
	elif _nb < NB_WIND + NB_STRIKE + NB_HOLD:                    # snap
		_nb_ext = 1.0
		if not _nb_hit:
			_nb_hit = true
			world._shake = maxf(world._shake, 0.3)
			world.dust.puff(_mouth(), Vector2.ZERO, Color(0.8, 0.9, 0.7), 4)
			if _mouth().distance_to(player.global_position) < 16.0:
				world.hurt_player(float(def.get("neck_bite_damage", 70)), _mouth(), self, false)
				player.velocity += (player.global_position - global_position).normalized() * 220.0
	elif _nb < NB_WIND + NB_STRIKE + NB_HOLD + NB_BACK:          # pull back
		_nb_ext = 1.0 - (_nb - NB_WIND - NB_STRIKE - NB_HOLD) / NB_BACK
	else:
		_nb = -1.0
		_nb_ext = 0.0
		_nb_cd = NB_CD / _k()


# ------------------------------------------------------------------ the rig
## Picks the pre-drawn frame nearest an angle (spec = [first angle, step, frames]).
func _frame(spr: Sprite2D, ang: float) -> void:
	var sp: Array = spr.get_meta("spec")
	spr.frame = clampi(roundi((ang - float(sp[0])) / float(sp[1])), 0, int(sp[2]) - 1)


func _ease(k: String, want: float, rate: float, delta: float) -> float:
	var v: float = _limb.get(k, want)
	v = lerpf(v, want, 1.0 - exp(-rate * delta))
	_limb[k] = v
	return v


func _pose(delta: float) -> void:
	var tuck_want := 1.0 if mode in ["spin", "bounce"] and _mt > 0.2 else 0.0
	_tuck = move_toward(_tuck, tuck_want, delta * 4.0)
	var jaw_want := 1.0 if (mode == "suck" and _mt > 0.3) or (mode == "plants" and _mt > 0.4) else 0.0
	_jaw = move_toward(_jaw, jaw_want, delta * 3.0)
	var tucked := _tuck >= 0.5
	for k in ["flipper_far", "rear_far", "tail", "neck", "head", "flipper", "rear"]:
		parts[k].visible = not tucked
	var sf := int(_t * 3.0) % 4
	for i in 4:
		shells[i].visible = not tucked and i == sf
	spin_spr.visible = tucked
	if tucked:
		spin_spr.frame = posmod(int(_spin_f), spin_spr.hframes)
	else:
		_spin_f = 0.0
	# rowing: a slow, heavy stroke (faster when it boosts); the slam raises both flippers then drives them down
	var row := _t * (3.6 if mode == "boost" and _mt > 0.5 else 1.7) * _k()
	var f_near := 0.35 + 0.5 * sin(row)
	var f_far := -0.15 + 0.45 * sin(row + 0.8)
	var rate := 10.0
	if mode == "slam":
		if _mt < 1.0:
			f_near = -1.45 + 0.08 * sin(_t * 30.0)
			f_far = -1.2 + 0.08 * sin(_t * 30.0 + 1.0)
			rate = 6.0
		else:
			f_near = 1.0
			f_far = 0.7
			rate = 30.0
	elif mode == "dying":
		f_near = 0.9
		f_far = 0.6
		rate = 2.0
	_frame(parts.flipper, _ease("flipper", f_near, rate, delta))
	_frame(parts.flipper_far, _ease("flipper_far", f_far, rate, delta))
	_frame(parts.rear, _ease("rear", 0.85 + 0.25 * sin(row + 2.4), 8.0, delta))
	_frame(parts.rear_far, _ease("rear_far", 1.1 + 0.25 * sin(row + 3.0), 8.0, delta))
	_frame(parts.tail, _ease("tail", 0.12 * sin(_t * 1.4), 8.0, delta))
	parts.head.frame = clampi(roundi(_jaw * float(parts.head.hframes - 1)), 0, parts.head.hframes - 1)
	var bob := roundf(sin(_t * 1.2) * 1.5)      # the whole body rises and sinks a pixel or two
	body.position = Vector2(0, bob)
	var rig: Dictionary = def.get("rig", {})
	var hd: Array = rig.get("head", [118, -10])
	var nod := roundf(sin(_t * 1.2 - 0.7) * 1.0)
	var reach := float(def.get("neck_reach", 34))
	var ext := _nb_dir * reach * _nb_ext
	parts.head.position = (Vector2(float(hd[0]), float(hd[1]) + nod) + ext).round()
	var nk: Array = rig.get("neck", [35, -5])
	for i in _necks.size():
		var ns: Sprite2D = _necks[i]
		ns.visible = not tucked and _nb_ext > 0.05
		ns.position = (Vector2(float(nk[0]), float(nk[1])) + ext * float(i + 1) / float(_necks.size())).round()   # the last one meets the head
	if _nb >= 0.0 and _nb < NB_WIND + NB_STRIKE + NB_HOLD:
		parts.head.frame = parts.head.hframes - 1 if _nb < NB_WIND + NB_STRIKE * 0.7 else 0
	var fl := Color(2.2, 2.2, 2.2) if _flash > 0.0 else Color.WHITE
	parts.head.modulate = fl
	parts.tail.modulate = fl


# ------------------------------------------------------------------ drawing
func _draw_fx() -> void:
	for g in _rings:                               # shockwaves: a churned band with a bright front
		var k: float = float(g.r) / float(g.max)
		var a := pow(1.0 - k, 0.6)
		var r: float = g.r
		var w: float = g.w
		var at: Vector2 = g.at
		if float(g.dmg) > 0.0:
			fx.draw_arc(at, maxf(1.0, r - w * 1.5), 0.0, TAU, 96, Color(0.55, 0.8, 0.55, 0.22 * a), w * 3.0)
			fx.draw_arc(at, r, 0.0, TAU, 96, Color(0.95, 1.0, 0.85, 0.95 * a), w)
			fx.draw_arc(at, maxf(1.0, r - w), 0.0, TAU, 96, Color(0.55, 0.85, 0.5, 0.7 * a), maxf(1.0, w * 0.5))
		else:
			fx.draw_arc(at, r, 0.0, TAU, 80, Color(0.85, 1.0, 0.8, 0.5 * a), w)
	if mode == "slam" and _mt < 1.0:                # the tell: water trembling under the raised flippers
		var at2 := global_position + Vector2(35.0 * facing, 13)
		for i in 3:
			fx.draw_arc(at2, 10.0 + fmod(_mt * 60.0 + i * 14.0, 42.0), 0.0, TAU, 32, Color(0.9, 1.0, 0.7, 0.45 * _mt), 2.0)
	for s in _streaks:                             # water rushing into its jaws
		var a: Vector2 = s[0]
		var b: Vector2 = s[2]
		var u := float(s[1]) / 0.5
		var p := a.lerp(b, u)
		fx.draw_line(p, p.lerp(b, 0.15), Color(0.8, 0.95, 1.0, 0.6 * (1.0 - u)), 1.0)
