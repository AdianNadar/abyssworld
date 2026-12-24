extends Node2D
## A thrown Harpoon on its line: flies toward the cursor (up to `range` px), spears the
## first creature it touches, then reels back to the player. Hitting a block also turns it back.
## The Spiky Mace (def throw_speed / out_time / reel_time) flies slower on a chain, stops at the
## first thing it strikes (or a block, or its range) and hangs there; out_time s after the throw
## it draws back to you, taking reel_time s. With every mace (and any def with `reel_hit`) the ball also
## strikes every creature it passes on the way back (each once per draw).
## Maces are heavy: they arc and sink under MACE_GRAVITY (water drag MACE_DRAG) like a real ball
## on a chain. Landing on a block pins it there (state "ground") for GROUND_HOLD s, then it is
## drawn back; with def `quake_damage` (Shell Slam) every hit - the ground or a creature -
## sends out a shockwave
## (quake_radius px) hitting everything in it. interact.gd starts the cooldown when it is back.

var world: Node2D
var def: Dictionary
var tip := Vector2.ZERO
var vel := Vector2.ZERO
var state := "out"
var _age := 0.0
var _reel_from := Vector2.ZERO
var _reel_t := 0.0
var mace := false
var _reel_hits := {}              # reel_hit: creatures already struck on this draw
const SPEED := 360.0
const REEL := 430.0
const MACE_GRAVITY := 340.0
const MACE_DRAG := 0.9
const GROUND_HOLD := 1.0
var _ground_t := 0.0
var _quake := 0.0                  # shockwave ring drawn after a Shell Slam landing


func setup(w: Node2D, d: Dictionary, target: Vector2) -> void:
	world = w
	def = d
	z_index = 2
	tip = w.player.global_position
	mace = d.has("throw_speed")
	var sp := float(d.get("throw_speed", SPEED))
	vel = (target - tip).normalized() * sp
	if vel == Vector2.ZERO:
		vel = Vector2(w.player.facing, 0) * sp


func _physics_process(delta: float) -> void:
	var hand: Vector2 = world.player.global_position + Vector2(world.player.facing * 3.0, 0)
	_age += delta
	_quake = maxf(0.0, _quake - delta)
	if state == "ground":
		_ground_t += delta
		if _ground_t >= GROUND_HOLD:
			state = "draw"
			_reel_from = tip
			_reel_t = 0.0
		queue_redraw()
		return
	if mace and state in ["out", "hold"] and _age >= float(def.get("out_time", 2.0)):
		state = "draw"                                  # the mace: drawn back over reel_time s
		_reel_from = tip
		_reel_t = 0.0
	if state == "hold":
		queue_redraw()
		return
	if state == "draw":
		_reel_t += delta
		var k := clampf(_reel_t / float(def.get("reel_time", 1.0)), 0.0, 1.0)
		var was := tip
		tip = _reel_from.lerp(hand, k * k * (3.0 - 2.0 * k))
		if mace or def.get("reel_hit", false):   # every mace hits on the way back
			_strike_on_reel(was)
		if k >= 1.0:
			queue_free()
			return
		queue_redraw()
		return
	if state == "out":
		if mace:                                         # a heavy ball: it arcs and sinks
			vel.y += MACE_GRAVITY * delta
			vel *= exp(-MACE_DRAG * delta)
		var nxt := tip + vel * delta
		if mace and world.solid.has(Vector2i((nxt / 8.0).floor())):
			state = "ground"                             # it lands: pinned for GROUND_HOLD s
			_ground_t = 0.0
			_land()
		elif mace and nxt.distance_to(hand) > float(def.range):
			tip = hand + (nxt - hand).limit_length(float(def.range))   # the chain is taut: it swings on it
			var out_dir := (tip - hand).normalized()
			vel -= out_dir * maxf(0.0, vel.dot(out_dir))
		elif world.solid.has(Vector2i((nxt / 8.0).floor())) or nxt.distance_to(hand) > float(def.range):
			state = "back"
		else:
			tip = nxt
			for c in world.targets():
				if world.hit_body(c, tip, tip, 3.0) and world.hits_open(tip, c):
					c.hurt(float(def.damage) * Game.damage_mult() * randf_range(0.9, 1.1), hand, float(def.knockback))
					_reel_hits[c] = true             # the one it struck isn't hit again as it's drawn back
					world.dust.puff(tip, Vector2.ZERO, Color(0.9, 0.3, 0.3), 4)
					state = "hold" if mace else "back"
					if mace and def.has("quake_damage"):
						_land()                          # a quake mace shakes out a shockwave on any hit
					break
			for sc in world.fish_root.get_children():
				if sc.has_method("hit_segment"):
					sc.hit_segment(tip - vel * delta, tip, float(def.damage))
	else:
		tip = tip.move_toward(hand, REEL * delta)
		if tip.distance_to(hand) < 6.0:
			queue_free()
			return
	queue_redraw()


