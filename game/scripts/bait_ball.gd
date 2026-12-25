extends "res://scripts/fish_school.gd"
## Blue water bait school (pelagic.gd makes these, high above everything else): 160-240 fish that
## move as one body and take shapes. Each fish steers to a slot of the current shape (a spring), so
## the school morphs smoothly between them:
##   stream  a long ribbon that follows the leader's own path (snakes in S-curves as it turns)
##   cloud   a loose oval sheet drifting along
##   ball    a tight milling bait ball (it balls up the moment something hunts it)
##   split   two halves of the ball pushed apart round a predator charging through (fountain effect)
## Every fish also bolts away from any threat close to it (you, hunting predators, anything big that
## pelagic.gd reports near), so a hole opens round an attacker; a strike throws a flash of fish outward.
## Styles (def school.style): "flyer" (flying fish: threatened fish spread their wings and glide off
## in straight lines, then come back), "raft" (young mahi: keep round their seaweed raft).
## Leaving: STAY s seen, then it swims off and fades; SHATTER of the fish gone -> the rest split every
## way and fade. Gone = freed (pelagic.gd sends a new school, often another species).
##
## Drawing: no node per fish. The whole school is ONE MultiMeshInstance2D (one draw call; frame per
## instance in INSTANCE_CUSTOM, shaders/school_mm.gdshader), its buffer written in one go each frame
## while the school is on screen. Off screen nothing is uploaded and the fish are steered rarely.
## Fish live in packed arrays (_p position, _v velocity, _t anim ...); _fish holds one small handle
## dict per fish {i (its index), alive} for eco_hunt.gd (fish_pos / fish_ok); a dead fish is swap-removed.

var pelagic := true
var style := ""
var raft: Node2D = null
var band := Vector2(0, 0)          # top / bottom y the leader keeps to (pelagic.gd sets it)
var _shape := "stream"
var _next_shape := 0.0
var _trail: Array = []             # leader path, newest first, a point every TRAIL_STEP px
var _ball_r := 20.0
var _mill := 0.0
var _mill_dir := 1.0
var _split_axis := Vector2.UP
var _split_t := 0.0
var _threats: Array = []           # [pos, time left]
var _flash: Array = []             # [pos, time left]: strikes (fish nearby burst outward)
var _len := 120.0
var _wid := 14.0
var _heading := Vector2.RIGHT
var _ball_t := 0.0                 # threatened for a while: stays balled up
var _mm: MultiMesh
var _mmi: MultiMeshInstance2D
var _buf := PackedFloat32Array()
var _frames := 2
var _half := Vector2(4, 2)         # half a frame, px
var _p := PackedVector2Array()
var _v := PackedVector2Array()
var _gdir := PackedVector2Array()
var _t := PackedFloat32Array()
var _hp := PackedFloat32Array()
var _u := PackedFloat32Array()
var _vv := PackedFloat32Array()
var _a := PackedFloat32Array()
var _rr := PackedFloat32Array()
var _side := PackedFloat32Array()
var _glide := PackedFloat32Array()
var _wob := PackedFloat32Array()
var _fl := PackedByteArray()

const TRAIL_STEP := 3.0
const AVOID := 30.0                # px: fish bolt from a threat this close
const AVOID_BIG := 40.0
const FLASH_R := 64.0
const MAX_FISH_SPEED := 150.0
const EVERY := 3                   # fish are stepped + redrawn once every EVERY frames (EVERY * 2 off screen),
                                   # schools staggered so their work falls on different frames
var _acc := 0.0
var _frame_i := 0
var _phase := 0
const STRIDE := 16                 # floats per instance: transform 8 + colour 4 + custom 4
static var cost_us := 0            # eco watch world: time spent in every bait school's _process
static var _shader: Shader


