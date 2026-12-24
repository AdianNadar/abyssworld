extends Node2D
## Moving background life inside the parallax (world._add_special), three depths (`tier`):
##   0 far  : big silhouettes (whale, whale shark, manta...) gliding across, up to MAX_BIG at once,
##            plus faint distant schools of 1 px fish;
##   1 mid  : fish schools (balls, long streams, small knots), single fish swimming past, jellies;
##   2 near : a few larger fish / rays crossing closer, and schools of bigger fish.
## Coordinates are the node's own (parallax) space: world._update_parallax sets position, view_c
## (the view centre in this space), half (half the view size) and active (camera not underground).
## Colours come from world.fog_col: shapes are darker than the water (more so the nearer), jellies lighter.

const FRAMES := 4
const MAX_BIG := 2
## swim speed range per silhouette (parallax px/s)
const SPEED := {"fish": [7.0, 13.0], "tang": [6.0, 10.0], "tuna": [14.0, 22.0], "barracuda": [10.0, 18.0],
		"dolphin": [16.0, 24.0], "squid": [5.0, 9.0], "seal": [10.0, 16.0], "eagle_ray": [7.0, 11.0],
		"grouper": [4.0, 7.0], "shark": [8.0, 13.0], "turtle": [4.0, 7.0], "manta": [5.0, 8.0],
		"whale": [5.0, 8.0], "whale_shark": [5.0, 8.0]}
var world
var view_c := Vector2.ZERO
var half := Vector2(160, 100)
var active := true
var tier := 1
var big_kinds: Array = []
var swim_kinds: Array = []
var n_swim := 0
var n_schools := 0
var n_jellies := 0
var _tex := {}
var bigs: Array = []           # {kind, pos, vel, t}
var swimmers: Array = []       # {kind, pos, vel, t}
var schools: Array = []        # {pos, vel, fish: [[off, phase]], t}
var jellies: Array = []        # {pos, t, phase}
var _big_t := 6.0
var _school_t := 0.0
var _swim_t := 0.0
var _first := true


## cfg = the biome's LIFE entry; tier 0 far / 1 mid / 2 near.
func setup(w, cfg: Dictionary, t: int) -> void:
	world = w
	tier = t
	match tier:
		0:
			big_kinds = cfg.get("big", [])
			n_schools = int(cfg.get("far_schools", 0))
		1:
			swim_kinds = cfg.get("swim", [])
			n_swim = int(cfg.get("swim_n", 0))
			n_schools = int(cfg.get("schools", 0))
			n_jellies = int(cfg.get("jellies", 0))
		_:
			swim_kinds = cfg.get("near", [])
			n_swim = int(cfg.get("near_n", 0))
			n_schools = int(cfg.get("near_schools", 0))
	for k in big_kinds + swim_kinds + (["jelly"] if n_jellies > 0 else []):
		_tex[k] = load("res://assets/bg/life_%s.png" % k)
	_big_t = randf_range(2.0, 7.0)


