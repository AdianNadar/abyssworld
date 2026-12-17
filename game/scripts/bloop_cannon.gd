extends Node2D
## Bloop Cannon shot (weapon style "bloop"). Two stages in one node:
##   charge  (def.charge s): follows the muzzle; streaks of light spiral into it, a glowing orb
##           swells and flickers, rings pulse in, the screen trembles harder and harder. Switching
##           away cancels it (nothing spent). At the end it spends def.tide_cost; short = fizzle.
##   wave    a thick 270-degree arc (def.wave_arc) centred on the aim, rolling out from where it
##           was fired at def.wave_speed px/s to def.wave_range px (200 tiles). Drawn additive:
##           a wide soft glow, a bright colour-cycling core, ripple lines and sparks, trailing
##           echo rings. Infinite pierce, through rock: every target the front passes takes
##           def.damage once, with huge knockback away from the origin.

var world: Node2D
var player: Node2D
var def: Dictionary
var aim := Vector2.RIGHT
var muzzle := Vector2.ZERO
var state := "charge"
var cancel := false
var _t := 0.0
var _r := 0.0                    # the wave front's radius (px)
var _hit := {}
var _sparks: Array = []          # charge: [angle, dist, speed]
var _shine: Array = []           # wave: spark offsets along the arc [angle, jitter]


func setup(w: Node2D, d: Dictionary) -> void:
	world = w
	player = w.player
	def = d
	z_index = 7
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m
	for i in 28:
		_sparks.append([randf() * TAU, randf_range(30.0, 70.0), randf_range(60.0, 140.0)])
	for i in 60:
		_shine.append([randf(), randf_range(-1.0, 1.0)])


func _process(delta: float) -> void:
	_t += delta
	if state == "charge":
		if cancel:
			queue_free()
			return
		global_position = muzzle
		var ch := float(def.get("charge", 0.9))
		world._shake = maxf(world._shake, 0.05 + 0.25 * _t / ch)
		for s in _sparks:                                        # streaks spiral into the muzzle
			s[1] -= s[2] * delta
			s[0] += delta * 3.0
			if s[1] < 3.0:
				s[1] = randf_range(40.0, 70.0)
				s[0] = randf() * TAU
		if _t >= ch:
			_fire()
	else:
		_r += float(def.get("wave_speed", 720)) * delta
		_strike(_r - float(def.get("wave_speed", 720)) * delta, _r)
		if _r >= float(def.get("wave_range", 1600)):
			queue_free()
			return
	queue_redraw()


func _fire() -> void:
	if not Game.spend_tide(float(def.get("tide_cost", 50))):
		world.dust.puff(global_position, Vector2.ZERO, Color(0.5, 0.6, 0.8), 6)
		queue_free()                                             # not enough tide: it fizzles
		return
	state = "wave"
	_t = 0.0
	_r = 10.0
	world._shake = maxf(world._shake, 0.9)
	player.velocity -= aim * 220.0                               # the recoil shoves you back
	for i in 24:
		world.dust.puff(global_position, Vector2.from_angle(randf() * TAU) * randf_range(60, 200),
				Color.from_hsv(randf_range(0.48, 0.85), 0.5, 1.0), 2)


func _strike(r0: float, r1: float) -> void:
	var half := deg_to_rad(float(def.get("wave_arc", 270))) / 2.0
	var thick := float(def.get("wave_thick", 26))
	var o := global_position
	var dmg := float(def.damage) * Game.damage_mult()
	for c in world.targets():
		if not is_instance_valid(c) or _hit.has(c):
			continue
		var d: Vector2 = c.global_position - o
		if absf(d.angle_to(aim)) > half + 0.15:
			continue
		var dir := d.normalized() if d.length() > 0.1 else aim
		# the front's band along the line out to the creature (its whole body counts)
		if world.hit_body(c, o + dir * maxf(0.0, r0 - thick), o + dir * (r1 + thick * 0.5), thick * 0.5):
			_hit[c] = true
			c.hurt(dmg * randf_range(0.98, 1.02), o, float(def.get("knockback", 600)))
			world.dust.puff(c.global_position, dir * 40.0, Color(0.7, 1.0, 1.0), 6)
	for sc in world.fish_root.get_children():                   # school fish / plankton in the band
		if sc.has_method("hit_circle"):
			for k in 9:
				var a := aim.angle() + lerpf(-half, half, k / 8.0)
				sc.hit_circle(o + Vector2.from_angle(a) * r1, thick, dmg)