func setup_ball(d: Dictionary, count: int, at: Vector2, b: Vector2, p: Node2D, seed_: int, w: Node2D) -> void:
	def = d
	world = w
	player = p
	band = b
	_rng.seed = seed_
	_phase = _rng.randi() % (EVERY * 2)
	var sp: Dictionary = d.get("school", {})
	style = str(sp.get("style", ""))
	_speed = float(sp.get("speed", 34.0))
	_count0 = count
	_stay = _rng.randf_range(STAY[0], STAY[1])
	_leader = at
	home_x = at.x
	_heading = Vector2(1.0 if _rng.randf() < 0.5 else -1.0, 0)
	_leader_vel = _heading * _speed
	_target = _random_point()
	var rn := sqrt(float(count))
	_ball_r = rn * (4.4 if style != "raft" else 4.8)
	_len = rn * (26.0 if style != "flyer" else 32.0)
	_wid = 10.0 + rn * 1.7
	_mill_dir = 1.0 if _rng.randf() < 0.5 else -1.0
	_shape = "cloud" if style == "raft" else ("stream" if _rng.randf() < 0.6 else "cloud")
	_next_shape = _rng.randf_range(8.0, 16.0)
	_ga = 0.0
	_shift_a = 1.0
	for i in int(_len / TRAIL_STEP) + 4:
		_trail.append(at - _heading * TRAIL_STEP * i)
	var tex: Texture2D = d.tex
	_frames = maxi(1, int(d.get("frames", 2)))
	var fs := Vector2(tex.get_width() / float(_frames), tex.get_height())
	_half = fs * 0.5
	if _shader == null:
		_shader = load("res://shaders/school_mm.gdshader")
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_2D
	_mm.use_colors = true
	_mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = fs
	_mm.mesh = q
	_mm.instance_count = count
	_mmi = MultiMeshInstance2D.new()
	_mmi.multimesh = _mm
	_mmi.texture = tex
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("frames", float(_frames))
	_mmi.material = mat
	add_child(_mmi)
	_p.resize(count)
	_v.resize(count)
	_gdir.resize(count)
	_t.resize(count)
	_hp.resize(count)
	_u.resize(count)
	_vv.resize(count)
	_a.resize(count)
	_rr.resize(count)
	_side.resize(count)
	_glide.resize(count)
	_wob.resize(count)
	_fl.resize(count)
	for i in count:
		_p[i] = at + Vector2(_rng.randf_range(-_len * 0.4, _len * 0.4), _rng.randf_range(-_wid, _wid))
		_v[i] = _leader_vel
		_t[i] = _rng.randf() * 2.0
		_hp[i] = float(def.hp)
		_u[i] = _rng.randf()
		_vv[i] = _rng.randf_range(-1.0, 1.0)
		_a[i] = float(i) * 2.39996                     # sunflower spiral slots for the ball
		_rr[i] = sqrt((float(i) + 0.5) / float(count))
		_wob[i] = _rng.randf() * TAU
		_fish.append({"i": i, "alive": true})
	_buf.resize(count * STRIDE)
	for i in count:                                   # colour (fade) stays 1: written once
		for k in 4:
			_buf[i * STRIDE + 8 + k] = 1.0
	_update_area()
	_upload()


func _update_area() -> void:
	var span := Vector2(_len + 80.0, _wid * 2.0 + _ball_r * 2.0 + 60.0)
	area = Rect2(_leader - span * 0.5, span)


# ------------------------------------------------------------------ school interface (no nodes)
func fish_pos(f: Dictionary) -> Vector2:
	return _p[int(f.i)] if f.alive else Vector2.INF


func fish_ok(f: Dictionary) -> bool:
	return f.alive


func fish_vel(f: Dictionary) -> Vector2:
	return _v[int(f.i)] if f.alive else Vector2.ZERO


## Swap-remove fish k: the last fish takes its index (its handle follows).
func _remove(k: int) -> void:
	var last := _p.size() - 1
	_fish[k].alive = false
	if k != last:
		_p[k] = _p[last]; _v[k] = _v[last]; _gdir[k] = _gdir[last]; _t[k] = _t[last]; _hp[k] = _hp[last]
		_u[k] = _u[last]; _vv[k] = _vv[last]; _a[k] = _a[last]; _rr[k] = _rr[last]; _side[k] = _side[last]
		_glide[k] = _glide[last]; _wob[k] = _wob[last]; _fl[k] = _fl[last]
		_fish[k] = _fish[last]
		_fish[k].i = k
	_p.resize(last)
	_v.resize(last)
	_gdir.resize(last)
	_t.resize(last)
	_hp.resize(last)
	_u.resize(last)
	_vv.resize(last)
	_a.resize(last)
	_rr.resize(last)
	_side.resize(last)
	_glide.resize(last)
	_wob.resize(last)
	_fl.resize(last)
	_fish.resize(last)


