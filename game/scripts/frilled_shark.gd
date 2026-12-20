extends "res://scripts/predator.gd"
## Frilled shark (assets/creatures/night.json, ai "frilled"): a really rare night hunter. It
## hunts like a bull shark (predator.gd _hunter), but it is long and eel-like: only the head
## (frilled gills, trident teeth) is a sprite; the body (def.length px) is drawn here along the
## path the head has swum, with a travelling wave rippling down it, a dorsal and an anal fin set
## far back and a small tail fan. So it winds after its head through every turn.
##
## Unlike other swimmers it never flips round on the spot (a long body can't): the AI's heading is
## only a wish, and the head (`_hd`, radians) turns toward it at TURN rad/s, so it swims round in
## a U-turn and the body follows the curve. axis() / mouth() / hit_test follow the real head.
## Weapons hit it anywhere along the body (hit_test); only the head bites.

const SPACING := 2.0             # px between body samples
const TURN := 3.0                # how fast the head can swing round (rad/s)
var _path: Array = []            # head positions (newest last), at least SPACING apart
var _layer: Node2D               # body layer at the world origin: whole-pixel drawing
var _samples: Array = []         # [pos, radius] along the body, neck to tail (world px)
var _hd := 0.0                   # where the head really points (radians)
var _fs := 1.0                   # which way up the body is drawn (1 head right, -1 head left)
var _c_body: Color
var _c_back: Color
var _c_belly: Color
var _c_fin: Color
var _c_line: Color


func setup(w: Node2D, d: Dictionary, pos: Vector2, seed_: int) -> void:
	super.setup(w, d, pos, seed_)
	sprite.offset = Vector2(13, 0)                    # the head reaches forward from the neck (the node)
	_c_body = Color(str(d.get("body_col", "#5a4e44")))
	_c_back = Color(str(d.get("back_col", "#3e342e")))
	_c_belly = Color(str(d.get("belly_col", "#8a7c6c")))
	_c_fin = Color(str(d.get("fin_col", "#4a3e36")))
	_c_line = _c_back.darkened(0.45)
	_layer = Node2D.new()
	_layer.draw.connect(_draw_body)
	add_child(_layer)
	move_child(_layer, 0)                             # behind the head
	_hd = 0.0 if face >= 0.0 else PI
	_fs = 1.0 if face >= 0.0 else -1.0
	_stretch(pos)


## Lay the body out straight behind the head (spawn, or after being moved a long way at once).
func _stretch(at: Vector2) -> void:
	_path.clear()
	var back := -Vector2.from_angle(_hd)
	for i in int(_f("length", 96.0) / SPACING) + 4:
		_path.push_front(at + back * SPACING * i)


## Nose-ward along the head as it is really drawn.
func axis() -> Vector2:
	return Vector2.from_angle(_hd)


func _process(delta: float) -> void:
	var before := global_position
	super._process(delta)
	_steer(before, delta)
	_pose_head()
	var last: Vector2 = _path[_path.size() - 1] if not _path.is_empty() else global_position
	if global_position.distance_to(last) > 24.0:      # moved a long way at once (unwedged): lay out again
		_stretch(global_position)
	elif global_position.distance_to(last) >= SPACING:
		var steps := int(global_position.distance_to(last) / SPACING)   # a fast lunge: fill in every SPACING px
		for k in range(1, steps + 1):
			_path.append(last.lerp(global_position, float(k) / steps))
	var need := int(_f("length", 96.0) / SPACING) + 4
	while _path.size() > need:
		_path.pop_front()
	if Game.world != null and not Game.world._in_view(global_position, _f("length", 96.0) + 32.0):
		return                                          # off screen: keep the path, skip the body
	_build_samples()
	_layer.position = -global_position
	_layer.queue_redraw()


## The head turns toward where the AI wants to go, no faster than TURN; this frame's travel is
## redirected along the real head (so a "flip" becomes a swim round), when there's room for it.
func _steer(before: Vector2, delta: float) -> void:
	var want := heading.angle() if heading.length() > 0.01 else _hd
	_hd = rotate_toward(_hd, want, TURN * delta)
	var d := global_position - before
	if d.length() < 0.01 or d.length() > 12.0 or _knock.length() > 1.0 or _free_to != Vector2.INF:
		return                                           # standing, knocked back, or being unwedged
	for da in [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1]:   # blocked ahead: slide along the wall
		var a: float = _hd + da
		var np := before + Vector2.from_angle(a) * d.length()
		if world.box_free(np, Vector2(3.0, 3.0)):
			global_position = np
			_hd = rotate_toward(_hd, a, TURN * 2.0 * delta)
			return
	global_position = before                             # boxed in: hold still while the head swings round


## Head sprite: pointing along _hd, kept upright (flipped, not upside down, when it heads left).
func _pose_head() -> void:
	var c := cos(_hd)
	if absf(c) > 0.15:                                    # hysteresis: no flicker when heading straight up / down
		_fs = 1.0 if c > 0.0 else -1.0
	sprite.scale.x = _fs
	sprite.rotation = _hd if _fs > 0.0 else wrapf(_hd - PI, -PI, PI)