func _draw() -> void:
	if state == "charge":
		_draw_charge()
	else:
		_draw_wave()


func _draw_charge() -> void:
	var ch := float(def.get("charge", 0.9))
	var k := clampf(_t / ch, 0.0, 1.0)
	var hue := fmod(_t * 0.9, 1.0)
	for s in _sparks:                                            # converging streaks
		var p: Vector2 = Vector2.from_angle(s[0]) * s[1]
		var q: Vector2 = Vector2.from_angle(s[0] - 0.25) * (s[1] + 8.0)
		draw_line(q, p, Color.from_hsv(fmod(hue + s[1] / 140.0, 1.0), 0.55, 1.0, 0.55 * k + 0.2), 1.0)
	for i in 3:                                                  # rings pulsing inward
		var rr := fposmod(40.0 - _t * 70.0 - i * 13.0, 40.0)
		draw_arc(Vector2.ZERO, rr, 0.0, TAU, 32, Color(0.5, 0.95, 1.0, 0.35 * k), 1.0)
	var orb := 2.0 + 9.0 * k + sin(_t * 40.0) * 1.2 * k          # the swelling, flickering orb
	draw_circle(Vector2.ZERO, orb * 2.2, Color(0.3, 0.7, 1.0, 0.18 * k))
	draw_circle(Vector2.ZERO, orb * 1.4, Color.from_hsv(hue, 0.5, 1.0, 0.45))
	draw_circle(Vector2.ZERO, orb, Color(0.85, 1.0, 1.0, 0.9))


func _draw_wave() -> void:
	var half := deg_to_rad(float(def.get("wave_arc", 270))) / 2.0
	var a0 := aim.angle() - half
	var a1 := aim.angle() + half
	var thick := float(def.get("wave_thick", 26))
	var far := float(def.get("wave_range", 1600))
	var fade := clampf(1.0 - (_r - far * 0.75) / (far * 0.25), 0.0, 1.0)
	var segs := clampi(int(_r / 6.0), 24, 220)
	var hue := fmod(_t * 0.7, 1.0)
	for e in 3:                                                  # echo rings trailing behind
		var er := _r - (e + 1) * 34.0
		if er > 8.0:
			draw_arc(Vector2.ZERO, er, a0, a1, segs, Color.from_hsv(fmod(hue + 0.15 * (e + 1), 1.0), 0.6, 1.0, 0.16 * fade / (e + 1)), 3.0)
	draw_arc(Vector2.ZERO, _r - thick * 0.25, a0, a1, segs, Color(0.25, 0.55, 1.0, 0.22 * fade), thick * 1.6)   # soft glow
	draw_arc(Vector2.ZERO, _r, a0, a1, segs, Color.from_hsv(hue, 0.55, 1.0, 0.55 * fade), thick)                # the body
	draw_arc(Vector2.ZERO, _r + thick * 0.2, a0, a1, segs, Color.from_hsv(fmod(hue + 0.5, 1.0), 0.35, 1.0, 0.6 * fade), thick * 0.3)
	draw_arc(Vector2.ZERO, _r + thick * 0.42, a0, a1, segs, Color(1.0, 1.0, 1.0, 0.85 * fade), 2.0)            # the bright lip
	for i in 4:                                                  # ripple lines running through it
		var rr := _r - thick * 0.5 + fposmod(_t * 60.0 + i * thick / 4.0, thick)
		draw_arc(Vector2.ZERO, rr, a0, a1, segs, Color(0.8, 1.0, 1.0, 0.25 * fade), 1.0)
	for s in _shine:                                             # sparks crackling along the front
		var a: float = lerpf(a0, a1, s[0])
		var p: Vector2 = Vector2.from_angle(a) * (_r + s[1] * thick * 0.5 + sin(_t * 30.0 + s[0] * 50.0) * 3.0)
		draw_circle(p, 1.2 + (1.0 if fmod(_t * 20.0 + s[0] * 7.0, 1.0) < 0.3 else 0.0),
				Color.from_hsv(fmod(hue + s[0], 1.0), 0.3, 1.0, 0.9 * fade))
