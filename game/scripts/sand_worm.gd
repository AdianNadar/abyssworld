extends Node2D
## Sand worm (assets/creatures/critters.json, ai "sand_worm"). Lives buried in a tunnel floor
## (nests of several: world habitat `worm_nest`), showing only a little mound. When you come
## close it bursts up out of the sand toward you, snapping (one small bite per pop), sways a
## moment, then sinks back and waits. When one pops, its neighbours follow. One hit kills it;
## it drops nothing. If its floor block is dug away it is gone. The head is a sprite (frame 1 =
## mouth open); the body from the floor to the head is drawn here.
## On a biome's surface (the Rocky Reef at night) it lives in the stone and `swims`: once out it
## lets go of its hole and swims after you for a while (biting every bite_cd s), then goes home.

var def: Dictionary
var world: Node2D
var player: Node2D
var hp := 1.0
var sprite: Sprite2D
var den := Vector2.ZERO          # where it comes out of the floor (top of the floor block)
var floor_cell := Vector2i.ZERO
var aim := Vector2.UP
var ext := 0.0                   # how far the head is out (px)
var state := "hide"              # hide -> rise -> up -> sink -> hide
var _timer := 0.0
var _cd := 0.0
var _wake := -1.0                # > 0: a neighbour popped, rise when this runs out
var _t := 0.0
var _bit := false
var _peek := 0.0
var _rng := RandomNumberGenerator.new()
var _col := Color()
var _ring := Color()
var _belly := Color()
var _sand := Color()
var swims := false               # surface worm: leaves its hole and swims at you
var _head := Vector2.ZERO        # swimming: where the head is (global)
var _hvel := Vector2.ZERO
var _bite_t := 0.0
var _trail: Array = []           # swimming: the body follows the head's path
const SWIM_SPEED := 58.0


func setup(w: Node2D, d: Dictionary, pos: Vector2, seed_: int) -> void:
	world = w
	def = d
	player = w.player
	hp = float(d.hp)
	_rng.seed = seed_
	_t = _rng.randf() * 10.0
	_cd = _rng.randf() * 0.8
	var c := Vector2i((pos / w.TILE).floor())
	for i in 4:                                        # settle onto the floor below
		if w.solid.has(c + Vector2i.DOWN):
			break
		c += Vector2i.DOWN
	floor_cell = c + Vector2i.DOWN
	den = Vector2(c.x * w.TILE + 4, (c.y + 1) * w.TILE)
	var m: int = int(w.solid.get(floor_cell, 0))
	_sand = w.mat_color(m % w.MAT_DUST.size())
	_col = Color(str(d.get("body_col", "#c08a6c")))
	_ring = Color(str(d.get("ring_col", "#7a463c")))
	_belly = Color(str(d.get("belly_col", "#e8c0a0")))
	sprite = Sprite2D.new()
	sprite.texture = d.tex
	sprite.hframes = int(d.get("frames", 2))
	sprite.visible = false
	add_child(sprite)
	add_to_group("creatures")
	swims = not str(w.zone_at(pos)).ends_with(".under")
	_place()


func _f(k: String, dflt: float) -> float:
	return float(def.get(k, dflt))


func hit_radius() -> float:
	return 5.0


## A swing from a to b hits the worm anywhere along its body (or its mound while buried).
func hit_test(a: Vector2, b: Vector2) -> bool:
	if state in ["swim", "home"]:
		return Geometry2D.get_closest_point_to_segment(_head, a, b).distance_to(_head) < 7.0
	var q := Geometry2D.get_closest_points_between_segments(a, b, den, global_position)
	return q[0].distance_to(q[1]) < _f("body_w", 4.0) * 0.5 + 6.0


## A neighbour popped up: follow it after a short delay.
func wake(delay: float) -> void:
	if state == "hide" and _wake <= 0.0:
		_wake = delay


func _process(delta: float) -> void:
	if not world.solid.has(floor_cell):                # its floor was dug away
		world.creature_killed(self)
		queue_free()
		return
	_t += delta
	_cd -= delta
	_timer -= delta
	var pp: Vector2 = player.global_position
	var to_p := pp - den
	var frame := 0
	match state:
		"hide":
			_peek -= delta
			if _peek < -2.5 and _rng.randf() < delta * 0.4:
				_peek = 0.6                                 # now and then the tip peeks out
			ext = move_toward(ext, 2.5 if _peek > 0.0 else 0.0, 12.0 * delta)
			aim = Vector2.UP.rotated(sin(_t * 2.0) * 0.3)
			var woken := false
			if _wake > 0.0:
				_wake -= delta
				woken = _wake <= 0.0
			var near := to_p.length() < _f("trigger", 30.0) * Game.lure_k() * float(world.decoy_k(self)) and to_p.y < 10.0
			if _cd <= 0.0 and (near or woken):
				_burst()
		"rise":
			frame = 1
			ext += _f("rise_speed", 150.0) * delta
			_bite()
			if ext >= _f("reach", 16.0) or world.solid.has(Vector2i((global_position / world.TILE).floor())):
				ext = minf(ext, _f("reach", 16.0))
				state = "up"
				_timer = _f("up_time", 1.1)
				if swims:                                   # out of the stone: it swims after you
					state = "swim"
					_timer = _f("swim_time", 6.0)
					_head = global_position
					_hvel = aim * SWIM_SPEED
					_trail = [den, _head]
		"swim":
			frame = 1 if fmod(_t, 0.4) < 0.2 else 0
			var to_h := pp - _head
			_hvel = _hvel.move_toward(to_h.normalized() * SWIM_SPEED + Vector2(-to_h.y, to_h.x).normalized() * sin(_t * 6.0) * 14.0, 180.0 * delta)
			_swim_move(delta)
			_bite_t -= delta
			if _bit and _bite_t <= 0.0:                       # it can bite again every bite_cd s
				_bit = false
			var had := _bit
			_bite()
			if _bit and not had:
				_bite_t = _f("bite_cd", 1.0)
			if _timer <= 0.0 or to_h.length() > 160.0:
				state = "home"
		"home":
			frame = 0
			var to_d := den + Vector2(0, -2) - _head
			_hvel = _hvel.move_toward(to_d.normalized() * SWIM_SPEED, 200.0 * delta)
			_swim_move(delta)
			if to_d.length() < 4.0:
				state = "sink"
				ext = 6.0
				aim = Vector2.UP
		"up":
			var a := clampf(Vector2.UP.angle_to(to_p), -0.7, 0.7)
			aim = Vector2.UP.rotated(lerp_angle(Vector2.UP.angle_to(aim), a + sin(_t * 5.0) * 0.25, 6.0 * delta))
			frame = 1 if fmod(_t, 0.5) < 0.2 else 0
			_bite()
			if _timer <= 0.0:
				state = "sink"
		"sink":
			ext -= _f("sink_speed", 40.0) * delta
			if ext <= 0.0:
				ext = 0.0
				state = "hide"
				_cd = _f("attack_cooldown", 2.2) + _rng.randf() * 1.2
	sprite.visible = ext > 1.0 or state in ["swim", "home"]
	sprite.frame = frame
	_place()
	queue_redraw()


