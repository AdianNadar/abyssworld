extends Node2D
## Training Dummy / Large Training Dummy (item `dummy` 1 / 2): a placed object that every player
## attack can hit (group "props", see world.targets()). It never breaks: each hit shows the damage
## dealt (gold number, counted by the DPS Meter), rocks the dummy on its stand (a spring) and sheds
## bits of sponge. Created by world.place_object, freed with the object (it is in its `nodes`).

var world: Node2D
var spr: Sprite2D               # the object's sprite, pivoted at the foot of the stand
var big := false
var _ang := 0.0
var _vel := 0.0
var _h := 24.0
var _w := 16.0
const SPONGE := [Color(0.95, 0.8, 0.18), Color(1.0, 0.9, 0.4), Color(0.8, 0.6, 0.12)]


func setup(w: Node2D, s: Sprite2D, size: int) -> void:
	world = w
	spr = s
	big = size >= 2
	add_to_group("props")
	_w = s.texture.get_width()
	_h = s.texture.get_height()
	var foot := s.position + Vector2(_w / 2.0, _h - 2.0)     # rock round the bottom of the stand
	s.offset = s.position - foot
	s.position = foot
	position = foot + Vector2(0, -_h * 0.55)                   # the hit centre: the body


func is_dummy() -> bool:
	return true


func hit_radius() -> float:
	return clampf(minf(_w, _h) * 0.4, 8.0, 32.0)


## Long swings / whips: does the segment a -> b touch the body (stand excluded)?
func hit_test(a: Vector2, b: Vector2) -> bool:
	var r := Rect2(spr.position + Vector2(-_w / 2.0 + 2.0, -_h), Vector2(_w - 4.0, _h * 0.8))
	if r.has_point(a) or r.has_point(b):
		return true
	var n := 8
	for i in n + 1:
		if r.has_point(a.lerp(b, float(i) / n)):
			return true
	return false


func hurt(amount: float, from: Vector2, _knock := 0.0) -> bool:
	var side := 1.0 if global_position.x >= from.x else -1.0
	_vel += side * (1.2 + minf(amount, 80.0) / 25.0) * (0.55 if big else 1.0)
	if amount >= 0.5:
		Game.dealt(amount)                                     # DPS Meter
		Game.popup.emit(global_position + Vector2(randf_range(-4, 4), -_h * 0.5), str(int(round(amount))), Color(1, 0.85, 0.3))
	for i in (5 if big else 3):                                # bits of sponge break off
		var p := global_position + Vector2(randf_range(-_w * 0.3, _w * 0.3), randf_range(-_h * 0.3, _h * 0.2))
		world.dust.puff(p, Vector2(side * randf_range(10, 30), randf_range(-20, 4)), SPONGE[i % SPONGE.size()], 1)
	return true


func _process(delta: float) -> void:
	if not is_instance_valid(spr):
		queue_free()
		return
	# a damped spring back to upright
	var k := 40.0 if big else 60.0
	_vel += (-k * _ang - (5.0 if big else 6.0) * _vel) * delta
	_ang = clampf(_ang + _vel * delta, -0.35, 0.35)
	spr.rotation = _ang
