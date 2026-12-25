extends RefCounted
## Creature navigation (world.nav, made per build).
## dir(c, from, to, half): the way to swim from `from` toward `to`. Straight at it when the
## body-wide line is clear, else along a tile distance field (BFS over open cells) built round
## the target: walk downhill a few cells and aim at the furthest one the body can reach in a
## straight line, so chasers follow tunnels round rock instead of pressing into it.
## Fields are cached per target cell (FIELD_LIFE s); the player's is kept up to date as you move.
## crowd(c, r): a push away from nearby creatures (one spatial hash per frame), so chasers
## spread out instead of piling into one spot.

const R_PLAYER := 40          # player field radius (tiles)
const R_OTHER := 22           # other targets (hunt marks, cover, home)
const FIELD_LIFE := 0.6       # s a non-player field is reused
const PLAYER_EVERY := 0.2     # s between player field rebuilds (only when the player cell changed)
const MAX_BUILDS := 2         # new fields per frame (others wait: straight line meanwhile)
const WALK := 14              # downhill cells looked along for a visible waypoint
const DIR_LIFE := 0.15        # s a creature's answer is reused
const CROWD_CELL := 24.0      # spatial hash cell (px)

var world: Node2D
var _fields := {}             # Vector2i target cell -> field
var _pfield := {}             # the player's field
var _p_t := 0.0
var _builds := 0
var _frame := -1
var _dirs := {}               # instance id -> [time, dir, to]
var _hash := {}
var _hash_frame := -1
var _now := 0.0
var off := "--nonav" in OS.get_cmdline_user_args()   # test switch: the old straight-line chasing
var built := 0                # stats (eco / perf checks)
var routed := 0


func setup(w: Node2D) -> void:
	world = w


func _tick() -> void:
	var f := Engine.get_process_frames()
	if f == _frame:
		return
	_frame = f
	_builds = 0
	_now = Time.get_ticks_msec() / 1000.0
	if _dirs.size() > 600:
		_dirs.clear()
	for k in _fields.keys():
		if _now - float(_fields[k].t) > FIELD_LIFE * 3.0:
			_fields.erase(k)


func _open(c: Vector2i) -> bool:
	return not world.solid.has(c) and not world.door_shut.has(c) \
			and not (is_instance_valid(world.tanks) and world.tanks.cells.has(c))


## Breadth-first distances from the target cell over open cells within r tiles.
func _build(at: Vector2i, r: int) -> Dictionary:
	built += 1
	var n := r * 2 + 1
	var d := PackedInt32Array()
	d.resize(n * n)
	d.fill(-1)
	var o := at - Vector2i(r, r)
	var q := PackedInt32Array()
	if _open(at):
		d[r * n + r] = 0
		q.append(r * n + r)
	var head := 0
	var solid: Dictionary = world.solid
	var H: int = world.H
	var W: int = world.W
	while head < q.size():
		var i := q[head]
		head += 1
		var x := i % n
		var y := i / n
		var nd := d[i] + 1
		for s in 4:
			var nx := x + (1 if s == 0 else (-1 if s == 1 else 0))
			var ny := y + (1 if s == 2 else (-1 if s == 3 else 0))
			if nx < 0 or ny < 0 or nx >= n or ny >= n:
				continue
			var j := ny * n + nx
			if d[j] >= 0:
				continue
			var c := Vector2i(o.x + nx, o.y + ny)
			if c.x < 0 or c.y < 0 or c.x >= W or c.y >= H or solid.has(c) or not _open(c):
				d[j] = -2
				continue
			d[j] = nd
			q.append(j)
	return {"o": o, "n": n, "d": d, "t": _now, "at": at}


func _field_for(to: Vector2) -> Dictionary:
	var tc := Vector2i((to / world.TILE).floor())
	var pp: Vector2 = world.player.global_position
	var pc := Vector2i((pp / world.TILE).floor())
	if absi(tc.x - pc.x) <= 2 and absi(tc.y - pc.y) <= 2:          # the diver (or right by it)
		if _pfield.is_empty() or (_pfield.at != pc and _now - _p_t > PLAYER_EVERY):
			if _builds < MAX_BUILDS or _pfield.is_empty():
				_builds += 1
				_pfield = _build(pc, R_PLAYER)
				_p_t = _now
		return _pfield
	var key := Vector2i(tc.x >> 1, tc.y >> 1)
	var f: Dictionary = _fields.get(key, {})
	if f.is_empty() or _now - float(f.t) > FIELD_LIFE:
		if _builds >= MAX_BUILDS:
			return f
		_builds += 1
		f = _build(tc, R_OTHER)
		_fields[key] = f
	return f


func _dist(f: Dictionary, c: Vector2i) -> int:
	var x: int = c.x - f.o.x
	var y: int = c.y - f.o.y
	var n: int = f.n
	if x < 0 or y < 0 or x >= n or y >= n:
		return -1
	return f.d[y * n + x]


