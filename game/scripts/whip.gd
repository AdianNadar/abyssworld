extends Node2D
## Kelp Lash (weapon style "whip"): a real whip. The handle sweeps from over your shoulder (behind,
## up) round to the aim; every link lags behind the handle by its distance along the strand (LAG),
## so the kelp curls through the swing and the tip snaps straight last - the crack (interact.thrust_fx
## at the tip). Drawn from pre-drawn angle sheets (art/items/sword_fx.py: kelp_whip_link braid links
## every LINK px, kelp_whip_tip frond), never rotated. Hits everything any part of the strand
## sweeps through, once per swing (no hits through walls: hits_open from the hand).

const N := 16                     # strand points
const LAG := 0.38                 # the tip's delay behind the handle (fraction of the swing)
const HANDLE := 0.58              # the handle's sweep takes this much of the swing
const BACK := 2.5                 # rad: where the handle starts, behind and above the aim
const OVER := 0.3                 # rad: where it ends, a little past the aim
const LINK := 4.0
const LS := 8                     # link frame size (sword_fx WHIP_LINK_S)
const TS := 16                    # tip frame size (sword_fx WHIP_TIP_S)
const ANG := 32
const CRACK := 0.86               # tip phase of the crack
const TRAIL := 7

static var _link_tex: Texture2D
static var _tip_tex: Texture2D

var world: Node2D
var player: Node2D
var def: Dictionary
var dur := 0.25
var length := 56.0
var _base := 0.0
var _side := 1.0
var _t := 0.0
var _pts: Array = []
var _hit := {}
var _cracked := false
var _trail: Array = []


func setup(w: Node2D, d: Dictionary, aim: Vector2) -> void:
	world = w
	player = w.player
	def = d
	length = float(d.get("range", 56))
	dur = maxf(0.18, float(d.get("swing", d.get("cooldown", 0.25))))
	_base = aim.angle()
	_side = 1.0 if aim.x >= 0.0 else -1.0
	z_index = 5
	top_level = true
	if _link_tex == null:
		_link_tex = load("res://assets/items/kelp_whip_link.png")
		_tip_tex = load("res://assets/items/kelp_whip_tip.png")
	_shape(0.0)


func _hand() -> Vector2:
	return player.global_position + Vector2(_side * 3.0, -2.0)


func _angle_at(q: float) -> float:
	q = clampf(q, 0.0, 1.0)
	var e := q * q * (3.0 - 2.0 * q)
	return lerpf(_base - _side * BACK, _base + _side * OVER, e)


func _phase(p: float, s: float) -> float:
	return (p - LAG * s) / HANDLE


func _shape(p: float) -> void:
	_pts.clear()
	var at := _hand()
	_pts.append(at)
	var seg := length / float(N - 1)
	for i in range(1, N):
		var s := float(i) / float(N - 1)
		at += Vector2.from_angle(_angle_at(_phase(p, s))) * seg
		_pts.append(at)


func _process(delta: float) -> void:
	_t += delta
	var p := _t / dur
	if p >= 1.0:
		queue_free()
		return
	_shape(p)
	global_position = Vector2.ZERO
	var tip: Vector2 = _pts[N - 1]
	_trail.push_front(tip)
	if _trail.size() > TRAIL:
		_trail.pop_back()
	var tip_q := _phase(p, 1.0)
	if not _cracked and tip_q >= CRACK:
		_cracked = true
		world.interact.thrust_fx(def, tip, (tip - _pts[N - 2]).normalized())
		for sc in world.fish_root.get_children():
			if sc.has_method("hit_segment"):
				sc.hit_segment(_pts[N - 4], tip, float(def.damage))
	if p > 0.18:
		_strike()
	queue_redraw()


func _strike() -> void:
	var dmg := float(def.damage) * Game.damage_mult()
	var knock := float(def.get("knockback", 40))
	var hand := _hand()
	for c in world.targets():
		if not is_instance_valid(c) or _hit.has(c) or c.has_meta("tank"):
			continue
		for i in range(2, N):
			if world.hit_body(c, _pts[i - 1], _pts[i], 2.0) and world.hits_open(hand, c):
				_hit[c] = true
				c.hurt(dmg * randf_range(0.9, 1.1), hand, knock)
				break


func _draw() -> void:
	if _trail.size() > 1:                                  # the tip's whoosh (transient)
		for i in range(1, _trail.size()):
			var a := 1.0 - float(i) / float(_trail.size())
			draw_line(_trail[i - 1], _trail[i], Color(0.75, 1.0, 0.65, 0.45 * a), 1.0)
	var prev: Vector2 = _pts[0]
	var acc := 0.0
	var k := 0
	for i in range(1, N):
		var q: Vector2 = _pts[i]
		var seg := q.distance_to(prev)
		acc += seg
		var ang := (q - prev).angle()
		var f := posmod(roundi(ang / (TAU / ANG)), ANG)
		while acc >= LINK:
			acc -= LINK
			var at := prev.lerp(q, 1.0 - acc / maxf(seg, 0.001))
			draw_texture_rect_region(_link_tex, Rect2((at - Vector2(LS, LS) / 2.0).round(), Vector2(LS, LS)),
					Rect2(f * LS, (k % 2) * LS, LS, LS))
			k += 1
		prev = q
	var tip: Vector2 = _pts[N - 1]
	var d: Vector2 = (tip - _pts[N - 2]).normalized()
	var tf := posmod(roundi(d.angle() / (TAU / ANG)), ANG)
	var c := tip + d * 5.0
	draw_texture_rect_region(_tip_tex, Rect2((c - Vector2(TS, TS) / 2.0).round(), Vector2(TS, TS)),
			Rect2(tf * TS, 0, TS, TS))
