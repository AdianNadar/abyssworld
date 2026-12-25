extends Node2D
## Lion's mane jellyfish (Arctic Waters contact hazard).
##
## The bell is a sprite (6 frames of contraction, glowing core); everything hanging from it
## is simulated here:
##   * `tentacles` long, thin verlet chains (~2x the player's length) rooted round the bell
##     margin, and `oral_arms` short, thick frilly ribbons from the centre.
##   * Every chain has its own sway phase, frequency and amplitude, so they never move in
##     sync; the bell pulses (contract -> thrust along its axis -> relax and sink a little),
##     and the chains trail and lag behind any change of direction. They drape around the
##     player as you push through them and swing aside when a weapon passes.
## Damage: touching the bell OR any tentacle stings (each chain is collision-tested point by
## point). Only the bell is vulnerable: weapons that only cross tentacles just push them
## aside (brush). On death the bell dims and tumbles while the tentacles go limp and sink.
## Moon jellies use the same script: a smaller bell (root_w), their own light colour (light_col),
## and clump (pack + clump): each drifts round the first of its clump instead of roaming.

const PERIOD := 3.2              # seconds per bell pulse
const SEGS := 12                 # points per tentacle
const ARM_SEGS := 6

var def: Dictionary
var world: Node2D
var player: Node2D
var sprite: Sprite2D
var glow: Sprite2D
var light: PointLight2D
var hp := 10.0
var vel := Vector2.ZERO
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _old_pos := Vector2.ZERO    # bell position at the step before last / at the last step (draw blend)
var _step_pos := Vector2.ZERO
var _chains: Array = []          # {pts, prev, root (local), seg, ph, freq, amp, arm}
var _drift_to := Vector2.ZERO
var _sting_cd := 0.0
var _hurt_flash := 0.0
var _hp_show := 0.0
var _dying := false
var _death_t := 0.0
var _spin := 0.0
var _c_tent: Color
var _c_tip: Color
var _c_arm: Color
var _c_arm_hi: Color
var _pulse := 0.0
var _acc := 0.0
var tent: Node2D                 # tentacle layer: sits at the world origin so every pixel lands on the grid
var pack: Array = []             # moon jellies: the clump it drifts with (world._make)
const STEP := 1.0 / 15.0         # fixed physics step for the chains (stable, frame-rate independent)


func setup(w: Node2D, d: Dictionary, pos: Vector2, seed_: int) -> void:
	world = w
	player = w.player
	def = d
	_rng.seed = seed_
	hp = float(d.hp)
	position = pos
	_drift_to = pos
	_t = _rng.randf() * PERIOD
	_c_tent = Color(d.tentacle_col)
	_c_tip = Color(d.tentacle_tip)
	_c_arm = Color(d.arm_col)
	_c_arm_hi = Color(d.arm_hi)
	tent = Node2D.new()
	tent.draw.connect(_draw_tentacles)
	add_child(tent)                                      # first child: drawn behind the bell
	sprite = Sprite2D.new()
	sprite.texture = d.tex
	sprite.hframes = int(d.frames)
	sprite.modulate.a = 0.9
	add_child(sprite)
	if d.has("glow_tex"):
		glow = Sprite2D.new()
		glow.texture = d.glow_tex
		glow.hframes = int(d.frames)
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		glow.material = m
		add_child(glow)
	light = PointLight2D.new()
	light.texture = w._light_tex
	light.texture_scale = 0.45
	light.energy = 0.55
	light.color = Color(str(d.get("light_col", "#ff9959")))
	add_child(light)
	add_to_group("creatures")
	var n := int(d.tentacles)
	var L := float(d.tentacle_len)
	var rw := float(d.get("root_w", 11.0))
	var ry := float(d.get("root_y", 4.0 * rw / 11.0))      # px below the sprite centre where the rim is
	for i in n:
		var fx := (float(i) + 0.5) / n * 2.0 - 1.0
		_add_chain(Vector2(fx * rw, ry), L * _rng.randf_range(0.75, 1.1), SEGS if L > 20.0 else 5, false)
	for i in int(d.oral_arms):
		var fx := (float(i) + 0.5) / int(d.oral_arms) * 2.0 - 1.0
		_add_chain(Vector2(fx * rw * 0.36, ry), L * _rng.randf_range(0.3, 0.42) * (3.0 if L < 20.0 else 1.0), ARM_SEGS, true)


func _add_chain(root: Vector2, length: float, n: int, arm: bool) -> void:
	var pts := PackedVector2Array()
	var seg := length / (n - 1)
	for i in n:
		pts.append(global_position + root + Vector2(0, i * seg))
	_chains.append({"pts": pts, "prev": pts.duplicate(), "root": root, "seg": seg, "arm": arm,
			"ph": _rng.randf() * TAU, "freq": _rng.randf_range(0.6, 1.3), "amp": _rng.randf_range(5.0, 14.0) * (0.5 if arm else 1.0)})


