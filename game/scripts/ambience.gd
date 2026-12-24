extends Node2D
## Underwater ambience (world.amb, z 30 - under the lightmap so night and caves dim it):
##  - bubbles: ambient streams from vents, clams and floor cracks; bursts on hits / breaks / blasts /
##    dashes (burst); the diver breathes out and leaves a trail when swimming fast; wakes behind
##    fast creatures. Bubbles wobble up and pop on ceilings.
##  - trails: fading lines along the path of every creature faster than WAKE_MIN (and darting school
##    fish), longer and double-lined for big swimmers (_track).
##  - silt: sand puffs (world.dust) when the diver or a big creature moves fast near the floor.
##  - rings: shockwave ripples (explosions, boss slams, quake maces) via ring().
##  - top: per world column, the first solid row from the top (light occluder), refreshed a few
##    columns a frame; caustics.gd and the ray shader's occlusion strip read it.
## Effects low: a third of the bubbles, no ambient streams / wakes / silt.

const MAX := 320
const RISE := 24.0                 # top rise speed, px/s
const WAKE_MIN := 16.0             # px/s: creatures faster than this leave a trail (scaled up to WAKE_FULL)
const WAKE_FULL := 90.0
const SCHOOL_MIN := 26.0           # school fish: only when they dart
const TRAIL_PTS := 16              # points kept per trail
const SCHOOL_MAX := 90             # school fish tracked per frame
const BUB_COL := Color(0.78, 0.95, 1.0, 0.75)
const WAKE_COL := Color(0.78, 0.96, 1.0, 0.5)
var world
var low := false
var bubbles: Array = []            # [pos, vel, age, life, r, phase]
var pops: Array = []               # [pos, age]
var rings: Array = []              # [pos, age, r]
var trails := {}                   # id -> {pts: [[pos, age, k]], life, w}
var streams: Array = []            # [pos, time left, rate, acc]
var top := {}                      # world column -> first solid row from the top
var _scan_x := 0
var _last := {}                    # creature instance id -> last position
var _breath := 2.5
var _stream_t := 1.0
var _trail := 0.0
var _silt := 0.0
var _clean := 2.0


func setup(w) -> void:
	world = w
	z_index = 30


## Burst of n bubbles at pos (hits, breaks, blasts, dashes).
func burst(pos: Vector2, n: int, spread := 5.0, speed := 22.0) -> void:
	if low:
		n = maxi(1, n / 3)
	for i in n:
		var v := Vector2.from_angle(randf() * TAU) * randf_range(0.3, 1.0) * speed + Vector2(0, -8)
		bubble(pos + Vector2(randf_range(-spread, spread), randf_range(-spread, spread)), v, _size())


func bubble(pos: Vector2, vel: Vector2, r: int) -> void:
	if bubbles.size() >= MAX or world.point_solid(pos):
		return
	bubbles.append([pos, vel, 0.0, randf_range(3.0, 7.0), r, randf() * TAU])


## Shockwave ripple of radius r px (explosions, slams).
func ring(pos: Vector2, r: float) -> void:
	rings.append([pos, 0.0, r])
	burst(pos, int(clampf(r / 6.0, 3.0, 16.0)), r * 0.3, 30.0)


func _size() -> int:
	var k := randf()
	return 1 if k < 0.55 else (2 if k < 0.88 else 3)


## First solid row from the top in column x (cached; refreshed in rotation).
func top_row(x: int) -> int:
	if not top.has(x):
		top[x] = _scan(x)
	return top[x]


func _scan(x: int) -> int:
	if x < 0 or x >= world.W:
		return 0
	for y in world.H:
		var m = world.solid.get(Vector2i(x, y))
		if m != null and m != world.Mat.ICE and m != world.Mat.BLUEICE:   # sunlight passes through ice
			return y
	return world.H