func _process(delta: float) -> void:
	if not visible:
		return
	if _first and active:                         # life already in view when you arrive
		_first = false
		for i in ceili(n_schools * 0.6):
			_add_school(view_c.x + randf_range(-half.x, half.x) * 0.8)
		for i in ceili(n_swim * 0.5):
			_add_swimmer(view_c.x + randf_range(-half.x, half.x) * 0.8)
		for i in n_jellies:
			_add_jelly(true)
	var reach := half.x + 140.0
	if active and not big_kinds.is_empty():
		_big_t -= delta
		if _big_t <= 0.0 and bigs.size() < MAX_BIG:
			_big_t = randf_range(8.0, 22.0)
			var k: String = big_kinds[randi() % big_kinds.size()]
			var dir := -1.0 if randf() < 0.5 else 1.0
			var w: int = _tex[k].get_width() / FRAMES
			var sp: Array = SPEED.get(k, [5.0, 9.0])
			bigs.append({"kind": k, "pos": Vector2(view_c.x - dir * (half.x + w), view_c.y + randf_range(-90.0, 0.0)),
					"vel": Vector2(dir * randf_range(sp[0], sp[1]), randf_range(-0.6, 0.6)), "t": randf() * 4.0})
	_move(bigs, delta, reach + 60.0)
	if active and swimmers.size() < n_swim:
		_swim_t -= delta
		if _swim_t <= 0.0:
			_swim_t = randf_range(1.5, 5.0) * (2.0 if tier == 2 else 1.0)
			_add_swimmer(view_c.x + (half.x + 40.0) * (-1.0 if randf() < 0.5 else 1.0))
	_move(swimmers, delta, reach)
	if active and schools.size() < n_schools:
		_school_t -= delta
		if _school_t <= 0.0:
			_school_t = randf_range(2.0, 6.0)
			_add_school(view_c.x + (half.x + 70.0) * (-1.0 if randf() < 0.5 else 1.0))
	for i in range(schools.size() - 1, -1, -1):
		var s: Dictionary = schools[i]
		s.t += delta
		s.pos += Vector2(s.vel.x, s.vel.y + sin(s.t * 0.5) * 3.0) * delta
		if absf(s.pos.x - view_c.x) > reach + 40.0:
			schools.remove_at(i)
	for i in range(jellies.size() - 1, -1, -1):
		var j: Dictionary = jellies[i]
		j.t += delta
		j.pos += Vector2(sin(j.t * 0.3 + j.phase) * 1.5, -1.6 - 1.2 * maxf(0.0, sin(j.t * 2.2 + j.phase))) * delta
		if absf(j.pos.x - view_c.x) > reach or j.pos.y < view_c.y - half.y - 40.0:
			jellies.remove_at(i)
	if active and jellies.size() < n_jellies and randf() < delta * 0.15:
		_add_jelly(false)
	queue_redraw()


