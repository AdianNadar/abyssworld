extends Node2D
## Tentacle Hell (weapon style "tentacles"): while the button is held, `n` huge kraken tentacles
## burst from the player's hand toward the cursor. They never sit still: the fan's spread drifts
## between crossed (converging) and wide, each tentacle wanders off its slot, undulates along its
## length and reaches between reach_min and reach_max px; one at a time pulls right back in and
## lashes out again. Released, they all retract and the node frees itself.
## Damage: anything any tentacle touches takes `damage` once, then not again for `cooldown` s
## (however many tentacles touch it). Drawn here: tapered pale-flesh tubes with an outline,
## a lit top edge and sucker rows.

var world: Node2D
var def: Dictionary
var active := false
var aim := Vector2.RIGHT
var _ext := 0.0                          # 0 retracted .. 1 out
var _t := 0.0
var _tents: Array = []                   # per tentacle: phase / speed seeds and its points this frame
var _hit_until := {}                     # target -> msec it may be hit again
const SEGS := 16
const OUTLINE := Color(0.36, 0.12, 0.12)
const FLESH := Color(0.85, 0.54, 0.49)
const FLESH_D := Color(0.68, 0.38, 0.36)
const FLESH_L := Color(0.97, 0.75, 0.68)
const SUCKER := Color(0.98, 0.84, 0.78)


func setup(w: Node2D, d: Dictionary) -> void:
	world = w
	def = d
	z_index = 5
	for i in int(d.get("tentacles", 5)):
		_tents.append({"p": randf() * TAU, "w": randf_range(1.6, 2.6), "lp": randf() * TAU, "lw": randf_range(1.1, 2.0),
				"wob": randf() * TAU, "pts": [], "r": []})


func _process(delta: float) -> void:
	_t += delta
	_ext = move_toward(_ext, 1.0 if active else 0.0, delta * (5.0 if active else 4.0))
	if _ext <= 0.0 and not active:
		queue_free()
		return
	position = world.player.global_position + Vector2(0, 1)
	_build()
	if active and _ext > 0.5:
		_strike()
	queue_redraw()


## Each tentacle's centre line (local px) and radius per point for this frame.
func _build() -> void:
	var n := _tents.size()
	var spread := 0.55 + 0.75 * sin(_t * 0.9) + 0.35 * sin(_t * 2.3 + 1.0)     # < 0: they cross over
	var lo := float(def.get("reach_min", 40))
	var hi := float(def.get("reach_max", 100))
	var pulled := int(_t / 0.7) % n                         # the one pulled right in and lashing out again
	for i in n:
		var tn: Dictionary = _tents[i]
		var slot := (float(i) / maxf(1.0, n - 1.0) - 0.5) * spread
		var ang := aim.angle() + slot + 0.35 * sin(_t * tn.w + tn.p)
		var k := 0.5 + 0.5 * sin(_t * tn.lw + tn.lp)
		var L := lerpf(lo, hi, k)
		if i == pulled:
			L *= 0.35 + 0.65 * absf(sin(fmod(_t, 0.7) / 0.7 * PI))
		L *= _ext
		var dir := Vector2.from_angle(ang)
		var nrm := dir.orthogonal()
		var pts: Array = []
		var rad: Array = []
		var curl := 0.9 * sin(_t * 1.3 + tn.wob)                # the tip curls one way, then the other
		for s in SEGS + 1:
			var u := float(s) / SEGS
			var wave := sin(u * 7.0 - _t * 9.0 + tn.p) * 9.0 * u + curl * u * u * 22.0
			pts.append(dir * (u * L) + nrm * wave)
			rad.append(lerpf(6.5, 1.0, pow(u, 0.8)))
		tn.pts = pts
		tn.r = rad


func _strike() -> void:
	var now := Time.get_ticks_msec()
	var dmg := float(def.damage) * Game.damage_mult()
	var gap := int(float(def.get("cooldown", 0.35)) * 1000.0 / Game.attack_speed())
	var o := global_position
	for c in world.targets():
		if not is_instance_valid(c) or int(_hit_until.get(c, 0)) > now:
			continue
		var hit := false
		for tn in _tents:
			var pts: Array = tn.pts
			for s in range(0, SEGS, 2):
				if world.hit_body(c, o + pts[s], o + pts[mini(s + 2, SEGS)], float(tn.r[s]) * 0.8):
					hit = world.hits_open(o + pts[s], c)
					break
			if hit:
				break
		if hit:
			_hit_until[c] = now + gap
			c.hurt(dmg * randf_range(0.95, 1.05), o, float(def.get("knockback", 40)))
			world.dust.puff(c.global_position, Vector2.ZERO, Color(0.9, 0.35, 0.35), 5)
	for tn in _tents:                                       # school fish, plankton along the tips
		var pts: Array = tn.pts
		for sc in world.fish_root.get_children():
			if sc.has_method("hit_segment"):
				sc.hit_segment(o + pts[SEGS / 2], o + pts[SEGS], dmg)


func _draw() -> void:
	for pass_i in 4:                                        # outline, body, shading, highlight + suckers
		for tn in _tents:
			var pts: Array = tn.pts
			var rad: Array = tn.r
			if pts.is_empty():
				continue
			for s in pts.size():
				var p: Vector2 = pts[s]
				var r: float = rad[s]
				var nrm: Vector2 = ((pts[mini(s + 1, SEGS)] - pts[maxi(s - 1, 0)]) as Vector2).normalized().orthogonal()
				match pass_i:
					0: draw_circle(p, r + 1.0, OUTLINE)
					1: draw_circle(p, r, FLESH)
					2: draw_circle(p + nrm * r * 0.35, r * 0.6, FLESH_D)
					3:
						draw_circle(p - nrm * r * 0.45, maxf(0.5, r * 0.3), FLESH_L)
						if s % 2 == 0 and r > 1.6:
							draw_circle(p + nrm * r * 0.55, maxf(0.6, r * 0.28), SUCKER)