func _process(delta: float) -> void:
	if world == null or not world._built:
		return
	low = str(Touch.cfg.get("effects", "high")) == "low"
	var view: Rect2 = world.view_rect()
	var x0 := int(view.position.x / 8.0) - 1
	var x1 := int(view.end.x / 8.0) + 1
	for i in 10:                                       # rotate a few column scans per frame
		_scan_x = x0 + posmod(_scan_x - x0 + 1, maxi(1, x1 - x0 + 1))
		top[_scan_x] = _scan(_scan_x)
	_tick_player(delta)
	if not low:
		_tick_creatures(delta, view)
		_tick_streams(delta, view)
	_tick_bubbles(delta, view)
	queue_redraw()


func _tick_player(delta: float) -> void:
	var p = world.player
	var v: Vector2 = p.velocity
	var sp := v.length()
	var head: Vector2 = p.global_position + Vector2(3.0 * float(p.facing), -5.0)
	_breath -= delta
	if _breath <= 0.0:                                 # breathing out: a little puff every few seconds
		_breath = randf_range(3.0, 5.5)
		for i in randi_range(2, 4):
			bubble(head + Vector2(randf_range(-1, 1), -i * 2.0), Vector2(randf_range(-4, 4), -10.0 - i * 3.0), 1 if i > 0 else 2)
	if sp > 70.0:                                      # swimming fast: a trail of bubbles off the tail
		_trail += delta * sp / 26.0 * (0.35 if low else 1.0)
		while _trail >= 1.0:
			_trail -= 1.0
			bubble(p.global_position - v.normalized() * 6.0 + Vector2(randf_range(-2, 2), randf_range(-2, 2)),
					-v * 0.08 + Vector2(0, -6), 1 if randf() < 0.7 else 2)
	if not low:
		_silt -= delta
		if sp > 55.0 and _silt <= 0.0:
			_kick(p.global_position, v, 12.0)


## Silt kick-up: a sand puff off the floor below pos (within reach px) when moving fast.
func _kick(pos: Vector2, v: Vector2, reach: float) -> void:
	for dy in [4.0, 8.0, reach]:
		var at := pos + Vector2(0, dy)
		if world.point_solid(at):
			var c := Vector2i((at / 8.0).floor())
			var m = world.solid.get(c, -1)
			if m is int and m >= 0:
				var col: Color = world.mat_color(m).lightened(0.15)
				world.dust.puff(Vector2(at.x, c.y * 8.0 - 1.0), Vector2(-v.x * 0.15, -6.0), col, 3)
				_silt = 0.07
			return


func _tick_creatures(delta: float, view: Rect2) -> void:
	var r := view.grow(24.0)
	var seen := {}
	for c in Game.live_creatures():
		if not is_instance_valid(c) or not c.visible:
			continue
		var pos: Vector2 = c.global_position
		if not r.has_point(pos):
			continue
		var big: float = c.hit_radius() if c.has_method("hit_radius") else 6.0
		var sp := _track(c.get_instance_id(), pos, delta, big, WAKE_MIN, seen)
		if sp > 0.0:
			if randf() < delta * sp / 60.0 * (0.5 + big / 12.0):
				bubble(pos - Vector2(randf_range(-2, 2), randf_range(-2, 2)), Vector2(0, -6), 1 if big < 10.0 else _size())
			if big > 10.0 and sp > 40.0 and randf() < 0.2:
				_kick(pos, Vector2(sp, 0), big + 6.0)
	var n := 0
	for sc in world.fish_root.get_children():          # school fish: trails when they dart
		var fish = sc.get("_fish")
		if not (fish is Array) or not (sc.get("area") is Rect2) or not r.intersects(sc.area):
			continue
		for f in fish:
			if n >= SCHOOL_MAX:
				break
			var node = f.get("node")
			if not is_instance_valid(node) or not node.visible:
				continue
			var pos: Vector2 = node.global_position
			if r.has_point(pos):
				n += 1
				_track(node.get_instance_id(), pos, delta, 3.0, SCHOOL_MIN, seen)
	for id in trails.keys():                           # age the trails; drop finished ones
		var t: Dictionary = trails[id]
		var pts: Array = t.pts
		for q in pts:
			q[1] += delta
		while not pts.is_empty() and pts[0][1] > t.life:
			pts.pop_front()
		if pts.is_empty() and not seen.has(id):
			trails.erase(id)
	_clean -= delta
	if _clean <= 0.0:
		_clean = 2.0
		for k in _last.keys():
			if not seen.has(k):
				_last.erase(k)