func _move(list: Array, delta: float, reach: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		var b: Dictionary = list[i]
		b.t += delta
		b.pos += Vector2(b.vel.x, b.vel.y + sin(b.t * 0.7) * 1.2) * delta
		if absf(b.pos.x - view_c.x) > reach:
			list.remove_at(i)


## Photo mode: one big shape crossing the middle of the view, everything else already in view.
func debug_fill() -> void:
	_first = false
	if not big_kinds.is_empty():
		var k: String = big_kinds[0]
		bigs = [{"kind": k, "pos": view_c + Vector2(-40, -50), "vel": Vector2(7, 0), "t": 0.0}]
	for i in n_schools:
		_add_school(view_c.x + randf_range(-half.x, half.x) * 0.9)
	for i in n_swim:
		_add_swimmer(view_c.x + randf_range(-half.x, half.x) * 0.9)
	for i in n_jellies:
		_add_jelly(true)


func _add_swimmer(x: float) -> void:
	if swim_kinds.is_empty():
		return
	var k: String = swim_kinds[randi() % swim_kinds.size()]
	var sp: Array = SPEED.get(k, [6.0, 12.0])
	var dir := 1.0 if x < view_c.x else -1.0
	if absf(x - view_c.x) < half.x:
		dir = -1.0 if randf() < 0.5 else 1.0
	swimmers.append({"kind": k, "pos": Vector2(x, view_c.y + randf_range(-95.0, 25.0)),
			"vel": Vector2(dir * randf_range(sp[0], sp[1]), randf_range(-0.8, 0.8)), "t": randf() * 4.0})


func _add_school(x: float) -> void:
	var fish: Array = []
	var shape := randi() % 3                          # 0 ball, 1 long stream, 2 small knot
	var n := randi_range(18, 40) if shape != 2 else randi_range(8, 14)
	var r: Vector2 = [Vector2(26, 9), Vector2(54, 4), Vector2(11, 5)][shape]
	if tier == 0:
		r *= 0.7
	elif tier == 2:
		r *= 1.5
		n = int(n * 0.6)
	for i in n:
		var a := randf() * TAU
		var d := sqrt(randf())
		fish.append([Vector2(cos(a) * d * r.x, sin(a) * d * r.y), randf() * TAU])
	var dir := 1.0 if x < view_c.x else -1.0
	if absf(x - view_c.x) < half.x:
		dir = -1.0 if randf() < 0.5 else 1.0
	var sp := randf_range(8.0, 16.0) * (0.6 if tier == 0 else 1.0) * (1.4 if tier == 2 else 1.0)
	schools.append({"pos": Vector2(x, view_c.y + randf_range(-85.0, 20.0)), "vel": Vector2(dir * sp, 0.0),
			"fish": fish, "t": randf() * 10.0})


func _add_jelly(in_view: bool) -> void:
	var y := view_c.y + (randf_range(-half.y, half.y) if in_view else half.y + 20.0)
	jellies.append({"pos": Vector2(view_c.x + randf_range(-half.x, half.x), y), "t": randf() * 5.0, "phase": randf() * TAU})


func _sprite(b: Dictionary, col: Color) -> void:
	var tex: Texture2D = _tex[b.kind]
	var fw := tex.get_width() / FRAMES
	var slow: bool = b.kind in ["whale", "whale_shark", "manta", "turtle", "grouper"]
	var f := int(b.t * (2.0 if slow else 4.0)) % FRAMES
	var p: Vector2 = (b.pos as Vector2).round()
	var dst := Rect2(p.x - fw * 0.5, p.y - tex.get_height() * 0.5, fw, tex.get_height())
	if b.vel.x < 0.0:
		dst = Rect2(dst.position.x + fw, dst.position.y, -fw, dst.size.y)
	draw_texture_rect_region(tex, dst, Rect2(f * fw, 0, fw, tex.get_height()), col)


func _draw() -> void:
	var fog: Color = world.fog_col
	var dk: float = [0.42, 0.5, 0.62][tier]
	var shade := Color(fog.darkened(dk), [0.72, 0.8, 0.9][tier])
	for b in bigs:
		_sprite(b, shade)
	for b in swimmers:
		_sprite(b, shade)
	var fc := Color(fog.darkened(dk + 0.05), [0.6, 0.85, 0.9][tier])
	for s in schools:
		var dir := signf(s.vel.x)
		for fsh in s.fish:
			var o: Vector2 = fsh[0]
			var ph: float = fsh[1]
			var p: Vector2 = (s.pos + o + Vector2(sin(s.t * 1.3 + ph) * 3.0, sin(s.t * 2.1 + ph) * 1.5)).round()
			var flick := 0.0 if int(s.t * 4.0 + ph) % 2 else -1.0
			match tier:
				0:
					draw_rect(Rect2(p, Vector2(1, 1)), fc)
				1:
					draw_rect(Rect2(p, Vector2(2, 1)), fc)
					draw_rect(Rect2(p + Vector2(-1.0 if dir > 0 else 2.0, flick), Vector2(1, 1)), fc)
				_:
					draw_rect(Rect2(p, Vector2(3, 2)), fc)
					draw_rect(Rect2(p + Vector2(3.0 if dir > 0 else -1.0, 0), Vector2(1, 1)), fc)
					draw_rect(Rect2(p + Vector2(-1.0 if dir > 0 else 3.0, flick + 0.5), Vector2(1, 2)), fc)
	if not jellies.is_empty():
		var tex: Texture2D = _tex["jelly"]
		var fw := tex.get_width() / FRAMES
		var jc := Color(fog.lightened(0.28), 0.42)
		for j in jellies:
			var f := int(j.t * 3.0 + j.phase) % FRAMES
			var p: Vector2 = (j.pos as Vector2).round()
			draw_texture_rect_region(tex, Rect2(p, Vector2(fw, tex.get_height())), Rect2(f * fw, 0, fw, tex.get_height()), jc)