var _off_pos := Vector2.ZERO


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_t += delta
	_sting_cd -= delta
	_hurt_flash = maxf(0.0, _hurt_flash - delta)
	_hp_show = maxf(0.0, _hp_show - delta)
	if _dying:
		_die_tick(delta)
	else:
		_swim(delta)
		_sting()
	var w = Game.world
	if w != null and not _dying and not w._in_view(global_position, 96.0):   # off screen: carry the tentacles along, no physics or drawing
		var mv := (global_position - _off_pos) if _off_pos != Vector2.ZERO else Vector2.ZERO
		if mv != Vector2.ZERO:
			for ch in _chains:
				var a: PackedVector2Array = ch.pts
				var b: PackedVector2Array = ch.prev
				for i in a.size():
					a[i] += mv
					b[i] += mv
				ch.pts = a
				ch.prev = b
				ch.old = a
			_step_pos += mv
			_old_pos += mv
		_off_pos = global_position
		_acc = 0.0
		return
	_off_pos = global_position
	_acc = minf(_acc + delta, STEP * 4.0)
	while _acc >= STEP:                                 # 15 Hz chains; drawing blends between the last two steps
		if _step_pos == Vector2.ZERO:
			_step_pos = global_position                 # first step since spawning
		for ch in _chains:
			ch.old = ch.pts                             # (a copy: packed arrays are values)
		_old_pos = _step_pos
		_simulate(STEP)
		_step_pos = global_position
		_acc -= STEP
	_animate()
	tent.position = -global_position                    # world-space drawing, whole pixels
	sprite.position = global_position.round() - global_position   # bell on the same pixel grid
	if glow:
		glow.position = sprite.position
	tent.queue_redraw()
	queue_redraw()


## Pulse-and-glide drifting: contraction thrusts along the bell's axis, relaxing it sinks.
func _swim(delta: float) -> void:
	var lead: Node2D = null
	if def.get("clump", false):
		for m in pack:
			if is_instance_valid(m) and m.is_in_group("creatures"):
				lead = m
				break
	var box := Vector2(float(def.bell[0]) + 4.0, float(def.bell[1]) + 8.0)
	if lead != null and lead != self:                         # clumped: keep close to the first of the clump
		if position.distance_to(_drift_to) < 6.0 or _drift_to.distance_to(lead.position) > 30.0 or _rng.randf() < delta * 0.2:
			_drift_to = lead.position + Vector2(_rng.randf_range(-20, 20), _rng.randf_range(-12, 12))
	elif position.distance_to(_drift_to) < 10.0 or _rng.randf() < delta * 0.05:
		for i in 10:
			var t := position + Vector2(_rng.randf_range(-90, 90), _rng.randf_range(-50, 40))
			var band: Vector2 = world.layer_band(def, position.x, position.y)
			if band != Vector2.INF:
				t.y = clampf(t.y, band.x, band.y)             # its height layer (moon jellies high, flower hats low)
			if world.box_free(t, box) and world.ray_first_solid(position, t) == null:
				_drift_to = t
				break
	var want := (_drift_to - position).normalized()
	var tilt := clampf(atan2(want.x, -want.y), -0.7, 0.7) * clampf(absf(want.x) * 1.5, 0.0, 1.0)
	sprite.rotation = lerp_angle(sprite.rotation, tilt, delta * 0.6)
	var ph := fposmod(_t / PERIOD, 1.0)
	var push := smoothstep(0.0, 0.15, ph) * (1.0 - smoothstep(0.3, 0.5, ph))   # the contraction
	_pulse = push
	var up := Vector2.UP.rotated(sprite.rotation)
	vel += up * push * float(def.speed) * 3.2 * delta
	if want.y > 0.3:
		vel.y += 2.5 * delta                                 # wants to go down: just stop pulsing hard
	vel.y += 1.6 * delta                                     # negative buoyancy between pulses
	vel *= 1.0 - 0.9 * delta                                 # water drag
	var r: Array = world.slide_move(position, vel, Vector2(float(def.bell[0]), float(def.bell[1])), delta)
	position = r[0]
	vel = r[1]
	if r[2]:
		_drift_to = position - vel.normalized() * 40.0