## pelagic.gd / eco_hunt.gd / marlins: something dangerous is here.
func danger(from: Vector2) -> void:
	_danger = from
	_danger_t = 0.6
	if _threats.size() < 10:
		_threats.append([from, 0.25])


func eaten(f: Dictionary, from: Vector2) -> void:
	if not f.alive:
		return
	var at: Vector2 = _p[int(f.i)]
	world.bleed(at, 3.0, (at - from).normalized() * 10.0)
	_remove(int(f.i))
	_strike(at)


func _near(a: Vector2, b: Vector2, r: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	var box := Rect2(a, Vector2.ZERO).expand(b).grow(r)
	for k in _p.size():
		var p := _p[k]
		if box.has_point(p) and Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < r:
			out.append(k)
	out.reverse()                                     # highest index first: swap-removes stay valid
	return out


func hit_segment(a: Vector2, b: Vector2, dmg: float) -> void:
	if modulate.a < 0.5:
		return
	for k in _near(a, b, 6.0):
		_hit_fish(_fish[k], a, dmg)


func touches(p: Vector2, r: float) -> bool:
	if modulate.a < 0.5 or not area.grow(r).has_point(p):
		return false
	for q in _p:
		if q.distance_to(p) < r + 4.0:
			return true
	return false


func hit_circle(p: Vector2, r: float, dmg: float) -> void:
	if modulate.a < 0.5 or not area.grow(r).has_point(p):
		return
	for k in _near(p, p, r + 4.0):
		_hit_fish(_fish[k], p, dmg)


func _hit_fish(f: Dictionary, from: Vector2, dmg: float) -> void:
	if not f.alive:
		return
	var k := int(f.i)
	var at: Vector2 = _p[k]
	_strike(at)
	_hp[k] -= dmg
	_v[k] = (at - from).normalized() * 120.0
	Game.dealt(dmg)
	Game.popup.emit(at + Vector2(0, -6), str(int(dmg)), Color(1, 0.85, 0.3))
	if _hp[k] <= 0.0:
		world.dust.puff(at, Vector2(0, -6), Color(0.95, 0.9, 1.0), 6)
		world.bleed(at, maxf(_half.x, _half.y) * 0.8, _v[k] * 0.2)     # no drops: blue-water bait gives no fish guts
		_remove(k)


func _strike(at: Vector2) -> void:
	_flash.append([at, 0.35])
	_panic = 3.0
	_ball_t = maxf(_ball_t, 6.0)


func _burst(_at: Vector2) -> void:
	pass                                            # the flash does this here


## A marlin's bill tears through: every fish within 5 px of a-b dies. Returns how many.
func pierce(a: Vector2, b: Vector2, from: Vector2) -> int:
	if _gone != "" or modulate.a < 0.4:
		return 0
	var hit := _near(a, b, 5.0)
	for k in hit:
		eaten(_fish[k], from)
	if hit.size() > 0 or Geometry2D.get_closest_point_to_segment(_leader, a, b).distance_to(_leader) < _ball_r * 1.5:
		_split_axis = (b - a).normalized()
		_split_t = 2.2
		_shape = "split"
		for k in _p.size():
			_side[k] = signf((_p[k] - a).cross(b - a))
	return hit.size()


## A thresher's tail whips into us: up to n fish within r px of at are stunned and die.
func slap(at: Vector2, r: float, n: int) -> int:
	var hit := _near(at, at, r)
	var k := 0
	for i in hit:
		if k >= n:
			break
		eaten(_fish[i], at)
		k += 1
	return k


func reseat(_rect: Rect2, _d: Dictionary) -> void:
	pass                                            # pelagic.gd sends a fresh school instead


func _go_away() -> void:
	world.eco_stats.school_left += 1
	queue_free()


func _random_point() -> Vector2:
	if style == "raft" and is_instance_valid(raft):
		return raft.position + Vector2(_rng.randf_range(-36, 36), _rng.randf_range(4, 26))
	if str(def.get("prey_kind", "")) == "krill":       # krill drift about round you under the ice
		return Vector2(player.global_position.x + _rng.randf_range(-170.0, 170.0), _rng.randf_range(band.x, band.y))
	var x := _leader.x + _heading.x * _rng.randf_range(80.0, 260.0) + _rng.randf_range(-40.0, 40.0)
	if absf(x - home_x) > 500.0:
		x = home_x + signf(x - home_x) * 300.0       # wanders, but keeps round its home stretch
	return Vector2(x, _rng.randf_range(band.x, band.y))


# ------------------------------------------------------------------ frame
func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_run(delta)
	cost_us += Time.get_ticks_usec() - t0


func _run(delta: float) -> void:
	_shift_a = move_toward(_shift_a, 1.0 if on_shift() else 0.0, delta * 1.0)
	var seen: bool = world.view_rect().grow(24.0).intersects(area)
	if _gone == "":
		_ga = move_toward(_ga, 1.0, delta * 0.8)
		if seen:
			_seen_t += delta
		if _count0 >= 3 and _fish.size() <= int(floor(_count0 * (1.0 - SHATTER))):
			_gone = "scatter"                       # most of the school is gone: the rest split every way
			for k in _v.size():
				_v[k] = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(70.0, 120.0)
		elif _seen_t > _stay or _fish.is_empty():
			_gone = "leave"
	else:
		_ga -= delta / (3.0 if _gone == "leave" else 2.0)
		if _ga <= 0.0:
			_go_away()
			return
	modulate.a = _shift_a * _ga
	if _gone != "scatter":
		_tick_threats(delta)
		_tick_leader(delta)
		_trail_push()
	_acc += delta
	_frame_i += 1
	if (_frame_i + _phase) % (EVERY if seen else EVERY * 2) != 0:
		return                                        # the fish wait for their frame
	var dt := minf(_acc, 0.25)
	_acc = 0.0
	if _gone == "scatter":
		for k in _p.size():
			_p[k] += _v[k] * dt
			_v[k] *= 1.0 + 0.4 * dt
			_t[k] += dt * 10.0
	else:
		_tick_fish(dt, seen)
	_update_area()
	if seen:
		_upload()
	_mmi.visible = seen


## Writes every fish into the MultiMesh buffer in one go (one draw for the whole school). The tilt
## comes from a small table (TILTS steps), no trig per fish.
const TILTS := 9
static var _cs: PackedFloat32Array
static var _sn: PackedFloat32Array


func _upload() -> void:
	if _cs.is_empty():
		_cs.resize(TILTS)
		_sn.resize(TILTS)
		for k in TILTS:
			var a := (float(k) / float(TILTS - 1) * 2.0 - 1.0) * 0.8
			_cs[k] = cos(a)
			_sn[k] = sin(a)
	var n := _p.size()
	if _mm.instance_count != n:
		_mm.instance_count = n                       # (fish died: the buffer shrinks with them)
		_buf.resize(n * STRIDE)
	var half := float(TILTS - 1) * 0.5
	var i := 0
	for k in n:
		var v := _v[k]
		var left := v.x < -3.0 or (v.x <= 3.0 and v.x >= -3.0 and _fl[k] == 1)
		_fl[k] = 1 if left else 0
		var ax := absf(v.x) + 0.001
		var ti := clampi(int(round((clampf(v.y / ax, -1.03, 1.03) / 1.03) * half + half)), 0, TILTS - 1)
		var c := _cs[ti]
		var sn := _sn[ti]
		var p := _p[k]
		# [x.x, y.x, 0, origin.x, x.y, y.y, 0, origin.y]: x axis flipped when facing left, tilted with the swim
		if left:
			_buf[i] = -c
			_buf[i + 1] = sn
			_buf[i + 4] = sn
			_buf[i + 5] = c
		else:
			_buf[i] = c
			_buf[i + 1] = -sn
			_buf[i + 4] = sn
			_buf[i + 5] = c
		_buf[i + 3] = p.x
		_buf[i + 7] = p.y
		_buf[i + 12] = 2.0 if _glide[k] > 0.0 else float(int(_t[k]) & 1)
		i += STRIDE
	_mm.buffer = _buf
	_mm.custom_aabb = AABB(Vector3(area.position.x, area.position.y, -1.0), Vector3(area.size.x, area.size.y, 2.0))


func _tick_threats(delta: float) -> void:
	_panic -= delta
	_ball_t -= delta
	_split_t -= delta
	for i in range(_threats.size() - 1, -1, -1):
		_threats[i][1] -= delta
		if _threats[i][1] <= 0.0:
			_threats.remove_at(i)
	for i in range(_flash.size() - 1, -1, -1):
		_flash[i][1] -= delta
		if _flash[i][1] <= 0.0:
			_flash.remove_at(i)
	var pp: Vector2 = player.global_position
	if pp.distance_to(_leader) < _ball_r + 70.0 and not Game.tank_calm:
		_threats.append([pp, delta * 1.5])
	var near := INF
	for t in _threats:
		near = minf(near, (t[0] as Vector2).distance_to(_leader))
	if near < _ball_r + 90.0:
		_ball_t = maxf(_ball_t, 4.0)
	if _split_t > 0.0:
		_shape = "split"
	elif _ball_t > 0.0 and style != "flyer":
		_shape = "ball"
	elif _shape == "ball" or _shape == "split":
		_shape = "cloud"
		_next_shape = _rng.randf_range(4.0, 8.0)
	else:
		_next_shape -= delta
		if _next_shape <= 0.0:
			_next_shape = _rng.randf_range(8.0, 16.0)
			if style != "raft":
				_shape = "stream" if _shape == "cloud" else ("cloud" if _rng.randf() < 0.6 else "stream")
	if _shape == "ball" and _split_t <= 0.0:          # a predator charging right through: it parts round it
		for t in _threats:
			var tp: Vector2 = t[0]
			if tp.distance_to(_leader) < _ball_r * 0.9 and tp != pp:
				_split_axis = (_leader - tp).normalized().orthogonal()
				_split_t = _rng.randf_range(1.6, 2.6)
				for k in _p.size():
					_side[k] = signf((_p[k] - tp).dot(_split_axis.orthogonal()))
				break


func _tick_leader(delta: float) -> void:
	var th := Vector2.INF
	var td := INF
	for t in _threats:
		var d := (t[0] as Vector2).distance_to(_leader)
		if d < td:
			td = d
			th = t[0]
	var fast := _speed
	if _gone == "leave":
		_target = _leader + (_leader - player.global_position).normalized() * 300.0
		fast = _speed * 1.6
	elif th != Vector2.INF and td < _ball_r + 100.0:
		var away := (_leader - th).normalized()
		_target = _leader + Vector2(away.x, away.y * 0.4) * 120.0
		fast = _speed * (1.4 if _shape == "ball" else 2.2)
	elif _leader.distance_to(_target) < 24.0:
		_target = _random_point()
	if style == "raft" and is_instance_valid(raft) and _leader.distance_to(raft.position) > 70.0 and _gone == "":
		_target = raft.position + Vector2(0, 14)
	_target.y = clampf(_target.y, band.x, band.y)
	var want := (_target - _leader).normalized() * fast
	if _shape == "ball":
		want *= 0.45                                # a bait ball barely travels
	_leader_vel = _leader_vel.move_toward(want, (50.0 + fast) * delta)
	var lr: Array = world.slide_move(_leader, _leader_vel, Vector2(4, 3), delta)
	_leader = lr[0]
	_leader_vel = lr[1]
	if lr[2]:
		_target = _random_point()
	if _leader_vel.length() > 4.0:
		_heading = _heading.slerp(_leader_vel.normalized(), clampf(delta * 3.0, 0.0, 1.0))
	_mill += delta * _mill_dir * (1.6 if _shape == "ball" else 0.4)


func _trail_push() -> void:
	if _trail.is_empty() or _leader.distance_to(_trail[0]) >= TRAIL_STEP:
		_trail.push_front(_leader)
		var keep := int(_len / TRAIL_STEP) + 4
		while _trail.size() > keep:
			_trail.pop_back()


## Where fish k wants to be right now.
func _slot(k: int) -> Vector2:
	var wo := _wob[k]
	var wob := Vector2(sin(_mill * 3.0 + wo), cos(_mill * 2.3 + wo * 1.3)) * 2.0
	match _shape:
		"stream":
			var u := _u[k]
			var d: float = u * _len / TRAIL_STEP
			var i := clampi(int(d), 0, _trail.size() - 2)
			var a: Vector2 = _trail[i]
			var b: Vector2 = _trail[i + 1]
			var p := a.lerp(b, d - float(i))
			var n := (a - b).orthogonal().normalized()
			var w := _wid * (0.35 + 0.65 * sin(PI * clampf(u, 0.02, 0.98)))
			return p + n * _vv[k] * w + wob
		"cloud":
			var along := (_u[k] - 0.5) * _len * 0.55
			return _leader + _heading * along + _heading.orthogonal() * _vv[k] * _wid * 1.5 + wob * 1.5
		"ball", "split":
			var rr := _rr[k]
			var ang: float = _a[k] + _mill * (1.4 - rr * 0.6)
			var r := rr * _ball_r
			var c := _leader
			if _shape == "split":
				c += _split_axis.orthogonal() * _side[k] * (_ball_r * 1.3)
				r *= 0.75
			return c + Vector2(cos(ang) * r, sin(ang) * r * 0.78) + wob * 0.5
	return _leader


func _tick_fish(delta: float, seen: bool) -> void:
	# Runs every EVERY frames with the time since: steering (slots, threats, flashes) for every fish on
	# screen (half of them off screen), then every fish moves.
	_tick += 1
	var step := 1 if seen else 2                      # (called every EVERY frames already)
	var fd := delta * step
	var spring := 3.2 if _shape != "ball" else 4.5
	var base_max := maxf(60.0, _speed * 2.4)
	var pp: Vector2 = player.global_position
	var near_threats := PackedVector2Array()           # only threats / flashes that can reach this school
	var reach := area.grow(AVOID_BIG)
	for t in _threats:
		if reach.has_point(t[0]):
			near_threats.append(t[0])
	var flashes := PackedVector2Array()
	for fl in _flash:
		flashes.append(fl[0])
	var calm := near_threats.is_empty() and flashes.is_empty()
	var anim := delta * (8.0 if seen else 0.0)
	var top := band.x - 30.0
	var acc := 260.0 * fd
	var n := _p.size()
	var k := (_tick % step)
	while k < n:                                       # steering for this frame's share
		if _glide[k] <= 0.0:
			var pos := _p[k]
			var desired := (_slot(k) - pos) * spring + _leader_vel
			var maxs := base_max
			if not calm:
				for tp in near_threats:
					var away := pos - tp
					var d := away.length()
					var r := AVOID if tp == pp else AVOID_BIG
					if d < r and d > 0.01:
						desired += away / d * 220.0 * (1.0 - d / r)
						maxs = MAX_FISH_SPEED
						if style == "flyer" and d < r * 0.9 and _rng.randf() < 0.5:
							_glide[k] = _rng.randf_range(0.7, 1.4)
							var g := (away / d).rotated(_rng.randf_range(-0.5, 0.5))
							_gdir[k] = Vector2(g.x, minf(g.y, 0.2) - 0.15).normalized()
							_v[k] = _gdir[k] * 115.0
				for fp in flashes:
					var away := pos - fp
					var d := away.length()
					if d < FLASH_R and d > 0.01:
						desired += away / d * 260.0 * (1.0 - d / FLASH_R)
						maxs = MAX_FISH_SPEED
			if _glide[k] <= 0.0:
				_v[k] = _v[k].move_toward(desired.limit_length(maxs), acc)
		k += step
	for j in n:                                        # every fish moves every frame
		var g := _glide[j]
		if g > 0.0:
			_glide[j] = g - delta
			_p[j] += _gdir[j] * 115.0 * delta
			continue
		var v := _v[j]
		var np := _p[j] + v * delta
		if np.y < top:
			np.y = top
		_p[j] = np
		_t[j] += anim * (1.0 if v.length_squared() < 2500.0 else 1.5)