## Swimming: the head moves through open water only; the body trails along its path.
func _swim_move(delta: float) -> void:
	var r: Array = world.slide_move(_head, _hvel, Vector2(2, 2), delta)
	if r[2] and _head.distance_to(den) > 6.0:
		_hvel = -_hvel * 0.4
	_head = r[0]
	if _hvel.length() > 1.0:
		aim = _hvel.normalized()
	if _trail.is_empty() or _head.distance_to(_trail[_trail.size() - 1]) >= 2.0:
		_trail.append(_head)
		var keep := int(_f("reach", 16.0) / 2.0) + 2
		while _trail.size() > keep:
			_trail.pop_front()


func _burst() -> void:
	state = "rise"
	_bit = false
	_wake = -1.0
	var to_p: Vector2 = player.global_position - den
	aim = Vector2.UP.rotated(clampf(Vector2.UP.angle_to(to_p), -0.6, 0.6))
	world.dust.puff(den, Vector2(0, -10), _sand, 6)
	for c in get_tree().get_nodes_in_group("creatures"):    # the nest stirs
		if c != self and c.has_method("wake") and c.den.distance_to(den) < 48.0:
			c.wake(_rng.randf_range(0.05, 0.4))


func _bite() -> void:
	if _bit:
		return
	var mouth := (_head if state in ["swim", "home"] else global_position) + aim * 3.0
	var pp: Vector2 = player.global_position
	var q := Geometry2D.get_closest_point_to_segment(mouth, pp + Vector2(0, -9), pp + Vector2(0, 9))
	if q.distance_to(mouth) < 7.0:
		world.hurt_player(_f("damage", 5.0), mouth)
		_bit = true


func _place() -> void:
	global_position = _head if state in ["swim", "home"] else den + aim * ext
	if aim.x >= 0.0:
		sprite.flip_h = false
		sprite.rotation = aim.angle()
	else:
		sprite.flip_h = true
		sprite.rotation = -Vector2(-aim.x, aim.y).angle()


func _draw() -> void:
	if state in ["swim", "home"]:                         # free-swimming: the body follows the head's path
		var w := _f("body_w", 4.0)
		for i in _trail.size():
			var p: Vector2 = (_trail[i] - global_position).round()
			draw_circle(p, w * 0.5 * (0.6 + 0.4 * float(i) / maxf(1.0, _trail.size())), _ring if i % 2 else _col)
		var d1 := den - global_position
		draw_rect(Rect2(d1 + Vector2(-1, -1), Vector2(2, 1)), Color(0.05, 0.04, 0.05))   # its empty hole
		return
	var d0 := den - global_position
	draw_rect(Rect2(d0 + Vector2(-2, -1), Vector2(4, 1)), _sand.lightened(0.1))      # the sand mound over its hole
	draw_rect(Rect2(d0 + Vector2(-1, -2), Vector2(2, 1)), _sand.lightened(0.25))
	if ext <= 1.0:
		draw_rect(Rect2(d0 + Vector2(0, -1), Vector2(1, 1)), Color(0.05, 0.04, 0.05))
	if ext <= 1.0:
		return
	var n := maxi(2, int(ext / 2.0))
	var w := _f("body_w", 4.0)
	var perp := Vector2(-aim.y, aim.x)
	for i in n + 1:
		var k := float(i) / n
		var p := d0.lerp(-aim * 3.0, k) + perp * sin(k * 4.0 + _t * 4.0) * (1.0 - k) * minf(1.5, ext / 10.0)
		draw_circle(p.round(), w * 0.5, _ring if i % 2 else _col)
		draw_rect(Rect2((p + perp * 0.8).round(), Vector2(1, 1)), _belly)


func hurt(amount: float, _from: Vector2, _knock: float) -> bool:
	hp -= amount
	Game.dealt(amount)                         # DPS Meter
	Game.popup.emit(global_position + Vector2(0, -8), str(int(amount)), Color(1, 0.85, 0.3))
	world.dust.puff(den, Vector2(0, -6), _sand, 4)
	if hp <= 0.0:
		world.creature_died(self)
		return true
	return false