## Verlet chains: rooted to the bell, damped, swaying on their own phases, pushed by the player.
func _simulate(delta: float) -> void:
	var rot := sprite.rotation
	var pp := player.global_position
	var limp := clampf(_death_t / 2.5, 0.0, 1.0) if _dying else 0.0
	for c in _chains:
		var pts: PackedVector2Array = c.pts
		var prev: PackedVector2Array = c.prev
		var n := pts.size()
		var spread: float = 1.0 + _pulse * 0.25 - (0.0 if c.arm else 0.0)
		pts[0] = global_position + (c.root * Vector2(spread, 1.0)).rotated(rot)
		var down := Vector2.DOWN.rotated(rot * 0.5)
		for i in range(1, n):
			var p := pts[i]
			var v := (p - prev[i]) * (0.93 if not _dying else 0.97)
			prev[i] = p
			var k := float(i) / (n - 1)
			var sway: float = sin(_t * c.freq * TAU * 0.25 + c.ph - k * 2.6) * c.amp * k * (1.0 - limp)
			var side := Vector2(-down.y, down.x)
			var f: Vector2 = down * (5.0 + limp * 18.0) + side * sway * 0.9
			f += (Vector2(0, 0) if c.arm else Vector2(sin(_t * 0.37 + c.ph) * 2.0, 0))
			var to := p - pp
			if not _dying and to.length() < 8.0:          # drape around the player's body
				f += to.normalized() * 120.0
			var np: Vector2 = p + v.limit_length(3.0) + f * delta * delta
			if world.solid.has(Vector2i((np / world.TILE).floor())):
				np = p                                     # rest against the ice / seabed, no bounce
				prev[i] = p
			pts[i] = np
		for it in 3:                                      # keep segment lengths (3 passes: perf, was 5)
			for i in range(1, n):
				var a := pts[i - 1]
				var b := pts[i]
				var d := b - a
				var L := d.length()
				if L > 0.001:
					var corr: Vector2 = d * (1.0 - c.seg / L)
					if i == 1:
						pts[i] = b - corr
					else:
						pts[i - 1] = a + corr * 0.5
						pts[i] = b - corr * 0.5
		c.pts = pts
		c.prev = prev


## Stings from the bell or any point on any tentacle.
func _sting() -> void:
	if _sting_cd > 0.0:
		return
	var pp := player.global_position
	var top := pp + Vector2(0, -10)
	var bot := pp + Vector2(0, 11)
	var hit := global_position.distance_to(Geometry2D.get_closest_point_to_segment(global_position, top, bot)) < float(def.bell[0]) + 4.0
	if not hit:
		for c in _chains:
			var pts: PackedVector2Array = c.pts
			for i in range(1, pts.size()):
				if pts[i].distance_to(Geometry2D.get_closest_point_to_segment(pts[i], top, bot)) < 4.5:
					hit = true
					break
			if hit:
				break
	if hit:
		world.hurt_player(float(def.contact_damage), pp + (global_position - pp).normalized() * 6.0)
		_sting_cd = float(def.sting_cd)


## Living Ocean part 10: the box round the bell and tentacles, and whether point p touches them
## (eco_hunt stings small fish that drift into a jelly).
func sting_box() -> Rect2:
	var r := Rect2(global_position, Vector2.ZERO).grow(float(def.bell[0]) + 2.0)
	for c in _chains:
		var pts: PackedVector2Array = c.pts
		if pts.size() > 0:
			r = r.expand(pts[pts.size() - 1])
	return r.grow(3.0)


func stings_at(p: Vector2) -> bool:
	if global_position.distance_to(p) < float(def.bell[0]) + 4.0:
		return true
	for c in _chains:
		var pts: PackedVector2Array = c.pts
		for i in range(1, pts.size(), 2):
			if pts[i].distance_squared_to(p) < 20.0:
				return true
	return false


func _animate() -> void:
	var ph := fposmod(_t / PERIOD, 1.0)
	# contraction frames 0..5: quick squeeze (first 40% of the period), slow relax
	var c := (ph / 0.4) if ph < 0.4 else (1.0 - (ph - 0.4) / 0.6)
	var fr := clampi(int(round(c * 3.0)), 0, 3)
	if _dying:
		fr = 0
	sprite.frame = fr
	var a := (1.0 - clampf(_death_t / 4.0, 0.0, 1.0)) if _dying else 1.0
	sprite.modulate = Color(3, 3, 3, 0.9) if _hurt_flash > 0.0 else Color(1, 1, 1, 0.9 * a)
	if glow:
		glow.frame = fr
		glow.rotation = sprite.rotation
		glow.modulate.a = (0.55 + 0.45 * c) * a * (0.3 if _dying else 1.0)
	light.energy = (0.35 + 0.3 * c) * a


func _draw() -> void:
	if _hp_show > 0.0 and hp < float(def.hp) and not _dying:
		var w := 16.0
		draw_rect(Rect2(-w / 2, -16, w, 2), Color(0.1, 0.05, 0.1, 0.8))
		draw_rect(Rect2(-w / 2, -16, w * hp / float(def.hp), 2), Color(0.9, 0.25, 0.3))