## Records a mover's position; returns its speed when it is leaving a trail (else 0).
## Size (hit radius px) sets how long and wide the trail is: sharks long double lines, small fish a short thread.
func _track(id: int, pos: Vector2, delta: float, size: float, min_sp: float, seen: Dictionary) -> float:
	seen[id] = true
	var prev = _last.get(id)
	_last[id] = pos
	if prev == null:
		return 0.0
	var sp: float = (prev as Vector2).distance_to(pos) / maxf(delta, 0.001)
	if sp < min_sp or sp > 1500.0:
		return 0.0
	var sk := clampf((size - 3.0) / 17.0, 0.0, 1.0)
	if not trails.has(id):
		trails[id] = {"pts": [], "life": 0.3 + 0.5 * sk, "w": 1.0 + sk * 6.0}
	var pts: Array = trails[id].pts
	if pts.is_empty() or (pts[-1][0] as Vector2).distance_to(pos) >= 2.0:
		pts.append([pos, 0.0, clampf((sp - min_sp) / (WAKE_FULL - min_sp), 0.25, 1.0)])
		if pts.size() > TRAIL_PTS:
			pts.pop_front()
	return sp


func _tick_streams(delta: float, view: Rect2) -> void:
	var near := view.grow(16.0)
	for v in world.vents:                              # superhot vents: a steady column
		if is_instance_valid(v) and near.has_point(v.global_position) and randf() < delta * 9.0:
			bubble(v.global_position + Vector2(randf_range(-4, 4), -2), Vector2(randf_range(-3, 3), -16), _size())
	for c in world.clams:                              # giant clams breathe now and then
		if is_instance_valid(c) and near.has_point(c.global_position) and randf() < delta * 0.7:
			burst(c.global_position + Vector2(0, -6), 3, 2.0, 6.0)
	_stream_t -= delta
	if _stream_t <= 0.0 and streams.size() < 5:        # a new crack starts seeping somewhere in view
		_stream_t = randf_range(1.0, 2.5)
		var spot := _floor_spot(view)
		if spot != Vector2.INF:
			streams.append([spot, randf_range(2.0, 6.0), randf_range(2.5, 6.0), 0.0])
	for i in range(streams.size() - 1, -1, -1):
		var s: Array = streams[i]
		s[1] -= delta
		s[3] += delta * s[2]
		while s[3] >= 1.0:
			s[3] -= 1.0
			bubble(s[0] + Vector2(randf_range(-1, 1), 0), Vector2(randf_range(-2, 2), -10), 1 if randf() < 0.6 else 2)
		if s[1] <= 0.0 or not near.has_point(s[0]):
			streams.remove_at(i)


## A random open cell resting on a solid one in view (the top of a floor block), or INF.
func _floor_spot(view: Rect2) -> Vector2:
	for t in 6:
		var x := int((view.position.x + randf() * view.size.x) / 8.0)
		var y := int((view.position.y + randf() * view.size.y * 0.8) / 8.0)
		for k in 14:
			var c := Vector2i(x, y + k)
			if world.solid.has(c) and not world.solid.has(c + Vector2i.UP) and not world.shape.has(c):
				return Vector2(c.x * 8.0 + randf_range(2, 6), c.y * 8.0 - 1.0)
	return Vector2.INF


