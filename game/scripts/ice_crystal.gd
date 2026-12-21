extends Node2D
## Icecaster crystal. Forms above the player over 0.5 s, then shoots point-first at the
## closest enemy on screen (within 20 tiles): fast, straight, its base damage. With no enemy around
## it waits above the player; every further use grows it (up to 3x size: 1x / 1.6x / 2.4x damage)
## until something comes close. Shatters on blocks.

const FORM := 0.5
const SPEED := 460.0
const RANGE := 160.0          # 20 tiles
var world: Node2D
var player: Node2D
var base_dmg := 10.0
var size := 1                 # grows to 3 while waiting
var t := 0.0
var state := "form"           # form -> wait -> fly
var vel := Vector2.ZERO
var _scale := 0.0             # drawn size (eases toward `size`)
var _life := 0.0


func setup(w: Node2D, p: Node2D, dmg: float) -> void:
	world = w
	player = p
	base_dmg = dmg
	z_index = 4
	position = _home()


func _home() -> Vector2:
	return player.global_position + Vector2(0, -22 - 3.0 * size)


## Can another click grow it (so the Icecaster spends tide on it)? Waiting and not yet 3x.
func can_grow() -> bool:
	return state == "wait" and size < 3


## Another click while it waits: grow (max 3x).
func grow() -> bool:
	if state != "wait" or size >= 3:
		return false
	size += 1
	t = 0.0
	return true


func damage() -> float:
	return base_dmg if size == 1 else base_dmg * 0.8 * size


func _target() -> Node2D:
	var best: Node2D = null
	var bd := RANGE
	for c in Game.live_creatures():
		if not is_instance_valid(c) or c.get("dead") == true:
			continue
		var d = c.get("def")
		if d is Dictionary and str(d.get("disposition", "")) == "friendly" and not c.has_method("is_boss"):
			continue                                  # enemies only (hostile / passive things)
		var dist: float = global_position.distance_to(c.global_position)
		if dist < bd:
			bd = dist
			best = c
	return best


func _process(delta: float) -> void:
	t += delta
	_scale = move_toward(_scale, float(size), delta * 3.0)
	match state:
		"form", "wait":
			position = position.lerp(_home(), 1.0 - exp(-14.0 * delta))
			if state == "form" and t >= FORM:
				state = "wait"
			if state == "wait" and t >= 0.15:
				var tg := _target()
				if tg:
					state = "fly"
					vel = (tg.global_position - global_position).normalized() * SPEED
		"fly":
			_life += delta
			var nxt := global_position + vel * delta
			var stop: Vector2 = world.clip_to_solid(global_position, nxt)
			world.hit_schools(global_position, stop, damage() * Game.damage_mult())
			for c in world.targets():
				if not is_instance_valid(c):
					continue
				var q := Geometry2D.get_closest_point_to_segment(c.global_position, global_position, stop)
				if world.hit_body(c, global_position, stop, 7.0 + 2.0 * size) and world.hits_open(q, c):
					c.hurt(damage() * Game.damage_mult(), global_position, 80.0 + 30.0 * size)
					_shatter()
					return
			if stop.distance_to(nxt) > 0.5 or _life > 1.2:
				global_position = stop
				_shatter()
				return
			global_position = nxt
	queue_redraw()


func _shatter() -> void:
	world.dust.puff(global_position, Vector2(0, -6), Color(0.75, 0.92, 1.0), 6 + 3 * size)
	queue_free()


func _draw() -> void:
	var k := _scale * (clampf(t / FORM, 0.0, 1.0) if state == "form" and size == 1 else 1.0)
	if k <= 0.01:
		return
	var a := vel.angle() + PI / 2.0 if state == "fly" else 0.0     # point-first in flight
	var L := 7.0 * k
	var W := 3.5 * k
	var tip := Vector2(0, -L).rotated(a)
	var bot := Vector2(0, L * 0.8).rotated(a)
	var lft := Vector2(-W, -L * 0.1).rotated(a)
	var rgt := Vector2(W, -L * 0.1).rotated(a)
	draw_colored_polygon(PackedVector2Array([tip, rgt, bot, lft]), Color(0.55, 0.85, 1.0, 0.92))
	draw_colored_polygon(PackedVector2Array([tip, rgt, bot]), Color(0.78, 0.95, 1.0, 0.95))      # lit facet
	draw_line(tip, bot, Color(1, 1, 1, 0.9), 1.0)
	draw_polyline(PackedVector2Array([tip, rgt, bot, lft, tip]), Color(0.3, 0.6, 0.9, 1.0), 1.0)
	if state != "fly":                                           # cold sparkle while it hangs there
		var s := Vector2(cos(t * 5.0), sin(t * 7.0)) * (W + 2.0)
		draw_rect(Rect2(s.round(), Vector2(1, 1)), Color(1, 1, 1, 0.8))
