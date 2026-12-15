extends Node2D
## Moray eel (assets/creatures/reef_under.json, ai "moray"). Lives in a burrow in a cave wall:
## only its head shows at the mouth, jaws working. When you are close in front of it, it
## springs out a set distance (`reach`) toward you, bites anything at the head, holds a
## moment, then slides back in and waits (`attack_cooldown`). The head is a sprite (frame 1 =
## jaws open); the body from the burrow to the head is drawn here. Its whole length can be hit.

var def: Dictionary
var world: Node2D
var player: Node2D
var hp := 40.0
var sprite: Sprite2D
var den := Vector2.ZERO          # the burrow mouth (px)
var out_dir := Vector2.RIGHT     # straight out of the burrow
var aim := Vector2.RIGHT         # where the head points
var ext := 3.0                   # how far the head is out (px)
var state := "hide"              # hide -> strike -> hold -> back -> hide
var anger := 0.0
var _timer := 0.0
var _cd := 0.0
var _t := 0.0
var _bit := false
var _hurt_flash := 0.0
var _rng := RandomNumberGenerator.new()
var _col := Color()
var _spot := Color()
var _belly := Color()


func setup(w: Node2D, d: Dictionary, pos: Vector2, seed_: int) -> void:
	world = w
	def = d
	player = w.player
	hp = float(d.hp)
	_rng.seed = seed_
	_t = _rng.randf() * 10.0
	var c := Vector2i((pos / w.TILE).floor())
	out_dir = Vector2.RIGHT if w.solid.has(c + Vector2i.LEFT) else Vector2.LEFT
	den = Vector2(c) * w.TILE + Vector2(4, 4) - out_dir * 4.0       # in the wall face
	aim = out_dir
	_col = Color(str(d.get("body_col", "#5e7a34")))
	_spot = Color(str(d.get("spot_col", "#2e3c1a")))
	_belly = Color(str(d.get("belly_col", "#9aac5a")))
	sprite = Sprite2D.new()
	sprite.texture = d.tex
	sprite.hframes = int(d.get("frames", 2))
	add_child(sprite)
	add_to_group("creatures")
	_place()


func _f(k: String, dflt: float) -> float:
	return float(def.get(k, dflt))


func hit_radius() -> float:
	return 6.0


## A swing from a to b hits the eel anywhere along its body (burrow mouth to head).
func hit_test(a: Vector2, b: Vector2) -> bool:
	var q := Geometry2D.get_closest_points_between_segments(a, b, den + out_dir * 2.0, global_position)
	return q[0].distance_to(q[1]) < _f("body_w", 5.0) * 0.5 + 7.0


func _process(delta: float) -> void:
	_t += delta
	_cd -= delta
	_timer -= delta
	_hurt_flash = maxf(0.0, _hurt_flash - delta)
	var to_p: Vector2 = player.global_position - den
	var dist := to_p.length()
	var frame := 0
	match state:
		"hide":                                         # peeking out, jaws working
			ext = move_toward(ext, 4.0 + sin(_t * 1.5) * 1.5, 20.0 * delta)
			aim = out_dir.rotated(sin(_t * 0.7) * 0.15)
			frame = 1 if fmod(_t, 1.7) < 0.35 else 0
			if _cd <= 0.0 and dist < _f("trigger", 56.0) * Game.lure_k() * float(world.decoy_k(self)) and to_p.normalized().dot(out_dir) > 0.3 \
					and world.ray_first_solid(den + out_dir * 6.0, player.global_position) == null:
				var a := clampf(out_dir.angle_to(to_p), -0.9, 0.9)          # strikes within a cone
				aim = out_dir.rotated(a)
				state = "strike"
				_bit = false
		"strike":                                       # springs out
			frame = 1
			ext += _f("strike_speed", 260.0) * delta
			_bite()
			var head := den + aim * ext
			if ext >= _f("reach", 44.0) or world.solid.has(Vector2i((head / world.TILE).floor())):
				ext = minf(ext, _f("reach", 44.0))
				state = "hold"
				_timer = 0.35
		"hold":
			frame = 1 if _timer > 0.15 else 0
			_bite()
			if _timer <= 0.0:
				state = "back"
		"back":                                         # slides back in
			ext -= _f("retract_speed", 45.0) * delta
			if ext <= 4.0:
				state = "hide"
				_cd = _f("attack_cooldown", 1.6)
	sprite.frame = frame
	_place()
	sprite.modulate = Color(1.8, 1.8, 1.8) if _hurt_flash > 0.0 else Color.WHITE
	queue_redraw()


func _bite() -> void:
	if _bit:
		return
	var mouth := global_position + aim * 6.0
	if mouth.distance_to(player.global_position) < 10.0:
		world.hurt_player(_f("damage", 14.0), mouth)
		_bit = true


func _place() -> void:
	global_position = den + aim * ext
	if aim.x >= 0.0:
		sprite.flip_h = false
		sprite.rotation = aim.angle()
	else:
		sprite.flip_h = true
		sprite.rotation = -Vector2(-aim.x, aim.y).angle()


func _draw() -> void:
	var d0 := den - global_position
	draw_circle(d0 - out_dir * 1.0, 5.5, Color(0.02, 0.03, 0.05))        # the burrow
	var n := maxi(2, int(ext / 2.5))
	var w := _f("body_w", 5.0)
	var perp := Vector2(-aim.y, aim.x)
	for i in n + 1:
		var k := float(i) / n
		var p := d0.lerp(-aim * 4.0, k) + perp * sin(k * 5.0 + _t * 3.0) * (1.0 - k) * minf(2.0, ext / 12.0)
		var col := _col
		if _hurt_flash > 0.0:
			col = col.lightened(0.5)
		draw_circle(p.round(), w * 0.5, col.darkened(0.25))
		draw_circle((p + perp * 0.6).round(), w * 0.35, _belly if i % 2 else col)
		if i % 3 == 1:
			draw_rect(Rect2((p - perp).round(), Vector2(1, 1)), _spot)


func hurt(amount: float, from: Vector2, knock: float) -> bool:
	hp -= amount
	_hurt_flash = 0.12
	Game.dealt(amount)                         # DPS Meter
	Game.popup.emit(global_position + Vector2(0, -8), str(int(amount)), Color(1, 0.85, 0.3))
	world.dust.puff(global_position, Vector2(0, -6), Color(0.9, 0.95, 1.0), 4)
	if state == "hide" and _cd > 0.5:
		_cd = 0.5                                       # struck: it comes back at you sooner
	if hp <= 0.0:
		world.creature_died(self)
		return true
	return false