func _tick_bubbles(delta: float, view: Rect2) -> void:
	var far := view.grow(64.0)
	for i in range(bubbles.size() - 1, -1, -1):
		var b: Array = bubbles[i]
		b[2] += delta
		var v: Vector2 = b[1]
		v.x = v.x * pow(0.08, delta) + sin(b[2] * 5.0 + b[5]) * 6.0 * delta * 4.0
		v.y = move_toward(v.y, -RISE * (0.6 + 0.2 * b[4]), 40.0 * delta)
		b[1] = v
		var np: Vector2 = b[0] + v * delta
		if world.point_solid(np + Vector2(0, -b[4])):  # touched a ceiling: pop
			pops.append([b[0], 0.0])
			bubbles.remove_at(i)
			continue
		b[0] = np
		if b[2] >= b[3] or not far.has_point(np):
			if b[2] >= b[3]:
				pops.append([np, 0.0])
			bubbles.remove_at(i)
	for i in range(pops.size() - 1, -1, -1):
		pops[i][1] += delta
		if pops[i][1] > 0.16:
			pops.remove_at(i)
	for i in range(rings.size() - 1, -1, -1):
		rings[i][1] += delta
		if rings[i][1] > 0.55:
			rings.remove_at(i)


func _draw() -> void:
	for id in trails:                                  # trails: fading lines along the path, wider for big swimmers
		var t: Dictionary = trails[id]
		var pts: Array = t.pts
		var w: float = t.w
		for i in range(1, pts.size()):
			var p0: Vector2 = pts[i - 1][0]
			var p1: Vector2 = pts[i][0]
			var age: float = pts[i][1] / t.life
			var a: float = (1.0 - age) * pts[i][2] * WAKE_COL.a
			if a <= 0.02:
				continue
			var c := Color(WAKE_COL, a)
			if w < 2.5:
				draw_line(p0, p1, c, 1.0)
				continue
			var nrm := (p1 - p0).orthogonal().normalized() * (w * 0.5 * (0.6 + 0.4 * age))
			draw_line(p0 + nrm, p1 + nrm, c, 1.0)
			draw_line(p0 - nrm, p1 - nrm, c, 1.0)
			draw_line(p0, p1, Color(c, a * 0.35), 1.0)
	for b in bubbles:
		var p: Vector2 = (b[0] as Vector2).round()
		var a := clampf((b[3] - b[2]) * 2.0, 0.0, 1.0)
		var c := Color(BUB_COL, BUB_COL.a * a)
		match int(b[4]):
			1:
				draw_rect(Rect2(p, Vector2.ONE), c)
			2:
				draw_rect(Rect2(p + Vector2(0, -1), Vector2(2, 1)), c)
				draw_rect(Rect2(p + Vector2(-1, 0), Vector2(1, 2)), c)
				draw_rect(Rect2(p + Vector2(2, 0), Vector2(1, 2)), c)
				draw_rect(Rect2(p + Vector2(0, 2), Vector2(2, 1)), Color(c, c.a * 0.6))
				draw_rect(Rect2(p, Vector2.ONE), Color(1, 1, 1, a * 0.9))
			_:
				draw_arc(p + Vector2(0.5, 0.5), 2.5, 0.0, TAU, 12, c, 1.0)
				draw_rect(Rect2(p + Vector2(-1, -1), Vector2.ONE), Color(1, 1, 1, a * 0.9))
	for q in pops:
		var d: float = 1.0 + q[1] * 18.0
		var c := Color(BUB_COL, (1.0 - q[1] / 0.16) * 0.8)
		for o in [Vector2(-d, 0), Vector2(d, 0), Vector2(0, -d), Vector2(0, d)]:
			draw_rect(Rect2(((q[0] as Vector2) + o).round(), Vector2.ONE), c)
	for r in rings:                                    # shockwave: a bright ring and a faint one behind it
		var t: float = r[1] / 0.55
		var rad: float = r[2] * (0.2 + 0.8 * sqrt(t))
		var a := (1.0 - t) * 0.7
		draw_arc(r[0], rad, 0.0, TAU, 48, Color(0.85, 0.97, 1.0, a), 1.5)
		draw_arc(r[0], rad * 0.82, 0.0, TAU, 40, Color(0.85, 0.97, 1.0, a * 0.35), 1.0)