## Body samples from the neck back, each pushed sideways by a wave that grows toward the tail.
func _build_samples() -> void:
	_samples.clear()
	var n := _path.size()
	var L := float(n)
	var girth := _f("girth", 4.2)
	var wave_k := clampf(speed / maxf(1.0, _f("speed", 22.0)), 0.6, 2.5)
	for j in n:
		var i := n - 1 - j                            # newest (neck) first
		var p: Vector2 = _path[i]
		var q: Vector2 = _path[i - 1] if i > 0 else p - Vector2.from_angle(_hd)
		var tg := (p - q).normalized() if p.distance_to(q) > 0.01 else Vector2.from_angle(_hd)
		var nrm := Vector2(-tg.y, tg.x)
		var s := float(j) / L                         # 0 neck .. 1 tail
		var amp := 3.0 * s * s * wave_k
		var off := nrm * sin(_t * 5.5 - float(j) * 0.28) * amp
		var r := girth * (1.0 - s * 0.72) if s > 0.08 else girth * (0.85 + s * 1.9)
		_samples.append([p + off, maxf(1.0, r)])


## The body as one tube: an outline pass, then the body pass (tail first, so the front wins), every
## pixel shaded by which side of the spine it is on - the back (dorsal) side is always the side the
## head's top faces (_fs), so the shading never flips along the body.
func _draw_body() -> void:
	var n := _samples.size()
	if n < 2:
		return
	var flash := _hurt_flash > 0.0
	var px := {}                                      # Vector2i -> Color
	for pass_ in 2:
		for j in range(n - 1, -1, -1):
			var p: Vector2 = _samples[j][0]
			var r: float = _samples[j][1] + (1.0 if pass_ == 0 else 0.0)
			var q: Vector2 = _samples[maxi(0, j - 1)][0]
			var tg := (q - p).normalized() if q.distance_to(p) > 0.01 else Vector2.from_angle(_hd)
			var dorsal := tg.rotated(-PI / 2.0 * _fs)    # head right: up; head left: still up
			var ri := int(ceil(r))
			for oy in range(-ri, ri + 1):
				for ox in range(-ri, ri + 1):
					var v := Vector2(ox, oy)
					if v.length() > r:
						continue
					var cell := Vector2i((p + v).round())
					if pass_ == 0:
						if not px.has(cell):
							px[cell] = _c_line
						continue
					var side := v.dot(dorsal) / maxf(1.0, r - 0.0)
					var col := _c_body
					if side > 0.35:
						col = _c_back
					elif side < -0.4:
						col = _c_belly
					px[cell] = col
	# fins far back: dorsal (top) and anal (bottom), then the tail fan
	for j in n:
		var s := float(j) / n
		var top := s > 0.66 and s < 0.8
		var bot := s > 0.72 and s < 0.86
		if not (top or bot):
			continue
		var p: Vector2 = _samples[j][0]
		var r: float = _samples[j][1]
		var q: Vector2 = _samples[maxi(0, j - 1)][0]
		var tg := (q - p).normalized() if q.distance_to(p) > 0.01 else Vector2.from_angle(_hd)
		var dorsal := tg.rotated(-PI / 2.0 * _fs)
		if top:
			var h := 3.0 * sin((s - 0.66) / 0.14 * PI)
			for k in range(1, int(round(h)) + 1):
				var c := Vector2i((p + dorsal * (r + float(k))).round())
				if not px.has(c) or px[c] == _c_line:
					px[c] = _c_fin
		if bot:
			var hb := 2.5 * sin((s - 0.72) / 0.14 * PI)
			for k in range(1, int(round(hb)) + 1):
				var c := Vector2i((p - dorsal * (r + float(k))).round())
				if not px.has(c) or px[c] == _c_line:
					px[c] = _c_fin
	var tail: Vector2 = _samples[n - 1][0]
	var prev: Vector2 = _samples[maxi(0, n - 4)][0]
	var dirv := (tail - prev).normalized() if tail.distance_to(prev) > 0.01 else -Vector2.from_angle(_hd)
	var upv := Vector2(-dirv.y, dirv.x)
	for k in range(1, 5):
		for side in [-1.0, 1.0]:
			var tp: Vector2 = tail + dirv * float(k) + upv * side * float(k) * 0.6
			px[Vector2i(tp.round())] = _c_fin
	for cell in px:
		var col: Color = Color(1, 1, 1) if flash and px[cell] != _c_line else px[cell]
		_layer.draw_rect(Rect2(Vector2(cell), Vector2.ONE), col)


## A swing hits anywhere along the head or the body.
func hit_test(a: Vector2, b: Vector2) -> bool:
	if super.hit_test(a, b):
		return true
	for j in range(0, _samples.size(), 3):
		var p: Vector2 = _samples[j][0]
		if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < float(_samples[j][1]) + 4.0:
			return true
	return false