## Tentacles are rasterised to whole world pixels (each pixel plotted once per chain), so
## they read as clean 1-px strands instead of overlapping, shimmering line segments.
func _draw_tentacles() -> void:
	# All of a jelly's tentacles in one draw call (and its oral arms in another): segment lists
	# coloured per segment. Perf: this used to stamp every pixel in script, then one call per chain.
	var a := (1.0 - clampf(_death_t / 4.0, 0.0, 1.0)) if _dying else 1.0
	var tp := PackedVector2Array()
	var tc := PackedColorArray()
	var ap := PackedVector2Array()
	var ac := PackedColorArray()
	var bt := clampf(_acc / STEP, 0.0, 1.0)            # how far into the next step we are
	for c in _chains:
		var src: PackedVector2Array = c.pts
		var n := src.size()
		var pts := PackedVector2Array()
		pts.resize(n)
		if not c.has("old") or (c.old as PackedVector2Array).size() != n:
			for i in n:                                 # not stepped yet: as simulated
				pts[i] = src[i].round() + Vector2(0.5, 0.5)
		var old: PackedVector2Array = c.get("old", src)
		for i in (n if c.has("old") and old.size() == n else 0):                                     # shape relative to the bell, blended, then where the bell is now
			pts[i] = (global_position + (old[i] - _old_pos).lerp(src[i] - _step_pos, bt)).round() + Vector2(0.5, 0.5)
		var last := pts[0]
		for i in range(1, n):
			var k := float(i - 1) / (n - 1)
			var q := pts[i]
			var col: Color
			if c.arm:
				col = _c_arm.lerp(_c_arm_hi, 0.5 + 0.5 * sin(_t * 2.0 + k * 9.0 + c.ph))
				col.a = 0.9 * a
				ap.append(last)
				ap.append(q)
				ac.append(col)
			else:
				col = _c_tent.lerp(_c_tip, k)
				col.a = (0.95 - k * 0.4) * a
				tp.append(last)
				tp.append(q)
				tc.append(col)
			last = q
	if not tp.is_empty():
		tent.draw_multiline_colors(tp, tc, -1.0)
	if not ap.is_empty():
		tent.draw_multiline_colors(ap, ac, 2.0)


# ------------------------------------------------------------------ combat
## Only the bell is vulnerable.
func hit_test(a: Vector2, b: Vector2) -> bool:
	var bc := global_position + Vector2(0, -2).rotated(sprite.rotation)
	return Geometry2D.get_closest_point_to_segment(bc, a, b).distance_to(bc) < float(def.bell[0]) + 5.0


## A weapon passing through the tentacles pushes them aside (they are unharmed).
func brush(a: Vector2, b: Vector2) -> void:
	var touched := false
	for c in _chains:
		var pts: PackedVector2Array = c.pts
		var prev: PackedVector2Array = c.prev
		for i in range(1, pts.size()):
			var q := Geometry2D.get_closest_point_to_segment(pts[i], a, b)
			if q.distance_to(pts[i]) < 6.0:
				prev[i] = pts[i] - (pts[i] - q).normalized() * 2.5 - (b - a).normalized() * 1.5
				touched = true
		c.prev = prev
	if touched and not hit_test(a, b):
		world.dust.puff((a + b) / 2.0, Vector2(0, -2), _c_tip, 2)


func hit_radius() -> float:
	return float(def.bell[0]) + 5.0


func hurt(amount: float, from: Vector2, knock: float) -> bool:
	if _dying:
		return false
	hp -= amount
	_hurt_flash = 0.12
	_hp_show = 4.0
	vel += (global_position - from).normalized() * knock * 0.3
	Game.dealt(amount)                         # DPS Meter
	Game.popup.emit(global_position + Vector2(0, -14), str(int(amount)), Color(1, 0.85, 0.3))
	world.dust.puff(global_position, Vector2(0, -4), _c_tip, 4)
	if hp <= 0.0:
		_dying = true
		_spin = _rng.randf_range(-0.8, 0.8)
		world.creature_killed(self)
		return true
	return false


## Death: the bell stops pulsing, tumbles and fades; the tentacles go limp and sink.
func _die_tick(delta: float) -> void:
	_death_t += delta
	_pulse = 0.0
	vel.y = move_toward(vel.y, 9.0, 6.0 * delta)
	vel.x *= 1.0 - delta
	var r: Array = world.slide_move(position, vel, Vector2(6, 4), delta)
	position = r[0]
	vel = r[1]
	sprite.rotation += _spin * delta
	if _death_t > 4.5:
		queue_free()
