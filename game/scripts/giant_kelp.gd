extends Node2D
## Giant kelp formation: 1-3 fronds of chained segment sprites growing from one holdfast.
##
## Each segment's rotation is a damped angular spring toward an ambient travelling-wave
## sway, coupled to its neighbours so pushes travel along the frond with a slight delay
## and settle gradually. The swimming player pushes nearby segments; hits (weapons/tools)
## whip it hard and damage it. After enough hits it shatters: every piece falls apart as
## debris and kelp drops rain down.  States: healthy -> damaged (browner, shakier) -> broken.

const SEG_H := 8.0
const K := 14.0          # spring stiffness toward the ambient pose
const C := 2.6           # damping (low = floppier, settles slowly)
const COUPLE := 10.0     # neighbour coupling: makes motion flow along the frond
const ACTIVE_X := 400.0  # only simulate when this close to the camera centre (px)

var world: Node2D
var fronds: Array = []   # {segs: Array[Sprite2D], ang: PackedFloat32Array, vel: PackedFloat32Array, phase, amp, lean, x}
var hp := 4.0
var max_hp := 4.0
var colour := "medium"
var heights: Array = []   # frond lengths it was set up with (world regrowth reuses them)
var _t := 0.0
var _broken := false


func setup(w: Node2D, tex: Dictionary, heights_: Array, rng: RandomNumberGenerator) -> void:
	world = w
	heights = heights_.duplicate()
	var base := Sprite2D.new()
	base.texture = tex.base
	base.centered = false
	base.position = Vector2(-5, -4)
	add_child(base)
	var total := 0
	for fi in heights.size():
		var n: int = heights[fi]
		total += n
		var lean := 0.0 if heights.size() == 1 else lerpf(-0.07, 0.07, float(fi) / (heights.size() - 1))
		var fx := 0.0 if heights.size() == 1 else lerpf(-2.0, 2.0, float(fi) / (heights.size() - 1))
		var root := Node2D.new()
		root.position = Vector2(fx, -3)
		add_child(root)
		var parent: Node2D = root
		var segs: Array[Sprite2D] = []
		for i in n:
			var s := Sprite2D.new()
			s.texture = tex.segs[rng.randi() % tex.segs.size()]
			s.centered = false
			s.offset = Vector2(-5, -SEG_H)      # pivot = bottom-centre of the segment
			s.position = Vector2.ZERO if i == 0 else Vector2(0, -SEG_H)
			parent.add_child(s)
			segs.append(s)
			parent = s
		var top := Sprite2D.new()
		top.texture = tex.top
		top.centered = false
		top.offset = Vector2(-5, -10)
		top.position = Vector2(0, -SEG_H)
		parent.add_child(top)
		var ang := PackedFloat32Array()
		ang.resize(n)
		var vel := PackedFloat32Array()
		vel.resize(n)
		fronds.append({"segs": segs, "ang": ang, "vel": vel, "phase": rng.randf() * TAU,
				"amp": rng.randf_range(0.035, 0.055), "lean": lean, "x": fx})
	max_hp = 3.0 + floorf(total / 14.0)          # bigger formations take more hits
	hp = max_hp


func _process(delta: float) -> void:
	if _broken:
		return
	_t += delta
	var cam: Vector2 = world.cam.position
	if absf(global_position.x - cam.x) > ACTIVE_X / world.cam.zoom.x:
		return
	delta = minf(delta, 1.0 / 30.0)
	var pl: Node2D = world.player
	var rel: Vector2 = pl.global_position - global_position
	var pv: Vector2 = pl.velocity
	var near := absf(rel.x) < 40.0 and pv.length() > 6.0
	for f in fronds:
		var segs: Array = f.segs
		var ang: PackedFloat32Array = f.ang
		var vel: PackedFloat32Array = f.vel
		var n := segs.size()
		var p := Vector2(f.x, -3.0)
		var a := 0.0
		for i in n:
			var rest: float = sin(_t * 0.8 + f.phase - i * 0.28) * f.amp * (0.35 + float(i) / n)
			if i == 0:
				rest += f.lean
			var acc := -K * (ang[i] - rest) - C * vel[i]
			if i > 0:
				acc += COUPLE * (ang[i - 1] - ang[i]) * 0.5
			if i < n - 1:
				acc += COUPLE * (ang[i + 1] - ang[i]) * 0.5
			# the swimming player pushes segments it passes
			a += ang[i]
			var mid := p + Vector2(0, -SEG_H * 0.5).rotated(a)
			if near:
				var d := mid.distance_to(rel)
				if d < 14.0:
					var k := 1.0 - d / 14.0
					acc += (pv.x * 0.06 + signf(mid.x - rel.x) * absf(pv.y) * 0.025) * k
			vel[i] += acc * delta
			p += Vector2(0, -SEG_H).rotated(a)
		for i in n:
			ang[i] = clampf(ang[i] + vel[i] * delta, -0.5, 0.5)
			segs[i].rotation = ang[i]