## Can a body of half size `half` swim straight from a to b?
func clear(a: Vector2, b: Vector2, half: Vector2) -> bool:
	var h := Vector2(minf(half.x, 6.0), minf(half.y, 5.0))
	var L := a.distance_to(b)
	if L < 1.0:
		return true
	var dir := (b - a) / L
	var side := dir.orthogonal() * h.y
	var t := 0.0
	while t <= L:
		var p := a + dir * t
		if world.point_solid(p) or world.point_solid(p + side) or world.point_solid(p - side):
			return t < 6.0 and not world.point_solid(b)        # a fin brushing rock right here is fine
		t += 3.0
	return true


## Which way to swim from `from` to reach `to` (unit vector).
func dir(c: Object, from: Vector2, to: Vector2, half := Vector2(4, 3)) -> Vector2:
	_tick()
	var direct := (to - from).normalized() if from.distance_to(to) > 0.01 else Vector2.ZERO
	if off:
		return direct
	var id: int = c.get_instance_id() if c != null else 0
	var cached: Array = _dirs.get(id, [])
	if not cached.is_empty() and _now - float(cached[0]) < DIR_LIFE and (cached[2] as Vector2).distance_to(to) < 12.0:
		return cached[1] if cached[3] else direct
	var out := direct
	var via := false
	if not clear(from, to, half):
		var f := _field_for(to)
		if not f.is_empty():
			out = _route(f, from, half, direct)
			via = true
	_dirs[id] = [_now, out, to, via]
	return out


## Like dir(), but Vector2.ZERO when the straight line is clear (the caller keeps its own aim).
func route(c: Object, from: Vector2, to: Vector2, half := Vector2(4, 3)) -> Vector2:
	var d := dir(c, from, to, half)
	if off:
		return Vector2.ZERO
	var cached: Array = _dirs.get(c.get_instance_id() if c != null else 0, [])
	return d if not cached.is_empty() and cached[3] else Vector2.ZERO


func _route(f: Dictionary, from: Vector2, half: Vector2, direct: Vector2) -> Vector2:
	var T: int = world.TILE
	var cur := Vector2i((from / T).floor())
	var cd := _dist(f, cur)
	if cd < 0:                                            # body centre over a block edge: nearest open cell
		var best := -1
		var bc := cur
		for oy in range(-2, 3):
			for ox in range(-2, 3):
				var dd := _dist(f, cur + Vector2i(ox, oy))
				if dd >= 0 and (best < 0 or dd < best):
					best = dd
					bc = cur + Vector2i(ox, oy)
		if best < 0:
			return direct                                 # outside the field / cut off: nothing better
		cur = bc
		cd = best
	routed += 1
	var path: Array = [cur]
	for i in WALK:
		var nb := cur
		var nbd := cd
		var nbo := -1
		for oy in range(-1, 2):
			for ox in range(-1, 2):
				if ox == 0 and oy == 0:
					continue
				var c := cur + Vector2i(ox, oy)
				if ox != 0 and oy != 0 and (_dist(f, cur + Vector2i(ox, 0)) < 0 or _dist(f, cur + Vector2i(0, oy)) < 0):
					continue                              # no squeezing through a diagonal crack
				var dd := _dist(f, c)
				if dd < 0 or dd > nbd:
					continue
				var op := _openness(c)
				if dd < nbd or op > nbo:
					nb = c
					nbd = dd
					nbo = op
		if nb == cur:
			break
		cur = nb
		cd = nbd
		path.append(cur)
		if cd == 0:
			break
	for i in range(path.size() - 1, 0, -1):                 # furthest waypoint in a straight swim
		var wp := Vector2(path[i]) * T + Vector2(T, T) * 0.5
		if clear(from, wp, half):
			return (wp - from).normalized()
	if path.size() > 1:
		var wp1 := Vector2(path[1]) * T + Vector2(T, T) * 0.5
		return (wp1 - from).normalized()
	return direct


func _openness(c: Vector2i) -> int:
	var n := 0
	for oy in range(-1, 2):
		for ox in range(-1, 2):
			if _open(c + Vector2i(ox, oy)):
				n += 1
	return n


## A push away from creatures within r px (sum of overlaps, px).
func crowd(c: Node2D, r: float) -> Vector2:
	if off:
		return Vector2.ZERO
	var f := Engine.get_process_frames()
	if f != _hash_frame:
		_hash_frame = f
		_hash.clear()
		for o in Game.live_creatures():
			if not is_instance_valid(o) or o.has_meta("pelagic"):
				continue
			var k := Vector2i((o.global_position / CROWD_CELL).floor())
			if not _hash.has(k):
				_hash[k] = []
			_hash[k].append(o)
	var push := Vector2.ZERO
	var p := c.global_position
	var k0 := Vector2i((p / CROWD_CELL).floor())
	var span := int(ceil(r / CROWD_CELL))
	for oy in range(-span, span + 1):
		for ox in range(-span, span + 1):
			for o in _hash.get(k0 + Vector2i(ox, oy), []):
				if o == c or not is_instance_valid(o):
					continue
				var d: Vector2 = p - o.global_position
				var L := d.length()
				if L < r:
					push += (d / L if L > 0.1 else Vector2.from_angle(randf() * TAU)) * (r - L)
	return push