func _land() -> void:
	world.dust.puff(tip, Vector2(0, -10), Color(0.7, 0.65, 0.55), 5)
	world._shake = maxf(world._shake, 0.15)
	if not def.has("quake_damage"):
		return
	var r := float(def.get("quake_radius", 48))
	_quake = 0.45
	if world.amb:
		world.amb.ring(tip, r)
	world._shake = maxf(world._shake, 0.4)
	for c in world.targets():
		if not is_instance_valid(c):
			continue
		if world.hit_body(c, tip, tip, r):
			c.hurt(float(def.quake_damage) * Game.damage_mult() * randf_range(0.9, 1.1), tip, float(def.knockback) * 0.7)
	for i in 14:
		world.dust.puff(tip, Vector2.from_angle(randf_range(PI, TAU)) * randf_range(40, 110), Color(0.75, 0.85, 0.55), 1)


func _strike_on_reel(from: Vector2) -> void:
	for c in world.targets():
		if not is_instance_valid(c) or _reel_hits.has(c):
			continue
		var q := Geometry2D.get_closest_point_to_segment(c.global_position, from, tip)
		if world.hit_body(c, from, tip, 4.0) and world.hits_open(q, c):
			_reel_hits[c] = true
			c.hurt(float(def.damage) * Game.damage_mult() * randf_range(0.9, 1.1), tip, float(def.knockback) * 0.6)
			world.dust.puff(tip, Vector2.ZERO, Color(0.95, 0.7, 0.88), 4)


func _draw() -> void:
	var hand: Vector2 = world.player.global_position + Vector2(world.player.facing * 3.0, 0)
	# the line sags a little between hand and harpoon
	var mid := (hand + tip) / 2.0 + Vector2(0, minf(8.0, hand.distance_to(tip) * 0.06))
	var prev := hand
	if mace:                                             # a sprite chain: links every LINK px, face-on / edge-on
		_draw_chain(hand, mid)
	else:
		for i in range(1, 9):
			var t := i / 8.0
			var q := hand.lerp(mid, t).lerp(mid.lerp(tip, t), t)
			draw_line(prev, q, Color(0.78, 0.68, 0.48, 0.9), 1.0)
			prev = q
	if _quake > 0.0:                                     # the Shell Slam's shockwave ring
		var k := 1.0 - _quake / 0.45
		var r := float(def.get("quake_radius", 48)) * (0.3 + 0.7 * k)
		draw_arc(tip, r, PI, TAU, 24, Color(0.85, 0.95, 0.6, 0.8 * (1.0 - k)), 2.0)
		draw_arc(tip, r * 0.7, PI, TAU, 20, Color(1, 1, 0.9, 0.5 * (1.0 - k)), 1.0)
	if mace:
		var head := _head_tex()
		if head:                                         # Shell Slam: a whole turtle shell, turned along the chain
			var fs := head.get_height()
			var ang := (tip - mid).angle()
			var f := posmod(roundi(ang / (TAU / 32.0)), 32)
			draw_texture_rect_region(head, Rect2((tip - Vector2(fs, fs) / 2.0).round(), Vector2(fs, fs)),
					Rect2(f * fs, 0, fs, fs))
		else:                                            # the spiked ball, upright
			draw_texture(def.world_tex, (tip - def.world_tex.get_size() / 2.0).round())
		return
	var ang := (tip - hand).angle()
	draw_set_transform(tip, ang + PI / 4.0, Vector2.ONE)
	draw_texture(def.world_tex, -def.world_tex.get_size() / 2.0 - Vector2(-3, 3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


const LINK := 4.0
static var _links: Texture2D = null
static var _heads := {}


func _head_tex() -> Texture2D:
	var id := str(def.get("id", ""))
	if not _heads.has(id):
		var p := "res://assets/items/%s_fx.png" % id
		_heads[id] = load(p) if ResourceLoader.exists(p) else null
	return _heads[id]


func _draw_chain(hand: Vector2, mid: Vector2) -> void:
	if _links == null:
		_links = load("res://assets/items/mace_chain.png")
	var pts: Array = []
	var prev := hand
	var acc := 0.0
	for i in range(1, 25):
		var t := i / 24.0
		var q := hand.lerp(mid, t).lerp(mid.lerp(tip, t), t)
		var seg := q.distance_to(prev)
		acc += seg
		while acc >= LINK:
			acc -= LINK
			pts.append([prev.lerp(q, 1.0 - acc / maxf(seg, 0.001)), (q - prev).angle()])
		prev = q
	var S := 8.0
	for k in pts.size():
		var f := posmod(roundi(float(pts[k][1]) / (TAU / 32.0)), 32)
		var at: Vector2 = pts[k][0]
		draw_texture_rect_region(_links, Rect2((at - Vector2(S, S) / 2.0).round(), Vector2(S, S)),
				Rect2(f * S, (k % 2) * S, S, S))