## Local-space centre points of every segment (for hit tests / nests).
func _points(f: Dictionary) -> Array:
	var pts := []
	var p := Vector2(f.x, -3.0)
	var a := 0.0
	for i in f.segs.size():
		a += f.ang[i]
		pts.append(p + Vector2(0, -SEG_H * 0.5).rotated(a))
		p += Vector2(0, -SEG_H).rotated(a)
	return pts


## World-space segment a->b: does it touch this kelp? If so, whip + damage it.
func hit_test(a: Vector2, b: Vector2, dmg: float) -> bool:
	if _broken:
		return false
	var la := a - global_position
	var lb := b - global_position
	var hit := false
	for f in fronds:
		var pts := _points(f)
		for i in pts.size():
			var q := Geometry2D.get_closest_point_to_segment(pts[i], la, lb)
			if q.distance_to(pts[i]) < 5.0:
				hit = true
				var dirx := signf(lb.x - la.x)
				if dirx == 0.0:
					dirx = 1.0
				for j in range(maxi(0, i - 4), mini(pts.size(), i + 5)):
					f.vel[j] += dirx * 1.6 * (1.0 - absf(j - i) / 5.0)
				break
	if hit:
		hp -= 1.0 if dmg < 20.0 else 2.0
		var dmgk := 1.0 - hp / max_hp
		modulate = Color(1.0, 1.0 - dmgk * 0.18, 1.0 - dmgk * 0.4)   # browner as it weakens
		for f in fronds:                       # the whole formation shudders
			for j in f.vel.size():
				f.vel[j] += randf_range(-0.6, 0.6) * dmgk
		if hp <= 0.0:
			shatter()
	return hit


## A spot on the main frond to hang a nest on: returns the segment node at `frac` height.
func anchor(frac: float) -> Node2D:
	if _broken or fronds.is_empty():
		return null
	var segs: Array = fronds[0].segs
	return segs[clampi(int(segs.size() * frac), 0, segs.size() - 1)]


func height_px() -> float:
	var m := 0
	for f in fronds:
		m = maxi(m, f.segs.size())
	return m * SEG_H


## Break apart: every sprite (segments, tops, holdfast, nests) becomes falling debris,
## and kelp drops rain from along the fronds.
func shatter() -> void:
	if _broken:
		return
	_broken = true
	var total := 0
	for f in fronds:
		total += f.segs.size()
	var drops := 1 + total / 10
	var sprites := find_children("*", "Sprite2D", true, false)
	for s: Sprite2D in sprites:
		var frag := Sprite2D.new()
		frag.set_script(world.Remains)
		frag.texture = s.texture
		frag.centered = s.centered
		frag.offset = s.offset
		frag.hframes = s.hframes
		frag.frame = s.frame
		frag.flip_h = s.flip_h
		frag.modulate = modulate
		frag.global_position = s.global_position
		frag.rotation = s.global_rotation
		frag.z_index = 2
		world.creature_root.add_child(frag)
		frag.setup(world, Vector2(randf_range(-16, 16), randf_range(-10, 6)), randf_range(-2.5, 2.5),
				randf_range(2.5, 5.0), randf_range(10, 18))
	var tops := []
	for f in fronds:
		for p in _points(f):
			tops.append(global_position + p)
	for i in drops:
		var p: Vector2 = tops[randi() % tops.size()] if not tops.is_empty() else global_position
		world.spawn_drop(p, "kelp_fiber", 1)
	if randf() < world.farm.SEED_CHANCE and not tops.is_empty():
		world.spawn_drop(tops[randi() % tops.size()], "kelp_seed", 1)   # 1 in 10 kelp: a seed
	world.dust.puff(global_position + Vector2(0, -4), Vector2(0, -10), Color(0.5, 0.8, 0.35), 10)
	world.kelp_broken(self)
	queue_free()
